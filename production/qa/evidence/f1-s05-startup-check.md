# F1-S05 Manual Startup Check — main.tscn + GameCoordinator

**Story**: production/epics/game-coordinator/story-001-main-scene-game-coordinator-scene-container.md
**Date**: 2026-06-07
**Performed by**: [developer name]

## Manual Checklist

| Check | Result | Notes |
|---|---|---|
| Game launches to initial scene without crash | [ ] Pass / [ ] Fail | |
| Godot debug console shows no push_error or assert failures on startup | [ ] Pass / [ ] Fail | |
| All 4 Foundation systems visible in Remote inspector after launch | [ ] Pass / [ ] Fail | SaveSystem, ArtworkCatalog (Autoloads in Autoloads tab), NpcSystem (scene node in Remote tree) |
| SceneContainer node visible under GameCoordinator in Remote scene tree | [ ] Pass / [ ] Fail | |

## Notes

Sprint 1 status: main.tscn is not yet set as the main scene in project.godot. To test
manually, open Project Settings → Application → Run → Main Scene and set it to
res://main.tscn, then press F5. Revert after testing if needed.

SceneActManager is not yet registered in project.godot Autoloads — GameCoordinator's
signal connection to SceneActManager.scene_transition_requested will error at startup
until SceneActManager is added to the Autoloads list.

UIManager is not yet implemented. GameCoordinator uses the Sprint 1 blot stub:
_blot_mid_hold_reached is set to true immediately in _on_transition_requested.

NpcSystem: verify in the Remote scene tree, not the Autoloads panel. It is a scene
node, not a singleton.

## Sign-off

**Status**: PENDING — manual verification required in Godot editor
