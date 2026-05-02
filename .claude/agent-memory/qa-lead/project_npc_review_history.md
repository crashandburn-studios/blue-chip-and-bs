---
name: NPC Character GDD Review History
description: Four review passes on npc-character.md; current open blockers from pass 4
type: project
---

npc-character.md has completed four adversarial review passes as of 2026-05-01.

**Why:** The GDD is the authoritative spec for the character registry — every other system reads from it. Review quality here has outsized impact.

**How to apply:** When resuming work on this GDD, treat the pass 4 blockers as the starting point. Do not re-litigate resolved items from passes 1–3.

Pass 1 (2026-04-25): 12 blockers — completeness, `interstitial_line` → array conversion, departure gate bypass reframed as Pillar 4. All resolved.

Pass 2 (2026-04-25): 6 blockers — cross-GDD contract gaps (Artwork System schema, rotation index reset, EC-3/Rule 7.3 contradiction, NPC-4 formula, OQ-1 resolution, AC-NPC-016 determinism). All resolved.

Pass 3 (2026-04-26): 16 blockers — Player Fantasy gap (Layer F added), Rule 7.6 signal architecture, `extends RefCounted` base class, AC precision (031/032/033 added). 10 of 16 resolved in session; 6 deferred to pass 4.

Pass 4 (2026-05-01): 6 ACs rewritten/split (002, 003, 011a, 011b, 031, 032, 033). Portrait priority rule added (guarded > cold > warm > neutral). QA adversarial review found 4 BLOCKING and 2 RECOMMENDED issues:

BLOCKING:
1. AC-NPC-031/032 test Dialogue System behavior; untestable at NPC System boundary. Must move to Dialogue System GDD; replace here with data-contract AC for threshold constants.
2. Portrait priority rule (guarded > cold > warm > neutral) has NO AC. "TL-locked choice" trigger undefined for test purposes.
3. AC-NPC-011b: "(or interstitial_lines: [])" permits single-fixture test; departure empty-array branch uncovered. Needs split into 011b/011c.
4. AC-NPC-003: Given clause uses "either/or" but Fixture Requirement mandates two separate tests. Structurally two ACs written as one. Needs split into 003a/003b.

RECOMMENDED:
5. AC-NPC-016: `catalog_reload_count` property not in Rule 8 API table.
6. AC-NPC-012: Assertion 4 (log capture) uses different verification mode than assertions 1-3; no note; partial-failure masking risk.
