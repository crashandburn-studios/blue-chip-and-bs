# Story 010: Placeholder Seed Session Content for Marco

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Config/Data
> **Estimate**: ~2.5 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Narrative Authoring Standards; Rules 2.4, 6.4, 8.3)
**Requirement**: `TR-DLG-001`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: Session content is JSON under `assets/data/dialogue/[npc_id]/[session_id].json`, editable without Godot.

**Engine**: Godot 4.7 | **Risk**: LOW (data files only)
**Engine Notes**: None. Numbers in JSON arrive as floats; the loader (Story 002) converts them.

**Control Manifest Rules (Core layer)**:
- Required: authored content in JSON, one file per session
- Guardrail: each session file < 10 KB

> **Purpose.** This is *scaffolding*, not narrative. It gives the engine a real, end-to-end session to run (Stories 001–009 and the later Dialogue Screen) using clearly marked placeholder text. The real Marco writing follows the GDD's Narrative Authoring Standards and is a separate writer task.

---

## Acceptance Criteria

*Derived from the GDD authoring constraints:*

- [ ] `assets/data/dialogue/marco_ruiz/` contains three session files: `marco_s1.json` (normal), `marco_s2.json` (normal), `marco_s3.json` (S3 resolution)
- [ ] `marco_s1` / `marco_s2` each have an opener block with a net-positive opener, a net-negative opener and a default (no-condition) opener, none of which is "You came back." (Rules 6.1, 6.4)
- [ ] Between them the sessions exercise: a PEL choice (flag condition), a TL choice (trust threshold), a choice with `end_session: true`, a multi-effect choice whose deltas exceed the ±20 cap, and a world-flag effect
- [ ] Every beat with choices has at least one choice that is always available (Rule 2.4)
- [ ] `marco_s3` has a ranked outcome table of at least 3 entries ending in an unconditioned fallback whose text keeps the relationship alive (Rule 8.3, 8.4)
- [ ] All text is prefixed `[PLACEHOLDER]` so it cannot ship unnoticed
- [ ] A content-lint test loads every file through the Story 002 loader and passes with no errors, no TL threshold defaults, no missing fallback and no prohibited opener
- [ ] Session IDs are namespaced (`marco_s1`, …) so they are unique across all character files

---

## Implementation Notes

- NPC id is `marco_ruiz` (matches `assets/data/characters/marco_ruiz.json`, which already provides tiered `interstitial_lines`). Note: the ADR / GDD examples say "Marcus" — keep the catalog id; fix the prose in the amendment pass.
- Keep it minimal: about 4–6 beats per normal session, one choice list with 3–4 options (never 5+).
- Use flags in the `npc.*` / `story.*` dot-notation domains for world-event effects; no legacy `npc_*` prefixes (GDD 7.3).
- Do not put reputation numbers or tier names in any text.

---

## Out of Scope

- Final Marco narrative (writer task, GDD Narrative Authoring Standards)
- Other NPCs' content
- The validator tool `tools/validate_dialogue.gd`

---

## QA Test Cases

- **Smoke**: the content-lint test passes (loader accepts all three files; assertions in the Acceptance Criteria hold).
- **Integration hand-off**: with Stories 001–009 done, a scripted playthrough (`start_session("marco_ruiz")` … `session_completed`) reaches S3 and the fallback outcome with no errors in the log.

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**: smoke check pass (`production/qa/smoke-*.md`) plus `tests/unit/dialogue/dialogue_content_lint_test.gd` passing

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 002 (loader / schema). Best finished before Story 006's integration test.
- Unlocks: end-to-end verification of Stories 005, 006, 007 and 009; the later Dialogue Screen epic
