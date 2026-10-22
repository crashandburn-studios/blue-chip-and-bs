# Story 004: location_manager Serializer

> **Epic**: Location / Navigation System
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: ~2 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/location-navigation.md` (EC-L8; AC-L5)
**Requirement**: `TR-LOC-006`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Location / Navigation System Architecture
**Secondary**: ADR-0002 (serializer registration pattern, atomic JSON save)
**ADR Decision Summary**: `LocationManager` registers a `"location_manager"` serializer that persists only `current_location_id`; visited state lives in `world_state`; `TRANSITIONING` is never saved and the state always restores to `IDLE_AT_LOCATION`.

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: JSON turns `StringName` into `String`; cast defensively on load: `StringName(String(data.get("current_location_id", ...)))`, so a corrupted non-string Variant cannot propagate.

**Control Manifest Rules (Core layer)**:
- Required: `SaveSystem.register_serializer("location_manager", ...)` called in `_ready()`
- Required: persist only `current_location_id`; never persist `TRANSITIONING`
- Required: explicit `String()` intermediate when casting saved ids
- Forbidden: `SaveSystem` holding references to `LocationManager`

---

## Acceptance Criteria

*From GDD `design/gdd/location-navigation.md`, scoped to this story:*

- [ ] `LocationManager._ready()` registers the `"location_manager"` serializer; after registration `SaveSystem` reports the key
- [ ] `_serialize()` returns exactly `{ "current_location_id": "<id>" }`
- [ ] A save taken while `TRANSITIONING` stores the **departing** location; on reload the player is at that location in `IDLE_AT_LOCATION` and can travel normally (AC-L5)
- [ ] `_deserialize()` always sets state `IDLE_AT_LOCATION`, whatever state was live
- [ ] A missing key or non-string value restores to `players_loft`
- [ ] A saved id that no longer exists in the registry falls back to `players_loft` with a logged warning
- [ ] No visited flags are written by the serializer (they are `world_state`, saved by `SceneActManager`)
- [ ] After a full save → load → save cycle the payload is unchanged

---

## Implementation Notes

- Mirror the ADR snippet: `_serialize()` writes `String(_current_location_id)`; `_deserialize(data)` casts via `String()` then `StringName()`.
- `_current_location_id` is only updated on arrival (Story 003), so serializing mid-transition naturally yields the departing location — do not add special-case code, add a test.
- Registry membership check uses Story 001's `is_valid_location_id`.
- The save trigger itself (location transition, before scene change) is owned by `GameCoordinator` per ADR-0002; nothing to wire here.

---

## Out of Scope

- Story 003: state machine behaviour
- Save-trigger wiring (already part of `GameCoordinator`'s transition gate)

---

## QA Test Cases

- **AC-1 (registration)**: after `_ready()` the serializer key exists; registering twice asserts in debug.
- **AC-2 (payload)**: serialising at the gallery → `{"current_location_id":"chelsea_gallery"}` only.
- **AC-3 (mid-transition)**: Given `TRANSITIONING` toward the gallery from the loft → When serialize + deserialize → Then loft, `IDLE_AT_LOCATION`, `travel_to` works.
- **AC-4 (defensive)**: payload `{}` , `{"current_location_id": 42}` , `{"current_location_id": null}` → loft.
- **AC-5 (stale id)**: saved id `"deleted_location"` → loft and a warning.
- **AC-6 (round trip)**: save → load → save → identical dictionaries.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/integration/location/location_save_load_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Stories 001, 003; Foundation `SaveSystem` (done)
- Unlocks: None
