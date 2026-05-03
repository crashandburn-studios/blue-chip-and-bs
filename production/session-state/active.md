# Active Session State

**Task**: /design-system scene-act — GDD COMPLETE, READY FOR REVIEW
**Status**: All sections written. Pending /design-review.
**Completed**: 2026-05-03

## Session Summary

Scene/Act System GDD (System #4) fully authored. Key design decisions made:

1. **Flag API**: Two-parameter `set_flag(event, entity?, value?)` with `Dictionary[StringName, Variant]` storage. Replaces prior `Dictionary[StringName, bool]`. Value flags (`economy.debt.incurred`) support bribery/loan-shark mechanics.
2. **Flag namespace**: `domain.event_name` (two segments) + optional entity qualifier. No entity names embedded in flag keys — specifics always go in parameters.
3. **Act advancement trigger**: Show completion (Artwork System calls `try_advance_act()`). ActDefinition.required_story_flags gates concurrent narrative conditions.
4. **One NPC per interactable**: Deterministic authoring. `narrator_bark` fallback for non-NPC objects.
5. **flag_set_on_click**: Advisory only. Authoring rule + QA AC enforcing it never gates anything.
6. **Two distinct signals**: `act_boundary_entered(act_id)` vs `scene_transition_requested(location_id)` — must never be conflated.
7. **Bark UI**: Cardstock lower-third card, auto-dismiss 3.5s, no portrait, no music duck.

## Files Modified This Session

| File | Change |
|---|---|
| design/gdd/scene-act.md | Created — full GDD, all 8 sections complete |
| design/gdd/systems-index.md | Scene/Act: Not Started → In Review; progress tracker updated |
| docs/engine-reference/godot/VERSION.md | Godot 4.6 → 4.7 target (prior session) |
| .claude/docs/technical-preferences.md | Engine line updated to 4.7 (prior session) |
| design/gdd/dialogue-system.md | Full revision pass, 12 blockers resolved (prior session) |
| design/gdd/reviews/dialogue-system-review-log.md | Review log entry appended (prior session) |

## Systems Status

| System | Status |
|---|---|
| Dialogue System | **Approved** |
| Artwork System | **Approved** |
| NPC / Character System | **Approved** |
| Scene / Act System | **In Review** |

## Key Open Questions in scene-act.md

- OQ1: MVP act count (3 vs 5) — no design impact, just array length
- OQ2: Market System integration — `market_flags_active` stub until Market GDD authored
- OQ3: Debt repayment / clearance mechanic — deferred to Economy design session
- OQ4: Bark UI visual design — deferred to Art Director / UX session
- OQ5: `requires_flag_event` + `requires_flag_entity` split — update scene data before implementation

## Next Steps

1. Run `/design-review design/gdd/scene-act.md` — full review with specialist agents
2. After approval: run `/review-all-gdds` for cross-GDD holistic review (4 GDDs now)
3. Design next system: Location/Navigation System (#5 in design order)
4. Resolve Open Question #7 (guarded portrait trigger) in dialogue-system.md before portrait art is commissioned
