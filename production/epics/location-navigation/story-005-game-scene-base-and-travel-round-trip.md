# Story 005: GameScene Base Class, Placeholder Scenes and Travel Round Trip

> **Epic**: Location / Navigation System
> **Status**: Ready
> **Layer**: Core
> **Type**: Integration
> **Estimate**: ~4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/location-navigation.md` (Rule 6; AC-L2; AC-L3)
**Requirement**: `TR-LOC-005`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Location / Navigation System Architecture
**Secondary**: ADR-0009 (`GameScene` base class, `SceneContainer` swap), ADR-0003 (`on_scene_loaded()` handshake, `SceneDefinition`)
**ADR Decision Summary**: Every game scene extends `GameScene`, whose `_ready()` calls `SceneActManager.on_scene_loaded()`. That is the only trigger for `scene_transition_complete`, so without it travel never finishes.

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: `queue_free()` on the outgoing scene is deferred to the end of the frame; `GameCoordinator` already adds the incoming scene in the same frame (verified in the F1-S05 review). `on_scene_loaded()` must fire after the incoming scene's `_ready()` tree is complete.

**Control Manifest Rules (Core / Presentation)**:
- Required: all game scenes extend `GameScene` (not `Node2D` directly) and call `SceneActManager.on_scene_loaded()` in `_ready()`
- Required: scene swap via `SceneContainer.add_child(instantiate())`, never `change_scene_to_file()`
- Forbidden: UI / persistent nodes (`GameCoordinator`, later `UIManager`) calling `on_scene_loaded()`

> **Prerequisite:** `scene-act-system` Story-002 (`request_transition` / `on_scene_loaded` are stubs until then).

---

## Acceptance Criteria

*From GDD `design/gdd/location-navigation.md` and the epic Definition of Done:*

- [ ] `src/core/game_scene.gd` defines `class_name GameScene extends Node2D` and calls `SceneActManager.on_scene_loaded()` from `_ready()`
- [ ] `scenes/loft/LoftRoom.tscn` is converted to use `GameScene` (still visually empty)
- [ ] A second placeholder scene (for example `scenes/gallery/ChelseaGalleryPlaceholder.tscn`) extends `GameScene`
- [ ] A `SceneDefinition` `.tres` exists for each placeholder, and a matching `LocationDefinition` for the second one (loft's already exists from Story 001)
- [ ] With `main.tscn` running, `LocationManager.travel_to(chelsea)` swaps the `SceneContainer` child, `location_arrived` fires once and `current_location_id` is updated; travelling back to the loft does the same (AC-L2)
- [ ] `first_location_visit` fires on the first arrival at each location only, and `location.visited.<id>` is set (AC-L3)
- [ ] `GameCoordinator` and `SceneContainer` survive the round trip untouched; the old scene is freed
- [ ] A save made during the trip restores to the departing location (cross-checks Story 004)
- [ ] `project.godot`'s `run/main_scene` is switched to `res://main.tscn` (closes the tech-debt register item) and the project launches to the loft

---

## Implementation Notes

- `GameScene._ready()` runs for every scene including those instantiated in tests; keep the call null-safe (`if SceneActManager`-style guard through the autoload being present in the test environment, or an injectable seam) so an isolated scene instantiation doesn't error.
- The first scene (`LoftRoom`) is loaded at startup by `GameCoordinator`, not through `travel_to`. Decide in this story how the initial scene enters `SceneContainer` and how `current_location_id = players_loft` stays consistent with it; a travel-less `on_scene_loaded()` with no pending id must not break (it emits nothing useful — verify the `scene-act` handshake tolerates an empty pending id).
- Keep placeholders empty — real loft and gallery content belongs to the Feature layer.
- Verify the ADR-0009 verification item here: a loft → gallery → loft round trip leaves `GameCoordinator` untouched.

---

## Out of Scope

- Real scene content, hotspots, `HotspotController` (Presentation / Feature)
- Travel screen UI and the blot transition (Presentation); the Sprint-1 stub bypass of the blot gate stays in place
- Story 003/004 logic (assumed done)

---

## QA Test Cases

- **AC-1 (GameScene)**: Instantiate a `GameScene`-derived test scene in the tree → `SceneActManager.on_scene_loaded` is called exactly once (spy).
- **AC-2 (round trip)**: Run `main.tscn` headless; call `travel_to(chelsea)`; await `location_arrived`; assert the container's single child is the gallery scene, then `travel_to(players_loft)`; assert the loft is back and the old scene node is freed.
- **AC-3 (first visit)**: the sequence above emits `first_location_visit` for the gallery once and for the loft zero times (the loft is the start location; define whether the initial arrival counts — assert the documented rule).
- **AC-4 (persistence of shell)**: `GameCoordinator` instance id unchanged across the trip.
- **AC-5 (mid-trip save)**: save while TRANSITIONING, reload → at the departing location.
- **Manual**: launch from the editor with `run/main_scene` set; no errors in the console; record in `production/qa/evidence/location-round-trip-evidence.md`.

---

## Test Evidence

**Story Type**: Integration
**Required evidence**: `tests/integration/location/location_round_trip_test.gd` — must exist and pass; plus the manual launch note above

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Stories 001–004; `scene-act-system` Story-002
- Unlocks: Presentation travel screen; Feature-layer scenes (Loft/Wall)
