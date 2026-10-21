# NPC / Character System

> **Status**: Approved
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-04
> **Implements Pillar**: Pillar 1 — Everyone Has an Angle / Pillar 3 — Comedy as Skin, Heart as Core

## Overview

The NPC / Character System is the game's character registry — the authoritative catalog of every named person in the world of *Blue Chip and Bullsh\*t*. It defines who exists, what kind of person they are, where they can be found, and what persistent non-dialogue state follows them through the playthrough. Every other system that refers to a named character — the Dialogue System negotiating with an artist, the Artwork System linking a piece to its maker, the Reputation System tracking whose opinion matters — does so by looking up a character record from this catalog.

The system owns the permanent, authored half of a character: identity, role in the scene, availability windows, authored starting attributes (baseline trust, consistency, portrait and background asset references), and the typed fields that downstream systems read without owning. It does not own the dynamic half — trust values, flags, and session results belong to the Dialogue System's `DialogueMemory`, which lives alongside this catalog but is managed separately. The split is intentional: character identity is design-time data; relationship state is runtime data accumulated through play.

For the player, this system is invisible as infrastructure and visible as everything. Every conversation with Marco, every artwork linked to its artist, every loft visit that changes tone when a specific character is in the room — these are the system working. The cast is the game. The character registry is what makes the cast coherent.

## Player Fantasy

**The system is invisible. The characters are everything.**

The scene existed before you walked into it. This is the foundational design fact behind the NPC / Character System — and it is the structural guarantee that makes the game's core fantasy possible. The player's fantasy is being the insider who sees it coming before anyone else. But that fantasy only has teeth if there is a *scene* that is genuinely moving on its own — a world whose people have their own Tuesdays, their own arguments at 2am, their own buyers they're talking to that you don't know about.

**The anchor moment**: It's Tuesday night. You stop by the diner on Avenue B. Marco's in the back booth, same as every Tuesday, arguing with a guy you've never seen about whether Schnabel sold out. Marco clocks you, doesn't wave, goes back to his argument. Later you find out the guy was a buyer from Zurich with forty grand to spend. You weren't invited. You weren't excluded either — you just weren't on Marco's radar tonight. That's the world working. The scene has its own weather, and you're *in* it, not above it.

**What the player should feel:**
- *When a character is unavailable*: the sense that they have a life that isn't about you. Not frustration — recognition.
- *When a character reacts to your choices*: that their reaction comes from who they already are, not from what you triggered. The character was already that person; your choice revealed it.
- *When a character changes across sessions*: earned intimacy. You know where the shift came from because you were there when it started.

**What the player should NOT feel:**
- That characters are quest-dispensers who activate when approached and go dormant when left.
- That trust values are the point. (They are not the point. They are the mechanism. The point is Marco.)
- That "building a relationship" is a task in a list.

**Negative space test**: If the character registry is designed poorly — if characters only exist when the player is with them, if every person in the scene is defined only by their relationship to the player — the "insider who sees it coming" fantasy collapses. Seeing it first means nothing if the scene isn't moving on its own. The character registry is the system that makes the scene real. Its quality is never visible to the player. Its failure always is.

---

**Design contract — Player Fantasy delivery**

This system (the character registry) is the foundation but does not deliver the full Player Fantasy alone. The table below maps each stated fantasy element to the system responsible for closing it. Gaps marked *Undesigned* are creative risk until the named GDD is authored.

| Fantasy element | System responsible | Status |
|---|---|---|
| Characters have their own locations on their own schedule | NPC/Character (availability windows) + Location/Navigation (scene rendering) | This GDD + Location/Nav GDD |
| Something is happening that isn't about you (the Zurich buyer) | Social Events System — ambient NPC-to-NPC social presence | **Undesigned** — Social Events GDD must specify |
| NPC-to-player contact (missed connections, word-through-a-third-party) | Social Events System | **Act 1: intentionally correct** — player always initiates as the unestablished outsider. Acts 2+: Social Events System specifies NPC-to-player contact conditions, channels, and triggers. This system provides the authored predicates (Layer F); Social Events owns the delivery mechanism. |
| Character unavailability feels like their life, not a gate | `interstitial_lines` rotation (this GDD) + Location/Navigation scene rendering | This GDD (rotation) + Location/Nav GDD (rendering) |
| Earned intimacy across acts | Dialogue System (trust accumulation) + NPC/Character (`interstitial_lines` rotation) | Dialogue GDD + this GDD |

**If no downstream system is designed to close a gap, that gap is a permanent creative limitation — not a deferred feature.** The Social Events GDD must specify whether and how NPC-to-NPC social behavior is represented. Until it does, the Zurich buyer does not exist in the game world.

**MVP experience scope**: Without the Social Events System designed and implemented, act 1 delivers character-availability infrastructure and trust-differentiated absence — not a living scene. The full insider fantasy ("something is happening that isn't about you") requires Social Events to specify how NPC activity becomes player-legible. This is not a defect in MVP; it is the honest scope boundary of a foundation-layer GDD.

## Detailed Design

### Core Rules

**1. Character Catalog**

1.1 Every named person in the game world exists as a `CharacterDefinition` in the character catalog — a hand-authored JSON collection loaded at game start. No character is procedurally generated. The catalog is loaded once at `_ready()` and is immutable for the duration of a playthrough.

1.2 The catalog is indexed by `npc_id` (String, snake_case). `npc_id` is the canonical cross-system identifier. Every system that refers to a named character uses this key. `npc_id` values must be unique across the entire catalog. Duplicate `npc_id` at load time: assert in debug, log and discard the second definition in release.

1.3 Content files are stored at `res://assets/data/characters/[npc_id].json`, matching the pattern established by the Dialogue System (session files) and Artwork System (artwork definitions).

---

**2. CharacterDefinition Schema**

Fields are grouped by function. All fields are permanent authored data — no field in the catalog changes at runtime except where Rule 7 (departure) explicitly permits.

**GDScript implementation**: `CharacterDefinition` must be declared as `class_name CharacterDefinition extends RefCounted` in its own `.gd` file. `extends RefCounted` is required for EC-15's reference-stability guarantee: when a catalog entry is replaced at an act boundary (Rule 7), GDScript's reference counting keeps the old object alive for any in-flight caller holding a reference. `extends Object` is not reference-counted and is unsafe for this pattern. `extends Resource` is also acceptable but is unconventional for a data class populated from JSON (not `.tres` files).

**Initialization order**: If `NpcSystem` is implemented as a Godot autoload, `SaveSystem` must be listed before `NpcSystem` in Project Settings → Autoloads, so that `SaveSystem.register_serializer()` can be called safely from `NpcSystem._ready()`. Alternatively, `NpcSystem` may be a scene node in the main game scene (not an autoload), which avoids the ordering dependency entirely and is the recommended approach.

**Layer A — Identity and Voice** *(read by all systems; authoring documentation fields are writer-facing only)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `npc_id` | String | Unique, snake_case | Canonical cross-system identifier. Example: `"marco_ruiz"` |
| `display_name` | String | 1–40 chars | Name shown in dialogue speaker label and UI |
| `role` | String (enum) | See Rule 3 | Primary scene role — one value per character |
| `tags` | String[] | 0–N entries | Secondary narrative function tags — see Rule 3 |
| `angle` | String | Required; format: `[want] \| [behavioral expression]` | Character's core want and the behavioral expression of that want, separated by a pipe (`\|`). The left side states the want; the right side states how that want shapes every scene the character is in. Example: `"Marco wants to be taken seriously without asking for it \| He deflects offers, makes indirect requests, disappears rather than admitting disappointment."` **This field is mandatory.** The load-time validator checks for the pipe separator and non-empty content on both sides (structural gate — not a substitute for editorial review per Rule 4.3). See AC-NPC-027. |
| `arc_spine` | String | Authoring doc; not read by systems | Designed arc trajectory — where this character is supposed to go across the full game. One to three sentences. For writer reference only. *(Production risk: arc coherence across acts has no structural tracking — no system detects drift. Arc integrity requires human editorial review at each content milestone.)* |
| `voice_notes` | String | Authoring doc; not read by systems | Speaking style, vocabulary, cadence. Three to five sentences. Prevents voice drift across writers and acts. |
| `interstitial_lines` | Object | Required | Tiered authored rotation of unavailability lines, keyed by trust band. Structure: `{ "neutral": String[], "low"?: String[], "warm"?: String[] }`. The `neutral` band is **required** (3–5 entries, each 1–120 chars); `low` and `warm` are optional. Shown when the player initiates dialogue but no session is unlocked (Dialogue System Rule 1.5). The Dialogue System selects the band based on `trust_stored` at display time: ≤30 → `low` if present, else `neutral`; 31–59 → `neutral`; ≥60 → `warm` if present, else `neutral`. Per-band rotation indices (cycling entries in authoring order within the selected band) are owned by the Dialogue System. Authors who don't need trust-differentiated lines may author only the `neutral` band. **Optional band guidance**: `low` and `warm` are worth authoring when the character's social register genuinely differs by relationship state — strongest candidates are characters with the `wildcard` tag, `anchor` role, or any character approaching or following a major arc shift. Characters whose absence reads flat regardless of trust need only `neutral`. Bands must differ in register, not in information: lines across bands must not reveal different facts about the character's whereabouts — only different tones of absence. Information-difference would expose the system. See EC-2. Writers: `neutral` band entries must read naturally on the 4th and 5th repeat — they are the most-seen entries. |
| `voice_texture` | String | Authoring doc; not read by systems | 1–3 sentences describing the sonic character of this NPC's presence — not voice-acting direction (the game has no voice acting). Audio director's brief for ambient palette design. Per-character trust SFX tuning is delegated to the Audio System GDD — `voice_texture` is a human-readable brief, not a system-readable parameter. Example: *"Interior. The sound of someone who does not raise his voice because he does not need to. The palette is warm but not welcoming."* |

**Layer B — Authored Attributes** *(read by Dialogue System to initialize runtime state)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `trust_baseline` | int | 0–100 | Starting trust value on first encounter. Dialogue System Formula 1 initializes `DialogueMemory.trust_stored` from this value. After initialization, this field is never consulted for trust again — the runtime value is owned by `DialogueMemory`. |
| `npc_consistency` | int | 10–100 | Authored per character. Read by Dialogue System Formula 6 to compute trust noise each session: `trust_noise = (100 - npc_consistency) / 10`. High = predictable, sharp social memory. Low = mood-driven, noisy trust gates. |
| `background_time_of_day` | String (enum) | `morning` / `afternoon` / `night` | Authored per character personality — the character's rhythm, not a clock. Marco is `night`. A Chelsea dealer is `afternoon`. This determines which background asset is loaded for this character's dialogue scene. Not a runtime state — this is who the character is. |

**Layer C — Asset References** *(read by Dialogue System and UI System)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `portrait_asset_root` | String | Asset path prefix | Root path for portrait assets. System constructs: `{portrait_asset_root}_{state}.webp` where state ∈ {`neutral`, `warm`, `cold`, `guarded`}. All four states are required. Example: `"res://assets/art/characters/marco_ruiz/char_marco_ruiz_portrait"` |
| `background_asset_root` | String | Asset path prefix | Root path for dialogue background asset. System constructs: `{background_asset_root}_{time_of_day}.webp` using `background_time_of_day` from Layer B. Example: `"res://assets/art/characters/marco_ruiz/char_marco_ruiz_bg"` |
| `ambient_sfx_palette` | String? | Named palette identifier or null | Named reference to the per-character ambient SFX set. Not a file path — a palette name the audio pipeline resolves to 2–4 loopable ambient audio assets (the sonic texture of being in this character's presence). Resolved by the Audio System at session load. **Nullable** — set to `null` for MVP characters without an assigned palette; the Dialogue System must not error on null. **Naming convention**: `snake_case`, max 40 chars, descriptive texture name (e.g., `back_booth_night`, `gallery_silence`, `avenue_c_exterior`). Avoid character-name prefixes — palettes may be shared across characters with similar sonic environments. This GDD owns the naming convention; the Audio System GDD owns the resolution mechanism. |

**Layer D — Availability** *(read by Location/Navigation System)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `home_location_id` | String | Must match a valid location_id | Informational metadata — the character's associated location for UI tooling. Not used in availability evaluation logic. |
| `availability_windows` | AvailabilityWindow[] | 1–N entries | Ordered list of presence windows. First matching window determines the character's current location. If no window matches, the character is unavailable. See Rule 5. |
| `is_permanently_departed` | bool | Default `false` | See Rule 7. |

**Layer E — Artist / Acquisition** *(read by Artwork System and Acquisition System)*

| Field | Type | Constraints | Description |
|---|---|---|---|
| `is_artist` | bool | — | `true` if this character creates artworks. If `true`, their `npc_id` should appear as `artist_id` on at least one `ArtworkItem`. Convenience field for reverse lookup — the Artwork System catalog is authoritative for which artworks this character produced. |

**Layer F — Outbound Contact Interface** *(deferred — read by Social Events System when designed; all fields optional, default `null`)*

Closes the Player Fantasy gap: "something is happening that isn't about you." These fields specify the conditions under which this character *would* seek out the player — without designing the contact mechanism here. The Social Events GDD owns the mechanism; this GDD owns the authored trigger predicates.

Until the Social Events GDD is authored, all Layer F fields are `null` for all characters and no outbound events fire. Authors should populate these fields as characters are designed — they define behavioral intent, not implemented behavior.

| Field | Type | Constraints | Description |
|---|---|---|---|
| `outbound_trigger` | OutboundContactPredicate? | Nullable | Authored condition under which this character would initiate contact. `null` means this character never initiates. See predicate structure below. |
| `contact_channel` | String (enum)? | `direct` / `through_third_party` / `missed_connection` / null | How contact arrives. `direct`: NPC approaches the player. `through_third_party`: a mutual contact passes word. `missed_connection`: the player hears about it after the fact. Null if `outbound_trigger` is null. **Provisional vocabulary**: these enum values reflect current design intent. The Social Events GDD may revise or expand this taxonomy when the contact mechanism is fully designed — authors populating this field are capturing behavioral intent, not committing to final implemented values. |
| `contact_priority` | int? | 0–3 or null | Urgency of this character's outreach when trigger conditions are met. 0 = lowest (background), 3 = highest (overrides normal scene flow). Used by Social Events System for scheduling. Null if `outbound_trigger` is null. **Parsing note**: absence of this field in JSON must be parsed as `null`, not `0`. Implementations must use `json_dict.get("contact_priority", null)` — `0` is a valid explicit priority (lowest), not a sentinel for "no priority." |

**`OutboundContactPredicate` structure** (same evaluation logic as `AvailabilityWindow`, minus `location_id`):

```
OutboundContactPredicate {
    act_min:          int     // inclusive lower bound of act range when contact is possible
    act_max:          int     // inclusive upper bound
    required_flag:    String? // world_state flag that must be SET; null = no requirement
    blocked_by_flag:  String? // world_state flag that suppresses outreach; null = no suppression
    min_trust:        int?    // minimum trust_stored required to trigger; null = no threshold
}
```

Evaluation: a character's outbound trigger is active if the current act is in range, `required_flag` is satisfied, `blocked_by_flag` is clear, and `trust_stored ≥ min_trust` (if specified). All conditions are AND-joined. Missing flags are treated as `false`.

**Layer G — Loft Reactions** *(read by Loft / Wall Arrangement System; cross-GDD addition X-LW-1, 2026-05-10)*

`loft_reactions: Array[LoftReaction]` — authored reactions this character may fire during an informal loft visit. Evaluated against the `WallSnapshot` taken at NPC arrival. Empty array means no authored loft reactions for this character.

`LoftReaction` and `LoftReactionCondition` type definitions are owned by the Loft/Wall Arrangement GDD (Schema LW-S2: `design/gdd/loft-wall.md`). This field is data-only from the NPC System's perspective — it is loaded from the character's authored JSON and passed to `WallArrangementManager` on request; the NPC System does not evaluate or fire reactions itself.

| Field | Type | Constraints | Description |
|---|---|---|---|
| `loft_reactions` | `Array[LoftReaction]` | Default: `[]` | Authored loft visit reactions. See Loft/Wall Arrangement GDD Schema LW-S2 for `LoftReaction` and `LoftReactionCondition` field definitions. |

*Note: This field was previously documented in earlier design sessions as `wall_reactions[]`. The rename to `loft_reactions[]` reflects the expanded placement model (wall, floor, and ceiling placement types). Content authored under the old name must be migrated on first authoring use.*

---

**Layer H — Show Reactions** *(read by Show Outcome System; cross-GDD addition X-SO-1, 2026-05-21)*

`show_reactions: Array[ShowReaction]` — authored featured beats, negotiation beats, and crasher encounter reactions for this character during a show. Evaluated by the Show Outcome System at show-start and beat-selection time. Empty array means no authored show reactions for this character.

`trust_band_barks: Array[TrustBandBark]` — authored ambient barks for attending NPCs who did not receive a `ShowReaction` featured beat. Evaluated by the Show Outcome System for all attending NPCs not selected for featured beats.

`decline_trust_threshold: int` — if `trust_stored` falls below this value between invite and show-start, the NPC attends in `ACCEPTED_HOSTILE` mode rather than `DECLINED`. Authors must set this for any character who can reach `ACCEPTED_HOSTILE` state. Set to `0` (disabled) for characters who cannot be invited to shows or who are not authored to carry unresolved tension into a show. The `show.left_hostile.[npc_id]` world_state flag is written by Show Outcome when an `ACCEPTED_HOSTILE` encounter resolves as Unresolved — this flag is available for authored dialogue branches in subsequent acts.

`ShowReaction`, `ShowReactionCondition`, and `TrustBandBark` type definitions are owned by the Show Outcome GDD (Schemas SO-S3, SO-S4, SO-S6: `design/gdd/show-outcome.md`). This field is data-only from the NPC System's perspective — it is loaded from the character's authored resource and passed to `ShowOutcomeManager` on request; the NPC System does not evaluate or fire reactions itself.

| Field | Type | Constraints | Description |
|---|---|---|---|
| `show_reactions` | `Array[ShowReaction]` | Default: `[]` | Authored show-night reactions. See Show Outcome GDD Schema SO-S3 for `ShowReaction` and SO-S4 for `ShowReactionCondition` field definitions. |
| `trust_band_barks` | `Array[TrustBandBark]` | Default: `[]` | Ambient barks for non-featured-beat attendees. Minimum 9 per NPC (3 trust bands × 3 reaction qualities); at least 3 must be wall-specific. See Show Outcome GDD Schema SO-S6. |
| `decline_trust_threshold` | `int` | Default: `0` (disabled) | `trust_stored` below this value at show-start → `ACCEPTED_HOSTILE` attendance mode, not `DECLINED`. Set for any NPC who can receive trust betrayal between invite and show. |

---

**3. Role Taxonomy**

3.1 Every character has exactly one `role` and zero or more `tags`.

**Primary Role values:**

| Role | Description | Typical `trust_baseline` |
|---|---|---|
| `artist` | Creates art; primary target of the acquisition loop | 30–55 |
| `dealer` | Brokers art and artist introductions; commercially motivated | 35–60 |
| `collector` | Has money; buys art; opinionated; may approach after shows | 40–65 |
| `critic` | Shapes critical reception; attends shows; writes reviews | 30–50 |
| `connector` | Knows everyone; trades in introductions; no single agenda | 45–70 |
| `operator` | Legally or socially marginal; has access to things the legit scene doesn't (loan sharks, fixers, people who run things) | 25–50 |
| `aspirant` | Scene-adjacent but not yet established — circling the scene, credible enough to attend events, not trusted or settled enough to be a reliable actor in it. Their arc may involve breaking in, being used and discarded, or discovering the scene was not what they wanted. | 30–40 |

3.2 `role` is metadata for authoring clarity and future content routing. It does not gate any system function directly. Systems that need to distinguish artists use the `is_artist` bool, not role matching.

3.3 **Secondary tags** describe narrative function — how this character relates to the player's story. Tags may overlap across roles; a character's role expresses what they are in the world, their tags express what they are in the story.

| Tag | Meaning |
|---|---|
| `networker` | Key source of scene introductions and social information |
| `gatekeeper` | Controls access to something the player needs |
| `pressure` | Applies debt, social, or legal pressure — creates constraint |
| `wildcard` | Unpredictable; mood-driven; trust noise is the point |
| `mentor` | Higher standing; their opinion shapes the player's reputation credibility |
| `rival` | Competing for the same artworks, artists, or social standing |
| `anchor` | The player's personal anchor; higher baseline, more forgiving |

3.4 A character may have multiple tags without conflict. A character with no tags is valid — tags are optional descriptors, not requirements.

3.5 **Aspirant vs. scene member**: `aspirant` is the only role that does not presuppose scene membership. An aspirant character is known to scene insiders as someone trying to get in — present at events, not fully trusted, social capital still unverified. Their lower `trust_baseline` band (30–40) reflects the friction of unverified reputation. An aspirant may transition to another primary role at an act boundary via act variant file (Rule 7.1) when their arc resolves — this is the most common use of act-boundary role changes.

**`low` band authoring restriction**: Aspirant characters must not author a `low` interstitial band. The `low` band is designed for relationships that have gone cold; an aspirant's `trust_baseline` floor (30–40) means first-encounter `trust_stored` will not fall below the `neutral` band threshold (31–59), but an aspirant's unavailability on first encounter must read "not yet in" rather than "no longer welcome." Leave the `low` band absent for all aspirant characters. This is an authoring discipline constraint, not a system-validated rule — the load-time normalizer does not check role-based band restrictions.

---

**4. The `angle` Field**

4.1 Every character in the catalog must have a completed `angle` field before that character can be implemented. This is a two-tier quality gate:

1. **Structural gate (automated)**: the field must be present, non-empty, follow the `[want] | [behavioral expression]` format with both components non-empty, and contain exactly one `|` separator. Checked at catalog load time (see AC-NPC-027). CI-checkable.
2. **Editorial gate (human)**: the completed angle passes the generative test in Rule 4.3, and the character's `angle_test_scenes` authoring field (see below) contains at least two unpopulated-until-playtesting scene predictions. **Milestone trigger**: this review must occur before the character's first dialogue session is authored — not at a vague "content milestone." The structural gate is a minimum — it cannot pass a bad angle.

Both gates must pass before a character is implementation-ready.

**`angle_test_scenes` authoring field** (authoring doc only — not system-read): Two to three bullet points describing specific unwritten scenes the angle *predicts* — scenes that would emerge naturally if the angle is real. If the `angle_test_scenes` field cannot be populated, the angle is post-hoc documentation and fails the editorial gate. At playtesting, check whether these predicted scenes manifested in actual content; if not, the angle may need revision before Act 2 authoring.

Example (Marco):
- *He hears you're showing an artist he introduced you to. He doesn't come to the opening, sends someone else instead.*
- *He asks you for a favor using language that buries the ask — you have to decide whether to surface it or let him save face.*
- *He gives a stranger a better deal than you because you were present and he couldn't be seen giving you preferential treatment.*

This field is not validated at load time and is not checked by CI. It is the human reviewer's primary tool. For a solo developer, populate this field immediately after writing the angle — before you know whether the scenes actually work. Review the field's accuracy at the end of each act's content authoring.

4.2 An `angle` has two required components:
- The want: what this character needs, even if they'd never admit it
- The behavioral expression: how that want shapes every scene they're in, including scenes the writer hasn't yet written

4.3 **Authoring test for a completed angle**: *could this angle produce a scene I haven't written yet?* If yes, the angle is real. If it only describes scenes that have already been authored, it is post-hoc documentation — rewrite it.

4.4 Examples:
- Incomplete: *"Marco wants his art to be taken seriously."* — Generic. Every artist wants this. It produces no scene the writer doesn't already know.
- Complete: *"Marco wants to be taken seriously without asking for it. He will never say what he needs. He would rather starve than appear to need a curator."* — This produces scenes: he deflects direct offers, he makes indirect requests that require reading between the lines, he disappears rather than admitting you disappointed him.

---

**5. Availability — When and Where a Character Can Be Found**

5.1 Character availability is authored as a list of `AvailabilityWindow` entries. The NPC System owns the authored *specification*. The Location/Navigation System evaluates it at runtime against the current act and world state — the NPC System does not read act progression or world state directly.

5.2 `AvailabilityWindow` structure:

```
AvailabilityWindow {
    location_id:          String      // where the character is findable in this window
    act_min:              int         // inclusive lower bound of act range (minimum 1)
    act_max:              int?        // inclusive upper bound; null = no upper bound (character available indefinitely)
    required_flag_event:  StringName? // event segment of flag that must be SET; null = no requirement
    required_flag_entity: StringName? // entity qualifier for required_flag_event; null = no entity
    blocked_by_flag_event:  StringName? // event segment of flag that, if SET, suppresses this window; null = no suppression
    blocked_by_flag_entity: StringName? // entity qualifier for blocked_by_flag_event; null = no entity
}
```

5.3 A window matches if: (a) the current act is within `[act_min, act_max]`, (b) `required_flag_event` is null or the flag is set per `SceneActManager.has_flag(required_flag_event, required_flag_entity)`, and (c) `blocked_by_flag_event` is null or `has_flag(blocked_by_flag_event, blocked_by_flag_entity)` returns false. All three conditions are AND-joined.

5.4 The NPC System evaluates windows in authoring order. The first matching window determines the character's current `location_id`. No tiebreaker — authoring order is the priority order.

5.5 If no window matches, the character is unavailable. This is a valid authored state, not an error. An unavailable character has no location; the player receives the next entry from the character's `interstitial_lines` rotation if they attempt to initiate dialogue.

5.6 `home_location_id` is informational metadata — used by authoring tools and UI as a default. It is not used by the availability evaluation. A character's home location is where they are most often, but the evaluation uses `availability_windows` exclusively.

5.7 The NPC System query: `get_character_location(npc_id: StringName, current_act: int) -> StringName?` — returns the matching `location_id` or `null`. The function calls `SceneActManager.has_flag()` internally rather than accepting a `world_state` dictionary parameter — the Scene/Act System is the single read path for all flag state.

**Example `availability_windows` entry (JSON):**
```json
{
  "location_id": "chelsea_gallery",
  "act_min": 3,
  "act_max": 3,
  "required_flag_event": "story.act3_started",
  "required_flag_entity": null,
  "blocked_by_flag_event": null,
  "blocked_by_flag_entity": null
}
```

---

**6. Artwork Acquisition Gate**

6.1 The Artwork System defines `artist_relationship_gate` on `ArtworkItem` as an object: `{npc_id, min_trust?, required_flag?}`. Both `min_trust` and `required_flag` are optional; if both are present, both conditions must be satisfied (AND-joined).

6.2 When the Acquisition System evaluates a gate, it:
- Reads `min_trust` from the artwork's gate specification (if present) and compares against `trust_stored` from `DialogueMemory` for the specified `npc_id` — not `trust_effective`. Acquisition is a high-stakes infrequent event and must reflect the actual accumulated relationship, not a noise-band fluctuation.
- Reads `required_flag` (if present) and checks `DialogueMemory` flags for the specified `npc_id`.
- Returns: gate satisfied if all present conditions pass.

6.3 When an `ArtworkItem` has `artist_relationship_gate: null`, there is no gate — acquisition is gated on discovery state only (per Artwork System rules).

6.4 When a character has `is_permanently_departed = true`, the acquisition gate is **conditionally bypassed**:
- If `gate == null` or `gate.min_trust == null`: the gate is fully satisfied — no trust threshold existed, so departure changes nothing.
- If `gate.min_trust` is specified: the gate is satisfied only if `trust_stored(npc_id) >= gate.min_trust` at evaluation time. A player who never reached the trust threshold before the character departed cannot acquire trust-gated artworks post-departure — the relationship required for that artwork was never built.
- `required_flag` conditions are unconditionally bypassed on departure: the dialogue paths that would set those flags are no longer accessible once a character has left the narrative.

The Acquisition System calls `is_character_departed(npc_id)` before gate evaluation and applies this conditional logic. See NPC-3 formula.

**Design rationale (Pillar 4 — Flow Over Friction + relationship investment):** Two concerns are balanced here. First, an artist's work must not become permanently inaccessible due to unavoidable narrative departures — a player who invested in a relationship should not be punished by the story closing around them. Second, the acquisition gate's purpose is to pace relationship investment; unconditionally bypassing it on departure would reward a deliberate non-engagement strategy (ignore artists until they depart, acquire freely) that inverts the core loop. The conditional bypass resolves both: players who built the relationship retain access; players who did not invest do not receive a windfall from the departure.

---

**7. Permanent Departure**

7.1 A character who leaves the narrative permanently is marked by setting `is_permanently_departed: true` in their character definition. This field is authored in act-specific definition variant files using the following convention (OQ-1 resolved):

**Act variant file convention**: Act-specific overrides are stored as `res://assets/data/characters/[npc_id]_act[N].json`. The base definition is `res://assets/data/characters/[npc_id].json` (always present; reflects the character's act 1 state). At act transition N, the Scene/Act System attempts to load `res://assets/data/characters/[npc_id]_act[N].json` — if found, it is merged onto the base definition (variant fields overwrite base fields; unspecified fields retain base values) and the merged result replaces the catalog entry. If not found, the base definition is retained (see EC-21). A departure variant therefore only needs to specify `is_permanently_departed: true` and a new `interstitial_lines` array — all other fields inherit from the base.

**Merge algorithm — shallow only, no recursive descent**:
```
for key in variant.keys():
    base[key] = variant[key]   # full replacement at the top-level key; no recursive merge into nested objects
```
`interstitial_lines` is a top-level key. When a variant specifies `"interstitial_lines": { "neutral": ["Departure line."] }`, the entire `interstitial_lines` object from the base is replaced — the base's `warm` or `low` bands are not preserved. This is correct and intentional: departed characters must not show warm-register lines authored for the pre-departure relationship. A standard deep-merge utility (which recurses into nested objects by default) will produce the wrong result — implement the merge as the shallow key-replacement above.

Only one variant file per character per act is permitted. The base file is never modified at runtime.

**Departure revision tracking (authoring-doc only)**: To prevent untracked second-pass content, departure variant files should include a `pending_departure_revision_acts` field — an array of act numbers at which a revised `interstitial_lines.neutral` is planned. This field is not read by the NPC System at runtime; it is authoring documentation only. Example: `"pending_departure_revision_acts": [4, 5]` signals that acts 4 and 5 each need a revised departure line array authored. A tooling validator may surface characters whose `pending_departure_revision_acts` contains the current act but whose variant file for that act has not been authored. Without this field, planned departure arc revisions have no structural anchor and are at high risk of shipping incomplete on an indie timeline.

7.2 The Scene/Act System is responsible for triggering the character catalog reload at act boundaries. Departure is primarily authored via act variant files — the permanent record is updated by swapping the authored definition, not by mid-gameplay mutation. **Exception for save/load restore**: the NPC System exposes one runtime write API, `set_permanently_departed(npc_id: StringName) -> void`, used exclusively by the save/load deserializer to apply saved `is_permanently_departed: true` overrides after act variant files have loaded. No gameplay code calls this method.

7.3 When `is_permanently_departed = true`: the character is removed from all location queries, all `availability_windows` evaluate to no-match, and the next entry from the departed variant's `interstitial_lines` is shown if the player attempts to initiate dialogue. The `interstitial_lines` for a departed character must not contain generic system messages — each entry must be an authored narrative line that contextualizes the absence. Write multiple lines: departure lines will be seen repeatedly.

**Departure arc escalation**: A departed character's narrative absence can deepen across acts. At each subsequent act boundary, a new variant file may provide a revised `interstitial_lines.neutral` array reflecting the passage of time — the character's absence reading differently at act 5 than at act 3. Use this deliberately: the first departure variant captures the rawness of the absence; later variants may be more resolved, more distant, or more haunted depending on the character's arc. The rotation index reset (Rule 7.5) ensures the first entry of each new variant is always encountered first — author the most time-appropriate line as index 0 in each variant. **Production note**: planning revised departure lines for each subsequent act requires a second creative pass at later-act authoring time, not only when the first departure variant is written. When authoring a departure variant, note in the character's content outline which later acts need a revised `interstitial_lines.neutral` — do not leave it as an undocumented follow-up.

7.4 Save/Load implication: `is_permanently_departed` is a runtime-divergent field — it must be serialized. The `npc_state` serializer payload includes `is_permanently_departed: true` for any NPC where the runtime value is `true`. On load: authored `CharacterDefinition` objects are restored from JSON first (including act variants for the current act), then the `npc_state` deserializer applies saved overrides. The saved value is authoritative over the authored default for all runtime-divergent fields. For NPCs where `is_permanently_departed` is `false` at runtime, no entry appears in the `npc_state` payload (omit-if-default pattern — keeps the save file minimal). Authored fields (`trust_baseline`, `npc_consistency`, `interstitial_lines`, etc.) are never included in the serializer payload — they are always re-read from JSON.

7.5 **Rotation index reset on definition reload**: When the Scene/Act System triggers a character definition reload at any act boundary (including departure), the Dialogue System must reset the rotation index for all present `interstitial_lines` bands (`low`, `neutral`, `warm`) to 0 for that `npc_id`. The reloaded variant may have different band arrays or band counts than the prior definition — carrying old indices forward risks out-of-bounds access or an unintended entry appearing first. After the reset, each band's entry at index 0 is the next line shown for that band. Writers must author departure `neutral[0]` as the line most likely to be the player's first encounter with the character's absence.

7.6 **Reload notification signal**: When the NPC System completes a catalog entry swap for a character at an act boundary, it emits the Godot signal `character_definition_reloaded(npc_id: String)` once per character whose entry was replaced. The Dialogue System subscribes to this signal at scene load and uses it to trigger the Rule 7.5 index reset. The signal is emitted after the new definition object is in the catalog — the Dialogue System may call `get_character(npc_id)` immediately on receipt and receive the updated definition.

| Signal | Signature | Emitted When | Connected By |
|---|---|---|---|
| `character_definition_reloaded` | `(npc_id: String)` | A character catalog entry is replaced at act-boundary reload | Dialogue System (to reset rotation index per Rule 7.5) |

**Subscriber discovery**: Since `NpcSystem` is recommended as a scene node rather than an autoload (see Initialization order note in Rule 2), the Dialogue System cannot connect to this signal via a static singleton reference. The connection mechanism — node group lookup, signal bus, or direct node path — must be specified in the Dialogue System GDD. Recommended approach: `NpcSystem` adds itself to a well-known group (e.g., `"npc_system"`) at `_ready()`, and the Dialogue System connects via deferred group lookup:

```gdscript
func _ready() -> void:
    await get_tree().process_frame   # required — ensures NpcSystem._ready() has run
    var systems := get_tree().get_nodes_in_group("npc_system")
    assert(systems.size() > 0, "NpcSystem not found — check scene tree order")
    systems[0].character_definition_reloaded.connect(_on_character_definition_reloaded)
```

**The `await get_tree().process_frame` is mandatory.** In Godot 4, `_ready()` fires bottom-up in scene-tree order. If the Dialogue System's `_ready()` executes before `NpcSystem._ready()`, the group is empty and `[0]` throws "Array index 0 out of bounds" — a hard crash. The one-frame defer is safe because `character_definition_reloaded` is only emitted at act boundaries, never at scene start. The Dialogue System GDD must specify this pattern explicitly. Until it does, this is an open integration point requiring the deferred connection approach above.

---

**8. Read API**

All functions are read-only. No system may write to a CharacterDefinition field except through the act-transition reload mechanism (Rule 7). Functions return `null` or empty array for unresolved queries; they do not throw.

| Function | Signature | Returns | Used By |
|---|---|---|---|
| `get_character(npc_id)` | `String → CharacterDefinition?` | Full definition, or `null` if not found | Dialogue System, Artwork System, all callers |
| `get_character_location(npc_id, act)` | `StringName, int → StringName?` | Matching `location_id` or `null` | Location/Navigation |
| `get_characters_at_location(location_id, act)` | `StringName, int → Array[StringName]` | List of `npc_id` values present at this location | Location/Navigation |
| `is_valid_npc_id(npc_id)` | `String → bool` | `true` if `npc_id` exists in catalog | Artwork System (validating `artist_id` references) |
| `is_character_departed(npc_id)` | `String → bool` | `true` if `is_permanently_departed = true` | Acquisition System (gate evaluation) |
| `get_characters_by_role(role)` | `String → Array[CharacterDefinition]` | All **non-departed** characters with matching primary role | Future: Social Events, Rival Curator systems |

**Read-only property:**

| Property | Type | Contract | Used By |
|---|---|---|---|
| `catalog_reload_count` | `int` (read-only) | Initialized to `0`; incremented by `1` each time any catalog entry is replaced via act-boundary reload. Never decremented. Callers may read but must not write. | AC-NPC-016 (test verification of reload occurrence) |

**GDScript types note**: Return types use GDScript 4 typed-array syntax (`Array[String]`, `Array[CharacterDefinition]`). `CharacterDefinition` must be declared as `class_name CharacterDefinition extends RefCounted` in its own `.gd` file for typed arrays to resolve. `String?` and `CharacterDefinition?` in this table are **documentation shorthand only** — `?` is not valid GDScript 4 syntax and will produce a parse error if used literally in a function signature. In implementation, write the return type without `?` (e.g., `-> CharacterDefinition`, `-> String`) and add a `## returns null if not found` doc comment. GDScript 4 allows returning `null` from typed-class functions; callers **must** null-check before use. For stricter typing, use `-> Variant` as the return type for any function that may return `null` alongside a typed value. Implementation note: `catalog_reload_count` should be implemented as a GDScript 4 getter property with a private backing variable to enforce the read-only contract — see R12 in the review log.

**`get_characters_by_role()` departure filtering**: This function excludes characters where `is_permanently_departed = true`. Implementation: iterate `catalog.values()`, filter by `character.role == role AND NOT character.is_permanently_departed`, collect into `Array[CharacterDefinition]` and return. Departed characters must not propagate into Social Events, Rival Curator, or any system using role-based queries. (See also AC-NPC-015.)

---

**9. What This System Does NOT Own**

| State | Owned By | Why Not Here |
|---|---|---|
| `trust_stored` (current trust value) | Dialogue System / DialogueMemory | Accumulated through player choices — runtime |
| `trust_effective` (noisy session value) | Dialogue System (computed per session) | Ephemeral; uses `npc_consistency` from here but lives there |
| Per-NPC flags `{flag_id: bool}` | Dialogue System / DialogueMemory | Set by dialogue choices — runtime |
| Session results | Dialogue System / DialogueMemory | Dialogue history — runtime |
| `world_state` (shared flag dictionary) | Scene/Act System | Cross-NPC, cross-system — not character-specific |
| Portrait rendering state | Dialogue System state machine | Portrait state is evaluated by dialogue logic, not character data |
| Character's physical position in a scene | Location/Navigation System | Runtime presence management |
| Reputation contribution weight | Reputation System | How each character's opinion affects the hidden score; authored in `assets/data/reputation/npc_weights.json`, not on `CharacterDefinition` *(confirmed 2026-10-22)* |

Save contract: `SaveSystem.register_serializer("npc_state", serialize, deserialize)` is called at `_ready()`. The serializer payload contains only runtime-divergent fields — specifically `is_permanently_departed: true` for any NPC where this has been set. NPCs where all runtime fields match authored defaults are omitted from the payload. On deserialize, saved values override the corresponding fields on the already-loaded `CharacterDefinition` objects via `set_permanently_departed(npc_id)`. Authored fields are never written to or read from the save file.

---

### States and Transitions

The NPC System does not maintain a per-character state machine. Character availability is a derived state computed on demand from the authored `availability_windows` spec and the caller-provided runtime context.

**Derived availability states** (returned by `get_character_location()`):

| State | Condition | Behaviorally |
|---|---|---|
| `AVAILABLE` | At least one window matches current act + world state | Character is findable at the returned location_id |
| `UNAVAILABLE` | No window matches | Character is not findable; next entry from the matching `interstitial_lines` trust band is shown on dialogue attempt (Dialogue System selects band based on current `trust_stored`) |
| `DEPARTED` | `is_permanently_departed = true` | Character is gone; next entry from departed variant's `interstitial_lines` is shown; artwork gates evaluate per NPC-3 conditional bypass (Rule 6.4) — `required_flag` is unconditionally bypassed; `min_trust` is bypassed only if `trust_stored(npc_id) >= gate.min_trust` at evaluation time |

State transitions are triggered by:
- `AVAILABLE → UNAVAILABLE`: act advances out of all windows, or a `blocked_by_flag` becomes set, or a `required_flag` is cleared (note: flags are never cleared per Dialogue System Rule 4.2 — this case is theoretical)
- `UNAVAILABLE → AVAILABLE`: a `required_flag` becomes set, or a `blocked_by_flag` condition no longer applies
- `* → DEPARTED`: act transition loads a definition variant with `is_permanently_departed: true` (authored, irreversible)

There is no `DEPARTED → *` transition. Departure is terminal.

---

### Interactions with Other Systems

| System | Direction | Interface |
|---|---|---|
| **Dialogue System** | Reads NPC/Character | At session start: reads `trust_baseline`, `npc_consistency`, `interstitial_lines` (tiered band object), portrait/background asset paths via `get_character(npc_id)`. Initializes `trust_stored` in DialogueMemory from `trust_baseline` on first encounter only. Owns the per-band rotation indices; selects active band based on `trust_stored` at display time. |
| **Artwork System** | Reads NPC/Character | Validates `artist_id` references via `is_valid_npc_id()`. Reads `is_artist` as a convenience check. The artwork's `npc_reactions[].npc_id` values are references to this catalog; their validity is the artwork authors' responsibility. |
| **Acquisition System** | Reads NPC/Character | Calls `is_character_departed(npc_id)` to evaluate departed-artist gate bypass. Reads `trust_stored` from DialogueMemory (not NPC System) for threshold evaluation. |
| **Location/Navigation** | Reads NPC/Character | Calls `get_characters_at_location(location_id, act)` to determine which characters are present. Calls `get_character_location(npc_id, act)` for point lookup. Flag evaluation is internal — NPC System calls `SceneActManager.has_flag()` per Rule 5.7; no world_state is passed by the caller. |
| **Reputation System** | Reads NPC/Character | Calls `is_valid_npc_id(npc_id)` to validate the ids in its own weights file. Weights and the choice of which characters count are owned by the Reputation System; trust values are read from `DialogueMemory`, not from this system *(revised 2026-10-22 — see `reputation-system.md`)*. |
| **Show Outcome System** | Reads NPC/Character | Uses `npc_id` references from `ArtworkItem.npc_reactions[]` to resolve character records and evaluate stance contributions at show time (provisional — Show Outcome GDD undesigned). |
| **Social Events System** | Reads NPC/Character | Calls `get_characters_by_role(role)` and location queries to determine who attends a given event (provisional — Social Events GDD undesigned). |
| **Save/Load System** | Registers serializer | `register_serializer("npc_state", serialize, deserialize)` at `_ready()`. Payload contains `is_permanently_departed: true` for any NPC where this field is set at runtime. Authored `CharacterDefinition` fields are not saved. Deserializer calls `set_permanently_departed(npc_id)` to restore runtime-divergent departure state after JSON load. |
| **Scene/Act System** | Triggers reload | Triggers character definition reload at act transitions via `act_boundary_entered`. NPC System calls `SceneActManager.has_flag()` internally for all flag evaluations — no world_state dict is passed at the call site (Rule 5.7). |

## Formulas

### NPC-1 — Availability Window Match

Determines whether a single `AvailabilityWindow` applies given the current game state.

```
window_match(W, current_act, world_state) =
    act_in_range(W, current_act)
    AND required_flag_satisfied(W, world_state)
    AND blocked_flag_clear(W, world_state)

where:
    act_in_range             = (current_act >= W.act_min) AND (W.act_max == null OR current_act <= W.act_max)
    required_flag_satisfied  = (W.required_flag_event == null)
                               OR SceneActManager.has_flag(W.required_flag_event, W.required_flag_entity ?? &"")
    blocked_flag_clear       = (W.blocked_by_flag_event == null)
                               OR NOT SceneActManager.has_flag(W.blocked_by_flag_event, W.blocked_by_flag_entity ?? &"")
```

**Returns**: `bool` — `true` if the window applies.

**Notes:**
- Missing flags in `world_state` are treated as `false` (not set).
- All three conditions are AND-joined — a window that partially matches is a non-match.
- **Act indexing**: Acts are 1-indexed. `act_min` must be ≥ 1 (enforced at load time). `current_act = 0` is not a valid game state. `act_max: null` means the window has no upper bound — the character is available from `act_min` through the end of the game. `act_max` (when not null) should not exceed the total act count — this cannot be enforced at catalog load time without a defined constant, but is a required authoring convention (see Tuning Knobs). Prefer `act_max: null` over large sentinel values (e.g., `999`) to express "available indefinitely."

---

### NPC-2 — Character Location Resolution

Determines which location a character is at, given their ordered availability window list and the current game state.

```
resolve_location(character, current_act, world_state) =
    if character.is_permanently_departed: return null
    for W in character.availability_windows (authoring order):
        if window_match(W, current_act, world_state): return W.location_id
    return null
```

**Inputs:**
- `character` — the full `CharacterDefinition` (not just `npc_id`; the caller holds the definition)
- `current_act` — 1-indexed integer, ≥ 1
- `world_state` — Dictionary of `{flag_id: bool}`; null treated as empty dict (see EC-11)

**Returns**: `String?` — the `location_id` of the first matching window, or `null` if no window matches or the character is departed.

**Notes:**
- Authoring order is priority order. The first matching window wins; remaining windows are not evaluated.
- If `character.is_permanently_departed = true`, all windows are bypassed and `null` is returned immediately.
- A `null` return means the character is unavailable. This is a valid authored state, not an error.

---

### NPC-3 — Acquisition Gate Evaluation

Determines whether an `artist_relationship_gate` on an `ArtworkItem` is satisfied for a given NPC.

```
gate_satisfied(gate, artwork_id) =
    // PRECONDITION: gate is non-null — callers must not invoke this function when gate is null (Rule 6.3)
    npc_id = gate.npc_id
    if is_character_departed(npc_id):
        if gate.min_trust == null: return true
        return trust_stored(npc_id) >= gate.min_trust   // conditional bypass — see Rule 6.4
    trust_ok  = (gate.min_trust == null) OR (trust_stored(npc_id) >= gate.min_trust)
    flag_ok   = (gate.required_flag == null) OR (npc_flags(npc_id)[gate.required_flag] == true)
    return trust_ok AND flag_ok
```

**Returns**: `bool` — `true` if the gate is cleared and acquisition may proceed.

**Inputs:**
- `gate` — the `artist_relationship_gate` object from `ArtworkItem` (non-null — see PRECONDITION above; Acquisition System must null-check per Rule 6.3 before invoking)
- `artwork_id` — the calling artwork's ID, used only for error logging
- `trust_stored(npc_id)` — the accumulated trust value from `DialogueMemory` (not `trust_effective`)
- `npc_flags(npc_id)` — the flag dictionary from `DialogueMemory` for this character
- `is_character_departed(npc_id)` — from the NPC System Read API

**Notes:**
- `npc_id` is extracted from `gate.npc_id` internally — it is not a separate parameter. The Acquisition System passes only `gate` and `artwork_id`.
- The gate uses `trust_stored`, not `trust_effective`. Acquisition is a permanent relationship threshold; it must reflect the actual accumulated relationship, not a noise-band fluctuation.
- If both `min_trust` and `required_flag` are present and the character is not departed, both must be satisfied (AND-joined).
- A departed artist triggers the conditional bypass (Rule 6.4): `required_flag` is unconditionally bypassed; `min_trust` is bypassed only if `trust_stored(npc_id) >= gate.min_trust`.
- **Unknown `npc_id`**: If `gate.npc_id` is not found in the catalog (i.e., `is_valid_npc_id(gate.npc_id)` returns `false`), log an error identifying the unknown npc_id and the `artwork_id`, and return `false` (gate unsatisfied — acquisition blocked). An unknown `npc_id` in `artist_relationship_gate` is always an authoring error; it must not silently pass the gate.

### NPC-4 — Characters at Location Aggregation

Determines which characters are present at a given location given the current game state.

```
characters_at_location(location_id, current_act, world_state) =
    result = []
    for character in catalog.values():
        loc = resolve_location(character, current_act, world_state)  // NPC-2
        if loc == location_id:
            result.append(character.npc_id)
    return result
```

**Inputs:**
- `location_id` — the location to query
- `current_act` — 1-indexed integer, ≥ 1
- `world_state` — Dictionary of `{flag_id: bool}`; null treated as empty dict (EC-11)

**Returns**: `Array[String]` — list of `npc_id` values present at this location. Never null; returns `[]` if no characters are present (AC-NPC-024).

**Notes:**
- Departed characters are excluded because `resolve_location()` short-circuits to `null` for any character with `is_permanently_departed = true` (NPC-2), and `null ≠ location_id`.
- The result is deduplicated by construction: each character appears in the catalog once (Rule 1.2), and `resolve_location()` is called exactly once per character.
- Result ordering is unspecified — the Location/Navigation System must not rely on order.
- Performance: O(N × M) where N = catalog size and M = max windows per character. At the designed scale (≤ 20 characters, ≤ 8 windows each), this is trivial.
- **Call frequency contract**: NPC-4 must not be called on every frame. The Location/Navigation System is responsible for caching the result and re-querying only when a relevant state change occurs (act transition, world state flag change, or explicit invalidation signal). The NPC System provides no internal cache — call frequency management belongs to the caller.

---

## Edge Cases

### Load-Time Validation

**EC-1 — Duplicate `npc_id`**
If two character definition files specify the same `npc_id`, the system asserts in debug (both file paths logged) and discards the second definition in release. First definition wins, consistent with the first-match-wins convention used in availability window evaluation. Duplicate npc_ids are a hard authoring error — all cross-system references use npc_id as the canonical key; a silent duplicate means character data depends on file-load order.

**EC-2 — Missing or malformed `interstitial_lines`**
`interstitial_lines` is a tiered object. Load-time normalization rules, in order of severity:

- **Missing `interstitial_lines` field** (absent from JSON entirely): assert in debug; normalize `neutral` to `[INTERSTITIAL_FALLBACK]` in release and log the character ID and field name.
- **`neutral` band absent or empty** (`interstitial_lines` present but `interstitial_lines.neutral` missing or `[]`): same treatment — assert in debug; normalize `neutral` to `[INTERSTITIAL_FALLBACK]` in release and log.
- **`low` or `warm` band present but empty** (e.g., `"warm": []`): normalize to absent (remove the empty band); fall back to `neutral` for that trust level. Log a warning only — not an assertion. Authors may leave optional bands as empty arrays while content is in progress.
- **Partial `neutral` band** (1–2 entries): not a load error — load and rotate over the available entries with a warning logged.

**Invariant**: after successful load, `CharacterDefinition.interstitial_lines.neutral` is always a non-empty array. Callers may rely on this. Absent `low`/`warm` bands are valid and expected; callers fall back to `neutral` for those trust levels.

Two fallback constants are defined:
- `INTERSTITIAL_FALLBACK = "They're not around right now."` — used when `neutral` is absent/empty for a non-departed character.
- `DEPARTURE_FALLBACK = "They're gone."` — used when a departed character's variant has no `neutral` band (EC-3). Must remain distinct — the same line for both cases would make unavailability and departure indistinguishable.

In debug builds, fallback text must be prefixed with `[FALLBACK]` so it is visually distinguishable from authored lines during QA review.

**EC-3 — Missing `interstitial_lines.neutral` in a departure variant**
A departed character definition variant without an `interstitial_lines.neutral` band must not fall back to the base character's availability lines — showing "I'm busy tonight" for a character who has permanently left the narrative is a tone break. Behavior in release: substitute `DEPARTURE_FALLBACK` (`"They're gone."`) as the `neutral` band and log an error identifying the character ID, the variant file path (`res://assets/data/characters/[npc_id]_act[N].json`), and the missing field. Do not use the base character's `interstitial_lines` in any band — those are availability lines, not departure lines. This fallback is recoverable but must be treated as a QA-blocking content error. Optional `low`/`warm` bands in a departure variant are permitted; absence of optional bands is not an error.

**EC-4 — Inverted act range on a window (`act_min > act_max`)**
A window with an inverted range can never match. Assert in debug with character ID and window index; in release, skip the malformed window and log. A character who loses a window silently is preferable to a crash, but the malformed window is always an authoring error.

**EC-5 — Self-conflicting flag condition**
A window where `required_flag` and `blocked_by_flag` are the same flag ID can never match — it requires the flag to be both set and unset simultaneously. Assert in debug; treat as a permanently suppressed window in release with a log. This is a non-obvious authoring error because both fields have plausible values.

**EC-6 — `npc_consistency` value of 0**
`npc_consistency` is used in Dialogue System Formula 6 as: `trust_noise = (100 - npc_consistency) / 10`. A value of 0 is below the authored minimum of 10 and is almost certainly a missing-field default. Assert in debug; clamp to 10 in release with a warning. Similarly, `trust_baseline` outside 0–100 is clamped to the nearest bound with a warning.

**EC-7 — Two windows with identical evaluation conditions but different `location_id`**
If two availability windows have the same `act_min`, `act_max`, `required_flag`, and `blocked_by_flag`, the second window can never be reached — the first always wins. This is almost always an authoring error (the author intended different conditions for each window). **Assert in debug** with the character ID and both window indices. In release, log a warning identifying both window indices and the character ID, and continue. A shadowed window is permanently dead authored content — debug-build failures will catch it during content development. The system is behaving correctly; the authoring intent was wrong.

**EC-8 — `angle` field absent or empty**
A character without a completed `angle` field is design-incomplete. Assert in debug with character ID; in release, allow loading but log a warning. The production gate (Rule 4.1) is a pre-ship writer review, not a runtime crash — the GDD's quality guarantee is pre-delivery.

**EC-9 — Un-departure attempt via act variant**
If a later-act variant file sets `is_permanently_departed: false` after a prior act variant set it to `true`, the system ignores the false value and treats the character as still departed. Log an authoring error with character ID and act number. Departure is terminal (Rule 7 / States and Transitions). No mechanism exists to reverse it; a false value in a later variant is always an authoring mistake.

---

### Availability Window Evaluation

**EC-10 — Missing flags treated as unset**
When `required_flag` or `blocked_by_flag` reference a flag that does not exist in the caller-provided `world_state` dictionary, the missing flag is treated as `false` (not set). A missing `required_flag` means the condition is not satisfied (window does not match). A missing `blocked_by_flag` means the blocker is not active (window is not suppressed). This is the explicit evaluation policy — do not throw on missing keys.

**EC-11 — `world_state` passed as null**
If the caller passes `null` rather than an empty dictionary: treat as an empty dictionary (all flag lookups return false), and log a warning. Characters with no `required_flag` conditions remain findable; characters requiring flags are unavailable.

**EC-12 — Blocker wins when both `required_flag` and `blocked_by_flag` are set**
If both `required_flag` and `blocked_by_flag` are non-null and both flags are set in `world_state`, the window evaluates to no-match. The blocker wins. All three conditions of NPC-1 are AND-joined; a set `blocked_by_flag` suppresses the window regardless of the `required_flag` state.

**EC-13 — Window shadow by authoring order (superset detection — bidirectional)**
Superset shadowing occurs when one window is permanently unreachable because another window always wins first. This can happen in **both directions** — not only when an earlier window is more permissive than a later one.

**Forward shadow (A shadows B):** Window A (index i) superset-shadows Window B (index j, j > i) if all three hold: (1) `A.act_min ≤ B.act_min AND (A.act_max == null OR (B.act_max != null AND A.act_max >= B.act_max))` (A's act range contains B's), (2) `A.required_flag == null OR A.required_flag == B.required_flag` (A's required condition is at least as permissive), (3) `A.blocked_by_flag == null OR A.blocked_by_flag == B.blocked_by_flag` (A's block condition is at least as permissive). When all three hold, A always wins over B — B is permanently dead.

**Inverse shadow (B shadows A):** Window B (index j, j > i) inversely shadows Window A (index i) if B is strictly more permissive than A in at least one condition AND B's act range contains A's. Because first-match-wins uses authoring order, A (earlier) is evaluated first — but if B is always at least as permissive as A in every evaluated condition, A appears reachable only when its conditions differ from B's. The critical case: A has `required_flag: "x"` and B has `required_flag: null`. When "x" is set, A matches first (correct). When "x" is not set, B matches instead of A (correct). A is not dead — it is the conditional case. **However**: if A's act range is a subset of B's AND B is unconditional (null flags), then in every situation where A would match, B also matches and wins (because B is earlier... wait — B is later in this case). If B is *later* (j > i) but more permissive, B is never reached when A matches. A shadows B in the forward direction. The inverse case only produces dead content when an unconditional window appears *later* than a conditional window with the same act range — in which case the conditional window (A, earlier) always fires first, making the unconditional fallback (B, later) dead. This is EC-7 or forward-shadow EC-13. The true authoring mistake is placing a conditional window *after* an unconditional window of equal or wider act range — that is the forward-shadow case above.

Example (forward shadow): Window 0 = acts 1–5, no flags. Window 1 = act 3, `required_flag: "scene_act3_started"`. Window 0 always fires for acts 1–5; Window 1 is permanently dead even when the flag is set.

EC-7 catches the identical-condition case. EC-13 catches the forward-superset case. Both are shadow detection; they differ in specificity. The inverse-shadow concern is real but resolves to the same forward-shadow algorithm when applied symmetrically: for each pair (i, j) where i ≠ j, check whether the earlier window unconditionally shadows the later. If i < j and A (earlier) is at least as permissive as B in all conditions with A's act range containing B's, flag it.

**Assert in debug** with the character ID, shadow type (`"superset"`), the shadowing window's index, and the shadowed window's index. In release, log a warning. This is the most likely silent authoring error for complex characters with multiple conditional windows. See AC-NPC-026.

---

### Departure

**EC-14 — Location query during act transition**
The Scene/Act System triggers a character definition reload at act boundaries. Location queries from other systems may arrive during this window. The reload mechanism must swap the catalog entry atomically — replace the old definition with the new one as a single operation, not unload-then-load. Queries that arrive during the swap must receive the old definition (not null). A query returning old data for one frame is preferable to a query returning null for a character who exists in the current act.

**EC-15 — In-flight reference stability**
When a character definition is reloaded at an act boundary, any caller holding a reference to the previous `CharacterDefinition` object (e.g., the Dialogue System mid-render) must not have that reference invalidated. The reload replaces the catalog entry with a new object — it does not mutate the existing object in-place. References held by in-flight callers remain valid for the duration of that call. (GDScript is single-threaded; this is a reference-stability contract, not a threading issue.)

**EC-16 — `is_character_departed()` for an unknown `npc_id`**
An npc_id that does not exist in the catalog is not the same as a departed character. `is_character_departed()` returns `false` for unknown npc_ids (with a warning logged), never `true`. Returning `true` for an unknown ID would cause the Acquisition System to bypass all acquisition gates for artworks authored with that npc_id — a typo in an artwork's `artist_relationship_gate.npc_id` field would silently unlock acquisition.

---

### Acquisition Gate

**EC-17 — Gate `required_flag` must be a per-NPC flag, not a world_state flag**
NPC-3 evaluates `required_flag` against `DialogueMemory`'s per-NPC flag dictionary, not `world_state`. An `artist_relationship_gate.required_flag` using a `scene_*` or other world_state-scoped flag ID will never be found in the per-NPC dict — the condition will always evaluate as unsatisfied. Restriction: acquisition gate `required_flag` values must be per-NPC dialogue flags. Authors who want a world_state condition on acquisition must model it as a dialogue path outcome that sets a per-NPC flag.

**EC-18 — Uninitialized `DialogueMemory` (first encounter)**
If the player has never encountered an artist, `DialogueMemory` has no entry for them. For acquisition gate evaluation, an uninitialized character's `trust_stored` is treated as their `trust_baseline` on demand — `DialogueMemory` initializes the entry from `trust_baseline` when first accessed. The Acquisition System must not receive a negative or null trust value for an unencountered character.

**EC-19 — `trust_stored` vs `trust_effective` for gate evaluation**
The acquisition gate uses `trust_stored` — the accumulated relationship score — not `trust_effective` (the noisy session value). Acquisition is a high-stakes permanent event and must reflect the actual relationship, not a session perception fluctuation. Any gate evaluation using `trust_effective` is an implementation error.

---

### Save / Load

**EC-20 — Patched character definitions and existing saves**
If a character definition file is updated in a patch after a player has saved, the NPC System reloads the updated JSON at the next game start and at act boundaries. This may change character availability in existing saves. This is by design — no runtime character state is persisted by this system, so the authored JSON is always authoritative. Patch authors must be aware: changing availability windows or departure state in character JSON files is a save-affecting change.

**EC-21 — Missing act-variant file at act transition**
If the Scene/Act System triggers a reload and the expected variant file does not exist (content pipeline error, missing patch file), the NPC System retains the previously loaded definition and logs an error with the act number and expected file path. Do not crash. The character's availability may not reflect authored intent for that act; this is preferable to a crash at act transition.

**EC-22 — Save event during act transition**
If a save is triggered during the act transition reload window, the NPC System must wait for the catalog reload to complete before the serializer captures state. Save trigger ordering in Save/Load GDD Rule EC-SAVE-02 guarantees that act-boundary listeners (including NPC catalog reload) complete before `save_game()` executes. On the next load, all definitions reload from authored JSON for the correct act; the `npc_state` deserializer then applies any `is_permanently_departed` overrides captured after the reload completed. Save triggers during reload are handled correctly by ordering guarantee — no special case needed.

**EC-23 — `is_artist: true` with no matching artwork**
If a character has `is_artist: true` but no `ArtworkItem` in the Artwork System catalog has this character's `npc_id` as its `artist_id`, the NPC System logs a warning at load time identifying the character ID. This is not a crash condition — the `is_artist` flag is a convenience check, and an artist character may exist before any of their artworks are authored (content pipeline gap). Log and continue.

---

### OutboundContactPredicate Validation

**EC-24 — Inverted act range on `OutboundContactPredicate`**
An `OutboundContactPredicate` with `act_min > act_max` can never be active. Assert in debug with the character ID and field path (`outbound_trigger.act_min`/`act_max`); in release, treat the entire predicate as permanently inactive (outbound trigger never fires) and log a warning identifying the character ID. Equivalent to EC-4 for `AvailabilityWindow`.

**EC-25 — Self-conflicting flag condition on `OutboundContactPredicate`**
An `OutboundContactPredicate` where `required_flag` and `blocked_by_flag` are the same flag ID can never be active — it requires the flag to be both set and unset simultaneously. Assert in debug with the character ID and field path; treat as permanently inactive in release with a warning log. Equivalent to EC-5 for `AvailabilityWindow`.

---

### Open Design Questions for Downstream GDDs

The following questions surface from NPC / Character System boundary analysis and must be resolved in their respective system GDDs — they cannot be answered here:

- **Reputation System GDD**: Do departed characters' trust values contribute to the hidden reputation score? Their `npc_id` is still referenced in the catalog; the Reputation System must specify whether departure removes them from the scoring pool.
- **Show Outcome System GDD**: Do departed characters participate in `npc_reactions` resolution at a show? An artwork's `npc_reactions` list may include an artist who has departed before the show. The Show Outcome GDD must specify whether the departed character's authored reaction stance is applied, ignored, or weighted differently.

## Dependencies

The NPC / Character System sits in the Foundation layer — it has no upstream dependencies. All flow is outbound: every other system reads from this one.

### Upstream Dependencies (this system depends on)

*None.* The NPC / Character System reads authored JSON files loaded at game start and at act boundaries. It does not depend on any other game system at runtime.

**External data dependency**: Character definition files at `res://assets/data/characters/[npc_id].json` must exist and be valid. This is a content pipeline dependency, not a system dependency.

---

### Downstream Dependents (systems that depend on this one)

| System | What It Reads | Interface Used | Notes |
|---|---|---|---|
| **Dialogue System** | `trust_baseline` to initialize `DialogueMemory.trust_stored` on first encounter; `npc_consistency` for Formula 6 trust noise; `interstitial_lines` (tiered band object) for no-session display; portrait and background asset paths for scene rendering | `get_character(npc_id)` | Initializes from NPC/Character at session start. After initialization, Dialogue System owns the runtime values — NPC/Character is not consulted again for that session's trust values. Dialogue System owns the per-band rotation indices and selects the active band based on `trust_stored` at display time. Dialogue System GDD must specify the advance-warning mechanism before permanent departure (OQ-7 mandatory constraint). |
| **Artwork System** | Validates `artist_id` references against the character catalog; reads `is_artist` as a convenience check | `is_valid_npc_id(npc_id)` | `artist_id` values in `ArtworkItem` must resolve to known `npc_id` entries. Artwork System is authoritative for which artworks an artist produced; NPC/Character is authoritative for whether the artist exists. |
| **Acquisition System** | Checks departure state before evaluating `artist_relationship_gate` | `is_character_departed(npc_id)` | Departed character → gate bypassed. Trust threshold evaluation is between Acquisition System and DialogueMemory; this system contributes only the departure check. |
| **Location / Navigation System** | Character location at runtime for a given act; which characters are at a given location | `get_character_location(npc_id, act)`, `get_characters_at_location(location_id, act)` | NPC/Character owns the *availability window spec*. Location/Navigation owns the *runtime spatial presence*. This system evaluates the window (calling `SceneActManager.has_flag()` internally); Location/Navigation uses the result. |
| **Reputation System** *(undesigned)* | Character records by `npc_id` to determine which characters' trust values contribute to the score and with what weight | `get_character(npc_id)` (provisional) | Dependency direction and exact interface provisional — Reputation GDD must specify. Open question: does departure remove a character from the scoring pool? (see Edge Cases) |
| **Show Outcome System** *(undesigned)* | Character records referenced in `ArtworkItem.npc_reactions[].npc_id` to resolve stance contributions at show time | `get_character(npc_id)`, `is_character_departed(npc_id)` (provisional) | Provisional — Show Outcome GDD must specify. Open question: do departed NPCs participate in reaction resolution? (see Edge Cases) |
| **Social Events System** *(undesigned)* | Which characters attend a given event — by role and location availability | `get_characters_by_role(role)`, `get_characters_at_location(...)` (provisional) | Provisional — Social Events GDD must specify. |
| **Save / Load System** | Registers serializer at `_ready()` | `SaveSystem.register_serializer("npc_state", serialize, deserialize)` | Payload contains `is_permanently_departed: true` for runtime-departed NPCs; authored fields not saved. Deserializer calls `set_permanently_departed(npc_id)` to restore runtime state after JSON load. |
| **Scene / Act System** | Triggers character definition reload at act boundaries; owns `world_state` read path; provides advance-warning query for NPC departure | `SceneActManager.has_flag()`, `SceneActManager.get_acts_until_departure(npc_id)` | NPC/Character calls `has_flag()` for all flag reads — no direct dict access. `get_acts_until_departure(npc_id: StringName) -> int` returns 0 if no departure scheduled, N if N acts remain. NPC/Character owns farewell UX on this signal; Scene/Act owns the data. **(OQ-7 resolved — Scene/Act GDD v1 defines this interface.)** |

---

### Interface Summary

| Interface Function | Callers |
|---|---|
| `get_character(npc_id)` | Dialogue System, Artwork System, Reputation System, Show Outcome System |
| `get_character_location(npc_id, act)` | Location / Navigation System |
| `get_characters_at_location(location_id, act)` | Location / Navigation System, Social Events System |
| `is_valid_npc_id(npc_id)` | Artwork System |
| `is_character_departed(npc_id)` | Acquisition System, Show Outcome System |
| `get_characters_by_role(role)` | Social Events System, Rival Curator System |

## Tuning Knobs

| Knob | Location | Default | Safe Range | Gameplay Effect |
|---|---|---|---|---|
| `trust_baseline` | Per-character authored field in `[npc_id].json` | Varies by role (see Role Taxonomy defaults) | 0–100 | Sets the starting relationship floor with each character. Higher values allow earlier access to trust-gated artworks; lower values require more dialogue investment before acquisition unlocks. |
| `npc_consistency` | Per-character authored field in `[npc_id].json` | Varies by character personality | 10–100 | Controls trust noise in Dialogue System Formula 6: `trust_noise = (100 - npc_consistency) / 10`. `randi_range(-trust_noise, trust_noise)` uses **inclusive bounds on both ends** (e.g., `npc_consistency = 10` → noise uniform over {-9, …, +9}). High consistency (100) → noise ±0; (80) → noise ±2; a predictable character whose trust gates are stable. Low consistency (10) → noise ±9 (maximum volatility); a mood-driven character whose trust gates fluctuate session to session. **Do not set below 10.** **Effective tuning resolution**: because the formula uses integer division, `npc_consistency` has 10 discrete noise levels, not 91. Only `npc_consistency = 10` produces `trust_noise = 9` — values 11–20 produce `trust_noise = 8`. The correct band table: `10 → ±9`, `11–20 → ±8`, `21–30 → ±7`, `31–40 → ±6`, `41–50 → ±5`, `51–60 → ±4`, `61–70 → ±3`, `71–80 → ±2`, `81–90 → ±1`, `91–100 → ±0`. Authoring `npc_consistency = 45` and `npc_consistency = 41` produces identical noise (both ±5) — tune in increments of 10 for meaningful effect. |
| `availability_windows` count | Per-character authored field | Varies | 1–8 windows | More windows → more complex availability pattern, higher authoring cost, higher risk of EC-7 window shadows. Characters with more than 5 windows should be reviewed for simplification. |
| `act_min` / `act_max` spread | Per window in `[npc_id].json` | Varies | `act_min` ≥ 1; `act_max` ≤ total act count or `null` | Wide windows (3+ acts) are permissive; narrow windows (1 act) create tight availability pressure. Use `act_max: null` for "always available from `act_min` onward" — preferred over sentinel values like `999`. Narrow windows on key acquisition characters increase puzzle difficulty; widen if playtesting shows the acquisition loop is frustrating. |
| `artist_relationship_gate.min_trust` | Per artwork in `ArtworkItem` | null (no gate) | 0–100; null to disable | Trust threshold for artwork acquisition. Recommended: 40–60 for mid-tier artworks (2–3 positive dialogue sessions), 65–80 for marquee pieces (significant relationship investment). Values above 85 are effectively "completionist only" given typical trust delta caps. |
| Role taxonomy `trust_baseline` bands | Authored convention (not an enforced config field) | See Role Taxonomy table | Artist: 30–55; Dealer: 35–60; Collector: 40–65; Critic: 30–50; Connector: 45–70; Operator: 25–50; Aspirant: 30–40 | These are authoring conventions, not enforced constraints. Deliberate outliers are permitted for specific character designs but must be documented in the character's `voice_notes`. |
| `background_time_of_day` | Per-character authored enum | `afternoon` (implicit default) | `morning` / `afternoon` / `night` | Affects tone of dialogue scenes through background art variant. An authoring decision about character personality — not a gameplay tuning knob. Listed here because it shapes perceived character and should be chosen intentionally, not left as default. |

---

**Tuning guidance for acquisition pacing:**

The `trust_baseline` + `npc_consistency` + `min_trust` triad controls the relationship investment curve:
- A character with `trust_baseline: 45`, `npc_consistency: 70`, and an artwork at `min_trust: 60` requires approximately 2–3 successful dialogue sessions to reach the threshold (each positive session contributing roughly +5 to +8 to `trust_stored`).
- A character with `trust_baseline: 30`, `npc_consistency: 30`, and the same artwork at `min_trust: 60` requires more sessions AND the volatile trust noise makes the unlock moment unpredictable — the player may satisfy the threshold in session 4 or session 7. This is the intended behavior for `wildcard`-tagged characters.
- Calibrate before shipping: run the acquisition loop against each artist with intended play patterns to verify the threshold is reachable within one act's worth of interactions.

## Visual/Audio Requirements

### Portrait Assets

**Format**: Lossless WebP, RGBA, 320 × 480 px. Imported with `filter: nearest` — no bilinear filtering. Displayed at 2× integer scale (640 × 960 on screen).

**Rendering style**: Painted pixel portrait. High-contrast, deliberately dithered, readable at thumbnail scale and rewarding at full scale. Reference aesthetic: late-1980s LucasArts/Sierra dialogue portraits filtered through the visual world of *Basquiat* (1996) and *Wild Style* (1983). Not photobash, not flat vector — a painterly sensibility operating within pixel construction discipline.

**Palette constraint**: Character portraits draw from three zones of the Art Bible's 256-color VGA palette — the 7 primary named colors, the character skin/hair range (30 slots), and the environment accent colors of their `home_location_id` location (warm or cool, 20 slots each). No explicit per-character color cap is set; compliance is enforced through a locked per-character palette file. Each character must have a locked palette at `res://assets/art/characters/[npc_id]/[npc_id]_palette.ase` (or equivalent format supported by the production tool) containing only their three assigned zones. The content reviewer checklist must confirm that the final delivered portrait was drawn exclusively from colors in this locked file — "authoring review" against memory of the zone assignments is not a pipeline gate. Skin tones dithered from 2–3 values drawn from the skin/hair zone; clothing uses 1–2 dominant colors from the primary or environment accent zones plus shadow. A character must read as a silhouette and be identifiable by color key alone.

**Portrait palette ownership**: The character's portrait palette is fixed at authoring time from the palette of their `home_location_id` location. When a character appears at a secondary location during play, their portrait retains the primary-location palette. Characters who routinely appear at multiple locations should be assigned `home_location_id` values whose palettes are visually compatible with their secondary locations. Palette conflict is an authoring risk, not a runtime error — flag conflicts during character design review, not at load time.

**The four portrait states** (`neutral`, `warm`, `cold`, `guarded`) are four variations of a single composed pose — not four independently drawn expressions. The fundamental character read stays constant; specific visual signals shift.

| State | Trigger | Art direction |
|---|---|---|
| `neutral` | Default / mid-range trust | The character's resting performance. Here, watching, hasn't decided about you. Posture upright but not welcoming. Eye line at or slightly below center. |
| `warm` | `trust_effective >= 65` | The mask has a gap in it. Not smiling — *available*. Posture fractionally toward frame, eye line slightly higher, hands less closed if visible. Palette may shift one highlight value brighter on the face. This highlight must draw from the character's skin/hair zone (the 30-slot range already assigned at neutral authoring time) — the warm variant uses the next adjacent lighter value within the existing skin tone allocation, not a new color added from outside the zone. The warm highlight slot must be pre-allocated in the character's locked palette at neutral authoring time. |
| `cold` | `trust_effective <= 25` | Body angles away from frame. Eye line drops or turns toward frame edge. Not anger — the character has decided you are not worth the performance. Shadow values deepen. |
| `guarded` | TL-locked choice active in current beat. **Definition**: a TL-locked choice is a dialogue option in the current beat that is unavailable because `trust_stored < required_trust` for that option. The Dialogue System exposes this condition to the portrait state evaluator; `guarded` overrides all trust-based states when the condition is true. | Watchful. Eye contact more direct than `neutral` — assessing, not withdrawing. The distinction from `cold`: cold is absence, guarded is attention. |

State shifts must be readable without a tooltip. Test: a player describes the change as "Marco seems different" rather than "the portrait changed state."

**Portrait state priority**: When multiple conditions are simultaneously true, the following priority order resolves which state is shown — highest priority first:
1. `guarded` — an active TL-locked choice in the current beat always overrides trust-based states. The immediate conversational moment takes precedence over relationship baseline.
2. `cold` — low trust overrides neutral, but yields to an active guarded read.
3. `warm` — elevated trust, shown only when no guarded state is active.
4. `neutral` — default; shown when no other condition is met.

**Player Fantasy rationale for `guarded` > `cold`**: `cold` says: I've decided about you and I've moved on. `guarded` says: I've decided about you, *and I'm still watching*. A character at low trust facing a pivotal choice is in the most charged state in the game — not because they're open to you, but because what you do next still matters to them. Showing `cold` in this moment tells the player the character has checked out: low stakes. Showing `guarded` tells the player the character is watching because the outcome of this beat still affects them — that is consequence. The player fantasy is consequence; `guarded` delivers it precisely where `cold` withdraws it. At a TL-locked beat, the character's angle is actively shaping the moment — `guarded` makes that engagement visible; `cold` would assert disengagement at exactly the moment Pillar 1 demands the opposite.

`guarded` and `cold` never render simultaneously. A character at low trust who faces a locked choice shows `guarded` — watchful attention rather than withdrawal. The character may dislike you *and* be paying close attention to what you're about to do.

**Portrait state threshold hysteresis**: To prevent visual flickering for characters whose `trust_effective` sits near a threshold boundary, portrait state transitions use hysteresis:
- Enter `warm`: `trust_effective ≥ 65`. Maintain `warm`: `trust_effective ≥ 60`.
- Enter `cold`: `trust_effective ≤ 25`. Maintain `cold`: `trust_effective ≤ 30`.
The Dialogue System implements this rule using the prior session's resolved state as the baseline. **First-encounter initialization**: on first encounter with a character (no prior session), the baseline portrait state is `neutral` — hysteresis has no prior state to carry forward. Thresholds are authored here; implementation lives in the Dialogue System.

**Threshold relationship to `interstitial_lines` band selection**: The `warm` interstitial band activates at `trust_stored ≥ 60` (matching `WARM_MAINTAIN`), while the portrait warm state enters at `trust_effective ≥ 65` (`WARM_ENTER`). This 5-point gap is intentional: interstitial band selection uses `trust_stored` — the stable accumulated relationship — while portrait state uses `trust_effective` — the current session's perception. At `trust_stored` 60–64, the relationship has crossed into warm territory but the character's session-level read has not yet committed to warm. An unavailability line reflects who you are to each other; a portrait reflects who they're perceiving you as right now. These can legitimately diverge.

**Consistency requirements**: Same clothing, same silhouette, same dithering technique across all four states. A state drawn by a second artist must pass consistency review against the primary `neutral` state before integration.

**Mandatory character visual elements**: Every portrait must visually communicate at least two of the following without text — relationship to money (worn / well-kept / performing wealth / indifferent), relationship to the art world (insider / aspirant / commercial / marginal), and the texture of their `angle`. The portrait does not explain the want; it embodies the *texture* of someone who has that want.

---

### Background Assets

**Format**: Lossless WebP, RGB (no alpha), 1280 × 720 px. Imported with `filter: nearest`.

**MVP scope**: Ship only the single authored time-of-day variant per character (`background_time_of_day` from Layer B). The full three-variant set is post-MVP.

**Design intent**: Every background is a specific place held by a specific person. Not "a diner" — Marco's diner, specifically the back booth at 11pm, with the light quality of one overhead fluorescent and a neon sign in the window. The player must be able to describe this place to someone who has never played the game.

| `time_of_day` | Visual treatment |
|---|---|
| `morning` | Cooler palette. Long shadow angles on horizontal surfaces. Things not yet disturbed — ashtrays empty, chairs in. The world before its performers have arrived. |
| `afternoon` | Flattest light. Legitimate or deliberately legible — the kind of person who meets in daylight to signal they have nothing to hide. |
| `night` | Warm artificial light against dark backgrounds. High contrast. Smoke-softened edges, neon or tungsten color contamination on surfaces. The scene's native element. |

If the full three-variant set is produced post-MVP: lighting and palette change only — no set redressing. Same furniture, same objects, same debris. Same place, different hour.

**Focal zone constraint**: The entire left half of the frame (x=0–640 of the 1280 px background) must be visually quieter — lower contrast, no strong diagonal lines entering from the left frame edge — because the portrait composites over this full region. The portrait's left edge is flush with the background's left edge; it spans the complete left 640 pixels, not only the center-left quadrant. Do not use "center-left quadrant" in Art Bible or asset briefs — it is incorrect and will cause background artists to protect the wrong region. Test every background with the portrait mask composited before approval.

**Detail requirement**: Every background must contain at least one visual detail that rewards looking — a specific artwork, a meaningful object, a detail that characterizes the NPC without dialogue. Authored jointly by art director and writer; characterization, not easter egg.

---

### Character Visual Identity Rules

**Must-have:**
- **Readable silhouette first.** At sprite scale (~32 × 48 px at 2×), the character must be identifiable by hairstyle, hat, or dominant accessory.
- **One costume per act.** Same clothing across all appearances within an act. Variation between acts is permitted and meaningful.
- **Class signaling through condition, not brand.** No legible logos. What clothing communicates is its state: clean-pressed / worn-functional / deliberately distressed / performing uptown while living downtown.
- **`angle` present in the face.** The character's core want must be legible as a quality of resting expression — not as caricature, as texture.

**Must-avoid:**
- Expressions that name an emotion. Characters have posture, eye direction, and the particular way someone holds their mouth. The `angle` is the emotion; the face is the armor.
- Generic 1980s costuming as shorthand. Period details must be character-specific, not era-shorthand.
- Color overlap between major characters who share a location. Dominant costume palettes must be visually distinct in peripheral vision.

---

### Audio Requirements

The NPC/Character System does not own audio playback — the Dialogue System drives all SFX and music. The character definition owns the authored reference to each character's ambient audio palette.

**`ambient_sfx_palette`** (Layer C field): A named identifier for the per-character ambient SFX set. Not a file path — a palette name the audio pipeline resolves to 2–4 loopable ambient assets. This is the sonic texture of being in this character's presence: the room sound that exists between dialogue beats, after music ducks to −18 dB. Examples: low street ambience and interior silence for Marco; climate-controlled air handling and hardwood footsteps for a Chelsea gallery dealer; authored quiet for an operator. Every palette must be loopable (under 30s loop point) and must not compete with Dialogue System SFX events (`dlg_trust_gain`, etc.).

**`voice_texture`** (Layer A authoring-doc field): A short authored description (1–3 sentences) of the sonic character of this NPC's presence. Not voice-acting direction — the game has no voice acting. This field is the audio director's brief for ambient palette design. It is not system-readable; per-character trust SFX tuning is the Audio System GDD's responsibility. Example for Marco: *"Interior. The sound of someone who does not raise his voice because he does not need to. The palette is warm but not welcoming — ambient heat, not ambient comfort."*

---

### Asset Delivery Spec

| Asset type | Format | Dimensions | Alpha | Filter |
|---|---|---|---|---|
| Portrait | WebP lossless | 320 × 480 px | Yes (RGBA) | nearest |
| Background | WebP lossless | 1280 × 720 px | No (RGB) | nearest |

**Naming convention:**

| Asset | Convention | Example |
|---|---|---|
| Portrait | `char_[npc_id]_portrait_[state].webp` | `char_marco_ruiz_portrait_warm.webp` |
| Background | `char_[npc_id]_bg_[time_of_day].webp` | `char_marco_ruiz_bg_night.webp` |

**Directory structure** (per-character subdirectory):
```
assets/art/characters/
  marco_ruiz/
    char_marco_ruiz_portrait_neutral.webp
    char_marco_ruiz_portrait_warm.webp
    char_marco_ruiz_portrait_cold.webp
    char_marco_ruiz_portrait_guarded.webp
    char_marco_ruiz_bg_night.webp
```

**Asset root field values:**
- `portrait_asset_root`: `"res://assets/art/characters/marco_ruiz/char_marco_ruiz_portrait"`
- `background_asset_root`: `"res://assets/art/characters/marco_ruiz/char_marco_ruiz_bg"`

**Import settings**: All assets in `res://assets/art/characters/` must use a directory-level import preset with `filter: nearest`, `compress: lossless`, and `import as sRGB` color profile.

**Completeness gate**: A character is not content-complete until all four portrait states exist and both asset root fields resolve to existing files. The NPC System validator surfaces missing assets as warnings at load time.

---

### Compositing Specification (Delegated)

The portrait (320 × 480 px, displayed at 2× = 640 × 960) is portrait-orientation and taller than the background (1280 × 720, landscape). The compositing layout — anchor point, vertical overflow handling, crop or letterbox policy, focal zone validation — **must be specified in the Art Bible / visual identity spec before any background asset is authored.** This GDD specifies asset requirements; the Art Bible owns the compositing contract.

**Minimum contract requirements for Art Bible compositing spec:**
- **Horizontal anchor**: Portrait left edge flush with background left edge. The portrait spans x=0–640 (the entire left half of the 1280 px background canvas). Background artists must keep this full 640 px region visually quieter — not just the center-left quadrant.
- **Vertical anchor**: Portrait bottom edge pinned to the bottom of the dialogue panel — overflow goes upward.
- **Overflow direction and handling**: Portrait extends above the background top edge; the Art Bible must specify whether the overflow is cropped to the background boundary or allowed to overdraw the background (portrait renders in front of all scene layers). Crop to the background canvas top edge is recommended for MVP: any portrait pixels above y=0 of the 1280×720 background canvas are not rendered. "Crop" in this GDD always means the background canvas boundary (y=0 to y=720), not the dialogue panel boundary — those are different y-coordinates.
- **Z-order**: Portrait renders above the background and below the dialogue text panel. The ordering relationship (background < portrait < dialogue panel) is authoritative; the specific z-index values (e.g., background: 0, portrait: 10, dialogue panel: 20) are provisional placeholders for planning purposes only. The Art Bible owns the authoritative z-index values. Where this GDD and the Art Bible give different values, the Art Bible governs.
- **Alpha compositing mode**: Portrait RGBA composited over background using standard Porter-Duff "over" operation. No additive blending. Portrait may have per-pixel alpha only in transparent regions outside the character silhouette — interior pixels must be fully opaque.
- **Focal zone validation**: Every background must be reviewed with the portrait mask composited before approval (see Focal Zone Constraint above).

Until the compositing spec is written in the Art Bible, background assets **must not** be approved for production.

## UI Requirements

The NPC/Character System owns no UI directly — it is infrastructure. All player-facing character surfaces are owned by the systems that call into this one. The requirements here are **contract requirements**: what calling systems must satisfy to correctly surface character data.

---

### Dialogue Scene

**Owner**: Dialogue System

**NPC/Character contributions**:
- `display_name` — rendered in the dialogue speaker label. Must display verbatim; no truncation (max 40 chars by design, well within any label width).
- `portrait_asset_root` + portrait state — Dialogue System selects the correct state variant based on `trust_effective` and beat flags. NPC/Character System does not participate in state selection.
- `background_asset_root` + `background_time_of_day` — Dialogue System loads `{background_asset_root}_{background_time_of_day}.webp`. Fixed per character; not selected at runtime.
- `interstitial_lines` — the next entry from the appropriate trust band is displayed when the player initiates contact but no session is unlocked (Dialogue System selects band based on current `trust_stored`, then advances that band's rotation index). Rendered in the dialogue area without a speaker portrait. **Requires a distinct authored affordance** (empty chair visual, written note, or location-specific beat) so the player reads "character is away" rather than "UI broke" — the absence of a portrait must be communicative, not just absent. The Dialogue System is responsible for this affordance; the NPC System provides the text.

**Minimum hit area for dialogue initiation**: Clickable targets for entering a dialogue session must be at least 44 × 44 CSS pixels (WCAG 2.1 AA minimum) regardless of the visual size of the in-scene character sprite.

---

### Location Screen / Scene View

**Owner**: Location / Navigation System

**NPC/Character contributions**: The NPC System provides `get_characters_at_location(location_id, act)` — the list of `npc_id` values present. Flag evaluation is internal (Rule 5.7). The Location/Navigation System queries this on travel-screen-open. **Caching contract**: Location/Navigation must not call this per-frame — query on travel-screen-open and re-query on `act_boundary_entered` or when world_state flags change (see NPC-4 call frequency contract).

**Character absence rule**: Silent absence is not acceptable for characters the player has previously met. If a met character is unavailable, an `interstitial_lines` entry must be accessible — via a greyed-out interactive element, a location note, or equivalent. **This rendering decision is delegated to the Location/Navigation GDD**, which must specify the affordance. Unmet and unavailable characters are not surfaced.

---

### No Standalone Character Catalog UI

The NPC/Character System does not expose a character list, relationship tracker, or status screen. The player never sees a "cast of characters" view. Relationship state surfaces through dialogue outcomes and availability, never as a visible score or tracker. This is a design requirement, not a missing feature.

---

### Accessibility Requirements

- All `display_name` values must be renderable in the game's variable-width dialogue font at minimum text scale (100%) with no truncation.
- Portrait states must not be the *only* signal of attitude shift — the written dialogue must support the emotional register independently. A player who cannot distinguish portrait states must still be able to read the session tone from the text.
- `interstitial_lines` text (including the `INTERSTITIAL_FALLBACK` constant) must meet minimum contrast ratio (4.5:1 against the dialogue area background) at all text scale settings. The fallback line must satisfy this constraint independently of character-specific authored lines.

## Acceptance Criteria

### AC Ownership Rule

NPC System ACs test NPC System behavior only. The boundary: this GDD owns authored data, catalog load contracts, and API return guarantees. It does not own how other systems use that data at runtime.

- **Data-contract ACs** (this GDD): verify constant values, field constraints, and load-time normalization are correct.
- **Behavior ACs** (other GDDs): if an AC requires exercising Dialogue System, Location/Navigation, or Acquisition System logic, it belongs in that system's GDD — not here.
- **Cross-boundary**: when this GDD owns a threshold value (e.g., portrait state thresholds), the AC here tests that the constant is correctly defined. The behavioral test (that the Dialogue System correctly implements hysteresis against that threshold) belongs in the Dialogue System GDD.

---

### Catalog Loading

**AC-NPC-001 — Catalog loads all authored character definitions** `BLOCKING`
Given: N character JSON files exist at `assets/data/characters/[npc_id].json`.
When: the game starts and `_ready()` completes.
Then: `is_valid_npc_id()` returns `true` for all N authored npc_ids and `false` for any fabricated ID.
Failure: any authored character returns `false`, or a nonsense ID returns `true`.

**AC-NPC-002 — Duplicate `npc_id` is discarded and logged** `BLOCKING`
Given: two character definition files share the same `npc_id`. Files are sorted **lexicographically by filename** (`Array.sort()` applied to the filename list returned by `DirAccess.get_files()`) before processing. The file whose name sorts first is "first-loaded."
When: the catalog loads.
Then: `get_character(npc_id)` returns only the first-loaded definition's data (verified by a field unique to the file whose name sorts first), and an error is logged naming both filenames.
Failure: the second definition silently wins; no log is produced; the system crashes; or the sort is not applied in code and relies on OS-native file enumeration order (OS order is not a substitute for an explicit sort and is itself a failure mode).
Implementation note: `DirAccess.get_files()` returns all files in the directory, including Godot-generated `.json.import` meta files. The implementation must filter to files whose name ends with exactly `.json` (not `.json.import` or any other extension) before sorting and processing. Failure to filter will cause the catalog loader to attempt JSON parsing on import meta files, producing silent load failures or corrupted entries.

**AC-NPC-003a — Absent `interstitial_lines` field is normalized to fallback at load time** `BLOCKING`
Given: a character JSON file has no `interstitial_lines` field at all.
When: the NPC System parses the character JSON at **load time** (not at read time).
Then: (1) `CharacterDefinition.interstitial_lines.neutral` is set to `[INTERSTITIAL_FALLBACK]` (`["They're not around right now."]`). (2) The character ID and field name are logged. (3) In debug builds, the fallback text is prefixed with `[FALLBACK]`. (4) No exception is thrown.
Failure: `null` returned; normalization at read time; fallback indistinguishable from authored lines in debug; crash.

**AC-NPC-003b — Present but empty `interstitial_lines.neutral` is normalized to fallback at load time** `BLOCKING`
Given: a character JSON file has `interstitial_lines: {}` (empty object) or `interstitial_lines: { "neutral": [] }` (neutral band present but empty).
When: the NPC System parses the character JSON at **load time** (not at read time).
Then: (1) `CharacterDefinition.interstitial_lines.neutral` is set to `[INTERSTITIAL_FALLBACK]`. (2) The character ID and field name are logged. (3) In debug builds, fallback text is prefixed with `[FALLBACK]`. (4) No exception is thrown.
Fixture requirement: both sub-cases (`{}` and `{ "neutral": [] }`) must use separate fixtures and be independently tested — they are distinct error conditions.
Failure: `null` returned; normalization at read time; fallback indistinguishable in debug; crash.
Invariant (shared by 003a and 003b): a `CharacterDefinition` returned by `get_character()` always has `interstitial_lines.neutral` as a non-empty array. Absent `low`/`warm` bands are valid; callers fall back to `neutral`.

**AC-NPC-003c — Partial `neutral` band (1–2 entries) loads with a warning, not an error** `ADVISORY`
Given: a character JSON file has `interstitial_lines: { "neutral": ["Only one line."] }` (a present but below-recommended entry count).
When: the NPC System parses the character JSON at load time.
Then: the definition loads successfully; `CharacterDefinition.interstitial_lines.neutral` returns `["Only one line."]`; a warning is logged identifying the character ID and the actual entry count. The load proceeds normally — 1–2 entries are not normalized to fallback.
Failure: the system treats a 1-entry neutral band as an error and substitutes `INTERSTITIAL_FALLBACK` (incorrect — the band is present and authored; it is shallow, not absent); or loads silently with no warning (authors receive no signal that the rotation will feel thin at 3+ visits).
Note: this case is distinct from AC-NPC-003a (absent field) and AC-NPC-003b (empty field). The system treats the 1–2 entry case as a content quality warning, not a data error.

**AC-NPC-004 — `npc_consistency` out-of-range is clamped, not passed through** `BLOCKING`
Given: a character JSON file has `npc_consistency: 0` (below the minimum of 10).
When: the catalog loads.
Then: `get_character(npc_id).npc_consistency` returns `10` and a warning is logged naming the character and original value.
Failure: the raw `0` is passed through to the Dialogue System, where Formula 6 produces `trust_noise = 10` with no warning. (Gate is BLOCKING — `npc_consistency` feeds Dialogue System Formula 6 directly; a degenerate value produces maximum noise for all sessions.)

---

### Availability Window Evaluation

**AC-NPC-005 — First-match-wins: earlier window takes precedence** `BLOCKING`
Given: a character has window 0 covering acts 1–5 (no flags) and window 1 covering act 3 with `required_flag: "scene_act3_started"`.
When: `SceneActManager.set_flag(&"scene_act3_started")` has been called, then `get_character_location(npc_id, act=3)` is called.
Then: the returned `location_id` is window 0's location.
Failure: window 1's location is returned, or null is returned.

**AC-NPC-006 — `blocked_by_flag` wins when both required and blocked flags are set** `BLOCKING`
Given: a character has exactly one availability window with `required_flag: "flag_a"` and `blocked_by_flag: "flag_b"`. Both `flag_a` and `flag_b` are `true` in `world_state`.
When: `SceneActManager.set_flag(&"flag_a")` and `SceneActManager.set_flag(&"flag_b")` have been called, then `get_character_location(npc_id, act)` is called.
Then: the function returns `null` (single window evaluated to no-match; no other windows exist).
Failure: any non-null location_id is returned — the required flag satisfied the window despite the blocker.

**AC-NPC-007 — Missing flag in world_state is treated as false, not an error** `BLOCKING`
Given: a window requires `required_flag_event: &"flag_not_yet_set"` and that flag has NOT been set in `SceneActManager`.
When: `get_character_location(npc_id, act)` is called.
Then: the window evaluates to no-match; no exception is thrown; the next window is evaluated normally. `SceneActManager.has_flag()` returns `false` for an absent key — this is the expected behavior.
Failure: the system throws a key-not-found error, or treats the missing flag as `true`.

**AC-NPC-008 — All flag evaluations go through `SceneActManager.has_flag()`** `BLOCKING`
Given: a caller invokes `get_character_location(npc_id, act)` or `get_characters_at_location(location_id, act)`.
When: the function evaluates availability windows that contain flag conditions.
Then: all flag reads use `SceneActManager.has_flag(event, entity)` — no world_state dictionary is accepted as a parameter; no direct dictionary access occurs outside of SceneActManager.
Failure: any world_state parameter accepted by either function signature; any availability window flag check that bypasses `SceneActManager.has_flag()`.

**AC-NPC-009 — `get_characters_at_location` excludes departed characters** `BLOCKING`
Given: two characters share a location window for the current act; one has `is_permanently_departed: true`.
When: `get_characters_at_location(location_id, act)` is called.
Then: only the non-departed character's `npc_id` appears in the result.
Failure: the departed character appears and is rendered as present.

---

### Permanent Departure

**AC-NPC-010 — `is_character_departed()` returns `false` for an unknown `npc_id`** `BLOCKING`
Given: an `npc_id` that does not exist in the catalog.
When: `is_character_departed(unknown_npc_id)` is called.
Then: the function returns `false` and logs a warning naming the unknown ID.
Failure: the function returns `true` — the Acquisition System would bypass all gates for artworks referencing that ID.

**AC-NPC-011a — Departed variant `interstitial_lines` replaces base lines after reload** `BLOCKING`
Fixture: character `test_npc` has base `interstitial_lines: { "neutral": ["Base line."] }`. Act-N variant file has `is_permanently_departed: true` and `interstitial_lines: { "neutral": ["Departure line."] }`.
When: the act-boundary reload fires.
Then: `get_character("test_npc").interstitial_lines.neutral` returns `["Departure line."]` — the departed variant's array, not the base character's. No entry from the base `neutral` band appears in the returned array.
Failure: `["Base line."]` or any base character entry is returned.

**AC-NPC-011b — Departed variant with no `interstitial_lines` field returns `DEPARTURE_FALLBACK`, not base lines** `BLOCKING`
Fixture: character `test_npc` has base `interstitial_lines: { "neutral": ["Base line."] }`. Act-N variant file has `is_permanently_departed: true` and no `interstitial_lines` field at all.
When: the act-boundary reload fires.
Then: `get_character("test_npc").interstitial_lines.neutral` returns `["They're gone."]` (`DEPARTURE_FALLBACK`). No entry from the base character's `interstitial_lines` appears in any band of the returned object.
Failure: `["Base line."]` is returned (base lines used instead of fallback); or `DEPARTURE_FALLBACK` is not used.

**AC-NPC-011c — Departed variant with empty `interstitial_lines.neutral` returns `DEPARTURE_FALLBACK`, not base lines** `BLOCKING`
Fixture: character `test_npc` has base `interstitial_lines: { "neutral": ["Base line."] }`. Act-N variant file has `is_permanently_departed: true` and `interstitial_lines: {}` or `interstitial_lines: { "neutral": [] }`.
When: the act-boundary reload fires.
Then: `get_character("test_npc").interstitial_lines.neutral` returns `["They're gone."]` (`DEPARTURE_FALLBACK`). No entry from the base character's `interstitial_lines` appears in any band of the returned object.
Failure: `["Base line."]` is returned; or `DEPARTURE_FALLBACK` is not used.
Note (shared by 011b and 011c): the Dialogue System's per-band rotation index reset on departure (Rule 7.5) is the Dialogue System's responsibility and is tested in the Dialogue System GDD's acceptance criteria — not here.

**AC-NPC-011d — Departure variant merge is field-level: base optional bands are absent after reload** `BLOCKING`
Fixture: character `test_npc` has base `interstitial_lines: { "neutral": ["Base neutral."], "warm": ["Base warm."] }`. Act-N departure variant specifies `interstitial_lines: { "neutral": ["Departure line."] }` — a `warm` band is not present in the variant.
When: the act-boundary reload fires.
Then: `get_character("test_npc").interstitial_lines` has `neutral = ["Departure line."]` and no `warm` key (or `warm = null`). The base character's `warm` band is not present in the merged result.
Failure: `get_character("test_npc").interstitial_lines.warm` returns `["Base warm."]` — a band-level merge preserved the base character's warm lines on a departed character. At `trust_stored ≥ 60`, the Dialogue System would show warm-register lines for a character who has permanently left the narrative. The `interstitial_lines` object is replaced atomically (field-level merge per Rule 7.1), not merged band by band.

**AC-NPC-012 — Departure is irreversible across act variants** `BLOCKING`
Given: act 2's definition has `is_permanently_departed: true`; act 3's definition (authored in error) sets `is_permanently_departed: false`.
When: the act transitions to act 3 and the catalog reloads.
Then: (1) `is_character_departed(npc_id)` still returns `true`; (2) `get_character_location(npc_id, act=3)` returns `null`; (3) `get_characters_at_location(any_location, act=3)` does not include `npc_id`; and (4) an authoring error is logged naming the character ID and act number.
Failure: the character reappears in act 3 — any of the above assertions fail.
Test infrastructure note: assertion (4) requires log capture. The test harness must redirect `push_error()`/`print_err()` output to a capturable buffer before triggering the act transition, then assert the buffer contains both the character ID and act number. **Spike required before implementing this assertion**: GUT does not natively intercept `push_error()` — `gut.p()` is GUT's print function, not a `push_error()` capture mechanism. Before treating assertion (4) as blocking-testable, validate the exact GUT + Godot 4.6 mechanism for capturing `push_error()` output in headless test mode, or specify the custom logger mock required. If the spike shows this is not feasible without significant infrastructure, downgrade assertion (4) to advisory and document the limitation.

---

### Acquisition Gate

**AC-NPC-013 — Departed artist conditional bypass: trust-gated artworks require earned trust; ungated artworks are unconditional** `BLOCKING`
This AC tests NPC-3's conditional departure bypass (Rule 6.4). It does not test Acquisition System gate orchestration — it tests the `gate_satisfied` formula's departure branch.

**Fixture A — ungated (null min_trust)**: artwork has `artist_relationship_gate: { npc_id: "X", min_trust: null, required_flag: "trust_moment" }`, character X is permanently departed, player `trust_stored = 0`.
When: `gate_satisfied` evaluates.
Then: returns `true`. No `min_trust` threshold exists; departure unconditionally satisfies this gate. `required_flag` is bypassed on departure regardless.

**Fixture B — trust threshold not met at departure**: artwork has `artist_relationship_gate: { npc_id: "X", min_trust: 80 }`, character X is permanently departed, player `trust_stored = 30`.
When: `gate_satisfied` evaluates.
Then: returns `false`. The player never earned the relationship threshold (`30 < 80`); departure does not grant retroactive access.

**Fixture C — trust threshold met at departure**: same artwork, same departed character, player `trust_stored = 82`.
When: `gate_satisfied` evaluates.
Then: returns `true`. Player had earned the relationship (`82 >= 80`); departure does not remove earned access.

Failure (any fixture): wrong return value — either permanently locking an artwork the player earned, or granting post-departure windfall access to a relationship that was never built.

**AC-NPC-014 — NPC-3 formula uses `trust_stored`, not `trust_effective`** `BLOCKING`
NPC-3 explicitly requires `trust_stored(npc_id)` for threshold evaluation. This AC verifies that the formula's trust source contract is respected.
Given: a gate with `min_trust: 60`; `trust_stored = 62`; `trust_effective = 54` (session noise has reduced the perceived trust below threshold).
When: `gate_satisfied(gate, artwork_id)` evaluates for a non-departed character.
Then: `trust_ok = true` (`62 >= 60`); gate is satisfied.
Failure: the implementation uses `trust_effective = 54`, returning `false` — a player who accumulated the relationship (`trust_stored = 62`) is blocked from acquisition by a session noise fluctuation. NPC-3 specifies `trust_stored`; use of `trust_effective` is a formula implementation error.
Note: the Acquisition System is responsible for sourcing `trust_stored` from `DialogueMemory` and passing it as input to `gate_satisfied`. The NPC System's responsibility (per NPC-3 formula) is to specify which value is used — this AC tests that the specification is followed.

---

### Cross-System Contracts

**AC-NPC-015 — `get_characters_by_role()` excludes departed characters** `BLOCKING`
Given: three characters have `role: "artist"`, one of whom is permanently departed.
When: `get_characters_by_role("artist")` is called.
Then: only the two non-departed characters are returned.
Failure: the departed character appears — downstream systems would process a character no longer in the narrative.

**AC-NPC-016 — Act-boundary reload does not invalidate in-flight references** `BLOCKING`
Given: the Dialogue System holds a reference to a `CharacterDefinition` while rendering. The Scene/Act System triggers a reload (queued signal, same frame).
When: the reload swaps the catalog entry.
Then: the in-flight reference remains valid for that render call. `get_character()` returns the new definition on the next call.
Failure: the in-flight reference returns null or corrupted data mid-render — portrait load fails or `display_name` is null in the speaker label.
**Test approach (automated)**: The NPC System exposes a read-only `catalog_reload_count: int` property, initialized to 0 and incremented by 1 on every catalog entry reload. (1) Record `initial_count = NpcSystem.catalog_reload_count`. (2) Hold a reference to a `CharacterDefinition` via `get_character(npc_id)`. (3) Queue a catalog reload via the act-transition callback (deferred/queued call). (4) On the next frame: (a) assert `NpcSystem.catalog_reload_count == initial_count + 1` — confirms a reload actually occurred; (b) assert the held reference's `display_name`, `npc_id`, and `trust_baseline` are unchanged from step 2 — confirms reference stability; (c) call `get_character(npc_id)` and assert it returns the updated definition (different field values from the variant, confirming the swap). For step (c) to be non-vacuous, the test must use a variant file with at least one field value known to differ from the base definition (e.g., a changed `interstitial_lines.neutral[0]`). GDScript is single-threaded — the deferred reload executes at a yield point, not mid-function. `catalog_reload_count` is read-only (`int`, no setter); any implementation exposing a public setter is an error — the property is incremented only by the reload mechanism, never by callers.

---

### Save / Load

**AC-NPC-017 — NPC serializer payload contains only runtime-divergent fields** `BLOCKING`
Given: a save is triggered during normal gameplay when NPC "marco" has `is_permanently_departed: true` at runtime and NPC "elena" has `is_permanently_departed: false`.
When: the NPC System's registered `npc_state` serializer is called.
Then: the serializer output contains an entry for "marco" with `is_permanently_departed: true`; no entry appears for "elena" (omit-if-default). No authored `CharacterDefinition` fields (e.g., `trust_baseline`, `npc_consistency`, `interstitial_lines`) appear in the payload.
Proof test for authored fields: load the save file in an environment where all character JSON files have been removed — `get_character()` must return `null` for all characters, confirming authored `CharacterDefinition` data is sourced from JSON only, not the save file.
Failure: `CharacterDefinition` authored fields are written to the save file — a later patch applying updated character JSON would be silently overridden by stale saved data. OR: `is_permanently_departed: true` is omitted from the payload — on reload, "marco" would incorrectly be available.

**AC-NPC-018 — Missing act-variant file at act transition does not crash** `BLOCKING`
Given: the Scene/Act System triggers an act-boundary reload, but no variant file exists at the expected path.
When: the reload is attempted.
Then: the system logs an error naming the act and expected path, retains the previously loaded definition, and does not throw.
Failure: the catalog entry is cleared (character becomes unfindable) or an unhandled exception crashes the act transition.

---

### Asset Validation

**AC-NPC-019 — Portrait asset paths resolve to existing files** `ADVISORY`
Given: a character definition specifies a `portrait_asset_root`.
When: the catalog finishes loading (`_ready()` completes).
Then: all four expected portrait files (`_neutral.webp`, `_warm.webp`, `_cold.webp`, `_guarded.webp`) are confirmed to exist; any missing file generates a named warning log identifying the character ID and missing path.
Failure: a missing portrait file is not detected until the Dialogue System attempts to render it mid-session.

**AC-NPC-020 — `trust_baseline` out-of-range is clamped, not passed through** `BLOCKING`
Given: a character JSON file has `trust_baseline: 150` (above the maximum of 100) or `trust_baseline: -5` (below minimum of 0).
When: the catalog loads.
Then: `get_character(npc_id).trust_baseline` returns `100` (or `0` respectively) and a warning is logged naming the character, field name, and original value.
Failure: the raw out-of-range value is passed through — `DialogueMemory` initializes `trust_stored` from an impossible value (>100 or <0), corrupting all downstream trust calculations.

**AC-NPC-021 — `get_character()` returns `null` for an unknown `npc_id`, never throws** `BLOCKING`
Given: an `npc_id` that does not exist in the catalog.
When: `get_character(unknown_npc_id)` is called.
Then: the function returns `null`. No exception is thrown.
Failure: an exception is thrown — downstream callers (Dialogue System, Artwork System, Acquisition System) that call `get_character()` without defensive try/catch would crash at an unexpected point.

**AC-NPC-022 — Inverted act range produces a skipped window, not an evaluation error** `BLOCKING`
Given: a character has an availability window with `act_min: 5, act_max: 2` (inverted range).
When: the catalog loads.
Then: an assertion fires in debug identifying the character ID and window index; in release, the malformed window is skipped and a warning is logged. The character's remaining valid windows are evaluated normally.
Failure: the malformed window is evaluated (producing unpredictable match behavior), or the catalog load throws.

**AC-NPC-023 — Self-conflicting flag condition produces a permanently suppressed window** `BLOCKING`
Given: a character has an availability window where `required_flag` and `blocked_by_flag` are the same flag ID (e.g., both `"scene_act2_started"`).
When: the catalog loads.
Then: an assertion fires in debug identifying the character ID, window index, and conflicting flag name; in release, the window is treated as permanently suppressed and a warning is logged. The character's remaining windows evaluate normally.
Failure: the window sometimes evaluates to true (when the flag is unset), producing unintended character presence in a state the author intended to be unreachable.

**AC-NPC-024 — `get_characters_at_location()` returns an empty array, not `null`, when no characters are present** `BLOCKING`
Given: a location where no character has an availability window matching the current act and world_state (or all matching characters are departed).
When: `get_characters_at_location(location_id, act)` is called.
Then: the function returns an empty `Array[StringName]`, not `null`.
Failure: the function returns `null` — downstream callers iterating the result without a null-check will crash.

**AC-NPC-025 — `trust_baseline` is correctly provided by the NPC System for first-encounter initialization** `BLOCKING`
Given: character X exists in the catalog with `trust_baseline: 45`.
When: `get_character("X")` is called.
Then: the returned `CharacterDefinition.trust_baseline` equals `45` (not null, not 0, not clamped). The NPC System's responsibility ends here — `DialogueMemory` uses this value to initialize `trust_stored` on first encounter (EC-18).
Failure: `get_character("X").trust_baseline` is null, 0, or an incorrect value — `DialogueMemory` would initialize `trust_stored` from a wrong seed, corrupting all downstream trust calculations for that character.
Note: The full first-encounter gate evaluation behavior (EC-18: "DialogueMemory initializes `trust_stored` from `trust_baseline` on demand") is owned by the Dialogue System and must be tested in the Dialogue System's acceptance criteria, not here.

**AC-NPC-026 — Shadowed availability window (identical or superset) emits a load-time warning** `ADVISORY`
Given: a character has (a) two availability windows with identical `act_min`, `act_max`, `required_flag`, and `blocked_by_flag` (EC-7 identical shadow), OR (b) an earlier window whose act range contains a later window's act range AND whose flag conditions are at least as permissive as the later window's (EC-13 superset shadow).
When: the catalog loads.
Then: a warning is logged identifying the character ID, the shadow type (`"identical"` or `"superset"`), and the indices of both windows. In debug builds, an assertion fires.
Failure: no warning is produced — the permanently dead window is invisible to authors during development, and complex availability bugs go undetected.

**AC-NPC-027 — `angle` structural gate enforced at load time** `BLOCKING`
Given: a character JSON file (a) has no `angle` field, (b) has `angle: ""`, (c) has an `angle` value with no `|` pipe separator, or (d) has an `angle` value where one or both sides of `|` are empty after trimming whitespace.
When: the catalog loads.
Then: an assertion fires in debug; a warning is logged in release identifying the character ID and specific failure (missing field / empty / missing pipe / empty component). The character loads normally in all cases — structurally incomplete characters must remain loadable during development.
Failure: (1) a structurally invalid `angle` loads silently with no detection; (2) the system crashes on a missing `angle`.
Note: the structural gate (`|` present, both components non-empty) is automated (this AC). The editorial gate (Rule 4.3's generative test) is human review at content milestones. Both are required before implementation-ready status. See Rule 4.1.

**AC-NPC-028 — Background asset resolves to an existing file for the authored `background_time_of_day` variant** `ADVISORY`
Given: a character definition specifies a `background_asset_root` and `background_time_of_day`.
When: the catalog finishes loading (`_ready()` completes).
Then: the expected background file (`{background_asset_root}_{background_time_of_day}.webp`) is confirmed to exist; a missing file generates a named warning log identifying the character ID and missing path.
Failure: a missing background file is not detected until the Dialogue System attempts to render it mid-session.

**AC-NPC-029 — `ambient_sfx_palette: null` does not error the Dialogue System** `ADVISORY`
Given: a character definition has `ambient_sfx_palette: null`.
When: the Dialogue System accesses the character definition at session load.
Then: no error or exception is thrown. The Dialogue System proceeds without ambient SFX for this session (no palette is resolved; no Audio System call is made).
Failure: a null `ambient_sfx_palette` causes an exception in the Dialogue System's audio setup path — a field used only for MVP characters without an assigned palette should not be a crash source.

**AC-NPC-030 — `ambient_sfx_palette`, when present, conforms to the naming convention** `ADVISORY`
Given: a character definition has a non-null `ambient_sfx_palette` value.
When: the catalog loads.
Then: the value is `snake_case`, 40 characters or fewer, and non-empty. Any value failing these checks is logged with the character ID and field value.
Failure: a malformed palette identifier reaches the Audio System at runtime, producing a resolution failure that cannot be diagnosed without tracing back to the source character definition.

**AC-NPC-031 — Portrait state threshold constants are correct** `BLOCKING`
Given: the NPC System implementation defines the four portrait state threshold constants used by the Dialogue System.
When: any system reads these constants.
Then: `WARM_ENTER = 65`, `WARM_MAINTAIN = 60`, `COLD_ENTER = 25`, `COLD_MAINTAIN = 30`. No other values are authoritative.
Failure: any constant differs from these values — the Dialogue System's hysteresis implementation would diverge from the GDD spec, producing incorrect portrait state behavior for all characters.
Note: This GDD owns the threshold values (per AC Ownership Rule). The behavioral tests — that the Dialogue System correctly uses these thresholds to implement enter/maintain/revert hysteresis — belong in the Dialogue System GDD. Those tests must cross-reference this AC.

**AC-NPC-032 — Portrait hysteresis behavior** *(relocated to Dialogue System GDD)*
The tests for warm-enter, warm-maintain, cold-enter, and cold-maintain hysteresis behavior were moved to the Dialogue System GDD. Per the AC Ownership Rule, hysteresis implementation tests exercise Dialogue System logic and belong in that GDD, which must reference the authoritative thresholds from AC-NPC-031. The Dialogue System GDD must include these tests before the portrait system is marked implementation-ready.

**AC-NPC-033 — `act_min: 0` is treated as a malformed window and skipped** `BLOCKING`
Given: a character has an availability window with `act_min: 0` (below the minimum of 1).
When: the catalog loads.
Then: an assertion fires in debug identifying the character ID and window index; in release, the window is skipped and a warning is logged. The character's remaining valid windows evaluate normally.
Failure: the window is evaluated (a window where `act_in_range` evaluates `current_act >= 0` is always true, making the character permanently available in every act regardless of authoring intent) — or the catalog load throws.

**AC-NPC-034 — `OutboundContactPredicate` with `act_min: 0` is treated as malformed and permanently inactive** `BLOCKING`
Given: a character has an `outbound_trigger` with `act_min: 0` (below the minimum of 1).
When: the catalog loads.
Then: an assertion fires in debug identifying the character ID; in release, the predicate is treated as permanently inactive (outbound trigger never fires) and a warning is logged. The character's other data loads normally.
Failure: the predicate is evaluated with `act_min: 0` — making the trigger potentially active from a non-existent game state — or the catalog load throws. Consistent validation across all predicate types (`AvailabilityWindow` and `OutboundContactPredicate`) is required. Equivalent to AC-NPC-033.

**AC-NPC-035 — `guarded` portrait priority behavior** *(relocated to Dialogue System GDD)*
The behavioral tests for `guarded`-overrides-cold, `guarded`-overrides-warm, and `guarded`-overrides-neutral portrait priority belong in the Dialogue System GDD. Per the AC Ownership Rule, portrait state evaluation — including TL-locked choice detection and priority resolution — is Dialogue System logic. The NPC System's contribution is the definition of the `guarded` state and the TL-locked choice definition in the portrait states table; both are authored data-contract items, not runtime evaluation tests.

The Dialogue System GDD must include priority tests for all four `guarded`-vs-other-state combinations before the portrait system is marked implementation-ready. Those tests must cross-reference the `guarded` state definition and the TL-locked choice definition in this GDD's portrait states table. The data-contract test for threshold constants (AC-NPC-031) remains in this GDD.

## Open Questions

**OQ-1 — Departure authoring mechanism and tooling** *(RESOLVED — 2026-04-25)*
**Decision**: Option (a) — separate file per variant named `[npc_id]_act[N].json` (e.g., `marco_ruiz_act3.json`). Full convention documented in Rule 7.1. This decision cascades into the Scene/Act System GDD (reload trigger mechanism must reference this path convention) and the content pipeline tooling spec. Must be documented in the Scene/Act GDD before that system is authored.

**OQ-2 — `angle` field quality gate enforcement** *(RESOLVED — 2026-05-02)*
**Decision**: Option (c) + editorial review. Structural format convention `[want] | [behavioral expression]` enforced at catalog load time as a minimum automated gate (see `angle` field spec, Rule 4.1, AC-NPC-027). The structural gate checks for the pipe separator and non-empty components — CI-checkable. The editorial gate (Rule 4.3's generative test: "could this angle produce a scene I haven't written yet?") remains a human judgment applied by Narrative Director review at content milestones. Neither gate alone is sufficient; both are required before a character is implementation-ready.

**OQ-3 — `ambient_sfx_palette` resolution and audio pipeline**
The character definition owns a palette identifier; the Audio System resolves it to actual audio assets. The Audio System GDD has not been authored. The palette format, registration mechanism, and how the Dialogue System accesses it at session load must be specified in the Audio System GDD. If the Audio System is not in MVP scope, `ambient_sfx_palette` must be nullable for MVP and the Dialogue System must not require it. *Owner: Audio System GDD.*

**OQ-4 — Reputation System: do departed characters contribute to the reputation score? — RESOLVED 2026-10-22**
Resolved in `reputation-system.md` Core Rule 3: a permanently departed character keeps contributing their last `trust_stored` (the scene remembers them); departure neither removes them from the pool nor applies a departure-event delta. *(Flagged from Edge Case EC-CSB-04.)*

**OQ-5 — Show Outcome System: do departed artists participate in `npc_reactions` resolution?**
An artwork's `npc_reactions` list may include a character who departed before the show. The Show Outcome GDD must specify: is the departed character's authored reaction stance applied (their opinion was already formed), ignored (they're not present), or weighted differently (absence is itself a reaction)? This is a meaningful design choice — a patron noticing the artist isn't present changes how the work is received. *(Flagged from Edge Case EC-CSB-05.)*

**OQ-6 — In-scene character sprite asset spec**
The Visual/Audio Requirements section specifies portrait and background assets. In-scene character sprites — the character visible on the location screen before the player initiates dialogue — are referenced in the UI Requirements but their path convention, format, and directory placement are not specified here. Options: (a) covered by the Location/Navigation System GDD, (b) a sub-spec of the character asset delivery spec (path analogous to portraits). Must be resolved before the Location/Navigation System GDD is authored.

**OQ-7 — Advance warning before permanent departure**
**Design constraint (mandatory)**: The player must receive a signal before a character's permanent departure. Departure without any prior signal is a creative failure — the absence must feel like a loss, not a system error, and losses only land when the player could see them coming. The form is flexible (a tonal shift in `interstitial_lines` in the act before departure, a specific dialogue flag, a location change, a narrative beat), but the requirement that *some signal exists* is non-negotiable.

This GDD does not own the mechanism. The Scene/Act GDD and Dialogue System GDD must each specify their contribution to the advance-warning pattern, and both GDDs' Dependencies sections must reference this constraint before those GDDs are marked design-complete. *Owner: Scene/Act GDD + Dialogue System GDD.*
