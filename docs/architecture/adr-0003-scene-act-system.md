# ADR-0003: Scene/Act System Architecture

## Status
Accepted

## Date
2026-05-24
Updated: 2026-05-25 — Amended to include five additive APIs required by ADR-0006 (Location/Navigation) and ADR-0009 (UI System): `on_scene_loaded()`, `on_scene_load_failed()`, `scene_transition_complete`, `scene_transition_failed`, `bark_triggered`. Resolves CONFLICT-2 from architecture-review-2026-05-25. No existing behavior changed.
Updated: 2026-10-22 — Added the `reputation.tier.*` flag family to the GDD Requirements table (written by ReputationSystem, read by authored dialogue/show content via `has_flag()`). Documentation only; no interface changed. Propagated via `/propagate-design-change`.

Updated: 2026-10-22 — Act-change signal renamed `act_advanced(old_act, new_act)` → `act_boundary_entered(act_id: int)` to match the Scene/Act GDD and ADR-0002/0007/0008/0009/0010, which already consume that name. `act_id` is the new `current_act`. The implementation and its unit test still use `act_advanced` until scene-act Story-002 lands (see `docs/tech-debt-register.md`).

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 are post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/current-best-practices.md` |
| **Post-Cutoff APIs Used** | `Dictionary[String, Variant]` typed dictionary (4.4+) — used for `world_state`; `duplicate_deep()` (4.5+) — required for nested Resource copies of `ActDefinition` |
| **Verification Required** | (1) Test `@export var flags: Array[FlagAssignment]` renders correctly in Godot 4.7 Inspector — typed Resource arrays may show as generic Array in older inspector builds; (2) Verify `duplicate_deep()` correctly deep-copies `Array[FlagAssignment]` in 4.7 beta — shallow `duplicate()` must NOT be used at any `ActDefinition` copy site (silently shares `FlagAssignment` instances); (3) Confirm `Dictionary[String, Variant]` inspector display in Godot 4.7 editor; (4) Verify `SceneTree.change_scene_to_file()` async behavior unchanged in 4.7 |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 — `DialogueMemory.world_state` reads from the same key namespace defined here; ADR-0002 — `SceneActManager` registers a serializer with `SaveSystem` |
| **Enables** | ADR-0004 (NPC/Character) — NPCs are per-scene; `CharacterDefinition` references `scene_id`; ADR-0005 (Artwork) — artwork placement is scene-scoped; ADR-0006 (Location/Navigation) — transitions are authorized by `SceneActManager.request_transition()`; ADR-0007 (Loft/Wall) — wall slot layout is per-scene |
| **Blocks** | All Foundation-layer implementation stories — world_state ownership and flag namespace must be defined before any system reads or writes flags |
| **Ordering Note** | ADR-0001 and ADR-0002 must be Accepted before this ADR can be Accepted |

## Context

### Problem Statement
The scene-act system owns the game's narrative progression and all world-state flags. Every other system (Dialogue, Reputation, Show Outcome, Location) reads from `world_state` to evaluate conditions. No architectural decision currently defines who owns this state, what the key format is, how act advancement works, or how scene transitions are authorized. This must be defined before any downstream system can be implemented.

### Constraints
- Godot 4.7 / GDScript only
- `world_state` is a flat key-value store; composite keys use dot notation (`"show.interested.marcus"`)
- Keys must be `String` (not `StringName`) — StringName concatenation produces `String` in GDScript 4, causing silent lookup failures with StringName keys
- Act definitions and scene definitions are authored data — editable as `.tres` resource files inside the Godot Editor
- Scene transitions must block on save (GDD Rule 4, ADR-0002)
- `world_state` is shared with `DialogueMemory` — the same keys are readable by both systems; ownership is `SceneActManager`, readers are everyone else
- Five acts maximum; each act has at most one show night; `current_act` progresses 1–5 monotonically

### Requirements
- Own and manage `world_state: Dictionary[String, Variant]` — the single source of truth for all narrative flags
- Track `current_act` (1–5) and advance it on `act_show_completed`
- Define `ActDefinition` and `SceneDefinition` as authored `Resource` subclasses
- Manage `bark_rotation` cursors per scene per NPC
- Authorize scene transitions via `request_transition()` — emit `scene_transition_requested` for `GameCoordinator` to consume
- Expose `cleanup_expired_show_flags()` for EC-SAVE-10 post-load cleanup
- Register a serializer with `SaveSystem` for the `scene_act` key

## Decision

**`SceneActManager` Autoload with authored `.tres` resource files for act and scene definitions, and a `Dictionary[String, Variant]` world_state store.**

`SceneActManager` is a GDScript Autoload that loads act and scene definitions from `.tres` resource files at startup. It owns `world_state` exclusively — all reads and writes go through its public API. Act definitions are `ActDefinition` Resource subclasses; scene definitions are `SceneDefinition` Resource subclasses with embedded `SceneInteractable` arrays. Scene transitions are authorized by `SceneActManager.request_transition()` which emits `scene_transition_requested` for `GameCoordinator` to handle (save-then-transition).

`world_state` keys use dot-notation strings for composite keys: `"show.interested.marcus"`, `"act_1.sale.completed"`. All keys are `String` — `StringName` keys must not be used because `StringName + "." + StringName` produces `String` in GDScript 4, causing silent lookup failures against `StringName` keys stored in the dictionary.

### Architecture

```
assets/data/
  acts/
    act_1.tres    ← ActDefinition resource (authored)
    act_2.tres
    act_3.tres
    act_4.tres
    act_5.tres
  scenes/
    loft.tres     ← SceneDefinition resource (authored, keyed by location_id)
    gallery.tres
    street.tres
    ...

src/core/
  scene_act_manager.gd    ← Autoload; owns world_state, current_act, bark_rotation, _pending_location_id
  act_definition.gd       ← class_name ActDefinition extends Resource
  flag_assignment.gd      ← class_name FlagAssignment extends Resource
  scene_definition.gd     ← class_name SceneDefinition extends Resource
  scene_interactable.gd   ← class_name SceneInteractable extends Resource
```

### Resource Class Definitions

```gdscript
# flag_assignment.gd
class_name FlagAssignment
extends Resource

@export var key: String = ""
@export var value: Variant = true  # bool, int, or String
```

```gdscript
# act_definition.gd
class_name ActDefinition
extends Resource

@export var act_number: int = 1
@export var display_name: String = ""
@export var show_name: String = ""                   # "" if no show this act
@export var artist_departure_flag: String = ""       # flag set when artist departs permanently
@export var flags_on_enter: Array[FlagAssignment] = []  # world_state writes on act entry
@export var prerequisite_flags: Array[String] = []      # flags that must be set to enter act
```

```gdscript
# scene_interactable.gd
class_name SceneInteractable
extends Resource

@export var interactable_id: String = ""
@export var node_path: String = ""           # relative path within scene root
@export var unlock_flag: String = ""         # empty = always available
@export var bark_keys: Array[String] = []    # rotation barks authored here
```

```gdscript
# scene_definition.gd
class_name SceneDefinition
extends Resource

@export var location_id: String = ""
@export var scene_file: String = ""                  # res:// path to .tscn
@export var interactables: Array[SceneInteractable] = []
@export var available_npcs: Array[String] = []       # npc_ids present in this scene
```

### Key Interfaces

**`SceneActManager` Autoload — public API:**

```gdscript
# world_state access — String keys only, dot-notation for composite keys
func set_flag(key: String, value: Variant = true) -> void
func has_flag(key: String) -> bool
func get_flag_value(key: String) -> Variant     # returns null if not set
func clear_flag(key: String) -> void

# Act access
func get_current_act() -> int                    # 1–5
func get_current_act_definition() -> ActDefinition
func get_acts_until_departure(npc_id: String) -> int
func act_show_completed() -> void                # advances current_act; called by GameCoordinator

# Bark rotation — per (scene_id, npc_id) pair
func get_next_bark(scene_id: String, npc_id: String) -> String  # returns "" if exhausted
func reset_bark_rotation(scene_id: String, npc_id: String) -> void

# Scene transitions — all transitions go through here
func request_transition(location_id: String) -> void  # stores _pending_location_id; emits scene_transition_requested
func on_scene_loaded() -> void                         # called by GameScene._ready(); emits scene_transition_complete(_pending_location_id); clears _pending_location_id
func on_scene_load_failed() -> void                   # called by GameCoordinator on load error; emits scene_transition_failed(); clears _pending_location_id

# Post-load cleanup (EC-SAVE-10 step 1)
func cleanup_expired_show_flags() -> void

# Save/Load — registered with SaveSystem as "scene_act" serializer
func serialize() -> Dictionary[String, Variant]
func deserialize(data: Dictionary) -> void

# Signals — all signal parameter types must use class_name-registered classes
# Receiving methods must use identical type signatures or a runtime warning is emitted
signal scene_transition_requested(scene_path: String)              # consumed by GameCoordinator
signal scene_transition_complete(location_id: StringName)          # consumed by LocationManager (ADR-0006); emitted by on_scene_loaded()
signal scene_transition_failed()                                    # consumed by LocationManager (EC-L3); emitted by on_scene_load_failed()
signal act_boundary_entered(act_id: int)                          # emitted synchronously when current_act advances; act_id = the new current_act (replaces act_advanced, 2026-10-22)
signal flag_changed(key: String, value: Variant)
signal bark_triggered(npc_id: StringName, text: String, duration: float)  # consumed by UIManager BarkCardContainer (ADR-0009)
```

**Internal `_make_key()` — composite key construction:**

```gdscript
# Always returns a plain String — never StringName.
# StringName + "." + StringName = String in GDScript 4; store keys as String
# to avoid silent lookup failures on StringName keys in world_state.
func _make_key(event: String, entity: String = "") -> String:
    if entity.is_empty():
        return event
    return event + "." + entity
```

**`ActDefinition` copy safety — `duplicate_deep()` is required:**

```gdscript
# REQUIRED: Always use duplicate_deep() — never duplicate() — when copying ActDefinition.
# ActDefinition contains Array[FlagAssignment] (nested Resource array, Godot 4.5+).
# duplicate() produces a shallow copy: FlagAssignment instances are shared between
# the original and the copy. Mutating flags on one copy corrupts the other silently.
# duplicate_deep() recursively copies all nested Resources.
var safe_copy: ActDefinition = act_def.duplicate_deep()
```

## Alternatives Considered

### Alternative A: world_state as a Dictionary[StringName, Variant]
- **Description**: Use StringName keys for faster hashing and comparison.
- **Pros**: StringName lookup is O(1) with guaranteed interning; marginally faster than String.
- **Cons**: `StringName + "." + StringName` produces a `String` in GDScript 4, not a `StringName`. Any key construction via concatenation silently produces a `String` key, causing lookup failures against `StringName` keys stored in the dictionary. The silent failure mode is extremely difficult to debug.
- **Rejection Reason**: The silent lookup failure on concatenated keys is a correctness hazard that outweighs the marginal performance benefit. `world_state` is not on a hot path (never per-frame). String keys are safe and debuggable.

### Alternative B: Separate ActManager and WorldStateManager Autoloads
- **Description**: Split act progression into one Autoload and world_state into another.
- **Pros**: Single-responsibility per module; WorldStateManager could be used by more systems independently.
- **Cons**: Act advancement must write world_state flags (`flags_on_enter`). Splitting the two systems requires a cross-Autoload write at act entry, which introduces ordering and signal coupling overhead. The two systems are semantically unified — acts are defined by their flags; flags are advanced by acts.
- **Rejection Reason**: The coupling between act advancement and world_state writes is by design. A single Autoload owns both coherently.

### Alternative C: world_state embedded in DialogueMemory
- **Description**: Store world_state inside `DialogueMemory` instead of as a separate owner.
- **Pros**: Reduces the number of systems that own persisted state; `DialogueMemory` already has serialize/deserialize.
- **Cons**: `world_state` is read by Show Outcome, Loft/Wall, Scene/Act, and all condition evaluators — not just Dialogue. Embedding it in `DialogueMemory` creates a false coupling between the dialogue system and the rest of the game. Save/load ordering becomes entangled.
- **Rejection Reason**: Ownership must reflect the system that governs the state. `world_state` is the game's narrative record — it belongs to `SceneActManager`, not `DialogueMemory`.

## Consequences

### Positive
- Single authoritative owner for all narrative flags — no cross-system write contention
- Dot-notation String keys are human-readable, debuggable in the save file, and consistent with JSON content files
- Authored `.tres` resources are editable in Godot Inspector and diffable in version control
- `request_transition()` → signal pattern keeps `SceneActManager` decoupled from scene loading
- `cleanup_expired_show_flags()` provides a well-defined post-load safety valve for EC-SAVE-10

### Negative
- `Array[FlagAssignment]` export on `ActDefinition` may render as a generic Array in older Godot 4.x Inspector builds — verify in 4.7 that typed Resource array exports display correctly
- Every system that reads flags must call through `SceneActManager`'s public API — no direct `world_state` dictionary access from outside the Autoload
- `duplicate_deep()` is required at every `ActDefinition` copy site — shallow `duplicate()` silently shares `FlagAssignment` instances and corrupts act data without error

### Risks
- **StringName key silently fails**: Mitigated by `Dictionary[String, Variant]` and the documented key type constraint. `_make_key()` always returns `String`. Code review must enforce: no StringName key writes to `world_state`.
- **Shallow duplicate of ActDefinition**: If any code calls `act_def.duplicate()` instead of `act_def.duplicate_deep()`, the `Array[FlagAssignment]` contents are shared between copies — flag mutations on one copy corrupt the other silently. Mitigation: `duplicate_deep()` required at all copy sites; add to code review checklist.
- **`flags_on_enter` written on every act entry**: If `act_show_completed()` is called more than once for the same act (e.g., a bug replays the show), flags would be re-written. Mitigation: `act_show_completed()` guards against `current_act > 5` and checks that `current_act` has not already advanced before writing flags.
- **bark_rotation cursor state growth**: Each `(scene_id, npc_id)` pair stores a cursor int. With 5 scenes × 10 NPCs = 50 keys max — negligible. No pruning needed at current scope.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `scene-act.md` | `current_act` tracked (1–5), advances on show night | `SceneActManager.current_act` int; `act_show_completed()` increments it |
| `scene-act.md` | `world_state` is a flat key-value flag store | `Dictionary[String, Variant]` owned by `SceneActManager`; dot-notation composite keys |
| `scene-act.md` | `FlagAssignment` sets flags on act entry | `ActDefinition.flags_on_enter: Array[FlagAssignment]` applied at act advancement |
| `scene-act.md` | `bark_rotation` cursors per (scene, NPC) | `get_next_bark()` / `reset_bark_rotation()` with per-pair cursor tracking |
| `scene-act.md` | Scene transitions authorized by act state | `request_transition()` emits `scene_transition_requested`; `GameCoordinator` handles save-first ordering |
| `dialogue-system.md` | Condition evaluator reads `world_flag` type from `world_state` | `SceneActManager.has_flag()` / `get_flag_value()` are the read interface; `LockCondition` evaluator calls these |
| `save-load.md` | `current_act` and `bark_rotation` cursors persist across sessions | `serialize()` / `deserialize()` registered with `SaveSystem` as `"scene_act"` key |
| `save-load.md` | EC-SAVE-10: post-load cleanup step 1 | `cleanup_expired_show_flags()` called by `GameCoordinator._on_load_completed()` in fixed order |
| `show-outcome.md` | Show interest flags use dot-notation keys with act metadata | `"show.interested.[npc_id]"` key pattern defined here; `ShowOutcomeManager` writes via `set_flag()` |
| `reputation-system.md` | Tier flags readable by authored content through the existing `world_state_flag` condition (Rule 6) | `reputation.tier.dismissed` / `.unknown` / `.respected` / `.renowned` — exactly one true at a time; `ReputationSystem` writes via `set_flag()` / `clear_flag()`; reads `npc.introduced.[npc_id]` and `get_current_act()` |
| `location-navigation.md` | OQ-LOC-1 resolution — scene transition completion handshake | `on_scene_loaded()` emits `scene_transition_complete(_pending_location_id)`; `on_scene_load_failed()` emits `scene_transition_failed()`; `_pending_location_id` set by `request_transition()` |
| `ui-system.md` | Bark card display triggered by NPC interaction | `bark_triggered(npc_id, text, duration)` signal consumed by `UIManager` BarkCardContainer; emitted by `SceneActManager` when a bark is dispatched |

## Performance Implications
- **CPU**: Negligible — flag reads/writes are dictionary lookups; never per-frame. Bark rotation cursor is a single int increment per NPC bark.
- **Memory**: `world_state` dictionary estimated < 200 keys at full content-complete scope. Negligible.
- **Load Time**: Act and scene `.tres` files parsed at startup. 5 act files + ~10 scene files estimated < 5 ms total. Not on the critical load path.
- **Network**: N/A — single-player.

## Migration Plan
No existing scene/act code. New implementation starts from scratch in `src/core/`.

## Validation Criteria
- `set_flag("test.key", true)` followed by `has_flag("test.key")` returns `true`
- `set_flag("test.key", 42)` followed by `get_flag_value("test.key")` returns `42`
- `clear_flag("test.key")` followed by `has_flag("test.key")` returns `false`
- `act_show_completed()` increments `current_act` from N to N+1 and writes `flags_on_enter` from the new act's definition
- `act_show_completed()` called when `current_act == 5` does not increment beyond 5
- `request_transition("loft")` emits `scene_transition_requested` with the correct `.tscn` path from `SceneDefinition`
- `get_next_bark("loft", "marcus")` returns sequential bark keys and returns `""` when the rotation is exhausted
- `serialize()` → `deserialize()` round-trip preserves `world_state`, `current_act`, and all bark rotation cursors
- `cleanup_expired_show_flags()` removes `"show.interested.*"` keys from `world_state` when the associated act has passed
- `ActDefinition` copy via `duplicate_deep()` produces independent `FlagAssignment` instances — mutating one does not affect the other
- `SceneActManager` has no `get_node()` calls into the active scene tree — all scene communication is via signals
- Duplicate `register_serializer("scene_act", ...)` call triggers assert in debug builds (ADR-0002 contract)
- `request_transition("loft")` sets `_pending_location_id` to `&"loft"`; subsequent `on_scene_loaded()` emits `scene_transition_complete(&"loft")` and clears `_pending_location_id`
- `on_scene_load_failed()` emits `scene_transition_failed()` and clears `_pending_location_id` to `&""`
- `bark_triggered` is emitted by `SceneActManager` with correct `npc_id`, non-empty `text`, and positive `duration`; UIManager BarkCardContainer receives and enqueues the card

## Related Decisions
- ADR-0001 — `LockCondition` evaluator reads `world_state` via `SceneActManager` for `world_flag` condition type
- ADR-0002 — `SaveSystem` serializer registration pattern consumed here for `"scene_act"` key
- ADR-0006 — `LocationManager` depends on `on_scene_loaded()`, `on_scene_load_failed()`, `scene_transition_complete`, and `scene_transition_failed` (added in 2026-05-25 amendment; resolves CONFLICT-2)
- ADR-0009 — `UIManager` depends on `bark_triggered` signal (added in 2026-05-25 amendment; resolves CONFLICT-2)
- `design/gdd/scene-act.md` — full system specification
- `design/gdd/dialogue-system.md` — Rule 7.3: condition evaluator reads `world_flag` type from `world_state`
