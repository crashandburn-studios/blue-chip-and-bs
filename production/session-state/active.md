# Active Session State

**Task**: `/create-architecture` — Master Architecture Document — **COMPLETE** ✅ 2026-05-24
**Status**: Architecture document written and TD-approved with conditions. Ready to author Foundation ADRs.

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

## Next Step

All 9 Feature-layer ADRs written (0003–0009). Technical Setup ADR phase complete.

Recommended sequence:
1. `/sprint-plan` — Technical Setup Sprint 1 (now that all ADRs are written)
2. `/architecture-review` — validate coverage in a **fresh session** (never run in same session as /architecture-decision)
3. Create `production/milestones/technical-setup.md`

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
5. Re-run `/architecture-review consistency` to verify drift is closed
6. ~~Promote ADRs 0003..0009 to Accepted~~ ✅ 2026-05-26
7. Run `/gate-check pre-production`
