# Epic: Scene/Act System

> **Layer**: Foundation
> **GDD**: `design/gdd/scene-act.md`
> **Architecture Module**: `SceneActManager` (Autoload)
> **Status**: Ready
> **Stories**: 2 stories — see table below

## Overview

Implements the Scene/Act System: the game's shared state backbone and scene transition authority. `SceneActManager` owns `world_state` (a flat `Dictionary[String, Variant]` of named flags), `current_act` (1–5), bark rotation cursors per (scene, NPC) pair, and scene transition coordination. It is the second Autoload to initialize (after SaveSystem) because all other systems depend on `world_state` being ready. Scene transitions are requested through `request_transition()` which emits `scene_transition_requested` — `GameCoordinator` handles the actual scene swap after save and blot animation complete. The five additive APIs (`on_scene_loaded`, `scene_transition_complete`, `scene_transition_failed`, `bark_triggered`) were added in the CONFLICT-2 amendment to support `LocationManager` and `UIManager` handshake requirements.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0003: Scene/Act System Architecture | `SceneActManager` Autoload; `world_state: Dictionary[String, Variant]`; dot-notation composite flag keys; `ActDefinition`/`FlagAssignment`/`SceneDefinition`/`SceneInteractable` as `.tres` Resource subclasses; bark rotation cursor per (scene_id, npc_id) | LOW |
| ADR-0002: Save/Load System | `"scene_act"` serializer registered in `SceneActManager._ready()` | MEDIUM (FileAccess.store_string() bool return — verified) |
| ADR-0008: Show Outcome System | Show interest flag key pattern `"show.interested.[npc_id].[artwork_id]"` written by ShowOutcomeManager, cleaned by `cleanup_expired_show_flags()` | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-ACT-001 | `current_act` tracked (1–5), advances on show night via `act_show_completed()` | ADR-0003 ✅ |
| TR-ACT-002 | `world_state` as flat key-value flag store (`Dictionary[String, Variant]`, dot-notation composite keys) | ADR-0003 ✅ |
| TR-ACT-003 | `FlagAssignment` sets flags on act entry (`ActDefinition.flags_on_enter`) | ADR-0003 ✅ |
| TR-ACT-004 | Bark rotation cursors per (scene, NPC) pair; `get_next_bark` / `reset_bark_rotation` API | ADR-0003 ✅ |
| TR-ACT-005 | Scene transitions authorized by `request_transition()` — emits `scene_transition_requested` signal | ADR-0003 ✅ |
| TR-ACT-006 | `ActDefinition` / `FlagAssignment` / `SceneDefinition` / `SceneInteractable` as authored Resource subclasses (`.tres`) | ADR-0003 ✅ |
| TR-ACT-007 | `current_act` and bark rotation cursors persist across sessions via `scene_act` serializer | ADR-0002 ✅ + ADR-0003 ✅ |
| TR-ACT-008 | EC-SAVE-10 post-load cleanup step 1: `cleanup_expired_show_flags()` | ADR-0003 ✅ |
| TR-ACT-009 | Show interest flags use dot-notation keys with act metadata (`show.interested.[npc_id].[artwork_id]`) | ADR-0003 ✅ + ADR-0008 ✅ |

## Implementation Notes

- `world_state` uses `String` keys, NOT `StringName` (see ADR-0003 Alternative A rationale — dot-notation composite keys would require `StringName` concatenation which is expensive and non-obvious)
- `SceneActManager` must have **zero `get_node()` calls** into the active scene tree — all scene communication via signals. Violation = code review failure.
- `request_transition()` sets `_pending_location_id` which is cleared by `on_scene_loaded()` / `on_scene_load_failed()`
- `ActDefinition.duplicate_deep()` must be used when copying act definitions to produce independent `FlagAssignment` instances
- Bark rotation: `get_next_bark(scene_id, npc_id)` returns `""` when rotation is exhausted — callers must handle empty string gracefully

## Signals (Additive APIs — CONFLICT-2 amendment)

Five signals consumed by other Foundation/Core systems — must all be wired:

| Signal | Consumer | Purpose |
|--------|----------|---------|
| `scene_transition_requested(scene_path)` | GameCoordinator | Triggers save + blot + scene swap |
| `scene_transition_complete(location_id)` | LocationManager | Scene has loaded; update current location |
| `scene_transition_failed` | LocationManager | Scene load failed; restore previous location |
| `bark_triggered(npc_id, text, duration)` | UIManager → BarkCardContainer | Display bark card |
| `act_boundary_entered(act_id: int)` | (consumers TBD at Feature layer) | Act boundary crossed |

## Definition of Done

This epic is complete when:
- All stories implemented, reviewed, and closed via `/story-done`
- Flag set/get/clear round-trip passes (Boolean, int, and String values)
- Act advancement increments `current_act`; capped at 5; applies `flags_on_enter`
- Bark rotation returns sequential keys; returns `""` when exhausted
- `request_transition()` emits `scene_transition_requested` with correct scene path
- `on_scene_loaded()` emits `scene_transition_complete` with `_pending_location_id`
- `on_scene_load_failed()` emits `scene_transition_failed` and clears `_pending_location_id`
- `cleanup_expired_show_flags()` removes past-act show interest keys without crash
- Save/load round-trip preserves `world_state`, `current_act`, and bark cursors
- Unit tests in `tests/unit/scene_act/` pass; integration tests in `tests/integration/scene_act/` pass
- Code review confirms: zero `get_node()` calls from SceneActManager into active scene

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [world_state Flag API + Act Advancement + Bark Rotation + ActDefinition Resource](story-001-world-state-act-advancement-bark-rotation.md) | Logic | Ready | ADR-0003 |
| 002 | [Scene Transition Handshake + Serializer Registration + Save/Load Round-Trip](story-002-transition-handshake-and-serializer.md) | Integration | Complete | ADR-0003 + ADR-0002 + ADR-0008 |

## Next Step

Run `/story-readiness production/epics/scene-act-system/story-001-world-state-act-advancement-bark-rotation.md` before starting Story 001, then `/dev-story` to begin implementation.
