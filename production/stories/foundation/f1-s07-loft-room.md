# Story F1-S07: LoftRoom.tscn Placeholder Scene

> **Epic**: Game Coordinator (nice-to-have addendum — no dedicated epic; scoped directly from `production/sprints/sprint-1.md`)
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Visual/Feel
> **Estimate**: 0.5 days
> **Manifest Version**: N/A — control manifest not yet created (pre-implementation)
> **Last Updated**: 2026-07-05

## Context

**GDD**: None — placeholder scene only, no gameplay content
**Requirement**: N/A — no TR-ID; this is scaffolding for F1-S05's `SceneContainer`, not a GDD-driven feature
**ADR Governing Implementation**: ADR-0009 §GameCoordinator (SceneContainer load pattern) — this scene is a target for `load().instantiate() + add_child()`, nothing more

**Engine**: Godot 4.7 | **Risk**: LOW — trivial empty scene, no new APIs

## Acceptance Criteria

*From `production/sprints/sprint-1.md` (F1-S07 row) and `production/qa/qa-plan-sprint-1-2026-05-29.md` (§F1-S07):*

- [ ] `LoftRoom.tscn` exists at `res://scenes/loft/LoftRoom.tscn`
- [ ] Scene loads cleanly via `SceneContainer` (`load().instantiate() + add_child()`) without crash or error
- [ ] No `push_error` or assertion failures in the Godot debug console on scene load
- [ ] Scene is visually empty — no artwork content, no NPC content (correct for a placeholder; real content is Feature/Core-layer scope)

## Implementation Notes

- Root node: `Node2D` (matches this project's 2D CanvasItem rendering convention per `technical-preferences.md`)
- No script required — a bare scene is sufficient to prove the `SceneContainer` swap pattern works end-to-end
- Do NOT wire a `SceneDefinition` `.tres` resource pointing at this scene yet — that's `scene-act-system/story-002` (transition handshake) scope, not this story
- Do NOT add a `HotspotController` or any Location/Navigation wiring — that system doesn't exist yet (Core layer)

## Out of Scope

- Any real loft artwork, wall slots, or NPC content (Feature layer — Loft/Wall Arrangement, ADR-0007)
- `SceneDefinition` resource registration with `SceneActManager` (Scene/Act System story-002)
- Setting `project.godot`'s `run/main_scene` to `res://main.tscn` (tracked separately in `docs/tech-debt-register.md`, deferred until there's reason to make the game actually launchable end-to-end)

## QA Test Cases

*From `production/qa/qa-plan-sprint-1-2026-05-29.md` §F1-S07 — no automated test required.*

**Manual verification** (developer-verified):
- [ ] `LoftRoom.tscn` loads via `SceneContainer` without crash
- [ ] No error messages in Godot debug console on scene load
- [ ] Scene is visually empty (no artwork) — correct for a placeholder

**Sign-off**: Developer self-sign-off acceptable for a placeholder scene.

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**: `production/qa/evidence/f1-s07-loft-room-placeholder.md` (brief note + date)

## Dependencies

- Depends on: F1-S05 (GameCoordinator + SceneContainer) — DONE
- Unlocks: nothing blocking — this is a leaf nice-to-have. Real loft content depends on Feature-layer epics (Loft/Wall Arrangement), not on this placeholder.

## Completion Notes
**Completed**: 2026-07-05
**Criteria**: 4/4 passing
**Deviations**: None
**Test Evidence**: `production/qa/evidence/f1-s07-loft-room-placeholder.md` — verified headlessly (no interactive Godot editor session available), covers scene-load correctness via the exact SceneContainer load pattern
**Code Review**: Skipped — trivial empty-scene placeholder, no code to review (bare `.tscn` with no attached script)
