# Active Session State

**Task**: Technical Setup → Pre-Production Gate — **COMPLETE** ✅ 2026-05-29
**Status**: Gate PASS. Stage advanced to Pre-Production. All blockers resolved.

## Architecture Document

**File**: `docs/architecture/architecture.md`
**TD Sign-off**: APPROVED WITH CONDITIONS (2026-05-24)
**Coverage**: 9 MVP GDDs, 67 technical requirements extracted, 22 covered by existing ADRs, 44 gaps mapped to Required ADR list

### Conditions to resolve during Technical Setup

| Condition | Priority |
|---|---|
| Write ADR-0003 (Scene/Act System Architecture) | Before any Foundation-layer coding |
| Write ADR-0004 (NPC/Character System Architecture) | Before any Foundation-layer coding |
| Write ADR-0005 (Artwork System Architecture) | Before any Foundation-layer coding |
| Update ADR-0001 + ADR-0002 engine stamp: 4.6 → 4.7 | Before authoring ADR-0003 |
| Resolve OQ-5 (EC-UI-02 — duplicate scene_transition_requested guard) | Before Save/Load implementation sprint |

## Required ADRs (from architecture Phase 6)

### Foundation layer (must exist before any coding)
- **ADR-0003**: Scene/Act System — SceneActManager, world_state, ActDefinition, FlagAssignment, flag namespace, act advancement
- **ADR-0004**: NPC/Character System — CharacterDefinition as RefCounted, NpcSystem as scene node, catalog JSON, loft_reactions
- **ADR-0005**: Artwork System — ArtworkItem, ArtworkCatalog Autoload, ownership/discovery enums, cursed artwork dispatch

### Core layer (before Core implementation)
- **ADR-0006**: Location/Navigation System — LocationDefinition, LocationManager state machine, LOC-1 evaluation, scene transition handshake

### Feature layer (before Feature implementation)
- **ADR-0007**: Loft/Wall Arrangement System
- **ADR-0008**: Show Outcome System
- **ADR-0009**: UI System Architecture (includes dual-focus implementation — HIGH risk Godot 4.6)

## Technical Setup Phase State

### Completed
- [x] All 9 MVP GDDs approved ✅
- [x] Gate: Systems Design → Technical Setup PASS ✅
- [x] ADR-0001 (Dialogue) — Accepted ✅
- [x] ADR-0002 (Save/Load) — Accepted ✅
- [x] Master Architecture Document — `docs/architecture/architecture.md` ✅
- [x] ADR-0001 + ADR-0002 engine stamp 4.6 → 4.7 ✅
- [x] ADR-0003: Scene/Act System Architecture — Proposed ✅ (2026-05-24)
- [x] ADR-0004: NPC/Character System Architecture — Proposed ✅ (2026-05-25)
- [x] ADR-0005: Artwork System Architecture — Proposed ✅ (2026-05-25)
- [x] ADR-0006: Location/Navigation System Architecture — Proposed ✅ (2026-05-25)
- [x] ADR-0007: Loft/Wall Arrangement System Architecture — Proposed ✅ (2026-05-25)
- [x] ADR-0008: Show Outcome System Architecture — Proposed ✅ (2026-05-25)
- [x] ADR-0009: UI System Architecture — Proposed ✅ (2026-05-25)

### Remaining pre-implementation tasks
- [ ] Create `production/milestones/technical-setup.md`
- [ ] Begin character visual profiles

## Sprint 1 — Pre-Production ✅ 2026-05-29

**Sprint**: Pre-Production Sprint 1 (2026-06-02 to 2026-06-13)
**Goal**: Foundation layer — ArtworkCatalog, NpcSystem, SceneActManager, SaveLoadManager, main.tscn
**Files**: `production/sprints/sprint-1.md`, `production/sprint-status.yaml`
**Review mode**: lean (`production/review-mode.txt`)

## Sprint 1 QA Plan ✅ 2026-05-29

**QA Plan**: `production/qa/qa-plan-sprint-1-2026-05-29.md`
- ~52 tests total: 36 unit + 16 integration + manual checks for F1-S05/S07
- Back-fill into story files deferred until `/create-epics layer: foundation` runs

## Foundation Epics ✅ 2026-05-29

5 epics created:
- `production/epics/artwork-system/EPIC.md` (ADR-0005, 5 TRs)
- `production/epics/npc-character-system/EPIC.md` (ADR-0004, 7 TRs)
- `production/epics/scene-act-system/EPIC.md` (ADR-0003, 9 TRs)
- `production/epics/save-load-system/EPIC.md` (ADR-0002, 10 TRs)
- `production/epics/game-coordinator/EPIC.md` (ADR-0009 §GameCoordinator)
- `production/epics/index.md`
- F1-S06 marked done in sprint-status.yaml

## Foundation Stories ✅ 2026-05-29

All 5 Foundation epics have story files:

| Epic | Stories | Path |
|------|---------|------|
| artwork-system | 2 | `production/epics/artwork-system/story-001/002-*.md` |
| npc-character-system | 2 | `production/epics/npc-character-system/story-001/002-*.md` |
| scene-act-system | 2 | `production/epics/scene-act-system/story-001/002-*.md` |
| save-load-system | 1 | `production/epics/save-load-system/story-001-*.md` |
| game-coordinator | 1 | `production/epics/game-coordinator/story-001-*.md` |

QA plan test specs embedded from `qa-plan-sprint-1-2026-05-29.md`.
AC-ART-010 formally deferred to Feature layer (requires NpcSystem + ShowOutcomeManager).

## Immediate Next Steps

1. ~~`/dev-story production/epics/save-load-system/story-001-save-system-autoload-and-serializer-pattern.md`~~ ✅ Implementation complete 2026-05-29
2. Run `/code-review src/core/save_system.gd tests/integration/save_load/save_load_manager_test.gd` then `/story-done production/epics/save-load-system/story-001-save-system-autoload-and-serializer-pattern.md`
3. Then in parallel-capable order: artwork-system/story-001 + npc-character-system/story-001 + scene-act-system/story-001
4. Complete artwork-system/story-002 + npc-character-system/story-002 + scene-act-system/story-002
5. Finally: game-coordinator/story-001 (blocked by all above)
6. Update CI `godot-version` in `.github/workflows/tests.yml` when Godot 4.7 final ships (~June 2026)

## Session Extract — /architecture-review 2026-05-25
- Verdict: **CONCERNS** — structurally complete but 4 blocking cross-ADR conflicts must be resolved before any Proposed ADR can be promoted to Accepted
- Requirements: 67 total — 66 covered, 0 partial, 1 gap (TR-SO-007 Economy stub, intentionally deferred)
- New TR-IDs registered: 67 (canonical baseline — all populated in `docs/architecture/tr-registry.yaml`)
- GDD revision flags: None (all GDD assumptions consistent with verified Godot 4.7 behavior)
- Top blocking conflicts:
  1. CONFLICT-1: Serializer key naming divergence (ADR-0002 vs ADR-0005/0006/0007/0008)
  2. CONFLICT-2: ADR-0003 missing additive APIs (on_scene_loaded, scene_transition_complete, scene_transition_failed, bark_triggered) required by ADR-0006 + ADR-0009
  3. CONFLICT-3: ADR-0008 references `evaluate_arrangement_unlocks` but ADR-0007 defines `evaluate_loft_reactions` (different signatures)
  4. CONFLICT-5: ADR-0009 uses `change_scene_to_file()` which destroys UIManager (verified by godot-specialist); needs SceneContainer pattern fix
- Non-blocking: CONFLICT-4 (architecture.md API surface stale re: String/StringName); 2 godot-specialist findings on ADR-0009 input routing
- Report: `docs/architecture/architecture-review-2026-05-25.md`

## Recommended Next Steps (post-review)

Resolve in order:
1. ~~Amend ADR-0003 with the 5 additive APIs from CONFLICT-2; re-promote to Accepted~~ ✅ 2026-05-25
2. ~~Update ADR-0002 + architecture.md with the new serializer key set from CONFLICT-1~~ ✅ 2026-05-26
3. ~~Reconcile method name in ADR-0007 + ADR-0008 (CONFLICT-3)~~ ✅ 2026-05-26
4. ~~Fix ADR-0009 scene-load model (CONFLICT-5: SceneContainer pattern); update main.tscn design~~ ✅ 2026-05-26
5. ~~Re-run `/architecture-review consistency` to verify drift is closed~~ ✅ 2026-05-26 (verdict CONCERNS — CONFLICT-6 surfaced as a missed CONFLICT-2-pattern amendment on ADR-0005; CONFLICT-7 trivial typing)
6. ~~Promote ADRs 0003..0009 to Accepted~~ ✅ 2026-05-26
7. ~~Amend ADR-0005 with `mark_artwork_sold()` (CONFLICT-6) + typed `arrangement_clue` (CONFLICT-7)~~ ✅ 2026-05-26
8. ~~Re-run `/architecture-review consistency` one more time to confirm CONFLICT-6 is closed and no new drift was introduced~~ ✅ 2026-05-26 — **PASS** verdict; appended re-verification section to `architecture-review-2026-05-26.md`
9. ~~(Non-blocking) Clean up `docs/architecture/architecture.md` per CONFLICT-4~~ ✅ 2026-05-26 — 12 edit groups applied: Document Status bumped to v2, Autoload Load Order fixed (duplicate ArtworkCatalog removed; 7 entries), all Module Ownership tables refreshed (SceneActManager / ArtworkCatalog / NpcSystem / GameCoordinator / LocationManager / WallArrangementManager / ShowOutcomeManager / UIManager), all API Boundaries blocks updated to match accepted ADR signatures (added UIManager block; removed rejected `set_ownership_state`/`set_discovery_state`; renamed `get_wall_snapshot` → `build_snapshot`, `host_show` → `begin_show`), ADR Audit table expanded from 2 ADRs to 9 with conflict resolution history, Required ADRs converted to historical record, all 5 Open Questions marked resolved with resolution citations
10. ~~Run `/test-setup`~~ ✅ 2026-05-29 — tests/ scaffolded (GdUnit4), .github/workflows/tests.yml created (CI pinned to Godot 4.6 pending 4.7 final)
11. ~~Run `/ux-design`~~ ✅ 2026-05-29 — `design/ux/interaction-patterns.md` complete (18 patterns; new Pan Transition pattern added; OQ-IPL-4 flags UI System GDD amendment needed for blot/pan split)
12. ~~Run `/gate-check pre-production`~~ ✅ 2026-05-29 — **FAIL** (3 blockers)
    - Blocker 1: `design/accessibility-requirements.md` missing → **RESOLVED** 2026-05-29; file at `design/ux/accessibility-requirements.md` (GAG Basic tier + 2 Intermediate features); gate-check path discrepancy noted in OQ-A-3
    - Blocker 2: `technical-preferences.md` wiped by template sync → **RESTORED** this session (GUT→GdUnit4, ADR log updated)
    - Blocker 3: no real GdUnit4 test file in `tests/unit/` → **RESOLVED** 2026-05-29; `tests/unit/artwork_catalog/artwork_catalog_test.gd` (6 tests, inner class stub, spec for ArtworkItem per ADR-0005)
    - Report: `production/gate-checks/2026-05-29-technical-setup-to-pre-production.md`
    - Also fixed: CLAUDE.md engine version updated 4.6→4.7

## Gate PASS — Technical Setup → Pre-Production ✅ 2026-05-29

13/13 artifacts, 10/10 quality checks. Stage updated to Pre-Production.
Report: `production/gate-checks/2026-05-29-technical-setup-to-pre-production-PASS.md`

### Resolved this session
- `design/accessibility-requirements.md` + canonical `design/ux/accessibility-requirements.md` (GAG Basic)
- `technical-preferences.md` restored (GUT→GdUnit4, 9 ADRs logged)
- `tests/unit/artwork_catalog/artwork_catalog_test.gd` (6 tests, ArtworkItem stub)
- `docs/architecture/requirements-traceability.md` (pointer to tr-registry.yaml)
- CLAUDE.md engine version updated 4.6→4.7
- UI System GDD amended for blot/pan split (9 edits)
- `design/ux/interaction-patterns.md` created (18 patterns)

## Session Extract — /architecture-review 2026-05-26
- Verdict: **CONCERNS** — CONFLICT-1/2/3/5 verified RESOLVED; new CONFLICT-6 (blocking) and CONFLICT-7 (non-blocking) found and amended on ADR-0005 the same session
- Requirements: unchanged from 2026-05-25 (67 total — 66 covered, 1 deferred gap TR-SO-007)
- New TR-IDs registered: None
- GDD revision flags: None
- Top issues:
  - CONFLICT-6: ADR-0005 missing `mark_artwork_sold()` declared by ADR-0008 §"ArtworkCatalog Additive Update" → AMENDED in ADR-0005 §Key Interfaces, §Validation Criteria, §GDD Requirements Addressed, §Related Decisions, §Date
  - CONFLICT-7: ADR-0005 `arrangement_clue` still untyped after ADR-0007 landed → AMENDED to `arrangement_clue: ArrangementClue = null`
  - CONFLICT-4 (carry-over, non-blocking): architecture.md has duplicate ArtworkCatalog at Autoload positions #3 and #5 (introduced during CONFLICT-1 fix); plus pre-existing stale API surface and ADR Audit tables. Documentation cleanup; not implementation-blocking.
- Report: `docs/architecture/architecture-review-2026-05-26.md`

## Session Extract — /dev-story 2026-05-29
- Story: `production/epics/save-load-system/story-001-save-system-autoload-and-serializer-pattern.md` — SaveSystem Autoload + Atomic Write + Serializer Registration Pattern
- Files changed: `src/core/save_system.gd` (created), `tests/integration/save_load/save_load_manager_test.gd` (created), `project.godot` (autoload added)
- Test written: `tests/integration/save_load/save_load_manager_test.gd` — 9 GdUnit4 integration tests (all 9 QA plan test names present)
- Blockers: None — tests 6 and 8 have documented GdUnit4 limitations (assert() interception, store_string(false) simulation); both are manual QA requirements
- Next: F1-S01 (artwork-system/story-001), F1-S02 (npc-character-system/story-001), F1-S03 (scene-act-system/story-001) — can run in parallel

## Session Extract — /story-done 2026-05-30
- Verdict: COMPLETE WITH NOTES
- Story: `production/epics/save-load-system/story-001-save-system-autoload-and-serializer-pattern.md` — SaveSystem Autoload + Atomic Write + Serializer Registration Pattern
- Tech debt logged: None
- Next recommended: F1-S01 artwork-system/story-001-artwork-item-data-model.md (parallel-capable with F1-S02, F1-S03)

## Session Extract — /dev-story 2026-05-30
- Story: `production/epics/artwork-system/story-001-artwork-item-data-model.md` — ArtworkItem Data Model + ArtworkCatalog Load API + Discovery State Gates
- Files changed: `src/core/artwork_item.gd` (created), `src/core/artwork_catalog.gd` (created), `assets/data/artworks/marco_cop_car_1986.json` (created), `assets/data/artworks/test_clamped_price.json` (created), `project.godot` (ArtworkCatalog autoload added), `tests/unit/artwork_catalog/artwork_catalog_test.gd` (stub replaced — 55 tests)
- Test written: `tests/unit/artwork_catalog/artwork_catalog_test.gd` — 55 GdUnit4 unit tests; all 6 QA plan named tests present; AC-ART-001..007 covered plus serializer round-trip, gate getters, curse magnitude
- Post-impl fixes: discovery gate getters added to ArtworkItem, update_market_value() added, minimum_price default formula (floor × 0.65) corrected in ArtworkCatalog, push_warning (not push_error) for AC-ART-002 clamping
- Blockers: None — NpcSystem guard in place; ArrangementClue left untyped (ADR-0007 pending)
- Next: `/code-review src/core/artwork_item.gd src/core/artwork_catalog.gd` then `/story-done production/epics/artwork-system/story-001-artwork-item-data-model.md`
