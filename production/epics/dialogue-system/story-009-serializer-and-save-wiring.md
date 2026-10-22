# Story 009: dialogue_memory Serializer, Rotation Clamp and GameCoordinator Wiring

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: ~4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rules 1.5, 1.6; Dependencies — Save/Load; ACs 5, 6)
**Requirement**: `TR-DLG-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: `DialogueMemory.serialize()` / `deserialize()` are called by the Save/Load system; the serializer is registered by key in `_ready()`.
**Secondary ADRs**: ADR-0002 (serializer registration, atomic writes, save triggers, EC-SAVE-10 order), ADR-0009 (GameCoordinator is the single signal-wiring location), ADR-0010 (Reputation recompute is triggered from the same signals).

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001) / MEDIUM (ADR-0002)
**Engine Notes**: JSON round trips turn integers into floats — convert with `int()` on load. `StringName` keys become `String` in JSON; rebuild them. Clamp every numeric field defensively; never trust the saved value.

**Control Manifest Rules (Foundation + Core)**:
- Required: `SaveSystem.register_serializer(key, serialize_fn, deserialize_fn)` called in `_ready()`; a duplicate key asserts in debug
- Required: EC-SAVE-10 order — (1) `SceneActManager.cleanup_expired_show_flags()`, (2) `WallArrangementManager.validate_slot_ids()`, (3) `DialogueManager.clamp_rotation_indices()`, (4) `WallArrangementManager.clear_sold_artwork_flags()`
- Required: save triggers fire only at defined points — **NPC session exit (`session_completed`)** is trigger 1; never mid-session
- Forbidden: `SaveSystem` holding direct references to game systems

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] `DialogueManager._ready()` registers the `"dialogue_memory"` serializer with `SaveSystem`
- [ ] Save → load → save round-trips every persisted field unchanged: trust, flags, session results, rotation indices (floats from JSON come back as `int`)
- [ ] On load, trust values are clamped to [0, 100]; a missing `"dialogue_memory"` payload yields fresh state with no error
- [ ] A save taken mid-session reflects pre-session values after reload; no NPC state is written to disk during a session (AC 5, 6)
- [ ] `clamp_rotation_indices()` clamps every stored interstitial index to the bounds of the current `interstitial_lines` arrays
- [ ] `GameCoordinator._on_load_completed()` step 3 calls `DialogueManager.clamp_rotation_indices()` (replacing the current `TODO(Story-002)` stub that names `SceneActManager`), keeping the fixed EC-SAVE-10 order
- [ ] `GameCoordinator` connects `DialogueManager.session_completed` to the save trigger via a handler method; the future suppression check for `ShowOutcomeManager` hosting / resolving is left as a clearly marked `TODO`

---

## Implementation Notes

- Serializer payload: per-NPC `trust_stored`, `flag_dict` (as sorted arrays or a string→bool map), `session_results`, per-band rotation indices. Omit-if-default is optional; keep the file diff-friendly.
- `clamp_rotation_indices()` needs the NPC catalog; resolve through the injected character lookup (same seam as Story 005), not a scene-tree path.
- Wire in `src/core/game_coordinator.gd` using a handler method, not `Callable.bind()` (ADR-0010 lesson: `bind()` argument ordering bites with signals that carry parameters).
- Do not change `GameCoordinator`'s gate logic (two-condition transition). Existing `startup_test.gd` must stay green.
- `NpcSystem` may be absent during `configure`-style wiring; null-guard as `GameCoordinator` already does for `_npc_system`.

---

## Out of Scope

- Reputation wiring (`trust_changed` → `mark_dirty`, `session_completed` → recompute): separate Reputation epic / `GameCoordinator` story once ADR-0010 is Accepted
- Save-suppression logic for show hosting (needs `ShowOutcomeManager`)
- Story 006: the manager itself

---

## QA Test Cases

- **AC-1 (registration)**: After `_ready()`, `SaveSystem` reports the `dialogue_memory` key; registering it twice asserts in debug.
- **AC-2 (round trip)**: Given 2 NPCs with flags, session results and rotation indices → save → load → save → Then both save dictionaries are identical.
- **AC-3 (defensive load)**: Payload with trust 150 / −4 → clamped 100 / 0; payload missing → default state.
- **AC-4 (mid-session)**: Start a session, apply a choice (+8), call `SaveSystem.save_game()`, reload → Then trust equals the pre-session value.
- **AC-5 (clamp)**: Index 5 with a 3-entry array → 2 (or 0, matching the Story 005 wrap rule — assert the documented rule). Index within bounds is untouched.
- **AC-6 (order spy)**: A call-order spy confirms step 3 runs after `cleanup_expired_show_flags()` and before step 4.
- **AC-7 (trigger)**: Emitting `session_completed` causes exactly one `save_game()` call.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/integration/dialogue/dialogue_save_load_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Stories 001, 005, 006; Foundation `SaveSystem` (done)
- Unlocks: Reputation epic's `session_completed` wiring
