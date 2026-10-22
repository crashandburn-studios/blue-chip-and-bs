# Story 008: Authoring-Error Handling (Debug Assert vs. Release Recovery)

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~2.5 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rule 2.4; Edge Cases; ACs 51, 52, 96–101)
**Requirement**: `TR-DLG-004`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: A missing S3 fallback asserts in debug and uses a hardcoded fallback with a warning in release (ADR Risks; ACs 99–101).

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: `assert()` is compiled out of release builds; `OS.is_debug_build()` distinguishes the two. A failing `assert` halts the test runner, so route all checks through one function with an injectable debug flag.

**Control Manifest Rules (Core layer)**:
- Required: authoring errors are caught at load / render time, not silently ignored
- Guardrail: error handling adds no per-frame cost

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] **No available choice** (all locked): debug build asserts and logs the beat ID (AC 96); release build does not crash, shows the beat's narration, auto-advances after 3 seconds, exits the session cleanly (AC 97) and logs the violation with the beat ID (AC 98)
- [ ] **S3 without fallback**: debug asserts and logs the session ID (AC 99); release shows a hardcoded outcome ("Something came up — come back later"), exits cleanly (AC 100) and logs the violation with the session ID (AC 101)
- [ ] **Beat with 5 or more authored choices**: debug asserts at session load and logs the beat ID (AC 51); release does not crash, renders at most the first 4 *available* choices in authoring order (cap applied after lock filtering) and logs the beat ID (AC 52)
- [ ] Every violation is written to the log with the offending beat / session ID
- [ ] The release auto-advance delay is a named constant (`AUTO_ADVANCE_SEC = 3.0`), not a magic number

---

## Implementation Notes

- One entry point, e.g. `AuthoringErrors.report(kind: StringName, id: String, debug_mode := OS.is_debug_build())`, so tests can exercise the release path and verify the debug path without crashing the runner (assert the *decision*, not the crash).
- Release behaviour for 5+ choices is specified in the GDD (Edge Cases, AC 52, amended 2026-10-22): show the first 4 available choices after lock filtering, log the violation. The debug assert runs at session load.
- The auto-advance uses a one-shot `SceneTreeTimer` (or a `Timer` child created by the manager) — no polling in `_process`.
- Detection hooks: no-available-choice comes from Story 003's authoring-error result; missing fallback from Story 002's `missing_fallback` flag; choice-count check runs at session load (debug assert) and again after filtering at render time (release cap).

---

## Out of Scope

- Story 002: load-time validation itself
- Tooling: `tools/validate_dialogue.gd` (optional, separate task)
- Presentation of the 4-choice layout (AC 50)

---

## QA Test Cases

- **AC-1 (no choice, release)**: Given `debug_mode = false` → When a beat resolves to zero available choices → Then narration shown, timer started with 3.0 s, session exits after it fires, log contains the beat ID.
- **AC-2 (no choice, debug)**: Given `debug_mode = true` → Then the reporter chooses "assert" and logs the beat ID (test the decision via a seam).
- **AC-3 (S3 fallback)**: release → hardcoded outcome text shown, clean exit, log has the session ID; debug → assert decision.
- **AC-4 (5 choices)**: release with 5 available → first 4 shown, no crash, log has beat ID; release with 5 authored but 2 locked → the 3 available shown (locks don't use slots); debug → assert decision at load.
- **Manual (debug crash)**: One manual check on a debug build that an assert actually halts — evidence in `production/qa/evidence/dialogue-authoring-errors-evidence.md`.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/authoring_errors_test.gd` — must exist and pass; plus the manual debug-assert note above

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 006 (state machine), Story 003 (no-choice signal), Story 002 (`missing_fallback`)
- Unlocks: None
