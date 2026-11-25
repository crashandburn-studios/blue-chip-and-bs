# Sprint 2 — 2026-11-30 to 2026-12-11

> **Stage**: Pre-Production
> **Dates are nominal**; real pacing follows availability.
> **QA plan**: run `/qa-plan sprint` before implementation begins.
> **Review mode**: lean (PR-SPRINT skipped)

## Sprint Goal

Dialogue System core logic (memory/trust, session model and loader, lock evaluator, trust-effective and portrait state, unlock and interstitials, DialogueManager state machine) passes its tests on real session data. The scene-act transition handshake is in place, and Location definitions and availability resolve.

## Goal Prerequisites

| Needed to show the goal | Status |
|-------------------------|--------|
| None: the goal has nothing to run or show (logic and tests only) | n/a |

## Capacity

- Total days: 10
- Buffer (20%): 2 days reserved for unplanned work
- Available: **8 days**
- Planned: about 4.5 days. Estimates are the story files' hands-on hours; Sprint 1 landed on its estimates, so the slack is deliberate headroom.

## Tasks (10 stories, `story_granularity: balanced`)

### Must Have (Critical Path), about 3.2 days

| ID | Task | Owner | Est. Days | Dependencies | Acceptance Criteria |
|----|------|-------|-----------|--------------|---------------------|
| C2-01 | `scene-act-system` S002: transition handshake, `act_boundary_entered(act_id: int)` rename, serializer | godot-gdscript-specialist | 0.5 | Foundation done | Story ACs; no consumer still uses `act_advanced`; tech-debt entry closed |
| C2-02 | Dialogue S001: memory and trust API | godot-gdscript-specialist | 0.4 | none | Story ACs; unit tests green |
| C2-03 | Dialogue S002: session content model and JSON loader | godot-gdscript-specialist | 0.5 | none | Story ACs; unit tests green |
| C2-04 | Dialogue S003: lock condition evaluator | godot-gdscript-specialist | 0.4 | C2-02, C2-03 | Story ACs; unit tests green |
| C2-05 | Dialogue S004: trust-effective and portrait state | godot-gdscript-specialist | 0.4 | C2-02 | Story ACs; unit tests green |
| C2-06 | Dialogue S005: session unlock, interstitials and openers | godot-gdscript-specialist | 0.5 | C2-02, C2-03 | Story ACs; unit tests green |
| C2-07 | Dialogue S006: `DialogueManager` state machine | godot-gdscript-specialist | 0.6 | C2-02 to C2-06 | Story ACs; unit tests green |

### Should Have, about 1.3 days

| ID | Task | Owner | Est. Days | Dependencies | Acceptance Criteria |
|----|------|-------|-----------|--------------|---------------------|
| C2-08 | Dialogue S010: seed session content for Marco | writer + godot-gdscript-specialist | 0.3 | C2-03 | Marco's session loads and plays through the state machine in a test |
| C2-09 | Location S001: definitions and registry | godot-gdscript-specialist | 0.5 | none | Story ACs; unit tests green |
| C2-10 | Location S002: availability and queries | godot-gdscript-specialist | 0.4 | C2-09 | Story ACs; unit tests green |

### Nice to Have

None. The sprint is capped at 10 stories.

## Carryover from Previous Sprint

| Task | Reason | New Estimate |
|------|--------|-------------|
| None | All 7 Sprint 1 stories are done | n/a |

## Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|------------|
| GDD/ADR drift surfaces during C2-07 | Medium | Medium | GDD wins (decided 2026-10-22); log deviations in the tech-debt register |
| `src/dialogue` vs `src/core` folder convention is unresolved | Low | Low | Decide at C2-02, record in the epic |
| Estimates in hours may be optimistic | Medium | Low | About 3.5 days of headroom; Should Have items absorb slippage |

## Dependencies on External Factors

- None. UX specs for the Dialogue and Travel screens (`/ux-design`) and the entity inventory are not stories; they can run alongside and must be done before the Presentation sprint.

## Not Planned This Sprint (Ready backlog, next candidates)

Dialogue S007, S008, S009; Location S003, S004, S005 (S003 and S005 need C2-01 first); `npc-character-system` S002; `artwork-system` S002.

## Definition of Done for this Sprint

- [ ] All Must Have tasks completed
- [ ] All tasks pass acceptance criteria
- [ ] QA plan exists (`production/qa/qa-plan-sprint-2-*.md`, from `/qa-plan sprint`)
- [ ] All Logic/Integration stories have passing unit/integration tests
- [ ] Smoke check passed (`/smoke-check sprint`)
- [ ] QA sign-off report: APPROVED or APPROVED WITH CONDITIONS (`/team-qa sprint`)
- [ ] No S1 or S2 bugs in delivered features
- [ ] Design documents updated for any deviations
- [ ] Code reviewed and merged
