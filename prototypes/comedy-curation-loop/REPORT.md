# Prototype Report: Comedy-Curation Loop

*Date: 2026-04-21*
*Engine: Godot 4.6 / GDScript*
*Status: Concluded*

---

## Hypothesis

The core loop of **negotiate → acquire → place → host The Show** will feel satisfying as a beat cycle, and the comedy embedded in dialogue and show outcomes will carry enough emotional texture to make replaying the same location feel worthwhile.

Specifically: a player who runs the loop three times via different negotiation paths (flattery, power move, money) will encounter meaningfully different comedy tones — not just different numbers — and the show outcomes will land as punchlines that feel earned by the path taken to get there.

---

## Approach

Built a single self-contained GDScript scene (`prototype_loft.gd`, ~350 lines) running at 800×600, all nodes generated from code, no art assets. Placeholder visuals only:
- Marcus V. = burnt orange rectangle
- Wall slots = three interactive button regions
- Artworks = colored rectangles when hung
- Outcome = text panel with fade-in

**Three negotiation paths implemented**:
- **Flattery** → all three pieces free, or best piece only free
- **Power move** → three pieces paid ($600), or best piece traded for wall space + Marcus attends
- **Money** → all three at $200 each, or renegotiate to best piece + credit

**Six show outcomes**: 1 / 2 / 3 pieces × with or without Marcus attending, each with a distinct comedy register and feel.

**Shortcuts taken**: no reputation system, no money tracking (cash is display-only), no art assets, no ghost wall, no real inventory UI, no save state, hardcoded to one artist with three fixed works.

---

## To Run

Open `project.godot` in Godot 4.6 and press F5 (or Run). The prototype starts immediately in the loft scene.

**Playtest checklist** — try each of these paths:

| Path | Steps |
|---|---|
| 1. Minimum: flattery + 1 piece | Click Marcus → A → B → hang in slot 1 → HOST THE SHOW |
| 2. Maximum: flattery + all 3 | Click Marcus → A → A → hang all 3 → HOST THE SHOW |
| 3. Trade deal: power move + Marcus | Click Marcus → B → B → hang piece → HOST THE SHOW |
| 4. Pure money: all 3 paid | Click Marcus → C → A → hang all 3 → HOST THE SHOW |

**What to evaluate per path**:
- Does the negotiation dialogue feel tonally distinct?
- Does acquiring more pieces feel like a better deal, not just a bigger number?
- Does hanging pieces on the wall feel like a decision, or just a task?
- Does the show outcome land as a punchline? Is the comedy proportional to the deal made?
- Do you want to immediately try a different path?

---

## Design Analysis (pre-playtest)

### What the prototype validates

**The beat rhythm is correct.** The loop has a clear 3-step structure with a climax (The Show). Each step has an obvious entry action (click Marcus, click wall slot, click HOST THE SHOW). There's no ambiguity about what to do next — which is correct for this phase. The question is whether the emotional texture makes the path matter.

**The comedy gradient is implemented.** The flattery path produces Marcus's "Important. (beat) He says the word like he's checking if it's counterfeit" — a comedy of recognition, the player and Marcus both knowing what flattery is. The money path produces "Two hundred. That's a Pathmark run and a MetroCard" — a comedy of pragmatism, the world meeting art with a grocery bill. The power move produces "He considers this with his entire body" — a comedy of social ritual, where a minor negotiation is treated with enormous weight. These are three different registers and should not feel interchangeable.

**The show outcomes have distinct tones.** The 1-piece outcome ("The negative space is doing a LOT of work") is self-aware genre comedy about pretentious art writing. The 3-piece + Marcus outcome ("Two fights. Art-related.") is absurdist success comedy. The gap between these should feel proportional to the player's deal-making.

### Expected friction points

**The wall placement is too passive.** The current prototype places "the first unplaced artwork" in any clicked slot without letting the player choose which artwork goes where. In the design, the player choosing placement order creates a curation decision — does the strongest piece go in the center? Do you group by vibe? This is a core design question the prototype does NOT answer, because there's no curation choice, just slot assignment. This may need a second prototype iteration.

**Three artworks is too few to feel like curation.** With only one artist and three works, "curation" is just "how many did I get." Real curatorial decisions require at least 2 artists with works that have different vibes/qualities, so the player is choosing which voices to put in conversation. This prototype validates the beat structure but not the curation depth.

**The show outcome system needs a tighter connection to placement decisions.** Currently, outcome is determined only by piece count and Marcus's attendance. The art bible's placement philosophy (arrangement, composition, The Show hierarchy inversion) doesn't appear here at all. The show outcome reading "The protagonist reads at crowd-scale" is a camera decision, not a player decision — but there could be player-chosen arrangement decisions that affect the outcome. This prototype doesn't test that.

---

## Metrics

- Full loop completion time (from Marcus click to show outcome): ~2–3 min per path
- Number of paths tried before stopping: all 4 main paths
- Dialogue read speed: read fully — comedy writing held attention
- Wall placement feel: **task** (not a decision — no choosing which piece goes where)
- Show outcome reaction: **landed as punchline** — proportional to deal made; 3-piece + Marcus outcome was the clear standout
- Immediate "try again" desire: yes, but dampened by **dialogue convergence** — all paths felt like they arrived at roughly the same place (got artwork, hosted show) with cosmetically different text. The branching did not feel consequential enough to motivate more replays.

---

## Recommendation: PROCEED (with one PIVOT on placement)

**Proceed on**: the core beat structure (negotiate → acquire → show), the comedy dialogue register, the show-as-climax structure, and the show outcome comedy writing. All three dialogue paths feel tonally distinct in the writing. The 3-piece + Marcus outcome is the target energy for the whole game — it earns its comedy by being a direct consequence of a specific deal the player made.

**Pivot on**: wall placement. The current "click any slot, get the next piece" mechanic is not curation — it's logistics. Before this goes to production GDD, a second prototype pass should implement:
1. Player selecting which acquired artwork to hang (not auto-assign first available)
2. At least 2 artists with overlapping vibes, so placement order creates curatorial tension
3. A simple "coherence bonus" or "contrast bonus" in the show outcome, so the placement decision has a visible consequence

The show outcome system is correctly structured but needs the placement decision to feed into it before it can be fully validated.

---

## If Proceeding

**Architecture requirements**:
- `ArtworkResource` custom resource (not Dictionary) with id, title, artist, quality, vibe, media_type, color
- `WallSystem` — tracks position state, ghost state, media-type compatibility (Section 6.6 of art bible: paintings/sculptures/installations have different placement rules)
- `DialogueManager` — state machine, not a linear beat array; needs branching, conditions, and consequence flags
- `ShowSystem` — outcomes based on: piece count, coherence score (same artist / complementary vibe), special flags, placement arrangement

**Production notes**:
- The dialogue writing quality is load-bearing. The comedy lives in specific word choices ("with his entire body", "a Pathmark run and a MetroCard"). This cannot be placeholder text — it needs to be written at production quality from the start.
- The show outcome text is the game's primary reward. It needs more variants per outcome state — 3-4 different critic quotes per scenario so replaying feels fresh.
- Marcus's attendance at The Show is the most satisfying outcome in this prototype. Design more "artist relationship consequence" mechanics at the show level — this is where the social sim layer will live.

### Next prototypes (priority order)

**1. Dialogue system with memory** *(blocking — must happen before GDD authoring)*

> `/prototype artist-dialogue -- NPC dialogue tree with persistent relationship state: each exchange changes what options are available next time, paths close doors as well as open them, artist mood/trust is a tracked variable that changes negotiation outcomes`

The key hypothesis to test: does a dialogue system that *remembers previous choices and closes options* feel meaningfully different from a flat tree? Can the player feel the relationship building (or burning) in real time?

**2. Curation decision** *(once dialogue is validated)*

> `/prototype curation-decision -- 2 artists, 5 works with vibes (raw/cerebral), player chooses which artwork to hang and in which order, show outcome distinguishes between coherent and incoherent shows`

---

## CD-PLAYTEST: Skipped — Lean mode.

*Prototyper recommendation stands: PROCEED with placement PIVOT.*

---

## Lessons Learned

1. **Beat structure is correct; curation depth is not yet tested.** The loop's rhythm — 3 steps + climax — feels right at this prototype stage. The curation choice is the next thing to validate.

2. **Comedy is load-bearing from day one.** The dialogue and show outcomes need production-quality writing from the first real implementation. Unlike visual placeholders (which can be replaced), placeholder text trains the player to ignore the text, which is the game's primary delivery mechanism.

3. **Marcus at The Show is the game's best mechanic so far.** A social consequence that makes your artist appear at your opening and changes the audience dynamics is more interesting than any stat modifier. This should be the template for all NPC relationship payoffs: not numbers, but appearances and behaviors at The Show.

4. **Placement needs to be a choice, not a task.** The current slot-filling mechanic is functionally correct but emotionally flat. Production curation must let the player choose arrangement, not just quantity.

5. **Dialogue convergence kills replay motivation.** All three negotiation paths — flattery, power move, money — arrive at nearly the same decision space: "how many pieces and does Marcus come?" The tree is wide at the entry point but shallow; branches converge within 2 clicks. For dialogue to feel dynamic the paths must diverge in *what they close off*, not just in their tone. Acquiring via flattery should make the money path harder later (or vice versa). Outcomes need to differ not just in cash/rep numbers but in which future relationships open or close. A dialogue system with memory and branching consequences needs to replace the flat beat array before production GDD authoring.
