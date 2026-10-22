# Scene / Act System

> **Status**: Approved — 2026-05-05
> **Author**: Gregor Rosenauer + Claude Code agents
> **Last Updated**: 2026-05-05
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

- Storage: `_world_state: Dictionary[String, Variant]` — backing field (underscore prefix = GDScript private convention); keys are `String` (not `StringName`); values are either `true` (boolean flag) or a positive `float` (value flag).
- All reads and writes go through the public API. Direct `_world_state` access from outside `SceneActManager` is a code review failure — enforced by source inspection, not by a language keyword. The field carries no `@export` and no public setter.

**Public API:**

| Method | Signature | Notes |
|---|---|---|
| `set_flag` | `(event: StringName, entity: StringName = &"", value: float = 0.0) -> void` | Asserts `event != &""` (push_error + return on empty). `value < 0` → push_error + return. `value > 0` stores float; `value == 0` stores `true`. |
| `has_flag` | `(event: StringName, entity: StringName = &"") -> bool` | `true` iff stored value is `true` or `> 0.0` |
| `get_flag_value` | `(event: StringName, entity: StringName = &"") -> float` | Returns `0.0` if not set or boolean |
| `clear_flag` | `(event: StringName, entity: StringName = &"") -> void` | Removes key; `has_flag` → false. Silent no-op if key not present. |
| `get_acts_until_departure` | `(npc_id: StringName) -> int` | Returns `0` if no departure scheduled (or if departing at end of current act — sentinel is shared). Returns `N ≥ 1` if the NPC departs N acts from now. Scans `npc_departures` arrays of acts from `current_act` onward. Callers should act only on `N == 1` (trigger farewell content this act) — treat `0` as "no action needed." Used by NPC/Character System to trigger authored farewell content. |
| `get_current_act_definition` | `() -> ActDefinition` | Returns the `ActDefinition` resource for `current_act`. Used by Artwork System to read `act_price_multiplier`; used internally by bark selection to check `available_npc_ids`. |
| `act_show_completed` | `(show_type_id: StringName, outcome_quality: StringName) -> void` | *(X-SO-2 — added 2026-05-22)* Called by Show Outcome System after resolution is complete. Records that a show occurred this act with the given `outcome_quality` and makes the act transition available. `outcome_quality` is a `StringName` — valid values: `&"critically_acclaimed"`, `&"well_received"`, `&"mediocre"`, `&"failed"`. Internally sets `show.completed.[show_type_id]` flag and `show.outcome_quality.[show_type_id]` value in `_world_state`, then calls `try_advance_act()`. Asserts `show_type_id != &""` and that `outcome_quality` is one of the four valid values (push_error + return if not). Called at most once per act — a second call in the same act is a no-op with a `push_warning`. |

**Internal key composition** (never written externally):
```
key = String(event) + "." + String(entity)    (when entity ≠ "")
key = String(event)                           (when entity = "")
```

> **Godot note:** `StringName + "." + StringName` produces a `String` in GDScript 4, which would not match a `StringName`-keyed dictionary. The storage type is therefore `Dictionary[String, Variant]` and keys are composed via `String()` conversion. The public API accepts `StringName` parameters for caller convenience.

#### 2. Flag Namespace Convention

Event type: `domain.event_name` (two segments, dot-separated). Entity qualifier: entity id or empty.

| Intent | Call | Internal key |
|---|---|---|
| NPC met for first time | `set_flag(&"npc.introduced", &"marco")` | `npc.introduced.marco` |
| Act entered | `set_flag(&"act.entered", &"2")` | `act.entered.2` |
| Debt amount (no entity) | `set_flag(&"economy.debt.incurred", value = 500.0)` | `economy.debt.incurred` |
| Debt amount (to specific NPC) | `set_flag(&"economy.debt.incurred", &"marco", 500.0)` | `economy.debt.incurred.marco` |
| Artwork sold | `set_flag(&"artwork.sold", &"painting_017")` | `artwork.sold.painting_017` |
| Reputation tier (set; written by `ReputationSystem` only) | `set_flag(&"reputation.tier", &"respected")` | `reputation.tier.respected` |
| Reputation tier (cleared when the tier changes) | `clear_flag(&"reputation.tier", &"unknown")` | `reputation.tier.unknown` |

*`reputation.tier.*` — exactly one of `dismissed` / `unknown` / `respected` / `renowned` is set at any time (owned by the Reputation System, `reputation-system.md` Core Rule 6). Read-only for all other systems; authored content branches on these through `has_flag()` / the `world_state_flag` condition.*

Authoring vocabulary is kept small: add a new event type only when no existing type fits.

> **Migration note (cross-GDD):** The Dialogue System GDD (Rule 7.3) and NPC/Character GDD previously used a `prefix_noun_qualifier` naming convention (e.g., `scene_act3_started`, `npc_allied_with_marcus`). That convention is **superseded** by this two-segment format. All Dialogue and NPC authoring examples must be updated to the new format before content production begins. Any authored `required_flag` or `world_state_flag` value using the old format will silently fail to match any key in `world_state`. See Open Question 6.

#### 3. Act Structure

- Five acts defined as `ActDefinition` resources (`act_1.tres`–`act_5.tres`), authored in the Godot inspector.
- `SceneActManager` autoload owns: `current_act: int` (1-based, read-only), `_world_state`, and an `Array[ActDefinition]`.

```gdscript
class_name FlagAssignment extends Resource

@export var event: StringName
@export var entity: StringName = &""
@export_range(0.0, 100000.0) var value: float = 0.0
```

`FlagAssignment` is the typed payload for any exported array that must call `set_flag(event, entity, value)`. Authored in the Godot inspector as `.tres` resources within each `ActDefinition`. An entry with `entity = &""` and `value = 0.0` is a plain boolean flag; non-empty entity or non-zero value uses the full API.

```gdscript
class_name ActDefinition extends Resource

@export_group("Identity")
@export var act_id: StringName
@export var display_name: String

@export_group("Advancement Gates")
@export var required_story_flags: Array[StringName]   # fully-qualified world_state keys that MUST be set to gate advancement (e.g., &"npc.introduced.marco")

@export_group("World State")
@export var flags_set_on_enter: Array[FlagAssignment] # flags applied when this act begins; supports entity-qualified and value flags
@export var market_flags_active: Array[StringName]    # stub — consumed by Market System (future)

@export_group("Availability")
@export var available_location_ids: Array[StringName]
@export var available_npc_ids: Array[StringName]
@export var npc_departures: Array[StringName]         # NPCs who leave after this act ends; absent from available_npc_ids in all subsequent acts

@export_group("Economy")
@export_range(1.0, 3.0, 0.1) var act_price_multiplier: float = 1.0
```

#### 4. Act Advancement

- **Trigger**: Artwork System calls `try_advance_act()` at show resolution.
- **Condition check**: `current_act < 5` AND all keys in `required_story_flags` of the *next* `ActDefinition` are truthy in `_world_state`. Internal evaluation: `_world_state.has(String(flag)) and _world_state[String(flag)]` — `StringName`-to-`String` conversion is required because `_world_state` is typed `Dictionary[String, Variant]`. No API call overhead; evaluation is internal to `SceneActManager`.
- **If conditions met**: call `set_flag()` for each entry in `flags_set_on_enter` (using `FlagAssignment.event`, `.entity`, `.value`), increment `current_act`, reset `_advancement_ready_fired` to `false`, emit `act_boundary_entered(act_id)` where `act_id` is the new `current_act` (GDScript signals are synchronous — all connected listeners execute inline before the emit call returns).
- **If conditions not met**: return silently. `_advancement_ready_fired` is **not** reset — the nudge has already fired and the player has been prompted. `_advancement_ready_fired` resets only when an act successfully advances.
- **One advancement per resolution**: re-entrant `try_advance_act()` calls received during `ADVANCING` state are **dropped** (not queued). The next call fires only at the next show resolution.
- **act_advancement_ready signal**: On every `set_flag()` call, after storing the value, call `_check_act_advancement_ready()`. This checks: `current_act < 5` AND all `required_story_flags` of the next act are satisfied AND `_advancement_ready_fired == false`. If all true: emit `act_advancement_ready(next_act_id)` and set `_advancement_ready_fired = true`. This fires once per act-pair, giving the Dialogue System and bark system a hook to surface NPC nudge content toward hosting a show.
- **Authoring constraint — flag overlap across acts**: Each act's `required_story_flags` MUST include at least one flag that can only be set *during* that act (i.e., not already set at act entry). If all flags for Act N+1 are satisfiable before Act N begins, `act_advancement_ready` will fire on the first `set_flag()` call of Act N — before the player has done anything. Content authors must verify this constraint during act authoring.

#### 5. Signal Ownership

`SceneActManager` owns exactly three output signals. They are distinct and must never be conflated.

| Signal | Signature | Fires when | Listeners |
|---|---|---|---|
| `act_boundary_entered` | `(act_id: int)` | Act advances (show resolved + gates met); `act_id` is the new `current_act` (2–5) | NPC/Character System, Market System (future) |
| `scene_transition_requested` | `(location_id: StringName)` | Player navigates to a new location | Save/Load System (auto-save before scene change) |
| `act_advancement_ready` | `(act_id: StringName)` | All `required_story_flags` for the next act are first satisfied; fires once per act-pair before show is hosted | Dialogue System (unlock nudge interstitials), bark system (surface "host a show" pressure lines) |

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
@export var requires_flag_event: StringName       # empty = always active
@export var requires_flag_entity: StringName      # empty = no entity qualifier
@export var flag_set_on_click_event: StringName   # advisory only — see Rule 11
@export var flag_set_on_click_entity: StringName  # entity qualifier for advisory flag

@export_group("Barks")
@export var bark_npc_id: StringName               # empty = narrator only
@export var barks_low: Array[String]
@export var barks_neutral: Array[String]
@export var barks_warm: Array[String]
@export var narrator_bark: String                 # non-NPC flavor text; no trust band
```

`SceneInteractable` resources are authored as `.tres` files in `assets/data/scenes/[location_id]/`.

#### 7. Interactable Activation

1. Player clicks scene object.
2. If `requires_flag_event` is set: evaluate `has_flag(requires_flag_event, requires_flag_entity)`.
   - Not met → object is visually present but click does nothing (no error bark, no feedback).
   - Met (or not set) → proceed to bark selection.
3. If `flag_set_on_click_event` is non-empty: call `set_flag(flag_set_on_click_event, flag_set_on_click_entity)` once the bark display begins (Rule 11).

#### 8. Bark Selection

1. If `bark_npc_id` is empty → use `narrator_bark` only; skip steps 2–4.
2. If NPC is not in `get_current_act_definition().available_npc_ids` → skip steps 3–4; fall through to step 5 (`narrator_bark`).
3. Read `DialogueMemory[bark_npc_id].trust_stored`. If no `DialogueMemory` entry exists for this NPC (not yet encountered in dialogue), treat `trust_stored` as `0` (use `barks_low`). Apply thresholds (identical to Dialogue System):
   - `trust_stored ≤ 30` → `barks_low`
   - `31 ≤ trust_stored ≤ 59` → `barks_neutral`
   - `trust_stored ≥ 60` → `barks_warm`
4. Select the next bark from the chosen array via rotation (Rule 9).
5. If the selected band array is empty, or control reached here from step 2 → display `narrator_bark`. If `narrator_bark` is also empty → silent click (not an error).

#### 9. Bark Rotation

```gdscript
class_name BarkRotationEntry extends Resource

@export var cursors: Dictionary[StringName, int] = {}
```

- `SceneActManager` maintains `bark_rotation: Dictionary[StringName, BarkRotationEntry]` — key is `object_id`.
- **On each bark (serve-then-advance order)**:
  1. If no entry exists for `object_id`: create a new `BarkRotationEntry` (empty `cursors` dict).
  2. If `array.is_empty()`: return `""` without modifying `cursors`. Rule 8 step 5 catches this return value and falls through to `narrator_bark`.
  3. Get the current band's cursor: `cursor = entry.cursors.get(current_band, 0)`.
  4. Serve `array[cursor]`.
  5. Advance: `entry.cursors[current_band] = (cursor + 1) % array.size()`.
- **Per-band cursors are stored independently**: returning to a prior trust band resumes at that band's last cursor position. Switching bands does not reset any other band's cursor.
- Bark selection is extracted into `_get_and_advance_bark(object_id: StringName, array: Array[String], band: StringName) -> String` for unit-test observability — tests can call this method directly without triggering a full click event.
- `bark_rotation` is scene-scoped and persisted in Save/Load alongside `_world_state`. `BarkRotationEntry extends Resource` provides ResourceSaver-compatible serialization — consistent with `ActDefinition` and `SceneInteractable`.

#### 10. Bark Display

- UI component: small cardstock text card, lower-third position.
- Shows NPC display name (or no name for narrator barks) above bark text.
- No portrait, no dialogue panel, no music duck, no trust-delta, no `DialogueMemory` write.
- Auto-dismisses after `BARK_DISPLAY_DURATION` seconds.
- Player may click elsewhere to dismiss early.
- **Barks during active dialogue session**: barks from NPCs who are an active participant in the current `DialogueManager` session are suppressed. Barks from all other NPCs (non-participants, bystanders) continue at reduced visual priority — they appear as smaller cards without NPC name, not full bark cards. This keeps the world alive without interrupting the dialogue focal point.

#### 11. flag_set_on_click (Advisory Only)

- Fires `set_flag(flag_set_on_click_event, flag_set_on_click_entity)` once bark display begins. If `flag_set_on_click_event` is empty, this step is skipped.
- **Authoring Rule**: flags set via click are for dialogue variation only (e.g., "player noticed the painting"). They MUST NOT be prerequisites for dialogue sessions, act advancement, or any other gating condition.
- **Narrator-bark fallback required**: any `SceneInteractable` with a `bark_npc_id` set MUST also have a `narrator_bark` authored as fallback for when the NPC is unavailable in the current act. This is a content authoring requirement enforced by QA audit.
- QA authoring check: (a) verify no `requires_flag_event` or `required_story_flags` references a flag only set via click; (b) verify every interactable with `bark_npc_id` has a non-empty `narrator_bark`.
- **B5 — Flag breadcrumb required**: every flag listed in an `ActDefinition.required_story_flags` array MUST have at least one authored NPC dialogue path that surfaces its status in-fiction — e.g., a line of dialogue that implies "you haven't done X yet" or "you'd better do X before the show." Players must never be expected to satisfy an act gate that no character has hinted at. This is a content authoring requirement, verified by narrative QA.
- **B6 — No silent flag gate**: any `SceneInteractable` whose `requires_flag_event` is non-empty MUST do one of: (a) author a non-empty `narrator_bark` that serves as a "not yet" response when the flag is unmet — e.g., "The piece isn't ready to look at yet." — or (b) render the object visually inactive (greyed out, locked icon) so the player understands the object is inaccessible. A visually active, clickable object that produces no feedback when its gate is unmet is forbidden. QA check: enumerate all `SceneInteractable` resources where `requires_flag_event != &""`; for each, assert either `narrator_bark != ""` or a visual-inactive state is defined in the scene.
- **B7 — Consequence-flag convention**: act-break authoring should land on a *consequence* flag set after the narrative beat resolves, not on the raw show-completion flag. Canonical pattern: show resolves → Artwork System calls `try_advance_act()` → if gate is met a consequence scene triggers (NPC visits, reacts) → that consequence scene calls `set_flag(&"consequence.act_N_resolved")` on exit. This separates "show happened" from "narrative consequence landed," giving writers control over act-transition pacing. The `flags_set_on_enter` of an `ActDefinition` may also set consequence flags retroactively if a simpler authoring path is needed.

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
| `ADVANCING` | Advancement conditions met | `IDLE` | In order: (1) apply `flags_set_on_enter`, (2) increment `current_act`, (3) reset `_advancement_ready_fired`, (4) emit `act_boundary_entered(act_id)` — synchronous; NPC reload executes inline before step 5, (5) then process any queued navigation. |
| `IDLE` | Player navigates to location | `TRANSITIONING` | Emit `scene_transition_requested(location_id)` |
| `TRANSITIONING` | New scene fully loaded | `IDLE` | — |

Re-entrant `try_advance_act()` calls received during `ADVANCING` are **dropped**, not queued. At most one act advances per show resolution. The sequential dispatch order in step 4 above ensures NPC availability is current before any queued navigation begins rendering the new scene.

#### Player Experience During State Transitions

- **ADVANCING**: intended to be instantaneous from the player's perspective. No loading screen, spinner, or input block is shown. `flags_set_on_enter` application and signal dispatch complete synchronously within the same frame; the player regains control in `IDLE` state without perceiving a gap.
- **Act transition (ADVANCING → IDLE after successful advance)**: the player does not see a formal cutscene or UI announcement. The act change is felt through: NPC availability updating (new characters appear, departing ones disappear from the interactable roster), `flags_set_on_enter` flags potentially unlocking new scene interactables, and any authored Dialogue System nudges triggered by `act_advancement_ready`. No act-number title card or score screen is displayed — the world changes around the player.

---

### Interactions with Other Systems

| System | Direction | What is exchanged |
|---|---|---|
| **Dialogue System** | Scene/Act → Dialogue | `has_flag()` / `get_flag_value()` API called by Dialogue System for S3 gate evaluation. Dialogue System must NOT access the `_world_state` backing field directly. |
| **Dialogue System** | Dialogue → Scene/Act | `DialogueMemory.trust_stored` read by Scene/Act for bark band selection. Listens to `act_advancement_ready` to surface NPC nudge lines. |
| **NPC / Character System** | Scene/Act → NPC | `act_boundary_entered` triggers NPC availability reload from new `ActDefinition` |
| **Artwork System** | Artwork → Scene/Act | Show resolution calls `try_advance_act()`; reads `act_price_multiplier` from current `ActDefinition` |
| **Show Outcome System** | Show Outcome → Scene/Act | `act_show_completed(show_type_id, outcome_quality)` called after show resolution — records outcome and triggers act transition availability *(X-SO-2)* |
| **Save / Load System** | Bidirectional | Persists and restores `_world_state` and per-scene `bark_rotation` |
| **Market System** *(future)* | Scene/Act → Market | `act_boundary_entered` delivers `market_flags_active` from new `ActDefinition` |

---

## Formulas

**F1 — Internal Flag Key**

```
key(event, entity):
    if entity ≠ "":  return String(event) + "." + String(entity)
    else:            return String(event)
```

Example: `key(&"npc.introduced", &"marco")` → `"npc.introduced.marco"` (String, not StringName)

> **Godot implementation note:** `StringName + "." + StringName` produces `String` in GDScript 4. The `_world_state` backing field uses `Dictionary[String, Variant]` to match the composed key type. All external callers pass `StringName` parameters; conversion to `String` happens inside the API methods.

**F2 — Act Price Multiplier**

```
effective_price = base_price × act_price_multiplier
```

- `base_price` — defined on `ArtworkItem` resource (Artwork System GDD)
- `act_price_multiplier` — float in [1.0, 3.0], set per `ActDefinition` in inspector. Artwork System GDD is authoritative for the per-act authored values and ceiling.
- **Interface**: the Artwork System reads `SceneActManager.get_current_act_definition().act_price_multiplier` when evaluating a show offer. The multiplication is performed inside the Artwork System — `SceneActManager` does not compute `effective_price`.

**F3 — Bark Trust Band**

```
trust_stored = DialogueMemory[npc_id].trust_stored

band:
    trust_stored ≤ 30                    →  barks_low
    31–59                                →  barks_neutral
    trust_stored ≥ WARM_MAINTAIN (60)    →  barks_warm
```

Thresholds are identical to Dialogue System Formula 3. The warm threshold is `WARM_MAINTAIN` (60) as defined in the NPC / Character System GDD and registered in `design/registry/entities.yaml`. Any change to thresholds must be applied to both systems simultaneously and the registry entry updated.

---

## Edge Cases

- **NPC absent from current act**: `bark_npc_id` not in `available_npc_ids` → use `narrator_bark` fallback; if also empty, silent click. Object remains clickable and visually normal.
- **Selected bark band array empty**: fall through to `narrator_bark`; if also empty, silent click — not an error, not logged.
- **No DialogueMemory entry for NPC**: treat `trust_stored` as `0` for band selection (barks_low or narrator_bark fallback).
- **Act 5 show completion**: `try_advance_act()` detects `current_act == 5`; returns without action; no signal fires.
- **`required_story_flags` partially met at show resolution**: act does not advance. If `act_advancement_ready` has not yet fired, this means not all flags are set yet — normal state. If `act_advancement_ready` has already fired (all flags set, waiting for a show), NPC nudge content is already in play via the signal.
- **Required flag cleared then re-set after `act_advancement_ready` fired**: nudge does **not** re-fire. `_advancement_ready_fired` resets only when an act successfully advances, not on flag clear. If game mechanics can remove a required flag after the nudge has fired, content authors must ensure the farewell/nudge experience is complete before that point — the system will not re-nudge automatically.
- **Value flag cleared**: `clear_flag()` removes the key; `has_flag()` → false; `get_flag_value()` → 0.0. Silently succeeds if the key was not present.
- **Double-advancement guard**: `ADVANCING` state drops re-entrant `try_advance_act()` calls. One act advances per show at most.
- **Location navigation during `ADVANCING`**: navigation is queued; `scene_transition_requested` fires only after `act_boundary_entered` listeners have completed (NPC reload done).
- **`requires_flag` check for a value flag**: `has_flag()` returns true when `get_flag_value() > 0.0` — interactable activates as soon as any positive debt is recorded, regardless of amount.
- **`set_flag` with empty event**: push_error and return; no write occurs. The "always active" check in Rule 7 is an explicit `requires_flag_event == &""` test — never a `has_flag()` call with an empty event.
- **`set_flag` with negative value**: push_error and return; no write occurs. Only non-negative values are valid.
- **`required_story_flags` key not in world_state**: treated as unsatisfied (falsy). Missing keys are not errors.

---

## Dependencies

- **Dialogue System** *(Depends On)*: reads `has_flag()` / `get_flag_value()` for S3 gate evaluation; reads `DialogueMemory.trust_stored` per NPC for bark band selection. Scene/Act must be listed in Dialogue System's Depended On By section.
- **NPC / Character System** *(Depends On; Depended On By)*: `act_boundary_entered` triggers NPC reload; `ActDefinition.available_npc_ids` governs which NPCs are present per act.
- **Artwork System** *(Depended On By)*: calls `try_advance_act()`; reads `act_price_multiplier` from current `ActDefinition`.
- **Show Outcome System** *(Depended On By)*: calls `act_show_completed(show_type_id, outcome_quality)` after show resolution to record outcome and unlock act transition. *(X-SO-2 — 2026-05-22)*
- **Save / Load System** *(Depends On)*: persists `_world_state` and `bark_rotation`; restores on game load before `LOADING → IDLE` transition.
- **Market System** *(Depends On — future)*: subscribes to `act_boundary_entered`; reads `market_flags_active` from new `ActDefinition`.
- **Location / Navigation System** *(Depended On By)*: reads `current_act`; calls `has_flag()` / `set_flag()` for all location availability and visited-flag writes; requests scene transitions (exact API pending OQ-LOC-1 in Location/Navigation GDD); listens to `act_boundary_entered` to refresh available location list.

---

## Tuning Knobs

| Knob | Location | Default | Safe Range | Effect |
|---|---|---|---|---|
| `BARK_DISPLAY_DURATION` | `SceneActManager` constant | 3.5 s | 2.5 s – 5.0 s | Auto-dismiss timing for bark card. ~6–12 word barks read in ~2 s; 3.5 s is conservative. Adjust per playtest. |
| `act_price_multiplier` | `ActDefinition` inspector | 1.0 | 1.0 – 3.0 | Market price scaling per act. Artwork System GDD is authoritative for per-act authored values. |
| `required_story_flags` | `ActDefinition` inspector | `[]` | — | Narrative gates controlling act advancement |
| `available_npc_ids` | `ActDefinition` inspector | `[]` | — | Which NPCs are present in this act |
| `available_location_ids` | `ActDefinition` inspector | `[]` | — | Which locations the player can visit in this act. **Authoring-reference only — not evaluated at runtime.** Location/Navigation System's `LocationDefinition` rules are the sole runtime availability source. See Location/Navigation GDD Rule 10. |
| `barks_low / neutral / warm` | `SceneInteractable` inspector | `[]` | ≥ 3 lines recommended | Bark pool per trust band per object |

---

## Acceptance Criteria

**World State API — Unit Tests**

- AC 1: `set_flag(&"npc.introduced", &"marco")`; `has_flag(&"npc.introduced", &"marco")` → `true`. Fixture: fresh `SceneActManager` instance with empty `world_state`. Key composition: internal key is `"npc.introduced.marco"` (String).
- AC 2: `set_flag(&"npc.introduced", &"marco")`; `has_flag(&"npc.introduced", &"elena")` → `false`. Verifies entity isolation.
- AC 3: `set_flag(&"npc.introduced", &"marco")`; `has_flag(&"npc.introduced", &"")` → `false`. Verifies that entity="" and entity="marco" are distinct keys.
- AC 4: `set_flag(&"economy.debt.incurred", value = 500.0)`; `get_flag_value(&"economy.debt.incurred")` → exactly `500.0`. Entity defaults to `&""`.
- AC 5: `set_flag(&"economy.debt.incurred", value = 500.0)`; `has_flag(&"economy.debt.incurred")` → `true`. After `clear_flag(&"economy.debt.incurred")`: `has_flag` → `false`, `get_flag_value` → `0.0`.
- AC 6: `set_flag(&"npc.introduced", value = 0.0)` (entity omitted, value 0); `has_flag(&"npc.introduced")` → `true` (stored as boolean `true`, not `0.0`). `get_flag_value(&"npc.introduced")` → `0.0` (boolean flags return 0.0 from get_flag_value).
- AC 7: `set_flag(&"", &"marco")` → an error-level message is logged (GUT: verify via error-watching or test runner output); `world_state` unchanged.
- AC 8: `set_flag(&"economy.debt.incurred", value = -100.0)` → an error-level message is logged; `world_state` unchanged; `has_flag(&"economy.debt.incurred")` → `false`.
- AC 9: `clear_flag(&"npc.nonexistent")` → no error; `world_state` unchanged. (Silent no-op on absent key.)
- AC 10: `set_flag(&"npc.introduced", &"marco")`; `set_flag(&"npc.introduced", &"elena")`; `has_flag(&"npc.introduced", &"marco")` → `true`; `has_flag(&"npc.introduced", &"elena")` → `true`. (Multiple entity qualifiers for same event co-exist.)
- AC 11: `_world_state` backing field is not accessible via direct assignment from a script that is not `SceneActManager`. *[Code review gate — verify via source inspection that `_world_state` is declared without `@export` and without a public setter.]*

**Act Advancement — Unit/Integration Tests**

- AC 12: Fixture: `current_act = 1`; next act requires `[&"npc.introduced.marco"]`; `set_flag(&"npc.introduced", &"marco")` called. Call `try_advance_act()`. Assert: `act_boundary_entered` fires with `act_id == 2` (the new `current_act`); `current_act == 2`.
- AC 13: Fixture: `current_act = 1`; next act requires `[&"npc.introduced.marco", &"artwork.sold.painting_017"]`; only `npc.introduced.marco` is set. Call `try_advance_act()`. Assert: `act_boundary_entered` does not fire; `current_act == 1`. (All-but-one-flag boundary.)
- AC 14: Fixture: `current_act = 5` (last act). Call `try_advance_act()`. Assert: `act_boundary_entered` does not fire; no push_error; `current_act == 5`.
- AC 15: Fixture: `current_act = 1`; advancement conditions met. Call `try_advance_act()` twice consecutively without any intermediate `await`. Assert: `act_boundary_entered` fires exactly once; `current_act == 2`. (Verifies the `ADVANCING` re-entrancy guard drops the second call.)
- AC 16: Fixture: `current_act = 1`; `required_story_flags` for act 2 = `[&"npc.introduced.marco"]`; no flags pre-set. Connect a callback to `act_advancement_ready`. Call `set_flag(&"npc.introduced", &"marco")` (the sole required flag). Assert: callback fires exactly once; received `act_id` matches act 2's `act_id`.
- AC 17: `act_advancement_ready` does not fire a second time if `set_flag()` is called again after all flags are already set (before any show). (Fires once per act-pair.)

**Signals — Unit Tests**

- AC 18: Trigger `scene_transition_requested` via location navigation. Assert: (a) signal fires before `SceneTree.change_scene_to_file()` is called (connect `scene_transition_requested` and assert current scene is unchanged at callback time). (b) `save_completed` signal from Save/Load System fires before scene change begins. *[Integration test — requires Save/Load mock or real harness.]*
- AC 19: Connect `act_boundary_entered` and `scene_transition_requested` to distinct callbacks. Trigger each independently. Assert: each callback fires only for its own signal. *[Verifies behavioral distinctness — replaces name-inspection check.]*
- AC 20: `get_acts_until_departure(&"marco")` returns `0` when no departure is scheduled for Marco. Returns `N` (positive integer) when Marco's departure is N acts from `current_act`. *[Unit test against authored ActDefinition data.]*

**Bark Lines — Unit and Manual Tests**

- AC 21: Fixture: NPC `trust_stored = 60` (lower boundary of warm band). Click interactable with non-empty `barks_warm`. Assert: bark text is from `barks_warm`, not `barks_low` or `barks_neutral`.
- AC 22: Fixture: NPC `trust_stored = 59` (upper boundary of neutral band). Assert: bark from `barks_neutral`.
- AC 23: Fixture: NPC `trust_stored = 45` (mid-neutral). Assert: bark from `barks_neutral`.
- AC 24: Fixture: NPC `trust_stored = 30` (upper boundary of low band). Assert: bark from `barks_low`.
- AC 25: Fixture: NPC has no `DialogueMemory` entry. Assert: bark from `barks_low` (trust_stored treated as 0).
- AC 26: Auto-dismiss test: inject a mock timer into the bark display component (test double that fires immediately on command). Assert: bark node is hidden or freed after the mock timer fires. *[Do not use a real `create_timer()` call — wall-clock waits make tests slow and non-deterministic. Provide a timer abstraction that tests can trigger synchronously.]*
- AC 27: NPC `bark_npc_id` not in `current_act_definition.available_npc_ids`. Assert: `narrator_bark` is shown (not silence); no error-level log message is generated. *[Requires GUT error-watching to confirm no push_error was called.]*
- AC 28: Fixture: `barks_warm` is empty; `narrator_bark = "Nice piece."`. NPC `trust_stored = 65`. Click. Assert: `narrator_bark` text displayed.
- AC 29: Fixture: all band arrays empty; `narrator_bark = ""`. Click. Assert: no bark displayed; no push_error or error log.
- AC 30: `bark_rotation` cycling: fixture with `barks_neutral` = `["A", "B", "C"]`, `trust_stored = 45`. Click 3× in same session. Assert: each click returns a distinct entry (`A`, `B`, `C` in order). 4th click returns `A`.
- AC 31: Per-band cursor persistence across location exit: fixture `barks_neutral`, `trust_stored = 45`. Click twice — first click serves `barks_neutral[0]` and advances cursor to 1; second click serves `barks_neutral[1]` and advances cursor to 2. Exit and re-enter location. Click again. Assert: `barks_neutral[2]` returned — per-band cursor was not reset on location exit. *[Integration test — requires location navigation in test harness.]*
- AC 32: Per-band cursor independence: fixture `trust_stored = 45` (neutral); click once — serves `barks_neutral[0]`, neutral cursor now at 1. Change `trust_stored` to 65 (warm); click twice — serves `barks_warm[0]` then `barks_warm[1]`, warm cursor now at 2. Change `trust_stored` back to 45; click once. Assert: bark from `barks_neutral[1]` — the neutral band's cursor was preserved at 1 independently of the warm cursor. *[Verifies per-band cursor independence.]*
- AC 33: `requires_flag_event` set; flag not met. Click. Assert: no bark fires; no state change; no error.

**Authoring Audit — Manual QA**

- AC 34: No `requires_flag_event` or `required_story_flags` entry references a flag exclusively set via `flag_set_on_click_event`. Procedure: for each `flag_set_on_click_event` value across all `SceneInteractable` resources, confirm the same flag is also set by a non-click code path (dialogue event, `flags_set_on_enter`, or script). Log any violation as a bug. *(Meaningful only once content authoring is underway.)*
- AC 35: Every `SceneInteractable` with a non-empty `bark_npc_id` has a non-empty `narrator_bark`. Procedure: enumerate all `SceneInteractable` resources; flag any where `bark_npc_id != &""` and `narrator_bark == ""`. Log as content bug.

**State Machine — Unit/Integration Tests**

- AC 36 (B10): Fixture: fresh game start with no save data. Assert: `SceneActManager` is in `IDLE` state after autoload initialization; `current_act == 1`; `world_state` is empty. *[Verifies `LOADING → IDLE` transition completes before any other system can query state.]*
- AC 37 (R7): Fixture: `SceneActManager` in `IDLE` state. Trigger player navigation to a valid `location_id`. Assert: (a) `scene_transition_requested` fires with the correct `location_id` before `SceneTree.change_scene_to_file()` is called; (b) state transitions to `TRANSITIONING`; (c) state returns to `IDLE` after new scene is fully loaded. *[Integration test — requires scene-load harness.]*

**Act Advancement — Additional Unit Tests**

- AC 38 (B6): `_advancement_ready_fired` is not reset on failed show. Fixture: `current_act = 1`; all `required_story_flags` for act 2 satisfied; `act_advancement_ready` has fired; `_advancement_ready_fired` is `true`. Clear one required flag via `clear_flag()` (conditions now unmet). Call `try_advance_act()` — returns silently without advancing. Assert: (a) `current_act` is still `1`; (b) `_advancement_ready_fired` is still `true`; (c) re-set the cleared flag via `set_flag()`; assert `act_advancement_ready` does **not** fire again. *[Verifies no-reset-on-failure: the nudge fires exactly once per act-pair regardless of failed show attempts.]*

**World State — Additional Unit Tests**

- AC 39 (R8): Value flag gate on `SceneInteractable`: `set_flag(&"economy.debt.incurred", value = 0.01)`. Click interactable with `requires_flag_event = &"economy.debt.incurred"`. Assert: bark fires (any positive value satisfies `has_flag()`). Then `clear_flag(&"economy.debt.incurred")`. Click again. Assert: no bark fires and no error logged.

---

## Open Questions

1. **MVP act count** — Game concept specifies five acts. Does MVP ship all five or a subset (e.g., three)? `ActDefinition` array length is the only change required — no design impact.
2. **Market System integration** — `market_flags_active` is a stub pending the Market System GDD. No implementation until that GDD is authored and approved.
3. **Debt mechanics** — `economy.debt.incurred` with a value parameter enables bribery and loan-shark interactions. What is the repayment / clearance mechanic? Does debt carry across acts or reset? Deferred to Budget / Economy design session.
4. **Bark UI visual design** — Cardstock card art, typography, and animation are deferred to the Art Director / UX session.
5. ~~**Bark display during active dialogue session**~~ — **Resolved (2026-05-04)**: Rule 10 now specifies attenuation, not full suppression. Barks from active dialogue participants are suppressed; barks from non-participants (bystanders) continue at reduced visual priority as smaller cards without NPC name. The world stays alive without interrupting the dialogue focal point.

6. **Observed-objects feature** — Deferred. The bark zero-write policy (no `DialogueMemory` write on click) means the system cannot distinguish "player noticed this object" from "player never clicked it." If future dialogue variation requires "player saw the Basquiat" logic, the Dialogue System GDD must add an `observed_objects: Array[StringName]` field to `DialogueMemory` and the Scene/Act system must write to it on click. Deferred to post-vertical-slice.

7. **Prototype path for Acts 1 / 3 / 5** — Which acts form the minimum playable narrative slice? Act 1 (setup) + Act 3 (midpoint crisis) + Act 5 (finale) is one candidate. Deferred to producer milestone planning.

8. **Narrator identity** — `narrator_bark` is used throughout as a fallback for NPC-absent and empty-band states, but the GDD does not establish whether the narrator is a named, voiced character or an unattributed flavor-text layer. Does *Blue Chip and Bullsh\*t* have a narrator? If yes: what is their identity, register, and relationship to the player? If no: `narrator_bark` should be renamed to `flavor_text` or `ambient_text` to avoid implying a speaker. Deferred to Narrative Director session.

## Required Cross-GDD Updates — Status

The following cross-GDD changes were identified during the Scene/Act GDD revision. Status as of 2026-05-04:

| # | Target GDD | Change Required | Status |
|---|---|---|---|
| A | Dialogue System — Rule 7.1 | `world_state { flag_id: bool }` → `Dictionary[String, Variant]`; prohibit direct dict access; add `has_flag()` / `get_flag_value()` as only read paths; update Rule 7.3 naming convention table to `domain.event_name[.entity_id]` format | ✅ **Applied 2026-05-04** |
| B | NPC/Character System — NPC-1 formula & AvailabilityWindow schema | Split `required_flag: String?` / `blocked_by_flag: String?` → `_event: StringName` + `_entity: StringName` pairs; update formula to use `SceneActManager.has_flag()`; mark OQ-7 resolved via `get_acts_until_departure()` | ✅ **Applied 2026-05-04** |
| C | Dialogue System — Rule 7.3 example key | `economy.debt_incurred` example key → `economy.debt.incurred` (three-segment form matching Rule 2 table) | ✅ **Applied 2026-05-04** |
| D | Artwork System — `ArtworkItem` `asking_price` ceiling | Reduce inspector `@export_range` ceiling for `asking_price` from $50,000 to $30,000 to match the five-act economic model. At the ceiling, `asking_price` $30k × `act_price_multiplier` 3.0 = $90k maximum offer — consistent with the game's economic scale. | ❌ **Pending** |
