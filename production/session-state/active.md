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
- Next: ~~`/code-review src/core/artwork_item.gd src/core/artwork_catalog.gd` then `/story-done production/epics/artwork-system/story-001-artwork-item-data-model.md`~~ ✅ COMPLETE 2026-06-05

## Session Extract — /story-done 2026-06-05
- Verdict: COMPLETE WITH NOTES
- Story: `production/epics/artwork-system/story-001-artwork-item-data-model.md` — ArtworkItem Data Model + ArtworkCatalog Load API + Discovery State Gates
- Tech debt logged: 1 item (DISCOVERY_ACQUIRED 4th state not in ADR-0005 spec → docs/tech-debt-register.md)
- Code review fixes applied: Variant typing (price_paid, acquired_in_act), NpcSystem API (Engine.get_singleton → get_node_or_null), _can_reveal_full() helper refactor, update_market_value asking_price guard, get_all_ids via ids.assign, docstring accuracy; class_name ArtworkCatalog NOT added (Godot Autoload constraint)
- Tests: 56/56 PASSED including new test_discovery_gate_acquired_exposes_all_layer_ab
- Next recommended: F1-S02 npc-character-system/story-001 + F1-S03 scene-act-system/story-001 (parallel-capable)

## Session Extract — /dev-story 2026-06-05
- Story: `production/epics/npc-character-system/story-001-character-definition-and-catalog-load.md` — CharacterDefinition Schema + Catalog Load + Availability Window Evaluation
- Files changed: `src/core/character_definition.gd` (created), `src/core/availability_window.gd` (created), `src/core/npc_system.gd` (created), `assets/data/characters/marco_ruiz.json` (created), `tests/unit/npc_system/npc_system_test.gd` (created)
- Post-impl fixes: sort step added to _load_catalog() for AC-NPC-002 determinism; SaveSystem.register_serializer() removed from _ready() (out-of-scope Story-002, TODO left); tree-based tests fixed (unique NPC IDs to avoid catalog collision, inject after _ready())
- Test written: `tests/unit/npc_system/npc_system_test.gd` — 55 GdUnit4 unit tests; all 5 QA plan named tests present; 111/111 full suite green
- Blockers: None — SceneActManager guard in place; class_name NpcSystem added (scene node, no Autoload conflict)
- Next: ~~`/code-review ...` then `/story-done ...`~~ ✅ Code review COMPLETE 2026-06-05

## Session Extract — /code-review 2026-06-05 (NPC System)
- Files: `src/core/character_definition.gd`, `src/core/availability_window.gd`, `src/core/npc_system.gd`
- Verdict: CHANGES REQUIRED → all fixed
- Required fixes applied: interstitial_lines normalization (AC-NPC-003a/b), npc_consistency clamp (AC-NPC-004), 5 required QA-plan test function names added, AC-NPC-006 blocked_by_flag test added (with mock_scene_act_manager.gd)
- Suggestions applied: _catalog typed as Dictionary[String, CharacterDefinition], RegEx replaced with rfind+is_valid_int, get_tree() null guard in _check_flag, Layer A extracted to _hydrate_layer_a()
- Tests: 65/65 NPC + 121/121 full suite
- Next: ~~`/story-done production/epics/npc-character-system/story-001-character-definition-and-catalog-load.md`~~ ✅ COMPLETE 2026-06-05

## Session Extract — /story-done 2026-06-05 (NPC System)
- Verdict: COMPLETE WITH NOTES
- Story: `production/epics/npc-character-system/story-001-character-definition-and-catalog-load.md` — CharacterDefinition Schema + Catalog Load + Availability Window Evaluation
- Tech debt logged: 1 item (Story-002 scope items pre-implemented — docs/tech-debt-register.md)
- Next recommended: F1-S03 scene-act-system/story-001 (parallel-capable with artwork-system/story-002)

## Session Extract — /dev-story 2026-06-05 (Scene/Act System)
- Story: `production/epics/scene-act-system/story-001-world-state-act-advancement-bark-rotation.md` — world_state Flag API + Act Advancement + Bark Rotation + ActDefinition Resource
- Files changed: `src/core/flag_assignment.gd` (created), `src/core/act_definition.gd` (created), `src/core/scene_interactable.gd` (created), `src/core/scene_definition.gd` (created), `src/core/scene_act_manager.gd` (created), `assets/data/acts/act_1-5.tres` (created), `tests/unit/scene_act/scene_act_manager_test.gd` (created)
- Test written: `tests/unit/scene_act/scene_act_manager_test.gd` — 20 GdUnit4 unit tests; all 10 QA plan named tests present; 141/141 full suite green
- Blockers: None — Story-002 items stubbed with TODO; has_flag signature mismatch with NpcSystem (two-arg call vs one-arg API) — latent design gap to resolve in Story-002
- Next: ~~`/code-review ...`~~ ✅ Code review COMPLETE 2026-06-05

## Session Extract — /code-review 2026-06-05 (Scene/Act System)
- Files: `src/core/flag_assignment.gd`, `act_definition.gd`, `scene_definition.gd`, `scene_interactable.gd`, `scene_act_manager.gd`
- Verdict: CHANGES REQUIRED → all fixed
- Required fixes applied: signal doc transposition (act_advanced/flag_changed swapped), NpcSystem._check_flag key composition (two-arg → compose dot-key + one-arg), get_acts_until_departure stub added
- Suggestions applied: act-5 guard in act_show_completed (prevents flags_on_enter re-application), push_error for corrupt SceneDefinition, mock_scene_act_manager.gd updated to match one-arg has_flag signature
- Note: Dictionary[String, Array[String]] not supported in Godot 4.7 beta — reverted _bark_keys to Dictionary[String, Array] with comment
- Tests: 141/141 full suite
- Next: ~~`/story-done ...`~~ ✅ COMPLETE 2026-06-05

## Session Extract — /story-done 2026-06-05 (Scene/Act System)
- Verdict: COMPLETE WITH NOTES
- Story: `production/epics/scene-act-system/story-001-world-state-act-advancement-bark-rotation.md` — world_state Flag API + Act Advancement + Bark Rotation + ActDefinition Resource
- Tech debt logged: 2 items (get_acts_until_departure stub, _bark_keys untyped — docs/tech-debt-register.md)
- Next recommended: F1-S05 game-coordinator/story-001 (blocked by F1-S01/S02/S03/S04 — all now done ✅)

## Session Extract — /dev-story 2026-06-07 (GameCoordinator)
- Story: `production/epics/game-coordinator/story-001-main-scene-game-coordinator-scene-container.md` — main.tscn + GameCoordinator Root Node + SceneContainer Child Setup
- Files changed: `src/core/game_coordinator.gd` (created), `main.tscn` (created), `tests/integration/game_coordinator/startup_test.gd` (created), `production/qa/evidence/f1-s05-startup-check.md` (created), `project.godot` (SceneActManager Autoload added)
- Post-impl fixes: Engine.has_singleton() → SceneTree root lookup, _try_perform_scene_swap null guard for _scene_container, _pending_scene_path cleared before load() via saved path
- Test written: `tests/integration/game_coordinator/startup_test.gd` — 4 GdUnit4 integration tests; both QA-plan named tests present; 154/154 full suite green
- Blockers: Manual startup check (f1-s05-startup-check.md) requires developer to run in editor
- Next: `/code-review src/core/game_coordinator.gd` then `/story-done production/epics/game-coordinator/story-001-main-scene-game-coordinator-scene-container.md`

## Session Extract — /code-review 2026-07-05 (GameCoordinator)
- File: `src/core/game_coordinator.gd`
- Verdict: APPROVED WITH SUGGESTIONS — no BLOCKING findings
- Suggestions applied: %SceneContainer unique-name (ADR-0009 Migration Plan drift fixed), TODO marker on unused _npc_system, EC-SAVE-10 step 1 + _on_save_failed tests added, change_scene_to_file() CI lint step wired in (was comment-only)
- Tests: 156/156 full suite after fixes

## Session Extract — /story-done 2026-07-05 (GameCoordinator)
- Verdict: COMPLETE WITH NOTES
- Story: `production/epics/game-coordinator/story-001-main-scene-game-coordinator-scene-container.md` — main.tscn + GameCoordinator Root Node + SceneContainer Child Setup
- Blocking gap found and fixed during closure: NpcSystem was never actually instantiated anywhere in the scene tree, contradicting ADR-0004 ("must be present in the root game scene at startup"). Added as a child node of main.tscn; new structural test added. 157/157 full suite green after fix.
- Tech debt logged: 2 items (run/main_scene still points at prototype scene pending F1-S07; game_initialized(true) first-launch path is manual-only, not automated — docs/tech-debt-register.md)
- Sprint 1 (Foundation layer) Must Have stories are now ALL done (F1-S01 through F1-S05)
- Next recommended: F1-S07 (LoftRoom.tscn placeholder, nice-to-have, now unblocked) OR sprint close-out sequence (`/smoke-check sprint` → `/team-qa sprint` → `/retrospective` → `/gate-check` → `/sprint-plan new` for Sprint 2 / Core layer)

## Session Extract — /story-done 2026-07-05 (F1-S07 LoftRoom placeholder)
- Verdict: COMPLETE
- Story: `production/stories/foundation/f1-s07-loft-room.md` — created fresh (was referenced in sprint-status.yaml but never authored)
- Files changed: `scenes/loft/LoftRoom.tscn` (created, bare Node2D root, no content), `production/qa/evidence/f1-s07-loft-room-placeholder.md` (created)
- Verified headlessly via the exact SceneContainer load pattern (`load().instantiate() + add_child()`) — no errors. No interactive editor session available for a true visual check.
- Noted: local Godot binary updated from 4.7.beta5 to real 4.7.stable.official.5b4e0cb0f mid-session — reran full 157-test suite under the real stable build, still green
- Tech debt logged: None (0 new items)
- **Sprint 1 (Foundation layer) is now 100% complete — all 7 stories done (F1-S01 through F1-S07)**
- Next recommended: Sprint close-out sequence (`/smoke-check sprint` → `/team-qa sprint` → `/retrospective` → `/gate-check` → `/sprint-plan new` for Sprint 2 / Core layer: Dialogue System + Location/Navigation System)

<!-- QA RUN: 2026-07-05 | Sprint: 1 | Verdict: APPROVED WITH CONDITIONS | Report: production/qa/qa-signoff-sprint-1-2026-07-05.md -->
- Sprint 1 smoke check PASS (157/157) + QA sign-off APPROVED WITH CONDITIONS. One carry-over item: F1-S05 manual startup checklist needs an actual interactive Godot editor run (only verified headlessly so far) — tracked for Sprint 2, not blocking.
- Next recommended: `/retrospective` → `/gate-check` → `/sprint-plan new` (Sprint 2 / Core layer)

## Session Extract — /gate-check 2026-07-06 (Pre-Production → Production)
- Verdict: CONCERNS (all 4 directors: CONCERNS, none NOT READY). Held at Pre-Production.
- Punch list: (1) /create-control-manifest, (2) Reputation System GDD, (3) Core-layer epics/stories, (4) UX specs + entity inventory
- Item 1 DONE: docs/architecture/control-manifest.md written (9 ADRs extracted)
- Item 2 IN PROGRESS: /design-system Reputation System — skeleton created at design/gdd/reputation-system.md
  - Key locked facts: write interface `add_reputation_delta(source: String, amount: int)` already consumed by Show Outcome GDD (Approved) — do not rename; delta range ≈ −31 to +28/show; Reputation owns the final score floor/bounds; NPC/Character owns "reputation contribution weight" per character (mentor role weighted higher); Pillar 2 forbids any visible numeric score
- Sections written: Overview, Player Fantasy, Detailed Design (Core Rules, States/Transitions, Interactions)
- Key decisions: score 0-100 start 50; MVP writer = Show Outcome only; no decay; floor-at-0 sets `reputation.burned_bridges` world_state flag; append-only history log (act/source/amount/resulting_score); 3 tiers (Unknown/Respected/Renowned) via get_reputation_tier(), no raw-number read API
- Sections written: + Formulas (R-F1 clamp, R-F2 tier classification 0-59/60-89/90-100, anti-skip rationale), Edge Cases (6), Dependencies (NPC/Character downgraded to soft/forward-looking), Tuning Knobs (STARTING_SCORE, TIER_RESPECTED_MIN, TIER_RENOWNED_MIN)
- Sections written: + Acceptance Criteria (16, qa-lead-consulted, flagged R-F2 anti-tier-skip needs explicit +28 max-delta cross-reference — added), Visual/Audio + UI Requirements (both "None, by design" — Pillar 2), Open Questions (3: dialogue-feel validation deferred to Vertical Slice, contribution_weight formula ownership deferred to future GDDs, write-only-in-MVP scoping question)
- **Reputation System GDD COMPLETE** — all 8 required + 3 optional sections written to design/gdd/reputation-system.md. Self-check passed. systems-index.md updated (Status: Designed pending review, NPC/Character dependency downgraded to soft/forward-looking, Progress Tracker updated).
- Item 2 of gate-check punch list DONE. Remaining: (3) Core-layer epics/stories, (4) UX specs + entity inventory
- Next: run `/design-review design/gdd/reputation-system.md` in a fresh session (never inline), then continue punch list item 3 (`/create-epics layer: core`)

## Session Extract — /design-review + /propagate-design-change 2026-10-21/22 (Reputation System)
- /design-review (full, 6 agents): **NEEDS REVISION** — 9 blocking (cross-GDD model conflict, wrong scope tier, nonexistent Scene/Act API, wrong weight ownership, broken tier maths/knob ranges, false pacing claim, 5/16 ACs unpassable). Logged in design/gdd/reviews/reputation-system-review-log.md.
- User decisions: D1 4 tiers (dismissed <35 / unknown <60 / respected <85 / renowned), D4 **pure trust-weighted read model** (Show Outcome stops writing reputation), D5 burned_bridges cut, D8 tier + trend + tier-change flags; recompute on events (session/show/load); only NPCs with authored weight count; departed NPCs keep last trust; defaults D2/D3/D6/D7 accepted.
- design/gdd/reputation-system.md REWRITTEN (status: In Revision; 20 ACs; thresholds provisional — OQ-REP-2). NOT re-reviewed yet.
- /propagate-design-change APPLIED (uncommitted): ADR-0002, 0003, 0008, 0009 updated in place; GDDs show-outcome (+ ghost_show_trust_penalty −5, AC-86), dialogue-system, npc-character, save-load, scene-act, systems-index. Report: docs/architecture/change-impact-2026-10-22-reputation-system.md.
- Also this session: CI bumped to Godot 4.7 + 4.8 beta note in VERSION.md (committed fd405e7).
- **Still open**: ADR-0010 (Reputation architecture) via /architecture-decision; regenerate architecture.md + control-manifest.md (stale: stub rule l.152, EC-SAVE-10 l.31); tr-registry entries; GameCoordinator code/story wiring; re-review of the revised GDD in a fresh session; THEN punch-list item 3 (/create-epics layer: core) and 4 (UX specs + entity inventory). **Nothing from the revision is committed yet.**

## Session Extract — /architecture-decision 2026-10-22 (ADR-0010 Reputation System)
- ADR-0010 written (Proposed): docs/architecture/adr-0010-reputation-system.md. Autoload #8, no class_name; GameCoordinator injects dependencies via idempotent `configure(...)` (Callables) and wires triggers with handler methods (never Callable.bind); `trust_changed` -> mark_dirty(), recompute at session/show/load/init; only `session` honours dirty; tier flags set-new-then-clear-old, never set false; JSON numbers parse as float; wrapper/impl split for the re-entrancy guard.
- Engine specialist (godot-specialist) found 3 BLOCKING (JSON int->float, bind() argument order, stuck re-entrancy flag) — all fixed in the ADR. TD-ADR skipped (lean).
- GDD synced (design/gdd/reputation-system.md: dirty flag, init reason, 0.001-resolution tier compare, set/clear rule, test seam via configure(), AC-21..24). Registry updated (9 new stances + 4 referenced_by; YAML validated). technical-preferences ADR log updated.
- **Uncommitted** (since 1a3d4e4): ADR-0010, GDD sync, registry, technical-preferences line.
- **Still open**: amend ADR-0002 sketch (show recompute -> `show_resolved` handler; add trust_changed/init handlers) and ADR-0008 (`show_resolved` emitted after all show-night set_trust and before act_show_completed()); regenerate architecture.md (Autoload list #8, Show Outcome row, stubs note) + control-manifest.md; tr-registry entries via /architecture-review (fresh session); GameCoordinator code/story wiring; re-review revised Reputation GDD (fresh session); then punch list items 3 (Core epics) and 4 (UX specs + entity inventory).
- ADR-0002 handler sketch and ADR-0008 `show_resolved` ordering contract AMENDED (done, uncommitted). Remaining open: regenerate architecture.md + control-manifest.md; tr-registry via /architecture-review (fresh session); GameCoordinator code/story wiring; re-review revised Reputation GDD (fresh session); punch list 3 (Core epics) and 4 (UX specs + entity inventory).
- architecture.md (v3) and control-manifest.md (2026-10-22) UPDATED, uncommitted. Manifest holds ADR-0010 rules in a marked Provisional block (ADR is Proposed). architecture.md gained OQ-6 (act_show_completed signal-vs-method inconsistency between ADR-0002 and ADR-0008/0003) and OQ-7 (tier thresholds). Remaining open: GameCoordinator code/story wiring (+ step-5 TODO stub in src/core/game_coordinator.gd); tr-registry via /architecture-review (fresh session); re-review revised Reputation GDD (fresh session); punch list 3 (Core epics) and 4 (UX specs + entity inventory).

## Session Extract — /create-epics layer: core 2026-10-22
- Created `production/epics/dialogue-system/EPIC.md` (ADR-0001, 7/7 TR-DLG traced, engine risk HIGH) and `production/epics/location-navigation/EPIC.md` (ADR-0006, 7/7 TR-LOC traced, MEDIUM). Index updated. PR-EPIC skipped (lean).
- Deferred by user decision: Reputation epic (GDD In Revision, ADR-0010 Proposed, no TR-REP entries) — create after fresh-session GDD re-review + /architecture-review. Economy has no GDD/ADR (cannot epic).
- Sequencing constraint: Location epic needs `scene-act-system` Story-002 (request_transition / on_scene_loaded are stubs, `TODO(Story-002)`).
- Gate punch list: item 3 epics DONE; stories not yet created. Remaining: `/create-stories dialogue-system`, `/create-stories location-navigation`, then UX specs + entity inventory. Uncommitted.

## Session Extract — /create-stories dialogue-system + location-navigation 2026-10-22
- Dialogue: 10 stories written (8 Logic, 1 Integration, 1 Config/Data); Location: 5 stories (2 Logic, 3 Integration). EPIC.md + index updated for both. QL-STORY-READY skipped (lean); test specs derived from GDD ACs.
- Decision: **GDD wins over ADR-0001** where they conflict (TL choices invisible, gating on trust_stored, one-argument has_flag). Epics carry an "Open Amendments" list; ADR-0001, TR-DLG-003, control manifest and epic overview text still to be amended, plus Location-side drift (request_transition takes location_id, act_advanced not act_boundary_entered, GameScene missing in src/).
- UI/visual/audio Dialogue ACs 47–95 and Location travel-screen ACs deliberately not in these stories — need Presentation (Dialogue Screen / UI) epics.
- Sequencing: `scene-act-system` Story-002 (transition handshake) gates Location 003/005. Suggested start: scene-act Story-002, Dialogue 001–003, Location 001–002.
- Uncommitted: 15 story files + EPIC/index edits. Next: amendment pass for ADR/manifest/epics (optional), then UX specs + entity inventory (gate punch list item 4), then /sprint-plan new.

## Session Extract — ADR amendment pass 2026-10-22
- Amended (uncommitted): ADR-0001 (Amendment History; TL invisible, trust_stored gating, no get_world_state/lock_reason, condition type table, 4.7/GdUnit4, Alternative A re-worded — decision unchanged), ADR-0006 (Amendment History; SceneContainer swap, GameScene.on_scene_loaded, no change_scene_to_file), tr-registry TR-DLG-003/006 text, control-manifest Dialogue lock/gating rules + nathanhoad rationale, both epics' amendment sections.
- Still open (GDD text, not ADRs): dialogue-system.md 7.1 two-arg has_flag, Formula 6 rotation index per band, 5+ choices release behaviour; location-navigation.md Rule 6 step 5 / act_boundary_entered / two-arg has_flag / current_location_id table / duplicate AC-L8.

## Session Extract — GDD fixes 2026-10-22 (8 of 8 addressed, uncommitted)
- dialogue-system.md: §7.1/7.3 single-key flag API; per-band interstitial rotation (Rule 1.5, Formula 6 schema, AC 2); 5+ authored choices → cap to first 4 available after lock filtering (Edge Cases, UI table, AC 52). Story 008 + epic aligned.
- location-navigation.md: request_transition(location_id) + scene_file_path as validated mirror + OQ-LOC-1 resolved; single-key flag calls + make_key helper; current_location_id holds departing location while TRANSITIONING; duplicate AC-L8 -> distance AC is now AC-L11 (Story 001 updated).
- Cross-document finding resolved by decision: canonical act-change signal is `act_boundary_entered(act_id: int)`. Amended ADR-0003, scene-act.md payload (StringName -> int), ADR-0006, ADR-0010, architecture.md, scene-act EPIC, Location Story 003/EPIC. Code still emits `act_advanced`; rename carried by scene-act Story-002 AC + tech-debt register entry.
- Epic amendment sections for Dialogue and Location now list only residual items (src/dialogue vs src/core convention; GameScene missing until Location Story 005).
