# Active Session State

**Task**: Scene/Act GDD revision — COMPLETE
**Status**: All 13 blocking items from design-review resolved. dialogue-system.md BUG-12 also fixed.
**Completed**: 2026-05-04

## Revision Summary — design/gdd/scene-act.md

All blocking items from the `/design-review design/gdd/scene-act.md` NEEDS REVISION verdict have been addressed:

| Blocker | Resolution |
|---|---|
| BUG-04/05: `flags_set_on_enter: Array[StringName]` can't express entity/value flags | `FlagAssignment` Resource class added; field type changed to `Array[FlagAssignment]` |
| BUG-01: `act_advancement_ready` missing from Interactions table | Added to Dialogue System → Scene/Act row |
| BUG-02: Rule 4 advancement flow doesn't apply `flags_set_on_enter` via API | Rule 4 updated: each entry applied via `FlagAssignment.event`, `.entity`, `.value` |
| BUG-03: `_advancement_ready_fired` not reset on failed `try_advance_act()` | Rule 4 updated: reset on failure; AC 38 added |
| BUG-06: Rule 9 bark rotation order (advance-then-serve skips index 0) | Clarified as serve-then-advance; AC 30 verifies |
| BUG-07: `BarkRotationEntry` untyped inner dict | Named inner class `BarkRotationEntry` with typed fields |
| BUG-08: F3 hardcodes `60` instead of referencing `WARM_MAINTAIN` | F3 updated to `WARM_MAINTAIN (60)` with registry reference |
| BUG-09: AC 32 asserts per-band cursor persistence that doesn't exist | AC 32 corrected: cursor resets to 0 on band change |
| BUG-10: OQ 5 (bark suppression) unresolved | Rule 10 updated with attenuation rule; OQ 5 marked resolved |
| BUG-11: No authoring rules for flag-gated silent interactables | Rule 11 B6 added: narrator_bark or visual-inactive required |
| BUG-12: `economy.debt_incurred` key in dialogue-system.md mismatches Scene/Act convention | Fixed in dialogue-system.md Rule 7.3 table → `economy.debt.incurred` |
| R1: `preferred_story_flags` field missing from `ActDefinition` | Added to `ActDefinition` schema |
| R9: F2 lacks interface contract (who computes `effective_price`) | F2 updated: Artwork System reads multiplier, performs multiplication |

### Additional improvements applied
- Rule 11: B5 (flag breadcrumb requirement), B7 (consequence-flag authoring convention)
- ACs 7/8: push_error → "error-level message logged" language
- AC 15: removed "same frame" language; "no intermediate await"
- AC 16: rewrote precondition (was ambiguous — all flags pre-set contradicted test purpose)
- ACs 36–39: new ACs for LOADING→IDLE, IDLE→TRANSITIONING, _advancement_ready_fired reset, value-flag gate
- OQs 6/7: new open questions for observed_objects deferred feature and Acts 1/3/5 prototype path
- Required Cross-GDD Updates section: all three items (A, B, C) marked ✅ Applied 2026-05-04

## Systems Status

| System | Status |
|---|---|
| Dialogue System | **Approved** ✅ (cross-GDD updates + BUG-12 key fix applied) |
| Artwork System | **Approved** ✅ |
| NPC / Character System | **Approved** ✅ (cross-GDD updates applied) |
| Scene / Act System | **In Review (Revised)** — revision complete; ready for re-review |

## Next Steps

1. Run `/design-review design/gdd/scene-act.md` — re-review after full revision pass
2. If approved: run `/review-all-gdds` — holistic cross-system review across all 4 GDDs
3. If approved: run `/consistency-check` — verify registry after all changes
4. Update systems-index.md to mark Scene/Act as Approved (after re-review verdict)
