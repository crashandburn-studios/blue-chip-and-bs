# ADR-0008: Show Outcome System Architecture

## Status
Accepted

## Date
2026-05-25
Updated: 2026-05-26 — §Depends On and §Related Decisions: corrected ADR-0007 dependency to `build_snapshot() -> WallSnapshot` only; removed stale `evaluate_arrangement_unlocks(snap)` reference (ShowOutcomeManager never calls this — NPC arrival handler calls `evaluate_loft_reactions(npc_id)` directly). Resolves CONFLICT-3 from architecture-review-2026-05-25.
Updated: 2026-10-22 — Reputation System GDD revised (`/design-review` 2026-10-21): Reputation is now a trust-weighted composite derived from `DialogueMemory` trust, not an accumulator. Removed the provisional Reputation stub and the `add_reputation_delta` interface; Show Outcome no longer writes reputation (it influences it only through the per-NPC trust deltas it already applies via `DialogueMemory.set_trust`). SO-F2 is retained as the driver of the result tier. Propagated via `/propagate-design-change`. Economy stub is unchanged.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/deprecated-apis.md` |
| **Post-Cutoff APIs Used** | `roundi()` returning `int` (4.4+, confirmed); `Array.any(lambda)` (stable 4.x); `Dictionary[StringName, int]` typed dict (4.4+); `clampi()` (stable 4.x) |
| **Verification Required** | (1) `roundi()` tie-breaking behaviour: in GDScript 4.4+, `roundi(5.5) = 6`, `roundi(-4.5) = -5` (away from zero). Verify against SO-S5 boundary thresholds in Godot 4.7 beta before committing to tier classification tests. (2) `Array.any(func(e): return e.field > 0)` — available since 4.0; confirm lambda capture in hot path evaluations. (3) `ShowDefinition` and `WalkInEntry`/`ShowCrasherEntry` `@export var ... : Array[Resource]` typed array sub-objects authored in Inspector — verify Inspector properly serialises/deserialises nested Resource arrays in .tres files in Godot 4.7. |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 — DialogueManager for crasher/negotiation/ghost-show dialogue encounters; ADR-0002 — `SaveSystem.register_serializer("show_outcome", ...)` and `register_serializer("show_interest_state", ...)`; ADR-0003 — `SceneActManager.get_current_act()`, `has_flag()`, `set_flag()`, `act_show_completed()`, `act_boundary_entered` signal; ADR-0004 — CharacterDefinition: `show_reactions: Array[ShowReaction]`, `trust_band_barks: Array[TrustBandBark]`, `decline_trust_threshold`, `conflicting_npcs`, `available_for_show_types`; ADR-0005 — ArtworkCatalog: `get_artwork()`, `get_owned_displayed()`, `mark_artwork_sold()` (additive); ADR-0006 — LocationManager: `current_location_id` for "Host a show" precondition; ADR-0007 — WallArrangementManager: `build_snapshot() -> WallSnapshot` (snapshot consumed by ShowOutcomeManager for all formula computation); `evaluate_loft_reactions(npc_id: StringName)` is called by the NPC arrival handler, not by ShowOutcomeManager. |
| **Enables** | ADR-0009 (UI System) can now define show_night_started / featured_beat_started / show_resolved consumer interfaces |
| **Blocks** | Show Outcome implementation stories; ghost show content authoring; show night dialogue encounter stories |
| **Ordering Note** | ShowOutcomeManager is Autoload #6 (SaveSystem#1 → SceneActManager#2 → ArtworkCatalog#3 → DialogueManager#4 → LocationManager#5 → ShowOutcomeManager#6 → WallArrangementManager#7). ArtworkCatalog (#3) must be ready before ShowOutcomeManager (_ready()), so mark_artwork_sold() is safe to call in _ready() context. Both serializer keys registered in _ready() — safe because SaveSystem is #1. |

## Context

### Problem Statement
No ADR defines ShowOutcomeManager's architecture: its class type, state machine lifecycle, data class hierarchy (which classes are authored Resources vs JSON-loaded RefCounted vs ephemeral RefCounted), serializer keys, the provisional interface to the undesigned Economy system, or the `ArtworkCatalog.mark_artwork_sold()` method required for single-ownership of `ownership_state`. Without this ADR, implementation would have no single authoritative reference for the show resolution pipeline, risking divergent implementations of SO-F1, SO-F2, and SO-F3 across stories.

### Constraints
- Godot 4.7 / GDScript only
- `ShowDefinition` is authored in Godot Inspector (.tres) — one per `show_type_id` per act
- `ShowReaction`, `ShowReactionCondition`, `TrustBandBark` are authored in character JSON (inside CharacterDefinition per ADR-0004's JSON convention) → must be `extends RefCounted`
- `ShowResult` is ephemeral — assembled during show night, never persisted
- Show Outcome must not display any numeric scores, rep deltas, or financial totals (Pillar design constraint — GDD Rule 11, Rule 15)
- `ownership_state` has a single writer (`ArtworkCatalog`) — Show Outcome calls `ArtworkCatalog.mark_artwork_sold()` rather than writing the field directly
- Economy System does not yet have an authored GDD — Show Outcome must define a provisional interface and require an implementation stub before stories begin
- Show Outcome does **not** write the Reputation System (GDD revised 2026-10-21): reputation is derived from NPC trust, which Show Outcome already adjusts via `DialogueMemory.set_trust()`. `GameCoordinator` triggers a reputation recompute after show resolution (see ADR-0009 / pending ADR-0010)

### Requirements
- Define `ShowDefinition` as Resource (.tres), `WalkInEntry` and `ShowCrasherEntry` as Resource sub-objects
- Define `ShowReaction`, `ShowReactionCondition`, `TrustBandBark` as `extends RefCounted` (JSON-loaded)
- Define `ShowResult` as `extends RefCounted` (ephemeral runtime struct)
- `ShowOutcomeManager` as Autoload #6 with show state machine (INACTIVE/HOSTING/RESOLVING/COMPLETED)
- Implement formulas SO-F1 (sale probability), SO-F2 (reputation delta), SO-F3 (curse penalty), SO-S5 (result tier)
- Register two serializers: `"show_outcome"` (fired reactions, last-show history, hosted-this-act) and `"show_interest_state"` (interest flag expiry metadata)
- Add `ArtworkCatalog.mark_artwork_sold(artwork_id: String)` as additive update to ADR-0005
- Define a provisional stub interface for the Economy System (AC-83 prerequisite)

## Decision

**`ShowOutcomeManager` Autoload #6. `ShowDefinition` / `WalkInEntry` / `ShowCrasherEntry` as `extends Resource` (.tres). `ShowReaction` / `ShowReactionCondition` / `TrustBandBark` as `extends RefCounted` (JSON-loaded). `ShowResult` as ephemeral `extends RefCounted`. Two serializer keys.**

`ShowDefinition` uses `.tres` for Inspector-native authoring (one resource per `show_type_id` per act), matching the ADR-0006 precedent for authored-once structured data with nested Resource arrays. `ShowReaction` and its related classes are `extends RefCounted` because they live inside `CharacterDefinition` (JSON-loaded, `extends RefCounted` per ADR-0004) — their base class is dictated by their container's format. `ShowResult` is ephemeral (assembled during show night, consumed by resolution functions, garbage-collected after `COMPLETED`) and never persisted — `extends RefCounted` is correct.

`ArtworkCatalog.mark_artwork_sold()` is added as an additive method (no behavior change to existing ArtworkCatalog API) so that `artwork.ownership_state` remains owned by a single system (ArtworkCatalog) for all SOLD transitions.

### Architecture

```
assets/data/show/
  loft_exhibition_act1.tres     ← ShowDefinition (Layer A authored; WalkInEntry/ShowCrasherEntry arrays)
  loft_exhibition_act2.tres
  street_popup_act1.tres
  street_popup_act2.tres
  ...

src/core/
  show_outcome_manager.gd       ← class_name ShowOutcomeManager (Autoload #6)
  show_definition.gd            ← class_name ShowDefinition extends Resource
  walk_in_entry.gd              ← class_name WalkInEntry extends Resource
  show_crasher_entry.gd         ← class_name ShowCrasherEntry extends Resource
  show_reaction.gd              ← class_name ShowReaction extends RefCounted
  show_reaction_condition.gd    ← class_name ShowReactionCondition extends RefCounted
  trust_band_bark.gd            ← class_name TrustBandBark extends RefCounted
  show_result.gd                ← class_name ShowResult extends RefCounted

src/economy/
  economy_system.gd             ← Stub (no-op): add_cash, deduct_cash, apply_show_multiplier
```

### ShowDefinition Class

```gdscript
# show_definition.gd
class_name ShowDefinition
extends Resource

@export var show_type_id: StringName = &""
@export_range(1, 5) var act: int = 1
@export_range(1, 4) var max_featured_beats: int = 3
@export_range(1, 10) var min_artworks_displayed: int = 2
@export var word_of_mouth_pool: Array[WalkInEntry] = []
@export var authored_crashers: Array[ShowCrasherEntry] = []
@export var ghost_show_rep_penalty: int = -3
```

```gdscript
# walk_in_entry.gd
class_name WalkInEntry
extends Resource

@export var npc_id: StringName = &""
@export_range(0.0, 1.0) var arrival_probability: float = 0.5
@export var arrival_condition: StringName = &""   # &"" = always qualifies
```

```gdscript
# show_crasher_entry.gd
class_name ShowCrasherEntry
extends Resource

@export var npc_id: StringName = &""
@export var crash_condition: StringName = &""     # &"" = unconditional wild card
@export var is_wild_card: bool = false
```

### ShowReaction and ShowReactionCondition Classes

```gdscript
# show_reaction.gd
class_name ShowReaction
extends RefCounted

var reaction_type: StringName = &""           # "featured_beat" | "negotiation" | "crasher_encounter"
var condition: ShowReactionCondition = null
var dialogue_session_id: StringName = &""
var fires_once_per_playthrough: bool = false
var fires_once_per_act: bool = true
var fires_after_npc: StringName = &""          # &"" = no sequencing constraint
var flag_event: StringName = &""
var flag_entity: StringName = &""
var priority: int = 10                         # lower integer = higher priority
var grievance_type: StringName = &""           # for crasher_encounter only
var resolution_cost: int = 0                  # 0 = sentinel: Financial approach not authored

# show_reaction_condition.gd
class_name ShowReactionCondition
extends RefCounted

# ── Carried over from LoftReactionCondition (same semantics) ────────────────
var min_displayed_count: int = 0
var min_movement_counts: Dictionary[StringName, int] = {}
var required_movement_temperature: Dictionary[StringName, int] = {}
var requires_fresh_placement: bool = false
var requires_established: bool = false

# ── Show-context specific ────────────────────────────────────────────────────
var required_attendance_mode: StringName = &""   # "" = any; "invited"/"wom"/"crasher"/"accepted_hostile"
var required_co_attendees: Array[StringName] = []
var blocked_by_co_attendees: Array[StringName] = []
var requires_crasher_present: bool = false
var min_sale_count: int = 0
var max_sale_count: int = 0
var min_attendance_count: int = 0
var financial_pressure_flag: StringName = &""
var show_type: StringName = &""                  # &"" = any show type
var requires_focal_movement: StringName = &""
var min_controversy_total: int = 0
var required_placement_types: Dictionary[StringName, int] = {}
```

```gdscript
# trust_band_bark.gd
class_name TrustBandBark
extends RefCounted

var npc_id: StringName = &""
var trust_band: StringName = &""         # "warm" | "neutral" | "cool"
var reaction_quality: StringName = &""   # "positive" | "neutral" | "negative"
var bark_text: String = ""
var fires_once_per_playthrough: bool = false
var condition: ShowReactionCondition = null   # null = no additional filter
```

### ShowResult Class

```gdscript
# show_result.gd
class_name ShowResult
extends RefCounted

var total_attendees: int = 0
var invited_attendees: Array[StringName] = []                      # invited NPCs who attended
var attendee_reactions: Dictionary[StringName, StringName] = {}    # npc_id → reaction_quality
var execution_log: Array[StringName] = []                          # dialogue_session_ids in fire order
var show_type_id: StringName = &""
```

### Key Interfaces — ShowOutcomeManager

```gdscript
# show_outcome_manager.gd — Autoload #6

# ── State ────────────────────────────────────────────────────────────────────
enum ShowState { INACTIVE, HOSTING, RESOLVING, COMPLETED }
var _show_state: ShowState = ShowState.INACTIVE
var _fired_once_reactions: Dictionary[StringName, bool] = {}    # session_id → true (persisted)
var _last_show_artwork_ids: Dictionary[StringName, int] = {}    # artwork_id → act_number (persisted)
var _last_show_had_controversy: bool = true
    # Default true = "one free safe show" rule (GDD Rule 12).
    # On first show of a playthrough, get_last_show_had_controversy() returns true,
    # so _compute_low_controversy_entropy() does NOT fire the entropy penalty.
    # Set to false when a completed show has zero controversy_level > 0 artworks.
var _show_hosted_this_act: bool = false                         # reset at act_boundary_entered
var _show_interest_metadata: Dictionary[String, Dictionary] = {} # "{npc}.{artwork}" → {"created_act": int}

# ── Precondition queries (called by UI) ──────────────────────────────────────
func can_host_show() -> bool
    # Returns true when:
    #   1. WallArrangementManager occupied slot count >= ShowDefinition.min_artworks_displayed
    #   2. _show_hosted_this_act == false
    #   3. LocationManager.current_location_id == &"players_loft"
func is_hosted_this_act() -> bool
func get_invite_list() -> Array[StringName]  # npc_ids with invited.[npc_id] flag set

# ── Show lifecycle ────────────────────────────────────────────────────────────
func begin_show() -> void    # triggers INACTIVE → HOSTING; guards can_host_show() first
func get_show_state() -> ShowState

# ── Interest flag management ─────────────────────────────────────────────────
func set_show_interest(npc_id: StringName, artwork_id: StringName, snapshot_market_value: int) -> void
    # Writes show.interested.{npc_id}.{artwork_id} = true to world_state via SceneActManager
    # Writes {"created_act": current_act} entry to _show_interest_metadata
func clear_show_interest(npc_id: StringName, artwork_id: StringName) -> void

# ── Signals ──────────────────────────────────────────────────────────────────
signal show_night_started(show_type_id: StringName, ambient_state: StringName)
signal featured_beat_started(npc_id: StringName, dialogue_session_id: StringName)
signal show_resolved(outcome_quality: StringName, show_type_id: StringName)
# ORDERING CONTRACT (ADR-0010): emit show_resolved after EVERY show-night DialogueMemory.set_trust call
# (featured beats, crashers, interstitials, ghost-show penalty) and BEFORE calling
# SceneActManager.act_show_completed(). GameCoordinator runs ReputationSystem.recompute(&"show") from
# this signal; signals are synchronous, so the recompute finishes before the act advances.
```

### Formula Functions

```gdscript
# SO-F2 — Reputation Delta
func compute_reputation_delta(snap: WallSnapshot, result: ShowResult) -> int:
    if result.total_attendees == 0:
        return _get_show_definition().ghost_show_rep_penalty
    assert(not snap.entries.is_empty(), "WallSnapshot empty at reputation computation — host precondition violated")
    var quality      := _compute_quality_score(snap)
    var controversy  := _compute_controversy_score(snap)
    var temperature  := _compute_temperature_alignment(snap)
    var overexposure := _compute_overexposure_penalty(snap)
    var attendance   := _compute_attendance_modifier(result)
    var curse        := _compute_curse_penalty(snap)
    var cq_disconnect := _get_controversy_quality_disconnect(controversy, quality)
    var entropy      := _compute_low_controversy_entropy(snap)
    return roundi(
        (quality     * W_QUALITY)
        + (controversy * W_CONTROVERSY)
        + (temperature * W_TEMPERATURE)
        - overexposure
        - curse
        - cq_disconnect
        - entropy
        + attendance
    )

# SO-S5 — Result Tier
func classify_result_tier(rep_delta: int) -> StringName:
    if rep_delta >= TIER_ACCLAIMED_MIN:  return &"critically_acclaimed"
    if rep_delta >= TIER_RECEIVED_MIN:   return &"well_received"
    if rep_delta >= TIER_MEDIOCRE_MIN:   return &"mediocre"
    return &"failed"

# SO-F1 — Sale Probability
func sale_probability(artwork: ArtworkItem, npc_id: StringName, act_price_multiplier: float) -> float:
    var t_factor  := _get_stance_bonus(artwork, npc_id)
    var p_resist  := _get_price_resistance(artwork, act_price_multiplier)
    return clamp(
        B_RATE
        + (artwork.commercial_appeal * W_CA)
        - (artwork.controversy_level * W_CV)
        + t_factor
        - p_resist,
        0.0, 1.0
    )
```

### Ambient State Evaluation

```gdscript
func _evaluate_ambient_state(snap: WallSnapshot, result: ShowResult) -> StringName:
    # ELECTRIC check first (highest priority)
    var pre_score := (
        _compute_quality_score(snap)     * W_QUALITY
        + _compute_controversy_score(snap) * W_CONTROVERSY
        + _compute_temperature_alignment(snap) * W_TEMPERATURE
        - _compute_overexposure_penalty(snap)
        # Curse excluded from ELECTRIC projection intentionally (GDD Rule 13)
    )
    if pre_score >= ELECTRIC_THRESHOLD and result.invited_attendees.size() >= 1:
        _derive_electric_source(snap)
        return &"electric"
    # COLD check
    var zero_invited := result.invited_attendees.is_empty()
    var temp_alignment := _compute_temperature_alignment(snap)
    if zero_invited or temp_alignment <= -0.5:
        return &"cold"
    return &"warm"  # default

func _derive_electric_source(snap: WallSnapshot) -> void:
    # Dominant contributor → written to world_state as show.electric_source
    var quality_term     := _compute_quality_score(snap) * W_QUALITY
    var controversy_term := _compute_controversy_score(snap) * W_CONTROVERSY
    var temperature_term := _compute_temperature_alignment(snap) * W_TEMPERATURE
    # Tie-break: quality → controversy → temperature
    var source: StringName
    if quality_term >= controversy_term and quality_term >= temperature_term:
        source = &"quality_driven"
    elif controversy_term >= temperature_term:
        source = &"controversy_driven"
    else:
        source = &"temperature_driven"
    SceneActManager.set_flag("show.electric_source", source)
```

### Serializer — "show_outcome" Key

```gdscript
func _serialize_show_outcome() -> Dictionary:
    var fired := []
    for session_id in _fired_once_reactions:
        fired.append(String(session_id))
    var last_ids := {}
    for artwork_id in _last_show_artwork_ids:
        last_ids[String(artwork_id)] = _last_show_artwork_ids[artwork_id]
    return {
        "fired_once_reactions": fired,
        "last_show_artwork_ids": last_ids,
        "last_show_had_controversy": _last_show_had_controversy,
        "show_hosted_this_act": _show_hosted_this_act
    }

func _deserialize_show_outcome(data: Dictionary) -> void:
    _fired_once_reactions.clear()
    for s in data.get("fired_once_reactions", []):
        _fired_once_reactions[StringName(String(s))] = true
    _last_show_artwork_ids.clear()
    for artwork_key in data.get("last_show_artwork_ids", {}):
        _last_show_artwork_ids[StringName(String(artwork_key))] = int(data["last_show_artwork_ids"][artwork_key])
    _last_show_had_controversy = data.get("last_show_had_controversy", true)
    _show_hosted_this_act = data.get("show_hosted_this_act", false)
```

### Serializer — "show_interest_state" Key

```gdscript
func _serialize_show_interest() -> Dictionary:
    # Serializes per-interest-flag creation metadata for post-load expiry cleanup (EC-SAVE-10)
    # Format: { "{npc_id}.{artwork_id}": { "created_act": int } }
    var result := {}
    for key in _show_interest_metadata:
        result[key] = { "created_act": _show_interest_metadata[key].get("created_act", 0) }
    return result

func _deserialize_show_interest(data: Dictionary) -> void:
    _show_interest_metadata.clear()
    for key in data:
        _show_interest_metadata[key] = { "created_act": int(data[key].get("created_act", 0)) }
```

### ArtworkCatalog Additive Update (ADR-0005)

```gdscript
# Additive method added to artwork_catalog.gd
func mark_artwork_sold(artwork_id: String) -> void:
    var artwork: ArtworkItem = get_artwork(artwork_id)
    if artwork == null:
        push_error("ArtworkCatalog.mark_artwork_sold: unknown artwork_id '%s'" % artwork_id)
        return
    if artwork.ownership_state == ArtworkItem.OWNERSHIP_SOLD:
        return   # idempotent
    artwork.ownership_state = ArtworkItem.OWNERSHIP_SOLD
    # wall_slot_id is NOT cleared here — artwork stays on wall until collected by AcquisitionSystem
    # current_location is NOT changed — artwork stays at loft
```

### Provisional Stub Interfaces

System required before Show Outcome stories can be implemented (AC-83):

```gdscript
# src/economy/economy_system.gd — stub (no-op until Economy GDD is authored)
func add_cash(amount: int, source: String) -> void: pass
func deduct_cash(amount: int, source: String) -> void: pass
func apply_show_multiplier(multiplier: float) -> void: pass
```

There is intentionally **no** Reputation stub: Show Outcome has no Reputation interface (see Updated note, 2026-10-22).

This stub is required infrastructure. Create them as part of Technical Setup Sprint 1, before any Show Outcome stories enter a sprint.

### Tuning Constants

```gdscript
# All on ShowOutcomeManager at script scope
const B_RATE          := 0.10
const W_CA            := 0.07
const W_CV            := 0.05
const W_QUALITY       := 12.0
const W_CONTROVERSY   := 6.0
const W_TEMPERATURE   := 5.0
const OVEREXPOSURE_RATE      := 1.5
const ATTENDANCE_QUALITY_CAP := 5.0
const PRESS_THRESHOLD        := 0.35
const CURSE_DAMAGE_CONSTANT  := 2.0
const QUALITY_FLOOR          := 0.40
const CQ_DISCONNECT_PENALTY  := 4.0
const LOW_CONTROVERSY_ENTROPY_PENALTY := 2.0
const TIER_ACCLAIMED_MIN     := 15
const TIER_RECEIVED_MIN      := 6
const TIER_MEDIOCRE_MIN      := -4
const ELECTRIC_THRESHOLD     := 15.0
const TRUST_DELTA_CAP        := 20
# Cross-system constants (must match source GDDs)
const ARTWORK_STREET_CRED_MAX  := 3
const ARTWORK_CONTROVERSY_MAX  := 3
const WARM_MAINTAIN            := 60   # from dialogue-system.md
const COLD_MAINTAIN            := 30   # from dialogue-system.md
```

## Alternatives Considered

### Alternative A: ShowDefinition as JSON
- **Description**: Store ShowDefinition as JSON at `assets/data/show/[type]_act[N].json`, consistent with dialogue, NPC, and artwork content format.
- **Pros**: Consistent with all other authored content formats. Writer-editable without Godot Editor.
- **Cons**: ShowDefinition contains `Array[WalkInEntry]` and `Array[ShowCrasherEntry]` — nested sub-objects that require manual JSON deserialization. WalkInEntry has a float `arrival_probability` field that is cumbersome without Inspector range validation. ShowDefinition is authored once per act per show type (2–3 files total per act); its edit frequency is extremely low.
- **Rejection Reason**: Nested Resource array authoring in Inspector is significantly cleaner for this one file type. Follows ADR-0006 precedent (LocationDefinition as .tres). JSON format is appropriate for high-edit-frequency content (dialogue, NPCs, artworks); not for authored-once structured show configs.

### Alternative B: ShowReaction as Resource (.tres, embedded in CharacterDefinition)
- **Description**: Define ShowReaction as `extends Resource` with `@export` fields, require CharacterDefinition to become a Resource subclass.
- **Pros**: Inspector-editable reaction data; @export array support.
- **Cons**: ADR-0004 established CharacterDefinition as JSON-loaded (`extends RefCounted`). Changing the character format to `.tres` would break ADR-0004's JSON convention and make character content editor-only — writers must author in Godot Inspector rather than text editors. Character content is authored frequently.
- **Rejection Reason**: JSON convention established by ADR-0004 must not be broken. ShowReaction base class is dictated by CharacterDefinition's container format.

### Alternative C: ShowResult as inline Dictionary on ShowOutcomeManager
- **Description**: Accumulate show night data in a plain `Dictionary` on ShowOutcomeManager rather than a typed ShowResult class.
- **Pros**: Fewer files, simpler infrastructure.
- **Cons**: Untyped Dictionary makes the contract opaque. Schema SO-S7 defines specific typed fields (total_attendees, invited_attendees, attendee_reactions, execution_log, show_type_id) that are referenced by formula functions and test assertions (AC-17b, AC-34, etc.). A typed class provides compiler assistance and testability. ShowResult is used across multiple formula functions — passing typed data reduces error surface.
- **Rejection Reason**: Typed RefCounted class wins for testability and formula correctness enforcement.

### Alternative D: Single "show_state" serializer key
- **Description**: Merge `"show_outcome"` and `"show_interest_state"` into a single serializer registration.
- **Pros**: Fewer registrations, slightly simpler SaveSystem.
- **Cons**: The GDD (Interactions with Other Systems, Save/Load row) explicitly separates these: `"show_interest_state"` is consumed by the Save/Load EC-SAVE-10 post-load expiry cleanup. The expiry logic (remove flags where `created_act + 1 ≤ current_act`) is owned by the Save/Load System, not Show Outcome. A separate key makes this single-responsibility boundary explicit — SaveSystem's post-load hook can access `"show_interest_state"` metadata independently of `"show_outcome"` data.
- **Rejection Reason**: GDD explicitly separates them for good architectural reasons. The Save/Load System's expiry cleanup must be able to read interest metadata without coupling to show outcome history.

## Consequences

### Positive
- `ShowDefinition` is Inspector-editable for authored-once show configurations; writers can author NPC show reactions in JSON alongside character voice without switching tools
- `ShowResult` provides a typed, testable data contract for all formula functions — unit tests for SO-F2 variants have clear fixture construction
- Two serializer keys maintain clean separation between show history data (ShowOutcomeManager owns) and interest flag metadata (SaveSystem's expiry cleanup uses independently)
- A provisional stub for Economy allows Show Outcome stories to proceed before that system is designed; Reputation needs no stub because Show Outcome does not call it

### Negative
- `ShowDefinition` is a third `.tres` content exception after LocationDefinition (ADR-0006) and PlacementSlot (ADR-0007). The project's general JSON convention continues to have three .tres exceptions, which authors must be briefed on. Each exception is justified individually and documented in the registry.
- `_fired_once_reactions` keyed by `dialogue_session_id` assumes dialogue session IDs are globally unique across all CharacterDefinition JSON files. If two character files define the same session ID for different ShowReactions, the fired-once tracking will incorrectly suppress one. Authoring constraint: session IDs must be namespaced per NPC (e.g., `"marcus_act1_hostile_arrival"` not `"hostile_arrival"`).

### Risks
- **`WalkInEntry`/`ShowCrasherEntry` nested Resource array in .tres Inspector**: Godot 4.x supports `Array[WalkInEntry]` as an `@export` field on ShowDefinition, but the Inspector's nested Resource array authoring can be awkward when the inner Resource type is a custom class_name. Verify the Inspector correctly serialises/deserialises these nested arrays in Godot 4.7 beta before content authoring begins (Verification Required item 3).
- **`roundi()` tie-breaking at boundary values**: SO-S5 Critically Acclaimed boundary (14.5 pre-round → 15 = Acclaimed; 14.4 → 14 = Well-Received). Any change to W_QUALITY, W_CONTROVERSY, or W_TEMPERATURE can shift pre-rounding totals across boundaries. AC-72 and AC-76 boundary value tests must be run after any tuning constant change.
- **ELECTRIC_THRESHOLD and TIER_ACCLAIMED_MIN sharing the same default value (15)**: These are distinct constants. ELECTRIC gates ambient state evaluation using a pre-attendance sub-score; TIER_ACCLAIMED_MIN gates the final rep_delta after curse penalty and attendance. They share the default value but must be tuned independently. Raising TIER_ACCLAIMED_MIN without raising ELECTRIC_THRESHOLD increases the frequency of ELECTRIC + sub-acclaimed shows — increases authored content pressure (more ELECTRIC + Well-Received/Mediocre narration contexts required per act). See Tuning Knobs note in GDD.
- **Controversy × temperature nonlinear stacking**: Both W_CONTROVERSY and W_TEMPERATURE draw from the same `movement_temperature` source in WallSnapshot. For maximally controversial + hot work, the effective weight is W_CONTROVERSY + W_TEMPERATURE = 11, not just 5. This stacking is intentional but must be documented for tuners — adjusting either knob independently affects cultural alignment sensitivity more than expected.
- **`dialogue_session_id` global uniqueness**: `_fired_once_reactions` relies on session IDs being globally unique. Document this authoring constraint in the act content brief and add a debug warning in `ShowOutcomeManager._ready()` if duplicate session IDs are detected during ShowReaction loading.
- **`show_hosted_this_act` reset timing**: ShowOutcomeManager connects to `SceneActManager.act_boundary_entered` to reset `_show_hosted_this_act`. If the signal is disconnected or emitted before ShowOutcomeManager is in the scene tree, the reset may not fire. Guard: reset `_show_hosted_this_act = false` in `_deserialize_show_outcome()` as well, since saves always capture end-of-act state.
- **Export preset**: `assets/data/show/*.tres` must be included in the project export preset resource include filter (same risk as ADR-0006 and ADR-0007).
- **`ShowDefinition.duplicate()` shallow copy trap**: `Resource.duplicate()` performs a shallow copy — `word_of_mouth_pool` and `authored_crashers` arrays would be shared between the original and the copy. If ShowDefinition is ever cloned at runtime (e.g., per-show runtime mutation), use `duplicate(true)` (`duplicate_deep()`) to copy nested WalkInEntry/ShowCrasherEntry Resources. Current usage (loaded once, read-only at runtime) is safe; flag this if mutation is ever introduced.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `show-outcome.md` | ShowDefinition schema (SO-S1) | `ShowDefinition extends Resource` (.tres, Inspector-authored) |
| `show-outcome.md` | WalkInEntry/ShowCrasherEntry schemas (SO-S2) | `WalkInEntry/ShowCrasherEntry extends Resource` (embedded in ShowDefinition .tres) |
| `show-outcome.md` | ShowReaction/ShowReactionCondition schema (SO-S3/SO-S4) | `ShowReaction/ShowReactionCondition extends RefCounted` (JSON-loaded in CharacterDefinition) |
| `show-outcome.md` | TrustBandBark schema (SO-S6) | `TrustBandBark extends RefCounted` (JSON-loaded in CharacterDefinition) |
| `show-outcome.md` | ShowResult schema (SO-S7) | `ShowResult extends RefCounted` (ephemeral runtime struct) |
| `show-outcome.md` | Formula SO-F1 — sale probability | `sale_probability()` on ShowOutcomeManager with B_RATE, W_CA, W_CV, T_factor, P_resist |
| `show-outcome.md` | Formula SO-F2 — reputation delta | `compute_reputation_delta()` with all sub-scores; `roundi()` tie-breaking documented |
| `show-outcome.md` | Formula SO-F3 — curse penalty | `_compute_curse_penalty()` reading `ArtworkItem.curse_effects` from WallSnapshot |
| `show-outcome.md` | Schema SO-S5 — result tier classification | `classify_result_tier()` with TIER_ACCLAIMED/RECEIVED/MEDIOCRE_MIN constants |
| `show-outcome.md` | Rule 1/2 — show lifecycle and show types | ShowOutcomeManager state machine; `ShowDefinition.show_type_id` field |
| `show-outcome.md` | Rule 3 — host preconditions | `can_host_show()` checking min_artworks, hosted_this_act, loft location |
| `show-outcome.md` | Rule 5 — attendance/ACCEPTED_HOSTILE | `ShowReactionCondition.required_attendance_mode` + attendance resolution in ShowResult |
| `show-outcome.md` | Rule 9 — outcome axes | `compute_reputation_delta()` + `mark_artwork_sold()` + `DialogueMemory.set_trust()` + `SceneActManager.set_flag()` |
| `show-outcome.md` | Rule 12 — show history persistence | `"show_outcome"` serializer: `_last_show_artwork_ids`, `_last_show_had_controversy` |
| `show-outcome.md` | Rule 13 — ambient layer states | `_evaluate_ambient_state()` + `_derive_electric_source()` |
| `show-outcome.md` | Dual-write contract show.interested.* | `set_show_interest()` writes both world_state flag and `_show_interest_metadata`; `"show_interest_state"` serializer |
| `show-outcome.md` | Rule 15 — post-show outcome narration routing | Narration keyed to `(outcome_quality, show_type_id, ambient_state)` / ELECTRIC: `(outcome_quality, show_type_id, &"electric", electric_source)` |
| `show-outcome.md` | E1 — ghost show path | `total_attendees == 0` guard → `ghost_show_rep_penalty`; no multiplier passed to Economy |
| `show-outcome.md` | AC-83 — Economy stub (Reputation stub removed 2026-10-22) | Stub class definition in `src/economy/` |
| `artwork-system.md` | Single-writer ownership_state | `ArtworkCatalog.mark_artwork_sold()` additive method; Show Outcome does not write `ownership_state` directly |
| `save-load.md` | "show_outcome" serializer | `SaveSystem.register_serializer("show_outcome", _serialize_show_outcome, _deserialize_show_outcome)` |
| `save-load.md` | "show_interest_state" serializer (EC-SAVE-10) | `SaveSystem.register_serializer("show_interest_state", _serialize_show_interest, _deserialize_show_interest)` |

## Performance Implications
- **CPU**: All resolution formulas are O(entries) or O(reactions × conditions). With 6–10 PlacementSlots and ≤10 reactions per NPC × 8 NPCs, the worst-case evaluation is O(80) condition checks — sub-millisecond in all paths. `_evaluate_ambient_state()` re-evaluates quality/controversy/temperature sub-scores from the same WallSnapshot — cache the sub-scores in local variables within `begin_show()` rather than recomputing per function call.
- **Memory**: ShowDefinition .tres files ≈ 4 per act. ShowReaction/ShowReactionCondition/TrustBandBark objects are loaded at startup as part of CharacterDefinition (ADR-0004). ShowResult is ephemeral and garbage-collected after show_resolved signal. Total incremental memory per act: trivial (< 50 KB).
- **Load Time**: ShowDefinition .tres scan at startup uses the same pattern as ADR-0006 (DirAccess scan) — O(file count) = trivial.
- **Network**: N/A — single-player only.

## Migration Plan
No existing Show Outcome code. New implementation in `src/core/`.

**Updates to existing systems (all additive):**
1. **ADR-0005 / ArtworkCatalog**: Add `mark_artwork_sold(artwork_id: String) -> void` method. Update registry `artwork_catalog_access` interface contract to include this method.
2. **ADR-0004 / CharacterDefinition**: JSON loader must construct `ShowReaction`, `ShowReactionCondition`, `TrustBandBark` objects from CharacterDefinition JSON `show_reactions` and `trust_band_barks` arrays. These field names are added to CharacterDefinition per GDD cross-update X-SO-1 (applied 2026-05-21).
3. **GDD sync — `show-outcome.md`**: Update Rule 9 / Rule 10 / AC-27a text from "Writes `ownership_state: SOLD` directly" to "Calls `ArtworkCatalog.mark_artwork_sold(artwork_id)`".
4. **Stub**: Create `src/economy/economy_system.gd` with a no-op implementation. This is required infrastructure before any Show Outcome implementation story enters a sprint. (No Reputation stub — see Updated note, 2026-10-22.)

## Validation Criteria
- `can_host_show()` returns false when artworks < `min_artworks_displayed`, when show already hosted this act, and when `current_location_id != &"players_loft"` (AC-1, AC-2, AC-2b)
- `classify_result_tier(14)` returns `&"well_received"`; `classify_result_tier(15)` returns `&"critically_acclaimed"` (AC-63 off-by-one)
- `classify_result_tier(-5)` returns `&"failed"`; `classify_result_tier(-4)` returns `&"mediocre"` (AC-72 off-by-one)
- `classify_result_tier(5)` returns `&"mediocre"`; `classify_result_tier(6)` returns `&"well_received"` (AC-76 boundary)
- Ghost show: `total_attendees == 0` → `rep_delta == ghost_show_rep_penalty`; no multiplier call to EconomySystem; ambient state = COLD; tier = failed (AC-4, AC-36, AC-39b, AC-66)
- ELECTRIC fires when pre-attendance sub-score ≥ 15 AND `invited_attendees.size() >= 1`; does NOT fire when sub-score ≥ 15 but invited_attendees is empty (AC-34, AC-34b)
- `compute_low_controversy_entropy()` returns `LOW_CONTROVERSY_ENTROPY_PENALTY` when both shows had zero `controversy_level > 0` artworks; returns 0 on first show (default true) (AC-81, AC-81d)
- ELECTRIC and COLD simultaneously: ELECTRIC wins priority (AC-35d)
- `mark_artwork_sold()` is idempotent — calling twice on same artwork does not push_error (implementation guard)
- `set_show_interest()` writes both `world_state` flag AND `_show_interest_metadata` entry in the same call (dual-write contract, Rule 12)
- `assets/data/show/*.tres` included in export preset — `ShowOutcomeManager._load_definitions()` returns non-empty result in exported build (export smoke check)
- The Economy stub exists at `src/economy/economy_system.gd` with its three required method signatures (AC-83); no Reputation stub exists or is required
- `show_resolved` is emitted after the last show-night `DialogueMemory.set_trust` call and before `SceneActManager.act_show_completed()` is called (ADR-0010 ordering contract; integration test = Reputation GDD AC-15)

## Related Decisions
- ADR-0001 — DialogueManager for all show-night dialogue sessions (crasher, negotiation, ghost show call)
- ADR-0002 — SaveSystem `"show_outcome"` and `"show_interest_state"` serializer registration
- ADR-0003 — SceneActManager: `act_show_completed()`, `has_flag()`, `set_flag()`, `act_boundary_entered`
- ADR-0004 — NpcSystem: `CharacterDefinition.show_reactions`, `trust_band_barks`, `decline_trust_threshold` (X-SO-1)
- ADR-0005 — ArtworkCatalog: `mark_artwork_sold()` additive method; **update required**: add method to interface contract in registry and ADR-0005 text
- ADR-0006 — LocationManager: `current_location_id` used in `can_host_show()` precondition
- ADR-0007 — WallArrangementManager: `build_snapshot() -> WallSnapshot`; `WallSnapshot` / `SnapshotEntry` schema defined there; correct NPC-arrival method is `evaluate_loft_reactions(npc_id)` (not `evaluate_arrangement_unlocks`) — called by NPC arrival handler, not by this system
- ADR-0009 — UI System will consume `show_night_started`, `featured_beat_started`, `show_resolved` signals
- ADR-0010 (Proposed) — Reputation System: derived from NPC trust; `GameCoordinator` calls `recompute(&"show")` from `show_resolved`, which must be emitted before `act_show_completed()` advances the act (ordering contract in the Signals block above)
- `design/gdd/show-outcome.md` — full system specification; **GDD sync required**: Rule 9/10/AC-27a: "Writes ownership_state: SOLD" → "Calls ArtworkCatalog.mark_artwork_sold(artwork_id)"
