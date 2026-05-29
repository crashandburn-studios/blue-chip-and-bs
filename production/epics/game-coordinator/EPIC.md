# Epic: Game Coordinator

> **Layer**: Foundation (architectural glue — no GDD; defined in ADR-0009 §GameCoordinator)
> **GDD**: None — pure architecture module
> **Architecture Module**: `GameCoordinator` (root scene node) + `main.tscn` + `SceneContainer`
> **Status**: Ready
> **Stories**: 1 story — see table below

## Overview

Implements the root game scene and signal wiring layer. `main.tscn` is the persistent root scene — it is **never** replaced by `change_scene_to_file()` (which would destroy all Autoloads and UIManager). Instead, a `SceneContainer` child node holds the active game scene, which is swapped via `load().instantiate() + add_child()` / `queue_free()`. `GameCoordinator` owns the signal wiring between all Autoloads, registers game-level event handlers, and implements the two-condition transition gate: `_blot_mid_hold_reached` AND `_save_complete_for_transition` must both be true before the scene swap executes. It also emits `game_initialized(is_new_game: bool)` at startup, which is the trigger for the initial save on new games.

This epic is a Foundation-sprint prerequisite: all four Foundation Autoloads must be wired into `main.tscn` before any game scene can load.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0009: UI System Architecture §GameCoordinator | `main.tscn` as persistent root; `SceneContainer` child for active scene swapping; two-condition transition gate; `CONNECT_ONE_SHOT` for one-time lambda connections; `game_initialized` signal | LOW |
| ADR-0002: Save/Load System | `save_completed`, `save_failed` signals consumed by GameCoordinator; EC-SAVE-10 cleanup called in `_on_load_completed()` | MEDIUM (FileAccess — verified) |
| ADR-0003: Scene/Act System | `scene_transition_requested`, `scene_transition_complete` consumed by GameCoordinator | LOW |

## Architecture Constraints (from ADR-0009)

| Constraint | Consequence of Violation |
|---|---|
| `change_scene_to_file()` is FORBIDDEN | Destroys `main.tscn` including GameCoordinator and UIManager — use `load().instantiate() + add_child()` only |
| `GameCoordinator` must not call `get_node()` on Autoloads by path | Use Autoload global name directly (`SceneActManager.request_transition(...)`) |
| `_blot_mid_hold_reached` AND `_save_complete_for_transition` both required | Scene swap before either condition = unsaved data + torn blot animation |
| EC-SAVE-10 cleanup must run in fixed order before IDLE | Skipping or reordering cleanup corrupts show flags / slot IDs |

## Signal Connections Owned by GameCoordinator

| Signal Source | Signal | Handler |
|---|---|---|
| `SceneActManager` | `scene_transition_requested(scene_path)` | `_on_transition_requested` — stores `_pending_scene_path`, starts save + blot |
| `SaveSystem` | `save_completed` | `_on_save_completed` — sets `_save_complete_for_transition`; triggers scene swap when both conditions met |
| `SaveSystem` | `save_failed` | `_on_save_failed` — aborts transition; emits error via UIManager |
| `UIManager` | `blot_mid_hold` | `_on_blot_mid_hold` — sets `_blot_mid_hold_reached`; triggers scene swap when both conditions met |
| `SceneActManager` | `scene_transition_complete` | `_on_scene_transition_complete` — calls `NpcSystem.on_scene_loaded()` etc. |
| `ShowOutcomeManager` | `act_show_completed` | `_on_act_show_completed` — triggers save; calls `SceneActManager.act_show_completed()` |
| `DialogueManager` | `session_completed` | `_on_session_completed` — triggers save (if not show-active) |
| `WallArrangementManager` | `arrangement_changed` | `_on_arrangement_changed` — triggers save |

## Definition of Done

This epic is complete when:
- All stories implemented, reviewed, and closed via `/story-done`
- `main.tscn` loads without crash or assertion failure
- All 4 Foundation Autoloads initialize in correct order (SaveSystem → SceneActManager → ArtworkCatalog → SaveLoadManager) before GameCoordinator `_ready()` fires
- `SceneContainer` node present in scene tree
- `game_initialized(is_new_game: true)` emitted on first launch; `(is_new_game: false)` on subsequent loads
- Scene swap test: `scene_transition_requested` → both conditions met → `load().instantiate() + add_child()` executed; old scene freed
- `change_scene_to_file()` is absent from codebase (grep confirms)
- EC-SAVE-10 cleanup methods called in order on `load_completed`
- Integration tests in `tests/integration/game_coordinator/` pass
- Developer startup check documents: no `push_error` or assert failures on launch

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [main.tscn + GameCoordinator Root Node + SceneContainer Child Setup](story-001-main-scene-game-coordinator-scene-container.md) | Integration | Ready (blocked by F1-S01–S04) | ADR-0009 + ADR-0002 + ADR-0003 |

## Next Step

This story is blocked by F1-S01, F1-S02, F1-S03, and F1-S04. Implement all four Foundation Autoload stories first, then run `/story-readiness` on this story.
