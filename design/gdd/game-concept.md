# Game Concept: Blue Chip and Bullsh*t

*Created: 2026-04-20*
*Status: Draft*

---

## Elevator Pitch

> It's a story-driven point-and-click adventure where you play a scrappy,
> broke art curator navigating the absurd, dangerous, and occasionally
> brilliant New York underground art scene of the late 1980s — scouting
> raw talent in the Bronx, dealing with loan sharks and shady collectors,
> and hanging shows in your loft before anyone tells you what "blue chip"
> is supposed to mean.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Point-and-click adventure + light sim hybrid |
| **Platform** | PC (Steam) |
| **Target Audience** | See Player Profile section below |
| **Player Count** | Single-player |
| **Session Length** | 30–60 minutes |
| **Monetization** | Premium (TBD) |
| **Estimated Scope** | Small prototype (weeks) → Medium full release (12–18 months, solo) |
| **Comparable Titles** | 80 Days, Disco Elysium (lighter), VA-11 Hall-A, The Forgotten City |

---

## Core Fantasy

You are the only one who sees it coming.

While uptown galleries are pushing safe blue-chip names and collectors are
treating art like a bond portfolio, you're in a Bronx squat at 2am watching
someone paint something that will change everything — and you know it before
anyone else does. The fantasy is the insider's eye: discovering real talent,
backing the weird stuff early, and watching the world eventually catch up to
your taste.

But this is the 1980s, and the rent is due, and the loan shark from Avenue C
is not a patient man. The art world is also the hustle world. "Blue chip" and
"bullsh*t" aren't opposites — they're business partners.

---

## Unique Hook

Like *80 Days*, AND ALSO your loft gallery is a living record of every
relationship, debt, and bet you've made — and the wrong art on the wrong wall
can cost you a friendship, a show, or a kneecap.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Sensation** (sensory pleasure) | 2 | Retro EGA/pixel visual style, period music, the satisfying "thunk" of art going on a wall |
| **Fantasy** (make-believe, role-playing) | 1 | You ARE the underground tastemaker — the world reacts to your taste and reputation |
| **Narrative** (drama, story arc) | 3 | Characters have arcs; your relationship choices create emergent personal stories |
| **Challenge** (mastery) | N/A | Deliberately low — this is not a game about being good at mechanics |
| **Fellowship** (social connection) | 4 | The cast of characters is your social world; their wellbeing matters |
| **Discovery** (exploration, secrets) | 5 | New locations, hidden artworks, character backstories unlocked through dialogue |
| **Expression** (creativity) | 6 | Your loft arrangement is a self-portrait; your curatorial choices define your identity |
| **Submission** (relaxation, flow) | 1 | The dominant tone — low friction, low punishment, meditative pacing |

### Key Dynamics (Emergent player behaviors)

- Players will develop loyalty to specific artists and go out of their way
  to protect or promote them, even against their financial interests
- Players will read every dialogue line looking for hints about what
  characters actually want (vs. what they say they want)
- Players will experiment with different loft arrangements between shows
  to see if the reactions change
- Players will try to stay out of debt and then inevitably get in debt

### Core Mechanics (Systems we build)

1. **Dialogue tree navigation** — LSL-style absurdist conversations with
   eccentric characters; every exchange has a social consequence
2. **Scout → Acquire → Hang → Show loop** — the core rhythm of play
3. **Hidden reputation score** — one composite score (surfaced only through
   NPC dialogue and reactions, never shown as a number)
4. **Loft wall arrangement** — lightweight spatial placement; art carries
   social metadata (artist allegiance, story, price paid)
5. **Show outcomes** — end-of-act resolution where accumulated social choices
   determine critical/commercial/relationship results

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** (freedom, meaningful choice) | Every acquisition and dialogue choice is the player's — no "correct" curatorial path | Core |
| **Competence** (mastery, skill growth) | Learning character personalities and reading social situations correctly | Supporting |
| **Relatedness** (connection, belonging) | The cast of characters becomes your world; their opinions of you matter | Core |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Explorers** (discovery, understanding systems, finding secrets) — How: new locations, hidden backstories, art lore embedded in dialogue
- [x] **Socializers** (relationships, cooperation, community) — How: the cast is the game; characters remember what you've done
- [x] **Achievers** (goal completion, collection, progression) — How: acquiring specific pieces, building reputation, completing character arcs
- [ ] **Killers/Competitors** — not this game

### Flow State Design

- **Onboarding curve**: First scene is a single transaction — meet an artist,
  negotiate for a small piece, bring it back to the loft. Tutorial by doing.
- **Difficulty scaling**: Social stakes escalate gradually. Early shows are
  low-pressure; later acts introduce shady characters, debt, and police heat.
- **Feedback clarity**: Characters tell you (in their own voice) how they feel
  about you. The loft "feels" different as it fills — a visual sense of progress.
- **Recovery from failure**: Wrong choices complicate relationships and create
  comedy — they never dead-end the player. There are no game over screens.

---

## Core Loop

### Moment-to-Moment (30 seconds)
Clicking through a dialogue exchange with a character who has an agenda, reading
between the lines, and making a choice about what you want to say or do. The
primary player verb is **listen, then respond**.

### Short-Term (5–15 minutes)
A complete scene: arrive at a location, navigate one or two character exchanges,
make a deal (or fail to), and return to the loft with (or without) what you
came for. Each scene has a setup, a complication, and a resolution.

### Session-Level (30–60 minutes)
Scout two or three locations, acquire a piece (or several), arrange the loft,
and host a small show or social event. The session ends with a clear social
consequence — someone's opinion of you shifted, money changed hands, a
relationship advanced or soured.

### Long-Term Progression
The loft fills up. The characters develop. Your reputation spreads through the
scene — doors open that were closed, or close that were open. Acts escalate:
what started as a small Bronx loft becomes a contested piece of real estate in
a scene that the uptown money is starting to notice.

### Retention Hooks
- **Curiosity**: What does Marco the graffiti writer actually want? What's the
  uptown dealer's real angle? What's behind the locked door in the collector's
  townhouse?
- **Investment**: The art on your walls represents real relationships. You don't
  want to lose what you've built.
- **Mastery**: Getting better at reading characters — knowing when someone is
  bluffing, when a deal is about to go sideways.

---

## Game Pillars

### Pillar 1: Everyone Has an Angle
Every character wants something — and that want *is* their personality. No
neutral NPCs, no info dispensers. Even the most minor character is running
some kind of game.

*Design test*: If debating a simple shop screen vs. a dialogue negotiation,
this pillar says: always the dialogue.

### Pillar 2: The Loft Tells Your Story
What hangs on your walls is a visual record of your relationships and choices,
not an optimization puzzle. Players hang art because they *feel* something
about it — because of who made it, what it cost them, what it means. A
numeric arrangement score would kill this.

*Design test*: If debating a "best arrangement" score vs. free placement with
social consequences — this pillar says no score. Consequences only.

### Pillar 3: Comedy as Skin, Heart as Core
The LSL-style absurdism is the texture — characters are eccentric, situations
escalate ridiculously, the humor is irreverent. But underneath each joke is a
character you could actually care about. Comedy earns affection; it doesn't
substitute for it.

*Design test*: If a scene is funnier but loses the character's humanity, cut
the joke. If it's emotionally honest but not funny yet, find the version
that's both.

### Pillar 4: Flow Over Friction
This is a relaxing experience. Failure redirects, it doesn't block. No game
over screens, no locked content from wrong choices — only complications,
consequences, and comedy.

*Design test*: "Wrong" choices complicate relationships and create new scenes.
They never dead-end the player or lock them out of the game's world.

### Anti-Pillars (What This Game Is NOT)

- **NOT a spreadsheet sim**: Sim elements (bouncers, debt, critics) exist to
  create comedy, tension, and social stakes — they serve the story. The player
  never feels like they're managing a P&L.
- **NOT combat or action**: The only danger is social. Awkwardness is the enemy.
  Physical threat exists in the world but is handled through dialogue, not mechanics.
- **NOT grimdark**: The Bronx in the 1980s was genuinely hard — this game
  acknowledges that — but its lens is comic and humane. We don't wallow; we survive.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| Leisure Suit Larry (series) | EGA visual style, comic absurdism, awkward social navigation | Our protagonist has *taste* — not just libido; stakes are cultural, not romantic | Proves the point-and-click comedy hybrid works and has nostalgia pull |
| 80 Days | Character-driven vignettes, social consequences, world that reacts to choices | Single city, single scene; deeper curation mechanic | Validates the "story in short bursts" format |
| VA-11 Hall-A | Intimate NPC relationships built through repeated interaction, low-stakes flow | We move through the world rather than staying in one spot | Proves the "relationship as core loop" design |
| Disco Elysium | Dialogue as primary mechanic, reputation systems, voice and personality | Much lighter tone; no skill checks; flow over friction | Validates deep dialogue without combat |

**Non-game inspirations**:
- *Basquiat* (1996 film) — the texture of the downtown scene, the mix of
  authentic genius and commercial cynicism
- *The Warhol Diaries* — the social politics of the art world, who's in/out
- *Wild Style* (1983 film) — Bronx hip-hop/graffiti scene, the streets as
  creative incubator
- Jean-Michel Basquiat's actual biography — the scrappy outsider becoming
  the scene's defining figure, almost against his will
- NYC noise/no-wave music (Lydia Lunch, Glenn Branca) — the sonic texture
  of the era

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | 25–45 |
| **Gaming experience** | Mid-core; comfortable with adventure games and walking sims |
| **Time availability** | 30–60 minute sessions; plays in the evening |
| **Platform preference** | PC (Steam), possibly Mac |
| **Current games they play** | 80 Days, Disco Elysium, Unpacking, Citizen Sleeper |
| **What they're looking for** | A game with real personality and cultural specificity — tired of generic settings |
| **What would turn them away** | Punishing fail states, grinding, combat, generic fantasy/sci-fi |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Engine** | Godot 4.6, GDScript |
| **Key Technical Challenges** | Hidden reputation system (must feel responsive without being gameable); dialogue branching that doesn't balloon in scope |
| **Art Style** | Retro 2D — EGA/VGA-era pixel aesthetic, limited palette, chunky sprites, scanline feel. 80s/90s Leisure Suit Larry visual language filtered through downtown NYC bohemia. |
| **Art Pipeline Complexity** | Low-Medium — pixel art is labor-efficient; prototype can use placeholder art and still communicate the vibe |
| **Audio Needs** | Music-heavy — period-specific: no-wave, early hip-hop, post-punk, jazz. Diegetic audio from locations (street noise, gallery ambience). |
| **Networking** | None |
| **Content Volume** | Prototype: 1 loft, 3–4 characters, 2–3 locations, 1 show. Full: 8–12 characters, 6–8 locations, 4–5 acts. |
| **Procedural Systems** | None — hand-crafted scenes and dialogue |

---

## Visual Identity Anchor

**Selected direction**: *Bronx EGA* — gritty retro pixel art with a downtown art world soul

**One-line visual rule**: Every screen should look like it could be a frame from a 1987 point-and-click game that somebody spray-painted.

**Supporting visual principles**:
1. **Limited palette, maximum personality** — EGA's 16-color constraint (or a custom 16-color palette per location) forces creative decisions. Characters are readable silhouettes first, details second.
   *Design test*: If adding a visual detail requires going outside the palette, cut the detail.

2. **Locations as characters** — each environment has a distinct color key and clutter language. The Bronx loft is warm amber and brick red with art chaos. The Chelsea gallery is cold blue-white and pretentious emptiness.
   *Design test*: If two locations feel visually interchangeable, one of them isn't designed yet.

3. **Art-within-the-game as real art** — the artwork pieces the player acquires should look like real 1980s underground art movements: Basquiat-influenced neo-expressionism, graffiti lettering, Keith Haring line work, photo-realism from the Pictures Generation. Each piece is visually distinct and identifiable.
   *Design test*: If you couldn't hang a piece on a real wall and have it mean something, it needs a redesign.

**Color philosophy**: Location palettes are deliberately limited (6–8 colors per scene). The loft is the one place all palettes co-exist — it should feel chaotic and alive compared to the ordered world outside.

---

## Risks and Open Questions

### Design Risks
- Core comedy-and-curation loop may not sustain sessions beyond 30 minutes without a stronger narrative spine
- Character writing quality is the entire game — thin dialogue kills the vibe instantly
- The hidden reputation system may feel opaque if characters don't surface it clearly enough through dialogue

### Technical Risks
- Dialogue branching can balloon quickly — needs strict scene budgeting from the start
- Hidden reputation system needs careful tuning: responsive enough to feel real, not so legible that players optimize it

### Market Risks
- Niche audience (mid-core adventure fans with cultural interests) — likely small but devoted
- The 1980s NYC art world setting is underserved (an opportunity) but may require more cultural context than some players want

### Scope Risks
- Writing is the bottleneck: quality over quantity must be enforced aggressively
- Art style is achievable but requires a consistent pixel art hand — early prototype must validate the visual tone

### Open Questions
- Does the hang (loft arrangement) feel satisfying as a moment of play, or is it purely cosmetic? (Answer with prototype.)
- Can the reputation system be communicated clearly through dialogue alone without a visible UI element? (Answer with prototype.)
- What is the right scene length? Too short = no investment; too long = pacing drag. (Answer with playtesting.)

---

## MVP Definition

**Core hypothesis**: *"The comic dialogue + curation loop feel satisfying together in a single short scene — the vibe is right."*

**Required for MVP**:
1. One complete Scout → Acquire → Hang → Show loop (single act)
2. Two characters with distinct voices and one dialogue exchange each
3. Loft wall with at least 4 hangable positions and basic art placement
4. One "show" outcome that reacts to what was hung (even with placeholder logic)
5. Visual style established: EGA palette, pixel art, period feel

**Explicitly NOT in MVP**:
- Multiple locations (beyond loft + one scouting location)
- Reputation tracking system (placeholder reaction only)
- Sim elements (bouncers, debt, critics, police) — these are V2+
- Audio (placeholder silence is fine for prototype)
- More than 3–4 artworks in the loft

### Scope Tiers

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **Prototype** | 1 loft, 1 scouting location, 3–4 characters, 3–4 artworks, 1 show | Core loop, basic dialogue, loft placement, placeholder show outcome | Weeks |
| **Vertical Slice** | 2–3 locations, 6–8 characters, 8–10 artworks, 2 acts | Full reputation system, art critics + artist managers as social pressure | 3–4 months |
| **Alpha** | 5–6 locations, 10–12 characters, full act structure | Shady characters, police heat, loan shark debt mechanics, rival curators | 8–10 months |
| **Full Vision** | 8+ locations, 12+ characters, 4–5 acts, full soundtrack | Bouncer/security sim layer, multi-location art raids, complete narrative arc | 12–18 months |

---

## Next Steps

- [ ] Run `/setup-engine` to confirm Godot 4.6 configuration and populate version-aware reference docs
- [ ] Run `/art-bible` to create the visual identity specification from the Visual Identity Anchor above — do this BEFORE writing system GDDs
- [ ] Run `/design-review design/gdd/game-concept.md` to validate concept completeness
- [ ] Decompose concept into individual systems with `/map-systems`
- [ ] Prototype the core loop with `/prototype` — validate the comedy-and-curation hypothesis
- [ ] Run `/playtest-report` after prototype to validate the core hypothesis
- [ ] Plan first sprint with `/sprint-plan new`
