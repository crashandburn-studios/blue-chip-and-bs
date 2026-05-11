# Loft / Wall Arrangement System

> **Status**: In Design
> **Author**: Gregor Rosenauer + agents
> **Last Updated**: 2026-05-10
> **Implements Pillar**: Pillar 2 — The Loft Tells Your Story

## Overview

The Loft / Wall Arrangement System is the player's physical record of the life they're living. As a data layer, it maintains a spatial registry of wall slots in the player's loft and tracks which `ArtworkItem` (if any) occupies each slot — managing the `OWNED_STORAGE ↔ OWNED_DISPLAYED` ownership transitions that determine what is hanging and what is not. As player experience, it is the moment the curation becomes real: you have the piece, you have a wall, and you make the choice.

Every slot in the loft has a fixed position and a dimension capacity. Hanging an artwork places it in that slot — the piece's `wall_slot_id` is recorded, its `ownership_state` advances to `OWNED_DISPLAYED`, and any arrival consequences fire (the deniable NPC remark for cursed pieces, the first-hang signal). Removing a piece reverses the transition. The wall can be rearranged at any time between shows — there is no scheduling or preparation cost.

What hangs on the walls at show time is what the Show Outcome System reads. Between shows, what hangs is what visiting NPCs see, comment on, and occasionally try to buy. The loft is not a menu or an inventory screen — it is a room, and the works on the walls are the conversation the room is having.

There is no arrangement score, no optimal configuration, no display that tells the player how well they've curated. Pillar 2 — *The Loft Tells Your Story* — is the system's design constraint and its promise: the wall is a self-portrait, not a puzzle to solve.

## Player Fantasy

The loft is a living argument. Not a self-portrait — arguments are ongoing, portraits are finished. What hangs on your walls at any given moment is where the argument currently stands, and it shifts every time someone walks through the door, every time the scene's temperature moves, every time you come back from a Bronx walkup with something you couldn't leave behind.

**The direct moment — the hang:** It's late. You have two pieces in storage and one open slot, and the choice is not obvious. What you put up is a statement about what you think matters — but it's also a statement about who you've been talking to this week, which movement the scene is currently treating as relevant, and what that piece will look like next to the Dominguez that's been on the left wall since Act 1. You don't see all of this clearly when you make the decision. You see it afterward, when someone walks in.

**The invisible machinery — combination and context:** Pieces talk to each other on a wall. A neo-expressionist piece next to the right graffiti work creates a dialogue neither one holds alone — a visitor reads the pairing as a position on a scene argument they're already having. A fresh hang says "I just decided this matters"; a piece that's been up since Act 1 says "this is who I am." The downtown scene's temperature shifts per act: by the time uptown money is circling in Act 4, the same graffiti piece that felt radical in Act 2 now reads as a commodity play — and someone will say so. The wall is not a static record. It's a live claim about the moment, and the moment keeps moving.

**The serendipity layer:** Sometimes a piece settles into a slot and something clicks — a quality that wasn't visible in storage is suddenly obvious in context, a character notices something they didn't say anything about last time, a thematic conversation that wasn't authored but emerged from adjacency. The 1980s downtown scene ran on this: artists believed in arrangement, in the specific physics of which works shared a room. Your loft does too. You may also find, at some point, a diagram — a scrappy illustration, a photograph of a 1978 Bronx gallery hang, a margin note in a catalogue that reads like a floor plan. Following that arrangement exactly might mean nothing. Or it might unlock something that no other configuration of pieces could have produced. The mystic end of the art world and the pragmatic end meet in your loft at 2am.

**What the player should feel:**
- *"The combination matters."* — two pieces together say something neither says alone
- *"The scene is moving and my wall is either ahead of it or behind it."* — the same wall reading differently act to act without changing it
- *"Something clicked."* — the specific, authored moment of a piece finding its right context
- *"I have to follow this diagram."* — the compulsion to recreate a found arrangement, not knowing what it produces
- *"That's not what I meant — but that's what they heard."* — consequence as meaning you made accidentally

**What the player should NOT feel:**
- *"I'm optimizing slots."* — the wall has no score; the only feedback is social
- *"I need to check what movement is popular this act."* — the scene vibe is a factor, not a checklist
- *"The diagram is a puzzle."* — arrangement discoveries are found by playing, not solved by analysis
- *"This is decoration."* — every placement decision is a claim about the world

**Design test:** When adding a new artwork, a new NPC, or a new act to the game, ask: *does the wall say something new that it wasn't saying before?* If the wall is inert — if the same configuration produces the same reactions regardless of context — the system is not doing its job. The wall should surprise the player with what it's been saying.

## Detailed Design

### Core Rules

**Rule 1 — Placement Registry**
Every displayable position in the loft is an authored `PlacementSlot` resource registered with `WallArrangementManager`. The registry is complete — only registered slots can hold displayed artworks. Each slot has: a unique `slot_id`, a `placement_type` (`wall` / `floor` / `ceiling`), a dimension capacity (`max_width` and `max_height` in slot units), an authored adjacency list (`adjacent_slot_ids`), and an authored `prominence_tier` (`focal` / `secondary` / `peripheral` — used by Show Outcome only, never surfaced to the player).

Dimension semantics vary by placement type:
- **wall**: `max_width` = canvas width, `max_height` = canvas height (visual area on the wall surface)
- **floor**: `max_width` = footprint width, `max_height` = footprint depth (room floor area occupied)
- **ceiling**: `max_width` = suspension span width, `max_height` = suspension span depth (hanging spread)

The loft begins with 6 authored slots in MVP — a mix of wall, floor, and ceiling positions reflecting the character of a working loft. The player can hang paintings, place sculptures and found objects on the floor, and suspend installations from the ceiling.

**Rule 2 — Slot Capacity**
An artwork can be placed in a slot only when: the slot is empty, and `artwork.dimensions.w ≤ slot.max_width` AND `artwork.dimensions.h ≤ slot.max_height`. A slot holds exactly one artwork. Dimension semantics match the placement type — a floor sculpture's `dimensions.h` represents its depth, not its height.

**Rule 3 — Visual Presence of All Artworks**
Every artwork in `OWNED_STORAGE` has a visual position in the loft scene — canvases leaning against walls, sculptures on the floor near a corner, rolled materials stacked by the radiator. The player can examine stored works without placing them. The loft room is the complete curation space; there is no separate storage screen.

**Rule 4 — Placing**
When the player places an artwork in an empty slot:
1. Confirm: `artwork.ownership_state == OWNED_STORAGE`, slot is empty, dimensions fit
2. Set `artwork.wall_slot_id = slot_id`, `artwork.ownership_state = OWNED_DISPLAYED`, `artwork.hung_in_act = SceneActManager.current_act`
3. Set `slot.current_artwork_id = artwork_id`, `slot.hung_in_act = current_act`
4. Fire `artwork_placed(artwork_id: StringName, slot_id: StringName, placement_type: StringName)`
5. If `artwork.cursed == true` AND `artwork.curse_revealed == false` (first-ever display): fire the authored deniable NPC remark for this piece
6. Evaluate loft reactions if any NPC is currently visiting (Rule 8)

The UI verb reflects placement type: *"hang"* for wall slots, *"place"* for floor slots, *"suspend"* for ceiling slots. All three trigger the same mechanics.

**Rule 5 — Removing**
When the player removes a placed artwork:
1. Set `artwork.wall_slot_id = &""`, `artwork.ownership_state = OWNED_STORAGE`, `artwork.hung_in_act = 0`
2. Set `slot.current_artwork_id = &""`, `slot.hung_in_act = 0`
3. Fire `artwork_removed(artwork_id: StringName)`
4. Piece returns to a visual position among stored works in the loft scene

**Rule 6 — No Scheduling Cost**
The loft can be rearranged at any time between shows — no time cost, money cost, or activity cost. The only natural limit is that NPC loft reactions fire at most once per act per NPC per condition (Rule 8). Cycling through arrangements without a visiting NPC produces no feedback; no penalty accrues.

**Rule 7 — The Four Influence Factors**
What the loft says is determined by four factors, all read by NPC loft reactions and the Show Outcome snapshot:

| Factor | What It Means | How It Enters the System |
|---|---|---|
| **Selection** | Which artworks are `OWNED_DISPLAYED` — their movement, thematic_tags, npc_reactions, controversy_level | Read directly from `ArtworkItem` Layer B |
| **Adjacency** | Which artworks share adjacent slots — per the authored adjacency graph (works across all placement types: a floor piece can be adjacent to a wall piece in the same corner) | Pre-computed from `slot.adjacent_slot_ids` at snapshot time |
| **Timing** | Whether each piece is a fresh placement (`hung_in_act == current_act`) or established | `artwork.hung_in_act` and `slot.hung_in_act` |
| **Scene vibe** | Cultural temperature of each movement: −1 (cooling / commodified), 0 (neutral), +1 (heating / rising) | World-state values per movement, set by authored act events via `SceneActManager.set_flag()` |

No single factor dominates. Placement type is part of the authored adjacency and authored NPC reactions — a ceiling suspension adjacent to two wall pieces creates a different authored reaction than a floor sculpture in the same cluster.

**Rule 8 — NPC Loft Reactions**
On every NPC loft visit, WallArrangementManager takes a snapshot of the current placement state at the moment of NPC arrival — the player cannot rearrange mid-visit. Three authored reaction types evaluate against this snapshot:

- **`loft_reaction`** — General observation about the loft as a space. May fire on many visits. No world_state flag. Example: *"You got something new on the ceiling. That's a choice."*
- **`loft_resonance`** — NPC notices a specific quality of the arrangement (adjacency pairing, timing signal, scene vibe context, or the combination of placement types). Fires at most once per act per NPC per condition. Writes a world_state flag, unlocking downstream Dialogue System branches.
- **`arrangement_unlock`** — NPC recognizes a condition matching an active ArrangementClue. Fires exactly once per clue per playthrough. Writes a world_state flag and opens a named dialogue session.

All loft reaction data lives in `CharacterDefinition.loft_reactions: Array[LoftReaction]`. Each `LoftReaction` specifies: a predicate over the snapshot (which may reference `placement_type` as a condition — "only if there is at least one floor piece"), a reaction_type, a dialogue reference, and a `fires_once` flag. No per-artwork adjacency pairs exist — all resonance is authored through specific NPCs.

*Cross-GDD note: The NPC/Character GDD field was authored as `wall_reactions[]`. This must be updated to `loft_reactions[]` to reflect the expanded placement model (X-LW-1). The schema structure is unchanged; only the field name updates.*

**Rule 9 — Serendipity Clicks**
A "click" is an authored `loft_resonance` reaction felt through a character saying something they've never said before. No UI signal distinguishes it. The world_state flag it writes creates consequences in future dialogue sessions. The placement type of the triggering piece may be part of the authored condition — a floor sculpture creating an unexpected pairing with a ceiling mobile can produce a reaction neither piece produces on a wall alone.

**Rule 10 — ArrangementClues**
Certain `ArtworkItem` resources carry an optional `arrangement_clue` payload in Layer B. When such a piece is in `OWNED_DISPLAYED` state and the player examines it, the inspect panel reveals a clue embedded in the artwork — a diagram, a floor plan, a photograph of a past arrangement. Clues may specify placement types: *"two canvases on the north wall, one floor piece beneath them."* Following the diagram means placing works in their correct spatial register — a condition requiring a floor piece cannot be satisfied by a wall-hung work of the same movement.

An ArrangementClue is matched by: movement category, dimension range, optional thematic tags, and optional `placement_type`. Subset match applies — the wall may hold more works than the clue requires. Evaluation occurs at NPC visit arrival (Rule 8).

**Rule 11 — Show Outcome Snapshot**
At show time, WallArrangementManager builds a `WallSnapshot` (see Formulas) and delivers it to Show Outcome. The snapshot includes: all `OWNED_DISPLAYED` artworks with social metadata, `hung_in_act`, and `placement_type`; pre-computed adjacency pairs; current movement temperature per movement; slot prominence tiers. Show Outcome may weight placement type differently — a floor sculpture is a different kind of statement than a wall-hung canvas of equal dimensions.

**Rule 12 — Slot Expansion**
The loft begins with 6 authored placement slots. At an authored narrative trigger in Act 3 or later, the slot set expands to 9–10 slots — additional wall space, a new floor area, or a cleared ceiling. This is delivered as an authored loft scene update; no explicit system event.

---

### States and Transitions

The system has no top-level state machine. The loft is always accessible and always in a consistent state. Per-artwork states are managed by the Artwork System; the Loft/Wall system owns slot occupancy.

**Per-slot states:**

| State | Description |
|---|---|
| `EMPTY` | No artwork assigned. `current_artwork_id = &""`, `hung_in_act = 0`. Available for any artwork that fits. |
| `OCCUPIED` | An artwork is displayed. `current_artwork_id` holds the artwork id; `hung_in_act` holds the act when it was placed. |

**Per-artwork display states** (owned by Artwork System, transitioned by Loft/Wall):

| Transition | Trigger | Guard | Side Effects |
|---|---|---|---|
| `OWNED_STORAGE → OWNED_DISPLAYED` | Player places piece | Slot empty; dimensions fit | Sets slot OCCUPIED; sets `hung_in_act`; fires `artwork_placed`; triggers cursed first-display remark if applicable; evaluates loft reactions if NPC present |
| `OWNED_DISPLAYED → OWNED_STORAGE` | Player removes piece | — | Sets slot EMPTY; clears `hung_in_act`; fires `artwork_removed`; piece returns to visual storage position in loft scene |

**NPC visit evaluation:**

| Event | What Happens |
|---|---|
| NPC arrives at loft | Snapshot taken immediately. `loft_reaction`, `loft_resonance`, `arrangement_unlock` evaluated against snapshot. Reactions fire in order. |
| Player rearranges mid-visit | Ignored for reaction evaluation. The snapshot at arrival is the one that counts. |
| Act boundary | `act_boundary_entered` received. All `fires_once_per_act` reaction eligibility resets. NPC reactions authored for the new act become active. |

---

### Interactions with Other Systems

**→ Artwork System (primary dependency, bidirectional)**
- Reads: `dimensions`, `visual_asset`, `thematic_tags`, `npc_reactions`, `movement`, `controversy_level`, `commercial_appeal`, `street_cred`, `cursed`, `curse_effects`, `arrangement_clue` (Layer B); `ownership_state`, `curse_revealed` (Layer C)
- Writes: `wall_slot_id`, `ownership_state` (`OWNED_STORAGE ↔ OWNED_DISPLAYED`), `hung_in_act` (Layer C — requires cross-GDD addition, X-LW-2)

**→ NPC / Character System (read, for visit presence and reaction evaluation)**
- Calls `NPCSystem.get_characters_at_location(&"players_loft", current_act)` to determine who is present when a placement or removal occurs or a visit begins
- Reads `CharacterDefinition.loft_reactions[]` (renamed from `wall_reactions[]` — X-LW-1) to evaluate which reactions apply
- NPC System does not read Loft/Wall state directly — all loft context is passed via the snapshot

**→ Scene / Act System (coordinator)**
- Reads `SceneActManager.current_act` for `hung_in_act` writes and timing evaluation
- Reads movement temperature world_state values via `SceneActManager.has_flag()` per movement
- Calls `SceneActManager.set_flag(flag_event, flag_entity)` when `loft_resonance` or `arrangement_unlock` reactions fire
- Listens to `SceneActManager.act_boundary_entered` to reset per-act reaction eligibility

**→ Show Outcome System** *(GDD not yet authored — interface provisional)*
- Receives `WallSnapshot` at show-start, including `placement_type` per displayed artwork. Show Outcome does not call WallArrangementManager at show time — it consumes the snapshot only.

**→ Dialogue System (indirect, one-way)**
- World_state flags written by `loft_resonance` and `arrangement_unlock` unlock interstitial dialogue branches and advance NPC relationship arcs in future sessions

**→ UI System (consumer)**
- Listens to `artwork_placed` and `artwork_removed` signals to update loft scene rendering
- Calls `WallArrangementManager.get_placement_state()` on loft scene load for initial render
- Drives artwork inspect panel from player interaction with placed and stored works in the loft scene; verb label (`hang` / `place` / `suspend`) driven by target slot's `placement_type`

## Formulas

[To be designed]

## Edge Cases

[To be designed]

## Dependencies

[To be designed]

## Tuning Knobs

[To be designed]

## Visual/Audio Requirements

[To be designed]

## UI Requirements

[To be designed]

## Acceptance Criteria

[To be designed]

## Open Questions

[To be designed]
