# Story 007: S3 Resolution Sessions

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~3 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rule 8; Formula 4; ACs 38–46)
**Requirement**: `TR-DLG-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: `RESOLVING_S3` is one of the 8 mandated states; an S3 session evaluates a ranked outcome table and plays the winning outcome as narration beats.

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: No new engine APIs. Reuses the loader (Story 002) and evaluator (Story 003).

**Control Manifest Rules (Core layer)**:
- Required: explicit, guarded state transitions (`NARRATING → RESOLVING_S3 → NARRATING → EXITING`)
- Guardrail: evaluated once at session start

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] An S3 session presents no choices, in the data model and in `get_current_beat()` (AC 38)
- [ ] The first outcome whose conditions are all satisfied is selected; its narration beats play in order (AC 39)
- [ ] If the first-ranked outcome fails and the second satisfies, the second plays and the first does not (AC 40)
- [ ] If none satisfy, the unconditioned fallback plays (AC 41)
- [ ] The fallback exits the session cleanly with narration beats — no blank screen or hang (AC 42)
- [ ] Trust is not modified during S3: trust at exit equals trust at entry; no `trust_changed` is emitted (AC 43, 44)
- [ ] The outcome plays as plain sequential beats — no stats overlay, no numeric summary in the beat data (AC 45)
- [ ] Portrait state is evaluated once at S3 entry and held for the session (AC 46)
- [ ] Outcome conditions combine trust comparisons (`trust_stored`) and flag checks; first match wins on authoring order (no tie-breaking)

---

## Implementation Notes

- Formula 4: iterate the ordered `outcome_table`; return the first outcome where every condition passes, else the final fallback entry. Reuse the Story 003 condition evaluator (trust / flag / composite).
- Transition path: last narration beat of an S3 session → `RESOLVING_S3` → `NARRATING` (outcome beats) → `EXITING`; if the outcome has no narration beats, `RESOLVING_S3 → EXITING` with a logged violation (GDD table; release-error branch, see Story 008).
- S3 writes a session result like any other session; it must not apply `trust_delta` or set flags beyond those authored on the outcome itself.
- A missing fallback is detected at load (Story 002) and handled in Story 008; this story assumes a valid table.

---

## Out of Scope

- Story 008: missing-fallback and empty-outcome recovery
- Audio: `dlg_s3_open`, `dlg_s3_outcome` (AC 92–94), Presentation
- Authoring the S3 content (Story 010 provides a placeholder)

---

## QA Test Cases

- **AC-1 (no choices)**: S3 beats expose no choices.
- **AC-2 (ranking)**: Table rank 0 `trust ≥ 70`, rank 1 `trust ≥ 40`, rank 2 fallback; trust 50 → rank 1; trust 80 → rank 0; trust 10 → fallback.
- **AC-3 (flag + trust)**: rank 0 requires `trust ≥ 70 AND flag X`; trust 75 without X → falls through to the next satisfiable outcome.
- **AC-4 (no trust change)**: Given trust 62 at entry → Then 62 at exit and `trust_changed` never emitted.
- **AC-5 (portrait once)**: Given an S3 session → Then the portrait evaluator is called exactly once.
- **AC-6 (clean exit)**: Fallback outcome with 2 beats → NARRATING ×2 → EXITING, result written.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/s3_resolution_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 006 (state machine), Story 002 (outcome table model), Story 004 (portrait)
- Unlocks: None
