# Story 001: DialogueMemory, NpcState and Trust API

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~3 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rules 1.3, 3, 4; Formulas 1, 2, 5)
**Requirement**: `TR-DLG-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: `DialogueMemory` is a named `Resource` subclass holding all persisted NPC dialogue state behind a typed API (`get_trust`, `get_flags`, `set_flag`, `get_session_result`, `serialize`, `deserialize`).

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: Nested Resource copies must use `duplicate_deep()` (4.5+); plain `duplicate()` shares references and silently corrupts NPC state. `Dictionary[K, V]` typed dictionaries are available (4.4+); nested typed collections are not (wrap in an object — see `BarkKeyList`).

**Control Manifest Rules (Core layer)**:
- Required: `DialogueMemory` stores nested Resources → copy with `duplicate_deep()`
- Required: signal parameter types use `class_name`-registered classes
- Forbidden: `DialogueMemory` must not embed `world_state` — world flags go through the `SceneActManager` API
- Guardrail: `DialogueMemory` peak < 1 MB for the full NPC roster

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] Trust initialises to the NPC's authored baseline, clamped to [0, 100] on first encounter (AC 21)
- [ ] A positive `trust_delta` raises trust by exactly that delta, clamped at 100 (trust 95 + 10 → 100) (AC 22)
- [ ] A negative `trust_delta` lowers trust by that magnitude, clamped at 0 (trust 5 − 10 → 0) (AC 23)
- [ ] Multiple effect deltas on one choice compose with a ±20 clamp before Formula 2 (+15 + +10 → +20) (AC 26)
- [ ] Trust never changes between sessions without a choice being made — no decay or drift (AC 25)
- [ ] Setting a flag adds it to the NPC's flag dictionary; setting an already-set flag is a no-op; flags are never unset (Rule 4.2) (AC 7)
- [ ] A session result `{session_id, outcome, trust_at_exit, flags_set}` can be appended and read back by `get_session_result(npc_id, session_id)` (AC 4, data side)
- [ ] `DialogueMemory` holds **no** copy of `world_state`; world flag reads/writes delegate to `SceneActManager`

---

## Implementation Notes

*Derived from ADR-0001 and the GDD Formula 6 schema:*

- New files under `src/dialogue/`: `dialogue_memory.gd` (`class_name DialogueMemory extends Resource`), `npc_state.gd` (`class_name NpcState extends Resource`), `session_result.gd` (`class_name SessionResult`).
- `NpcState` fields (GDD Formula 6 schema): `trust_stored: int`, `interstitial_rotation` (see Story 005), `flag_dict` keyed by `StringName` → `bool`, `session_results: Array[SessionResult]`. `DialogueMemory` maps `npc_id → NpcState` and exposes the ADR API.
- Trust helpers: `trust_init = clamp(baseline, 0, 100)`; `trust_new = clamp(current + delta, 0, 100)`; `delta_composed = clamp(sum(delta_i), -20, +20)`.
- World flag API: do **not** implement the ADR's `get_world_state()`. GDD 7.4 says Dialogue does not own `world_state`; `set_world_flag` / reads call `SceneActManager`. The actual API takes one dot-notation key (`has_flag(key)`, `set_flag(...)`) — compose `event` / `event.entity` keys exactly as `NpcSystem._check_flag` does. (GDD 7.1 and ADR-0001 still describe the older two-argument form; both are on the amendment list.)
- Keep the public methods unit-testable without an engine boot (dependency injection of the `SceneActManager` reader).
- `serialize()` / `deserialize()` are Story 009.

---

## Out of Scope

- Story 002: loading session content
- Story 005: interstitial rotation logic and opener selection
- Story 006: applying choice effects during a session (this story provides the primitives)
- Story 009: `serialize()` / `deserialize()` and registering the serializer

---

## QA Test Cases

- **AC-1 (init)**: Given baseline 40 → When state is created → Then `trust_stored == 40`. Edge: baseline 150 → 100; baseline −5 → 0.
- **AC-2 (positive delta)**: Given trust 95 → When delta +10 applied → Then trust 100. Edge: delta 0 → unchanged.
- **AC-3 (negative delta)**: Given trust 5 → When delta −10 applied → Then trust 0.
- **AC-4 (composition)**: Given effects +15 and +10 → When composed → Then +20. Edge: +10 and −10 → 0; −15 and −10 → −20.
- **AC-5 (no drift)**: Given trust 55 → When time/act advances with no choice → Then trust 55.
- **AC-6 (flags)**: Given flag absent → When set twice → Then present once; no unset API exists.
- **AC-7 (session result)**: Given a completed session → When result appended → Then `get_session_result` returns the same four fields.
- **AC-8 (world flags)**: Given a stub flag reader → When a world flag is read → Then the stub is called and `DialogueMemory` stores no `world_state` field.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/dialogue_memory_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None (Foundation `SceneActManager` already done)
- Unlocks: Stories 003, 004, 005, 006, 009
