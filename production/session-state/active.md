# Active Session State

**Task**: NPC / Character System GDD — Second Re-Review + Revision Complete
**Status**: Revision Complete — RE-REVIEW NEEDED in Fresh Session
**File**: design/gdd/npc-character.md
**Completed**: 2026-04-25

## Progress

- [x] Phase 1: Read game concept
- [x] Phase 2: Enumerate explicit + implicit systems (19 total)
- [x] Phase 3: Dependency mapping — layers + circular dep noted (Reputation ↔ Show Outcome)
- [x] Phase 4: Priority assignment — user approved
- [x] Phase 5: Systems index written to design/gdd/systems-index.md
- [x] Artwork System GDD — all sections complete and approved
- [x] NPC / Character System GDD — all sections written
- [x] NPC / Character System GDD — first adversarial review; 12 blocking items; all resolved same session
- [x] NPC / Character System GDD — second adversarial review; 6 new blocking items found
- [x] NPC / Character System GDD — all 6 new blocking items resolved in this session
- [ ] NPC / Character System GDD — **RE-REVIEW NEEDED** (run `/design-review design/gdd/npc-character.md` in a fresh session)

## Files Modified This Session

- `design/gdd/npc-character.md` — 10 changes:
  1. Status header → "Review Pending"
  2. EC-2: DEPARTURE_FALLBACK constant defined ("They're gone.")
  3. EC-3: fallback changed from base interstitial_lines[0] to DEPARTURE_FALLBACK
  4. Rule 7.1: OQ-1 resolved — act variant file convention [npc_id]_act[N].json, merge semantics
  5. Rule 7.5 (new): rotation index reset contract on act-boundary reload
  6. Formula NPC-4 (new): get_characters_at_location() pseudocode
  7. AC-NPC-003: "When" clause references get_character(npc_id).interstitial_lines
  8. AC-NPC-011: removed get_interstitial_line(); added DEPARTURE_FALLBACK; added Rule 7.5 index reset
  9. AC-NPC-016: test approach rewritten with catalog_reload_count counter
  10. OQ-1: replaced with resolved decision note

- `design/gdd/artwork-system.md`:
  - Layer B artist_relationship_gate schema: String or null → {npc_id, min_trust?, required_flag?} or null

- `design/gdd/dialogue-system.md`:
  - Rule 1.5: single static line → rotated array; index reset on reload
  - AC #2: references rotation array

- `design/gdd/systems-index.md`:
  - NPC/Character System: "In Revision" → "Review Pending"

- `design/gdd/reviews/npc-character-review-log.md`:
  - Second review entry appended

## Key Decisions Made

- OQ-1 resolved: option (a) — [npc_id]_act[N].json with merge semantics
- DEPARTURE_FALLBACK: "They're gone."
- Rotation index ownership: Dialogue System (confirmed)
- Rotation index reset: must reset to 0 on any act-boundary reload (Rule 7.5)

## Open Questions Remaining (in npc-character.md)

- OQ-2: angle quality gate enforcement — no owner/deadline
- OQ-3: ambient_sfx_palette resolution (Audio System GDD)
- OQ-4: Reputation System — do departed characters contribute to score?
- OQ-5: Show Outcome System — do departed artists participate in npc_reactions?
- OQ-6: In-scene sprite spec — deferred to Location/Navigation GDD

## Next Session

Run: `/design-review design/gdd/npc-character.md`
