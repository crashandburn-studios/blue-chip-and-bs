# Scene / Act System

> **Status**: In Review
> **Author**: Gregor Rosenauer + Claude Code agents
> **Last Updated**: 2026-05-03
> **Implements Pillar**: Pillar 4 — Flow Over Friction / Pillar 1 — Everyone Has an Angle

## Overview

The Scene / Act System is the game's world clock and the owner of shared mutable
state. It sequences the five-act structure of *Blue Chip and Bullsh\*t*, manages
the `world_state` dictionary that all other systems read and write through, and
fires the signals that shift character availability, market conditions, and location
access as the game progresses. It also owns the scene layer: each location is an
authored `SceneDefinition` resource containing the interactable objects the player
can click — environmental props, artworks on walls, objects in a studio — each of
which may trigger a short bark from a nearby NPC, reading their current trust band
to select the appropriate reaction without opening a full dialogue session. The
system has no player-facing UI of its own; its outputs are felt entirely through
the characters, the market, and the world's texture changing around the player.

## Player Fantasy

Infrastructure system — no direct player fantasy. Players feel act progression
through NPC dialogue shifts, market condition changes, and environmental texture,
not by interacting with this system directly.

## Detailed Design

### Core Rules

#### 1. World State

- Storage: `world_state: Dictionary[StringName, Variant]` — each value is either `true` (boolean flag) or a positive `float` (value flag).
- All reads and writes go through the public API. Direct dictionary access from outside `SceneActManager` is forbidden.

**Public API:**

| Method | Signature | Notes |
|---|---|---|
| `set_flag` | `(event: StringName, entity: StringName = &"", value: float = 0.0) -> void` | `value > 0` stores float; `value == 0` stores `true` |
| `has_flag` | `(event: StringName, entity: StringName = &"") -> bool` | `true` iff stored value is `true` or `> 0.0` |
| `get_flag_value` | `(event: StringName, entity: StringName = &"") -> float` | Returns `0.0` if not set or boolean |
| `clear_flag` | `(event: StringName, entity: StringName = &"") -> void` | Removes key; `has_flag` → false |

**Internal key composition** (never written externally):
```
key = event + "." + entity    (when entity ≠ "")
key = event                   (when entity = "")
```

#### 2. Flag Namespace Convention

Event type: `domain.event_name` (two segments, dot-separated). Entity qualifier: entity id or empty.

| Intent | Call | Internal key |
|---|---|---|
| NPC met for first time | `set_flag(&"npc.introduced", &"marco")` | `npc.introduced.marco` |
| Act entered | `set_flag(&"act.entered", &"2")` | `act.entered.2` |
| Debt amount (no entity) | `set_flag(&"economy.debt.incurred", value = 500.0)` | `economy.debt.incurred` |
| Debt amount (to specific NPC) | `set_flag(&"economy.debt.incurred", &"marco", 500.0)` | `economy.debt.incurred.marco` |
| Artwork sold | `set_flag(&"artwork.sold", &"painting_017")` | `artwork.sold.painting_017` |

Authoring vocabulary is kept small: add a new event type only when no existing type fits.

#### 3. Act Structure

- Five acts defined as `ActDefinition` resources (`act_1.tres`–`act_5.tres`), authored in the Godot inspector.
- `SceneActManager` autoload owns: `current_act: int` (1-based, read-only), `world_state`, and an `Array[ActDefinition]`.

```gdscript
class_name ActDefinition extends Resource

@export_group("Identity")
@export var act_id: StringName
@export var display_name: String

@export_group("Advancement Gates")
@export var required_story_flags: Array[StringName]   # event types (no entity) that must be set

@export_group("World State")
@export var flags_set_on_enter: Array[StringName]     # event types applied when act begins
@export var market_flags_active: Array[StringName]    # stub — consumed by Market System (future)

@export_group("Availability")
@export var available_location_ids: Array[StringName]
@export var available_npc_ids: Array[StringName]

@export_group("Economy")
@export_range(1.0, 3.5, 0.1) var act_price_multiplier: float = 1.0
```

#### 4. Act Advancement

- **Trigger**: Artwork System calls `try_advance_act()` at show resolution.
- **Condition check**: `current_act < 5` AND all `required_story_flags` on the *next* `ActDefinition` pass `has_flag()`.
- **If conditions met**: apply `flags_set_on_enter` from the next act, increment `current_act`, emit `act_boundary_entered(act_id)`.
- **If conditions not met**: return silently — no signal, no player notification.
- **One advancement per resolution**: re-entrant calls during `ADVANCING` state are queued; at most one act advances per show.

#### 5. Signal Ownership

`SceneActManager` owns exactly two output signals. They are distinct and must never be conflated.

| Signal | Signature | Fires when | Listeners |
|---|---|---|---|
| `act_boundary_entered` | `(act_id: StringName)` | Act advances | NPC/Character System, Market System (future) |
| `scene_transition_requested` | `(location_id: StringName)` | Player navigates to a new location | Save/Load System (auto-save before scene change) |

---

### Scene Interactables and Bark Lines

#### 6. Scene Structure

Each location scene includes a `SceneDefinition` resource:

```gdscript
class_name SceneDefinition extends Resource

@export var location_id: StringName
@export var interactables: Array[SceneInteractable]
```

```gdscript
class_name SceneInteractable extends Resource

@export_group("Identity")
@export var object_id: StringName
@export var display_name: String

@export_group("Activation")
@export var requires_flag_event: StringName    # empty = always active
@export var requires_flag_entity: StringName  # empty = no entity qualifier
@export var flag_set_on_click: StringName     # advisory only — see Rule 11

@export_group("Barks")
@export var bark_npc_id: StringName           # empty = narrator only
@export_multiline var barks_low: Array[String]
@export_multiline var barks_neutral: Array[String]
@export_multiline var barks_warm: Array[String]
@export var narrator_bark: String             # non-NPC flavor text; no trust band
```

`SceneInteractable` resources are authored as `.tres` files in `assets/data/scenes/[location_id]/`.

#### 7. Interactable Activation

1. Player clicks scene object.
2. If `requires_flag_event` is set: evaluate `has_flag(requires_flag_event, requires_flag_entity)`.
   - Not met → object is visually present but click does nothing (no error bark, no feedback).
   - Met (or not set) → proceed to bark selection.
3. If `flag_set_on_click` is set: call `set_flag()` once the bark display begins (Rule 11).

#### 8. Bark Selection

1. If `bark_npc_id` is empty → use `narrator_bark` only; skip steps 2–4.
2. If NPC is not in `current_act_definition.available_npc_ids` → skip bark silently; click is valid.
3. Read `DialogueMemory[bark_npc_id].trust_stored`. Apply thresholds (identical to Dialogue System):
   - `trust_stored ≤ 30` → `barks_low`
   - `31 ≤ trust_stored ≤ 59` → `barks_neutral`
   - `trust_stored ≥ 60` → `barks_warm`
4. Select the next bark from the chosen array via rotation (Rule 9).
5. If selected array is empty → fall through to `narrator_bark`. If also empty → silent click (not an error).

#### 9. Bark Rotation

- `SceneActManager` maintains `bark_rotation: Dictionary[StringName, int]` — key is `object_id`, value is next index within the currently-selected band array.
- Index advances by 1 on each bark; wraps to 0 when it reaches the array length.
- Rotation index is per-object, per-band — switching trust bands resets rotation to 0 for that band.
- `bark_rotation` is scene-scoped and persisted in Save/Load alongside `world_state`.

#### 10. Bark Display

- UI component: small cardstock text card, lower-third position.
- Shows NPC display name (or no name for narrator barks) above bark text.
- No portrait, no dialogue panel, no music duck, no trust-delta, no `DialogueMemory` write.
- Auto-dismisses after `BARK_DISPLAY_DURATION` seconds.
- Player may click elsewhere to dismiss early.

#### 11. flag_set_on_click (Advisory Only)

- Fires `set_flag(event, entity)` derived from the `flag_set_on_click` StringName once bark display begins.
- **Authoring Rule**: flags set via click are for dialogue variation only (e.g., "player noticed the painting"). They MUST NOT be prerequisites for dialogue sessions, act advancement, or any other gating condition.
- QA authoring check: verify no `requires_flag_event` or `required_story_flags` references a flag that is only set via click.

---

### States and Transitions

`SceneActManager` runs a simple four-state machine:

| State | Meaning |
|---|---|
| `LOADING` | Initialising resources at game start |
| `IDLE` | Normal gameplay — listening for show resolution and player navigation |
| `ADVANCING` | `try_advance_act()` in progress; world_state being updated |
| `TRANSITIONING` | Location change in progress; player input blocked until scene loaded |

**Transition table:**

| From | Event | To | Action |
|---|---|---|---|
| `LOADING` | All `ActDefinition` resources loaded; `world_state` restored | `IDLE` | — |
| `IDLE` | Artwork System: show resolved | `ADVANCING` | Call `try_advance_act()` |
| `ADVANCING` | Advancement conditions not met | `IDLE` | — |
| `ADVANCING` | Advancement conditions met | `IDLE` | Apply `flags_set_on_enter`; emit `act_boundary_entered(act_id)` |
| `IDLE` | Player navigates to location | `TRANSITIONING` | Emit `scene_transition_requested(location_id)` |
| `TRANSITIONING` | New scene fully loaded | `IDLE` | — |

Re-entrant `try_advance_act()` calls received during `ADVANCING` are queued and processed after returning to `IDLE`. At most one act advances per show resolution.

---

### Interactions with Other Systems

| System | Direction | What is exchanged |
|---|---|---|
| **Dialogue System** | Scene/Act → Dialogue | `has_flag()` / `get_flag_value()` read by Dialogue System for S3 gate evaluation |
| **Dialogue System** | Dialogue → Scene/Act | `DialogueMemory.trust_stored` read by Scene/Act for bark band selection |
| **NPC / Character System** | Scene/Act → NPC | `act_boundary_entered` triggers NPC availability reload from new `ActDefinition` |
| **Artwork System** | Artwork → Scene/Act | Show resolution calls `try_advance_act()`; reads `act_price_multiplier` from current `ActDefinition` |
| **Save / Load System** | Bidirectional | Persists and restores `world_state` and per-scene `bark_rotation` |
| **Market System** *(future)* | Scene/Act → Market | `act_boundary_entered` delivers `market_flags_active` from new `ActDefinition` |

---

## Formulas

**F1 — Internal Flag Key**

```
key(event, entity):
    if entity ≠ "":  return event + "." + entity
    else:            return event
```

Example: `key(&"npc.introduced", &"marco")` → `"npc.introduced.marco"`

**F2 — Act Price Multiplier**

```
effective_price = base_price × act_price_multiplier
```

- `base_price` — defined on `ArtworkItem` resource (Artwork System)
- `act_price_multiplier` — float in [1.0, 3.5], set per `ActDefinition` in inspector

**F3 — Bark Trust Band**

```
trust_stored = DialogueMemory[npc_id].trust_stored

band:
    trust_stored ≤ 30   →  barks_low
    31–59               →  barks_neutral
    trust_stored ≥ 60   →  barks_warm
```

Thresholds are identical to Dialogue System Formula 3. Any change to thresholds must be applied to both systems simultaneously.

---

## Edge Cases

- **NPC absent from current act**: `bark_npc_id` not in `available_npc_ids` → bark skipped silently; interactable remains clickable and visually normal.
- **Selected bark band array empty**: fall through to `narrator_bark`; if also empty, silent click — not an error, not logged.
- **Act 5 show completion**: `try_advance_act()` detects `current_act == 5`; returns without action; no signal fires.
- **`required_story_flags` partially met at show resolution**: act does not advance; no notification to player; NPC dialogue shifts will communicate the game state organically.
- **Value flag cleared**: `clear_flag()` removes the key; `has_flag()` → false; `get_flag_value()` → 0.0.
- **Double-advancement guard**: `ADVANCING` state blocks re-entrant calls; queued call processes after returning to `IDLE`; one act advance per show at most.
- **Location navigation during `ADVANCING`**: `scene_transition_requested` is queued behind the `ADVANCING → IDLE` transition; auto-save fires after act state is committed.
- **`requires_flag` check for a value flag**: `has_flag()` returns true when `get_flag_value() > 0.0` — interactable activates as soon as any positive debt is recorded, regardless of amount.

---

## Dependencies

- **Dialogue System** *(Depends On)*: reads `has_flag()` / `get_flag_value()` for S3 gate evaluation; reads `DialogueMemory.trust_stored` per NPC for bark band selection. Scene/Act must be listed in Dialogue System's Depended On By section.
- **NPC / Character System** *(Depends On; Depended On By)*: `act_boundary_entered` triggers NPC reload; `ActDefinition.available_npc_ids` governs which NPCs are present per act.
- **Artwork System** *(Depended On By)*: calls `try_advance_act()`; reads `act_price_multiplier` from current `ActDefinition`.
- **Save / Load System** *(Depends On)*: persists `world_state` and `bark_rotation`; restores on game load before `LOADING → IDLE` transition.
- **Market System** *(Depends On — future)*: subscribes to `act_boundary_entered`; reads `market_flags_active` from new `ActDefinition`.

---

## Tuning Knobs

| Knob | Location | Default | Safe Range | Effect |
|---|---|---|---|---|
| `BARK_DISPLAY_DURATION` | `SceneActManager` constant | 3.5 s | 2.5 s – 5.0 s | Auto-dismiss timing for bark card |
| `act_price_multiplier` | `ActDefinition` inspector | 1.0 | 1.0 – 3.5 | Market price scaling per act |
| `required_story_flags` | `ActDefinition` inspector | `[]` | — | Narrative gates controlling act advancement |
| `available_npc_ids` | `ActDefinition` inspector | `[]` | — | Which NPCs are present in this act |
| `available_location_ids` | `ActDefinition` inspector | `[]` | — | Which locations the player can visit in this act |
| `barks_low / neutral / warm` | `SceneInteractable` inspector | `[]` | ≥ 3 lines recommended | Bark pool per trust band per object |

---

## Acceptance Criteria

**World State API**

- AC 1: `set_flag(&"npc.introduced", &"marco")` followed by `has_flag(&"npc.introduced", &"marco")` → `true`.
- AC 2: `has_flag(&"npc.introduced", &"elena")` returns `false` after only "marco" is set.
- AC 3: `set_flag(&"economy.debt.incurred", value = 500.0)` followed by `get_flag_value(&"economy.debt.incurred")` → `500.0`.
- AC 4: `has_flag(&"economy.debt.incurred")` → `true` when value stored > 0; `false` after `clear_flag()`.
- AC 5: Direct write to `world_state` dict from outside `SceneActManager` is not possible (property is private / not exported).

**Act Advancement**

- AC 6: Completing a show when all `required_story_flags` of the next act are set → `act_boundary_entered` fires with correct `act_id`; `current_act` increments.
- AC 7: Completing a show when `required_story_flags` are not fully set → `act_boundary_entered` does not fire; `current_act` unchanged.
- AC 8: At act 5, show completion → `act_boundary_entered` does not fire; no error.
- AC 9: Two `try_advance_act()` calls in rapid succession → at most one `act_boundary_entered` fires per show resolution.

**Signals**

- AC 10: Player navigates to a new location → `scene_transition_requested(location_id)` fires before scene changes.
- AC 11: `act_boundary_entered` and `scene_transition_requested` are never emitted as the same signal — confirmed by signal name inspection.
- AC 12: Auto-save triggered by `scene_transition_requested` completes before new scene begins loading (Save/Load integration test).

**Bark Lines**

- AC 13: Player clicks interactable; NPC `trust_stored ≥ 60` → warm bark displayed, not low or neutral.
- AC 14: Player clicks interactable; NPC `trust_stored ≤ 30` → low bark displayed.
- AC 15: Bark auto-dismisses after `BARK_DISPLAY_DURATION` seconds (± 0.2 s).
- AC 16: NPC not in `available_npc_ids` for current act → click fires no bark; no logged error.
- AC 17: Selected bark band array empty → `narrator_bark` shown if set; silent if also empty — no error logged.
- AC 18: `bark_rotation` cycles through all entries in the active band before repeating; index persists across location exits and re-entries.
- AC 19: `requires_flag` check fails → interactable click does nothing; no error bark; object remains visually unchanged.

**Advisory Flag Rule**

- AC 20: No `SceneInteractable.requires_flag_event` or `ActDefinition.required_story_flags` references a flag that is exclusively set via `flag_set_on_click` (authoring audit — manual QA check).

---

## Open Questions

1. **MVP act count** — Game concept specifies five acts. Does MVP ship all five or a subset (e.g., three)? `ActDefinition` array length is the only change required — no design impact.
2. **Market System integration** — `market_flags_active` is a stub pending the Market System GDD. No implementation until that GDD is authored and approved.
3. **Debt mechanics** — `economy.debt.incurred` with a value parameter enables bribery and loan-shark interactions. What is the repayment / clearance mechanic? Does debt carry across acts or reset? Deferred to Budget / Economy design session.
4. **Bark UI visual design** — Cardstock card art, typography, and animation are deferred to the Art Director / UX session.
5. **`requires_flag` authoring format** — `SceneInteractable` currently has a single `requires_flag: StringName` field (monolithic key) from the initial skeleton. Revised to `requires_flag_event` + `requires_flag_entity` in this GDD. Update any existing scene data before implementation begins.
