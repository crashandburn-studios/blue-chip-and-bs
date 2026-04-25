# Active Session State

**Task**: NPC / Character System GDD — In Progress
**Status**: GDD Complete — All sections written; status set to Review Pending
**File**: design/gdd/npc-character.md
**Completed**: 2026-04-24

## Progress

- [x] Phase 1: Read game concept
- [x] Phase 2: Enumerate explicit + implicit systems (19 total)
- [x] Phase 3: Dependency mapping — layers + circular dep noted (Reputation ↔ Show Outcome)
- [x] Phase 4: Priority assignment — user approved
- [x] Phase 5: Systems index written to design/gdd/systems-index.md
- [x] Artwork System GDD — all sections complete and approved

## NPC / Character System GDD Sections

- [x] Overview
- [x] Player Fantasy
- [x] Detailed Design (Core Rules, Schema, States, Interactions)
- [x] Formulas
- [x] Edge Cases
- [x] Dependencies
- [x] Tuning Knobs
- [x] Visual/Audio Requirements
- [x] UI Requirements
- [x] Acceptance Criteria
- [x] Open Questions

## Artwork System GDD Sections

- [x] Overview
- [x] Player Fantasy
- [x] Detailed Design (Core Rules, Schema, State Machine, Interactions)
- [x] Formulas
- [x] Edge Cases
- [x] Dependencies
- [x] Tuning Knobs
- [x] Visual/Audio Requirements
- [x] UI Requirements
- [x] Cross-References
- [x] Acceptance Criteria
- [x] Open Questions

## Systems Count

- Total: 19
- GDD Done: 2 (Dialogue System, Artwork System)
- MVP Remaining: 7 (NPC/Character, Scene/Act, Location/Nav, Loft/Wall, Show Outcome, Save/Load, UI)
- Vertical Slice: 5
- Alpha: 2

## Next Design Order

1. NPC / Character System (MVP / Foundation — can parallel with Scene/Act)
2. Scene / Act System (MVP / Foundation — can parallel with NPC/Character)
3. Location / Navigation System (MVP / Core)
4. Loft / Wall Arrangement System (MVP / Feature)
5. Show Outcome System (MVP / Feature)
6. Save / Load System (MVP / Persistence)
7. UI System (MVP / Presentation)

## Open Blockers

- Entity registry (`design/registry/entities.yaml`) not yet populated with Artwork System entities.
  Candidates: ArtworkItem entity, MINIMUM_PRICE_RATIO, MARKET_VALUE_FLOOR, MARKET_VALUE_CAP_RATIO,
  STARTING_CASH, act price multipliers, thematic tag vocabulary, scale constants.
  Register before or during NPC/Character GDD authoring to prevent cross-system value conflicts.
