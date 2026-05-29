# Smoke Test: Critical Paths

**Purpose**: Run these checks in under 15 minutes before any QA hand-off.
**Run via**: `/smoke-check` (which reads this file)
**Update**: Add new entries when new core systems are implemented.

## Core Stability (always run)

1. Game launches without crash
2. Main menu loads and responds to input
3. New session can be started from the main menu

## Scene / Act System (ADR-0003)

4. Opening act loads correctly with expected world_state flags
5. Scene transition does not destroy UIManager (SceneContainer pattern)
6. Act advancement triggers when all required flags are set

## Artwork Catalog (ADR-0005)

7. ArtworkCatalog autoload initialises without error
8. `get_artwork()` returns correct ArtworkItem for a known ID
9. `mark_artwork_sold()` updates ownership state and persists across save/load

## Location / Navigation (ADR-0006)

10. Player can navigate between at least two locations without crash
11. LocationManager correctly evaluates LOC-1 unlock conditions

## Data Integrity

12. Save game completes without error
13. Load game restores correct world_state flags and artwork ownership

## Performance

14. No visible frame-rate drops during scene transitions on target hardware
15. Memory usage is stable after 5 minutes of normal play
