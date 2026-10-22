# Story 002: Session Content Model and JSON Loader

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rules 1, 2.3, 3.3, 8; Formulas 3, 5; Edge Cases; ACs 102–104)
**Requirement**: `TR-DLG-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: Dialogue content is authored as one JSON file per session under `assets/data/dialogue/[npc_id]/`; the runtime parses it into typed GDScript objects (`DialogueSession`, `DialogueBeat`, `DialogueChoice`).

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: Use `JSON.parse_string()` and null-check the result — never the two-step `JSON.new()` + `parse()`. **JSON numbers always parse as `float`** (a saved/authored `8` arrives as `8.0`); convert with `int()` before storing in typed `int` fields.

**Control Manifest Rules (Core layer)**:
- Required: `JSON.parse_string()` with a null check
- Required: condition objects use the three-field shape `type` / `op` / `value`; ops are `gte`, `lte`, `gt`, `lt`, `eq`, `neq`
- Required: all types used in signal parameters are `class_name`-registered
- Guardrail: session JSON < 10 KB each, loaded on demand (not at startup)

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] A valid session JSON file loads into a typed `DialogueSession` with ordered `DialogueBeat`s and `DialogueChoice`s
- [ ] Unparseable JSON returns `null` and logs an error naming the file path (no crash)
- [ ] A choice `trust_delta` of +25 authored in data is clamped to +20 at load; −25 clamped to −20 (AC 102, 103)
- [ ] Any `trust_delta` outside [−20, +20] emits a load-time warning identifying the choice and authored value (AC 104)
- [ ] A TL choice with a missing/null threshold logs a load error naming the choice and defaults the threshold to 100 (Formula 3 note)
- [ ] Condition objects parse into typed conditions; an unknown `op` or `type` logs an error and the owning choice is rejected rather than silently always-visible
- [ ] An S3 session without an unconditioned fallback outcome is flagged `missing_fallback` on the loaded object (consumed by Story 008)
- [ ] Authored integers (deltas, thresholds, values) are stored as `int` despite arriving as `float`

---

## Implementation Notes

*Derived from ADR-0001 Architecture and JSON Content Format:*

- Files under `src/dialogue/`: `dialogue_session.gd`, `dialogue_beat.gd` (`class_name DialogueBeat`), `dialogue_choice.gd` (`class_name DialogueChoice`), plus a typed condition class used by Story 003. A `DialogueSessionLoader` (static or injected) owns file reading so tests can feed it strings.
- Session fields: `id`, `session_type` (`normal` | `s3`), `unlock_after`, `prerequisite_flags`, `interstitial` (legacy hint; GDD uses `CharacterDefinition.interstitial_lines`), `opener_block`, `beats`; S3 sessions carry a ranked `outcome_table` instead of choices.
- `trust_delta` bounds are a hard cap (`trust_delta_cap`, ±20); the per-choice composed cap is applied again at runtime (Story 001).
- TL choices carry **no `lock_reason`** (GDD Rule 2.3). If a legacy `lock_reason` / `visible` key is present, ignore it and log a deprecation warning (ADR-0001's JSON example predates the GDD change — amendment pending).
- Do not parse at startup; load on first access and free after the session ends.
- Optional follow-up (not required here): `tools/validate_dialogue.gd` that runs this loader over all content.

---

## Out of Scope

- Story 003: evaluating conditions
- Story 005: opener selection from `opener_block`
- Story 007: evaluating S3 outcome tables
- Story 008: reacting to `missing_fallback` at runtime
- Story 010: authoring the actual content files

---

## QA Test Cases

- **AC-1 (valid load)**: Given a fixture JSON string with 2 beats → When loaded → Then 2 typed beats in order with the authored choices.
- **AC-2 (bad JSON)**: Given `"{not json"` → When loaded → Then result is `null` and an error naming the path was pushed.
- **AC-3/4 (delta clamp)**: Given a choice with `trust_delta: 25` → When loaded → Then delta == 20 and a warning names the choice id and `25`. Edge: −25 → −20; exactly ±20 → no warning.
- **AC-5 (TL threshold)**: Given a TL choice with no threshold → When loaded → Then threshold == 100 and an error names the choice.
- **AC-6 (bad condition)**: Given `op: "approx"` → When loaded → Then the choice is rejected and an error is logged.
- **AC-7 (S3 fallback)**: Given an outcome table whose last entry has conditions → When loaded → Then `missing_fallback == true`.
- **AC-8 (float → int)**: Given `"trust_delta": 8` parsed as `8.0` → When loaded → Then the stored value is `int` 8.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/dialogue_session_loader_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None
- Unlocks: Stories 003, 005, 007, 008, 010
