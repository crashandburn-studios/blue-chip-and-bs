## CharacterDefinition — authored data container for a single named character.
##
## Populated from [code]assets/data/characters/[npc_id].json[/code] at game start
## by [NpcSystem]. All fields are immutable after catalog load except
## [member is_permanently_departed], which is the sole runtime-writable field
## and is set only by the [NpcSystem] save/load deserializer.
##
## [b]Layer A — Identity and Voice[/b]: identity, role, voice configuration.
## Read by Dialogue System, UI System, and all systems that reference characters.
##
## [b]Layer B — Authored Attributes[/b]: starting trust and consistency values.
## Read by Dialogue System to initialise [code]DialogueMemory[/code] on first encounter.
## Never read again after initialisation — the runtime value lives in DialogueMemory.
##
## [b]Layer C — Asset References[/b]: portrait and background path roots.
## Read by Dialogue System and UI System to load visual and audio assets.
##
## [b]Layer D — Availability[/b]: location windows and departure state.
## Read by [NpcSystem] availability evaluation (Rule 5 / NPC-1).
##
## [b]Layer E — Artist / Acquisition[/b]: artist flag.
## Read by Artwork System for reverse lookup.
##
## [b]Layer F — Outbound Contact Interface[/b]: Social Events authored predicates.
## All fields nullable until Social Events GDD is authored; no system reads them yet.
##
## [b]Layer G — Loft Reactions[/b]: passed to [code]WallArrangementManager[/code] on request.
## [NpcSystem] does not evaluate these; they are data-only from this system's perspective.
##
## [b]Layer H — Show Reactions[/b]: passed to [code]ShowOutcomeManager[/code] on request.
## [NpcSystem] does not evaluate these; they are data-only from this system's perspective.
##
## [b]extends RefCounted[/b]: required for EC-15 reference stability at act-boundary reload.
## When a catalog entry is swapped at an act boundary, in-flight callers hold an additional
## reference count; the old object is not freed until all callers release it.
##
## Spec: docs/architecture/adr-0004-npc-character-system.md
## GDD: design/gdd/npc-character.md
class_name CharacterDefinition
extends RefCounted


# ── Layer A — Identity and Voice ─────────────────────────────────────────────

## Canonical cross-system identifier. snake_case. Example: [code]"marco_ruiz"[/code].
## Matches the JSON filename stem. Unique across the entire catalog.
var npc_id: String = ""

## Name shown in dialogue speaker label and UI. 1–40 chars.
var display_name: String = ""

## Primary scene role. One of: [code]artist[/code], [code]dealer[/code],
## [code]collector[/code], [code]critic[/code], [code]connector[/code],
## [code]operator[/code], [code]aspirant[/code]. See GDD Rule 3.
var role: String = ""

## Secondary narrative-function tags. 0–N entries. See GDD Rule 3.3.
var tags: Array[String] = []

## Character's core want and behavioral expression. Required.
## Format: [code]"[want] | [behavioral expression]"[/code].
## Both sides of the pipe must be non-empty (load-time structural gate AC-NPC-027).
var angle: String = ""

## Tiered unavailability line rotation keyed by trust band.
## Required key: [code]"neutral"[/code] (Array[String], 3–5 entries each ≤120 chars).
## Optional keys: [code]"low"[/code] and [code]"warm"[/code].
## Bands must differ in register, not in information (GDD EC-2).
## Selection logic is owned by the Dialogue System.
var interstitial_lines: Dictionary = {}


# ── Layer B — Authored Attributes ────────────────────────────────────────────

## Starting trust value on first encounter. 0–100.
## Dialogue System Formula 1 initialises [code]DialogueMemory.trust_stored[/code] from this.
## Never consulted for trust after initialisation — runtime value lives in DialogueMemory.
var trust_baseline: int = 40

## Authored per character. 10–100.
## Dialogue System Formula 6: [code]trust_noise = (100 - npc_consistency) / 10[/code].
## High = predictable, sharp social memory. Low = mood-driven, noisy trust gates.
var npc_consistency: int = 70

## Character rhythm, not a clock. One of: [code]morning[/code], [code]afternoon[/code], [code]night[/code].
## Determines which background asset variant is loaded for this character's dialogue scene.
var background_time_of_day: String = "afternoon"


# ── Layer C — Asset References ────────────────────────────────────────────────

## Root path for portrait assets.
## System constructs: [code]{portrait_asset_root}_{state}.webp[/code]
## where state ∈ {[code]neutral[/code], [code]warm[/code], [code]cold[/code], [code]guarded[/code]}.
## All four states are required.
## Example: [code]"res://assets/art/characters/marco_ruiz/char_marco_ruiz_portrait"[/code]
var portrait_asset_root: String = ""

## Root path for dialogue background asset.
## System constructs: [code]{background_asset_root}_{time_of_day}.webp[/code]
## using [member background_time_of_day].
## Example: [code]"res://assets/art/characters/marco_ruiz/char_marco_ruiz_bg"[/code]
var background_asset_root: String = ""

## Named reference to the per-character ambient SFX palette. Nullable.
## Not a file path — a palette name the Audio System resolves to 2–4 loopable assets.
## Empty string is the null sentinel: [code]ambient_sfx_palette.is_empty()[/code] means no palette.
## Dialogue System must not error when this is empty.
var ambient_sfx_palette: String = ""


# ── Layer D — Availability ────────────────────────────────────────────────────

## Associated location for UI tooling. Not used in availability evaluation logic.
var home_location_id: String = ""

## Ordered list of presence windows. First matching window determines current location.
## Array[AvailabilityWindow] — untyped because AvailabilityWindow is a sibling class;
## typed-array resolution order at parse time is not guaranteed across files.
## All entries are [AvailabilityWindow] instances after catalog load.
var availability_windows: Array = []

## Whether this character has permanently left the game world.
## [b]Runtime-writable[/b] — only [method NpcSystem.set_permanently_departed] may write this.
## All other fields are immutable after catalog load. Default [code]false[/code].
var is_permanently_departed: bool = false


# ── Layer E — Artist / Acquisition ───────────────────────────────────────────

## [code]true[/code] if this character creates artworks.
## Convenience flag — the Artwork System catalog is authoritative for which artworks
## this character produced. Systems that need to distinguish artists use this bool,
## not role matching (GDD Rule 3.2).
var is_artist: bool = false


# ── Layer F — Outbound Contact Interface (nullable; Social Events System deferred) ──

## Authored condition under which this character would initiate contact.
## [code]null[/code] means this character never initiates. Type will be OutboundContactPredicate
## when Social Events GDD is authored. Stored as untyped Variant until then.
var outbound_trigger: Variant = null

## How outbound contact arrives. One of: [code]direct[/code] / [code]through_third_party[/code]
## / [code]missed_connection[/code], or empty string for null.
## Empty string is the null sentinel here (consistent with nullable string convention).
var contact_channel: String = ""

## Urgency of outreach when trigger conditions are met. 0–3.
## [b]Null means no priority[/b] — absent from JSON must parse as [code]null[/code], not [code]0[/code].
## [code]0[/code] is a valid explicit lowest priority. Use [code]json_dict.get("contact_priority", null)[/code].
var contact_priority: Variant = null


# ── Layer G — Loft Reactions ──────────────────────────────────────────────────

## Authored loft-visit reactions. Type Array[LoftReaction]; stored untyped until
## LoftReaction is defined by ADR-0007. NpcSystem does not evaluate these —
## data is passed to WallArrangementManager on request.
var loft_reactions: Array = []


# ── Layer H — Show Reactions ──────────────────────────────────────────────────

## Authored show-night featured and negotiation beats.
## Type Array[ShowReaction]; stored untyped until ShowReaction is defined by ADR-0008.
## NpcSystem does not evaluate these — data is passed to ShowOutcomeManager on request.
var show_reactions: Array = []

## Ambient barks for attending NPCs who did not receive a featured beat.
## Type Array[TrustBandBark]; stored untyped until TrustBandBark is defined by ADR-0008.
var trust_band_barks: Array = []

## [code]trust_stored[/code] below this value at show-start → [code]ACCEPTED_HOSTILE[/code]
## attendance mode, not [code]DECLINED[/code]. [code]0[/code] = disabled (character cannot reach hostile mode).
var decline_trust_threshold: int = 0
