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

### Remaining pre-implementation tasks
- [ ] Update ADR-0001 engine stamp 4.6 → 4.7
- [ ] Update ADR-0002 engine stamp 4.6 → 4.7
- [ ] Write ADR-0003: Scene/Act System Architecture
- [ ] Write ADR-0004: NPC/Character System Architecture
- [ ] Write ADR-0005: Artwork System Architecture
- [ ] Write ADR-0006: Location/Navigation System Architecture
- [ ] Write ADR-0007: Loft/Wall Arrangement System Architecture
- [ ] Write ADR-0008: Show Outcome System Architecture
- [ ] Write ADR-0009: UI System Architecture
- [ ] Create `production/milestones/technical-setup.md`
- [ ] Begin character visual profiles

## Next Step

Run `/architecture-decision` for the Foundation layer ADRs — start with ADR-0003 (Scene/Act System) as it owns world_state which everything else reads.

Recommended sequence:
1. Update ADR-0001 + ADR-0002 version stamps (5 minutes — maintenance edit)
2. `/architecture-decision` — "Scene/Act System Architecture" (ADR-0003)
3. `/architecture-decision` — "NPC/Character System Architecture" (ADR-0004)
4. `/architecture-decision` — "Artwork System Architecture" (ADR-0005)
5. Then Core layer: ADR-0006 (Location/Navigation)
6. `/sprint-plan` Technical Setup Sprint 1 once Foundation ADRs are Accepted
