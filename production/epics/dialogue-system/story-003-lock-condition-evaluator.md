# Story 003: LockCondition Evaluator and Choice Filtering

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~3 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rules 2, 4.3; Formula 3; ACs 10–12, 17–20, 30)
**Requirement**: `TR-DLG-003`, `TR-DLG-006`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: `LockCondition.evaluate()` returns a typed `LockResult` (`locked`, `lock_class`, `reason`); the screen branches on `lock_class`. **Superseded in part by the Approved GDD:** both lock classes are now invisible, and gating uses `trust_stored`, not `trust_effective`.

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: Receiving methods must use the same `class_name` types as signal parameters. World flags are read through the `SceneActManager` API only.

**Control Manifest Rules (Core layer)**:
- Required: `LockCondition.evaluate()` returns a typed `LockResult`
- Required: condition shape `type` / `op` / `value`
- Forbidden: direct `world_state[...]` access in dialogue scripts
- Guardrail: conditions are evaluated on beat load only, never per frame

> **Conflict note (decision 2026-10-22: GDD wins).** ADR-0001, `TR-DLG-003` and the control manifest still say TL choices render greyed with a reason and gate on `trust_effective`. Follow the GDD (Rules 2.2/2.3, Formula 3, AC 30). Those documents are queued for amendment.

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] A choice whose PEL flag condition is unmet is excluded from the available list — no placeholder, no gap (AC 10)
- [ ] A choice whose PEL flag condition is met is available (AC 11)
- [ ] A TL choice whose `trust_stored` is below its threshold is excluded, identically to PEL (AC 12)
- [ ] A TL choice with `trust_stored` exactly equal to the threshold is available (`≥`, inclusive) (AC 17)
- [ ] A beat with both a PEL-locked and a TL-locked choice (both unmet) shows neither; remaining choices stay contiguous (AC 18)
- [ ] A beat whose conditions leave **no** available choice returns an "authoring error" result for the caller to handle (AC 20; handling is Story 008)
- [ ] Gating uses `trust_stored` only: stored below threshold but effective above → excluded; stored above but effective below → available (AC 30)
- [ ] `LockResult.lock_class` is `"pel"`, `"tl"` or `"none"`, and `reason` is empty (no `lock_reason` is authored)
- [ ] Supported types resolve correctly: `flag`, `world_flag`, `prior_trust`, `trust`, `prior_outcome`, and `composite` (`and` / `or`)

---

## Implementation Notes

- Files under `src/dialogue/`: `lock_condition.gd`, `lock_result.gd` (`class_name LockResult`).
- Signature: `evaluate(memory: DialogueMemory, npc_id: String) -> LockResult`. Drop the ADR's `trust_effective` parameter — the evaluator reads `trust_stored` itself so it is impossible to gate on the noisy value by mistake.
- `visible: false` / flag conditions → PEL; trust-threshold conditions → TL. Both return `locked = true` and are filtered out by `filter_available(beat, memory, npc_id) -> Array[DialogueChoice]`, which preserves authoring order with no gaps.
- `prior_trust` compares trust recorded at the prior session's exit (from `SessionResult.trust_at_exit`), not the live value.
- World-flag conditions call `SceneActManager.has_flag(key)` with a composed dot-notation key (one argument — GDD 7.1's two-argument form is stale). Inject the reader so tests need no autoload.
- Treat `composite` recursively; an empty `conditions` list is an authoring error, not always-true.

---

## Out of Scope

- Story 004: `trust_effective` (portrait only)
- Story 006: calling `filter_available` during beat load
- Story 008: debug assert / release recovery when no choice is available
- Presentation (Dialogue Screen epic): drawing the choice buttons and the marker indicator (AC 19, 72–74)

---

## QA Test Cases

- **AC-1/2 (PEL)**: Given flag `money_first` absent / present → When filtered → Then the dependent choice is absent / present, with the other choices contiguous.
- **AC-3 (TL)**: Given trust 55, threshold 60 → Then excluded; trust 60 → available; trust 61 → available.
- **AC-4 (mixed)**: Given 4 choices, 1 PEL-locked, 1 TL-locked → Then exactly 2 returned in authoring order.
- **AC-5 (none left)**: Given every choice locked → Then the result flags an authoring error and the list is empty.
- **AC-6 (stored vs effective)**: Given stored 50, effective 70, threshold 60 → excluded; stored 70, effective 50 → available.
- **AC-7 (types)**: One case per type and op, plus nested `and` / `or` composites. Edge: unknown `world_flag` → treated as unset.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/lock_condition_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001 (memory / trust), Story 002 (typed conditions and choices)
- Unlocks: Stories 006, 008
