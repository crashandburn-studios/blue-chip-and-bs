# Location / Navigation System

> **Status**: Approved
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-07
> **Implements Pillar**: Pillar 4 — Flow Over Friction / Pillar 1 — Everyone Has an Angle

## Overview

The Location / Navigation System is the game's spatial registry — the authoritative catalog of every named place in the world of *Blue Chip and Bullsh\*t* and the rules that determine where the player can go and when. Each location is a `LocationDefinition`: an authored data object that names a place (a Bronx studio, a Chelsea gallery, the player's loft), specifies which acts it is available in, and declares which world-state flags gate or block access to it. At any moment, the system can answer two questions: "Where can the player go right now?" and "Who is there when they arrive?"

The system does not render locations or manage scene visuals — that is the domain of each location's authored scene file. It provides a single query API consumed by the UI System (to display the travel menu), the NPC/Character System (to map characters to places), and the Scene/Act System (to fire transitions and set arrival flags). When the player chooses to travel, the Location System confirms eligibility, requests a scene transition, and writes the appropriate world-state flag. Scene transitions are discrete and load-complete — there is no real-time movement, no pathfinding, no spatial coordinates. The player is either at a location or not.

## Player Fantasy

You don't know exactly what you're looking for. You never do. But you go anyway, because the last three times someone mentioned a name twice in a week it turned out to be real, and this time it's already been mentioned four.

This is the character the Location / Navigation System is built around: a slightly broken, good-hearted obsessive who moves through the city not on a plan but on a frequency. Not the polished insider who knows where everything is — the driven, slightly confused one who keeps showing up anyway, who pushes buzzers at addresses he's not sure about, who ends up at an auction because a rumour was too specific to ignore, who finds the next thing not by knowing where to look but by refusing to stop looking.

**The anchor moment:** You're at the Bronx studio to see the sculptor. But on the way out, someone in the stairwell mentions a painter two floors up who just finished something that's apparently either brilliant or deranged, and probably both. You weren't going to knock on that door. You knock on that door. That detour — the unplanned second visit that turns out to be the actual discovery — is the fantasy the system is designed to deliver. Not arrival. *Detour.*

**The second note:** The city is stratified and the character moves through all of it — gallery openings, basement auctions, squat studios, private collections in apartments that don't look like they'd have private collections. Moving between those rooms is part of the obsession. The register shifts with each location; the hunger doesn't. He shows up to Chelsea with paint on his boots not because he doesn't care about the register but because the painting wouldn't wait and the opening was today and this is just how his life goes.

**What the player should feel:**
- *"I have to see what's here."* — every location is a question, not a destination
- *"Something unexpected might happen if I show up."* — serendipity as design reward for choosing to go
- *"I don't entirely know what I'm looking for, but I'll know it."* — the insider's eye as instinct, not formula
- *"I might leave with something I didn't come for."* — the discovery that wasn't on the itinerary
- *"I can't stay home — what if today is the day?"* — the obsessive drive that overrides the fatigue

**What the player should NOT feel:**
- *"I should check every location systematically."* — the system isn't a checklist; it's a field of possibilities
- *"I went to the wrong place."* — coming up empty is part of the scene; wrong places are the genre
- *"I'm on an errand."* — every trip has the possibility of the unexpected; nothing should feel routine
- *"I already know what this location is."* — locations evolve; what was a dead end in Act 1 may be where the action moved by Act 3

**Design test:** When adding a new location or act-state to a location, ask: *does this place have the potential for an encounter or discovery the player didn't plan for?* If the player can look at a location name and predict exactly what they'll find there, the system is behaving like a to-do list. If the player goes because they can't be sure what's waiting, the system is doing its job.

## Detailed Design

### Core Rules

**Rule 1 — Location Registry**
Every place in the world is a `LocationDefinition` resource registered with `LocationManager`. The registry is complete — if a place is not in the registry, it does not exist as a travel destination.

**Rule 2 — Availability**
A location is available to the player when Formula LOC-1 returns true. Availability is checked fresh each time: on travel-screen-open, and immediately before a `travel_to()` call. The result of a prior check is never cached.

**Rule 3 — Discovery via Flags**
A location that requires discovery is not available until its `required_flag_event` has been set in world_state. Discovery flags are authored in dialogue or scene content — LocationManager does not manage how locations are discovered, only whether they are accessible given current world_state.

**Rule 4 — Travel Screen Shows Only Available**
The travel screen displays only locations that pass the availability check at the moment the screen is opened. Unavailable locations — including undiscovered ones — are hidden entirely.

**Rule 5 — One Location at a Time**
The player occupies exactly one location. During TRANSITIONING state, `travel_to()` returns false immediately. No queuing.

**Rule 6 — Travel Action Sequence**
When the player selects a destination:
1. UI calls `LocationManager.travel_to(location_id: StringName)`
2. LocationManager checks LOC-1; if false → returns false, travel aborted, travel screen refreshes
3. State transitions to TRANSITIONING; `current_location_id` holds the departing location
4. LocationManager fires `location_travel_started(destination_id: StringName)`
5. LocationManager calls `SceneActManager.request_transition(String(destination_id))`; SceneActManager resolves the scene path from that location's `SceneDefinition`
6. GameCoordinator saves and swaps the scene; the new scene's `GameScene._ready()` calls `on_scene_loaded()`, and SceneActManager then fires `scene_transition_complete(location_id)`
7. LocationManager receives `scene_transition_complete`: updates `current_location_id`; state returns to IDLE_AT_LOCATION
8. LocationManager fires `location_arrived(location_id: StringName)`
9. If first visit: LocationManager calls `SceneActManager.set_flag("location.visited." + String(location_id))` and fires `first_location_visit(location_id: StringName)`

**Rule 7 — NPC Presence Hints**
On travel-screen-open, LocationManager calls `NPCSystem.get_characters_at_location(location_id, current_act)` for each available location. The returned `Array[StringName]` of NPC IDs is passed to the UI System for travel card presence hints. Empty array = no hint shown.

**Rule 8 — Serendipity Cue**
A travel card shows a "something is different" ambient cue when `SceneActManager.has_flag("location.new." + String(location_id))` returns true. This flag is set by authored content (a new NPC availability window, a flag-gated interactable, a one-time narrative beat). The cue persists until the player finds the new thing during a visit — the authored discovery path (dialogue completing, interactable triggering) clears the `location.new` flag. LocationManager reads this flag; it never sets or clears it.

**Rule 9 — Visited Flag**
LocationManager writes `SceneActManager.set_flag("location.visited." + String(location_id))` on every first arrival (step 9 of Rule 6). This flag is set exactly once per location per save. Other systems may read it; LocationManager owns the write. **Authors must not set `location.visited` flags directly in scene or dialogue content** — doing so bypasses `first_location_visit` signal dispatch and will break signal-dependent systems.

**Rule 10 — `available_location_ids` is Authoring-Reference Only**
`ActDefinition.available_location_ids` in the Scene/Act GDD is a designer convenience list — not evaluated at runtime. LocationDefinition's own `act_min`, `act_max`, and flag rules are the sole runtime availability source. Authors must keep `available_location_ids` consistent with LocationDefinition data as documentation, but discrepancies have no gameplay effect.

### States and Transitions

| State | Description |
|---|---|
| `IDLE_AT_LOCATION` | Player is at a location. Travel is permitted. `current_location_id` is valid. |
| `TRANSITIONING` | Scene transition in progress. Travel is blocked. `current_location_id` holds the departing location. |

| Transition | Trigger | Guard | Side Effects |
|---|---|---|---|
| `IDLE_AT_LOCATION` → `TRANSITIONING` | `travel_to(id)` called | LOC-1 returns true | Fires `location_travel_started`; calls `SceneActManager.request_transition()` |
| `TRANSITIONING` → `IDLE_AT_LOCATION` | `scene_transition_complete` received | — | Updates `current_location_id`; fires `location_arrived`; conditionally fires `first_location_visit` and sets `location.visited` |
| `IDLE_AT_LOCATION` → `IDLE_AT_LOCATION` | `travel_to(id)` called, unavailable | LOC-1 returns false | Returns false; no state change; no side effects |

**Initial state:** Game begins at the loft. LocationManager initializes to `IDLE_AT_LOCATION` with `current_location_id = &"players_loft"`.

**Act boundary:** When `SceneActManager` fires `act_boundary_entered`, LocationManager re-evaluates available locations (the new act may open or close destinations).

### Interactions with Other Systems

**→ UI System (consumer)**
- `get_available_locations(current_act: int) -> Array[LocationDefinition]` — builds the travel card list on screen-open
- `get_current_location() -> LocationDefinition` — current location for HUD display; returns null during TRANSITIONING
- UI listens to `location_arrived` to update displayed location name
- UI listens to `first_location_visit` for first-visit visual treatment (if authored)

LocationManager does not own travel screen layout or visual presentation.

**→ NPC / Character System (bidirectional)**
- LocationManager calls `NPCSystem.get_characters_at_location(location_id: StringName, act: int) -> Array[StringName]` on every travel-screen-open to populate presence hints
- NPC System may call `LocationManager.is_valid_location_id(id: StringName) -> bool` to validate location IDs in NPC definitions at load time
- LocationManager never reads NPC data directly

*Cross-GDD update applied (2026-05-07):* `get_characters_at_location(location_id, act)` and `get_character_location(npc_id, act)` take no `world_state` parameter — they call `SceneActManager.has_flag()` internally per NPC Rule 5.7. The `npc-character.md` API table has been corrected (X-LOC-1).

**→ Scene / Act System (coordinator)**
- LocationManager calls `SceneActManager.has_flag(key)` (`key` = `"event"` or `"event.entity"`, a plain `String`) for all flag-based availability checks
- LocationManager calls `SceneActManager.set_flag("location.visited." + String(location_id))` on first arrival
- LocationManager calls `SceneActManager.request_transition(location_id)` to initiate scene loads
- LocationManager listens to `scene_transition_complete` to finalize `current_location_id` update
- LocationManager reads `SceneActManager.current_act` for availability checks
- LocationManager listens to `act_boundary_entered` to refresh the available location list

**→ Dialogue System (indirect, one-way)**
Dialogue content sets world-state flags that gate location discovery and serendipity cues. LocationManager communicates with it only through world_state: Dialogue sets flags via SceneActManager → LocationManager reads them via `has_flag()`.

**→ Artwork System (none)**
Artwork items carry a `location_id` field for record-keeping. No runtime dependency in either direction.

## Formulas

### Schema LOC-S1 — LocationDefinition

`LocationDefinition` is a GDScript `Resource` (`.tres`). One resource file per location.

**Layer A — Identity**

| Field | Type | Constraints | Description |
|---|---|---|---|
| `location_id` | `StringName` | Unique, `snake_case` | Canonical identifier used in world_state flags and API calls |
| `display_name` | `String` | 1–60 chars | Player-facing name on travel cards and HUD |
| `symbol` | `String` | 1 character (unicode / symbol font glyph) | Thematic icon representing this location's character. Used on travel cards and in narrative references. E.g. `⚒` for a raw studio, `◆` for a gallery, `🔨` for an auction house. |
| `scene_file_path` | `String` | Valid `res://` path to `.tscn` | Scene loaded when player travels here. Must equal `SceneDefinition.scene_file` for this location; validated (warning) at registry load. SceneActManager resolves the path from the `SceneDefinition`, so this field is an authoring/validation mirror, not the runtime source |
| `location_type` | `String` (`@export_enum`) | `studio` / `gallery` / `loft` / `venue` / `street` / `diner` / `other` | Functional category for map pin rendering and programmatic grouping. In GDScript: `@export_enum("studio","gallery","loft","venue","street","diner","other")`. |
| `neighborhood` | `String` | 1–40 chars | Named area (e.g., `"Mott Haven"`, `"Chelsea"`, `"Williamsburg"`) |
| `borough` | `String` (`@export_enum`) | `manhattan` / `bronx` / `brooklyn` / `queens` / `other` | Borough-level grouping for coarse distance classification and story arc conditions. In GDScript: `@export_enum("manhattan","bronx","brooklyn","queens","other")`. |
| `map_position` | `Vector2` | x: 0–999, y: 0–999 | 2D position on the stylized NYC map. North = lower Y. Drives pin placement and LOC-2 distance calculations. |

**Layer B — Availability Rules**

| Field | Type | Default | Constraints | Description |
|---|---|---|---|---|
| `act_min` | `int` | `1` | 1–5 | First act in which this location appears |
| `act_max` | `int` | `5` | 1–5; ≥ `act_min` | Last act in which this location appears. Default 5 = open through end of game. |
| `required_flag_event` | `StringName` | `&""` | Flag namespace format | Flag event that must be set. `&""` = no requirement. |
| `required_flag_entity` | `StringName` | `&""` | — | Entity qualifier for required flag. `&""` if none. |
| `blocked_by_flag_event` | `StringName` | `&""` | Flag namespace format | Flag event that blocks this location when set. `&""` = no blocker. |
| `blocked_by_flag_entity` | `StringName` | `&""` | — | Entity qualifier for blocked_by flag. `&""` if none. |

**Layer C — UI Metadata**

| Field | Type | Constraints | Description |
|---|---|---|---|
| `short_description` | `String` | 1–120 chars | Flavor text on the travel card, written in the character's voice |
| `map_icon_type` | `String` | Defaults to `location_type` if blank | Override for the travel screen map pin style when `symbol` alone is insufficient |
| `travel_screen_sort_order` | `int` | `0` = top of list | Order in the travel screen list. Loft = 0. |
| `suppress_nameplate_on_return` | `bool` | Default: `false` | When `true`, the UI System suppresses the location nameplate on `scene_ready` if the player has already visited this location in the current session. Set to `true` on the loft `LocationDefinition`. The nameplate fires on first visit; subsequent returns are silent. |

**Layer D — Cross-System Interface**

| Field | Type | Description |
|---|---|---|
| `scene_definition_path` | `String` | `res://` path to the SceneDefinition `.tres` for this location. **Required for all authored locations** that contain interactables, dialogue triggers, or scene-managed content. Leave empty only for stub/placeholder locations that have no authored scene content. |

---

### Formula LOC-1 — Location Availability

Determines whether a location is available to the player at the current moment.

**Inputs:**

| Variable | Type | Range | Source |
|---|---|---|---|
| `L` | `LocationDefinition` | — | LocationManager registry |
| `act` | `int` | 1–5 | `SceneActManager.current_act` |

`world_state` is **not** a parameter — all flag evaluations use `SceneActManager.has_flag()` internally.

**Output:** `bool` — `true` = available, `false` = not available

**Logic:**

```
is_available(L, act):
  1. if L.location_id == LocationManager.LOFT_ID → return true

  2. if act < L.act_min → return false
     if act > L.act_max → return false

  3. if L.required_flag_event ≠ &"":
       if NOT SceneActManager.has_flag(make_key(L.required_flag_event, L.required_flag_entity))
         → return false

  4. if L.blocked_by_flag_event ≠ &"":
       if SceneActManager.has_flag(make_key(L.blocked_by_flag_event, L.blocked_by_flag_entity))
         → return false

  5. return true
```

`make_key(event, entity)` returns `String(event)` when `entity` is `&""`, otherwise `String(event) + "." + String(entity)` — a plain `String`, matching the `SceneActManager` single-key API. `LocationManager.LOFT_ID` is the registered constant `&"players_loft"`. All conditions are AND-joined. A single LocationDefinition cannot express OR-logic — locations with OR requirements use a discovery flag authored upstream.

**Example A — Loft:**
`L.location_id == &"players_loft"` → **return true** at step 1. Result: **AVAILABLE** in all acts.

**Example B — Bronx studio (flag-gated):**
`act_min = 1`, `act_max = 5`, `required_flag_event = &"npc.met"`, `required_flag_entity = &"carlo_esposito"`, no `blocked_by`.
Current: act 2, `npc.met.carlo_esposito` set.
Step 1: loft check fails. Step 2: act range passes. Step 3: flag check passes. Step 4: no blocker. Step 5: **return true**. Result: **AVAILABLE**.

**Example C — Auction house (blocked during show):**
`act_min = 2`, `act_max = 4`, no `required_flag`, `blocked_by_flag_event = &"show.in_progress"`.
Current: act 3, `show.in_progress` set.
Step 1: fails. Step 2: pass. Step 3: no required flag. Step 4: `has_flag("show.in_progress")` = true → **return false**. Result: **UNAVAILABLE**.

**Example D — Act-locked (too early):**
`act_min = 3`. Current: act 1.
Step 1: fails. Step 2: 1 < 3 → **return false**. Result: **UNAVAILABLE**.

---

### Formula LOC-2 — Location Distance

Calculates the straight-line distance between two locations on the stylized map.

**Inputs:**

| Variable | Type | Range | Source |
|---|---|---|---|
| `L_a` | `LocationDefinition` | — | Any registered location |
| `L_b` | `LocationDefinition` | — | Any registered location |

**Output:** `float` — Euclidean distance in map units. Range: 0–1414 (max diagonal on a 1000×1000 map).

```
distance(L_a, L_b) = (L_a.map_position - L_b.map_position).length()
```

**Coordinate reference (authoring guidelines):**

| Area | Approximate map_position |
|---|---|
| South Bronx (Mott Haven) | (530, 120) |
| Chelsea / West Village | (410, 520) |
| Lower East Side | (520, 570) |
| Williamsburg, Brooklyn | (580, 640) |
| Red Hook, Brooklyn | (490, 710) |

**Example A — Bronx studio → Chelsea gallery:** `(530,120)` to `(410,520)` → distance ≈ **416 units** (cross-borough, long trip)

**Example B — Chelsea gallery → player's loft:** `(410,520)` to `(430,500)` → distance ≈ **28 units** (same neighborhood)

**Example C — Chelsea → Williamsburg:** `(410,520)` to `(580,640)` → distance ≈ **208 units** (bridge crossing)

Intended uses: travel card neighborhood/borough display; story arc conditions (e.g. artwork that originated ≥300 units away as a narrative trigger); extension point for a future travel-cost system without schema changes.

---

### API LOC-API-1 — LocationManager Public Interface

`LocationManager` is an Autoload singleton.

**Constants:**

| Constant | Value | Description |
|---|---|---|
| `LOFT_ID` | `&"players_loft"` | The player's home location; always available (LOC-1 step 1). |

**Query Methods:**

| Method | Signature | Returns | Notes |
|---|---|---|---|
| `get_available_locations` | `(current_act: int) -> Array[LocationDefinition]` | All locations where LOC-1 = true | Called by UI on travel-screen-open |
| `get_location` | `(id: StringName) -> LocationDefinition` | Definition, or `null` if not found | Direct lookup |
| `is_location_available` | `(id: StringName, current_act: int) -> bool` | LOC-1 result for one location | Lightweight single check |
| `is_valid_location_id` | `(id: StringName) -> bool` | `true` if id exists in registry | Used by NPC System at load time |
| `get_current_location` | `() -> LocationDefinition` | Current location, or `null` during TRANSITIONING | — |
| `get_distance` | `(id_a: StringName, id_b: StringName) -> float` | LOC-2 result, or `-1.0` if either id invalid | Convenience wrapper around LOC-2 |
| `is_serendipity_active` | `(id: StringName) -> bool` | `true` if `location.new` flag is set for this location | Encapsulates the `SceneActManager.has_flag("location.new." + String(id))` call — UI should use this rather than querying SceneActManager directly |

**State:**

| Property | Type | Access | Description |
|---|---|---|---|
| `current_location_id` | `StringName` | Read-only | Always valid: the current location when `IDLE_AT_LOCATION`, the departing location while `TRANSITIONING` (updated only on `scene_transition_complete`). It is the value that is saved |

**Travel:**

| Method | Signature | Returns | Notes |
|---|---|---|---|
| `travel_to` | `(id: StringName) -> bool` | `true` if travel initiated; `false` if unavailable or TRANSITIONING | Triggers full Rule 6 sequence on success |

**Signals:**

| Signal | Parameters | Fired When |
|---|---|---|
| `location_travel_started` | `destination_id: StringName` | Rule 6 step 4 — travel confirmed, scene load beginning |
| `location_arrived` | `location_id: StringName` | Rule 6 step 8 — scene loaded, `current_location_id` updated |
| `first_location_visit` | `location_id: StringName` | Rule 6 step 9 — first arrival at this location only |

## Edge Cases

**EC-L1 — `travel_to()` called with an unregistered location_id**
`travel_to()` returns `false` immediately. No state change, no signal fired. The UI refreshes the travel screen, which will not include the invalid id (since `get_available_locations()` only returns registered, available locations).

**EC-L2 — `travel_to()` called during TRANSITIONING**
Returns `false` immediately. No queuing. The player must wait for the current transition to complete before issuing another travel request. If the UI is correctly disabled during TRANSITIONING, this case is impossible from player input — it applies only to programmatic calls.

**EC-L3 — Scene file missing or fails to load**
If `SceneActManager.request_transition()` fails (missing `.tscn`, corrupted file), SceneActManager fires a `scene_transition_failed` signal. LocationManager receives it: state returns to `IDLE_AT_LOCATION` with `current_location_id` restored to the departing location. No visited flag is set. No `location_arrived` signal is fired. The player finds themselves back at their previous location. This is an authored content error and is logged.

**EC-L4 — Location becomes unavailable between travel-screen-open and `travel_to()` call**
LOC-1 is re-evaluated inside `travel_to()` before any state change. If the location has become unavailable (a flag changed, an act advanced), `travel_to()` returns `false` and the travel screen refreshes showing the updated available list. The player sees the location disappear. This is a valid authored state; no special handling needed.

**EC-L5 — `act_boundary_entered` fires during TRANSITIONING**
LocationManager notes the pending act change but does not immediately re-evaluate available locations. When the transition completes and state returns to `IDLE_AT_LOCATION`, LocationManager re-evaluates the available location list using the new act. If the destination the player just arrived at is unavailable in the new act (act_max exceeded), this is not grounds for ejection — the player is already there. Act changes do not evict the player from a current location; they only affect future travel options.

**EC-L6 — `available_location_ids` in ActDefinition lists a location not in the LocationManager registry**
No gameplay effect. Per Rule 10, `available_location_ids` is authoring-reference only and is never evaluated at runtime. The discrepancy is an authored content error. It is not detected or logged at runtime — it should be caught in an editor validation pass.

**EC-L7 — `location.new` flag set for a currently unavailable location**
The serendipity cue is never shown on the travel card because the location itself is hidden (Rule 4 — unavailable locations are not displayed). The `location.new` flag persists in world_state. If the location later becomes available (act advances, required flag set), the cue appears on that act's first travel-screen-open. This is valid authored behaviour — a serendipity cue can be pre-seeded before the location unlocks.

**EC-L8 — Save and reload during TRANSITIONING**
TRANSITIONING is ephemeral state — it is not persisted in the save file. On reload, `current_location_id` in the save holds the departing location (since `current_location_id` is only written after scene load completes). The player wakes up at their previous location with world_state intact. The destination scene is never partially loaded. No visited flag was written for the destination. The player can travel again normally.

## Dependencies

### This System Depends On

**Scene / Act System** (`design/gdd/scene-act.md`)
- Reads `SceneActManager.current_act` for availability checks
- Calls `SceneActManager.has_flag(key)` (`key` = `"event"` or `"event.entity"`, a plain `String`) for all flag-based LOC-1 evaluations
- Calls `SceneActManager.set_flag("location.visited." + String(location_id))` on first arrival
- Calls `SceneActManager.request_transition(location_id)` to initiate scene loads
- Listens to `SceneActManager.scene_transition_complete` and `scene_transition_failed`
- Listens to `SceneActManager.act_boundary_entered` to refresh available locations

**NPC / Character System** (`design/gdd/npc-character.md`)
- Calls `NPCSystem.get_characters_at_location(location_id: StringName, act: int) -> Array[StringName]` on travel-screen-open to populate presence hints

### This System Is Depended On By

**UI System** (`design/gdd/ui-system.md` ✅ *authored 2026-05-24*)
- Calls `get_available_locations(current_act)` to build the travel screen
- Calls `get_current_location()` for HUD display
- Listens to `location_arrived` and `first_location_visit` signals

**NPC / Character System** (`design/gdd/npc-character.md`)
- Calls `LocationManager.is_valid_location_id(id)` at load time to validate location_ids in NPC definitions

### Cross-GDD Updates Required by This GDD

| # | Target GDD | Change Required | Blocking |
|---|---|---|---|
| X-LOC-1 | `npc-character.md` | Fix API table: `get_character_location(npc_id, act)` and `get_characters_at_location(location_id, act)` take **no** `world_state` parameter — remove it. Table is stale since NPC Rule 5.7 was written. | Before implementation |
| X-LOC-2 | `npc-character.md` | Add Location/Navigation to Dependencies as a dependent system | Before implementation |
| X-LOC-3 | `scene-act.md` | Add Location/Navigation to Dependencies as a downstream consumer | Before implementation |
| X-LOC-4 | `scene-act.md` | Tuning Knobs: annotate `available_location_ids` as authoring-reference only — not evaluated at runtime (see Rule 10) | Before implementation |

## Tuning Knobs

**TK-L1 — Distance threshold for "far journey" story conditions**
Default: `300` map units
Safe range: `150–600`
Effect: The LOC-2 distance value that authors use as the floor for "artwork has traveled far" narrative triggers and story arc conditions. Below 150, a Chelsea-to-Williamsburg crossing qualifies — the threshold becomes too easy to hit. Above 600, Bronx-to-Red-Hook barely qualifies — the threshold is so high it never fires meaningfully. The default of 300 captures a genuine cross-borough feeling without requiring extreme distances.

**TK-L2 — Max simultaneous available locations**
Default: `6` (excluding the loft)
Safe range: `4–10`
Effect: Authoring guideline — how many non-loft locations should pass LOC-1 at any given point within an act. This is enforced via content review, not at runtime. Below 4: the city feels empty and the "can't stay home" fantasy collapses — there isn't enough to pull the player out. Above 10: the travel screen becomes a checklist, discovery is diluted, and the restless-obsessive energy turns into errand-running.

**TK-L3 — Active serendipity cue density**
Default: `2` simultaneously active `location.new` flags per act
Safe range: `1–4`
Effect: How many travel cards simultaneously show the "something is different" cue. Below 1: travel feels predictable and the serendipity fantasy disappears — every location is exactly what the player expects. Above 4: every card has a cue, the signal loses meaning, the player stops reading it. Authors should stagger cue timing within acts rather than front-loading all serendipity into the first scene of a new act.

**TK-L4 — Travel screen sort order convention**
Default: Loft = `0`; other locations use values `10–90` in steps of 10
Safe range: `0–99` per location
Effect: Controls list order on the travel screen. Lower = higher on the list. The loft should always be 0 (home-base anchor). New act-gated locations that open mid-act should use values above established locations' sort orders so they appear below familiar destinations rather than disrupting the player's spatial memory. Leave gaps between values (`10, 20, 30`) to allow new locations to be inserted without renumbering.

## Visual/Audio Requirements

**Visual:**
- The travel screen renders a stylized NYC map with location pins positioned at each `map_position` coordinate. Pin visuals use the location's `symbol` character or a `map_icon_type` sprite as a fallback.
- Each travel card displays the location's `symbol` prominently as a character header.
- An animated scene transition plays on `location_travel_started` (fade or dissolve; duration and style delegated to the art/audio team).
- First-visit arrivals receive a distinct visual treatment on `first_location_visit` — specific treatment delegated to art direction.
- Serendipity cues (`location.new` flag active) are displayed as a subtle animated indicator on the travel card (e.g., pulsing glow or shimmer). Must be readable at a glance without dominating the card.

**Audio:**
- A brief ambient travel cue fires on `location_travel_started` (footsteps, subway, street noise — varies by `borough` or `location_type`, authored per location or category).
- Ambient loop transitions on `location_arrived` — each `location_type` has a characteristic loop (studio: quiet tools; gallery: reverb murmur; street: traffic; diner: low chatter).
- First-visit arrival receives a subtle discovery audio sting on `first_location_visit`.

## UI Requirements

**Travel Screen:**
- Stylized NYC map background with pins at `map_position` coordinates.
- Scrollable card list sorted by `travel_screen_sort_order` (loft always first).
- Each travel card contains, in order:
  1. `symbol` — large, left anchor
  2. `display_name` — bold heading
  3. `neighborhood`, `borough` — secondary line
  4. `short_description` — flavor text
  5. NPC presence hint — shown if `get_characters_at_location()` returns ≥1 NPC; wording authored per location or generic fallback ("someone you know is here")
  6. Serendipity cue indicator — shown if `SceneActManager.has_flag("location.new." + String(location_id))` is true
- The current location is visually distinguished in the list (marked, dimmed, or inert — not a valid travel target).
- Travel screen is disabled (no input) during TRANSITIONING.
- Unavailable locations are hidden entirely — no greyed-out entries, no count of hidden locations.

**HUD:**
- Displays `symbol` + `display_name` of the current location at all times.
- Not shown (or shows a neutral loading indicator) during TRANSITIONING.

## Acceptance Criteria

**AC-L1 — Availability filter is correct**
Given: a location with `required_flag_event = &"npc.met"` and the flag is NOT set in world_state.
When: the travel screen is opened.
Then: that location does not appear in the travel card list.

**AC-L2 — Travel completes correctly**
Given: the player selects a valid, available destination.
When: `travel_to()` is called and the scene loads.
Then: `current_location_id` equals the destination id; `location_arrived` has fired exactly once; the destination scene is active.

**AC-L3 — First-visit flag and signal fire exactly once**
Given: the player visits a location for the first time.
Then: `location.visited.[location_id]` is set in world_state; `first_location_visit(location_id)` has fired exactly once.
Given: the player visits the same location a second time.
Then: neither the flag write nor the signal fires again.

**AC-L4 — TRANSITIONING blocks further travel**
Given: a travel is in progress (TRANSITIONING state).
When: `travel_to(any_id)` is called.
Then: returns `false`; state remains TRANSITIONING; no signal fires; scene load is not interrupted.

**AC-L5 — Save/reload during TRANSITIONING is safe**
Given: the player saves and reloads while TRANSITIONING.
Then: on reload, `current_location_id` equals the departing location (not the destination); the departing scene is active; the player can travel normally.

**AC-L6 — Loft is always available**
Given: any act value (1–5) and any world_state configuration.
When: `is_location_available(&"players_loft", act)` is called.
Then: returns `true`.

**AC-L7 — Serendipity cue follows the flag** `[MANUAL]`
Given: `location.new` flag is set for a location.
When: the travel screen is opened.
Then: that location's card shows the serendipity cue indicator.
Given: the flag is then cleared (authored discovery path).
When: the travel screen is opened again.
Then: the cue indicator is no longer shown.

**AC-L8 — `suppress_nameplate_on_return` suppresses nameplate on revisit** `[MANUAL]`
Given: a `LocationDefinition` with `suppress_nameplate_on_return = true` (e.g., the loft).
When: the player arrives at this location for the first time in a session.
Then: the nameplate fires normally.
When: the player travels away and returns to the same location in the same session.
Then: the nameplate does NOT fire on the return visit.
Given: a `LocationDefinition` with `suppress_nameplate_on_return = false` (default).
Then: the nameplate fires on every visit including returns.

**AC-L11 — Distance calculation is correct**
Given: two locations with known `map_position` values.
When: `get_distance(id_a, id_b)` is called.
Then: the return value equals `(L_a.map_position - L_b.map_position).length()` within float precision.

**AC-L9 — NPC presence hints are accurate**
Given: an NPC whose `get_characters_at_location(location_id, act)` result includes NPC_X at location_Y.
When: the travel screen is opened.
Then: location_Y's travel card shows a presence hint.

**AC-L10 — Act boundary does not evict the player**
Given: the player is present at a location with `act_max = 2` and act advances to 3.
Then: the player remains at that location; `current_location_id` is unchanged; no ejection signal fires.
When: `get_available_locations(3)` is subsequently called.
Then: that location is not in the returned array.

## Open Questions

**OQ-LOC-1 — SceneActManager transition API contract — RESOLVED 2026-10-22**
Resolved by ADR-0003: `request_transition(location_id: String)`, `on_scene_loaded()` (called from `GameScene._ready()`), `scene_transition_complete(location_id)` and `scene_transition_failed()`. Original question, kept for history: this GDD assumed `SceneActManager.request_transition(scene_file_path)` exists as a method, and that SceneActManager fires `scene_transition_complete` and `scene_transition_failed` signals. These contracts are not yet verified against the Scene/Act GDD. If the API differs, Rules 6/EC-L3 and the Dependencies section must be updated before implementation begins.

**OQ-LOC-2 — Map coordinate system agreement with art direction (resolve before content authoring)**
The `map_position` coordinate reference table assumes a 1000×1000 map canvas. Actual map asset dimensions (or a normalized coordinate scheme) must be agreed with art direction before any `LocationDefinition` resources are authored. If the map asset is a different size, all authored `map_position` values must be rescaled and the LOC-2 output range updated accordingly.

**OQ-LOC-3 — Symbol character rendering (resolve before UI implementation)**
The `symbol` field uses a unicode character rendered as text. This assumes Godot's Label or RichTextLabel can render custom symbol font glyphs or emoji reliably on all target platforms (PC/Mac). If unicode rendering is unreliable or requires a specific font embed, the `symbol` field may need to become a `Texture2D` resource reference instead. Verify with the engine specialist before UI implementation.

**OQ-LOC-4 — Serendipity flag authoring tooling (out of scope for this GDD; tools story)**
The `location.new` pattern requires authors to manually set and clear the flag in scene content or dialogue. An editor validation tool or authoring checklist to verify that every `location.new` setter has a corresponding clearance path would prevent content bugs. This is not a GDD concern but should become a tools story before content authoring of Act 2+ locations begins.
