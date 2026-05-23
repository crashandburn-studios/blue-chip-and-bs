# Active Session State

**Task**: Show Outcome System — APPROVED ✅ (Pass 8 re-review complete 2026-05-23)
**Status**: 8 required fixes applied in-session. Consistency check in progress.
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
| Show Outcome System | **Approved** ✅ 2026-05-23 *(Pass 8 — 8 surgical fixes applied)* |

## Open Cross-GDD Work

| # | Target | Change | Status |
|---|---|---|---|
| D | Artwork System | `asking_price` `@export_range` ceiling $50k → $30k | ❌ Pending (non-blocking) |
| X-SO-1 | NPC/Character System | `show_reactions: Array[ShowReaction]` + `trust_band_barks: Array[TrustBandBark]` Layer H + `decline_trust_threshold` field + `show.left_hostile.[npc_id]` flag | ✅ Applied 2026-05-21 |
| X-SO-2 | Scene/Act System | `act_show_completed(show_type_id, outcome_quality)` method on `SceneActManager` | ✅ Applied 2026-05-22 |

## Pass 8 — Fixes Applied (2026-05-23)

1. AC-52 arithmetic corrected: 24→21 per show type (42 total — matches Rule 15)
2. `compute_temperature_alignment` explicit `float()` cast on divisor
3. Stale "(without C_PENALTY)" label removed from PRESS_THRESHOLD tuning row
4. Ghost show variable-substitution token format specified: `{absent_npc_0}` / `{absent_npc_1}`
5. AC-53 false GUT API corrected — `assert_called_before()` → hand-rolled call-order spy
6. AC-84 / AC-85 added — `electric_source` derivation unit tests (3 cases + 2 tie-break)
7. AC-77 decomposed into AC-77a (flag stores snapshot value) + AC-77b (dialogue passes stored value)
8. SO-S5 MARKET_VALUE_CAP implementation gate sentence added

**Final AC count: 98**

## Deferred Recommended Revisions (13 items)

See Pass 8 review in design/gdd/reviews/show-outcome-review-log.md for full list. Key deferred items:
- ELECTRIC_THRESHOLD playtest target note (tuning knob)
- ELECTRIC + low outcome_quality explanatory note
- AC-79 CI fallback designation
- AC-13 DoR hard gate upgrade
- New ACs: must_attend_if_invited, available_for_show_types, interest flag expiry, interstitial suppression

## Next Step

Running `/consistency-check` — verify Show Outcome constants don't conflict with 6 other approved GDDs.
After that: `/design-system save-load` (next MVP system, #8 of 9).
