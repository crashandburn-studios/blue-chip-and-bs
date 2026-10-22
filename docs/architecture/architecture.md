# Blue Chip and Bullsh*t — Master Architecture

## Document Status

- **Version**: 3 (post-architecture-review-2026-05-26; ReputationSystem / ADR-0010 added 2026-10-22 — not yet re-reviewed)
- **Last Updated**: 2026-10-22
- **Engine**: Godot 4.7 (final)
- **GDDs Covered**: Dialogue, Artwork, NPC/Character, Scene/Act, Location/Navigation, Loft/Wall, Show Outcome, Save/Load, UI System (all 9 MVP GDDs) + Reputation System (Vertical Slice tier; revised 2026-10-21, In Review)
- **ADRs Referenced**: ADR-0001 (Dialogue), ADR-0002 (Save/Load), ADR-0003 (Scene/Act), ADR-0004 (NPC/Character), ADR-0005 (Artwork), ADR-0006 (Location/Navigation), ADR-0007 (Loft/Wall), ADR-0008 (Show Outcome), ADR-0009 (UI System) — all Accepted; ADR-0010 (Reputation System) — Proposed
- **Technical Director Sign-Off**: 2026-05-24 — APPROVED WITH CONDITIONS; all three conditions resolved by 2026-05-26:
  - ✅ Condition 1: ADR-0003, ADR-0004, ADR-0005 written and Accepted
  - ✅ Condition 2: ADR-0001 + ADR-0002 engine version stamp updated to 4.7
  - ✅ Condition 3: OQ-5 (EC-UI-02) resolved via ADR-0009 two-condition gate (ADR-0009 §Validation Criteria)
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
│  Reputation System            (derived standing, VS)       │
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
| Reputation System | Core (Vertical Slice tier) | Derived value: reads Dialogue trust, writes only its own `reputation.tier.*` flags; no system writes it. Same-layer one-way read of Dialogue, matching `systems-index.md` (ADR-0010) |
| Loft / Wall Arrangement | Feature | Depends on Artwork (ownership), NPC/Character (loft reactions) |
| Show Outcome System | Feature | Depends on Dialogue (world_state, trust), Loft/Wall (WallSnapshot), Scene/Act |
| UI System | Presentation | Surfaces all systems; consumes from every layer |

### Autoload Load Order

(Godot Project Settings → Autoloads — must be in this order top-to-bottom)

1. `SaveSystem` — first; all other Autoloads call `register_serializer()` in `_ready()`
2. `SceneActManager` — global world_state must be ready before others; registers `scene_act` serializer
3. `ArtworkCatalog` — registers `artwork_catalog` serializer (Layer C runtime state)
4. `DialogueManager` — registers `dialogue_memory` serializer
5. `LocationManager` — registers `location_manager` serializer
6. `ShowOutcomeManager` — registers `show_outcome` + `show_interest_state` serializers (two keys)
7. `WallArrangementManager` — registers `wall_arrangement` serializer (slot layout)
8. `ReputationSystem` — registers `reputation` serializer (history, last tier, checkpoint); receives ALL its dependencies from `GameCoordinator.configure(...)` after NpcSystem discovery — it does not touch `NpcSystem` in `_ready()` (ADR-0010; Vertical Slice tier)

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
| **Owns** | `_world_state: Dictionary[String, Variant]`; `current_act: int` (1–5); `Array[ActDefinition]`; `_pending_location_id: StringName`; bark rotation cursor state per (scene_id, npc_id) |
| **Exposes** | `set_flag(key: String, value: Variant)`, `has_flag(key: String)`, `get_flag_value(key: String)`, `clear_flag(key: String)`, `get_current_act() -> int`, `get_current_act_definition() -> ActDefinition`, `get_acts_until_departure(npc_id)`, `act_show_completed()`, `request_transition(location_id: String)`, `on_scene_loaded()`, `on_scene_load_failed()`, `cleanup_expired_show_flags()`, `get_next_bark(scene_id, npc_id)`, `reset_bark_rotation(scene_id, npc_id)`; signals: `scene_transition_requested(scene_path)`, `scene_transition_complete(location_id)`, `scene_transition_failed`, `act_boundary_entered(act_id: int)`, `flag_changed(key, value)`, `bark_triggered(npc_id, text, duration)` |
| **Consumes** | Show Outcome System (called by `act_show_completed` from ShowOutcomeManager) |
| **Engine APIs** | `Resource` (ActDefinition, FlagAssignment, SceneDefinition, SceneInteractable), `@export_range` on ActDefinition fields, `String` keys for `world_state` (NOT StringName — see ADR-0003 Alternative A rationale) |

#### ArtworkCatalog (Autoload)

| | |
|---|---|
| **Owns** | `_catalog: Dictionary[String, ArtworkItem]`; all ArtworkItem Layer C runtime state fields (`ownership_state`, `discovery_state`, `wall_slot_id`, `hung_in_act`, `price_paid`, `market_value`, `acquired_in_act`, `curse_revealed`, `curse_triggered`, `current_location`) |
| **Exposes** | `get_artwork(id: String) -> ArtworkItem`, `get_artworks_at_location(location_id)`, `get_owned_displayed() -> Array[ArtworkItem]`, `get_all_ids()`, `is_valid_artwork_id(id)`, `get_curse_magnitude_sum(artwork_ids) -> int`, `mark_artwork_sold(artwork_id)` (single-writer for `ownership_state = SOLD`); other Layer C field writes by owning systems via `get_artwork(id).field = value` (no centralized write methods — see ADR-0005 Alternative C); serializer registration for `artwork_catalog` key |
| **Consumes** | SceneActManager (reads `current_act` for `hung_in_act` writes); SaveSystem (registers serializer); NpcSystem (`is_valid_npc_id` at catalog load for `artist_id` validation) |
| **Engine APIs** | `JSON.parse_string()`, `FileAccess.get_file_as_string()`, `RefCounted` (ArtworkItem as typed data class) |

#### NpcSystem (Root scene node — NOT Autoload)

| | |
|---|---|
| **Owns** | `_catalog: Dictionary[String, CharacterDefinition]`; `_catalog_reload_count: int`; per-NPC `is_permanently_departed` runtime override |
| **Exposes** | `get_character(npc_id: String) -> CharacterDefinition`, `get_character_location(npc_id, act) -> String`, `get_characters_at_location(location_id, act) -> Array[String]`, `is_valid_npc_id(npc_id)`, `is_character_departed(npc_id)`, `get_characters_by_role(role) -> Array[CharacterDefinition]`, `set_permanently_departed(npc_id)` (deserializer only); read-only property `catalog_reload_count`; signal: `character_definition_reloaded(npc_id)`; loft/show reactions accessed via `get_character(npc_id).loft_reactions` / `.show_reactions` / `.trust_band_barks`; serializer registration for `npc_state` key |
| **Consumes** | SceneActManager (`has_flag()` for availability window evaluation, NPC-1 formula); SaveSystem (registers `npc_state` serializer in `_ready()` after all Autoloads are ready) |
| **Engine APIs** | `JSON.parse_string()`, `RefCounted` (CharacterDefinition extends RefCounted — reference-stable on catalog replacement at act boundary, per EC-15), `add_to_group("npc_system")` + deferred subscriber pattern `await get_tree().process_frame` |

**Why not Autoload**: NpcSystem's `_ready()` calls `SaveSystem.register_serializer()`. As a root scene node, it always runs after all Autoloads are ready — avoiding the Autoload ordering dependency documented in the NPC/Character GDD (TR-NPC-006).

#### GameCoordinator (Root scene node — NOT Autoload; formally defined in ADR-0009)

| | |
|---|---|
| **Owns** | Signal connection wiring between all Autoloads and UIManager; show-active guard logic; `_pending_scene_path: String`; two-condition transition gate (`_blot_mid_hold_reached`, `_save_complete_for_transition`); `_scene_container: Node` reference; UIManager persistent reference |
| **Exposes** | `game_initialized(is_new_game: bool)` signal; `set_settings_paused(paused: bool)` (wraps `get_tree().paused`); transition coordination via signal handlers (`_on_transition_requested`, `_on_blot_mid_hold`, `_on_save_completed`, `_on_save_failed`, `_on_scene_transition_complete`) |
| **Consumes** | SaveSystem (`save_completed`, `save_failed`), SceneActManager (`scene_transition_requested`, `scene_transition_complete`), DialogueManager (`session_completed`), ShowOutcomeManager (`act_show_completed`), WallArrangementManager (`arrangement_changed`), UIManager (`blot_mid_hold`). **Reputation wiring (ADR-0010)**: calls `ReputationSystem.configure(...)` after NpcSystem discovery; handler methods (never `Callable.bind()`) map `DialogueManager.trust_changed` → `mark_dirty()`, `session_completed` → `recompute(&"session")` (before `save_game()`), `ShowOutcomeManager.show_resolved` → `recompute(&"show")` (before `act_show_completed()`), `game_initialized(true)` → `recompute(&"init")`, act advance → `set_act_checkpoint()`, and `load_completed` → `recompute(&"load")` as EC-SAVE-10 step 5 |
| **Engine APIs** | `load(path).instantiate() + add_child()` (SceneContainer pattern — `change_scene_to_file()` is NOT used; would destroy main.tscn including GameCoordinator and UIManager); `queue_free()` on previous scene; `CONNECT_ONE_SHOT` flag for one-time lambda connections |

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
| **Owns** | `_registry: Dictionary[StringName, LocationDefinition]`; `current_location_id: StringName`; `_state: State` (IDLE_AT_LOCATION, TRANSITIONING — never persisted, EC-L8); `_visited_this_session: Dictionary[StringName, bool]` (session-only nameplate suppression) |
| **Exposes** | `travel_to(id: StringName) -> bool`, `get_location(id) -> LocationDefinition`, `get_available_locations(act) -> Array[LocationDefinition]`, `is_location_available(id, act)`, `is_valid_location_id(id)`, `get_current_location() -> LocationDefinition`, `get_distance(id_a, id_b) -> float`, `is_serendipity_active(id)`; signals: `location_travel_started(destination_id)`, `location_arrived(location_id)`, `first_location_visit(location_id)` |
| **Consumes** | SceneActManager (availability checks via `has_flag`, `get_current_act`, `request_transition`; listens to `scene_transition_complete` / `scene_transition_failed`); NpcSystem (`get_characters_at_location` for travel card NPC hints) |
| **Engine APIs** | `Resource` (LocationDefinition extends Resource, authored as `.tres`), `DirAccess.get_files_at()` for catalog scan (export preset must include `assets/data/locations/*.tres`) |

#### ReputationSystem (Autoload #8 — Vertical Slice tier; ADR-0010, Proposed)

| | |
|---|---|
| **Owns** | `_weights: Dictionary[String, float]` (from `assets/data/reputation/npc_weights.json`); cached `_score: float` (never exposed, never saved); `_tier: StringName`; `_checkpoint_score`; `_history: Array[ReputationEntry]` (persisted); `_dirty`, `_recomputing`, `_configured` flags; the `reputation.tier.*` world_state flag family (exactly one present) |
| **Exposes** | `configure(trust_reader, met_checker, id_validator, act_provider, flag_setter, flag_clearer, weights_override)` (idempotent), `mark_dirty()`, `recompute(reason: StringName)`, `set_act_checkpoint()`, `get_reputation_tier() -> StringName` (`dismissed` / `unknown` / `respected` / `renowned`), `get_reputation_trend() -> StringName` (`rising` / `steady` / `falling`). No method returns the raw score |
| **Consumes** | Nothing directly: every dependency is an injected `Callable` bound by GameCoordinator — `DialogueMemory.get_trust`, `SceneActManager.has_flag("npc.introduced.<id>")`, `get_current_act()`, `set_flag` / `clear_flag`, `NpcSystem.is_valid_npc_id` (used once, inside `configure()`); SaveSystem (registers the `reputation` serializer in `_ready()`) |
| **Engine APIs** | `JSON.parse_string()` + `FileAccess` (weights file; all JSON numbers parse as float), `Callable.call()` / `is_valid()`, `RefCounted` (`ReputationEntry`), `roundi()` for integer-milli tier comparison. No `class_name` (Autoload name constraint). Export preset must include `assets/data/reputation/*.json` |

---

### Feature Layer

#### WallArrangementManager (Autoload)

| | |
|---|---|
| **Owns** | `_slots: Dictionary[StringName, PlacementSlot]`; PlacementSlot Layer B runtime state (`current_artwork_id`, `hung_in_act`); `_fired_unlocks: Dictionary[StringName, bool]` (clue_id → fired); `_per_act_fired: Dictionary[StringName, Dictionary]` (npc_id → per-act fired conditions) |
| **Exposes** | `place_artwork(artwork_id, slot_id) -> bool`, `remove_artwork(artwork_id) -> bool`, `can_place(artwork_id, slot_id) -> bool`, `build_snapshot() -> WallSnapshot`, `get_placement_state() -> Dictionary[StringName, StringName]`, `get_slot(slot_id)`, `get_slot_for_artwork(artwork_id)`, `evaluate_loft_reactions(npc_id)` (called on NPC arrival — handles both reactions and arrangement-clue unlocks), `validate_slot_ids()` (EC-SAVE-10), `clear_sold_artwork_flags()` (EC-SAVE-10); signals: `artwork_placed(artwork_id, slot_id, placement_type)`, `artwork_removed(artwork_id)` |
| **Consumes** | ArtworkCatalog (reads dimensions/ownership_state; writes Layer C fields `wall_slot_id`, `ownership_state`, `hung_in_act` directly via `get_artwork()`); NpcSystem (reads `get_character(npc_id).loft_reactions` during arrival); SceneActManager (`get_current_act`, `has_flag` for movement temperature flags `scene_temp_positive.*` / `scene_temp_negative.*`, `set_flag` for unlock writes) |
| **Engine APIs** | `Resource` (PlacementSlot with @export Layer A + plain-var Layer B), `RefCounted` (LoftReaction, ArrangementClue, WallSnapshot — JSON-loaded inside CharacterDefinition / ArtworkItem), `DirAccess.get_files_at()` for slot scan (export preset must include `assets/data/loft/*.tres`) |

#### ShowOutcomeManager (Autoload)

| | |
|---|---|
| **Owns** | `_show_state: ShowState` (INACTIVE, HOSTING, RESOLVING, COMPLETED); active `ShowDefinition`; `_fired_once_reactions: Dictionary[StringName, bool]` (persisted); `_last_show_artwork_ids: Dictionary[StringName, int]` (persisted); `_last_show_had_controversy: bool` (defaults true — one free safe show per GDD Rule 12); `_show_hosted_this_act: bool`; `_show_interest_metadata: Dictionary[String, Dictionary]` (per-flag `created_act` for expiry cleanup) |
| **Exposes** | `can_host_show() -> bool`, `is_hosted_this_act() -> bool`, `get_invite_list() -> Array[StringName]`, `begin_show()` (INACTIVE → HOSTING), `get_show_state() -> ShowState`, `set_show_interest(npc_id, artwork_id, snapshot_market_value)`, `clear_show_interest(npc_id, artwork_id)`; signals: `show_night_started(show_type_id, ambient_state)`, `featured_beat_started(npc_id, dialogue_session_id)`, `show_resolved(outcome_quality, show_type_id)` |
| **Consumes** | WallArrangementManager (`build_snapshot()`); SceneActManager (reads world_state, calls `act_show_completed()` after resolution, `get_current_act`, `has_flag`, `set_flag`); ArtworkCatalog (curse state, artwork metadata, `mark_artwork_sold()` for SOLD transitions); NpcSystem (`get_character(npc_id).show_reactions`, `.trust_band_barks`, `.decline_trust_threshold`); LocationManager (`current_location_id` for `can_host_show()` loft precondition); EconomySystem stub (`add_cash`, `deduct_cash`, `apply_show_multiplier`); DialogueMemory (`set_trust` — the only way a show moves reputation). **No ReputationSystem interface** (stub and `add_reputation_delta` removed 2026-10-22, ADR-0008/0010): `show_resolved` must be emitted after the last show-night `set_trust` and before `act_show_completed()` so GameCoordinator's `recompute(&"show")` runs first |
| **Engine APIs** | `Resource` (ShowDefinition, WalkInEntry, ShowCrasherEntry — authored as `.tres`), `RefCounted` (ShowReaction, ShowReactionCondition, TrustBandBark, ShowResult — JSON-loaded inside CharacterDefinition or ephemeral), `roundi()` (4.4+) for SO-S5 tier classification, `clampi()` for boundary clamps |

---

### Presentation Layer

#### UIManager (persistent child scene of GameCoordinator — NOT Autoload; see ADR-0009)

| | |
|---|---|
| **Owns** | All CanvasLayer nodes (20 SemiDiegetic / 30 NonDiegetic / 35 Blot / 40 Modal / 50 Cursor) and their root Controls (SemiDiegeticRoot, NonDiegeticRoot); UIState machine (WORLD / DIALOGUE / OVERLAY / MODAL / TRANSITION / SHOW_NIGHT); blot transition lifecycle |
| **Exposes** | `get_state() -> UIState`, `begin_blot_transition()`, `end_blot_transition()`, `abort_blot_transition()`, `enter_modal(screen_node: Control)` (with first-focusable `grab_focus()` for gamepad navigation); signals: `state_changed(new_state)`, `hotspot_suppression_changed(suppressed: bool)`, `blot_mid_hold` (frame 14, consumed by GameCoordinator), `blot_recede_complete` |
| **Consumes** | LocationManager (travel screen, `location_arrived`, `suppress_nameplate_on_return`); DialogueManager (`session_started`/`session_completed`); ShowOutcomeManager (`show_night_started`, `featured_beat_started`, `show_resolved`); SaveSystem (`save_completed`/`save_failed`/`load_failed` → save/load modals on Layer 40); SceneActManager (`scene_transition_requested` → blot overlay, `bark_triggered` → BarkCardContainer); WallArrangementManager (`artwork_placed`/`artwork_removed` for loft refresh); ArtworkCatalog (`discovery_state`, `curse_revealed` for inspection gating) |
| **Engine APIs** | `CanvasLayer` (layers 20/30/35/40/50), `Control` nodes with `mouse_filter = MOUSE_FILTER_IGNORE` on root Control (Godot 4.5+ subtree GUI-event suppression — NOT on CanvasLayer which extends Node), ⚠️ dual-focus (4.6, HIGH risk — `grab_focus()` affects keyboard/gamepad only, mouse hover independent), `PROCESS_MODE_ALWAYS` on UIManager subtree (so it survives `get_tree().paused = true` during Settings), `RichTextLabel` (4.6.2 drag-select fix — safe to use). **Dismiss-on-click panels must use `gui_input` signal, not `_unhandled_input()`** (Finding S2 — `MOUSE_FILTER_IGNORE` does not suppress `_input`/`_unhandled_input`). |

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
  ReputationSystem ←── (all dependencies injected by GameCoordinator:
                         DialogueMemory trust, SceneActManager flags/act, NpcSystem id check);
                         SaveSystem serializer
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
  → GameCoordinator._on_load_completed() — 5-step cleanup (EC-SAVE-10):
      1. SceneActManager.cleanup_expired_show_flags()
      2. WallArrangementManager.validate_slot_ids()
      3. DialogueManager.clamp_rotation_indices()
      4. WallArrangementManager.clear_sold_artwork_flags()
      5. ReputationSystem.recompute(&"load")   [after Dialogue/NPC restore; score is derived, not saved]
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
   ReputationSystem    → registers "reputation" serializer; inert until configure() [Vertical Slice]

2. Root game scene:
   GameCoordinator     → wires all save triggers and cleanup connections
   NpcSystem           → loads character JSON; registers "npc_state" serializer
   GameCoordinator     → discovers NpcSystem, then ReputationSystem.configure(...)
                         (loads + validates npc_weights.json; idempotent)

3. GameCoordinator fires game_initialized(is_new_game: bool):
   new game path  → ReputationSystem.recompute(&"init") → SaveSystem.save_game() [initial save before first input]
   load path      → SaveSystem.load_game() → deserialization + cleanup (5 steps)

4. First scene renders; UISystem connects its signal listeners
```

**Threading**: All I/O is synchronous on the main thread. Scene transitions block on `save_completed`. At current scope (~50 KB estimated), this is acceptable. If save file grows beyond ~100 KB at content-complete milestone, move to async write via `Thread` (see ADR-0002 risk mitigation).

---

## API Boundaries

All interfaces written in GDScript pseudocode. Types use Godot 4.x conventions.

### SceneActManager → all systems (world_state)

```gdscript
# String keys (NOT StringName — concatenation produces String in GDScript 4;
# StringName keys would silently fail lookups when constructed via concatenation).
# Composite keys use dot notation: "show.interested.marcus", "act_1.sale.completed"
SceneActManager.set_flag(key: String, value: Variant = true) -> void
SceneActManager.has_flag(key: String) -> bool
SceneActManager.get_flag_value(key: String) -> Variant   # null if not set
SceneActManager.clear_flag(key: String) -> void
# Scene transition coordination
SceneActManager.request_transition(location_id: String) -> void
SceneActManager.on_scene_loaded() -> void       # called from GameScene._ready()
SceneActManager.on_scene_load_failed() -> void  # called by GameCoordinator on load error
# Act access
SceneActManager.get_current_act() -> int        # 1–5
SceneActManager.act_show_completed() -> void
# Bark rotation
SceneActManager.get_next_bark(scene_id: String, npc_id: String) -> String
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
# Read API — all callers use these; never access _catalog directly
ArtworkCatalog.get_artwork(id: String) -> ArtworkItem          # null if not found
ArtworkCatalog.get_artworks_at_location(location_id: String) -> Array[ArtworkItem]
ArtworkCatalog.get_owned_displayed() -> Array[ArtworkItem]     # OWNED_DISPLAYED set (Show Outcome snapshot)
ArtworkCatalog.get_all_ids() -> Array[String]
ArtworkCatalog.is_valid_artwork_id(id: String) -> bool
ArtworkCatalog.get_curse_magnitude_sum(artwork_ids: Array[String]) -> int  # AC-ART-011 floor of 1

# Single-writer write API for SOLD ownership transition
ArtworkCatalog.mark_artwork_sold(artwork_id: String) -> void
# Idempotent; does NOT clear wall_slot_id or current_location.
# Other Layer C fields are written directly by owning systems via
#   var artwork = ArtworkCatalog.get_artwork(id)
#   artwork.ownership_state = ArtworkItem.OWNERSHIP_OWNED_DISPLAYED
# (No centralized set_ownership_state / set_discovery_state — see ADR-0005 Alternative C.)
# Invariants: Layer A and Layer B fields are immutable after catalog load.
```

### NpcSystem → Core / Feature layers

```gdscript
NpcSystem.get_character(npc_id: String) -> CharacterDefinition  # null if not found
NpcSystem.get_character_location(npc_id: String, act: int) -> String  # "" if unavailable
NpcSystem.get_characters_at_location(location_id: String, act: int) -> Array[String]
NpcSystem.is_valid_npc_id(npc_id: String) -> bool
NpcSystem.is_character_departed(npc_id: String) -> bool
NpcSystem.get_characters_by_role(role: String) -> Array[CharacterDefinition]
NpcSystem.set_permanently_departed(npc_id: String) -> void   # deserializer ONLY
# Read-only property:
NpcSystem.catalog_reload_count: int

# Signal — emitted after each catalog entry replaced at act boundary
signal character_definition_reloaded(npc_id: String)

# Loft / Show reactions: access via the CharacterDefinition reference, not via NpcSystem methods
#   var def = NpcSystem.get_character(npc_id)
#   var reactions: Array[LoftReaction] = def.loft_reactions
#   var show_reactions: Array[ShowReaction] = def.show_reactions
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

### LocationManager → UIManager / navigation

```gdscript
LocationManager.travel_to(id: StringName) -> bool  # false if unavailable/TRANSITIONING
LocationManager.get_location(id: StringName) -> LocationDefinition  # null if not found
LocationManager.get_available_locations(act: int) -> Array[LocationDefinition]  # always fresh LOC-1
LocationManager.is_location_available(id: StringName, act: int) -> bool
LocationManager.is_valid_location_id(id: StringName) -> bool
LocationManager.get_current_location() -> LocationDefinition  # null during TRANSITIONING
LocationManager.get_distance(id_a: StringName, id_b: StringName) -> float  # -1.0 on invalid
LocationManager.is_serendipity_active(id: StringName) -> bool

# Read-only property:
LocationManager.current_location_id: StringName

signal location_travel_started(destination_id: StringName)
signal location_arrived(location_id: StringName)
signal first_location_visit(location_id: StringName)
# Invariant: no queuing — travel_to returns false immediately if TRANSITIONING.
# Invariant: TRANSITIONING state is never persisted (EC-L8); always restored to IDLE_AT_LOCATION.
```

### WallArrangementManager → UIManager / ShowOutcomeManager / NPC arrival handler

```gdscript
WallArrangementManager.place_artwork(artwork_id: StringName, slot_id: StringName) -> bool
# false if: slot occupied | dimensions don't fit | artwork not OWNED_STORAGE
WallArrangementManager.remove_artwork(artwork_id: StringName) -> bool
# false if: artwork not in a slot
WallArrangementManager.can_place(artwork_id: StringName, slot_id: StringName) -> bool
WallArrangementManager.build_snapshot() -> WallSnapshot  # ephemeral; built on demand
WallArrangementManager.get_placement_state() -> Dictionary[StringName, StringName]  # slot_id → artwork_id
WallArrangementManager.get_slot(slot_id: StringName) -> PlacementSlot
WallArrangementManager.get_slot_for_artwork(artwork_id: StringName) -> PlacementSlot

# NPC arrival handler — evaluates loft_reactions AND arrangement-clue unlocks in one pass
WallArrangementManager.evaluate_loft_reactions(npc_id: StringName) -> void

signal artwork_placed(artwork_id: StringName, slot_id: StringName, placement_type: StringName)
signal artwork_removed(artwork_id: StringName)
# Invariant: WallSnapshot is ephemeral (RefCounted) — never persisted; garbage-collected after use.
# Invariant: ShowOutcomeManager calls build_snapshot() only; it does NOT call evaluate_loft_reactions().
```

### ShowOutcomeManager → SceneActManager / SaveSystem / UIManager

```gdscript
# Preconditions / queries (called by UIManager for show-trigger hotspot gating)
ShowOutcomeManager.can_host_show() -> bool
# false if: min_artworks_displayed not met | already hosted this act | not at &"players_loft"
ShowOutcomeManager.is_hosted_this_act() -> bool
ShowOutcomeManager.get_invite_list() -> Array[StringName]  # npcs with "invited.{npc_id}" flag

# Lifecycle
ShowOutcomeManager.begin_show() -> void  # INACTIVE → HOSTING; guards can_host_show() first
ShowOutcomeManager.get_show_state() -> ShowOutcomeManager.ShowState

# Interest flag management (dual-write: world_state flag + _show_interest_metadata)
ShowOutcomeManager.set_show_interest(npc_id: StringName, artwork_id: StringName, snapshot_market_value: int) -> void
ShowOutcomeManager.clear_show_interest(npc_id: StringName, artwork_id: StringName) -> void

signal show_night_started(show_type_id: StringName, ambient_state: StringName)
signal featured_beat_started(npc_id: StringName, dialogue_session_id: StringName)
signal show_resolved(outcome_quality: StringName, show_type_id: StringName)
# Invariant: show_resolved fires exactly once per show, after ALL state writes complete.
# Invariant: SceneActManager.act_show_completed() is called via the resolve pipeline.
# Invariant (ADR-0010): show_resolved is emitted after the LAST show-night DialogueMemory.set_trust call
#   and BEFORE SceneActManager.act_show_completed(); GameCoordinator's recompute(&"show") listens to it.
# Invariant: ShowOutcomeManager has NO ReputationSystem interface (stub + add_reputation_delta removed).
```

### ReputationSystem → readers (Vertical Slice tier; ADR-0010)

```gdscript
# Read surface — the ONLY way to observe reputation. No method returns the raw score.
ReputationSystem.get_reputation_tier() -> StringName     # &"dismissed" | &"unknown" | &"respected" | &"renowned"
ReputationSystem.get_reputation_trend() -> StringName    # &"rising" | &"steady" | &"falling"
# World_state flags (readable via SceneActManager.has_flag): reputation.tier.dismissed | .unknown | .respected | .renowned
#   exactly one present; set via set_flag, removed via clear_flag, NEVER set to false (has_flag is presence-based).

# Mutators — called by GameCoordinator ONLY (handler methods, never Callable.bind())
ReputationSystem.configure(trust_reader, met_checker, id_validator, act_provider,
        flag_setter, flag_clearer, weights_override: Dictionary[String, float] = {}) -> void   # idempotent
ReputationSystem.mark_dirty() -> void                    # DialogueManager.trust_changed
ReputationSystem.recompute(reason: StringName) -> void   # &"session" (skipped when clean) | &"show" | &"load" | &"init" | &"trust_event"
ReputationSystem.set_act_checkpoint() -> void            # act-advance signal; after the show recompute

# Invariants:
#   recompute() before configure() is a push_error + no-op; a nested recompute() is dropped (wrapper/impl guard).
#   Persisted under serializer key "reputation": history, last_tier, checkpoint_score. The score is recomputed after load.
#   JSON numbers read back as float — deserializers accept TYPE_INT and TYPE_FLOAT.
```

### UIManager → all systems (read-only — driven by signals)

```gdscript
# UIManager exposes no game-state API. All inputs are subscribed signals from
# the systems above; all outputs are CanvasLayer surface visibility changes.
UIManager.get_state() -> UIManager.UIState
UIManager.enter_modal(screen_node: Control) -> void   # MODAL state + grab_focus()
UIManager.begin_blot_transition() -> void
UIManager.end_blot_transition() -> void
UIManager.abort_blot_transition() -> void  # save_failed path

signal blot_mid_hold        # frame 14 — consumed by GameCoordinator for SceneContainer swap
signal blot_recede_complete
signal hotspot_suppression_changed(suppressed: bool)
signal state_changed(new_state: UIManager.UIState)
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

### Quality Check (ADR-0001–0009 Accepted as of 2026-05-26; ADR-0010 Proposed 2026-10-22, not yet reviewed)

| ADR | Engine Compat | Version Stamped | GDD Linkage | Conflicts | Valid for 4.7 |
|---|---|---|---|---|---|
| ADR-0001: Dialogue System | ✅ | 4.7 | ✅ (7 GDD requirements mapped) | None | ✅ |
| ADR-0002: Save/Load System | ✅ | 4.7 | ✅ (10 GDD requirements mapped + 9 serializer keys; `reputation` key + EC-SAVE-10 step 5 added 2026-10-22) | None | ✅ |
| ADR-0003: Scene/Act System | ✅ | 4.7 | ✅ (9 GDD requirements mapped; 5 additive APIs for ADR-0006/0009 added 2026-05-25) | None | ✅ |
| ADR-0004: NPC/Character System | ✅ | 4.7 | ✅ (10 GDD requirements mapped) | None | ✅ |
| ADR-0005: Artwork System | ✅ | 4.7 | ✅ (10 GDD requirements mapped; `mark_artwork_sold` + typed `arrangement_clue` added 2026-05-26) | None | ✅ |
| ADR-0006: Location/Navigation System | ✅ | 4.7 | ✅ (11 GDD requirements mapped) | None | ✅ |
| ADR-0007: Loft/Wall Arrangement System | ✅ | 4.7 | ✅ (14 GDD requirements mapped; method name reconciled 2026-05-26) | None | ✅ |
| ADR-0008: Show Outcome System | ✅ | 4.7 | ✅ (22 GDD requirements mapped; ADR-0007 dependency reconciled 2026-05-26; Reputation stub removed + `show_resolved` ordering contract added 2026-10-22) | None | ✅ |
| ADR-0009: UI System Architecture | ✅ | 4.7 | ✅ (12 GDD requirements mapped; SceneContainer pattern adopted 2026-05-26; Reputation wiring added 2026-10-22) | None | ✅ |
| ADR-0010: Reputation System | ✅ (Core/Scripting, MEDIUM risk) | 4.7 | ✅ (11 rows mapped in ADR; **no TR-IDs registered yet**) | None known — registered `dialogue_trust_changed` contract reconciled via `mark_dirty()` | ⏳ Proposed; engine-specialist reviewed 2026-10-22, awaiting independent `/architecture-review` |

**Circular dependency check**: No cycles. Topological order is 0001 → 0002 → 0003 → (0004 ‖ 0005) → 0006 → (0007 ‖ 0008) → 0009. Confirmed by `/architecture-review consistency` runs on 2026-05-25 and 2026-05-26. ADR-0010 depends on 0001/0002/0003/0004/0009 and nothing depends on it, so it adds no cycle (not yet independently verified).

### Traceability Coverage

| Coverage | Count |
|---|---|
| Requirements with ADR coverage ✅ | 66 |
| Requirements with no ADR coverage ❌ | 0 |
| Requirements blocked by undesigned GDD ⚠️ | 1 (TR-SO-007 — Economy GDD; Show Outcome ships against stub per ADR-0008 §Provisional Stub Interfaces) |

**Foundation layer**: All four Foundation ADRs (0002 Save/Load, 0003 Scene/Act, 0004 NPC/Character, 0005 Artwork) Accepted. Foundation-layer implementation is unblocked.

**Last verified**: `docs/architecture/architecture-review-2026-05-26.md` (Re-Verification 2026-05-26 §"Revised Verdict: PASS").

---

## Required ADRs

### Status: COMPLETE (2026-05-26)

All MVP-scope ADRs are written and Accepted. See §"ADR Audit" §"Quality Check" above for the full traceability summary.

### Historical record (original required-ADR list from 2026-05-24 TD sign-off)

| ADR | Status | Date Accepted | Resolved Conflicts |
|---|---|---|---|
| ADR-0001: Dialogue System | ✅ Accepted | 2026-04-24 | — |
| ADR-0002: Save/Load System | ✅ Accepted | 2026-05-24 (4.7 stamp); updated 2026-05-26 (serializer keys) | CONFLICT-1 |
| ADR-0003: Scene/Act System | ✅ Accepted | 2026-05-24; updated 2026-05-25 (5 additive APIs) | CONFLICT-2 |
| ADR-0004: NPC/Character System | ✅ Accepted | 2026-05-25 | — |
| ADR-0005: Artwork System | ✅ Accepted | 2026-05-25; updated 2026-05-26 (`mark_artwork_sold`, typed `arrangement_clue`) | CONFLICT-6, CONFLICT-7 |
| ADR-0006: Location/Navigation System | ✅ Accepted | 2026-05-25 | — |
| ADR-0007: Loft/Wall Arrangement System | ✅ Accepted | 2026-05-25; updated 2026-05-26 (method name) | CONFLICT-3 |
| ADR-0008: Show Outcome System | ✅ Accepted | 2026-05-25; updated 2026-05-26 (ADR-0007 dependency) | CONFLICT-3 |
| ADR-0009: UI System Architecture | ✅ Accepted | 2026-05-25; updated 2026-05-26 (SceneContainer pattern) | CONFLICT-5 |
| ADR-0010: Reputation System | ⏳ Proposed | 2026-10-22 (Vertical Slice tier; pending `/architecture-review`) | — |

### Deferred (post-MVP)

- **Economy System ADR** (TR-SO-007) — deferred until Economy GDD authored (Vertical Slice priority). Show Outcome ships against a stub at `src/economy/economy_system.gd` (defined in ADR-0008 §"Provisional Stub Interfaces"). There is no Reputation stub: ADR-0010 removed that interface.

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

All MVP-blocking open questions resolved by 2026-05-26. Historical record retained below. OQ-6 and OQ-7 were opened 2026-10-22 and are not MVP-blocking.

| # | Question | Layer | Status |
|---|---|---|---|
| OQ-1 | Engine version stamp: ADR-0001 and ADR-0002 say Godot 4.6. Update both to 4.7? | All | ✅ Resolved 2026-05-24 — both ADRs stamped 4.7 |
| OQ-2 | UISystem lifecycle: persistent vs re-instantiated per scene? | Presentation | ✅ Resolved 2026-05-25 (ADR-0009) — UIManager is a persistent child scene of GameCoordinator; game scenes load into a sibling SceneContainer Node via `load() + instantiate() + add_child()`. Decision refined 2026-05-26 (CONFLICT-5 fix: `change_scene_to_file()` would destroy main.tscn including UIManager). |
| OQ-3 | ArtworkItem: RefCounted vs Resource? | Foundation | ✅ Resolved 2026-05-25 (ADR-0005) — RefCounted; JSON-loaded; Layer A+B immutable after load |
| OQ-4 | NpcSystem root-scene reinit path? | Foundation | ✅ Resolved 2026-05-25 (ADR-0004) — root scene is never replaced during a session; SceneContainer pattern in ADR-0009 confirms this (only the SceneContainer child swaps, not main.tscn) |
| OQ-5 | EC-UI-02: GameCoordinator guard against duplicate `scene_transition_requested` during save? | Foundation | ✅ Resolved 2026-05-26 (ADR-0009 §Validation Criteria) — two-condition gate (`_blot_mid_hold_reached` ∧ `_save_complete_for_transition`); duplicate `scene_transition_requested` during transition is handled by GameCoordinator pending-path override |
| OQ-6 | `act_show_completed`: ADR-0002 connects it as a `ShowOutcomeManager` signal; ADR-0008 / ADR-0003 define it as a `SceneActManager` method (and `show_resolved` as the `ShowOutcomeManager` signal). Which is canonical for the save trigger? | Foundation | ⏳ Open (noted 2026-10-22 while amending ADR-0002 for ADR-0010; reconcile at next ADR-0002 revision) |
| OQ-7 | Reputation tier thresholds (35 / 60 / 85) were fitted to the abandoned show-delta model; under a trust average `renowned` probably needs lowering. Simulate trust distributions before Vertical Slice content lock. | Core (Vertical Slice) | ⏳ Open (Reputation GDD OQ-REP-2) |
