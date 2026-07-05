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

Sprint 1 status (updated 2026-07-05): main.tscn is still not set as the main scene in
project.godot (run/main_scene still points at prototypes/artist-dialogue/PrototypeArtistDialogue.tscn
— deferred until F1-S07 gives us an actual playable scene to push into SceneContainer).
To test manually, open Project Settings → Application → Run → Main Scene and set it to
res://main.tscn, then press F5. Revert after testing if needed.

SceneActManager IS now registered in project.godot Autoloads (added in the
GameCoordinator implementation commit) — the earlier note about it erroring at
startup no longer applies.

UIManager is not yet implemented. GameCoordinator uses the Sprint 1 blot stub:
_blot_mid_hold_reached is set to true immediately in _on_transition_requested.

NpcSystem is now a child node of main.tscn (added 2026-07-05, closing an ADR-0004
compliance gap found during story-done review) — verify in the Remote scene tree,
not the Autoloads panel.

## Sign-off

**Status**: PENDING — manual verification required in Godot editor
