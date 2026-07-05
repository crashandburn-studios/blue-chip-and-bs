# Test Plan: Sprint 1 Foundation Layer QA Cycle

**Scope**: Sprint 1, 7 stories (F1-S01–F1-S07), 2026-06-02 to 2026-07-05 (close-out)

## Story Classification

| Story | Type | Auto Required | Manual Required |
|---|---|---|---|
| F1-S01 ArtworkCatalog | Logic | `tests/unit/artwork_catalog/artwork_catalog_test.gd` | None |
| F1-S02 NpcSystem | Logic | `tests/unit/npc_system/npc_system_test.gd` | None |
| F1-S03 SceneActManager | Logic | `tests/unit/scene_act/scene_act_manager_test.gd` | None |
| F1-S04 SaveSystem | Integration | `tests/integration/save_load/save_load_manager_test.gd` | Optional: 2 hardware-edge-case notes |
| F1-S05 GameCoordinator | Integration | `tests/integration/game_coordinator/startup_test.gd` | `f1-s05-startup-check.md` — carry-over |
| F1-S06 Foundation epics | Config/Data | None | Spot-check (done — `production/epics/` confirmed) |
| F1-S07 LoftRoom | Visual/Feel | None | `f1-s07-loft-room-placeholder.md` — done |

## Automated Test Requirements

All 5 code stories have matching test files; 157/157 passing per `production/qa/smoke-2026-07-05.md`.

## Manual QA Scope

- F1-S05: carry-over action item (interactive editor checklist), not blocking
- F1-S07: already complete (headless-verified, self-sign-off acceptable per story type)

## Out of Scope

Player-facing playtesting, performance profiling, platform-specific checks — no renderable/playable content exists yet at Foundation layer.

## Entry Criteria

- [x] Smoke check PASS (`production/qa/smoke-2026-07-05.md`)
- [x] Build stable, no crashes
- [x] All Must Have stories `done` in `sprint-status.yaml`

## Exit Criteria

All stories PASS or PASS WITH NOTES; no S1/S2 bugs open.
