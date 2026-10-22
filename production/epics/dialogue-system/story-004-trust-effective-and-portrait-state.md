# Story 004: trust_effective Noise and Portrait State Evaluation

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~3 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Formula 6; Visual Requirements — Portrait States; ACs 13–16, 27–29, 46, 65–70)
**Requirement**: `TR-DLG-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: `npc_consistency` noise is computed once at session entry (`EVALUATING`) and cached for the session. **Per the Approved GDD, `trust_effective` drives portrait state only — never choice gating.**

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: `randi_range()` is the correct GDScript 4 API. Tests must be deterministic: inject a seeded `RandomNumberGenerator` rather than calling the global RNG.

**Control Manifest Rules (Core layer)**:
- Required: noise computed once at session entry and cached; never persisted
- Guardrail: no per-frame evaluation

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] `npc_consistency = 100` → `trust_noise = 0` and `trust_effective == trust_stored` exactly (AC 27)
- [ ] `npc_consistency = 10` → `trust_noise = 9`; `trust_effective` is `trust_stored` offset by a value in [−9, +9], clamped to [0, 100] (AC 28)
- [ ] `trust_noise = (100 − npc_consistency) / 10` uses **integer** division
- [ ] `trust_effective` is computed once per session and does not change between beats (AC 29)
- [ ] `trust_effective` is never written to `DialogueMemory` or serialised
- [ ] Portrait enters `warm` when `trust_effective ≥ 65` and `cold` when `≤ 25`, from `neutral` (AC 65, 66)
- [ ] `warm` is kept while `trust_effective ≥ 60` (62 stays warm, 58 reverts to neutral) (AC 13, 14, 68)
- [ ] `cold` is kept while `trust_effective ≤ 30` (28 stays cold, 32 reverts to neutral) (AC 15, 16)
- [ ] `trust_effective` 31–64 with a previous `neutral` portrait yields `neutral` (AC 69)
- [ ] Portrait state is evaluated at beat load and does not change while that beat's text displays (AC 70)
- [ ] The `guarded` state is never produced (AC 67 — trigger still undefined, GDD Open Question 7)

---

## Implementation Notes

- Pure logic in `src/dialogue/portrait_state.gd` (`RefCounted`) and a small `TrustEffective` helper, with named constants `WARM_ENTER = 65`, `WARM_MAINTAIN = 60`, `COLD_ENTER = 25`, `COLD_MAINTAIN = 30`.
- Formula: `trust_effective = clamp(trust_stored + rng.randi_range(-noise, noise), 0, 100)`.
- Hysteresis is stateful: `evaluate(previous: StringName, trust_effective: int) -> StringName`. The manager (Story 006) holds `previous` for the session.
- For S3 sessions the state is evaluated once at entry and held (AC 46) — Story 007 calls this once.
- Expose the result to the screen via `DialogueManager.get_portrait_state()`; the cross-fade (~67 ms) is Presentation.
- `npc_consistency` is read from `CharacterDefinition` (already clamped 10–100 by NpcSystem).

---

## Out of Scope

- Story 003: choice gating (uses `trust_stored`)
- Story 006: wiring the evaluator into the state machine
- Presentation: portrait art, anchoring and the cross-fade (AC 71, 75)

---

## QA Test Cases

- **AC-1 (consistency 100)**: stored 55 → effective 55 for any seed.
- **AC-2 (consistency 10)**: seeded RNG → effective within stored ± 9; stored 3 with offset −9 → clamps to 0.
- **AC-3 (integer division)**: consistency 35 → noise 6 (not 6.5).
- **AC-4 (cached)**: Given a session started → When 5 beats load → Then the same `trust_effective` every time and the RNG is called once.
- **AC-5 (hysteresis)**: Table-driven: previous warm + 62 → warm; warm + 58 → neutral; cold + 28 → cold; cold + 32 → neutral; neutral + 65 → warm; neutral + 64 → neutral; neutral + 25 → cold; neutral + 26 → neutral.
- **AC-6 (no persistence)**: Serialised memory contains no `trust_effective` key.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/portrait_state_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001 (reads `trust_stored`)
- Unlocks: Stories 006, 007
