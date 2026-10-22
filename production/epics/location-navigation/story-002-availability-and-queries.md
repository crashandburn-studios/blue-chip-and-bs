# Story 002: Availability (LOC-1), Queries, Serendipity and Presence Hints

> **Epic**: Location / Navigation System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~3 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/location-navigation.md` (Rules 2–4, 7, 8, 10; Formula LOC-1; AC-L1, AC-L6, AC-L9)
**Requirement**: `TR-LOC-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Location / Navigation System Architecture
**ADR Decision Summary**: Availability is computed on demand from the location's act range and two optional flag rules via the `SceneActManager` API, using plain-`String` dot-notation keys built by `_make_loc_key()`. The loft is always available.

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: `world_state` keys are `String`, never `StringName` (`StringName + "." + StringName` yields a `String` and silently misses a `StringName` key). `has_flag` takes a single composed key.

**Control Manifest Rules (Core layer)**:
- Required: LOC-1 order — loft always → act range → `required_flag` → `blocked_by_flag`
- Required: flag keys are plain `String`, built by `_make_loc_key()`
- Forbidden: caching availability (Rule 2: checked fresh on every call)
- Guardrail: ~4 comparisons + ≤2 flag lookups per location

---

## Acceptance Criteria

*From GDD `design/gdd/location-navigation.md`, scoped to this story:*

- [ ] `is_location_available(&"players_loft", act)` is `true` for every act 1–5 and any `world_state` (AC-L6)
- [ ] A location is unavailable when `act < act_min` or `act > act_max`
- [ ] A location whose `required_flag_*` flag is not set is unavailable and absent from `get_available_locations(act)` (AC-L1); once set it appears
- [ ] A location whose `blocked_by_flag_*` flag is set is unavailable; cleared → available
- [ ] Flag keys use `event` or `event.entity` as one `String` (`npc.met` + `carlo_esposito` → `"npc.met.carlo_esposito"`)
- [ ] `get_available_locations(act)` returns only available locations, ordered by `travel_screen_sort_order` then `location_id` for determinism
- [ ] Availability is re-evaluated on every call — changing a flag between two calls changes the result (no cache)
- [ ] `is_serendipity_active(id)` is `true` iff the `location.new.<id>` flag is set; LocationManager never sets or clears it
- [ ] `get_presence_hints(act)` calls `NpcSystem.get_characters_at_location(location_id, act)` for each available location and returns the NPC ids per location; an empty array means no hint (AC-L9)
- [ ] Unknown ids return `false` / `null` safely (EC-L1)

---

## Implementation Notes

- `_is_available(location)` is the ADR-0006 implementation: loft shortcut, then `SceneActManager.get_current_act()` is passed in as `act` where the API takes one (use the argument, not a hidden read, so tests control it).
- Inject the flag reader and the NPC lookup (Callables or small interfaces) rather than calling the Autoload / group directly inside the method — keeps unit tests free of the engine boot. `NpcSystem` is a scene node found by group after a one-frame defer; resolve it lazily and null-guard.
- `get_presence_hints` return type: a `Dictionary[StringName, Array]` would be a nested typed collection, which GDScript 4.7 does not support — return an untyped `Dictionary` (`location_id → Array[String]` by convention) or a small wrapper object, and document it. `get_characters_at_location` is O(N×M) — call it only on travel-screen-open, never per frame (NPC-4).
- GDD Rule 8: the serendipity flag lives in world_state; reading it is `has_flag("location.new." + id)`.

---

## Out of Scope

- Story 003: `travel_to()` re-checks availability itself (EC-L4)
- Presentation: travel cards, presence-hint and serendipity rendering (AC-L7, AC-L9 UI side)

---

## QA Test Cases

- **AC-1 (loft)**: loft with acts 1…5 and hostile flags → always true.
- **AC-2 (act range)**: `act_min 3` at act 1 → false; `act_max 2` at act 3 → false; boundary acts → true.
- **AC-3 (required flag)**: unset → absent; set → present. Entity variant composes `npc.met.carlo_esposito`.
- **AC-4 (blocked)**: `show.in_progress` set → unavailable (GDD Example C).
- **AC-5 (ordering)**: three locations with sort orders 30, 0, 10 → returned 0, 10, 30; equal orders tie-break by id.
- **AC-6 (no cache)**: availability flips after `set_flag` between two calls.
- **AC-7 (serendipity)**: `location.new.chelsea` set → true; the manager performs no writes (stub records zero `set_flag` calls).
- **AC-8 (presence)**: stub NPC lookup returns `["marco_ruiz"]` for one location, `[]` for another → hints reflect exactly that.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/location/location_availability_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001
- Unlocks: Story 003
