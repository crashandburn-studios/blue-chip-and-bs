# Active Session State

**Task**: Show Outcome System — /design-review Pass 1
**Status**: Revision applied 2026-05-18 — **Pending re-review** 🔄
**File**: design/gdd/show-outcome.md

## Systems Status

| System | Status |
|---|---|
| Dialogue System | **Approved** ✅ *(cross-GDD flag API migration applied)* |
| Artwork System | **Approved** ✅ *(X-LW-2 + X-LW-3 applied 2026-05-10)* |
| NPC / Character System | **Approved** ✅ *(X-LW-1 applied 2026-05-10)* |
| Scene / Act System | **Approved** ✅ 2026-05-05 |
| Location / Navigation System | **Approved** ✅ 2026-05-07 |
| Loft / Wall Arrangement System | **Approved** ✅ 2026-05-10 |
| Show Outcome System | **In Review** — Pass 1 revision applied 2026-05-18 |

## Open Cross-GDD Work

| # | Target | Change | Status |
|---|---|---|---|
| D | Artwork System | `asking_price` `@export_range` ceiling $50k → $30k | ❌ Pending (non-blocking) |
| OQ-8 | Narrative Director | Narrator identity decision | ❌ Deferred |
| X-SO-1 | NPC/Character System | `show_reactions: Array[ShowReaction]` Layer H | ❌ Pending — apply before re-review or at approval |
| X-SO-2 | Scene/Act System | `act_show_completed(show_type_id, outcome_quality)` signal definition | ❌ Pending — OQ-SO-2 resolved in Show Outcome GDD; Scene/Act GDD needs update |

## Show Outcome Pass 1 — What Was Done

/design-review verdict: **NEEDS REVISION** (9 blocking items)

All 9 blockers resolved in-session:
1. `outcome_quality` — defined as `StringName`, derived from rep_delta tier
2. Result tiers + `show_value_multiplier` — Schema SO-S5 added (4 tiers: acclaimed/received/mediocre/failed)
3. Controversy denominator — fixed ×3 → ×1
4. Undefined constants — ARTWORK_STREET_CRED_MAX=3, ARTWORK_CONTROVERSY_MAX=3, WARM_MAINTAIN=60
5. Cursed artwork — SO-F3 formula added; compute_curse_penalty() term in SO-F2
6. Dynamic ambient layer — Rule 13 added (COLD/WARM/ELECTRIC states)
7. Ghost show — redesigned: −3 rep penalty (was −8), absent_from_show flags, morning-after beat
8. Sale price timing — pre-show market_value specified in Rule 11
9. Commercial show-time agency — Rule 14 (press beat) added

12 recommended items still open (deferred to implementation pass or v2):
- Featured beat authoring contract (narrative-director)
- Overexposure audience-blindness (game-designer, v2)
- 8 AC rewrites (qa-lead)
- 7 missing AC coverage areas (qa-lead)
- 6 UX gaps (ux-designer, implementation pass)
- Post-show interest flag conversion model (economy-designer)
- Crasher resolution floor (economy-designer)

## Next Step

**Run: `/clear` then `/design-review design/gdd/show-outcome.md`**

Re-review in a clean session. The 9 blockers are addressed. The 12 recommended items may surface additional findings or some may be closed by the revision pass.
