# Story 001: LocationDefinition Resource, Registry Load and Distance

> **Epic**: Location / Navigation System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/location-navigation.md` (Rule 1; Schema LOC-S1; Formula LOC-2; AC-L11 distance)
**Requirement**: `TR-LOC-001`, `TR-LOC-003`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0006: Location / Navigation System Architecture
**ADR Decision Summary**: `LocationDefinition extends Resource`, authored as `.tres` files under `assets/data/locations/` (the one deliberate exception to the JSON convention), scanned once at startup into a `Dictionary[StringName, LocationDefinition]` registry; all fields are immutable after load.

**Engine**: Godot 4.7 | **Risk**: MEDIUM
**Engine Notes**: Verify in the 4.7 editor that `@export var location_id: StringName` and the nested-enum exports render correctly in the Inspector. `DirAccess.get_files_at("res://assets/data/locations/")` must return `.tres` files in a headless/exported build — and the **export preset must include `assets/data/locations/*.tres`**, or the registry is silently empty in a shipped build.

**Control Manifest Rules (Core layer)**:
- Required: `LocationDefinition` authored as `.tres`; fields immutable after catalog load
- Required: the loft (`&"players_loft"`) must always exist in the registry
- Required: `assets/data/locations/*.tres` in the export preset resource include filter
- Forbidden: locations as inline GDScript constants; locations as JSON
- Guardrail: catalog load (`DirAccess` scan + ~15 `ResourceLoader.load()` calls) ≈ 5–20 ms, off the critical load path

---

## Acceptance Criteria

*From GDD `design/gdd/location-navigation.md`, scoped to this story:*

- [ ] `LocationDefinition` exposes all four layers of LOC-S1: Identity (`location_id`, `display_name`, `symbol`, `scene_file_path`, `location_type`, `neighborhood`, `borough`, `map_position`), Availability (`act_min`, `act_max`, required / blocked flag event + entity), UI metadata (`short_description`, `map_icon_type`, `travel_screen_sort_order`, `suppress_nameplate_on_return`) and Cross-System (`scene_definition_path`)
- [ ] `LocationManager` (Autoload) loads every `.tres` in `assets/data/locations/` into the registry at startup; `get_location(id)` returns the definition or `null`; `is_valid_location_id(id)` is `true` only for registered ids
- [ ] `get_distance(a, b)` equals `(a.map_position − b.map_position).length()` within float precision and returns `-1.0` if either id is invalid (AC-L11)
- [ ] Load-time validation logs an error for: duplicate `location_id`, `act_max < act_min`, a missing/invalid `scene_file_path`, and a registry with no loft entry
- [ ] An empty registry logs a loud, specific error (so a missing export-filter entry is obvious) and `LocationManager` still initialises without crashing
- [ ] Definitions are treated as immutable after load (no mutation API; getters return the shared instance)
- [ ] Seed content exists: `players_loft.tres` (sort order 0, `suppress_nameplate_on_return = true`) and one second placeholder location
- [ ] `LocationManager` is registered as an Autoload after `SaveSystem`, `SceneActManager` and `ArtworkCatalog` (position #5 once `DialogueManager` exists)

---

## Implementation Notes

*Derived from ADR-0006:*

- Files: `src/core/location_definition.gd` (`class_name LocationDefinition`), `src/core/location_manager.gd` (Autoload; no `class_name`). ADR-0006 places both in `src/core/`.
- Registry type: `Dictionary[StringName, LocationDefinition]`. `LOFT_ID = &"players_loft"` is a constant on `LocationManager`.
- `ResourceLoader.load()` returns a cached shared object — never mutate a loaded definition.
- `scene_file_path` (Layer A) and `SceneDefinition.scene_file` (Scene/Act) both name the scene for a location. At load, warn if a `SceneDefinition` exists for the id and its `scene_file` differs from `scene_file_path` (single source of truth question — see epic Open Amendments).
- Do not evaluate `ActDefinition.available_location_ids` anywhere (Rule 10: authoring reference only).
- Autoload order is relative: `LocationManager` must come after `SaveSystem`, `SceneActManager`, `ArtworkCatalog` (and `DialogueManager` when it exists).

---

## Out of Scope

- Story 002: availability (LOC-1) and presence hints
- Story 003: travel and the state machine
- Story 004: serializer
- OQ-LOC-2 (map canvas size agreement) — content authoring task; seed positions are placeholders

---

## QA Test Cases

- **AC-1 (schema)**: A definition created in code exposes every LOC-S1 field with the documented defaults (`act_min` 1, `act_max` 5, empty flag fields).
- **AC-2 (registry)**: Given a fixtures folder with 3 `.tres` → When loaded → Then `is_valid_location_id` true for the 3 ids, false for others; `get_location("nope")` is `null`.
- **AC-3 (distance)**: positions (530,120) and (410,520) → ≈ 417.6 ± 0.01; same id twice → 0.0; invalid id → −1.0.
- **AC-4 (validation)**: duplicate id → error naming both files; `act_min 4, act_max 2` → error; no loft → error.
- **AC-5 (empty registry)**: empty folder → error logged, manager alive, `get_available_locations` returns `[]`.
- **AC-6 (export filter)**: manual — an exported build still lists the seed locations (evidence note).

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/location/location_registry_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: None (Foundation done)
- Unlocks: Stories 002, 003, 004, 005
