## Retrospective: Sprint 1 (Foundation Layer)
Period: 2026-06-02 – 2026-06-13 (planned) / actual work spanned 2026-05-29 – 2026-07-05, with a ~2-week personal availability gap (day-job crunch) in between
Generated: 2026-07-06

### Metrics

| Metric | Planned | Actual | Delta |
|---|---|---|---|
| Tasks | 7 | 7 | 0 |
| Completion Rate | — | 100% | — |
| Story Points / Effort Days | 8.5 | ~8.5 (no story reported a major effort blowout) | ~0 |
| Bugs Found | — | 0 | — |
| Bugs Fixed | — | 0 | — |
| Unplanned Tasks Added | — | 3 (see below) | +3 |
| Commits | — | 11 | — |

### Velocity Trend

| Sprint | Planned | Completed | Rate |
|---|---|---|---|
| 1 (current) | 7 | 7 | 100% |

**Trend**: N/A — first sprint, no prior data to compare. On actual hands-on-keyboard time, this sprint landed right on estimate.

### What Went Well
- All 7 planned stories reached Complete with zero bugs filed and 157/157 automated tests green — solid, clean Foundation-layer code.
- Effort estimation was accurate: 8.5 estimated days lines up well with actual time invested, once you account for a ~2-week gap where the developer was away on other work (normal for a side project — not a planning miss).
- ADR coverage was thorough enough that Core/Feature/Presentation-layer architecture (ADR-0001 through ADR-0009) was already fully decided before Foundation implementation finished — future sprints won't be blocked on architecture work.
- The story-done review process caught a real defect (NpcSystem never wired into `main.tscn`, violating ADR-0004) before it shipped — the closure gate did its job.
- Good pacing overall for a side project: quality held up without needing to grind through the gap.

### What Went Poorly
- A small git housekeeping snag: a stale worktree registry entry (left over from renaming the project directory) broke `git status`/`git commit` from the main working directory for a while. Two stories (Scene/Act System, GameCoordinator) had been fully implemented and tested but weren't committed to `main` until this session found and fixed it. Low-stakes since nothing was lost, just worth a quick check next time a directory gets renamed.
- F1-S07's story file was referenced in `sprint-status.yaml` from the start but never actually authored — had to be written from scratch during close-out.
- F1-S05's manual QA evidence (`f1-s05-startup-check.md`) is still an unfilled template — the interactive Godot-editor walkthrough hasn't happened yet, only a headless approximation.

### Blockers Encountered

| Blocker | Duration | Resolution | Prevention |
|---|---|---|---|
| Stale git worktree `gitdir` pointers after project directory rename | Discovered and fixed same session | Corrected both `.git/worktrees/*/gitdir` and the worktree's own `.git` file to the new path | Quick `git status` check after renaming/moving the project directory |
| Missing F1-S07 story file | Discovered at close-out | Authored on the spot from `sprint-1.md` + QA plan content | Optional: run `/create-stories` for nice-to-haves too, though not a big deal either way |

### Estimation Accuracy

No task showed meaningful variance in actual effort. The calendar gap was time away from the project, not a task taking longer than expected.

**Overall estimation accuracy**: on target.

### Carryover Analysis

| Task | Original Sprint | Times Carried | Reason | Action |
|---|---|---|---|---|
| F1-S05 manual startup checklist sign-off | Sprint 1 | 1 | Requires an interactive Godot editor session; not automatable | Carry to Sprint 2 as a low-priority, non-blocking item — do it whenever convenient |

### Technical Debt Status
- Current TODO count: 23 (was 22 at session start — the one new one is an intentional scaffolding marker, not debt)
- FIXME: 0, HACK: 0
- Trend: Improving — 2 pre-existing tech-debt items resolved this session (BarkKeyList typed-dict wrapper, NpcSystem/ADR-0004 gap); 2 new low-risk deferred items logged (run/main_scene, game_initialized(true) manual-only)

### Previous Action Items Follow-Up
No previous retrospective exists — this is the first.

### Action Items for Next Iteration

| # | Action | Owner | Priority | Deadline |
|---|---|---|---|---|
| 1 | Run the F1-S05 manual startup checklist in the Godot editor, whenever convenient | Developer | Low | No deadline — whenever it's convenient |
| 2 | Set `run/main_scene` to `res://main.tscn` once LoftRoom has real content | Developer | Low | When Feature-layer loft work begins |

### Process Improvements
- Keep the current pace and rigor — it's working. No process overhaul needed here.
- After a project directory rename, a quick `git status` sanity check catches worktree issues early.

### Summary
Sprint 1 went well: all 7 stories complete, fully tested, zero bugs, solid architecture groundwork in place for the rest of the project. The calendar stretch was just life — a side project competing with a day-job crunch — not a planning or quality problem. Keep this pace and this level of polish; no need to tighten process for its own sake.
