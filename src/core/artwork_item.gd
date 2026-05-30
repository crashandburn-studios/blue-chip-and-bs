## ArtworkItem — data container for a single artwork in the catalog.
##
## Fields are organized into three layers per ADR-0005:
##
## [b]Layer A — Permanent Identity[/b]: populated from JSON at catalog load;
## immutable after load. No system may write to these fields during play.
##
## [b]Layer B — Social Metadata[/b]: populated from JSON at catalog load;
## immutable after load. Used by dialogue, show outcome, and arrangement
## systems; never displayed directly in UI.
##
## [b]Layer C — Runtime State[/b]: mutable during play; serialized by
## [code]ArtworkCatalog._serialize()[/code]. Written directly by the
## field-owning system on the reference returned by
## [code]ArtworkCatalog.get_artwork(id)[/code].
##
## [b]Ownership state machine[/b] (canonical order):
## UNCLAIMED → NEGOTIATING → IN_TRANSIT → OWNED_STORAGE → OWNED_DISPLAYED → SOLD
## NEGOTIATING collapses to UNCLAIMED on save/load restore (GDD Rule 13).
## OWNED_DISPLAYED or OWNED_STORAGE may transition to LOST_TRANSIT, LOST_DEBT,
## or LOST_UNREACHABLE under conditions defined in the GDD.
##
## Spec: docs/architecture/adr-0005-artwork-system.md
class_name ArtworkItem
extends RefCounted


# ── Discovery state constants (pseudo-enum) ──────────────────────────────────

## Artwork has not been discovered — default state on catalog load.
const DISCOVERY_UNKNOWN := "UNKNOWN"

## Artwork was found through remote research (online, hearsay).
const DISCOVERY_SCOUTED_REMOTE := "SCOUTED_REMOTE"

## Artwork was inspected in person at its origin location.
const DISCOVERY_SCOUTED_IN_PERSON := "SCOUTED_IN_PERSON"

## Artwork is owned by the player — supersedes all scouted states.
const DISCOVERY_ACQUIRED := "ACQUIRED"


# ── Ownership state constants ─────────────────────────────────────────────────

## Artwork not yet acquired; available for negotiation.
const OWNERSHIP_UNCLAIMED := "UNCLAIMED"

## Active negotiation in progress. Collapses to UNCLAIMED on load (GDD Rule 13).
const OWNERSHIP_NEGOTIATING := "NEGOTIATING"

## Artwork purchased; transit to loft pending.
const OWNERSHIP_IN_TRANSIT := "IN_TRANSIT"

## Artwork at loft, held in storage (not displayed on a wall slot).
const OWNERSHIP_OWNED_STORAGE := "OWNED_STORAGE"

## Artwork hung on a wall slot in the loft.
const OWNERSHIP_OWNED_DISPLAYED := "OWNED_DISPLAYED"

## Artwork sold after a show; removed from active collection.
const OWNERSHIP_SOLD := "SOLD"

## Artwork lost during transit.
const OWNERSHIP_LOST_TRANSIT := "LOST_TRANSIT"

## Artwork seized to cover debt.
const OWNERSHIP_LOST_DEBT := "LOST_DEBT"

## Artwork's location became permanently inaccessible.
const OWNERSHIP_LOST_UNREACHABLE := "LOST_UNREACHABLE"


# ── Layer A — Permanent Identity (immutable after load) ───────────────────────

## Unique identifier matching the JSON filename stem (e.g. "marco_cop_car_1986").
var id: String = ""

## Display title shown in UI (e.g. "Cop Car 1986").
var title: String = ""

## NPC system ID of the artist. Validated against [code]NpcSystem[/code] at load.
var artist_id: String = ""

## Art movement or genre tag (e.g. "street_art", "abstract_expressionism").
var movement: String = ""

## The earliest act in which this artwork can be encountered.
var act_available: int = 1

## Price the seller starts negotiations at (in-game currency units).
var asking_price: int = 0

## Lowest price the seller will accept. Clamped to [member asking_price]
## at load time if authored value exceeds [member asking_price] (AC-ART-002).
var minimum_price: int = 0

## Physical dimensions in wall-slot units. Dictionary must contain "w" and "h" integer keys.
var dimensions: Dictionary = {}

## Location ID where this artwork is initially found. Also used as
## [member current_location] default value after a save/load restore.
var origin_location_id: String = ""

## Path to the visual asset used for rendering (e.g. "res://assets/art/...").
var visual_asset: String = ""

## Full flavour text shown in the artwork inspection panel.
var inspect_description: String = ""

## Short label used in compact UI contexts (list views, tooltips).
var short_label: String = ""


# ── Layer B — Social Metadata (immutable after load) ─────────────────────────

## Thematic tags used for show curation scoring and dialogue branching.
var thematic_tags: Array[String] = []

## Per-NPC reactions to this artwork. Each entry is a Dictionary with keys:
## [code]{ "npc_id": String, "stance": String, "reason": String }[/code].
var npc_reactions: Array[Dictionary] = []

## Overall controversy level, 0–3. Higher values risk reputation damage.
var controversy_level: int = 0

## Commercial appeal, 0–3. Drives sale price modifier in Show Outcome.
var commercial_appeal: int = 0

## Street credibility contribution, 0–3. Affects underground reputation track.
var street_cred: int = 0

## Optional relationship gate for acquisition eligibility. Null means no gate.
## When set, Dictionary must contain "npc_id": String and optionally
## "min_trust": int and/or "required_flag": String.
var artist_relationship_gate = null

## Whether this artwork carries a curse.
var cursed: bool = false

## List of curse effect descriptors. Each entry is a Dictionary with keys:
## [code]{ "effect_type": String, "magnitude": int, "trigger_condition": String }[/code]
## and optionally [code]"target_npc_id": String[/code].
var curse_effects: Array[Dictionary] = []

## Optional arrangement clue data. Kept untyped until [code]ArrangementClue[/code]
## class is defined in ADR-0007/F1-S03. Must be null when no clue is authored.
var arrangement_clue = null


# ── Layer C — Runtime State (serialized; mutates during play) ─────────────────

## Current discovery state. Written by the Acquisition system.
## Defaults to [constant DISCOVERY_UNKNOWN].
var discovery_state: String = DISCOVERY_UNKNOWN

## Current ownership state. Written by the Acquisition, Show Outcome, and
## Scene/Act systems per GDD Rule 5 field-ownership table.
## Defaults to [constant OWNERSHIP_UNCLAIMED].
var ownership_state: String = OWNERSHIP_UNCLAIMED

## Current location ID. Initialized to [member origin_location_id] at load.
## Updated by the Acquisition system when artwork moves between locations.
var current_location: String = ""

## Wall slot ID when [member ownership_state] is [constant OWNERSHIP_OWNED_DISPLAYED].
## Empty string when not hung. NOT cleared by [code]mark_artwork_sold()[/code].
var wall_slot_id: String = ""

## Price paid by the player at acquisition time. Null until the artwork is purchased.
var price_paid = null

## Current estimated market value. Initialized to [member asking_price] at load.
## Updated by the Economy system.
var market_value: int = 0

## Act number in which the player acquired this artwork. Null until acquired.
var acquired_in_act = null

## Whether the player has seen the curse revelation scene for this artwork.
var curse_revealed: bool = false

## Whether the curse has been triggered in any show.
var curse_triggered: bool = false

## Act number the first time this artwork was hung on a wall slot. 0 means never hung.
var hung_in_act: int = 0


# ── Discovery Gate Getters ────────────────────────────────────────────────────
# All Layer A and B fields have a corresponding gate getter. Each getter checks
# discovery_state before returning the value — returning null when access is
# insufficient. Gate rules per ADR-0005 and GDD:
#   UNKNOWN:            only get_artwork_id() returns a value
#   SCOUTED_REMOTE:     get_short_label() and get_artist_id() also return values
#   SCOUTED_IN_PERSON:  all Layer A + B getters return values
# Getters NEVER crash — null returns are safe by contract.

## Always returns the artwork's unique ID regardless of discovery state.
func get_artwork_id() -> String:
	return id


## Returns the artwork title, or [code]null[/code] if discovery is insufficient.
func get_title() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return title
	return null


## Returns the artist NPC ID, or [code]null[/code] if discovery is insufficient.
## Available from [constant DISCOVERY_SCOUTED_REMOTE] onwards.
func get_artist_id() -> Variant:
	if discovery_state == DISCOVERY_UNKNOWN:
		return null
	return artist_id


## Returns the short label, or [code]null[/code] if discovery is insufficient.
## Available from [constant DISCOVERY_SCOUTED_REMOTE] onwards.
func get_short_label() -> Variant:
	if discovery_state == DISCOVERY_UNKNOWN:
		return null
	return short_label


## Returns the art movement, or [code]null[/code] if discovery is insufficient.
func get_movement() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return movement
	return null


## Returns asking_price, or [code]null[/code] if discovery is insufficient.
func get_asking_price() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return asking_price
	return null


## Returns minimum_price, or [code]null[/code] if discovery is insufficient.
func get_minimum_price() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return minimum_price
	return null


## Returns dimensions, or [code]null[/code] if discovery is insufficient.
func get_dimensions() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return dimensions
	return null


## Returns origin_location_id, or [code]null[/code] if discovery is insufficient.
func get_origin_location_id() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return origin_location_id
	return null


## Returns visual_asset path, or [code]null[/code] if discovery is insufficient.
func get_visual_asset() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return visual_asset
	return null


## Returns inspect_description, or [code]null[/code] if discovery is insufficient.
func get_inspect_description() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return inspect_description
	return null


## Returns thematic_tags, or [code]null[/code] if discovery is insufficient.
func get_thematic_tags() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return thematic_tags
	return null


## Returns npc_reactions, or [code]null[/code] if discovery is insufficient.
func get_npc_reactions() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return npc_reactions
	return null


## Returns controversy_level, or [code]null[/code] if discovery is insufficient.
func get_controversy_level() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return controversy_level
	return null


## Returns commercial_appeal, or [code]null[/code] if discovery is insufficient.
func get_commercial_appeal() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return commercial_appeal
	return null


## Returns street_cred, or [code]null[/code] if discovery is insufficient.
func get_street_cred() -> Variant:
	if discovery_state == DISCOVERY_SCOUTED_IN_PERSON or discovery_state == DISCOVERY_ACQUIRED:
		return street_cred
	return null


# ── Layer C Helpers ───────────────────────────────────────────────────────────

## Apply the market value update formula: [code]clamp(market_value × multiplier, 10, asking_price × 10)[/code].
##
## This is the canonical market value mutation method. Formula: AC-ART-004.
##
## Usage example:
##   [codeblock]
##   item.update_market_value(1.2)  # 20% increase
##   [/codeblock]
func update_market_value(multiplier: float) -> void:
	market_value = clampi(roundi(market_value * multiplier), 10, roundi(asking_price * 10.0))
