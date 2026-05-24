# Review Log: Save / Load System

## Review — 2026-05-23 — Verdict: NEEDS REVISION → Revised in session

Scope signal: M
Specialists: game-designer, systems-designer, qa-lead, godot-gdscript-specialist, ux-designer, creative-director (senior)
Blocking items: 10 | Recommended: 7
Summary: Strong technical spine and Player Fantasy. Blocked by two critical ADR-0002 bugs (wrong virtual path API; Windows rename failure after first save), unresolved Pillar 2/4 collision on loft arrangement volatility, three cross-GDD contradictions (NPC serializer key/persistence, Artwork field name, show.interested.* schema), and missing modal UX specs. All 10 blockers resolved in-session: ADR fixed, loft trigger added, show_interest_state dictionary specified, cross-GDD fixes flagged in OQ-SL-4. Re-review required — cross-GDD changes (NPC, Loft/Wall, Show Outcome, Dialogue GDDs) should be applied first.
Prior verdict resolved: N/A — first review

## Review — 2026-05-24 (lean re-review) — Verdict: APPROVED
Scope signal: L
Specialists: none (lean mode)
Blocking items: 0 (GDD) | 1 pre-implementation task (ADR-0002 update) | Recommended: 2
Summary: GDD approved on third pass. Design is complete, internally consistent, and implementable. All six second-review blockers confirmed resolved. Pre-implementation requirement: ADR-0002 must be updated to reflect game_initialized(is_new_game: bool) signal, all save triggers (scene_transition_requested, act_show_completed, arrangement_changed), GameCoordinator post-load cleanup orchestration, full serializer key set, and complete GDD Requirements Addressed table — ADR currently reflects only the original single-trigger design from 2026-04-24. Recommended: clarify migration callable terminology in AC-30/31 vs ADR inline approach; add edge case for second primary-corrupt rename collision in EC-SAVE-03.
Prior verdict resolved: Yes — 6 second-review blockers resolved 2026-05-24

## Review — 2026-05-24 — Verdict: NEEDS REVISION (second revision required → revised in session)
Scope signal: L
Specialists: game-designer, systems-designer, qa-lead, godot-specialist, ux-designer, creative-director (senior)
Blocking items: 6 | Recommended: 5
Summary: GDD had improved substantially from first review — OQ-SL-4 cross-GDD propagation clean, scope well-bounded, registration pattern solid. Second review surfaced: (1) architectural contradiction in EC-SAVE-10 (`_post_load_cleanup()` caller — SaveSystem cannot call game systems directly; GameCoordinator should own post-load orchestration); (2) F-1 type guard unimplementable in GDScript (JSON always returns float; `typeof` check is always false; fixed to `floor()` pattern); (3) EC-SAVE-13 Player Fantasy violation (NPC `interrupted_session_greeting` variant acknowledges save system exists); (4) OQ-SL-3 still blocking (GDD demanded a choice but deferred to ADR simultaneously); (5) missing PROMINENT modal dismissal path; (6) loft trigger ACs deferred again. All 6 resolved in-session: GameCoordinator owns post-load, F-1 formula corrected, EC-SAVE-13 variant removed, OQ-SL-3 chose Option A (`is_new_game: bool`), PROMINENT dismissal specified (any input after 3s), AC-65/66/67 added. ADR-0002 requires follow-up update for `game_initialized(is_new_game: bool)` signature.
Prior verdict resolved: Yes — 10 first-review blockers resolved 2026-05-23
