# ADR-0002: Save/Load System Architecture

## Status
Accepted

## Date
2026-05-24 (updated from Proposed; GDD approved same date — reflects game_initialized signal, all 5 save triggers, GameCoordinator post-load cleanup, full serializer key set; engine stamp updated 4.6 → 4.7 same date — 4.7 is backward-compatible, no API changes)
Updated: 2026-05-25 — Serializer key set corrected to 8 keys matching the per-ADR ownership model. Old 6-key set (`navigation`, `artwork_state`, single `show_interest_state`) replaced with: `location_manager` (ADR-0006), `artwork_catalog` (ADR-0005), `wall_arrangement` (ADR-0007), `show_outcome` + `show_interest_state` (ADR-0008). Resolves CONFLICT-1 from architecture-review-2026-05-25.
Updated: 2026-10-22 — Reputation System GDD revised (`/design-review` 2026-10-21): added a ninth serializer key `reputation` and a fifth EC-SAVE-10 step, `ReputationSystem.recompute(&"load")`, run after Dialogue/NPC state is restored (the reputation score is derived from NPC trust and is not saved). Propagated via `/propagate-design-change`; architecture details in ADR-0010.
Updated: 2026-10-22 (ADR-0010) — handler sketch: the show recompute moved out of `_on_act_show_completed` into a new `_on_show_resolved` handler (the recompute must precede the act advance); added `_on_trust_changed` (`mark_dirty`), `_on_act_boundary_entered` (`set_act_checkpoint`) and the `&"init"` recompute on new game. *Pre-existing inconsistency, not fixed here:* this sketch connects `ShowOutcomeManager.act_show_completed`, while ADR-0008 defines `show_resolved` as ShowOutcomeManager's signal and `act_show_completed()` as a SceneActManager method — reconcile when ADR-0002 is next revised.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core |
| **Knowledge Risk** | HIGH — Godot 4.4–4.7 are post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/current-best-practices.md` |
| **Post-Cutoff APIs Used** | `FileAccess.store_string()` returns `bool` since 4.4 (was `void`) — return value must be checked; this pattern requires Godot 4.4 or later |
| **Verification Required** | (1) Use `DirAccess.make_dir_recursive("user://save")` — **not** `make_dir_recursive_absolute()`, which requires an OS absolute path, not a virtual path; verify directory creation on PC and Mac; (2) Test `FileAccess.get_open_error()` returns a meaningful error on permission failure; (3) Test atomic write (delete + rename) on **Windows** — `DirAccess.rename()` over an existing file fails with ERROR_ALREADY_EXISTS on Windows; use delete-then-rename pattern (see implementation sketch); (4) Test full save/load round-trip with complete `DialogueMemory` after 3 NPC sessions |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 — defines `DialogueMemory.serialize()` / `deserialize()` interface consumed here as the first registered serializer |
| **Enables** | Reputation, Player Economy, Scene/Act system persistence — all future systems register their own serializers against the contract defined here |
| **Blocks** | Any implementation story that requires game state to persist across play sessions |
| **Ordering Note** | ADR-0001 must be Accepted before this ADR can be Accepted |

## Context

### Problem Statement
`DialogueMemory` (ADR-0001) must persist NPC trust, flags, session results, and `world_state` across play sessions. No save mechanism exists yet. Future systems (Reputation, Player Economy) will also need persistence — the save system must be extensible without requiring changes to itself when new systems are added.

### Constraints
- Godot 4.7 / GDScript only
- Single save slot — story game with one continuous playthrough
- Auto-save only — no manual save UI required at this stage
- `DialogueMemory.serialize()` / `deserialize()` interface is fixed (ADR-0001); must be consumed as-is
- Saves occur at five defined triggers: NPC session exit, location transition (before scene change), show resolution, loft arrangement change, and new-game initialization — never mid-session (GDD Rule 1.6)
- `session_completed` and `arrangement_changed` triggers are suppressed while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state; their save defers to `act_show_completed`
- Scene transitions block on save: `scene_transition_requested` → `save_game()` → `save_completed` → `change_scene_to_file()` ordering is required
- Save file must be human-readable and version-controlled diff-friendly
- Save file must not use engine-serialised binary format — must survive Godot version bumps

### Requirements
- Persist `DialogueMemory` across play sessions
- Extensible: future systems register serializers without modifying `SaveSystem`
- Auto-save on dialogue session exit (`session_completed` signal) and scene transitions
- Atomic write: save file must not be left in a corrupted state on mid-write crash
- Handle failed writes gracefully — log failure, emit signal; never silently drop a save
- Human-readable JSON format consistent with dialogue content files (ADR-0001)

## Decision

**JSON save file in `user://save/game.json` with atomic write and a registration-based serializer pattern.**

A `SaveSystem` Autoload manages a single save file. Systems register serialize/deserialize callable pairs at startup; `SaveSystem` calls them on save/load without knowing about any specific system. Auto-save is triggered by `GameCoordinator` (a node in the root scene) connecting `DialogueManager.session_completed` to `SaveSystem.save_game()` — keeping both Autoloads decoupled.

Writes use an atomic pattern: write to `game.json.tmp` first, then rename over `game.json` only on success. This prevents corruption if the game crashes mid-write.

### Architecture

```
user://
  save/
    game.json          ← active save (only present after first successful save)
    game.json.tmp      ← transient write target (renamed to game.json on success)

src/core/
  save_system.gd       ← Autoload; owns file I/O and serializer registry
  game_coordinator.gd  ← Root scene node; connects SaveSystem to auto-save triggers
```

### Save File Format

```json
{
  "version": 1,
  "timestamp": "2026-04-24T14:32:00",
  "systems": {
    "dialogue_memory": { ... serialized by DialogueMemory.serialize() ... }
  }
}
```

Registered system keys (9): `dialogue_memory`, `scene_act`, `npc_state`, `artwork_catalog`, `location_manager`, `wall_arrangement`, `show_outcome`, `show_interest_state`, and `reputation` (ReputationSystem, pending ADR-0010: persists `history`, `last_tier`, `checkpoint_score` only — the score is recomputed after load).

`version` is checked on load. Version mismatch → load fails with `load_failed` signal and a descriptive reason. Migration paths are added here as needed when the schema evolves.

`timestamp` uses local time by default (`Time.get_datetime_string_from_system()`). Pass `utc: true` if cloud sync or cross-timezone ordering becomes a requirement.

### Key Interfaces

**`SaveSystem` Autoload:**
```gdscript
const SAVE_VERSION := 1
const SAVE_PATH := "user://save/game.json"
const SAVE_TMP_PATH := "user://save/game.json.tmp"

# Register a system's serializer pair. Called once per system at _ready.
# Asserts on duplicate key — silent overwrite would cause data loss.
func register_serializer(
    key: String,
    serialize_fn: Callable,    # () -> Dictionary
    deserialize_fn: Callable   # (Dictionary) -> void
) -> void:
    assert(not _serializers.has(key), "SaveSystem: duplicate serializer key '%s'" % key)
    _serializers[key] = { "serialize": serialize_fn, "deserialize": deserialize_fn }

func save_game() -> bool       # Returns false on write failure; emits save_failed
func load_game() -> bool       # Returns false on missing/version-mismatch; emits load_failed
func has_save() -> bool        # True if game.json exists (not .tmp)
func delete_save() -> void

signal save_completed
signal load_completed
signal save_failed(reason: String)
signal load_failed(reason: String)
```

**Atomic write implementation:**
```gdscript
func save_game() -> bool:
    DirAccess.make_dir_recursive("user://save")  # non-absolute variant for virtual paths
    var file := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
    if file == null:
        var err := FileAccess.get_open_error()
        save_failed.emit("Cannot open save file for writing (error %d)" % err)
        return false
    var payload := {
        "version": SAVE_VERSION,
        "timestamp": Time.get_datetime_string_from_system(),
        "systems": {}
    }
    for key in _serializers:
        payload["systems"][key] = _serializers[key]["serialize"].call()
    # store_string returns bool since Godot 4.4 — was void in 4.3 and earlier
    var ok := file.store_string(JSON.stringify(payload, "\t"))
    file.close()
    if not ok:
        save_failed.emit("store_string failed — disk may be full")
        return false
    # Rename .tmp over active save — delete first for Windows compatibility.
    # DirAccess.rename() fails with ERROR_ALREADY_EXISTS on Windows when the
    # destination exists. Delete + rename is safe: .tmp has the valid data.
    var dir := DirAccess.open("user://save/")
    if dir == null:
        save_failed.emit("Cannot open save directory")
        return false
    if dir.file_exists("game.json"):
        dir.remove("game.json")
    if dir.rename("game.json.tmp", "game.json") != OK:
        save_failed.emit("Atomic rename failed")
        return false
    save_completed.emit()
    return true
```

**`DialogueMemory` registers itself on startup:**
```gdscript
# dialogue_memory.gd
func _ready() -> void:
    SaveSystem.register_serializer("dialogue_memory", serialize, deserialize)
```

**`GameCoordinator` connects all auto-save triggers and post-load cleanup:**
```gdscript
# game_coordinator.gd
func _ready() -> void:
    DialogueManager.session_completed.connect(_on_session_completed)
    SceneActManager.scene_transition_requested.connect(_on_scene_transition_requested)
    ShowOutcomeManager.act_show_completed.connect(_on_act_show_completed)
    WallArrangementManager.arrangement_changed.connect(_on_arrangement_changed)
    game_initialized.connect(_on_game_initialized)
    SaveSystem.load_completed.connect(_on_load_completed)
    # Reputation wiring (ADR-0010). ReputationSystem.configure(...) runs earlier in _ready(),
    # after NpcSystem discovery. Handlers take the signal's full argument list — never Callable.bind().
    DialogueManager.trust_changed.connect(_on_trust_changed)
    ShowOutcomeManager.show_resolved.connect(_on_show_resolved)
    SceneActManager.act_boundary_entered.connect(_on_act_boundary_entered)

func _on_session_completed(_npc_id: String, _session_id: String, _result: Dictionary) -> void:
    # Reputation is derived from trust, which this session may have changed — recompute
    # before any save so the persisted history includes this recompute (Reputation GDD Rule 4)
    ReputationSystem.recompute(&"session")
    # Suppressed during active show (defers to act_show_completed)
    if not _show_is_active():
        SaveSystem.save_game()

func _on_scene_transition_requested(scene_path: String) -> void:
    # Save must complete before scene changes (GDD Rule 4)
    SaveSystem.save_completed.connect(
        func(): get_tree().change_scene_to_file(scene_path),
        CONNECT_ONE_SHOT
    )
    SaveSystem.save_game()

func _on_act_show_completed() -> void:
    SaveSystem.save_game()

func _on_show_resolved(_outcome_quality: StringName, _show_type_id: StringName) -> void:
    # Show Outcome's trust deltas are applied. ShowOutcomeManager emits show_resolved BEFORE it calls
    # SceneActManager.act_show_completed() (ADR-0008 ordering contract), so this recompute completes
    # before the act advances and the history entry carries the act the show took place in
    # (Reputation GDD Rule 5). The save that follows on act_show_completed persists it.
    ReputationSystem.recompute(&"show")

func _on_trust_changed(_npc_id: String, _old_value: int, _new_value: int) -> void:
    ReputationSystem.mark_dirty()            # no recompute mid-session (ADR-0010)

func _on_act_boundary_entered(_act_id: int) -> void:
    ReputationSystem.set_act_checkpoint()    # runs after the show recompute, so the checkpoint is post-show

func _on_arrangement_changed() -> void:
    # Suppressed during active show (loft rearrangement blocked by show flow anyway)
    if not _show_is_active():
        SaveSystem.save_game()

func _on_game_initialized(is_new_game: bool) -> void:
    if is_new_game:
        ReputationSystem.recompute(&"init")  # first computation + tier flag, before the initial save (ADR-0010)
        SaveSystem.save_game()

func _on_load_completed() -> void:
    # EC-SAVE-10: post-load cleanup in fixed order before systems transition to IDLE
    SceneActManager.cleanup_expired_show_flags()
    WallArrangementManager.validate_slot_ids()
    DialogueManager.clamp_rotation_indices()
    WallArrangementManager.clear_sold_artwork_flags()
    # Step 5 — Reputation is derived from restored Dialogue/NPC state and is not saved;
    # must run after DialogueMemory and NpcSystem have deserialized (ADR-0010)
    ReputationSystem.recompute(&"load")

func _show_is_active() -> bool:
    return ShowOutcomeManager.is_in_state(ShowOutcomeManager.State.HOSTING) or \
           ShowOutcomeManager.is_in_state(ShowOutcomeManager.State.RESOLVING)
```

## Alternatives Considered

### Alternative A: Godot ConfigFile
- **Description**: Godot's built-in `.ini`-like format with a stable API.
- **Pros**: Built-in, no custom parser needed, simple key/section API.
- **Cons**: Flat key-value structure is poorly suited to nested NPC state (flags dictionary, session results array). Encoding `DialogueMemory`'s nested structure requires manual flattening and reconstruction. Inconsistent with dialogue content format (ADR-0001 uses JSON for session files).
- **Rejection Reason**: Structural mismatch with `DialogueMemory` schema; inconsistency with the project's established JSON convention.

### Alternative B: Binary `var_to_bytes` / `bytes_to_var`
- **Description**: Godot's native binary serialisation, storing GDScript Variants directly.
- **Pros**: Fast, no parsing step, compact.
- **Cons**: Not human-readable — save files cannot be inspected or debugged without custom tooling. Not guaranteed stable across engine versions (binary encoding may change). Not diff-friendly for version control. Does not survive a Godot upgrade.
- **Rejection Reason**: Violates the human-readable and engine-version-safe requirements.

## Consequences

### Positive
- Registration pattern keeps `SaveSystem` unaware of game-specific systems — adding a new persisted system is a one-line change in that system's `_ready()`
- JSON is human-readable, debuggable, and diff-friendly
- Atomic write protects against save corruption on crash or force-quit
- Consistent format with dialogue content files (ADR-0001)
- `FileAccess.get_open_error()` provides specific error codes for platform-specific failures (permissions, disk full)

### Negative
- JSON is synchronous — large saves block the main thread. Acceptable at current scope; revisit if save file grows beyond ~100 KB
- No save-slot management UI needed now, but if multiple slots are added later the `SAVE_PATH` constant must become parameterised — not a refactor, but a planned extension point
- `.tmp` file visible in `user://save/` between write start and atomic rename — cosmetic only, not user-facing

### Risks
- **Save file grows at scale**: Estimated < 50 KB for full NPC roster. Profile at content-complete milestone. If > 100 KB, consider async write via `Thread`.
- **`store_string` returns `false` on disk-full silently**: Mitigated by checking the return value and emitting `save_failed` with reason. Players on low-disk machines need this feedback path.
- **Rename failure after successful write**: If `DirAccess.rename()` fails after `store_string` succeeds, the `.tmp` file has the valid save and `game.json` is stale. The `save_failed` signal fires; on next launch, `has_save()` checks for `game.json` (not `.tmp`) and will return stale state. Add a startup check: if `.tmp` exists and `game.json` is older (or missing), attempt the rename before loading.
- **Timestamp local vs. UTC**: Default is local time. Acceptable for single-slot local save. If cloud sync is added, switch to `utc: true`.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `dialogue-system.md` | NPC state (flags, trust, session results) and `world_state` persist on session exit | `SaveSystem` calls `dialogue_memory` serializer on `session_completed`; result written to `game.json` |
| `dialogue-system.md` | Session state writes on exit only — not mid-session (Rule 1.6) | Auto-save connected to `session_completed`; trigger suppressed during show flow |
| `dialogue-system.md` | Save/Load is an upstream hard dependency | This ADR satisfies that dependency; dialogue implementation stories are unblocked |
| `save-load.md` | Single auto-managed save file at defined checkpoints | Registration-based serializer pattern; five `GameCoordinator` signal connections |
| `save-load.md` | Atomic write — no corruption on crash or force-quit | `.tmp` → delete-then-rename pattern; startup crash recovery checks for orphaned `.tmp` |
| `save-load.md` | Post-load cleanup before systems go IDLE (EC-SAVE-10) | `GameCoordinator` connects to `load_completed`; calls four named cleanup methods in fixed order, then `ReputationSystem.recompute(&"load")` as step 5 (added 2026-10-22) |
| `npc-character.md` | `is_permanently_departed` and runtime-divergent NPC fields persist across sessions | `npc_state` serializer key; authored `CharacterDefinition` fields are not saved — re-read on load |
| `scene-act.md` | `current_act` and `bark_rotation` cursors persist across sessions | `scene_act` serializer key; `SceneActManager` emits `scene_transition_requested` (a save trigger) |
| `location-navigation.md` | `current_location_id` persists across sessions | `location_manager` serializer key (ADR-0006); renamed from `navigation` in CONFLICT-1 resolution |
| `artwork-system.md` | Artwork ownership and discovery state persist across sessions | `artwork_catalog` serializer key (ADR-0005, ArtworkCatalog Autoload) |
| `loft-wall.md` | Wall slot layout (`wall_slot_id` assignments) persists; loft arrangement changes trigger save | `wall_arrangement` serializer key (ADR-0007, WallArrangementManager); renamed from `artwork_state` in CONFLICT-1 resolution; `arrangement_changed` signal connected as a save trigger |
| `reputation-system.md` | Derived score is recomputed after load; `history`, `last_tier`, `checkpoint_score` persist (the score itself is not saved) | `reputation` serializer key (ReputationSystem, pending ADR-0010); EC-SAVE-10 step 5 `ReputationSystem.recompute(&"load")` after Dialogue/NPC restore |
| `show-outcome.md` | `show.interested.*` flags with creation-act metadata persist and expire correctly on load | `show_interest_state` + `show_outcome` serializer keys (both registered by ShowOutcomeManager, ADR-0008); `act_show_completed` signal is the primary show-night save trigger; EC-SAVE-10 step 1 handles expiry cleanup |

## Performance Implications
- **CPU**: Negligible — save is triggered at session exit (turn-based, not per-frame). JSON serialisation of a full NPC roster estimated < 5 ms.
- **Memory**: Save payload held in memory briefly during write. No persistent memory cost.
- **Load Time**: JSON parsing at game start estimated < 10 ms for full save file. Not on the critical load path.
- **Network**: N/A — single-player local save.

## Migration Plan
No existing save code. New implementation starts from scratch in `src/core/save_system.gd`.

If save schema changes in a future version, increment `SAVE_VERSION` and add a migration block to `load_game()`:
```gdscript
if data["version"] < SAVE_VERSION:
    data = _migrate(data, data["version"], SAVE_VERSION)
```

## Validation Criteria
- `SaveSystem.save_game()` returns `true` and `game.json` exists after a normal save
- `SaveSystem.load_game()` round-trips all nine serializer payloads (`dialogue_memory`, `scene_act`, `npc_state`, `artwork_catalog`, `location_manager`, `wall_arrangement`, `show_outcome`, `show_interest_state`, `reputation`) correctly
- `change_scene_to_file()` is NOT called until `save_completed` has emitted after `scene_transition_requested`
- `save_game()` is NOT called when `session_completed` or `arrangement_changed` fires while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state
- `save_game()` is called exactly once on `game_initialized(is_new_game: true)` and NOT called on `game_initialized(is_new_game: false)`
- All five EC-SAVE-10 steps (the four cleanup methods, then `ReputationSystem.recompute(&"load")`) are called in order by `GameCoordinator._on_load_completed()` before any system transitions to IDLE
- If `game.json.tmp` exists at startup and `game.json` is missing or older, the rename is attempted and `game.json` is recovered
- If `FileAccess.open()` returns `null`, `save_failed` is emitted with the `FileAccess.get_open_error()` code
- If `store_string()` returns `false`, `save_failed` is emitted and `game.json` is not updated (`.tmp` left in place)
- Duplicate `register_serializer` key triggers an assert in debug builds
- `SaveSystem` has no direct reference to any game system — all connections are via `GameCoordinator`

## Related Decisions
- ADR-0001 — defines `DialogueMemory.serialize()` / `deserialize()` consumed by this system
- `design/gdd/dialogue-system.md` — Rule 1.6 (session state writes on exit only) drives the save trigger design
