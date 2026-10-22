# Epic: Location / Navigation System

> **Layer**: Core
> **GDD**: `design/gdd/location-navigation.md`
> **Architecture Module**: `LocationManager` (Autoload #5)
> **Status**: Ready
> **Stories**: 5 stories — see table below

## Overview

Implements the Location / Navigation System: the registry of places the player can go and the travel sequence between them. `LocationManager` loads `LocationDefinition` resources (authored as `.tres`, the one deliberate exception to the JSON convention because of Inspector-native types), decides which locations are available for the current act and flags (LOC-1: the loft is always available, then act range, `required_flag`, `blocked_by_flag`), and runs a two-state machine (`IDLE_AT_LOCATION` / `TRANSITIONING`) around travel. A trip is `travel_to → availability check → request_transition → save → scene swap → on_scene_loaded → location_arrived`. It also tracks first visits (`location.visited.[id]`) and persists only `current_location_id`; the transitioning state is never saved.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0006: Location/Navigation System | `LocationManager` Autoload; `LocationDefinition` as `.tres`; immutable after catalog load; LOC-1 availability order; plain-`String` flag keys via `_make_loc_key()`; TRANSITIONING never persisted (EC-L8); the loft can never be stranded | MEDIUM |
| ADR-0002: Save/Load System | `"location_manager"` serializer persists `current_location_id` only; visited state lives in world_state | MEDIUM |
| ADR-0003: Scene/Act System | `request_transition()`, `on_scene_loaded()` / `on_scene_load_failed()`, and the `scene_transition_complete` / `scene_transition_failed` signals are the handshake LocationManager listens to | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-LOC-001 | `LocationDefinition` four-layer schema (LOC-S1): Identity, Availability Rules, UI Metadata, Cross-System Interface | ADR-0006 ✅ |
| TR-LOC-002 | LOC-1 availability: act bounds + `required_flag` + `blocked_by_flag`; loft always available | ADR-0006 ✅ |
| TR-LOC-003 | LOC-2 distance: Euclidean distance over `map_position` | ADR-0006 ✅ |
| TR-LOC-004 | `IDLE_AT_LOCATION` / `TRANSITIONING` state machine; TRANSITIONING blocks `travel_to()` | ADR-0006 ✅ |
| TR-LOC-005 | Rule 6 travel sequence through `SceneActManager.request_transition` and `on_scene_loaded` | ADR-0006 ✅ |
| TR-LOC-006 | `current_location_id` persists via the `location_manager` serializer | ADR-0002 ✅ + ADR-0006 ✅ |
| TR-LOC-007 | Rule 9 — visited flag set on first arrival; `first_location_visit` fires exactly once | ADR-0006 ✅ |

All 7 requirements are covered by an Accepted ADR. No untraced requirements.

## Implementation Notes

- **Export gotcha:** `assets/data/locations/*.tres` must be in the export preset's resource include filter, otherwise a shipped build gets a silently empty registry and all travel is blocked (no crash). Add a startup check that logs an error if the registry is empty.
- Cast saved data defensively: `StringName(String(data.get("current_location_id", ...)))`, so a corrupted non-string Variant cannot propagate.
- `_deserialize()` always restores to `IDLE_AT_LOCATION`, whatever state was live when saving.
- Flag keys must be plain `String` (mirrors the ADR-0003 `world_state` rule); build them with `_make_loc_key()`.
- Availability is evaluated on demand (about 4 comparisons plus at most 2 flag lookups per location) — no per-frame work and no cache needed at 15 locations.
- Do not add a separate `scene_ready` signal from GameCoordinator; location transitions route through `SceneActManager` only, keeping LocationManager's external surface to one system.
- `get_characters_at_location()` on NpcSystem is O(N×M) and must not be called per frame; LocationManager owns the caching contract for travel-card NPC hints (NPC-4).

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | LocationDefinition resource, registry load and distance | Logic | Ready | ADR-0006 |
| 002 | Availability (LOC-1), queries, serendipity and presence hints | Logic | Ready | ADR-0006 |
| 003 | Travel sequence, state machine and transition handshake | Integration | Ready (needs scene-act Story-002 for the integration run) | ADR-0006, ADR-0003 |
| 004 | `location_manager` serializer | Integration | Ready | ADR-0006, ADR-0002 |
| 005 | `GameScene` base class, placeholder scenes and travel round trip | Integration | Ready (needs scene-act Story-002) | ADR-0006, ADR-0009 |

**Not covered here (Presentation layer):** the travel screen, travel cards, nameplates, serendipity cue and presence-hint rendering (AC-L7, AC-L8 manual, AC-L9 UI side) belong to the UI System epic (ADR-0009).

## Amendments

**Resolved 2026-10-22** — ADR-0006 (Amendment History) now matches ADR-0009 and the implemented API: the scene swap is the `GameCoordinator` `SceneContainer` swap (no `change_scene_to_file()`), `on_scene_loaded()` is called from `GameScene._ready()`, `request_transition` takes a location id, and the act-change signal is `act_advanced`.

**Still open (GDD text, not ADRs):**
- GDD Rule 6 step 5 passes `destination.scene_file_path` to `request_transition`; it should pass the location id. `LocationDefinition.scene_file_path` and `SceneDefinition.scene_file` both name the scene — pick one source of truth (Story 001 warns on mismatch).
- GDD names the act-change signal `act_boundary_entered` (Rule 6 / States, EC-L5); the implemented name is `act_advanced(old, new)`.
- GDD uses the two-argument `has_flag(event, entity)`; the implemented API takes one dot-notation key.
- GDD API table says `current_location_id` is `&""` during TRANSITIONING, while its State table and EC-L8 say it holds the departing location (stories follow the latter).
- GDD numbering: two ACs are labelled AC-L8.
- `GameScene` (ADR-0009) is specified but does not exist in `src/` yet — created in Story 005.

## Prerequisites

- **`scene-act-system` Story-002 (transition handshake and serializer)** — `SceneActManager.request_transition()` and `on_scene_loaded()` are currently stubs (`TODO(Story-002)`). The travel sequence cannot run end to end until those exist. This is the main sequencing constraint for this epic.
- `GameCoordinator` and `SceneContainer` (done) and a destination scene to load — `scenes/loft/LoftRoom.tscn` (F1-S07 placeholder) is the first target; at least one more placeholder scene is needed to prove a round trip.
- Seed `LocationDefinition` resources, including `&"players_loft"`.

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/location-navigation.md` are verified
- All Logic and Integration stories have passing test files in `tests/`
- A loft → second location → loft round trip works through `GameCoordinator`'s SceneContainer swap, with `UIManager`-level nodes untouched (this also settles the ADR-0009 verification item)
- A save taken mid-transition restores to `IDLE_AT_LOCATION`
- `run/main_scene` is switched to `res://main.tscn` (tech-debt register item), now that there are scenes to hold
- All Visual/Feel and UI stories have evidence docs with sign-off in `production/qa/evidence/`

## Next Step

Run `/create-stories location-navigation` to break this epic into implementable stories.
