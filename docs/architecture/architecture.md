# Blue Chip and Bullsh*t — Master Architecture

## Document Status

- **Version**: 1 (draft — in progress)
- **Last Updated**: 2026-05-24
- **Engine**: Godot 4.7 (target, ~June 2026 release)
- **GDDs Covered**: Dialogue, Artwork, NPC/Character, Scene/Act, Location/Navigation, Loft/Wall, Show Outcome, Save/Load, UI System (all 9 MVP GDDs)
- **ADRs Referenced**: ADR-0001 (Dialogue), ADR-0002 (Save/Load)
- **Technical Director Sign-Off**: 2026-05-24 — **APPROVED WITH CONDITIONS**
  - Condition 1: Write ADR-0003 (Scene/Act), ADR-0004 (NPC/Character), ADR-0005 (Artwork) — Foundation ADRs must be Accepted before any implementation stories begin
  - Condition 2: Update ADR-0001 + ADR-0002 engine version stamp 4.6 → 4.7
  - Condition 3: Resolve OQ-5 (EC-UI-02 duplicate transition guard) before Save/Load implementation sprint
- **Lead Programmer Feasibility**: N/A (lean mode — skipped per production/review-mode.txt)

---

## Engine Knowledge Gap Summary

| Domain | Risk | Impact |
|---|---|---|
| UI / Control nodes | HIGH | Dual-focus system (4.6): mouse and keyboard focus are separate. All Control-based surfaces must be tested with both input methods. `grab_focus()` only affects keyboard/gamepad. |
| Rendering | MEDIUM | `Texture2D` → `Texture` in shader params (4.4). D3D12 default on Windows (4.6). Blot transition shader must use `Texture` uniform type. |
| Core / FileAccess | MEDIUM | `FileAccess.store_string()` returns `bool` (4.4+, was `void`). Covered in ADR-0002. |
| GDScript | MEDIUM | `Dictionary[String,Variant]` typed (4.4+). `duplicate_deep()` (4.5+). Both confirmed in ADRs. |
| Audio | LOW | No breaking changes 4.4–4.6. Bus-based patterns stable. |

**4.7 note**: VERSION.md confirms 4.7 is a stabilization release — no breaking API changes from 4.6. All 4.6 patterns carry forward.

---

## System Layer Map

```
┌────────────────────────────────────────────────────────────┐
│  PRESENTATION LAYER                                        │
│  UI System (all overlay surfaces, travel, blot, cursor)    │
├────────────────────────────────────────────────────────────┤
│  FEATURE LAYER                                             │
│  Show Outcome System                                       │
│  Loft / Wall Arrangement System                            │
├────────────────────────────────────────────────────────────┤
│  CORE LAYER                                                │
│  Dialogue System                                           │
│  Location / Navigation System                              │
├────────────────────────────────────────────────────────────┤
│  FOUNDATION LAYER                                          │
│  Scene / Act System          (world_state owner)           │
│  NPC / Character System      (character registry)          │
│  Artwork System              (artwork catalog)             │
│  Save / Load System          (persistence infrastructure)  │
│  GameCoordinator             (signal mediator, root node)  │
├────────────────────────────────────────────────────────────┤
│  PLATFORM LAYER                                            │
│  Godot 4.7 engine API surface                              │
└────────────────────────────────────────────────────────────┘
```

### Layer Assignment Rationale

| System | Layer | Reason |
|---|---|---|
| Artwork System | Foundation | Pure data catalog, no dependencies; single read API |
| NPC / Character System | Foundation | Character registry; all systems referencing a named person depend on this |
| Scene / Act System | Foundation | Owns `world_state` (shared global state); manages act lifecycle |
| Save / Load System | Foundation | Infrastructure; all systems register serializers at startup |
| GameCoordinator | Foundation | Root scene node; mediates all Autoload signal connections |
| Dialogue System | Core | Depends on NPC/Character (IDs), Save/Load (DialogueMemory) |
| Location / Navigation | Core | Depends on Scene/Act (transitions), NPC/Character (availability) |
| Loft / Wall Arrangement | Feature | Depends on Artwork (ownership), NPC/Character (loft reactions) |
| Show Outcome System | Feature | Depends on Dialogue (world_state, trust), Loft/Wall (WallSnapshot), Scene/Act |
| UI System | Presentation | Surfaces all systems; consumes from every layer |

### Autoload Load Order

(Godot Project Settings → Autoloads — must be in this order top-to-bottom)

1. `SaveSystem` — first; all other Autoloads call `register_serializer()` in `_ready()`
2. `SceneActManager` — global world_state must be ready before others
3. `ArtworkCatalog` — read-only; others may read on their `_ready()`
4. `DialogueManager` — registers `dialogue_memory` serializer
5. `ArtworkCatalog` — registers `artwork_catalog` serializer (ownership + discovery state)
6. `LocationManager` — registers `location_manager` serializer
7. `ShowOutcomeManager` — registers `show_outcome` + `show_interest_state` serializers (two keys)
8. `WallArrangementManager` — registers `wall_arrangement` serializer (slot layout)

**NpcSystem** and **GameCoordinator** are scene nodes in the root game scene (not Autoloads). NpcSystem registers the `npc_state` serializer in its `_ready()`, which runs after all Autoloads are ready and after GameCoordinator has connected signals.

---

## Module Ownership

### Foundation Layer

#### SaveSystem (Autoload)

| | |
|---|---|
| **Owns** | Save file at `user://save/game.json`; serializer registry `_serializers: Dictionary`; is_saving state |
| **Exposes** | `register_serializer(key, serialize_fn, deserialize_fn)`, `save_game() -> bool`, `load_game() -> bool`, `has_save() -> bool`, `delete_save()`, signals: `save_completed`, `load_completed`, `save_failed(reason)`, `load_failed(reason)` |
| **Consumes** | Nothing — SaveSystem is agnostic of all game systems by design |
| **Engine APIs** | `FileAccess.open()`, `FileAccess.store_string()` ⚠️ bool return ≥4.4 (MEDIUM risk — verified ADR-0002), `FileAccess.get_open_error()`, `DirAccess.open()`, `DirAccess.make_dir_recursive()`, `DirAccess.rename()`, `DirAccess.remove()`, `JSON.stringify()`, `JSON.parse_string()`, `Time.get_datetime_string_from_system()` |

#### SceneActManager (Autoload)

| | |
|---|---|
| **Owns** | `_world_state: Dictionary[String, Variant]`; `current_act: int` (1–5); `Array[ActDefinition]`; `_advancement_ready_fired: bool`; bark rotation cursor state |
| **Exposes** | `set_flag(event, entity, value)`, `has_flag(event, entity)`, `get_flag_value(event, entity)`, `clear_flag(event, entity)`, `get_current_act_definition() -> ActDefinition`, `get_acts_until_departure(npc_id) -> int`, `act_show_completed(show_type_id, outcome_quality)`, `request_transition(scene_path)`, `cleanup_expired_show_flags()`, signals: `act_boundary_entered`, `scene_transition_requested`, `act_advancement_ready` |
| **Consumes** | Show Outcome System (called by `act_show_completed` from ShowOutcomeManager) |
| **Engine APIs** | `Resource` (ActDefinition, FlagAssignment, SceneDefinition, SceneInteractable), `@export_range` on ActDefinition fields, `StringName` for all flag keys |

#### ArtworkCatalog (Autoload)

| | |
|---|---|
| **Owns** | `_catalog: Dictionary[String, ArtworkItem]`; all ArtworkItem runtime state fields (`ownership_state`, `discovery_state`, `wall_slot_id`, `hung_in_act`, `price_paid`, etc.) |
| **Exposes** | `get_artwork(id: String) -> ArtworkItem`, `set_ownership_state(id, state)`, `set_discovery_state(id, state)` (called only by Acquisition System and Loft/Wall), `get_all_displayed() -> Array[ArtworkItem]`; serializer registration for `artwork_catalog` key |
| **Consumes** | SceneActManager (reads `current_act` for `hung_in_act` writes); SaveSystem (registers serializer) |
| **Engine APIs** | `JSON.parse_string()`, `FileAccess.get_file_as_string()`, `RefCounted` (ArtworkItem as typed data class) |

#### NpcSystem (Root scene node — NOT Autoload)

| | |
|---|---|
| **Owns** | `_catalog: Dictionary[String, CharacterDefinition]`; `_runtime_state: Dictionary[String, NpcRuntimeState]` (is_permanently_departed and runtime-divergent fields) |
| **Exposes** | `get_character(npc_id: StringName) -> CharacterDefinition`, `get_characters_at_location(location_id, current_act) -> Array[StringName]`, `set_permanently_departed(npc_id)`, `is_permanently_departed(npc_id) -> bool`, `get_loft_reactions(npc_id) -> Array[LoftReaction]`; serializer registration for `npc_state` key |
| **Consumes** | SceneActManager (reads `current_act`); SaveSystem (registers `npc_state` serializer in `_ready()` after all Autoloads are ready) |
| **Engine APIs** | `JSON.parse_string()`, `RefCounted` (CharacterDefinition extends RefCounted — reference-stable on catalog replacement at act boundary) |

**Why not Autoload**: NpcSystem's `_ready()` calls `SaveSystem.register_serializer()`. As a root scene node, it always runs after all Autoloads are ready — avoiding the Autoload ordering dependency documented in the NPC/Character GDD (TR-NPC-006).

#### GameCoordinator (Root scene node — NOT Autoload)

| | |
|---|---|
| **Owns** | Signal connection wiring between all Autoloads; show-active guard logic |
| **Exposes** | `game_initialized(is_new_game: bool)` signal |
| **Consumes** | SaveSystem, SceneActManager, DialogueManager, ShowOutcomeManager, WallArrangementManager (connects to their signals) |
| **Engine APIs** | `CONNECT_ONE_SHOT` flag for one-time lambda connections (scene transition save ordering) |

---

### Core Layer

#### DialogueManager (Autoload)

| | |
|---|---|
| **Owns** | `_state: DialogueState` (8-state machine); active `DialogueSession`; `DialogueMemory` resource (all NPC trust, flags, session results, world_state writes) |
| **Exposes** | `start_session(npc_id: String)`, `select_choice(choice_index: int)`, `advance_beat()`, `get_current_beat() -> DialogueBeat`, `clamp_rotation_indices()` (EC-SAVE-10); signals: `session_started`, `session_completed`, `beat_changed`, `choice_resolved`, `trust_changed` |
| **Consumes** | NpcSystem (character definitions, trust_baseline, interstitial lines); SaveSystem (registers `dialogue_memory` serializer); SceneActManager (reads/writes world_state) |
| **Engine APIs** | `JSON.parse_string()` (session files), `FileAccess.get_file_as_string()`, `Resource.duplicate_deep()` ⚠️ (4.5+, MEDIUM risk — required for nested Resource copy; verified ADR-0001) |

#### LocationManager (Autoload)

| | |
|---|---|
| **Owns** | `_registry: Dictionary[StringName, LocationDefinition]`; `current_location_id: StringName`; `_state: LocationState` (IDLE_AT_LOCATION, TRANSITIONING) |
| **Exposes** | `travel_to(location_id: StringName) -> bool`, `get_available_locations() -> Array[LocationDefinition]`, `get_current_location() -> LocationDefinition`; signals: `location_travel_started`, `location_arrived`, `first_location_visit` |
| **Consumes** | SceneActManager (availability checks via `has_flag`, `current_act`, `request_transition`); NpcSystem (`get_characters_at_location` for travel card NPC hints) |
| **Engine APIs** | `Resource` (LocationDefinition extends Resource, authored as `.tres`) |

---

### Feature Layer

#### WallArrangementManager (Autoload)

| | |
|---|---|
| **Owns** | `_slots: Dictionary[StringName, PlacementSlot]`; slot occupancy state |
| **Exposes** | `place_artwork(artwork_id, slot_id) -> bool`, `remove_artwork(artwork_id) -> bool`, `get_wall_snapshot() -> WallSnapshot`, `validate_slot_ids()` (EC-SAVE-10), `clear_sold_artwork_flags()` (EC-SAVE-10); signals: `artwork_placed`, `artwork_removed`, `arrangement_changed` |
| **Consumes** | ArtworkCatalog (reads dimensions, ownership_state; writes state transitions); NpcSystem (requests `loft_reactions` during NPC visit); SceneActManager (`current_act` for `hung_in_act`) |
| **Engine APIs** | `Resource` (PlacementSlot, WallSnapshot — typed data objects) |

#### ShowOutcomeManager (Autoload)

| | |
|---|---|
| **Owns** | `_state: ShowState` (IDLE, HOSTING, RESOLVING); active `ShowDefinition`; featured beat queue; `show_interest_state` data |
| **Exposes** | `host_show(show_type_id: StringName) -> bool`, `is_in_state(state: ShowState) -> bool`; signals: `act_show_completed` |
| **Consumes** | WallArrangementManager (`get_wall_snapshot()`); SceneActManager (reads world_state, calls `act_show_completed()` after resolution, reads `current_act`); ArtworkCatalog (curse state, artwork metadata); NpcSystem (NPC availability for attendance) |
| **Engine APIs** | `Resource` (ShowDefinition, ShowReaction, WalkInEntry, WallSnapshot) |

---

### Presentation Layer

#### UISystem (scene nodes in active/persistent overlay scene — NOT Autoload)

| | |
|---|---|
| **Owns** | All CanvasLayer nodes (20/30/35/40/50); cursor state machine; blot transition state |
| **Exposes** | No public API — driven entirely by signals from game systems |
| **Consumes** | LocationManager (travel screen, nameplate triggers, `suppress_nameplate_on_return`); DialogueManager (`beat_changed`, `session_completed` → DialogueScreen); ShowOutcomeManager (show night screen); SaveSystem (`save_completed`/`save_failed`/`load_failed` → save/load modals); SceneActManager (`scene_transition_requested` → blot overlay); WallArrangementManager (loft UI, artwork placement); ArtworkCatalog (artwork inspection, discovery-state gating) |
| **Engine APIs** | `CanvasLayer` (layers 20/30/35/40/50), `Control` nodes (all interactive surfaces), ⚠️ dual-focus (4.6, HIGH risk — test with both mouse and keyboard), `Tween` (blot transition, cursor), `RichTextLabel` ⚠️ drag-selection fixed in 4.6.2 (safe to use for dialogue text) |

---

### Dependency Diagram

```
PLATFORM ─────────────────────────────────────────────────────
    ↑
FOUNDATION
  SaveSystem ←── (all modules register serializers in _ready())
  SceneActManager ── world_state ──→ (all modules read/write via API)
  ArtworkCatalog ────────────────→ Feature + Core readers
  NpcSystem ─────────────────────→ Core + Feature readers
  GameCoordinator ── (wires all signal connections)
    ↑
CORE
  DialogueManager ←── NpcSystem, SceneActManager, SaveSystem
  LocationManager ←── SceneActManager, NpcSystem
    ↑
FEATURE
  WallArrangementManager ←── ArtworkCatalog, NpcSystem, SceneActManager
  ShowOutcomeManager ←── WallArrangementManager, SceneActManager,
                          ArtworkCatalog, NpcSystem
    ↑
PRESENTATION
  UISystem ←── (all above — read-only; driven by signals)
```

---

## Data Flow

### 3.1 Frame Update Path

This is an event-driven point-and-click game. No per-frame game logic exists. The effective "update path" is:

**Input → Signal → State Change → UI Refresh**

```
Player clicks hotspot
  → InputEventMouseButton (unhandled_input on scene node)
  → SceneInteractable._on_clicked()
  → SceneActManager.set_flag(&"location.interacted", object_id) [optional]
  → Bark selected from trust band → UISystem: bark card (CanvasLayer 20)

Player initiates dialogue
  → SceneInteractable._on_clicked() [or Talk button]
  → DialogueManager.start_session(npc_id)
  → session_started emitted → UISystem: DialogueScreen appears
  → beat_changed emitted on each advance → UISystem: updates text/choices
```

All cross-system communication is signal-based or via explicit method calls. No shared mutable state except world_state (owned by SceneActManager, accessed via public API only).

### 3.2 Signal / Event Path

Three communication mechanisms, in order of preference:

1. **Signals** (push): emitter fires → listeners react — used for all async events
2. **Method calls** (pull): caller invokes a well-defined public method — used when result is needed synchronously
3. **world_state flags** (shared read-only poll): systems write flags via SceneActManager API; others read via `has_flag()` / `get_flag_value()`

**Key signal flows:**

```
DialogueManager.session_completed
  → GameCoordinator → if not show_active: SaveSystem.save_game()

SceneActManager.scene_transition_requested(scene_path)
  → GameCoordinator:
      SaveSystem.save_completed.connect(λ change_scene_to_file, ONE_SHOT)
      SaveSystem.save_game()
  → UISystem: blot overlay expands on scene_transition_requested

LocationManager.location_arrived(location_id)
  → UISystem: nameplate fires (suppressed if suppress_nameplate_on_return)

ShowOutcomeManager.act_show_completed
  → SceneActManager.act_show_completed() [method call]
  → SaveSystem.save_game() via GameCoordinator
  → UISystem: act transition surface
```

**Invariant**: No Autoload holds a direct `get_node()` reference into the active scene. All scene-layer communication flows through UISystem's signal connections, established on scene load.

### 3.3 Save / Load Path

**Save (synchronous, ~5ms estimated at full NPC roster):**
```
[Trigger fires] → GameCoordinator → SaveSystem.save_game()
  → serialize each registered key in order:
      "dialogue_memory"     ← DialogueMemory.serialize()
      "scene_act"           ← SceneActManager.serialize()
      "npc_state"           ← NpcSystem.serialize()
      "artwork_catalog"     ← ArtworkCatalog.serialize()
      "location_manager"    ← LocationManager.serialize()
      "wall_arrangement"    ← WallArrangementManager.serialize()
      "show_outcome"        ← ShowOutcomeManager.serialize() [part 1]
      "show_interest_state" ← ShowOutcomeManager.serialize() [part 2]
  → JSON.stringify() → FileAccess.store_string() → atomic rename
  → save_completed.emit()
```

**Load:**
```
Game start → SaveSystem.load_game()
  → JSON.parse_string() → version check
  → deserialize each key → systems restore runtime state
  → load_completed.emit()
  → GameCoordinator._on_load_completed() — 4-step cleanup (EC-SAVE-10):
      1. SceneActManager.cleanup_expired_show_flags()
      2. WallArrangementManager.validate_slot_ids()
      3. DialogueManager.clamp_rotation_indices()
      4. WallArrangementManager.clear_sold_artwork_flags()
  → systems transition to IDLE
```

**Authored data is never serialized** — character JSON, artwork JSON, session JSON, ActDefinition .tres files are re-read from disk on load. Only runtime state (what changed during play) goes into the save file.

### 3.4 Initialisation Order

```
1. Autoloads (in registered order):
   SaveSystem          → ready (waits for registrations)
   SceneActManager     → loads ActDefinition .tres resources
   ArtworkCatalog      → loads artwork JSON catalog
   DialogueManager     → registers "dialogue_memory" serializer
   ArtworkCatalog      → registers "artwork_catalog" serializer
   LocationManager     → registers "location_manager" serializer
   ShowOutcomeManager  → registers "show_outcome" + "show_interest_state" serializers
   WallArrangementManager → registers "wall_arrangement" serializer

2. Root game scene:
   GameCoordinator     → wires all save triggers and cleanup connections
   NpcSystem           → loads character JSON; registers "npc_state" serializer

3. GameCoordinator fires game_initialized(is_new_game: bool):
   new game path  → SaveSystem.save_game() [initial save before first input]
   load path      → SaveSystem.load_game() → deserialization + cleanup

4. First scene renders; UISystem connects its signal listeners
```

**Threading**: All I/O is synchronous on the main thread. Scene transitions block on `save_completed`. At current scope (~50 KB estimated), this is acceptable. If save file grows beyond ~100 KB at content-complete milestone, move to async write via `Thread` (see ADR-0002 risk mitigation).

---

## API Boundaries

All interfaces written in GDScript pseudocode. Types use Godot 4.x conventions.

### SceneActManager → all systems (world_state)

```gdscript
SceneActManager.set_flag(event: StringName, entity: StringName = &"", value: float = 0.0) -> void
SceneActManager.has_flag(event: StringName, entity: StringName = &"") -> bool
SceneActManager.get_flag_value(event: StringName, entity: StringName = &"") -> float
SceneActManager.clear_flag(event: StringName, entity: StringName = &"") -> void
# Invariants: event != &"" (asserted); value >= 0.0 (asserted)
# Key format: domain.event_name[.entity_id]
```

### SaveSystem → all systems (serializer registration)

```gdscript
SaveSystem.register_serializer(
    key: String,
    serialize_fn: Callable,    # () -> Dictionary
    deserialize_fn: Callable   # (Dictionary) -> void
) -> void
# Invariants: key must be unique (duplicate asserts in debug); must be called in _ready()
```

### ArtworkCatalog → all readers

```gdscript
ArtworkCatalog.get_artwork(id: String) -> ArtworkItem          # null if not found
ArtworkCatalog.get_all_displayed() -> Array[ArtworkItem]
# Write API — Acquisition System and Loft/Wall only:
ArtworkCatalog.set_ownership_state(id: String, state: ArtworkOwnershipState) -> void
ArtworkCatalog.set_discovery_state(id: String, state: ArtworkDiscoveryState) -> void
# Invariants: write methods must not be called from Presentation layer
```

### NpcSystem → Core / Feature layers

```gdscript
NpcSystem.get_character(npc_id: StringName) -> CharacterDefinition  # null if not found
NpcSystem.get_characters_at_location(location_id: StringName, current_act: int) -> Array[StringName]
NpcSystem.set_permanently_departed(npc_id: StringName) -> void      # irreversible
NpcSystem.is_permanently_departed(npc_id: StringName) -> bool
NpcSystem.get_loft_reactions(npc_id: StringName) -> Array[LoftReaction]
```

### DialogueManager → UISystem / downstream systems

```gdscript
DialogueManager.start_session(npc_id: String) -> void
DialogueManager.select_choice(choice_index: int) -> void   # no-op outside AWAITING_CHOICE
DialogueManager.advance_beat() -> void                     # no-op outside NARRATING
DialogueManager.get_current_beat() -> DialogueBeat         # null if no active session

signal session_started(npc_id: String, session_id: String)
signal session_completed(npc_id: String, session_id: String, result: Dictionary)
signal beat_changed(beat: DialogueBeat)
signal choice_resolved(choice: DialogueChoice, was_locked: bool)
signal trust_changed(npc_id: String, old_value: int, new_value: int)
# Invariant: DialogueManager never calls get_node() into the active scene
```

### LocationManager → UISystem / navigation

```gdscript
LocationManager.travel_to(location_id: StringName) -> bool  # false if unavailable/TRANSITIONING
LocationManager.get_available_locations() -> Array[LocationDefinition]  # always fresh LOC-1 check
LocationManager.get_current_location() -> LocationDefinition

signal location_travel_started(destination_id: StringName)
signal location_arrived(location_id: StringName)
signal first_location_visit(location_id: StringName)
# Invariant: no queuing — travel_to returns false immediately if TRANSITIONING
```

### WallArrangementManager → UISystem / ShowOutcomeManager

```gdscript
WallArrangementManager.place_artwork(artwork_id: StringName, slot_id: StringName) -> bool
# false if: slot occupied | dimensions don't fit | artwork not OWNED_STORAGE
WallArrangementManager.remove_artwork(artwork_id: StringName) -> bool
# false if: artwork not in a slot
WallArrangementManager.get_wall_snapshot() -> WallSnapshot  # immutable snapshot

signal artwork_placed(artwork_id: StringName, slot_id: StringName, placement_type: StringName)
signal artwork_removed(artwork_id: StringName)
signal arrangement_changed
# Invariant: WallSnapshot is immutable — callers must not modify its contents
```

### ShowOutcomeManager → SceneActManager / SaveSystem

```gdscript
ShowOutcomeManager.host_show(show_type_id: StringName) -> bool
# false if: min artworks not met | already HOSTING/RESOLVING | show already hosted this act
ShowOutcomeManager.is_in_state(state: ShowOutcomeManager.State) -> bool  # side-effect-free

signal act_show_completed
# Invariant: act_show_completed fires exactly once per show, after ALL state writes complete
```

### Engine API Version Summary

| API | Version | Risk | Verified |
|---|---|---|---|
| `FileAccess.store_string()` bool return | 4.4+ | MEDIUM | ✅ ADR-0002 |
| `Resource.duplicate_deep()` | 4.5+ | MEDIUM | ✅ ADR-0001 |
| `Dictionary[K,V]` typed | 4.4+ | MEDIUM | ✅ GDD work |
| UI dual-focus (mouse ≠ keyboard focus) | 4.6+ | HIGH | ⚠️ Must verify during UISystem implementation |
| `RichTextLabel` drag-select fix | 4.6.2+ | LOW | ✅ engine reference |
| `DirAccess.make_dir_recursive()` (virtual path) | 4.x | MEDIUM | ✅ ADR-0002 |
| `CONNECT_ONE_SHOT` lambda connections | 4.x | LOW | ✅ stable |

---

## ADR Audit

### Quality Check

| ADR | Engine Compat | Version Stamped | GDD Linkage | Conflicts | Valid for 4.7 |
|---|---|---|---|---|---|
| ADR-0001: Dialogue System | ✅ | 4.6 | ✅ (7 GDD requirements mapped) | None | ✅ 4.7 backward-compatible |
| ADR-0002: Save/Load System | ✅ | 4.6 | ✅ (10 GDD requirements mapped) | None | ✅ |

**Version note**: Both ADRs stamp 4.6; `VERSION.md` targets 4.7. Not a blocker — 4.7 has no breaking changes vs. 4.6. Update version stamp in both ADRs before authoring ADR-0003+.

**Circular dependency check**: ADR-0001 → (none). ADR-0002 → ADR-0001. No cycles.

### Traceability Coverage

| Coverage | Count |
|---|---|
| Requirements with ADR coverage ✅ | 22 |
| Requirements with no ADR coverage ❌ | 44 |
| Requirements blocked by undesigned GDD ⚠️ | 1 (TR-SO-007 — Economy GDD) |

**Foundation layer gap (critical)**: TR-ACT-001 through TR-ACT-009 — Scene/Act System has zero ADR coverage. This is the highest-priority gap. No Foundation-layer code may start until ADR-0003 exists.

Full gap list: TR-ART-001/002/003/004/005, TR-NPC-001/002/003/006/007, TR-ACT-001/002/003/004/005/006/008/009, TR-LOC-001/002/003/004/005/007, TR-LW-001/002/003/004/005, TR-SO-001/002/003/004/008, TR-UI-001/002/003/004/005/006/008/009/010/013/014/015.

---

## Required ADRs

### Must have before any coding starts (Foundation layer)

**ADR-0003: Scene/Act System Architecture**
Covers: TR-ACT-001, TR-ACT-002, TR-ACT-003, TR-ACT-004, TR-ACT-005, TR-ACT-006, TR-ACT-008, TR-ACT-009
Key decisions: SceneActManager Autoload, `world_state: Dictionary[String,Variant]`, ActDefinition/FlagAssignment/SceneDefinition/SceneInteractable Resource classes, flag namespace convention, act advancement gate logic, SceneActManager signal ownership.

**ADR-0004: NPC / Character System Architecture**
Covers: TR-NPC-001, TR-NPC-002, TR-NPC-003, TR-NPC-004, TR-NPC-006, TR-NPC-007
Key decisions: CharacterDefinition extends RefCounted, NpcSystem as root scene node (not Autoload), catalog JSON load pattern, loft_reactions integration contract with WallArrangementManager.

**ADR-0005: Artwork System Architecture**
Covers: TR-ART-001, TR-ART-002, TR-ART-003, TR-ART-004, TR-ART-005
Key decisions: ArtworkItem as RefCounted, ArtworkCatalog as Autoload, ownership/discovery state enums, cursed artwork event dispatch, JSON catalog load strategy.

### Must have before Core system implementation

**ADR-0006: Location / Navigation System Architecture**
Covers: TR-LOC-001, TR-LOC-002, TR-LOC-003, TR-LOC-004, TR-LOC-005, TR-LOC-007
Key decisions: LocationDefinition as Resource (.tres), LocationManager state machine, LOC-1 fresh-check evaluation, suppress_nameplate_on_return implementation, scene transition handshake with SceneActManager.

### Should have before Feature system implementation

**ADR-0007: Loft / Wall Arrangement System Architecture**
Covers: TR-LW-001, TR-LW-002, TR-LW-003, TR-LW-004, TR-LW-005
Key decisions: PlacementSlot as Resource, WallSnapshot as immutable struct, loft reaction evaluation pattern during NPC visit.

**ADR-0008: Show Outcome System Architecture**
Covers: TR-SO-001, TR-SO-002, TR-SO-003, TR-SO-004, TR-SO-008
Key decisions: ShowOutcomeManager state machine, ShowDefinition Resource, crasher encounter flow, ghost show path, financial resolution guard logic.

**ADR-0009: UI System Architecture**
Covers: TR-UI-001/002/003/004/005/006/008/009/010/013/014/015
Key decisions: CanvasLayer topology, UISystem as persistent overlay scene (not Autoload), dual-focus implementation pattern (4.6 HIGH risk), blot transition approach, cursor system.

### Can defer to implementation

- Update ADR-0001 and ADR-0002 engine version stamps from 4.6 → 4.7 (non-breaking maintenance)
- ADR for Economy System stubs (TR-SO-007) — deferred until Economy GDD authored (Vertical Slice)

---

## Architecture Principles

Derived from the game concept, GDDs, and technical preferences. These govern all technical decisions for this project.

**1. Signal-First, Reference-Never**: No Autoload holds a direct reference to any scene-tree node. All cross-layer communication uses signals (push) or well-defined public method calls (pull). Calling `get_node()` from an Autoload into the active scene is a code review failure.

**2. World-State Is the Game's Memory**: All game-meaningful shared state flows through `SceneActManager.world_state` via the set/has/get/clear_flag API. No system reads another system's internal data directly — it reads flags. This is what makes the save system simple: one dictionary, one serializer key.

**3. Authored Data Is Never Runtime Data**: Character definitions, artwork catalog, session JSON, ActDefinition resources — none of this goes in the save file. It lives on disk and is re-read on load. The save file contains only the delta from game start: what changed during play.

**4. Foundation Before Feature**: No Feature-layer code ships before Foundation-layer ADRs are Accepted. Scene/Act, NPC/Character, and Artwork systems are the load-bearing floor. Building Show Outcome on an unspecified floor is how architecture debt compounds.

**5. Pillar 4 in the Architecture (Flow Over Friction)**: Save must be invisible. Transitions must feel instant. No operation should block player input unnecessarily. Save is synchronous today; the architecture must support migrating to async `Thread` without redesigning the trigger system. Every new system interaction is evaluated against this principle before it ships.

---

## Open Questions

Must be resolved before the relevant layer is built.

| # | Question | Layer | Resolve Before |
|---|---|---|---|
| OQ-1 | Engine version stamp: ADR-0001 and ADR-0002 say Godot 4.6. Update both to 4.7 before authoring ADR-0003? (Non-breaking — 4.7 has no breaking changes vs 4.6.) | All | ADR-0003 |
| OQ-2 | UISystem lifecycle: persistent Autoload-style overlay scene (loaded once, never freed) vs. re-instantiated per game scene? Persistent avoids CanvasLayer z-fighting across transitions; re-instantiated is simpler but may have blot transition edge cases. | Presentation | ADR-0009 |
| OQ-3 | ArtworkItem: RefCounted (lighter, no @export) vs Resource (inspector support). Catalog is JSON-loaded so .tres authoring is not needed — RefCounted is preferred, but must populate all fields manually from parsed JSON. | Foundation | ADR-0005 |
| OQ-4 | NpcSystem root-scene lifecycle: if the root game scene is ever replaced, NpcSystem must re-register its serializer. Design a reinit path, or establish that the root scene is never replaced during a session. | Foundation | ADR-0004 |
| OQ-5 | EC-UI-02 (from ADR-0002): GameCoordinator should queue or guard against a duplicate `scene_transition_requested` firing while a save is in progress. Not yet addressed — document resolution before Save/Load implementation stories. | Foundation | Save/Load sprint |
