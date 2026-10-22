# Story 003: Travel Sequence, State Machine and Transition Handshake

> **Epic**: Location / Navigation System
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: ~4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/location-navigation.md` (Rules 5, 6, 9; States and Transitions; EC-L2–L5; AC-L2, AC-L3, AC-L4, AC-L10)
**Requirement**: `TR-LOC-004`, `TR-LOC-005`, `TR-LOC-007`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Location / Navigation System Architecture
**Secondary**: ADR-0003 (transition handshake: `request_transition`, `on_scene_loaded`, `scene_transition_complete` / `scene_transition_failed`), ADR-0009 (scene swap is done by `GameCoordinator` via `SceneContainer`, never `change_scene_to_file()`)
**ADR Decision Summary**: `LocationManager` is a two-state machine (`IDLE_AT_LOCATION` / `TRANSITIONING`). Travel goes through `SceneActManager.request_transition(location_id)`; arrival is finalised when `scene_transition_complete(location_id)` arrives.

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: Signals are synchronous in GDScript. Connect to `SceneActManager` signals in `_ready()` with handler methods; guard against double connection.

**Control Manifest Rules (Core layer)**:
- Required: TRANSITIONING is never persisted; the loft can never strand the player
- Required: scene transitions authorised only via `SceneActManager.request_transition()`
- Required: `change_scene_to_file()` never used (GameCoordinator swaps within `SceneContainer`)
- Forbidden: a separate `scene_ready` signal from GameCoordinator to LocationManager (ADR-0006 Alternative C)

> **Prerequisite:** `scene-act-system` Story-002. `request_transition()`, `on_scene_loaded()` and `on_scene_load_failed()` are currently `TODO(Story-002)` stubs, so the integration test cannot pass until that story is done. The logic can be built and unit-tested earlier against a stub.

---

## Acceptance Criteria

*From GDD `design/gdd/location-navigation.md`, scoped to this story:*

- [ ] On start, state is `IDLE_AT_LOCATION` with `current_location_id == &"players_loft"`
- [ ] `travel_to(id)` for an unregistered or unavailable id returns `false` with no state change and no signal (EC-L1, EC-L4); availability is re-evaluated inside the call
- [ ] A valid `travel_to(id)` sets `TRANSITIONING`, emits `location_travel_started(id)` and calls `SceneActManager.request_transition(String(id))`; returns `true`
- [ ] While `TRANSITIONING`, `travel_to(any)` returns `false` immediately, state stays, no signal fires, the load is not interrupted (AC-L4, EC-L2)
- [ ] On `scene_transition_complete(id)`: `current_location_id == id`, state `IDLE_AT_LOCATION`, `location_arrived(id)` fires exactly once (AC-L2)
- [ ] On first arrival the flag `location.visited.<id>` is set and `first_location_visit(id)` fires exactly once; a second arrival does neither (AC-L3)
- [ ] On `scene_transition_failed`: state returns to `IDLE_AT_LOCATION`, `current_location_id` is the departing location, no visited flag, no `location_arrived`, and an error is logged (EC-L3)
- [ ] An act change (`act_boundary_entered`) during `TRANSITIONING` is noted and the available list is re-evaluated only after the transition completes; the player is never ejected from the current location (EC-L5, AC-L10)
- [ ] `get_current_location()` returns `null` during `TRANSITIONING`; `current_location_id` keeps the departing id (so the save and the failure path stay correct)

---

## Implementation Notes

*Derived from ADR-0006 and ADR-0003:*

- `request_transition` takes the **location id** (a `String`); `SceneActManager` maps it to the scene via `SceneDefinition`. (GDD Rule 6 step 5 was corrected to this location-id form on 2026-10-22; follow ADR-0003.)
- The act-change signal is `SceneActManager.act_boundary_entered(act_id: int)` (canonical per ADR-0003 as amended 2026-10-22). The current code still emits `act_advanced(old, new)` until `scene-act-system` Story-002 renames it — connect to the canonical name and let that story land first, or stub it in the unit tests.
- ADR-0006's Rule 6 diagram still shows `change_scene_to_file()`; the real path is `GameCoordinator` swapping inside `SceneContainer` (see ADR-0009 and the existing `GameCoordinator`).
- Visited flag: compose `"location.visited." + String(id)`; check `has_flag` first so the write and the signal stay once-only.
- Inject `SceneActManager` as a dependency (object or Callables) so the unit tests use a fake with controllable signals.

---

## Out of Scope

- Story 004: persistence
- Story 005: a real scene round trip with `GameScene`
- Presentation: travel screen, nameplates, blot animation

---

## QA Test Cases

- **AC-1 (initial)**: new manager → `IDLE_AT_LOCATION`, loft.
- **AC-2 (rejections)**: unknown id → false; location with unmet required flag → false; neither changes state or emits.
- **AC-3 (start travel)**: valid id → true, state TRANSITIONING, one `location_travel_started`, fake records one `request_transition("chelsea_gallery")`.
- **AC-4 (blocked)**: second `travel_to` while TRANSITIONING → false, no extra request.
- **AC-5 (arrival)**: fake emits `scene_transition_complete(&"chelsea_gallery")` → current id updated, `location_arrived` once, `first_location_visit` once, flag set.
- **AC-6 (revisit)**: arrive at the same location again → arrival signal, no second first-visit, flag unchanged.
- **AC-7 (failure)**: fake emits `scene_transition_failed` → back to previous location, no flag, error logged.
- **AC-8 (act change)**: emit `act_boundary_entered` mid-transition → no re-evaluation until complete; after complete the new list reflects the act; `current_location_id` unchanged.
- **Integration**: once scene-act Story-002 is done, run the same flow against the real `SceneActManager` (covered by Story 005's round trip).

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/integration/location/location_travel_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Stories 001, 002; `scene-act-system` Story-002 (for the integration run)
- Unlocks: Stories 004, 005
