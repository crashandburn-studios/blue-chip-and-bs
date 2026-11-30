# Story 002: Scene Transition Handshake + Serializer Registration + Save/Load Round-Trip

> **Epic**: Scene/Act System
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: ~3-4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: 2026-11-30

## Context

**GDD**: `design/gdd/scene-act.md`
**Requirement**: `TR-ACT-005`, `TR-ACT-007`, `TR-ACT-008`, `TR-ACT-009`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0003: Scene/Act System Architecture (primary); ADR-0002: Save/Load System (secondary); ADR-0008: Show Outcome System (secondary — show interest flag key pattern)
**ADR Decision Summary**: `request_transition(location_id)` looks up the `SceneDefinition` for the location and emits `scene_transition_requested(scene_path)`. `GameCoordinator` handles the actual swap after save + blot animation. `on_scene_loaded()` / `on_scene_load_failed()` are additive APIs that emit `scene_transition_complete` / `scene_transition_failed` and clear `_pending_location_id`. The `"scene_act"` serializer persists `world_state`, `current_act`, and bark cursors; `cleanup_expired_show_flags()` is EC-SAVE-10 post-load cleanup step 1.

**Engine**: Godot 4.7 (target) | **Risk**: LOW
**Engine Notes**: `SceneActManager` is the second Autoload (after `SaveSystem`). `register_serializer("scene_act", ...)` is safe to call in `_ready()` — `SaveSystem` is already initialized.

**Control Manifest Rules (this layer)**:
- Required: `request_transition()` emits signal — never swaps scenes directly; `GameCoordinator` owns the swap
- Forbidden: `SceneActManager` calling `get_node()` into the active scene tree
- Forbidden: `SceneActManager` calling `change_scene_to_file()` under any circumstances (ADR-0009 CONFLICT-5 resolution)

---

## Acceptance Criteria

*From GDD `design/gdd/scene-act.md`, scoped to this story:*

- [ ] **TR-ACT-005**: `request_transition(location_id)` emits `scene_transition_requested` with the correct `.tscn` path from `SceneDefinition`; `_pending_location_id` is set to the requested location
- [ ] `request_transition("unknown_location_id")` → `push_error()` called; `scene_transition_requested` NOT emitted; `_pending_location_id` unchanged
- [ ] `on_scene_loaded()` → `scene_transition_complete` emitted with the value of `_pending_location_id`; `_pending_location_id` cleared to `""`
- [ ] `on_scene_load_failed()` → `scene_transition_failed` emitted (no payload); `_pending_location_id` cleared to `""`
- [ ] **TR-ACT-007**: After `_deserialize()`, `world_state`, `current_act`, and bark rotation cursors all match their pre-serialize values
- [ ] **TR-ACT-008**: `cleanup_expired_show_flags()` is callable post-load as EC-SAVE-10 step 1; removes past-act show interest keys without crash (also covered in Story 001 unit test — integration here verifies it survives a full round-trip)
- [ ] **TR-ACT-009**: Show interest flag dot-notation keys (`"show.interested.[npc_id].[artwork_id]"`) survive the serialize → deserialize round-trip intact
- [ ] After `SceneActManager._ready()`, `SaveSystem.has_serializer("scene_act")` returns `true`
- [ ] **Act-change signal rename (ADR-0003, amended 2026-10-22):** `act_advanced(old_act, new_act)` is replaced by `act_boundary_entered(act_id: int)`, emitted synchronously with `act_id` = the new `current_act`; the existing unit test (`test_act_advanced_signal_emitted_on_act_show_completed`) is renamed and asserts `act_boundary_entered` with `[2]`; the signal doc comments in `scene_act_manager.gd` are updated

---

## Implementation Notes

*Derived from ADR-0003 Implementation Guidelines:*

- **`request_transition(location_id)` flow**:
  1. Look up `SceneDefinition` for `location_id` in the authored scene registry (loaded at startup)
  2. If not found: `push_error("Unknown location_id: " + location_id)`; return without emitting
  3. If found: set `_pending_location_id = location_id`; emit `scene_transition_requested(scene_def.scene_path)`
- **`_pending_location_id` type**: use `String` (not `StringName`) — cleared to `""` on `on_scene_loaded()` and `on_scene_load_failed()`
- **Serializer key**: `"scene_act"`. Registration: `SaveSystem.register_serializer("scene_act", _serialize, _deserialize)` in `_ready()`
- **`_serialize()` payload**: `{ "world_state": world_state.duplicate(), "current_act": current_act, "bark_cursors": bark_cursors.duplicate() }`. Note: `world_state.duplicate()` produces a shallow copy — all values must be JSON-serializable primitives (bool, int, float, String). No objects or arrays of objects in `world_state`.
- **`_deserialize(data)` order**: restore `current_act` first, then `world_state`, then `bark_cursors`. After restore, `GameCoordinator` calls `cleanup_expired_show_flags()` as EC-SAVE-10 step 1 before transitioning to IDLE.
- **`bark_cursors` serialization**: keyed by `"{scene_id}/{npc_id}"` String. If a bark key in the payload references an NPC or scene not in the current catalog, skip the entry and log a warning — do not crash.
- **Test data for the `"loft"` SceneDefinition (decided 2026-11-26)**: `assets/data/scenes/` is empty, so the tests **inject** a `SceneDefinition` for `"loft"` (mapping to `res://scenes/loft/LoftRoom.tscn`) directly into the manager's scene registry; they do not depend on a seed `.tres` or on the startup loader. This keeps the integration tests isolated and free of file I/O. Authored scene data is the Location epic's seed content (Location Story 001), not this story's.

---

## Out of Scope

*Handled by neighbouring stories — do not implement here:*

- [Story 001]: Flag API (`set_flag`, `has_flag`, `clear_flag`), act advancement, bark rotation logic, `ActDefinition` resource definition
- [F1-S05 — GameCoordinator]: Wiring `scene_transition_requested` to the two-condition gate; calling `cleanup_expired_show_flags()` in the EC-SAVE-10 sequence

---

## QA Test Cases

*Extracted from `production/qa/qa-plan-sprint-1-2026-05-29.md` (F1-S03 integration tests — all 4 map to this story).*

**TR-ACT-005**: request_transition → scene_transition_requested signal
- Given: SceneDefinition for `"loft"` maps to `"res://scenes/loft/LoftRoom.tscn"`
- When: `request_transition("loft")` called
- Then: `scene_transition_requested` emitted with `"res://scenes/loft/LoftRoom.tscn"`; `_pending_location_id == "loft"`
- Edge cases: Unknown location_id → `push_error` + no signal; `_pending_location_id` unchanged

**on_scene_loaded → scene_transition_complete**:
- Given: `_pending_location_id = "loft"` (after a `request_transition`)
- When: `on_scene_loaded()` called
- Then: `scene_transition_complete` emitted with `location_id = "loft"`; `_pending_location_id == ""`

**on_scene_load_failed → scene_transition_failed + clear**:
- Given: `_pending_location_id = "loft"`
- When: `on_scene_load_failed()` called
- Then: `scene_transition_failed` emitted; `_pending_location_id == ""`

**TR-ACT-007**: Serialize/deserialize round-trip
- Given: `world_state` has 3 flags; `current_act = 2`; bark cursors have 2 entries; one dot-notation show interest flag (`"show.interested.marco.cop_car"`)
- When: `_serialize()` called, then `_deserialize()` on a fresh SceneActManager instance
- Then: All 3 flags restored; `current_act == 2`; bark cursors match; dot-notation key intact

**Named test functions (from QA plan — `tests/integration/scene_act/scene_act_transition_test.gd`):**
- `test_request_transition_emits_scene_transition_requested`
- `test_on_scene_loaded_emits_complete_with_pending_location`
- `test_on_scene_load_failed_emits_failed_and_clears_pending`
- `test_serialize_deserialize_round_trip_preserves_all_state`

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- `tests/integration/scene_act/scene_act_transition_test.gd` — all 4 named tests must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001 must be DONE (flag API, act state, and bark cursors must be implemented)
- Unlocks: F1-S04 SaveLoadManager (requires at least one real serializer registration to validate the pattern end-to-end), F1-S05 GameCoordinator wiring

---

## Files

- `src/core/scene_act_manager.gd` — modified (serializer, handshake, `act_boundary_entered` rename, JSON-float flag normalisation)
- `tests/unit/scene_act/scene_act_manager_test.gd` — modified (renamed signal test; three previously un-awaited assertions now awaited)
- `tests/integration/scene_act/scene_act_transition_test.gd` — created (22 test functions)

---

## Completion Notes
**Completed**: 2026-11-30
**Criteria**: 9/9 passing (none deferred)
**Deviations**: ADVISORY — GDD still says `scene_transition_requested(location_id)` and describes a `LOADING / IDLE / ADVANCING / TRANSITIONING` state table, while ADR-0003 and the code emit the scene path and track the transition only through `_pending_location_id`; `cleanup_expired_show_flags()` expires only `show.interested.act{N}.*` keys, while TR-ACT-009 defines keys without an act segment; the act cap `5` is a literal in several places (pre-existing). Logged as tech debt. OUT OF SCOPE — `.godot/global_script_class_cache.cfg` regenerated by the import (tracked, generated).
**Test Evidence**: `tests/integration/scene_act/scene_act_transition_test.gd` (22 tests); full suite 179/179 at close, 0 orphans
**Reviewed by**: `/code-review` (you said you ran it; not verified here). Three rounds this session, final verdict APPROVED WITH SUGGESTIONS. Open suggestions: tests for the remaining `_validate_payload` cases (missing key, fractional, inf, NaN, bool, 1e300); double `request_transition` guard and test; `on_scene_loaded()` with nothing pending; `auto_free` in tests; `SaveSystem.unregister_serializer` plus `_exit_tree` hook; `MAX_ACT` constant; `SaveSystem` passes `systems[key]` to deserializers without checking it is a Dictionary (`save_system.gd:223`, save-load epic).

## Calls beyond the design
- The registration test checks `SaveSystem._serializers` because `SaveSystem.has_serializer()` does not exist (`scene_act_transition_test.gd`, `test_scene_act_serializer_registered_after_ready`) · kept 2026-11-30
- The transition signal carries `SceneDefinition.scene_file` (the story says `scene_path`) (`scene_act_manager.gd`, `request_transition`) · kept 2026-11-30
- The unknown-location error reads `SceneActManager: Unknown location_id: <id>` (`request_transition`) · kept 2026-11-30
- `on_scene_loaded()` and `on_scene_load_failed()` emit even with nothing pending; `scene_transition_complete` then carries an empty id (`on_scene_loaded`, `on_scene_load_failed`) · kept 2026-11-30
- A second `request_transition` while one is pending overwrites the pending id with no guard (`request_transition`) · kept 2026-11-30
- `scene_transition_complete` keeps its `StringName` payload while `_pending_location_id` is a `String`, cleared before the emit (`on_scene_loaded`) · kept 2026-11-30
- `_deserialize` rejects a malformed payload whole; a missing `current_act` counts as malformed (`_validate_payload`) · kept 2026-11-30
- An absent `world_state` or `bark_cursors` restores as empty with a warning (`_section_or_empty`) · kept 2026-11-30
- An out-of-range `current_act` clamps to 1-5; negative cursors clamp to 0; unknown, non-String-keyed and non-numeric cursor entries are skipped (`_deserialize`, `_restore_cursors`) · kept 2026-11-30
- Whole-number floats below 9.0e15 are restored as ints, every other float stays a float (`_restore_flags`) · kept 2026-11-30
