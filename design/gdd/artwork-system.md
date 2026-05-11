# Artwork System

> **Status**: Approved
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-04-24
> **Implements Pillar**: Pillar 2 — The Loft Tells Your Story

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`
> Central data catalog for all artworks. Hand-authored JSON. Single read API. Only Layer C runtime state mutates. 9+2 ownership states. Progressive discovery gates access. Cursed artworks trigger at first show.

## Overview

The Artwork System is the game's central data catalog. Every piece of art in the world — from a rolled canvas in a Bronx squat to a framed photograph in a Chelsea hallway — is an `ArtworkItem` object with a fixed identity and a dynamic state that changes as the player scouts, acquires, and hangs it.

Each artwork carries two kinds of data: *permanent attributes* set at design time (artist NPC ID, artistic movement, visual asset reference, authored description, base asking price, and social metadata defining which characters care about it and why), and *runtime state* tracking who currently owns the piece and where it is (unclaimed at its origin location, in the player's possession, or hung on a specific wall slot in the loft). The catalog is hand-authored — no artwork is procedurally generated. Every piece has a specific identity, a story behind how it was made, and consequences for who gets to hang it.

The system provides a single read API to all dependent systems: given an artwork ID, return its full data. Nothing writes to an artwork's permanent attributes after game start. Only ownership state changes — and only via the Acquisition System (scouting and acquiring) and the Loft/Wall Arrangement System (hanging and removing).

## Player Fantasy

**The emotional promise of engaging with an artwork.**

You are the person in the room who notices. Everyone else is looking at the artist's clothes, or the rent on the studio, or whether the dealer is taking the meeting — you're looking at the canvas. And something in your gut, the part of you that reads a painting before your brain catches up, says *this one matters*. You don't always know why. You're not always right. But the moment of recognition — of seeing something before the scene, before the critics, before the uptown money — is the feeling this system exists to deliver.

**The anchor moment**: You examine a piece leaning against a radiator in a Bronx squat at 2am. The description isn't a spec sheet; it's a sensory notice. *"It's a cop car on fire. Or a church. It's hard to tell which and I think that's the point. He spent his last twelve bucks on the red."* The artist isn't pitching it. The dealer isn't in the room. You're the one deciding this matters. That decision — quiet, unhedged, unverified — is the core of the fantasy.

**What each piece carries**: Every artwork in the catalog is a specific object with a specific history — who made it, what it cost them, what movement it belongs to, and which people in your social world already have an opinion about it. You don't see this as a data sheet. You see it as a painting with voices around it: *Marco's girlfriend posed for the face on the left. Joaquin calls it a sellout. The critic from the Voice hasn't seen it but already hates it on principle.* The piece is never just a piece — it's a piece plus the scene's reaction to it, and acquiring it is picking a side.

**The risk under the recognition**: The 1980s downtown art world believed in things. Kabbalah, voodoo, Warhol's spiritual cadence, Basquiat's SAMO scripture — mysticism wasn't a joke to the people living in it. Some pieces in the catalog carry weight that can't be explained by taste or markup. You might acquire something that looks, by your eye, like a discovery — and find out later that the piece has a reputation the artist never told you about. The insider's eye is earned, not assumed. Sometimes the painting sees you.

**What the player should feel**:
- At first sight: *"I know what this is."*
- At acquisition: *"I'm putting my name on this."*
- On the wall: *"This is what I saw."*
- When it goes wrong: *"Okay. That's the scene. I'll learn."*

**What the player should NOT feel**:
- *"I need to check the optimal acquisition."* (The system does not rank pieces. There is no correct answer.)
- *"I missed the good one."* (Every piece has value to someone — there is no objective "best.")
- *"The game is telling me what to like."* (The player's taste is the authority. The catalog offers voices; it never overrides them.)

**Design test**: When authoring a new `ArtworkItem`, ask: *does the inspect description make the player feel recognition, or does it read like a museum label?* If it reads like a label, rewrite until it reads like a sensory notice from someone who was in the room when it was made.

## Detailed Design

### Core Rules

1. Every acquirable piece of art is an `ArtworkItem` — a data object with three layers: **Permanent Identity** (authored JSON, never changes), **Social Metadata** (authored JSON, nested, read by systems but never shown raw to the player), and **Runtime State** (changes during play, serialized by Save/Load). The catalog is hand-authored. No artwork is procedurally generated.

2. Permanent Identity and Social Metadata are immutable after game start. Only Runtime State fields change during play.

3. Every `ArtworkItem` begins with `discovery_state: UNKNOWN` and `ownership_state: UNCLAIMED`. No artwork appears in any player-facing list until an authored event changes its discovery state.

4. Discovery is a **three-stage progressive reveal**. `inspect_description` and `asking_price` are locked until `SCOUTED_IN_PERSON`. Social metadata fields are never exposed in any UI — they are read only by systems (Show Outcome, Reputation, Dialogue).

5. The Artwork System exposes one read API: `get_artwork(id: String) -> ArtworkItem`. Write access is restricted by field:

   | Field Group | Only Written By |
   |---|---|
   | `ownership_state` | Acquisition System, Loft/Wall Arrangement, Transport System |
   | `discovery_state` | Acquisition System (scouting events) |
   | `wall_slot_id`, `hung_in_act` | Loft/Wall Arrangement *(X-LW-2: `hung_in_act` pending addition to Layer C)* |
   | `current_location` | Transport System (delivery), Scene/Act System (debt collection) |
   | `price_paid`, `acquired_in_act` | Acquisition System |
   | `market_value` | Economy System |
   | `curse_revealed`, `curse_triggered` | Show Outcome System |

6. **Shows are discrete events, not artwork states.** An artwork in `OWNED_DISPLAYED` state is on the wall continuously — between shows, during shows, and after shows. When the player schedules a show, the Show Outcome System takes a snapshot of all currently `OWNED_DISPLAYED` artworks and calculates outcomes from that snapshot. The artwork does not change state during a show. Between shows, NPCs visiting the loft can see displayed works, comment on them, and initiate informal deals.

7. Informal sales (`OWNED_DISPLAYED → SOLD`) can be initiated at any time an artwork is displayed — during a loft visit, at a social event where a visitor has seen the piece, or during a show's opening night. No distinct show-night state is required.

8. Artworks are **never deleted from the catalog**. `SOLD` and `LOST_DEBT` artworks remain as records — NPC dialogue can reference pieces the player no longer owns ("I heard you sold Marco's cop car to that uptown collector").

9. A cursed artwork (`cursed: true`) triggers a **deniable NPC remark** the first time it enters `OWNED_DISPLAYED` state. An NPC visiting the loft makes an offhand comment ("Something about that one. I can't place it. Keep the lights on.") — authored per piece, never explicit. The `curse_effects` fire at the first Show Outcome calculation that includes the piece. `curse_revealed` is then set `true` and the UI shows a subtle indicator on the piece's inspect panel. A cursed piece kept in `OWNED_STORAGE` does not trigger effects.

10. Multiple cursed pieces in one show apply curse effects additively. Show Outcome score cannot fall below a defined floor (Pillar 4 — wrong choices complicate, never block).

11. Between a completed deal and the artwork arriving at the loft, the piece is in `IN_TRANSIT` state — owned in principle, not yet in the player's possession. The Transport System resolves the outcome: successful delivery (`OWNED_STORAGE`), damaged delivery (`OWNED_STORAGE` with `market_value` penalty), or failed delivery (`LOST_TRANSIT`). The player is not automatically refunded on transit failure — financial recovery depends on the authored encounter with the transporter and the player's relationship with them.

12. `LOST_TRANSIT` is a terminal state. The piece is gone but stays in the catalog as a record for narrative callbacks ("The cop car canvas never made it. Marco never forgave you for using that guy."). No automatic recovery; a future authored scene may provide a recovery path.

13. If the game is saved while an artwork is in `NEGOTIATING` state, on load it reverts to `SCOUTED_IN_PERSON` (ownership: `UNCLAIMED`). The negotiation dialogue restarts from the beginning. Artworks in `IN_TRANSIT` state persist across saves — the transport job resumes on load.

12. `market_value` begins equal to `asking_price`. It is modified by Show Outcome events. `market_value` is never shown to the player directly — it drives NPC dialogue and any collector or curator offers generated against it.

---

### ArtworkItem Schema

**Layer A — Permanent Identity** *(authored in JSON, immutable after load)*

| Field | Type | Range / Options | Read By |
|---|---|---|---|
| `id` | String | unique slug, e.g. `"marco_cop_car_1986"` | All systems |
| `title` | String | 1–80 chars | UI, Show Outcome |
| `artist_id` | String | must match NPC id | Acquisition, UI, Show Outcome |
| `movement` | String (enum) | `neo_expressionist`, `graffiti`, `photo_realist`, `no_wave`, `conceptual`, `outsider` | Show Outcome, Reputation |
| `act_available` | int | 1–5 | Acquisition (gates discovery tips) |
| `asking_price` | int | $50–$50,000 (1980s USD) | Acquisition, Economy, UI |
| `minimum_price` | int | ≤ `asking_price`; never shown to player | Acquisition (deal floor check) |
| `dimensions` | `{w: int, h: int}` | w: 1–4, h: 1–4 wall slot units | Loft/Wall |
| `origin_location_id` | String | must match a location id | Acquisition, Scouting |
| `visual_asset` | String | texture resource path | Loft/Wall, UI |
| `inspect_description` | String | 40–200 word sensory notice; locked until `SCOUTED_IN_PERSON` | UI |
| `short_label` | String | 1–8 words; shown in `SCOUTED_REMOTE` state | UI |

**Layer B — Social Metadata** *(authored in JSON, immutable; never exposed raw in UI)*

| Field | Type | Range / Options | Read By |
|---|---|---|---|
| `thematic_tags` | String[] | 2–5 tags from controlled vocabulary | Show Outcome |
| `npc_reactions` | `{npc_id, stance, reason}`[] | stance: `love / respect / neutral / cool / hostile`; reason: tag string used by Dialogue System | Show Outcome, Dialogue |
| `controversy_level` | int | 0–3 (0 = safe → 3 = incendiary) | Show Outcome, Reputation |
| `commercial_appeal` | int | 0–3 (0 = unsaleable → 3 = uptown-bait) | Show Outcome, Economy |
| `street_cred` | int | 0–3 (0 = sellout → 3 = legend) | Reputation |
| `artist_relationship_gate` | `{npc_id: String, min_trust?: int, required_flag?: String}` or null | Gate object controlling acquisition access. `npc_id` references the artist's catalog entry; `min_trust` (optional) is the minimum `trust_stored` threshold that must be met; `required_flag` (optional) is a per-NPC `DialogueMemory` flag that must be set. Both conditions AND-joined when present. Set to `null` for no gate. Full evaluation spec: NPC/Character System GDD Rule 6 and Formula NPC-3. | Acquisition |
| `cursed` | bool | true / false | Show Outcome |
| `curse_effects` | `{effect_type, magnitude, trigger_condition, target_npc_id?}`[] | empty array if not cursed | Show Outcome, Economy, Scene/Act |
| `arrangement_clue` | `ArrangementClue` or null | Default: `null` | Optional embedded arrangement clue. When non-null and the piece is `OWNED_DISPLAYED`, the Loft/Wall System reveals `ArrangementClue.inspect_reveal_text` in the artwork inspect panel. `ArrangementClue` type definition: Loft/Wall Arrangement GDD Schema LW-S3. *(X-LW-3, 2026-05-10)* |

**Thematic tag vocabulary** (controlled — no ad-hoc tags permitted): `identity`, `violence`, `money`, `race`, `faith`, `decay`, `transcendence`, `sex`, `power`, `nostalgia`, `community`, `commodification`

**Curse effect reference:**

| `effect_type` | Effect | Surfaced To Player As |
|---|---|---|
| `reputation_damage` | Reduces show reputation score by magnitude × tuning constant | Worse show outcome text |
| `forced_break` | Prevents shows and acquisitions for magnitude narrative beats | In-world event (exhaustion, break-in, bureaucracy) |
| `debt_increase` | Adds debt equal to magnitude × tuning constant (USD) | In-world event (unexpected bill, storage demand) |
| `npc_relationship_damage` | Reduces relationship with `target_npc_id` by magnitude | That NPC's dialogue grows cooler |
| `show_score_penalty` | Direct Show Outcome penalty | Worse critical / commercial outcome text |

`trigger_condition` values: `on_show_reveal` (fires once at first show), `per_show_displayed` (fires every show the piece appears in), `on_acquisition` (rare — hurts the moment the player owns it)

**Layer C — Runtime State** *(serialized by Save/Load; mutates during play)*

| Field | Type | Initial Value | Written By |
|---|---|---|---|
| `discovery_state` | String (enum) | `UNKNOWN` | Acquisition System (scouting events) |
| `ownership_state` | String (enum) | `UNCLAIMED` | Acquisition System, Loft/Wall |
| `current_location` | `StringName` | `origin_location_id` | Acquisition System (delivery), Scene/Act System (debt collection) |
| `wall_slot_id` | `StringName` | `&""` | Loft/Wall Arrangement |
| `price_paid` | int or null | null | Acquisition System |
| `market_value` | int | = `asking_price` | Economy System |
| `acquired_in_act` | int or null | null | Acquisition System |
| `curse_revealed` | bool | false | Show Outcome System |
| `curse_triggered` | bool | false | Show Outcome System |
| `hung_in_act` | `int` | `0` | Loft/Wall Arrangement System *(X-LW-2, 2026-05-10)* — act when this piece was most recently placed in a slot. `0` = never displayed or cleared on removal. Distinct from `PlacementSlot.hung_in_act` (which records when the slot was last filled). |

---

### States and Transitions

**Discovery States**

| State | What the Player Sees | How Entered |
|---|---|---|
| `UNKNOWN` | Nothing — piece absent from all UI lists | Default at game start |
| `SCOUTED_REMOTE` | `short_label` + artist name + location only; `inspect_description` and price locked | Authored dialogue event fires `artwork_scouted_remote(id)` |
| `SCOUTED_IN_PERSON` | Full `inspect_description` and `asking_price` revealed; acquisition unlocked | Player uses examine verb on artwork at its `origin_location_id` |

**Ownership States and Transitions**

| From | To | Trigger | Triggering System | Side Effects |
|---|---|---|---|---|
| — | `UNCLAIMED` | Game start / catalog load | Artwork System | All pieces begin here |
| `UNCLAIMED` | `NEGOTIATING` | Player initiates deal dialogue | Acquisition System | Economy System enters price negotiation |
| `NEGOTIATING` | `IN_TRANSIT` | Deal agreed, transport arranged | Acquisition System | `price_paid` set; artist NPC trust delta fires; Transport System creates job |
| `NEGOTIATING` | `UNCLAIMED` | Deal rejected or player walks | Acquisition System | No change; re-initiatable later |
| `NEGOTIATING` | `UNCLAIMED` (on load) | Save/Load restores from `NEGOTIATING` | Save/Load System | Negotiation restarts from beginning |
| `IN_TRANSIT` | `OWNED_STORAGE` | Transport resolves successfully | Transport System | Artwork arrives at loft; available to hang |
| `IN_TRANSIT` | `OWNED_STORAGE` (damaged) | Transport arrives but piece is damaged | Transport System | `market_value` penalty applied; inspect description may note damage |
| `IN_TRANSIT` | `LOST_TRANSIT` | Transport fails — theft, loss, or no-show | Transport System | Piece gone; stays in catalog as record; artist trust damage; financial recovery via authored transporter encounter |
| `OWNED_STORAGE` | `OWNED_DISPLAYED` | Player hangs piece on wall slot | Loft/Wall | `wall_slot_id` set; if cursed and first display → deniable NPC remark fires |
| `OWNED_DISPLAYED` | `OWNED_STORAGE` | Player removes piece from wall | Loft/Wall | `wall_slot_id` cleared; curse dormant while in storage |
| `OWNED_STORAGE` or `OWNED_DISPLAYED` | `SOLD` | Player agrees to informal or formal sale (loft visit, social event, show opening) | Acquisition System | Economy writes sale delta; piece stays in catalog as inactive record |
| `OWNED_STORAGE` or `OWNED_DISPLAYED` | `LOST_DEBT` | Debt collection event fires | Scene/Act System | Piece removed from player inventory; `current_location` = creditor NPC id; reputation effect |
| `LOST_DEBT` | `OWNED_STORAGE` | Player recovers piece (authored recovery scene) | Acquisition System | Re-acquired at authored recovery price |
| `UNCLAIMED` | `LOST_UNREACHABLE` | Origin location permanently locked by act progression | Scene/Act System | Removed from acquirable set; UI no longer surfaces as available |

---

### Interactions with Other Systems

| System | Reads From Artwork | Writes To Artwork |
|---|---|---|
| **Acquisition System** | `asking_price`, `minimum_price`, `artist_id`, `origin_location_id`, `discovery_state`, `artist_relationship_gate`, `market_value` (for informal offer generation) | `ownership_state`, `discovery_state`, `price_paid`, `acquired_in_act` |
| **Loft / Wall Arrangement** | `dimensions`, `visual_asset`, social metadata (visitor reactions when loft is open) | `wall_slot_id`, `ownership_state`, `hung_in_act` (X-LW-2) |
| **Show Outcome System** | Snapshot of all `OWNED_DISPLAYED` artworks at show time: `thematic_tags`, `npc_reactions`, `controversy_level`, `commercial_appeal`, `street_cred`, `cursed`, `curse_effects` | `curse_revealed`, `curse_triggered`; triggers `market_value` update via Economy |
| **Economy System** | `asking_price`, `price_paid`, `commercial_appeal` | `market_value` |
| **Dialogue System** | `ownership_state` and `discovery_state` indirectly via world_state flags set after acquisition | Nothing directly |
| **NPC / Character System** | `artist_id` (links artwork to character record) | Nothing |
| **Social Events System** | `market_value`, `npc_reactions` (to surface informal interest from attending NPCs), `curse_revealed` | Nothing — triggers Acquisition System sell path if deal agreed |
| **UI System** | `title`, `short_label`, `inspect_description` (if `SCOUTED_IN_PERSON`), `artist_id`, `dimensions`, `price_paid`, `curse_revealed` | Nothing |
| **Save / Load System** | All Layer C runtime state fields | All Layer C runtime state on load |

## Formulas

### Formula 1: Asking Price Derivation

Content authoring guideline — used by writers when creating new artwork JSON files to keep prices consistent across acts. Not computed at runtime.

```
asking_price = tier_base_price × act_price_multiplier
```

| Variable | Type | Range | Description |
|----------|------|-------|-------------|
| `tier_base_price` | int | $50–$10,000 | Base price for the artwork's artist status tier (see tier table) |
| `act_price_multiplier` | float | 1.0–3.0 | Inflation factor as the downtown scene heats up |

**Artist Status Tiers:**

| Tier | Artist Status | `tier_base_price` Range | Narrative Feel |
|------|--------------|------------------------|----------------|
| Raw | Zero reputation, unknown outside their block | $50–$150 | "I want this off my wall" |
| Rising | Word-of-mouth buzz, scene is paying attention | $250–$600 | "You heard about me, right?" |
| Established | Critics have written about them | $800–$2,000 | *Vertical Slice+* |
| Blue-chip adjacent | Uptown money is circling | $3,000–$10,000 | *Alpha+* |

**Act Price Multipliers:**

| Act | Multiplier | Rationale |
|-----|-----------|-----------|
| 1 | 1.0× | Scene is undiscovered; prices are raw |
| 2 | 1.3× | Word is getting out |
| 3 | 1.7× | Gallery press has noticed |
| 4 | 2.2× | Uptown money is interested |
| 5 | 3.0× | The scene has been found |

**Output range:** $50 (Raw, Act 1) to $30,000 (Blue-chip adjacent, Act 5)

**Minimum price:**
```
minimum_price = floor(asking_price × MINIMUM_PRICE_RATIO)
```
`MINIMUM_PRICE_RATIO` default = 0.65. The artist will not accept less than 65% of asking price. Never shown to the player — revealed through dialogue (artist goes cold, offended, or walks).

**Example:** Rising artist, Act 2. `asking_price = $400 × 1.3 = $520`. `minimum_price = floor(520 × 0.65) = $338`.

---

### Formula 2: Market Value Update

Applied by the Economy System to each artwork in a show's snapshot after Show Outcome resolves.

```
market_value_new = clamp(
    market_value_current × show_value_multiplier,
    MARKET_VALUE_FLOOR,
    asking_price × MARKET_VALUE_CAP_RATIO
)
```

| Variable | Symbol | Type | Range | Description |
|----------|--------|------|-------|-------------|
| `market_value_current` | V | int | ≥ $10 | Artwork's value before this show |
| `show_value_multiplier` | M | float | 0.4–1.5 | Provided by Show Outcome System per show result tier |
| `MARKET_VALUE_FLOOR` | F | int | $10 | Minimum value; a piece never becomes worthless on paper |
| `MARKET_VALUE_CAP_RATIO` | C | float | 10.0 | Market value cap as multiple of original `asking_price` |

**Show Value Multipliers** (authored by Show Outcome System):

| Show Result Tier | `show_value_multiplier` |
|-----------------|------------------------|
| Critically acclaimed | 1.3–1.5× |
| Well-received | 1.1–1.2× |
| Mediocre / unremarkable | 0.95–1.05× |
| Failed show | 0.7–0.85× |
| Cursed piece present | Additional ×0.6, stacks with show multiplier |

**Output range:** $10 floor to `asking_price × 10` cap.

**Example (normal):** Rising piece, `asking_price = $400`, `market_value_current = $400`. Well-received show, multiplier 1.15. `market_value_new = clamp(400 × 1.15, 10, 4000) = $460`. Collector informal offer at next loft visit generated around this figure.

**Example (cursed):** Same piece, cursed, first show. Mediocre show (multiplier 1.0). Curse stacks ×0.6. `market_value_new = clamp(400 × 1.0 × 0.6, 10, 4000) = $240`. Piece's hidden reputation drops quietly before anyone knows why.

## Edge Cases

- **If the origin location is permanently locked by act progression while an artwork is `UNCLAIMED`**: the piece transitions to `LOST_UNREACHABLE`. The UI removes it from any "heard about" lists. An NPC may reference it in dialogue as something that slipped through ("I heard there was a piece up at 138th before the squat got cleared — you never got there in time.").

- **If a debt collection event fires while an artwork is `OWNED_DISPLAYED`**: the Show Outcome System uses a snapshot taken at show-start. If debt collection fires during an active show, the piece is still counted in that show's outcome (snapshot already taken). After the show resolves, the piece transitions to `LOST_DEBT`.

- **If two or more cursed pieces appear in the same show**: each `curse_effects` array applies independently and additively. Multiple `reputation_damage` effects fire separately. Show Outcome score cannot drop below the authored floor — the narrative result is "disaster," not "you lose the loft" (Pillar 4).

- **If a cursed piece is removed from the wall before a show**: the deniable NPC remark already fired on first display. `curse_revealed` remains `false` until the piece appears in a show. The curse fires at the *first show* that includes it, regardless of how many times it has been hung and removed in the interim.

- **If an artist NPC departs the narrative permanently**: artworks by that artist do not change state. `artist_id` is retained for narrative callbacks ("You own a piece by him — before he left."). `artist_relationship_gate` evaluation on unacquired pieces uses the **conditional bypass** defined in NPC/Character System Rule 6.4 and Formula NPC-3: `required_flag` conditions are unconditionally bypassed (the dialogue paths that would set them are gone); `min_trust` is bypassed only if `trust_stored(npc_id) >= gate.min_trust` at evaluation time. A player who never built the relationship before the artist departed cannot acquire trust-gated works post-departure. The gate is not fully unlocked on departure — relationship investment is still required for pieces that demanded it.

- **If a piece is acquired informally at a social event or loft visit rather than at `origin_location_id`**: the state machine is unchanged. `origin_location_id` records where the piece *came from*, not where it was acquired. The informal acquisition still transitions through `NEGOTIATING → OWNED_STORAGE`.

- **If `market_value` update would push value below `MARKET_VALUE_FLOOR`**: clamp to $10. The piece remains in the catalog, remains hangable, and NPCs may comment on its collapse in value ("That thing is worthless now, you know that.").

- **If the player saves while `discovery_state` is `SCOUTED_REMOTE`**: discovery state persists from save data correctly. The piece remains in the "heard about" list on reload. The player can still seek out the artwork's location independently of the NPC who originally gave the tip.

- **If `minimum_price` is authored greater than `asking_price`** (data error): the Artwork System logs an error at load time and clamps `minimum_price` to equal `asking_price`. The negotiation proceeds with no room to bargain — the artist's price is fixed.

## Dependencies

| System | Direction | Interface |
|--------|-----------|-----------|
| **Acquisition System** | Depends on Artwork | Reads `asking_price`, `minimum_price`, `artist_id`, `origin_location_id`, `discovery_state`, `artist_relationship_gate`, `market_value` (informal offer generation); writes `ownership_state`, `discovery_state`, `price_paid`, `acquired_in_act` |
| **Transport System** | Depends on Artwork | Reads `ownership_state` (expects `IN_TRANSIT`), `origin_location_id`, `dimensions`; writes `ownership_state` (`OWNED_STORAGE` or `LOST_TRANSIT`), `market_value` (damage penalty) |
| **Loft / Wall Arrangement** | Depends on Artwork | Reads `dimensions`, `visual_asset`, social metadata for visitor reactions; writes `wall_slot_id`, `ownership_state`, `hung_in_act` (X-LW-2 pending). Does NOT write `current_location` — that field is set by Transport System on delivery and by Scene/Act System on debt collection. |
| **Show Outcome System** | Depends on Artwork | Reads snapshot of all `OWNED_DISPLAYED` artworks at show time: `thematic_tags`, `npc_reactions`, `controversy_level`, `commercial_appeal`, `street_cred`, `cursed`, `curse_effects`; writes `curse_revealed`, `curse_triggered`; triggers `market_value` update via Economy |
| **Show Organization System** | No direct dependency | Show Organization inputs (catering, performance, champagne quality) feed Show Outcome alongside artwork data but do not read or write any `ArtworkItem` fields |
| **Economy System** | Depends on Artwork | Reads `asking_price`, `commercial_appeal`; writes `market_value` after show resolution |
| **Social Events System** | Depends on Artwork | Reads `market_value`, `npc_reactions` to surface informal purchase interest from visiting NPCs; triggers Acquisition sell path if deal agreed |
| **UI System** | Depends on Artwork | Reads `title`, `short_label`, `inspect_description` (gated by `discovery_state`), `artist_id`, `dimensions`, `price_paid`, `ownership_state`, `curse_revealed` |
| **Save / Load System** | Depends on Artwork | Serializes/deserializes all Layer C runtime state via `register_serializer("artwork_catalog", serialize, deserialize)` (per ADR-0002) |
| **Dialogue System** | Soft dependency | Reads artwork acquisition state indirectly via world_state flags; `npc_reactions[reason]` tag string used to route Dialogue System branch selection |
| **NPC / Character System** | Soft dependency | `artist_id` links artworks to character records; system undesigned — interface provisional |
| **Scene / Act System** | Soft dependency | Fires `LOST_UNREACHABLE` transition when locations lock; owns `world_state` that carries acquisition callback flags for Dialogue |

## Tuning Knobs

| Knob | Default | Safe Range | Gameplay Effect |
|------|---------|------------|-----------------|
| `MINIMUM_PRICE_RATIO` | `0.65` | `0.50 – 0.85` | Floor on negotiated price as fraction of `asking_price`. Lower → more negotiating room, deal-making feels flexible. Higher → prices stiff, acquisition is more expensive and tense. Do not set above 1.0. |
| `MARKET_VALUE_FLOOR` | `$10` | `$5 – $50` | Minimum `market_value` after any downward update. Prevents pieces becoming worthless. Lower → cursed or bombed pieces can crater; higher → softens show failure consequences. |
| `MARKET_VALUE_CAP_RATIO` | `10.0` | `5.0 – 20.0` | Maximum `market_value` as a multiple of `asking_price`. Controls upside on a breakout piece. Lower → caps the fantasy of discovery; higher → allows legend-tier outcomes. |
| `ACT_PRICE_MULTIPLIER_ACT_1` | `1.0×` | `0.8× – 1.2×` | Baseline price multiplier for Act 1. Adjusts overall economy entry difficulty. |
| `ACT_PRICE_MULTIPLIER_ACT_2` | `1.3×` | `1.1× – 1.8×` | Act 2 price escalation. How quickly the market heats up. |
| `ACT_PRICE_MULTIPLIER_ACT_3` | `1.7×` | `1.4× – 2.2×` | Act 3 pressure. By this point, good pieces should feel expensive. |
| `ACT_PRICE_MULTIPLIER_ACT_4` | `2.2×` | `1.8× – 3.0×` | Act 4 escalation. Serious collectors are paying attention. |
| `ACT_PRICE_MULTIPLIER_ACT_5` | `3.0×` | `2.0× – 3.0×` | Late-game ceiling. Trophy acquisitions cost real money. Cap is 3.0× — enforced by scene-act.md @export_range. |
| `CURSE_MAGNITUDE_SCALE` | `1–3` | `1–5` | Severity steps for each `curse_effects[]` entry. Magnitude 1 is embarrassing; 3 is financially damaging. Values above 3 risk Pillar 4 violation (frustrating rather than funny). |
| `STARTING_CASH` | `$400` | `$200 – $800` | Player's cash at game start. $400 creates a "pick 2 of 3" tension in Act 1. Lower → more constrained, acquisition feels urgent. Higher → eases early friction, reduces stakes. |
| `THEMATIC_TAGS_PER_PIECE` | `2–4` | `1–5` | Authored range of `thematic_tags[]` entries per artwork. Fewer tags → cleaner show curation decisions. More tags → richer NPC reaction possibilities but curating a thematic show becomes easier. |

**Safe range notes**:
- `MINIMUM_PRICE_RATIO` above `0.85` collapses negotiation into a formality — avoid unless testing a hardline market scenario.
- `CURSE_MAGNITUDE_SCALE` above 3 should not be used without an authored recovery path (forced break or debt with known repayment window). Unrecoverable negative states violate Pillar 4.
- Act multipliers must maintain a strictly ascending sequence: Act 1 < Act 2 < Act 3 < Act 4. Flat or descending sequences break the economic pressure curve.

## Visual/Audio Requirements

*The Artwork System is a data layer. Its visual and audio requirements are constraints on how other systems must present ArtworkItems — not features the system itself renders.*

**Visual requirements (enforced by UI System and Loft/Wall Arrangement):**
- Every ArtworkItem must have a `visual_asset` reference to a 2D sprite or texture resource. The asset must be loadable before an artwork can be displayed in the loft or on the inspect panel.
- Artwork must be displayed at authored `dimensions {w, h}` scale in the loft view. Scaling to fit a wall slot is the Loft/Wall system's responsibility, but the source aspect ratio must be preserved.
- `curse_revealed = true` pieces may display a subtle authored visual cue (e.g., a slight color grade or overlay). The cue must be authored per-piece (asset reference in Layer B) — the Artwork System does not generate visual states procedurally.
- In-transit pieces (`ownership_state = IN_TRANSIT`) show a placeholder or "awaiting delivery" state in the loft view — no artwork texture is displayed.

**Audio requirements (enforced by Audio System):**
- No audio is owned by the Artwork System. The system emits state-change signals; the Audio System subscribes and plays appropriate cues.
- Minimum audio events to support: `artwork_discovered` (UNKNOWN → any scouted state), `artwork_acquired` (any → OWNED_STORAGE), `artwork_hung` (OWNED_STORAGE → OWNED_DISPLAYED), `artwork_curse_hinted` (deniable NPC remark fires), `artwork_lost` (any → LOST_* terminal state).

## UI Requirements

*Constraints the UI System must implement based on Artwork System state.*

- **Discovery gate**: UI must gate all artwork information behind `discovery_state`. When `UNKNOWN`: artwork does not appear in any list or map. When `SCOUTED_REMOTE`: show `short_label` and `artist_id` only. When `SCOUTED_IN_PERSON`: show full `inspect_description`, price, dimensions, and origin location.
- **Inspect panel**: `inspect_description` is the primary display field — it must not be truncated. The field is authored to convey sensory detail, not a label. Adjacent stats (`controversy_level`, `commercial_appeal`, `street_cred`) are not displayed numerically; they are conveyed through NPC dialogue only (social metadata is never raw-exposed in UI).
- **Curse reveal**: Once `curse_revealed = true`, the UI may show a subtle indicator on the artwork entry. The indicator must be ambiguous enough that a player who hasn't triggered the curse doesn't immediately understand what it means. Copy must be authored — not a system-generated "CURSED" label.
- **Ownership state feedback**: The loft view and artwork list must reflect `ownership_state` without exposing internal state names. Design-facing labels (e.g., `IN_TRANSIT`) become player-facing copy (e.g., "In transit — delivery expected soon"). Copy authored per game context, not by the Artwork System.
- **Price display**: `asking_price` shown on inspect panel when `SCOUTED_IN_PERSON`. `minimum_price` is never shown to the player — it is only used as a negotiation floor.

## Cross-References

- **ADR-0001** (Dialogue System implementation) — artwork JSON format follows the same pattern as dialogue session files. Artwork definitions live in `assets/data/artworks/` as hand-authored JSON files loaded at game start.
- **ADR-0002** (Save/Load System) — Artwork System must call `SaveSystem.register_serializer("artwork_catalog", serialize, deserialize)` at `_ready()`. Only Layer C runtime fields are included in the serialized payload.
- **Dialogue System GDD** (`dialogue-system.md`) — `npc_reactions[reason]` tag strings used to route dialogue branch selection. The Artwork System authors these tags; the Dialogue System reads them. Neither system references the other's internal identifiers directly — reason tags are the interface.
- **Show Outcome System GDD** (undesigned) — will read this GDD's ownership state machine and Layer B field set when authoring the show snapshot logic. The dependency is one-way: Show Outcome reads; Artwork System does not import Show Outcome.

## Acceptance Criteria

*All criteria are BLOCKING unless marked ADVISORY. Logic criteria require automated unit tests in `tests/unit/artwork_system/`. Integration criteria require an integration test or documented playtest in `tests/integration/artwork_system/`.*

**AC-ART-001 — Layer A/B immutability** *(Logic)*
After load, any system (Acquisition, Loft/Wall, Economy, Show Outcome) that processes an ArtworkItem → no Layer A or Layer B field value changes from its authored JSON value. Verified by: snapshot Layer A/B at load, run full state machine sequence, diff against snapshot. Zero diff = pass.

**AC-ART-002 — Minimum price data integrity clamp** *(Logic)*
When authored JSON contains `minimum_price > asking_price` → system logs an error at load time, clamps `minimum_price = asking_price`, negotiation floor equals `asking_price` (no bargaining room).

**AC-ART-003 — Minimum price formula** *(Logic)*
Given `asking_price = $520` → `minimum_price = floor(520 × 0.65) = $338`. Test with at least three values spanning $50–$30,000, including boundary values. Result must match `floor(asking_price × 0.65)` exactly.

**AC-ART-004 — Market value formula and bounds** *(Logic)*
Floor case: `market_value = $20`, `multiplier = 0.4` → `clamp(8, 10, cap) = $10`. Cap case: `market_value = $400`, `multiplier = 1.5`, `asking_price = $50` → `clamp(600, 10, 500) = $500`. Normal case: `market_value = $400`, `multiplier = 0.4`, `asking_price = $400` → `clamp(160, 10, 4000) = $160`.

**AC-ART-005 — Discovery gate: UNKNOWN blocks all access** *(Logic)*
When `discovery_state = UNKNOWN` → `inspect_description`, `asking_price`, `short_label` all return null/gated-non-value via the read API. Artwork absent from all UI lists.

**AC-ART-006 — Discovery gate: SCOUTED_REMOTE partial access** *(Logic)*
When `discovery_state = SCOUTED_REMOTE` → `short_label` and `artist_id` accessible. `inspect_description` and `asking_price` return null/gated. Artwork appears in "heard about" list with short label and artist name only.

**AC-ART-007 — Discovery gate: SCOUTED_IN_PERSON full access** *(Logic)*
When `discovery_state = SCOUTED_IN_PERSON` → all previously gated fields accessible. Acquisition unlock condition met.

**AC-ART-008 — NEGOTIATING collapses on save/load** *(Integration)*
Artwork with `ownership_state = NEGOTIATING` at save time → after save/load cycle, `ownership_state = UNCLAIMED`, `discovery_state` unchanged. Next artist NPC encounter restarts negotiation from the beginning.

**AC-ART-009 — LOST states are terminal** *(Logic)*
Given `ownership_state ∈ {LOST_TRANSIT, LOST_UNREACHABLE}` → no system call transitions ownership to any other value. Writes have no effect and do not throw. *(LOST_DEBT excluded — has an authored recovery path.)*

**AC-ART-010 — Cursed artwork: deniable NPC remark timing** *(Integration)*
(a) First `OWNED_DISPLAYED` entry for a `cursed = true` piece → authored deniable NPC remark fires exactly once, before `curse_triggered = true`. (b) Piece moved to `OWNED_STORAGE` then back to `OWNED_DISPLAYED` → remark does not fire again. (c) Piece remains in `OWNED_STORAGE` only → no remark fires.

**AC-ART-011 — Cursed artwork: show trigger, stacking floor** *(Logic)*
Given one or more cursed artworks in the show snapshot: (a) `curse_effects` fire exactly once per piece; subsequent shows do not re-trigger. (b) For multiple cursed pieces, total applied magnitude = sum of individual magnitudes. (c) If the sum of authored magnitudes computes to zero (e.g., two opposing effects cancel), the summed magnitude is clamped to 1 before being passed to Show Outcome — **the floor is applied pre-delivery, not post-calculation**. Artwork System (not Show Outcome System) owns this floor enforcement. After show: `curse_triggered = true`, `curse_revealed = true` for each triggered piece.

**AC-ART-012 — Save/Load serializer registration and Layer C round-trip** *(Integration)*
At scene `_ready()`, `ArtworkSystem` calls `SaveSystem.register_serializer("artwork_catalog", ...)`. After full save/load cycle: (a) all Layer C fields restored to pre-save values; (b) no Layer A or Layer B field present in serialized output (verified by inspecting save file); (c) NEGOTIATING → UNCLAIMED collapse holds (see AC-ART-008).

## Open Questions

| Question | Owner | Deadline | Resolution |
|----------|-------|----------|-----------|
| **Informal curator-to-curator and collector trading**: NPCs (other curators, collectors, even rivals) visiting the loft or attending social events can make informal purchase offers when `OWNED_DISPLAYED`. The player can oversell a weak piece, make a good-faith deal with a friend, or knowingly pass a cursed piece to someone who doesn't know (`curse_revealed: true` for player, false for buyer). The buyer's subsequent experience (and the social fallout if they figure it out) is handled by NPC dialogue and Reputation system callbacks. Needs a `player_sell_floor` field on ArtworkItem or a negotiation floor computed from `market_value`. Formal design in Social Events GDD. | Design | Before Social Events GDD | Open |
| **Cursed artwork**: Should some pieces carry negative mystical metadata — ruined reputation at a show, forced debt, or a "forced break" (player illness / gallery closure preventing shows and acquisitions for N acts)? The 1980s NYC pseudo-guru / spiritual awakening scene makes this thematically authentic. Would need a `cursed: bool` flag and `curse_effects[]` array in the artwork schema. High storytelling potential, low mechanical complexity if effects are just flags the Show Outcome and Scene/Act systems read. **Design example**: *Vigo the Carpathian* (ref: *Ghostbusters II*, 1989) — a painting that looks like a major discovery, gets acquired, and systematically destroys the curator's reputation, finances, and wellbeing. The joke is that every uptown dealer told the player it was junk. They were right for the wrong reasons. | Design | Before Loft/Wall GDD | Open |
