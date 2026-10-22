# ADR-0006: Location / Navigation System Architecture

## Status
Accepted

## Date
2026-05-25

## Amendment History

- **2026-10-22 — aligned with ADR-0009 and the implemented `SceneActManager`.** The scene swap is performed by `GameCoordinator` inside `SceneContainer` (`load()` + `instantiate()` + `add_child()`), never `change_scene_to_file()`; `on_scene_loaded()` is called from `GameScene._ready()` (ADR-0009), not by `GameCoordinator`. `SceneActManager.request_transition(location_id: String)` resolves the scene path from `SceneDefinition`. The act-change signal is `act_boundary_entered(act_id: int)` (ADR-0003 amended 2026-10-22). Decision unchanged.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md` |
| **Post-Cutoff APIs Used** | `@export var location_id: StringName` on Resource subclass (StringName export — stable 4.x); nested enum `@export` on Resource (stable); `Dictionary[StringName, LocationDefinition]` typed dictionary (4.4+) |
| **Verification Required** | (1) `@export var location_id: StringName` on Resource shows correctly in 4.7 Inspector; (2) `@export var location_type: LocationTypeEnum` (nested enum) renders as dropdown in 4.7 Inspector; (3) `DirAccess.get_files_at("res://assets/data/locations/")` returns `.tres` files at startup in headless/export builds |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 — `SaveSystem.register_serializer("location_manager", ...)` called in `LocationManager._ready()`; ADR-0003 — calls `SceneActManager.request_transition()`, `has_flag()`, `set_flag()`, `get_current_act()`; listens to new `scene_transition_complete` and `scene_transition_failed` signals (additive changes to ADR-0003 documented in Migration Plan); ADR-0004 — calls `NpcSystem.get_characters_at_location()` for travel-screen presence hints |
| **Enables** | ADR-0007 (Loft/Wall Arrangement), ADR-0008 (Show Outcome) — both filter or resolve by location |
| **Blocks** | Location-dependent gameplay stories — cannot start until LocationManager and LocationDefinition schema are defined |
| **Ordering Note** | ADR-0003 must have `on_scene_loaded()` and `scene_transition_complete` additions (OQ-LOC-1 resolution) before LocationManager can be implemented. LocationManager is Autoload #5 in Project Settings (SaveSystem → SceneActManager → ArtworkCatalog → DialogueManager → LocationManager) |

## Context

### Problem Statement
No ADR exists for how locations are defined, loaded, or queried; how `LocationManager` manages its state machine; how LOC-1 availability is evaluated; or how the scene transition completion handshake works. ADR-0003 emits `scene_transition_requested` but defines no `scene_transition_complete` signal or `on_scene_loaded()` method, leaving LocationManager with no way to know when a transition is done. This gap (OQ-LOC-1 in `location-navigation.md`) must be resolved before any location-dependent system can be implemented.

### Constraints
- Godot 4.7 / GDScript only
- `LocationDefinition` must be authored in the Godot Inspector — contains `Vector2` map_position, enum dropdowns, and `StringName` identifiers that are not JSON-friendly
- `LocationDefinition` fields are **immutable after catalog load** — all layers are authored data with no runtime mutation
- Scene transitions must block on save (ADR-0002 / ADR-0003 Rule 4)
- The loft (`&"players_loft"`) is always available — TRANSITIONING must never strand the player permanently
- TRANSITIONING is ephemeral — never persisted in save file (EC-L8)
- Flag key construction must produce plain `String` keys (ADR-0003 world_state key type constraint)

### Requirements
- Define `LocationDefinition` as a Resource subclass with Layers A (identity), B (availability rules), C (UI metadata), D (cross-system interface)
- Scan `res://assets/data/locations/` at startup; load all `.tres` LocationDefinition files into registry
- Implement LOC-1 availability formula exposed as `is_location_available(id: StringName, act: int) -> bool`
- Track `current_location_id: StringName` and `_state: int` (IDLE_AT_LOCATION / TRANSITIONING)
- Register `"location_manager"` serializer with SaveSystem — `current_location_id` only (visited state lives in world_state)
- Resolve OQ-LOC-1: define `on_scene_loaded()` + `on_scene_load_failed()` on SceneActManager; emit `scene_transition_complete(location_id: StringName)` and `scene_transition_failed()` signals
- Write `"location.visited." + String(location_id)` to world_state on first arrival
- Emit `location_travel_started`, `location_arrived`, `first_location_visit` signals

## Decision

**`LocationManager` Autoload with `LocationDefinition extends Resource` (`.tres`) files scanned from `res://assets/data/locations/` at startup. Scene transition completion handled via `SceneActManager.on_scene_loaded()` which emits `scene_transition_complete(location_id: StringName)`. TRANSITIONING state is never serialized.**

`LocationDefinition` uses `.tres` format — the only authored content file in the project with this format. All other content (dialogue, NPCs, artworks) uses JSON. The `.tres` exception is justified by Inspector-native types (Vector2, enum dropdown, StringName) that would require manual parsing in JSON. The small location count (~10–15 MVP) makes the editor-authoring constraint acceptable.

### Architecture

```
assets/data/locations/
  players_loft.tres           ← LocationDefinition (all layers; authored data, immutable)
  chelsea_gallery.tres
  bronx_studio_carlo.tres
  ...

src/core/
  location_definition.gd      ← class_name LocationDefinition extends Resource
  location_manager.gd         ← Autoload #5
```

### LocationDefinition Class

```gdscript
# location_definition.gd
class_name LocationDefinition
extends Resource

enum LocationTypeEnum { STUDIO, GALLERY, LOFT, VENUE, STREET, DINER, OTHER }
enum BoroughEnum { MANHATTAN, BRONX, BROOKLYN, QUEENS, OTHER }

# ── Layer A — Identity (immutable after load) ────────────────────────────────
@export var location_id: StringName = &""
@export var display_name: String = ""
@export var symbol: String = ""                      # 1 Unicode character / glyph
@export var scene_file_path: String = ""             # res:// path to .tscn
@export var location_type: LocationTypeEnum = LocationTypeEnum.OTHER
@export var neighborhood: String = ""
@export var borough: BoroughEnum = BoroughEnum.OTHER
@export var map_position: Vector2 = Vector2.ZERO     # 0–999 canvas units; North = low Y

# ── Layer B — Availability Rules (immutable after load) ──────────────────────
@export_range(1, 5) var act_min: int = 1
@export_range(1, 5) var act_max: int = 5
@export var required_flag_event: StringName = &""    # &"" = no requirement
@export var required_flag_entity: StringName = &""   # &"" = no entity qualifier
@export var blocked_by_flag_event: StringName = &""  # &"" = no blocker
@export var blocked_by_flag_entity: StringName = &""

# ── Layer C — UI Metadata (immutable after load) ─────────────────────────────
@export_multiline var short_description: String = ""
@export var map_icon_type: String = ""
@export_range(0, 99) var travel_screen_sort_order: int = 10  # loft = 0; others: 10–90
@export var suppress_nameplate_on_return: bool = false

# ── Layer D — Cross-System Interface (immutable after load) ──────────────────
@export var scene_definition_path: String = ""       # res:// path to SceneDefinition .tres
```

### Key Interfaces

**`LocationManager` Autoload — public API:**

```gdscript
# location_manager.gd
const LOFT_ID: StringName = &"players_loft"

enum State { IDLE_AT_LOCATION, TRANSITIONING }

# ── Query API ──────────────────────────────────────────────────────────────
func get_location(id: StringName) -> LocationDefinition    # null if not found
func get_available_locations(act: int) -> Array[LocationDefinition]  # LOC-1 filter
func is_location_available(id: StringName, act: int) -> bool         # LOC-1
func is_valid_location_id(id: StringName) -> bool
func get_current_location() -> LocationDefinition     # null during TRANSITIONING
func get_distance(id_a: StringName, id_b: StringName) -> float  # LOC-2; -1.0 on invalid id
func is_serendipity_active(id: StringName) -> bool    # checks "location.new.{id}" flag

# ── Travel ─────────────────────────────────────────────────────────────────
func travel_to(id: StringName) -> bool   # false = unavailable or TRANSITIONING

# ── Read-only property ─────────────────────────────────────────────────────
var current_location_id: StringName:
    get: return _current_location_id

# ── Signals ────────────────────────────────────────────────────────────────
signal location_travel_started(destination_id: StringName)
signal location_arrived(location_id: StringName)
signal first_location_visit(location_id: StringName)
```

**LOC-1 availability implementation:**

```gdscript
func _is_available(location: LocationDefinition) -> bool:
    if location.location_id == LOFT_ID:
        return true
    var act := SceneActManager.get_current_act()
    if act < location.act_min or act > location.act_max:
        return false
    if location.required_flag_event != &"":
        if not SceneActManager.has_flag(_make_loc_key(location.required_flag_event, location.required_flag_entity)):
            return false
    if location.blocked_by_flag_event != &"":
        if SceneActManager.has_flag(_make_loc_key(location.blocked_by_flag_event, location.blocked_by_flag_entity)):
            return false
    return true

# Produces a plain String key (ADR-0003 world_state constraint: String keys, not StringName)
func _make_loc_key(event: StringName, entity: StringName) -> String:
    if entity == &"":
        return String(event)
    return String(event) + "." + String(entity)
```

**LOC-2 distance implementation:**

```gdscript
func get_distance(id_a: StringName, id_b: StringName) -> float:
    var a: LocationDefinition = _registry.get(id_a)
    var b: LocationDefinition = _registry.get(id_b)
    if a == null or b == null:
        return -1.0
    return (a.map_position - b.map_position).length()
```

**Serializer — current_location_id only:**

```gdscript
func _serialize() -> Dictionary:
    return { "current_location_id": String(_current_location_id) }

func _deserialize(data: Dictionary) -> void:
    # TRANSITIONING is never persisted (EC-L8); always restore to IDLE
    _current_location_id = StringName(data.get("current_location_id", String(LOFT_ID)))
    _state = State.IDLE_AT_LOCATION
```

**Scene transition handshake (OQ-LOC-1 resolution):**

ADR-0003 `SceneActManager` requires these additions (additive — no existing behavior changes):

```gdscript
# New private state (SceneActManager internal)
var _pending_location_id: StringName = &""

# New public methods — on_scene_loaded() is called from GameScene._ready() (ADR-0009)
func on_scene_loaded() -> void
    # emits scene_transition_complete(_pending_location_id)
    # clears _pending_location_id

func on_scene_load_failed() -> void
    # emits scene_transition_failed()
    # clears _pending_location_id

# New signals — consumed by LocationManager
signal scene_transition_complete(location_id: StringName)
signal scene_transition_failed()

# Updated request_transition — stores pending location before emitting
func request_transition(location_id: String) -> void:
    _pending_location_id = StringName(location_id)
    # look up scene_file from SceneDefinition for this location_id
    # emit scene_transition_requested(scene_file_path)  ← unchanged from ADR-0003
```

**Full Rule 6 sequence (resolved):**

```
LocationManager.travel_to(destination_id: StringName)
  ├─ LOC-1 check → false? return false
  ├─ _state = TRANSITIONING
  ├─ emit location_travel_started(destination_id)
  └─ SceneActManager.request_transition(String(destination_id))
       ├─ _pending_location_id = destination_id
       └─ emit scene_transition_requested(scene_path) → GameCoordinator
            ├─ await SaveSystem.save_game()
            ├─ swap the SceneContainer child (load + instantiate + add_child; queue_free the old scene)
            └─ the new scene extends GameScene, whose _ready() calls SceneActManager.on_scene_loaded()
                 └─ emit scene_transition_complete(_pending_location_id)
                      └─ LocationManager._on_scene_transition_complete(location_id)
                           ├─ _current_location_id = location_id
                           ├─ _state = IDLE_AT_LOCATION
                           ├─ emit location_arrived(location_id)
                           └─ if not SceneActManager.has_flag("location.visited." + String(location_id)):
                                SceneActManager.set_flag("location.visited." + String(location_id))
                                emit first_location_visit(location_id)
```

## Alternatives Considered

### Alternative A: LocationDefinition as JSON
- **Description**: Store location definitions in JSON files at `assets/data/locations/[id].json`, consistent with dialogue, NPC, and artwork content.
- **Pros**: Writer-editable; consistent with project content format convention.
- **Cons**: `Vector2` requires manual parsing (`{"x": 530, "y": 120}` → `Vector2(530, 120)`); `StringName` requires explicit cast; enum types lose Inspector dropdown; authors lose Inspector UI. Location data changes infrequently and the set is small — JSON gains no authoring velocity benefit.
- **Rejection Reason**: Inspector-native types justify the `.tres` exception. Noted as the one authored-content exception to the JSON convention.

### Alternative B: LocationDefinition as inline GDScript constants
- **Description**: Define all locations as constant arrays or dictionaries in a single `.gd` file.
- **Pros**: No file I/O at startup; compile-time validation.
- **Cons**: Every location change requires a code edit; designers cannot add locations without touching source files.
- **Rejection Reason**: Content belongs in data files, not code.

### Alternative C: GameCoordinator signals scene_ready directly to LocationManager
- **Description**: GameCoordinator emits its own `scene_ready` signal that LocationManager connects to.
- **Pros**: Fewer layers in the handshake.
- **Cons**: Creates a GameCoordinator → LocationManager coupling; LocationManager would need a reference to GameCoordinator or GameCoordinator would need to know about LocationManager. ADR-0003 established SceneActManager as the scene transition coordinator — routing through it keeps LocationManager's external dependencies on SceneActManager only.
- **Rejection Reason**: Consistency with ADR-0003's established coordinator pattern.

## Consequences

### Positive
- `LocationDefinition` is fully Inspector-editable: Vector2 map_position, enum dropdowns, StringName IDs
- LOC-1 is evaluated fresh every call — no stale availability cache when world_state changes between calls
- `scene_transition_complete` signal cleanly resolves OQ-LOC-1 without LocationManager–GameCoordinator coupling
- TRANSITIONING never persists — save/load during a transition cleanly restores to the departing location

### Negative
- `.tres` is Godot-Editor-only — location authors cannot create or edit files in a text editor. Accepted: location data changes rarely and the author set is small.
- `DirAccess.get_files_at()` scan at startup adds ~5–20 ms load time for 15 files. Acceptable.
- ADR-0003 requires additive updates (`on_scene_loaded()`, signals) before LocationManager implementation. These are non-breaking additions.

### Risks
- **`DirAccess.get_files_at()` in exported builds**: Verify this returns `.tres` files when the project is exported (not just in the editor). Export packs `res://` paths — should work. Flag for verification before content authoring begins. (MEDIUM risk)
- **`@export var location_id: StringName` Inspector display**: StringName exports should show as string text fields in 4.7 Inspector. Verify before authoring begins. (LOW risk)
- **`suppress_nameplate_on_return` session tracking**: Requires a `_visited_this_session: Dictionary[StringName, bool] = {}` cleared on game load (not persisted). Must not be confused with `"location.visited."` world_state flag (permanent). Implement as a private reset in `_deserialize()`.
- **ADR-0003 `on_scene_loaded()` timing**: `GameScene._ready()` calls `on_scene_loaded()`, so `location_arrived` fires only after the new scene's own `_ready()` has run (ADR-0009). Every game scene must extend `GameScene`.
- **`_make_loc_key()` convention mirrors ADR-0003 `_make_key()`**: Both use the same dot-notation format. If ADR-0003's key format changes, `_make_loc_key()` must be updated. Mitigated by documentation in this ADR.
- **`get_location() -> LocationDefinition` nullable return (engine specialist WARN)**: GDScript's static type checker may warn when `get_location()` returns `null` since the declared return type is non-nullable `LocationDefinition`. Document in implementation that the return is intentionally nullable; callers must null-check. If the type checker treats this as an error, use `-> Variant` or add `@warning_ignore` annotation.
- **`_deserialize()` save data type safety (engine specialist WARN)**: `StringName(data.get("current_location_id", String(LOFT_ID)))` should be `StringName(String(data.get("current_location_id", String(LOFT_ID))))` — the explicit `String()` intermediate cast defends against corrupted save data where `current_location_id` is a non-string Variant (e.g., JSON number coercion). Without it, `StringName(0)` produces `&"0"` which silently fails to match any registry entry.
- **Export preset resource filter (engine specialist WARN)**: `assets/data/locations/*.tres` must be added to the project's export preset resource include filter. If omitted, the `DirAccess` scan succeeds in-editor but returns zero files in the shipped build — LocationManager initializes with an empty registry. No crash occurs but all travel is silently blocked. Add an export-build smoke check to Validation Criteria.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `location-navigation.md` | LocationDefinition three-layer schema (LOC-S1) | `LocationDefinition` Resource class with Layer A, B, C, D fields as specified |
| `location-navigation.md` | LOC-1 availability formula | `_is_available()` implements steps 1–5 with StringName→String key construction |
| `location-navigation.md` | LOC-2 distance formula | `get_distance()` wraps `(a.map_position - b.map_position).length()` |
| `location-navigation.md` | IDLE_AT_LOCATION / TRANSITIONING state machine | `State` enum; TRANSITIONING blocks `travel_to()` |
| `location-navigation.md` | Rule 6 travel sequence | Full handshake sequence with `on_scene_loaded()` resolves OQ-LOC-1 |
| `location-navigation.md` | Rule 9 — visited flag on first arrival | `set_flag("location.visited." + String(location_id))` in arrival handler |
| `location-navigation.md` | EC-L8 — TRANSITIONING not persisted | `_deserialize()` always restores to IDLE_AT_LOCATION |
| `location-navigation.md` | OQ-LOC-1 resolution | `SceneActManager.on_scene_loaded()` + `scene_transition_complete(location_id)` signal |
| `scene-act.md` | request_transition coordinator role | LocationManager calls `SceneActManager.request_transition(String(location_id))` |
| `save-load.md` | `"location_manager"` serializer | `SaveSystem.register_serializer("location_manager", _serialize, _deserialize)` |
| `npc-character.md` | Location presence hints | `NpcSystem.get_characters_at_location(location_id, act)` called on travel-screen-open |

## Performance Implications
- **CPU**: `_is_available()` per location: 4 StringName comparisons + up to 2 `has_flag()` lookups (O(1) each). At 15 locations, `get_available_locations()` ≈ 90 operations. Negligible.
- **Memory**: ~15 `LocationDefinition` Resource objects. < 50 KB.
- **Load Time**: `DirAccess` scan + 15 `ResourceLoader.load()` calls: estimated 5–20 ms. Not on critical load path.
- **Network**: N/A — single-player.

## Migration Plan
No existing location code. New implementation starts from scratch in `src/core/`.

**Required additions to ADR-0003 before LocationManager implementation (additive only):**
1. `func on_scene_loaded() -> void` — emits `scene_transition_complete(_pending_location_id)`
2. `func on_scene_load_failed() -> void` — emits `scene_transition_failed()`
3. `signal scene_transition_complete(location_id: StringName)` — consumed by LocationManager
4. `signal scene_transition_failed()` — consumed by LocationManager (EC-L3)
5. `var _pending_location_id: StringName = &""` — internal SceneActManager state

**Required GDD update:** `location-navigation.md` flag API calls use two-argument form `(event, entity)` that does not match ADR-0003's single-key `has_flag(key: String)`. All flag calls in the GDD should show single-key construction using the `_make_loc_key(event, entity)` pattern described in this ADR (informational update — no gameplay logic changes).

## Validation Criteria
- `get_available_locations(1)` returns loft plus all act-1 no-required-flag locations; no act-2+ locked locations (AC-L1)
- `travel_to(&"players_loft")` returns true in all acts and all world_state configurations (AC-L6)
- `travel_to(id)` while TRANSITIONING returns false; no signal fires; state remains TRANSITIONING (AC-L4)
- Save/load during TRANSITIONING → `current_location_id` equals departing location; state is IDLE; player can travel normally (AC-L5)
- `"location.visited.players_loft"` is set in world_state after first arrival; `first_location_visit` fired exactly once; neither fires on second visit (AC-L3)
- `get_distance(&"chelsea_gallery", &"players_loft")` ≈ 28.3 for positions `(410,520)` and `(430,500)` within float precision (AC-L8)
- `is_serendipity_active(id)` returns true if and only if `"location.new." + String(id)` flag is set in world_state (AC-L7)
- Location with `act_max = 2` remains at its current location when act advances to 3; `get_available_locations(3)` does not include it (AC-L10)
- In an exported build: `get_available_locations(1)` returns at least the loft — confirms `assets/data/locations/*.tres` files are included in the export preset (export smoke check)

## Related Decisions
- ADR-0002 — SaveSystem serializer registration pattern
- ADR-0003 — SceneActManager: `request_transition()`, `has_flag()`, `set_flag()`, `get_current_act()`; **additive changes required**: `on_scene_loaded()`, `on_scene_load_failed()`, `scene_transition_complete`, `scene_transition_failed`
- ADR-0004 — NpcSystem: `get_characters_at_location()` for travel-screen presence hints
- `design/gdd/location-navigation.md` — full system specification; flag API calls in GDD use two-arg form — update to single-key form consistent with ADR-0003
