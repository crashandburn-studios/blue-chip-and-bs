# Story 001: SaveSystem Autoload + Atomic Write + Serializer Registration Pattern

> **Epic**: Save/Load System
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: ~3-4 hours
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-05-30

## Context

**GDD**: `design/gdd/save-load.md`
**Requirement**: `TR-SAVE-001`, `TR-SAVE-002`, `TR-SAVE-003`, `TR-SAVE-004`, `TR-SAVE-005`, `TR-SAVE-006`, `TR-SAVE-007`, `TR-SAVE-008`, `TR-SAVE-009`, `TR-SAVE-010`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0002: Save/Load System
**ADR Decision Summary**: `SaveSystem` is the first Autoload. It exposes `register_serializer(key, serialize_fn, deserialize_fn)` — all other systems call this from their own `_ready()`. Save is always written atomically: write to `.tmp` file, verify, delete old file, rename `.tmp` to `game.json`. `FileAccess.store_string()` returns `bool` in Godot 4.4+ — check the return; `false` means the write failed. Save triggers are wired by `GameCoordinator`, not by `SaveSystem` directly. EC-SAVE-10 post-load cleanup calls four methods in fixed order before any system goes IDLE.

**Engine**: Godot 4.7 (target) | **Risk**: MEDIUM
**Engine Notes**: `FileAccess.store_string()` returns `bool` (not `void`) in 4.4+. `FileAccess.open()` returns `null` on failure — always null-check before calling any method on the result. `DirAccess.make_dir_recursive("user://save/")` must be called before first save — the directory may not exist on a fresh install.

**Control Manifest Rules (this layer)**:
- Required: Atomic write pattern — always write to `.tmp`, verify, delete old, rename
- Forbidden: `SaveSystem` calling `get_node()` on any game system — all connections go through `GameCoordinator`; code review failure
- Forbidden: `SaveSystem` referencing authored data (character JSON, artwork JSON) — authored data is always re-read from disk on load (TR-SAVE-010)

---

## Acceptance Criteria

*From GDD `design/gdd/save-load.md`, scoped to this story:*

- [ ] **TR-SAVE-001**: `save_game()` returns `true`; `user://save/game.json` exists on disk after call
- [ ] **TR-SAVE-002**: Atomic write: if `game.json.tmp` exists on startup and `game.json` does not, the `.tmp` file is renamed to `game.json` (crash recovery)
- [ ] **TR-SAVE-003**: `register_serializer(key, fn, fn)` accepts any key + callable pair; all registered serializers are called during `save_game()` and their output is included in the JSON payload
- [ ] Duplicate `register_serializer(key, ...)` → `assert` fires in debug builds; key collision is an authoring error
- [ ] Round-trip test: serialize all registered payloads → write → read → deserialize → all payloads restored correctly
- [ ] **TR-SAVE-004**: `game_initialized(is_new_game: true)` → `save_game()` called exactly once; `game_initialized(is_new_game: false)` → `save_game()` NOT called
- [ ] **TR-SAVE-005**: Scene transitions block on save: `save_completed` signal fires before `GameCoordinator` permits scene swap (verified via signal ordering in integration test)
- [ ] **TR-SAVE-006**: Save trigger suppression: `save_game()` called while `ShowOutcomeManager` is `HOSTING` or `RESOLVING` → save deferred; no write occurs until after `act_show_completed`
- [ ] **TR-SAVE-007**: EC-SAVE-10 post-load cleanup — four methods called in order before any system goes IDLE: `cleanup_expired_show_flags()`, `validate_slot_ids()`, `clamp_rotation_indices()`, `clear_sold_artwork_flags()`
- [ ] **TR-SAVE-008**: Save output is human-readable JSON (not binary); survives being read back by a plain text JSON parser
- [ ] **TR-SAVE-009**: JSON payload includes a `"version"` field; loading a file with a mismatched version emits `load_failed` with a descriptive reason string
- [ ] **TR-SAVE-010**: Authored data (`title`, `display_name`, etc.) never appears in `game.json`; those fields are re-read from disk on load
- [ ] `FileAccess.open()` returning `null` → `save_failed` emitted with error code; no crash
- [ ] `store_string()` returning `false` → `save_failed` emitted; `.tmp` file left in place for diagnostics

---

## Implementation Notes

*Derived from ADR-0002 Implementation Guidelines:*

- **First Autoload**: `SaveSystem` must be the first entry in Project Settings → Autoloads. All other Foundation Autoloads (`SceneActManager`, `ArtworkCatalog`) register serializers in their own `_ready()` — which fires after `SaveSystem._ready()` in Godot 4's Autoload initialization order.
- **Atomic write sequence** (in `save_game()`):
  1. `DirAccess.make_dir_recursive("user://save/")` — idempotent; no-op if directory exists
  2. Open `"user://save/game.json.tmp"` for write
  3. Call `store_string(JSON.stringify(payload))` — check return value
  4. If return is `false`: emit `save_failed`; leave `.tmp` in place; return `false`
  5. Close the file
  6. Delete `"user://save/game.json"` if it exists (`DirAccess.remove()`)
  7. Rename `.tmp` to `"user://save/game.json"` (`DirAccess.rename()`)
  8. Emit `save_completed`; return `true`
- **Crash recovery** (in `_ready()`):
  1. Check if `"user://save/game.json.tmp"` exists and `"user://save/game.json"` does NOT
  2. If so: rename `.tmp` → `game.json` (the previous write completed writing but crashed before rename)
- **Serializer registration**: maintain an internal `Dictionary[String, Callable]` pair (serialize + deserialize). Call `register_serializer(key, serialize_fn, deserialize_fn)`. On duplicate key: `assert(not _serializers.has(key), "Duplicate serializer key: " + key)`.
- **`save_game()` invocation contract**: `SaveSystem` does NOT listen to game events directly. `GameCoordinator` connects to game signals and calls `SaveSystem.save_game()`. `SaveSystem` must have zero direct signal connections to `SceneActManager`, `ArtworkCatalog`, or `ShowOutcomeManager`.
- **Foundation sprint serializer keys**: `"scene_act"`, `"artwork_catalog"`, `"npc_state"` — registered by their respective systems in later Foundation stories. `SaveSystem` itself registers nothing for the payload.
- **Version field**: include `"version": CURRENT_SAVE_VERSION` (a constant, e.g., `1`) in the payload root. On load: if `loaded_data["version"] != CURRENT_SAVE_VERSION`, emit `load_failed` with reason `"Save version mismatch: expected %d, got %d" % [CURRENT_SAVE_VERSION, loaded_version]`; do not attempt deserialization.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [F1-S01 Story 002]: `ArtworkCatalog.register_serializer("artwork_catalog", ...)` — validated here via mock/stub registrant
- [F1-S02 Story 002]: `NpcSystem.register_serializer("npc_state", ...)`
- [F1-S03 Story 002]: `SceneActManager.register_serializer("scene_act", ...)`
- [F1-S05 — GameCoordinator]: Wiring game events to `save_game()` calls; EC-SAVE-10 cleanup call ordering

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S04 — all 9 integration tests map to this story).*

**TR-SAVE-001**: save_game creates file
- Given: `SaveSystem` initialized; no `game.json` exists
- When: `save_game()` called
- Then: Returns `true`; `user://save/game.json` exists on disk

**TR-SAVE-002**: crash recovery on startup
- Given: `game.json.tmp` present on disk; `game.json` does NOT exist
- When: `SaveSystem._ready()` completes
- Then: `game.json.tmp` renamed to `game.json`; startup proceeds normally

**TR-SAVE-003**: Round-trip round-trip all registered payloads
- Given: 2 mock serializers registered under distinct keys; each returns a known payload dict
- When: `save_game()` then `load_game()` called
- Then: Both payloads restored correctly; no cross-contamination between keys

**TR-SAVE-004**: New game trigger
- Given: `GameCoordinator` wired (can be a stub)
- When: `game_initialized(is_new_game: true)` emitted
- Then: `save_game()` called exactly once

- When: `game_initialized(is_new_game: false)` emitted
- Then: `save_game()` NOT called

**Duplicate register_serializer → assert in debug**:
- Given: `register_serializer("scene_act", fn, fn)` called once already
- When: `register_serializer("scene_act", fn, fn)` called again
- Then: `assert` fires in debug build

**FileAccess.open() failure → save_failed**:
- Given: `FileAccess.open()` returns `null` (simulated via invalid path in test)
- When: `save_game()` called
- Then: `save_failed` signal emitted with error code; no crash; no `game.json` written

**store_string() false → save_failed + .tmp left**:
- Given: `store_string()` returns `false` (simulated)
- When: `save_game()` called
- Then: `save_failed` emitted; `game.json.tmp` still exists on disk

**EC-SAVE-10 cleanup order verified**:
- Given: All 4 cleanup callables connected (stubs)
- When: `load_game()` completes and `load_completed` fires
- Then: Cleanup callables called in order: `cleanup_expired_show_flags`, `validate_slot_ids`, `clamp_rotation_indices`, `clear_sold_artwork_flags` — before any system transitions to IDLE

**SaveSystem has no get_node() call** (code review guard):
- Not automated — verified in code review: `grep -rn "get_node" src/systems/save/` must return zero results

**Named test functions (from QA plan — `tests/integration/save_load/save_load_manager_test.gd`):**
- `test_save_game_returns_true_and_file_exists`
- `test_load_game_round_trips_all_registered_payloads`
- `test_tmp_file_recovery_on_startup`
- `test_save_not_called_on_load_game_initialized`
- `test_save_called_once_on_new_game_initialized`
- `test_duplicate_register_serializer_asserts_in_debug`
- `test_open_failure_emits_save_failed_with_error_code`
- `test_store_string_false_emits_save_failed_leaves_tmp`
- `test_ec_save_10_cleanup_called_in_fixed_order`

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/integration/save_load/save_load_manager_test.gd` — all 9 named tests must exist and pass

**Status**: [x] Created — `tests/integration/save_load/save_load_manager_test.gd` (9 GdUnit4 integration tests)

---

## Dependencies

- Depends on: None (SaveSystem is the first Autoload — no dependencies within Foundation)
- Unlocks: All other Foundation stories that call `register_serializer()` (F1-S01 Story 002, F1-S02 Story 002, F1-S03 Story 002); F1-S05 GameCoordinator wiring

---

## Completion Notes
**Completed**: 2026-05-30
**Criteria**: 13/15 covered; 1 deferred (TR-SAVE-006 → F1-S05 GameCoordinator, correctly Out of Scope); 2 advisory manual QA
**Deviations**: None — implementation follows ADR-0002 exactly; zero get_node() calls confirmed
**Test Evidence**: Integration test at `tests/integration/save_load/save_load_manager_test.gd` — 9 test functions; tests 6 (duplicate assert) and 8 (store_string false) require manual QA on constrained hardware
**Code Review**: Complete — /code-review ran; 3 REQUIRED changes applied (make_dir_recursive error propagation, JSON parse type guard, path injection via get_base_dir())
