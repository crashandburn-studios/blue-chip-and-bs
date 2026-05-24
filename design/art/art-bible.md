# Art Bible: Blue Chip and Bullsh*t

*Created: 2026-04-20*
*Status: Complete — v1.0 (2026-04-21)*
*Engine: Godot 4.6 / GDScript*

---

## 1. Visual Identity Statement

### The One-Line Visual Rule

> **"If it looks like it could be in a gallery, it's wrong — it should look like it was made in a squat the night before the opening."**

This is the team's tiebreaker. When two directions compete, ask that question. Polished loses. Deliberate mess wins.

### Principle 1: Painted, Not Rendered

Every background is a hand-painted scene with visible brushwork, uneven fills, and deliberate inconsistency in linework — the rendering style reads as human labor, not software output.

*Design test*: When choosing between a wall texture with consistent tiling versus one painted with irregular strokes and paint-bleed edges, this principle chooses the irregular one, every time.

*Pillar served*: The Loft Tells Your Story — the hand-made quality of backgrounds signals that curation is an act of human judgment, not system optimization. If the space looks manufactured, the emotional stakes of what hangs on those walls collapse.

### Principle 2: Character Silhouettes Read in One Glance

Every character must be identifiable at 100×100 pixels by silhouette alone — distinct body shape, posture, and a single dominant visual hook (a hairstyle, a coat, a hat) that is never shared by another character.

*Design test*: When a character design is complete, shrink it to a solid black shape. If you cannot name the character from that shape alone, the design needs revision before it enters production.

*Pillar served*: Everyone Has an Angle — a character's silhouette is their want made visible. The scammer reads like a scammer. The visionary reads like a visionary. Visual ambiguity in character design is a narrative failure, not an aesthetic one.

### Principle 3: Roughness Is the Signal, Not the Noise

Unfinished edges, spontaneous line weights, asymmetric lettering, and visible construction marks are intentional marks of authorship — they must be preserved through every production pipeline stage, including UI and typography.

*Design test*: When a UI element or environmental detail looks too clean — too centered, too kerned, too anti-aliased — add grit. A signage prop with perfectly spaced letters gets redrawn with hand-lettered weight variation. A menu button with a pixel-perfect border gets a slightly broken one.

*Pillar served*: Comedy as Skin, Heart as Core — the roughness is the comedy's delivery mechanism. The anarchic visual surface must feel like it was scrawled by someone who had something to say, or the genuine emotional depth underneath has no contrast to live against.

### Quick Application Guide

| Production question | Answer |
|---|---|
| Should backgrounds have visible brushstrokes? | Yes — always. Smooth gradients are a violation. |
| Can two side characters share a body shape? | No. Silhouette uniqueness is non-negotiable. |
| Should the loft inventory UI use a clean sans-serif? | No. Hand-lettered or distressed type only. |
| Should VFX (thought bubbles, reaction icons) look polished? | No. Comic-panel hand-drawn — Basquiat SAMO-tag energy, not motion-graphics clean. |

---

## 2. Mood & Atmosphere

### Overview: The Emotional Arc of a Day in the Scene

The five game states form a daily rhythm — not explicitly, but felt. The Loft is morning-mind: private, accumulative, yours. Scouting is the city at its most alive and indifferent. Dialogue is the close-quarters negotiation of two people who both want something. The Show is the terrifying and electric moment of public exposure. The Menus are the dream before the day starts.

The contrast between states is a mechanical instrument, not decoration. When the player steps from the Loft's amber warmth into the harsh sidewalk light of Scouting, they are meant to feel the shift in their body. Design every state with the adjacent states in mind.

---

### State 1: The Loft

**Emotional target:** Safe accumulation — the specific pleasure of being alone with the things you have chosen, in a space that is becoming more yours every day. Not cozy, not precious. Closer to the feeling of a painter alone in their studio at 10pm, surrounded by evidence of work done.

**Lighting character:** Late afternoon to early evening (~5–7pm in October). Light source: single large north-facing skylight throwing warm directional fall across the floor at a low angle, supplemented by clamp lights and bare bulbs at the walls. Color temperature: 2700–3200K (amber, ochre, rust). Contrast: moderate — enough shadow to make the walls read as deep, enough fill to see the art clearly. Shadow edges are soft, not hard.

**Atmospheric descriptors:** accumulative, amber-lit, inhabited, quiet

**Energy level:** contemplative

**Painter's brief:** The loft is cluttered but not chaotic — every object is a decision the player made. The walls are the dominant feature; the floor is secondary. The palette is warm ochres, brick reds, raw wood tones, and the cooler marks of the art itself intruding on the warmth. If you are painting the loft, you are painting the feeling of a space that is becoming a self-portrait.

---

### State 2: Scouting

**Emotional target:** Chaotic possibility — the specific alertness of walking through a city where anything could be the thing you are looking for. Not anxious, not overwhelmed. The feeling of being in the right place and not yet knowing what it will give you.

**Lighting character:** Varies by location — no single temperature owns Scouting. Midday flea market: flat overhead light, washed-out, colors bleached at center and saturated in shadow. Artists' squat at night: single-source work lights, extreme chiaroscuro, warm islands against near-black. Street corner at dusk: rose-gold sky against grey streets — two palettes occupying the same space. Contrast: high throughout — the city does not flatter.

**Atmospheric descriptors:** sprawling, unguarded, contingent, electric

**Energy level:** buzzing

**Painter's brief:** Scouting backgrounds are more crowded and less legible than the Loft. Let the player look. Background characters matter. Graffiti is not decoration, it is text. Scale variation is important: small figures in large spaces, or large figures crowding a small one. This is the widest frame of the game — use it.

---

### State 3: Dialogue / Negotiation

**Emotional target:** Intimate pressure — the close-quarters feeling of two people who are performing for each other and both know it. Not hostile, not comfortable. The feeling just before someone either tells you the truth or a better lie.

**Lighting character:** Tight frame — character close-up with shallow environmental context behind. Single strong source defining one cheek, the other in half-shadow. Not noir — psychologically revealing, not menacing. Color temperature: neutral to slightly cool (4000–5000K), creating a perceptible contrast with the Loft's warmth. Character's face is the brightest element. Background goes soft and slightly desaturated. Contrast: high in the face, low in the field.

**Atmospheric descriptors:** pressured, theatrical, unresolved, exposed

**Energy level:** measured

**Painter's brief:** Paint the character, not the scene. The background exists as atmosphere — recognizable but de-emphasized. Expression is more important than costume detail at this scale. Characters show tells — the hands matter. The eyes matter most.

---

### State 4: The Show

**Emotional target:** Vulnerable exposure — the specific mix of pride, dread, and exhilaration of having made something public and now having to live in it. Not triumph — the terrifying suspension just before a verdict.

**Lighting character:** Night, interior, artificially lit for presentation. Track lighting aimed at walls — clean focused spots on art, creating bright islands against dark walls. The same loft geometry as State 1, but formalized. Crowd adds warm moving light (cigarettes, wine glasses catching track light). Color temperature split: cool white (5500–6500K) on the art; warm incandescent on the crowd. Cold on the work, warm on the people — the visual language of exposure. Contrast: the highest of any state.

**Atmospheric descriptors:** formalized, charged, nocturnal, suspended

**Energy level:** frenetic (crowd activity) over a hushed undertow (player's internal experience)

**Painter's brief:** Paint the crowd as weather — a presence, a mass with opinions, not individual faces (except key characters surfacing for dialogue). The art on the walls must be clearly visible and brighter than the crowd. The loft is now a stage set — same geometry, radically different light. The player must feel the space has been taken from them and given back changed.

> **Design flag:** The Show reuses loft geometry relit — this creates before/after emotional resonance. If shows ever move to external venues, this distinction collapses. Flag for level design when that decision is made.

---

### State 5: Menus / Title Screen

**Emotional target:** Stylized nostalgia — the specific pleasure of a period artifact. The feeling of picking up a VHS tape from 1987 and reading the back of the box before you put it in. Promise, without the weight of consequence.

**Lighting character:** Static composition, non-diegetic. Night exterior — a Bronx rooftop or fire escape, looking toward lit building windows, street below, city extending to the horizon. Sky: deep indigo-black. Streetlights: amber sodium. Windows: warm cadmium yellow. A city at night painted from memory and love, not reference photography. Color temperature: warm punctuation against a cool ground. Contrast: high but romanticized — the kind of contrast that happens in a painting, not a photograph.

**Atmospheric descriptors:** cinematic, still, beckoning, hand-made

**Energy level:** hushed

**Painter's brief:** The title screen is the game's thesis statement in a single image. Someone is about to go into that building, or has just come out of it. The art world exists behind those windows. The night is big. The building is small and full of life. If a player looked at this screen for thirty seconds without reading the title, they should understand: this game is about a specific place, a specific time, and someone who loves both.

---

### State Contrast Map

| From | To | Shift felt |
|---|---|---|
| Loft → Scouting | Warm → harsh; intimate → sprawling; contemplative → buzzing | Exposure, arrival |
| Scouting → Dialogue | Sprawling → tight; buzzing → measured; environmental → psychological | Pressure narrows |
| Dialogue → Loft | Theatrical → private; pressure → accumulation; cool → warm | Return, reckoning |
| Any state → The Show | Familiar space made strange; private → public; warmth formalized into cold track light | Vulnerability |
| Menu → Loft | Romantic exterior → inhabited interior; hushed → contemplative; night → amber afternoon | Beginning |

---

## 3. Shape Language

### 3.1 Character Silhouette Philosophy

**The governing rule:** Every character reads as a single dominant geometric argument — not a realistic body, not a stylized average, but a shape that carries an opinion about that person.

**Body archetype vocabulary — 3 silhouette tiers:**

**Tier 1 — Player Character (Protagonist)**
Reads as *kinetic asymmetry*: a compact, slightly hunched torso (self-protective shape of someone used to making themselves fit) set against expressive, wide-ranging arms. Arms are slightly too long for the body. Hands are oversized relative to the head — intentional. The hands are the protagonist's primary emotional instrument. In dialogue close-ups, they carry what the face withholds. In Scouting, they gesture at what the player should look at next. Posture vocabulary: permanently mid-lean — never fully upright, never defeated. Silhouette reads as a forward-tilted wedge with tentacles.

*Haring inheritance*: Haring figures have no face — the body carries the expression. The protagonist's oversized hands are the direct visual inheritance of that principle.

**Tier 2 — Key NPCs**
Each key NPC claims one pure geometric primary shape with a contradicting secondary detail that creates visual irony — the contradiction encodes their narrative function. Illustrative examples (to be developed into full character sheets in Section 5):
- **The Gallerist**: perfect vertical rectangle, very tall and narrow. Stiff. One always-visible accessory conspicuously wrong (too-small hat, one earring, sleeves too short). Rectangle = uptown authority; wrong detail = performance underneath.
- **The Artist**: organic irregular blob — clothes layered beyond utility, hair occupying significant negative space. Reads as a cloud with feet. Contradiction: feet always planted, grounded against the visual chaos above.
- **The Collector**: wide stable trapezoid — heavy, low center of gravity, prosperous. Contradiction: moves with quick birdlike head turns. Body says settled; movement says hungry.
- **The Rival Curator**: triangle, point down — inverted, precarious, dynamic. Perfect grooming. Someone who has built a lot on a narrow foundation.

**Tier 3 — Background figures**
Simplified, interchangeable silhouettes from a vocabulary of five base shapes: oval, vertical rectangle, wide rectangle, triangle-up, irregular blob. No background figure may share its silhouette with a Tier 1 or Tier 2 character. Background figures are visual texture and scale reference — not designed to attract attention.

**Dominant posture vocabulary:**
- *Lean*: the default. Characters lean toward things they want, away from things they fear. Lean angle is a readability instrument.
- *Planted*: power or immovability. The Collector plants. The Gallerist plants. The protagonist almost never plants — when she does, it is a significant character beat.
- *Animated scatter*: artists, musicians, hustlers. Limbs displaced, weight unstable. Carries the Haring/Basquiat energy — body as gesture, not posture.

*Identity statement connection*: "Made in a squat the night before the opening" — postures should look like nobody held still long enough to be properly drawn. Characters captured mid-something.

---

### 3.2 Environment Geometry

**The governing rule:** Geometry carries class and authenticity. Authentic Bronx spaces are impure — organic modification of industrial rectangles. Uptown pretentious spaces are aggressively geometric, but the geometry is chosen, not inherited.

**Bronx / Authentic interior vocabulary**

The foundational geometry is the industrial rectangle (loft, squat, warehouse), but every authentic space has been *metabolized* by its inhabitants:
- **Interrupted edges**: walls that were once doorways, poorly plastered over. Window frames extended by plywood. Shelves made from doors on sawhorses.
- **Stacked accumulation**: objects form irregular stepped silhouettes on every horizontal surface. The outline of a shelf of books is a ragged skyline, not a flat line.
- **Diagonal intrusion**: pipes, conduit, propped canvases, leaning objects introduce diagonals into rectilinear structures. Diagonals signal inhabitation.
- **Organic edge on hard structure**: tape residue, paint drip profiles, water stains. The edge of a wall is never a pure line.

The Loft specifically: hung art creates a secondary geometric layer — rectangles within rectangles, at slightly non-orthogonal angles (never hung perfectly level).

**Uptown / Pretentious interior vocabulary**

Defined by *chosen geometry* — selected for what it communicates, not evolved from use:
- Triangular and trapezoidal wall treatments referencing minimalist sculpture
- Intentional negative space: objects placed to breathe — only the wealthy can afford empty space
- Clean edges everywhere: no modification language, no intrusion. Surfaces are surfaces, not histories.
- One dramatic curve: a curved bar, round skylight, or sweeping staircase signals expensive design.

*The visual irony that must read*: uptown spaces are geometrically more complex (chosen angles, designed curves) but feel sterile. Bronx spaces are geometrically simpler (industrial rectangles) but feel inhabited. Complexity is not richness in this world.

**Exterior / Scouting vocabulary**

Additive and layered — fire escapes stack on building faces, signage overrides architecture, graffiti overlays both:
- Hard vertical and horizontal from building structure
- Interrupted and overlaid by organic diagonal (fire escapes, scaffolding, cables)
- Graffiti letterforms as geometric elements — Wild Style tags give a wall geometric complexity that a blank wall does not have
- Ground-level clutter: the sidewalk plane is always interrupted (cracks, hydrants, trash bags as organic lumps, crates)

---

### 3.3 UI Shape Grammar

**The governing rule:** The UI is a fifth character in this game — it reads like a handmade object inside the world, not a software layer on top of it. The interface should look like it was designed by the protagonist on a night she had too much coffee and not enough sleep.

**Overall UI posture:**
- **No pixel-perfect borders.** Every UI panel, button, and frame has a slightly irregular edge — 1–2 pixel variation in stroke weight at corners, deliberate imperfection. Borders read as drawn, not computed.
- **No centered type.** UI text is left-justified with slight horizontal offset — the alignment of someone typing on a non-standard surface. Text blocks have irregular leading.
- **Frames are physical objects.** Inventory panels, dialogue boxes, and map overlays read as things — a notepad pinned to a corkboard, a torn piece of cardstock, a rubber-stamped label. Each UI element has a material metaphor anchoring it in the world.

**Cursor (locked: protagonist's hand):**
The cursor is the protagonist's hand — her specific style, skin tone, drawn in character. Not a generic point, not a software arrow. Interaction states:
- *Default*: hand open, relaxed, slightly curled. Loose, not attention-demanding.
- *Hotspot hover*: hand closes into a loose grip, finger pointing. "I could take that." Weight forward.
- *Dialogue / Talk*: two fingers extended — the classic "I have something to say" gesture. Haring gestural vocabulary.
- *Blocked*: hand palm-out, slight backward lean. Communicates stop without a text label.

The cursor is always the protagonist's hand. It never becomes a generic game cursor shape. The player is always physically in the space, not hovering above it.

**Hotspot indicators (locked: chalk outline — flag for technical feasibility check):**
When the cursor passes over a hotspot, the object receives a hand-drawn chalk-white outline — irregular, slightly overdrawn at corners (the way a person draws quickly), fading at one edge as if the chalk ran low. Reads as: someone has already noticed this. Disappears when cursor leaves.

No "hotspot reveal" mode flooding the screen. Hotspots are sized generously for findability, but not announced.

> **Technical flag:** Chalk-outline hotspot rendering must be validated with technical-artist for 256-color feasibility before implementation.

**Inventory:**
Items drawn at consistent scale reading as small objects sketched in a notebook. Items have slightly tilted presentation — nothing sits perfectly flat. Item labels are hand-lettered (see Section 7). The inventory frame reads as a physical panel with visible edge wear at corners.

---

### 3.4 Hero Shapes vs. Supporting Shapes

**The governing rule:** In every scene, one thing must be fighting to get looked at first. The player must always know where to go next.

**The hierarchy instrument stack (in order of power):**

1. **Silhouette edge contrast.** The most important object or character has the sharpest, most distinct edge against its background. Background figures have soft or low-contrast edges.
2. **Shape singularity.** The hero shape is the geometrically distinct thing. In the Loft, the featured artwork is the lone rectangle on a textured wall. In Scouting, a key NPC is the single vertical among horizontal masses.
3. **Negative space allocation.** The protagonist and key NPCs are given uncluttered ground when their presence is load-bearing. Clutter is redistributed, not removed.
4. **Oversize as signal.** Any object the player needs to notice is drawn at 110–120% of physically correct scale — just slightly too present. Applied with visual identity in mind: oversize reads as expressive emphasis, not game-UI callout.

> **Playtesting flag:** The 110–120% oversize convention must be validated in prototype — the specific percentage should be tuned, not assumed.

**The Show — special case:**
During The Show, the hung artwork is the protagonist of the scene. Hierarchy inverts: crowd becomes visual noise; artwork becomes the singular hero shape with maximum edge contrast and negative space. The player-character reads smaller and less distinct than normal — intentional. She is the smallest presence in her own event.

**Bronx vs. Uptown hierarchy contrast:**
- *Bronx spaces*: hierarchy via shape singularity and silhouette edge. The important thing is the only clean thing in a busy field.
- *Uptown spaces*: hierarchy via negative space. The important thing is the only thing in its negative space island.

This creates mechanical contrast: Bronx environments require active reading. Uptown environments hand the player the hierarchy. The visual design encodes the game's thesis — the spaces that produce real art are the harder ones to read.

---

## 4. Color System

### 4.1 Design Foundation: 256-Color VGA as Aesthetic Ally

This game runs on a 256-color VGA palette. That constraint is not a compromise — it is a period-correct technical condition the visual identity actively exploits. The limited palette enforces the same economy of means that defined the art this game is about. Dithering and stippling are treated as first-class painting techniques, not fallbacks. Banding at the edge of a color transition is treated as brushwork, not an error.

Two governing constraints shape every decision below:
1. **Color temperature** is the primary emotional instrument — warm to cool is private to public, authentic to pretentious, safe to exposed.
2. **Saturation** is the primary narrative signal — high saturation marks the alive and important; low saturation marks the receding and institutional.

---

### 4.2 Primary Palette — 7 Named Colors with Roles

These seven colors are the load-bearing structural elements of the entire visual language. Every other palette color is a value step of these, a dithered mix, or an environment-specific accent. No scene should require more than five of these seven simultaneously.

---

**1. Bronx Amber** — `~#C8820A` (hue 35–38°, mid-high saturation, mid value)

The warmth of everything that matters. The color of the Loft at the hour when the skylight turns paint on walls into gold that cost nothing. Incandescent bulbs, sodium streetlights, lived-in spaces that have become self-portraits.

*Semantic weight:* Safety, authorship, the private and earned. When you see Bronx Amber, you are somewhere true. This is the home color — it announces "someone made something here." In Scouting, flashes of Bronx Amber (a lit window, a vendor's lamp) mark spaces worth entering.

*VGA note:* Two palette slots — base tone and one lighter value step.

---

**2. Cadmium Loud** — `~#E8460A` (hue 18–22°, high saturation, mid-high value)

The red-orange of urgency, spectacle, and slightly too much personality. Hand-painted signage, the emergency exit sign nobody maintains, a key NPC's coat that announces them from across the room before their face does. Not fire-truck red — warmer, more human, like paint squeezed straight from the tube onto a canvas that wasn't ready.

*Semantic weight:* Attention is required here. In the semantic system, it is the danger/threat signal when paired with Ink Black, and the authentic-art signal when appearing in environment art. Every use makes a claim.

*VGA note:* One palette slot.

---

**3. Ink Black** — `~#1A1510` (hue 30–35° tinted black, near-zero value)

Not pure software black. The black of a dried Sharpie on cold paper — warm-tinted, slightly brown. Basquiat's linework. Graffiti done at 2am. The interior of a closet where the bulb burned out three months ago.

*Semantic weight:* The ground. The container. Every other color is a figure against Ink Black. In deep shadow, characters are either dangerous or about to tell you something true.

*VGA note:* The single most frequently used color. Cannot be sacrificed for any near-duplicate.

---

**4. Institutional Grey** — `~#9A9A8C` (hue 60–70° desaturated, mid value)

The color of things that have been here longer than anyone cared to notice and will be here after everyone leaves. Concrete, plaster, poured sidewalk, fluorescent-lit hallway. Every uptown gallery wall painted the same non-color since 1974.

*Semantic weight:* Bureaucracy, indifference, pretension by subtraction. The color money uses when it wants to feel like it has no opinion. Institutional Grey against Bronx Amber is the game's primary environmental contrast — two spaces, two value systems, the same city.

*VGA note:* Three palette slots — mid-grey (uptown walls), cooler lighter step (uptown highlight), darker warm-grey (Bronx plaster).

---

**5. Gallery White** — `~#F2EDDF` (hue 45–50° warm tint, near-maximum value)

Not pure white. The slightly warm, slightly aged white of gallery walls that still have some personality, of natural light through a skylight, of paper that has been handled. The white of a canvas edge. Also the white of chalk on pavement — connecting it to the hotspot indicator system.

*Semantic weight:* Light source, revelation, the art object. When Gallery White appears, it is usually a canvas, a light source, or a page. In The Show, Gallery White is the brightest value in the scene. It marks things that are real.

*VGA note:* One palette slot. Dithering with Bronx Amber creates warm-highlight range. Dithering with Institutional Grey creates cool-highlight range.

---

**6. Cerulean Intrusion** — `~#4478B4` (hue 215–220°, mid saturation, mid value)

A specific, opinionated blue — not sky blue, not navy, not corporate. The blue of a clear sky seen through a Bronx fire escape at midday, of denim washed so many times it has achieved honesty, of the gap between two buildings in late October.

*Semantic weight:* Opportunity, possibility, the outside world intruding. Appears as environmental accent in Bronx and Scouting scenes. In the semantic system, marks reward and opportunity as an accent against warm backgrounds — the right piece in the wrong place.

*VGA note:* Two palette slots — base blue and one lighter value step for sky gradients.

---

**7. Dealer's Gold** — `~#D4AF37` (hue 44–48°, high saturation, mid-high value)

Money. Not authentic gold — the gold of a watch face under fluorescent light, a gallery price tag, the Collector's signet ring. A step yellower than Bronx Amber and significantly more saturated. Same temperature family, opposite moral valence: Bronx Amber is warm because it was earned. Dealer's Gold is warm because it is for sale.

*Semantic weight:* Commerce, the art market, transactions. Appears on price tags, in the Collector's design, in typography when a sale closes. In the Bronx, it only appears when money is changing hands — making it an alert. The color is not evil; money is necessary. But it always marks the transactional layer.

*VGA note:* One palette slot.

---

### 4.3 Extended Palette Structure

| Zone | Palette slots | Contents |
|---|---|---|
| Primary 7 | 11 slots | Named colors + value steps as described |
| Environment accent (warm) | 20 slots | Brick reds, ochres, rust — Loft and Bronx textures |
| Environment accent (cool) | 20 slots | Sky blues, shadow violets, cool greys — exterior and uptown |
| Character skin/hair range | 30 slots | Broad skin tone range for protagonist and NPCs |
| Art-object colors | 40 slots | Reserved for in-game artwork canvases — may use any hue |
| Dither/transition buffer | 50 slots | Near-duplicates enabling dithered transitions between primaries |
| UI and text | 15 slots | Fixed-function colors for UI panels and legibility |
| Reserved/overflow | 70 slots | Remaining budget for environment-specific needs per scene |

> **Note:** The art-object zone (40 slots) is reserved specifically so hung art can carry colors that do not appear elsewhere in the scene — making each piece visually legible as a foreign object, another consciousness intruding on the protagonist's space. If palette budget becomes a constraint, this zone is the first to revisit.

---

### 4.4 Semantic Color Vocabulary

These are the game's color contracts with the player. Every instance must be consistent. All semantic colors are paired with at least one non-color backup cue — no semantic signal is color-only.

| Semantic | Primary color signal | Backup cues |
|---|---|---|
| **Danger / Threat** | Cadmium Loud at high saturation against Ink Black | Angular posture, dissonant bass note |
| **Opportunity / Reward** | Cerulean Intrusion as accent against warm backgrounds | Object-level position (low screen), discovery chime |
| **Social Warmth** | Bronx Amber warming the environmental light around the character | Leaning toward posture, warmer ambient |
| **Social Coldness** | Institutional Grey pulling color temperature toward cool (colorlessness, not blue) | Leaning away, crowd noise dropping |
| **Money / Commerce** | Dealer's Gold as accent on transactional element | Coin/currency icon always paired |
| **Authentic Art** | Gallery White canvas + Art-object zone colors intruding on environment palette | Irregular hang angle, visible brushwork |
| **Pretentious Art** | Institutional Grey dominant + Dealer's Gold accent, correctly installed | Perfect level hang, clean edge, limited palette on canvas |

*The authentic/pretentious art contrast must be felt, not read. The player should prefer the messy disruptive piece before they consciously know why.*

> **Design flag:** If any narrative beat involves authentic art in an uptown gallery or vice versa, the visual dissonance of the color system becomes a story beat — handle deliberately.

---

### 4.5 Per-Environment Color Keys

**The Loft**
- Dominant: yellow-orange (30–45°), warm (2700–3000K equivalent), mid-high saturation in lit areas
- Signature 1: Bronx Amber on floor and lower walls catching low-angle skylight
- Signature 2: Gallery White as canvas faces and light-source spill
- The hung art introduces Art-object palette colors against the warm field — each piece is a visual interrupt that makes the warm ground feel richer

**Scouting — Street (daytime)**
- Dominant: neutral bleached (yellow-grey, very low saturation), harsh midday (5000–5500K)
- Signature 1: Institutional Grey on building faces and sidewalk
- Signature 2: Cadmium Loud on signage, fire hydrants, and any narrative-relevant NPC
- Most desaturated environment in the game — a discovered artwork here reads electrifyingly out of place

**Scouting — Flea Market**
- Dominant: warm-neutral, heterogeneous — every stall has a different palette (high chaos, intentional)
- Signature 1: Bronx Amber on canvas awnings and bare-bulb vendor lights
- Signature 2: Cerulean Intrusion as the sky above the stalls — the one calm note above the noise, the visual rest point
- Characters worth pursuing get a slight warm rim light to read against the heterogeneous background

**Scouting — Artists' Squat (night)**
- Dominant: Ink Black (80%+ of the scene), extreme chiaroscuro
- Signature 1: Ink Black as overwhelming ground
- Signature 2: Cadmium Loud / Bronx Amber at work-light islands — maximum saturation contrast
- Characters in partial shadow must read with 30–40% of silhouette visible minimum

**Scouting — Uptown Gallery**
- Dominant: cool neutral (200–220°, near-zero saturation), institutional (4500–6000K)
- Signature 1: Institutional Grey on every wall and floor surface
- Signature 2: Dealer's Gold as the sole warm accent — frames, reception hardware, the Collector's accessories
- The most colorless environment in the game. Players who know the Loft will feel the warmth withdrawal immediately.

**Dialogue / Negotiation**
- Inherits from location, but background desaturates 30–40% to near Institutional Grey
- Character face is warm or cool depending on social warmth/coldness semantic
- Character costume color becomes their identity color at close-up scale

**The Show**
- Split dominant: Gallery White / cool blue-white (5500–6500K) on art; Bronx Amber on crowd
- Signature 1: Gallery White as the brightest value, hitting the hung art
- Signature 2: Bronx Amber in the moving crowd — the warmth of living, nervous people
- The only state where all 7 primaries may appear simultaneously

**Menus / Title Screen**
- Dominant: deep indigo (240–260°, mid saturation, near-black) — the one deliberate non-world-palette dominant, used because the menu is a poster, not a game screen
- Signature 1: indigo sky as romantic painted-night rather than flat black
- Signature 2: Bronx Amber and Cadmium Loud as window and streetlight warmth punctuating the cool ground

---

### 4.6 UI Palette

The UI palette is a constrained subset of the world palette. No color appears in the UI that does not exist in the world. No pure RGB primaries. No pure white. The HUD is made of world materials.

| UI element | Color | World source |
|---|---|---|
| Dialogue box background | Ink Black at 90% | Loft shadow — dark paper/corkboard material |
| Dialogue box border | Bronx Amber, thin irregular stroke | Loft ambient — a frame of Loft material |
| Primary text | Gallery White | Canvas / light source — warm white reads hand-lettered |
| Secondary / inactive text | Institutional Grey | Receding — inactive options feel uptown |
| Inventory panel | Ink Black background, Bronx Amber frame | Protagonist's notebook |
| Inventory labels | Gallery White, hand-lettered style | Canvas |
| Hotspot chalk outline | Gallery White, irregular, slightly overdrawn | Chalk on wall |
| Active / selected state | Cadmium Loud, thin accent mark | Attention signal at low intensity |
| Hover state | Bronx Amber, one value step brighter | Warmth increasing toward choice |
| Disabled / locked | Institutional Grey dominant | Uptown — correct, empty, inaccessible |
| Money / transaction UI | Dealer's Gold accent | Commerce signal — always paired with coin icon |
| Danger / warning UI | Cadmium Loud + Ink Black | Consistent with environmental danger signal |

---

### 4.7 Colorblind Safety

Three at-risk pairs, each with non-color backup cues:

**Cadmium Loud (danger) vs. Cerulean Intrusion (opportunity)**
May shift to similar mid-value desaturated tones under protanopia/deuteranopia.
- Shape backup: danger = angular/sharp shapes; opportunity = rounded/open shapes
- Position backup: danger at character/NPC level (mid-screen); opportunity at object level (low screen)
- Sound backup: danger = dissonant bass note; opportunity = discovery chime

**Bronx Amber (warmth) vs. Dealer's Gold (commerce)**
Similar yellow-orange range under color deficiency.
- Saturation backup: Dealer's Gold is significantly more saturated — reads as more intense even when hue is indistinguishable
- Context lock: Dealer's Gold never appears in the Loft or Squat — context removes the need to distinguish by hue
- Icon backup: every transaction element carries a coin/currency icon, independent of color

**Gallery White (authentic art) vs. Institutional Grey (pretentious/cold)**
A value distinction, at risk under low-contrast viewing.
- Texture backup: authentic art has visible brushwork and irregular edges; pretentious art has clean consistent surfaces
- Hang angle backup: authentic art is never quite level; pretentious art is perfectly installed
- Canvas color backup: authentic art introduces Art-object zone colors; pretentious art uses monochromatic or limited palette

**General principle:** The roughness aesthetic is a colorblind ally. Every object carries material texture, edge character, and gestural mark-making. Semantic information is distributed across multiple visual channels. Design every semantic use to survive greyscale.

---

## 5. Character Design Direction

### 5.1 Protagonist Visual Archetype

**Who she is before she speaks**

The protagonist is a Bronx curator in her late twenties or early thirties operating entirely outside the systems built for people like her — resourceful, over-extended, and correct about almost everything in a world that has not yet caught up with her.

Shape is locked in Section 3.1: kinetic asymmetry, arms slightly too long, hands oversized, permanently mid-lean. Section 5 adds the specific character on top of that structure.

**Face and expression philosophy**

Her face is a negotiation tool, not a mirror. She controls what it shows. The default expression is *attentive skepticism* — not hostility, but practiced wariness. The emotional truth lives in the hands (Section 3.1, Haring inheritance) and in brief involuntary face movements — the half-second before the mask re-settles. Animation must catch that half-second. It is the most important face she makes.

Head proportion: slightly enlarged relative to realistic figure but not cartoon-exaggerated. Simon the Sorcerer 2 reference — expressive without losing plausibility. See Section 5.4 for full proportion breakdown.

**Costume as argument**

Three jobs: (1) establish class and context immediately — she is not uptown and not trying to be; (2) function as her identity color at dialogue close-up scale; (3) carry the worn-but-chosen quality that distinguishes authentic Bronx aesthetic from poverty signaling.

Costume direction: layers that do not match but work. Thrifted oversized jacket with one identifiable graphic or pattern — the single visual hook that reads at silhouette scale. Paint or mark-making residue somewhere consistent — evidence of her other life as a maker. Practical footwear, never heels. Hair at distinctive silhouette scale — must be unique across the entire cast.

**Identity color: Cerulean Intrusion** (`~#4478B4`)

Semantic weight: opportunity, possibility, the outside world intruding (Section 4.2). She is the intrusion the scene requires. At dialogue close-up scale, Cerulean Intrusion appears as the dominant chromatic note in her costume — a jacket, a shirt, something close to the face. Not a minor accessory. The dominant note.

> Cross-section note: Cerulean Intrusion is also the sky color in the Flea Market environment (Section 4.5). This is intentional — the protagonist and the open sky above the market share the same visual signal. She belongs in motion.

**Idle animation philosophy**

She is never still in the way a neutral character is still. Idle animation has weight-shifting, a glance, a hand adjustment — not fidgeting, aliveness. The idle state looks like a brief pause in motion, not rest.

---

### 5.2 NPC Design Rules

**The governing structure: shape plus contradiction** (locked in Section 3.1)

Every key NPC claims one pure geometric primary shape with a contradicting secondary detail. Section 5 codifies this into a repeatable system.

**Step 1: Assign social position**

| Social position | Shape tendency | Posture |
|---|---|---|
| Institutional power (gallerists, critics) | Vertical rectangle — height is authority | Planted — does not lean toward what it wants |
| Inherited wealth (collectors, patrons) | Wide stable trapezoid — horizontal mass | Planted body, birdlike head |
| Creative class, established (successful artists) | Irregular organic blob — clothes and hair extend silhouette | Animated scatter |
| Creative class, struggling (unknown artists, hustlers) | Triangle-up — narrow base, wide top | Lean — toward opportunity, away from confrontation |
| Rival / antagonist (competing curators) | Triangle-down, inverted — dynamic, precarious | Mid-lean that reads as aggression, not openness |

**Step 2: Assign the contradiction**

Rules for valid contradictions:
- Visible at 100×100 silhouette scale or in the first two seconds of animation
- Must encode the character's narrative function — the gap between projection and reality
- Must not repeat a contradiction type already assigned to another character

Contradiction type vocabulary:
- **Accessory wrong**: one element of dress aggressively out of register with the rest
- **Movement wrong**: body shape says one thing, movement pattern says another
- **Scale wrong**: one body part drawn at a scale that does not match the rest
- **Material wrong**: expensive costume carries one conspicuously cheap object, or vice versa
- **Finish wrong**: clean confident linework carries one element with a sketchy, unresolved edge

**Step 3: Assign identity color**

Identity colors cannot be shared between Tier 2 characters. Current allocations:

| Character | Identity color | Semantic meaning |
|---|---|---|
| Protagonist | Cerulean Intrusion | Opportunity, the intruder the scene needs |
| Gallerist | Institutional Grey | Authority that empties rooms of warmth |
| The Artist | Bronx Amber | Authentic maker — same color as the Loft itself |
| The Collector | Dealer's Gold | The transactional layer made visible |
| The Rival Curator | Cadmium Loud | Danger and spectacle — always slightly too much |

> **Palette flag:** Ink Black and Gallery White are reserved as world colors — ground and revelation for the entire game. They are not assigned to any character. Any character added after the initial five must derive their identity color from the extended palette zone (Section 4.3), never a primary already assigned.

**Visible class system in the design language**

- Quantity of silhouette detail scales inversely with institutional power. Institutional characters have clean, uncluttered silhouettes. Street-level characters have dense, layered, accumulated ones.
- Line confidence is a class signal. Institutional characters are drawn with consistent line weight. Artists and street figures have varying weight, hesitations, overdraws.
- Palette position: wealthy characters pull toward Institutional Grey and Dealer's Gold. Bronx and street characters pull toward Bronx Amber, Cadmium Loud, and Cerulean Intrusion.
- Costume fit: wealthy characters wear clothes that fit. Everyone else wears clothes that fit approximately — oversized, layered, tied, pinned.

The protagonist is the deliberate exception — she reads as Bronx in silhouette and posture but carries Cerulean Intrusion, marking her as the player's agent in both worlds.

---

### 5.3 Expression and Pose Vocabulary

**Stylization level**

Expressive but not rubbery. Reference: a good editorial cartoonist working at speed — forms that push to make emotion legible without losing the weight of a real face. More expressive than Simon the Sorcerer 2's grounded approach; less than face-pull animation. Comedy operates at the level of situation and character, not facial contortion.

Every expression must be readable at dialogue close-up scale (~200px face height in VGA) AND reduce to a recognizable emotional signal at walking-sprite scale (~30–40px face height).

**Protagonist expression sheet — 12 required expressions**

| Expression | Character note |
|---|---|
| Attentive skepticism | The default. Eyes slightly narrowed, mouth neutral. Mask up. |
| Genuine interest | Mask drops slightly — eyes wider, head angle shifts toward source. Involuntary. |
| Working the room | Practiced warmth. Mouth engaged, eyes still assessing. The two do not match. |
| Caught out | The half-second before recovery. Must be timed in animation, not held. |
| Delight at absurdity | Full, uncomplicated. The rarest expression. Appears when the world delivers something too good to guard against. |
| Refusal | Not anger. Stillness. The face closes. The hands go quiet. |
| Strategic agreement | Nodding while the eyes disagree. Must read at small scale. |
| Disgust | Reserved for bad art and bad faith. Not subtle. |
| Calculating | Mid-distance look, slightly upward. A plan forming, visibly. |
| Genuine hurt | No mask at all. Used once or twice in the entire game. Weight must be real. |
| Pride without permission | Someone else is getting credit for her find. Pride expressed while something else is performed. |
| The pitch | Full projection — performing competence and belief simultaneously. The closest she gets to pure openness. |

**NPC expression rules — 6 required expressions minimum**

- Agreement (with visible subtext about what it costs them)
- Refusal (in their specific register — each character's refusal looks different)
- Surprise (calibrated to their self-control)
- Deception (their specific tell — consistent, learnable by the player)
- Genuine emotion (the moment of authenticity behind the role)
- Transaction mode (the specific face when the deal is actually happening)

Each NPC's deception tell is a hard rule: one specific visible tell, assigned in the expression sheet, appearing every time that character is being deceptive. It never changes.

**Key pose vocabulary — dialogue states (5 required poses per character)**

| Pose | Body language |
|---|---|
| Listening | Weight slightly back, arms receiving, face open — actively tracking |
| Proposition / pitch | Weight forward, gesture leading — the hand arrives before the words |
| Refusal | Body closes — crossed arms, or planted with weight redistributed backward. Each character's refusal pose must read distinct. |
| Deception | Posture is fractionally wrong in one specific way unique to that character — their consistent tell |
| Genuine register | The pose when they stop performing. Usually simpler, smaller, less composed than their default. The most important pose to get right. |

> **Animation note:** Dialogue poses should transition, not cut. The protagonist in particular should arrive at a pose through movement, not appear in it.

---

### 5.4 Scale and Proportion Philosophy

**Head-to-body ratio**

The protagonist reads as 5.5–6 heads tall — not 4 (full cartoon), not 7.5 (realistic). Simon the Sorcerer 2 reference sits at roughly 5–6 heads and operates in this range successfully. Hands at 115–125% of what the proportion would produce — hard rule for the protagonist, soft guideline for NPCs.

**NPC proportion variation**

| Character | Head ratio | Reasoning |
|---|---|---|
| Gallerist | 6.5–7 heads | Emphasizes the vertical rectangle — taller than everyone |
| The Artist | 4.5–5 heads | Shorter, denser — the organic blob reads as mass at this ratio |
| The Collector | 4–4.5 heads | Lowest ratio — birdlike head-movement contradiction plays best here |
| The Rival | 6–6.5 heads | Similar height to protagonist, opposite visual energy |

**Background figures (Tier 3)**

All drawn to the same simplified template: 5 heads tall, arms at rest, less costume detail than Tier 1/2. They are figures, not characters — scale reference and crowd texture.

**VGA constraint note**

At 256-color VGA resolution, a full-body protagonist walking sprite is approximately 40–50 pixels tall. Expression is not readable at this scale — posture and silhouette carry everything. The face design is for close-up; the body design is for the world.

> **Technical flag:** At 40–50px walking height, hand proportion at 115–125% may read as visual noise rather than expressiveness. Validate the hand proportion rule at actual sprite scale early in production.

---

### 5.5 Character Consistency Rules

**Hard rules — non-negotiable**

1. **Silhouette uniqueness.** No two characters, including background figures, share a primary silhouette shape, hairstyle, and dominant costume element in combination.
2. **Identity color exclusivity.** No two Tier 1 or Tier 2 characters share an identity color. Tier 3 figures draw from Institutional Grey and Bronx Amber only, in desaturated variants.
3. **The hand rule (protagonist only).** Her hands are always oversized at 115–125% — in all animation states, all scales.
4. **Deception tell consistency.** Each Tier 2 NPC has one assigned tell. It appears every time that character is being deceptive. It never changes.
5. **Linework register.** All characters are drawn with visible, hand-made linework — varying weight, some overdraws, no machine-perfect stroke. A character drawn with uniform clean linework violates Section 1, Principle 3.
6. **The squat test.** Before entering production, any character design must pass the one-line visual rule. Gallery characters who appear in the game must look like they are trying to be in a gallery — which reads differently from actually belonging there.

**Soft guidelines — deviation requires art direction sign-off**

1. New characters should fall within the 4–7 head proportion range.
2. Costume colors should draw from the named primary palette or its extended zones (Section 4.3).
3. New characters should use the three established posture archetypes: lean, planted, or animated scatter.
4. Tier 2 NPCs: minimum six expressions. Minor NPCs (one to two scenes): minimum three.
5. Roughness calibration: characters designed later must match the roughness register of the first batch. If production quality improves over time, revise early work upward — do not allow later characters to drift toward cleaner execution.

**Cross-artist consistency protocol**

The protagonist's sprite is the reference scale anchor. All other character sizes are defined relative to her. Any new character must be submitted for art direction review against the existing cast before production begins. A side-by-side scale check at actual sprite size is required before final — proportion drift between artists is the most common consistency failure.

---

## 6. Environment Design Language

### 6.1 Architectural Grounding — The Two Worlds in the Same City

**The governing rule:** Every space is either metabolized or curated. Metabolized spaces are Bronx-authentic — industrial structures lived in hard enough to become something else. Curated spaces are uptown-pretentious — designed to project an idea of themselves before you walk through the door. The visual vocabulary of each must be irreconcilably different. The game's thesis lives in the gap between them.

---

**Authentic Bronx Spaces**

The prototype: South Bronx manufacturing loft, 1975–1990. A building that once housed a garment workshop or light-industrial concern, now occupied on expired leases or none. The visible history is load-bearing.

Required architectural features in Bronx/authentic interiors:
- **Stamped tin ceilings** at 12–14 foot height, panels warped or partially collapsed in one corner, paint layered until the pattern is readable but blurred. Tin ceiling signals "this was something before it was yours."
- **Industrial steel casement windows**, multi-pane, often painted shut except one sash. Frames oxidized to ochre. Scale is too large for a domestic space — implying the building's original industrial breath.
- **Exposed brick walls** with interrupted plaster patches — not boutique-hotel exposed brick, but brick revealed because plaster failed, then painted over in the '50s, again in the '70s, now showing both paint layers plus the brick as a three-era geological record. Warm orange-red, cooled by aged paint film to a desaturated version.
- **Visible conduit and pipes** running diagonally at angles never intended to be decorative. Steam pipes with insulation unwrapped at one end. Electrical conduit in thick aluminum runs — not concealed.
- **Wide-plank wood floors**, probably Douglas fir, worn dark amber at traffic lines, lighter in unwalked corners. Gaps between planks large enough to lose small objects.
- **Commercial-grade steel door** with multi-point lock, chain, and padlock. Frame never quite level.
- **One load-bearing steel I-beam column**, painted over many times, functioning as an informal pinboard.

Spatial proportion: wider than deep, taller than residential ceiling. The player reads the space horizontally — the walls are the primary canvas.

---

**Uptown Pretentious Spaces**

The prototype: mid-1980s SoHo or Upper East Side commercial gallery — a former industrial or residential floor gutted and whitened into submission.

Required architectural features in uptown interiors:
- **Perfect plaster walls in Institutional Grey** — not white (which reads as neutral), but the specific grey that reads as a decision. No texture visible. Walls are surfaces, not histories.
- **Poured concrete floor or gallery oak parquet**, both in excellent condition. The floor reads flat — this floor has never had anything fall on it that wasn't immediately cleaned up.
- **Track lighting on a monorail** — clean aluminum, directional, aimed precisely. No lamp is off-axis. More technically sophisticated than the Loft, and less alive.
- **One dramatic formal element** — a wide curved reception desk, a steel-and-glass vitrine, or a floating staircase. The room's single personality gesture. Reads as expensive rather than inhabited.
- **Intentional negative space** — artworks placed with calculated intervals, sightlines between them. Uptown space breathes on a schedule.
- **Helvetica-set labels** perfectly mounted below each artwork. Contrast to every hand-lettered element in the Bronx.
- **No structural column** — the space is engineered to have no interruption.

---

**Exterior / Street Spaces**

Bronx street exteriors read as stratified surfaces — four decades of overlay:
- **Brick facades** interrupted by fire escape zigzags — the fire escape as a second architecture, casting hard diagonal shadows. At night, a silhouette lattice.
- **Ground-level storefronts** with hand-painted signage on wood or metal boards above roll-down security gates. The gate is a metal canvas for graffiti when closed.
- **Hydrants** at sidewalk level — cast-iron, painted city-standard yellow but weathered. Visual anchor for the ground plane and scale reference.
- **Overhead power lines** crossing building to building — not clean arcs, but with sag, junction boxes, and one cable that has lost insulation sleeve over a section.
- **Wild Style graffiti** on building faces — not background decoration but drawn with authorship. Individual letterforms are geometric design elements, not texture fill. Key rule: **if there is a wall, there is a name on it.**

---

### 6.2 Texture Philosophy — Painted Surfaces at VGA Distance

**The governing rule:** At game camera distance, a surface is not a texture in the technical sense — it is a painted description of a surface. Every floor, wall, and piece of furniture reads as painted by a person with an opinion about what that surface is. Dithering patterns are brushstrokes. Color banding is grain.

**Three surface registers applied universally:**

**Register 1 — Primary read (value blocking):** The surface communicates its material through large value shapes, not fine detail. A brick wall reads first as a mid-value warm tone with slightly irregular surface — individual bricks are secondary, possibly implied. The primary read must be correct in greyscale — material is a value-structure argument before it is a color argument.

**Register 2 — Secondary detail (mid-distance texture):** Brick implies horizontal course lines, not individual bricks. Wood implies directional grain rhythm, not individual planks. Plaster implies slight surface variation at value transition edges. Built from the dithering buffer palette — near-duplicate colors in patterns that read as surface variation.

**Register 3 — Local incident (hotspot-level detail):** One or two instances of high-specificity detail per surface zone that make it feel witnessed, not invented. The crack from the upper window frame. The paint drip frozen at knee height on the door. These details appear once per zone and are placed where the eye travels. They are evidence that someone lived here.

| Surface | Primary read | Local incident |
|---|---|---|
| Bronx brick wall | Warm mid-value, irregular horizontal banding | Two or three bricks visibly different — a replacement, a painted-over graffiti ghost |
| Uptown plaster wall | Flat cool mid-value, no surface variation | One hairline crack in the far corner. The room is not quite perfect. |
| Loft wood floor | Directional amber grain, darker at traffic lines | One visible knot, one water stain from a leaky winter |
| Uptown floor | Flat neutral, barely readable surface | Specular reflection from track lighting — polished, cold |
| Loft ceiling (tin) | Dark upper zone, warm tinted | Paint flake descent at one edge, small enough to miss |
| Industrial window glass | Milky, interior-to-exterior value reversal | One cracked pane patched with tape a different color from the frame |
| Furniture (Loft) | Simple value block, wear marks at grip points | One object has something resting on it that has no business being there |
| Furniture (Uptown) | Clean form, surface reflection indicates material | Nothing that wasn't placed. No incident. |

**The practical legibility test:** Paint the room without characters. At 100% view, every surface reads clearly. Add a character. If the character's legs disappear into the floor at any point during a walk cycle, the floor has too much secondary detail — pull back until the character reads.

---

### 6.3 Prop Density Rules — Inhabited vs. Staged

**The governing rule:** A space is inhabited when objects have accumulated over time rather than been placed at once.

**Five signs of genuine inhabitation:**
1. **Stacked heterogeneity**: Objects from different categories coexist on the same surface — art books next to a coffee mug next to a paint-splashed radio.
2. **Interrupted usefulness**: Something being used and set down — a brush resting on an open paint tin, a telephone with the receiver not quite seated.
3. **Unofficial accumulation zones**: Places where things naturally land — the surface next to the door where keys and mail and unidentified objects drift.
4. **Layer depth**: Things visible behind other things — books stacked in front of other books, the back row partially hidden but readable.
5. **The thing that has no reason to be there**: One object in every room that does not obviously belong. Presence without explanation — the signal that the space belongs to a person, not a production designer.

**Prop category vocabulary by space (narrative fills specific objects):**

| Space | Prop categories | Density | Key signal |
|---|---|---|---|
| The Loft — worktable | Art supplies in use, reference materials (catalogues, index cards), personal objects (cups, phone), work-in-progress documentation | High | Every object is a decision the protagonist made |
| The Loft — walls | Hung art (game system), handwritten notes, maps with annotations, personal photographs, work-in-progress canvas | Dense | Walls are the primary content surface |
| The Loft — floor | Magazine stacks, miscellaneous storage (milk crates), abandoned project remnants | Moderate | Accumulation zones, not intentional storage |
| The Loft — windowsill | Plants in various states, art-supply overflow, found objects | Light | The zone of ambiguous attention |
| Artists' Squat | Work in progress, sleeping/living basics, food remnants, tools and materials | High but transient | Inhabited by people who could leave tonight |
| Flea Market | Maximum chaos — every square foot contested | Maximum | Volume creates authenticity; key items oversize for legibility |
| Uptown Gallery | Artwork (mounted, labeled), one minimal reception surface, one vessel for refreshment (no overflow) | Minimal | Emptiness is a power statement |
| Street Exterior | Hydrants, trash bags, crates, parked vehicles — punctuating the ground plane | Medium | Objects define ground plane and provide scale reference |

---

### 6.4 Environmental Storytelling — What the Space Says Before Dialogue

**What a space reveals before anyone speaks:**
- **Occupation:** The work's *stage* (mid-process vs. paused vs. abandoned) is more legible than its type. A loft where everything is mid-process signals someone in a run of good work. Everything stopped signals someone between things.
- **Relationship to money:** Visible throughout. The squat has food that was free or nearly free. The gallery has incidental luxury. The Loft has art supplies at the expense of other things — no new furniture, one working lamp which is a work lamp.
- **Relationship to time:** How long has this space been like this? Evidence: paint layer depth, stack height, a visible calendar date.
- **Relationship to other people:** A second coffee cup. A jacket that doesn't match the loft's character. A photograph including people who are not the protagonist.

---

**The Loft as a changing document — visual timeline across the game**

The Loft changes visually with the narrative arc. These changes must be designed in advance, not improvised:

- **Act 1 (early game):** Walls sparsely hung, three to four pieces isolated on large wall areas. Tracking systems (cards, notes) with fewer entries. Floor stacks lower. Tone: potential, anticipation.
- **Act 2 (mid game):** More art on walls — pieces hanging near each other in adjacencies the player chose. Tracking system denser. New objects on the worktable signaling specific plot events. Tone: momentum.
- **Act 3 (late game):** Walls full. The hanging arrangement is a record of every relationship and decision in the game. One new uptown-world object has arrived — a formal gallery catalogue, a business letter on letterhead. The world is coming to the protagonist. Tone: consequence.

**The ghost wall — hard rule:** When a piece is removed from the Loft (sold, stolen, traded, given away), the wall does not erase it. A slightly-lighter rectangle remains — the patch where the brick did not accumulate the same dust layer, where the paint is fractionally brighter because it was protected. The ghost is always present. The player's choices leave marks.

> **System note:** This requires the game to track wall-position state for every piece. Each hanging position must be a tracked data state, not a background painting. Design the wall system with this persistence requirement from the start.

**Objects that change with relationship state (category rules — specific objects set by narrative):**

| Event | Loft visual change |
|---|---|
| New artist trusted | A new piece arrives — their visual language intruding on the existing palette |
| Artist feels betrayed | Ghost left on wall; OR piece remains but faces the wall |
| Financial success | One new object of fractionally higher quality appears somewhere |
| Financial crisis | Something disappears that was not art |
| The Gallerist visits | One surface area of unusual neatness in the otherwise-accumulated room |

---

### 6.5 Camera and Framing Conventions

**Standard interior view (Loft and Bronx interiors)**

Perspective: low-angle three-quarter, fixed. Camera at slightly below eye-level — approximately waist height on the protagonist. Effects:
1. Ceiling is present but not dominant — the wall is the primary vertical field
2. Floor reads as a strong horizontal plane with implied depth
3. Characters appear at near-full height, slightly heroic — this is the protagonist's space

Depth zones (flat 2D scene, three implied): foreground (protagonist's walking plane, slightly darkened and desaturated), mid-ground (major props and furniture), background (walls with art — the lightest and most detailed zone).

Horizon line: approximately 40% up from frame bottom. Upper zone (walls, ceiling, art) gets more real estate than the lower zone (floor).

**Standard exterior view (Bronx streets)**

Wider field, horizon line 55–60% up from bottom. The street is a wider arena — the protagonist does not own it as she owns the Loft.

Layering: four horizontal bands — ground (sidewalk, most interrupted texture), lower building zone (storefronts, security gates, hydrants), upper building zone (windows, graffiti, fire escapes), sky (clearest zone). The protagonist reads against the lower building zone.

**Dialogue / close-up frame**

The game cuts to a close-up (a different painting, not a zoom). One character occupies 40–60% of frame width from mid-chest or shoulders up. Background is visible but de-emphasized — soft, desaturated, enough to establish location, not enough to compete with the face.

Light source always from one side — never flat-front. Which side is lit is a characterization decision: public face = more composed side lit; genuine disclosure = more expressive/asymmetric side lit.

**The Show frame**

The art on the walls is the foreground of interest. The protagonist reads at crowd-scale — same visual weight as background figures. The paintings are the hierarchy leaders. This is the only scene where the protagonist's visual hierarchy deliberately drops below background figures. **This is intentional and locked.**

Track-lit artwork is the highest-contrast element. Crowd is a warm horizontal mass. Individual faces surface only for specific dialogue beats.

**Composition rules:**

- **Reveal by placement:** Information to notice immediately goes in upper-center or optical center. New hung art. An unexpected arrival.
- **Conceal by edge and shadow:** Discoverable information goes at frame edges (lower-left last) or partially in shadow. These are deliberate secrets.
- **Foreground obstruction rule:** One object in every Loft scene sits in the foreground, partially cutting across the walking plane (corner of a canvas, edge of worktable). Spatial depth device. Must not block hotspots or protagonist path.
- **Leading line convention:** In exterior scenes, architectural elements (fire escape diagonals, sidewalk lines, building edges) lead the eye toward the next point of interest. Replaces explicit "go here" UI markers.
- **Asymmetry rule:** No scene should be symmetrically composed — symmetry reads as designed, institutional, uptown. The uptown gallery is the one permitted exception. It should read as cold because of it.

---

### 6.6 Artwork Media Types — Beyond the Wall

The game's core fantasy is art curation, not art gallery management. The art world this game inhabits — the 1987 Bronx underground — produced work in every medium, much of it explicitly anti-gallery: art that could not be hung, art that colonized space, art that existed only once.

The curation system must support all five media categories below. Each has distinct visual representation requirements, distinct spatial logic, and distinct implications for the ghost wall / ghost floor system.

---

**Media Category 1: Paintings and Prints (Wall-Hung)**

The default medium. Flat rectangles in portrait or landscape orientation, mounted directly on the wall or on a stretcher bar. Ghost wall rule applies in full (Section 6.4).

Visual representation: seen as a framed or unframed rectangle on the wall, visible brushwork or print texture in the surface. When player-placed, the angle is within 5° of level (imprecise, not crooked — imprecision is authentic; extreme crookedness is comedy reserved for specific gags).

*Inventory sprite*: a flat rectangle with minimal perspective foreshortening at the standard tilt angle.

---

**Media Category 2: Works on Paper (Wall-Hung or Stored)**

Drawings, prints, collage, photographs. Lighter visual weight than paintings — thinner profiles, sometimes pinned rather than framed. Edges may have visible damage (torn margin, pin holes at corners).

Visual representation: the material thinness must read. A work on paper is not a painting. The edges tell the story — torn, taped, overhung in stack.

*Ghost rule*: Ghost left is a pin-hole pattern rather than a light rectangle — the surface was touched differently.

*Inventory sprite*: can be rolled (seen in rolled-up form with visible cross-section) or flat. Rolled items use the 2×1 oversized cell format.

---

**Media Category 3: Sculpture and Objects (Floor-Standing or Pedestal)**

Three-dimensional works rendered in 2D perspective. Critical distinction from paintings: these occupy floor space, not wall space. They cast shadows. They block the protagonist's path in specific configurations.

Visual representation: drawn in three-quarter perspective consistent with the scene camera. A sculpture is always shown from the same angle as the environment it's in — no isometric rotation, no view-independent presentation. What the camera sees is what the player gets.

Ghost rule: **Ghost floor** — when a floor-standing sculpture is removed, a slightly-lighter floor area and possibly a scuff or indentation mark remain. Pedestals leave a more defined rectangular ghost. The floor remembers what stood on it.

*Spatial design rule*: Sculptures must be placed in designated floor zones — the game system must prevent overlapping with protagonist walk paths. Each loft scene's floor zones are defined in the scene design spec, not improvised.

*Inventory sprite*: the object in three-quarter view, tilt applied (sculptures tilt as if partially viewed from an angle, not as if floating). 2×1 or 2×2 cell for larger works.

---

**Media Category 4: Installations (Room-Occupying)**

Work that defines or transforms the spatial logic of a room. Rope systems, hanging fabric, arranged found objects across a floor, projected light (if available), wall-to-wall arrangements. An installation is not placed in a room — it *is* the room for the duration of The Show.

Visual representation: unlike individual artworks, an installation is depicted as a background state change — a variant of the scene background itself, not a sprite composited over it. Installing a significant work changes the loft background variant used.

*Ghost rule*: The full Act 2 → Act 3 background variant captures the afterglow of an installation — traces, residue, repositioned furniture that was never quite put back. The ghost of an installation is environmental, not a sprite.

*System design implication*: Installations require a dedicated game mechanic — they are not drag-and-drop like paintings. The curation system must handle them as scene-state transitions, not as object placement. This must be designed before installation artworks are added to the content scope.

---

**Media Category 5: Assemblage and Found Objects (Shelf, Floor, or Wall-Hung)**

Art that incorporates non-art objects: wooden boxes, torn newspapers, wired-together components, street-found materials. These exist on the spectrum between art and prop — which is deliberately ambiguous in the Bronx scene.

Visual representation: drawn with the same material honesty as props (Section 6.3 — wear, origin, inhabitation) but with the compositional intentionality of an artwork. The challenge: the player must be able to read a found-object assemblage as *art*, not as a prop that happens to be on a pedestal. This is achieved through scale (slightly oversize at 110–120%, per Section 6.5 composition rule), mounting context (pedestal, specific hanging), and label presence.

*Ghost rule*: Assemblage ghosts are complex — many components may have been individual props before being incorporated. If a work is deaccessioned, the ghost reflects what the wall/floor looked like with those specific objects present. If the objects are present but no longer framed as art (because they were sold *as objects*, not as art), the ghost is different in character from the removal ghost.

*System design implication*: Assemblage raises the game's central question — what makes something art — at the mechanical level. The curation system must be able to flag an object as "art" or "prop" and allow the player to make that determination in some cases. Design this ambiguity intentionally.

---

**Cross-media visual consistency rule**: Regardless of medium, every work the player can acquire and display must read as authored by a human hand. No medium in this game produces machine-perfect, algorithmically-generated imagery. The constraint from Principle 1 (Painted Not Rendered) applies to the artworks in the game, not just the backgrounds.

The art-object palette zone (Section 4.3 — 40 reserved palette slots) is shared across all media types. A scene with one painting, one sculpture, and one work on paper must allocate those 40 slots across all three. This limits the number of high-chroma artworks visible simultaneously, which is correct: the Bronx underground did not have unlimited resources, and the palette constraint encodes that scarcity.

---

## 7. UI/HUD Visual Direction

### 7.1 Overall UI Philosophy

The UI is organized into three categories, each with a different relationship to the world:

**Diegetic UI** — exists inside the game world, visible to the protagonist:
- The loft walls themselves (artwork positions, chalk lines, tack marks)
- Physical notes, business cards, napkin sketches in the protagonist's possession
- Price tags on artworks (scrawled in marker, not typeset)
- Show invitations received (actual paper objects)

**Semi-diegetic UI** — bridges world and interface, justified as the protagonist's mental state:
- The inventory (felt as the protagonist reaching for their bag)
- Dialogue text (felt as memory of what was said — present tense, not captioned)
- Location name overlays (how the protagonist internally names spaces)

**Non-diegetic UI** — acknowledged frame elements, no pretense of world-existence:
- The cursor
- Save/load and settings menus

*Rule*: If a UI element looks like it was designed by a software company, it is wrong. Every UI element must look like it was made by a person in the world of the game.

---

### 7.2 Dialogue System

**Layout**: Dialogue panel occupies the lower 28% of screen height. No box outline — instead, a ragged-edge Bronx Amber border, 3–5px thick with visible irregularity. Background is a dark semi-transparent wash (Soot Black at 85% opacity) with paint-bleed edges that do not align to a clean rectangle.

**Typography**: Custom pixel font. Minimum 23px line height (scaled proportionally to 1024×768 canvas). All caps or mixed case based on character voice — never system default. Irregular weight variation baked into the font: some strokes are thicker, some letters slightly off-baseline. This is the font design, not a rendering error.

**Speaker identification**: NPC portrait, left-anchored at the bottom of the viewport, with approximately 15% horizontal overlap into the dialogue text panel. The portrait is a hand-drawn character bust rendered in the project's EGA palette. Speaker is also identified by:
1. Text color (each recurring character uses their identity color from Section 5)
2. Sentence rhythm and vocabulary (written into the dialogue script)
3. A 2–3 letter initial tag in the margin, rendered in the same irregular font, scratched rather than typeset (e.g., "JM:" for Jean-Michel-alike, "V:" for protagonist)

*(Updated 2026-05-24 to match Dialogue System GDD — portrait spec takes precedence over the prior "no portrait" ruling.)*

**Text rules**:
- Maximum 3 lines per panel
- No ellipsis for continuation — panel clears and resets
- Player advance: click or spacebar (no auto-advance)
- No typewriter effect — full line appears immediately (typewriter suggests technology; this is memory)

**Emotional emphasis**: Bold weight variation within the font handles emphasis. NO color changes mid-sentence. NO italics. Weight and size shift only.

---

### 7.3 Inventory System

**Access**: Player clicks the protagonist's bag/jacket (semi-diegetic — reaching into the world). Inventory slides in from the left edge: 45% of screen width, full height, 8-frame slide animation (ease-out, no bounce).

**Grid**: 3 columns × 5 rows of 90×90px item cells. Item cells have a pencil-sketch border, slightly irregular. Empty cells show a faint chalk-mark placeholder (not a blank box).

**Item representation**: Each item is a hand-drawn 80×80px sprite within the cell. Items are rendered at an angle (5–15° tilt, consistent per item, not random). Stacked items show a dog-eared corner peek behind the top item.

**Item interaction**: Click to select (item lifts, gains a slight drop shadow painted in, not rendered). Selected item can be:
- Combined with another inventory item (drag onto it)
- Used on a world hotspot (click closes inventory, cursor changes to Grabbed state)
- Examined (right-click or dedicated examine button — opens a text description in the dialogue panel)

**Close**: Click outside inventory area, or press the bag again. Slides out in 5 frames.

---

### 7.4 Hotspot and Interaction Feedback

**Hotspot visualization**: Pre-drawn chalk outline sprites, not generated from object bounds. Each hotspot outline has:
- Overdrawn corners (the line goes past the corner, hand-drawing style)
- Faded inner edge (outer edge solid, inner edge 60% opacity)
- Slight irregularity — no two sides are parallel or equal weight

Hotspot outlines are ALWAYS visible (not hover-reveal). Visibility level: 40% opacity at rest, 100% opacity on hover. This is the Bronx VGA commitment: the world is readable, not a hidden-object puzzle.

**Cursor states** (4 states, all hand-drawn pixel art):
1. *Pointer* (default): An open hand, fingers slightly spread, drawn with deliberate imprecision — the lines don't meet perfectly
2. *Examine* (hover over hotspot): A pointed finger, extended, with a small magnifier icon scratched in beside it
3. *Grabbed* (item selected from inventory): A closed fist gripping the item — the item appears miniaturized below the fist
4. *Blocked* (interaction unavailable): The open hand with an X scratched through it, in Soot Black, 2px weight

**Click confirmation**: On click, an ink-splash appears at the cursor position: 5–7px diameter, 3-frame animation (expand → hold → fade). Color: Gallery White. This is not a particle effect — it is a pre-drawn sprite cycled through 3 frames.

---

### 7.5 HUD

**There is no persistent HUD.**

The screen at rest shows only the game world. No cash display. No reputation meter. No time indicator. No inventory count badge.

Information surfaces through the world:
- Money state: through NPC dialogue, through whether the rent envelope on the kitchen counter has been filled
- Reputation: through how characters greet the protagonist, through who shows up at openings
- Time: through background light changes and the loft's wall clock (diegetic prop)

**Location name**: On scene entry, the location name appears centered, upper third of screen, in the custom pixel font at 2× size. Gallery White, no background. Displayed for 180 frames (3 seconds at 60fps), then fades over 30 frames. Does not reappear on re-entry within the same session.

*Flag for later scope*: When the loan-shark/debt system is added (see game-concept.md Scope Tier 2), the "no persistent HUD" rule will require a diegetic solution for debt pressure — possibly a physical calendar or a threatening note on the loft door. This must be resolved at that system's design stage, not by adding a counter to the HUD.

---

### 7.6 Scene Transitions

**Blot transition**: The primary transition between all scenes. An ink-blot shape expands from the click point (or scene center if triggered by dialogue) to cover the full screen, then recedes to reveal the new scene.

- Expand: 12 frames
- Hold (full black): 4 frames
- Recede: 8 frames
- Total: 24 frames (0.4 seconds at 60fps)

4 pre-drawn blot variants, randomly selected per transition. Each variant has a distinct silhouette — not a circle, not a rectangle. Blob-organic shapes with irregular edges. Rendered in Soot Black.

**No other transitions.** No fades. No wipes. No dissolves. Every scene change is a blot.

---

### 7.7 Hover/Selected Disambiguation

These two states use different colors, different positions, and different shapes — they must never be ambiguous:

| State | Color | Mark | Position |
|---|---|---|---|
| Hover | Bronx Amber | 2×4px pencil-tick mark | Left of element |
| Selected | Cadmium Loud | 1px underline with weight variation | Under element |

These states can coexist on screen (one element hovered, a different element selected) without visual collision because the mark types and positions are mutually exclusive.

*Rule*: Hover feedback is always positional (left mark). Selected feedback is always positional (below). Never reverse these.

---

## 8. Asset Standards

*This section was authored with input from both art direction and technical artist validation. Conflicts are noted and resolved inline.*

---

### 8.0 Governing Constraint: 1024×768 Canonical Resolution

The game renders at **1024×768** upscaled to native display via nearest-neighbor scaling. This is a 4:3 resolution that preserves the period proportions of mid-1990s point-and-click adventure games while giving the UI System the room it needs (see `design/gdd/ui-system.md`). All source artwork is authored at 1024×768 base resolution unless noted. This is the resolution contract the entire asset pipeline is built around.

The 256-color palette constraint is an aesthetic choice maintained independent of resolution. The VGA period palette as artistic discipline remains the governing color constraint at the 1024×768 spatial canvas.

**Godot 4.7 viewport setup**: Set `viewport/size` to 1024×768, `stretch_mode = "canvas_items"`, `aspect = "keep"`. On 1080p displays (1920×1080), the 4:3 content displays at 1440×1080 within the 1920×1080 frame (1.40625× — non-integer; pillarboxed with black bars). Integer scaling (2×) requires 2048×1536, which exceeds 1080p — accept non-integer upscaling on standard displays. On 4K displays (3840×2160): 2.8125× — also non-integer; pillarboxed to 2880×2160. Document the pillarbox policy in the engine configuration before backgrounds go into production.

---

### 8.1 File Format Preferences

**Governing principle**: Format choices must preserve the hand-painted, palette-constrained aesthetic without silent "improvement" at any pipeline stage. Compression that averages adjacent pixels, anti-aliasing at export time, or automatic palette optimization that replaces named colors are all forms of art corruption.

---

**Sprites** (characters, inventory items, cursors, VFX, UI elements)

Format: **PNG-8** (8-bit indexed PNG, 256 colors maximum)

PNG-8 is the only mainstream lossless format that natively encodes indexed color. It preserves dithering patterns exactly — no JPEG-style averaging across adjacent pixels, no WebP subsampling that treats a dither pattern as noise to eliminate. A dithered shadow edge drawn at 2px variation is a brushstroke in this game. Any format that touches it is an art violation.

Alpha handling: **1-bit** (fully transparent or fully opaque) for all standard sprites. Named exceptions that require PNG-32 for soft alpha:
- Chalk outline hotspot sprites (chalk fade-out at edges)
- Ink-splash VFX frames (ink spread edge pixels)
- Blot transition frames (organic blot edge shape)

These exceptions are strictly enumerated. Any new asset requesting PNG-32 requires art direction sign-off.

**Godot 4.6 note**: Godot has no palette-indexed texture mode — all textures upload as RGBA8 regardless of source format. The 256-color constraint is enforced as a **production discipline**, not a runtime format. Import PNG-8 assets normally; Godot converts to RGBA8 internally. The visual restriction is real (artists paint within the palette), but the GPU sees a standard 32-bit texture.

---

**Backgrounds** (painted scene artwork)

Source format: **PNG-32** (full bit-depth, artist's tool of choice)
Export format: **PNG-8** (quantized, game-ready)

The quantization step — reducing to 256 colors with the scene's named palette file as fixed anchors — is a **deliberate production step**, not automatic. The artist reviews the quantized output and repaints any areas where quantization has destroyed a surface register or dithering pattern. PNG-32 source files live in `assets/art/backgrounds/src/` and are not imported by Godot. Only the quantized PNG-8 exports in `assets/art/backgrounds/` are tracked as game-ready.

**Required verification**: After quantization, run a pixel-count on all 7 named primary hex values. If any named primary drops to zero pixels in a scene where it should appear, the export is wrong.

---

**Audio**

- **Music and ambient loops**: OGG Vorbis — Godot's native streaming format. Loops cleanly; decode buffer only (~1–2 MB RAM). 128–192 kbps quality setting.
- **One-shot SFX**: WAV (16-bit PCM, 44.1 kHz mono) — loads fully into RAM for zero-latency playback on micro-interactions (ink-splash, UI clicks). Keep individual SFX under 2 seconds.
- **Godot 4.6.2 note**: The `AudioStreamWAV` LIST INFO tag EOF bug is fixed. WAV files with embedded metadata (artist, title) from standard tools (Audacity, REAPER) load cleanly — no tag-stripping needed.
- Voice acting is out of scope for MVP. If added later: OGG Vorbis, 96 kbps mono, streaming.

---

**Fonts**

Format: **BMFont** (`.fnt` + PNG glyph spritesheet) — the only correct format for the custom pixel font.

The custom pixel font has intentional irregular weight variation baked in glyph by glyph (Section 7.2). TTF/OTF rendering at small sizes introduces subpixel hinting that smooths the very irregularities the font is designed to preserve. BMFont treats each glyph as a sprite — what the artist drew is what renders, at exactly the drawn weight, at the drawn size, with no engine interpolation.

BMFont spritesheets must be rendered at the font's native pixel size. Scaling the font via transform is prohibited except for the location-name overlay (Section 7.5), which uses 2× nearest-neighbor only.

**Authoring tools**: Fony, Littera, BMFont, or Aseprite spritesheet export into a BMFont pipeline. Godot 4.6 natively reads `.fnt` files and creates a `BitmapFont` resource.

**Critical gotcha**: By default, Godot may apply subpixel positioning to text, blurring pixel fonts even with nearest filter. Set `pixel_snapping = true` on any `Label` or `RichTextLabel` using this font, and set the font's `fixed_size` to the exact design size. Verify visually at 1024×768 viewport before marking the font integration complete.

---

**Source/Export split (mandatory for all categories)**

| Location | Contents | Git-tracked? |
|---|---|---|
| `assets/art/[category]/src/` | Full bit-depth source files, layered PSDs, Aseprite files | No (gitignored — too large) |
| `assets/art/[category]/` | Quantized, game-ready exports | Yes |

Any game-ready asset without a corresponding source file is production debt. Flag it.

---

### 8.2 Naming Convention

**Structure**: `[category]_[name]_[variant].[ext]`

All segments are lowercase snake_case. No spaces. No abbreviations that require insider knowledge to parse (`background` not `bg`, `character` not `char`, `inventory` not `inv`).

**Category prefix vocabulary**:

| Category | Prefix |
|---|---|
| Background scene art | `env` |
| Character sprite | `char` |
| Inventory item | `item` |
| UI element | `ui` |
| Cursor | `cursor` |
| VFX | `vfx` |
| Font | `font` |

**Variant segment**: Describes state, action, or version. Examples: `idle_01`, `walk_east_03`, `hover`, `selected`, `day`, `show`, `act1`. No `_v2`, `_final`, `_final_FINAL` — version control handles versioning. If a variant is a genuinely different game state, it gets a named variant segment, not a version number.

**Canonical examples**:
```
env_loft_north_wall_day.png
env_loft_north_wall_show.png
env_loft_north_wall_act2.png
env_street_bronx_day.png

char_protagonist_walk_east_01.png       (through _08)
char_protagonist_idle_01.png            (through _06)
char_protagonist_talk_open_01.png       (through _04)
char_gallerist_idle_01.png

item_catalogue_raisonee.png
item_business_card_scrawled.png

ui_dialogue_box_background.png
ui_inventory_panel.png
ui_inventory_cell_empty.png
ui_hotspot_chalk_loft_chair.png

cursor_default_open_hand.png
cursor_examine_pointed.png
cursor_grabbed_fist.png
cursor_blocked_palm_x.png

vfx_ink_splash_01.png                   (through _03)
vfx_blot_a_01.png                       (through _03 — 4 variants × 3 frames)
vfx_chalk_outline_appear_01.png

font_pixel_irregular_main.png
font_pixel_irregular_main.fnt
```

**What the naming convention must not do**: No artist initials in production filenames (attribution lives in git blame). No platform suffixes (`_pc`, `_mac`) — Godot export handles platform targeting. Assets are platform-agnostic unless a genuine platform-specific variant is approved by art direction.

---

### 8.3 Texture Resolution Tiers

All assets are authored at **1024×768 base resolution**. The numbers below are pixel dimensions at that resolution — they are what ships.

---

**Backgrounds (scene art)**

Full-scene interiors (Loft, gallery, squat): **1024×768px** — one canvas, one background, one scene.

Exterior scenes with horizontal pan (street, flea market): **2048×768px** — the right 1024px is revealed by player movement. Pan is discrete (no sub-pixel positions).

Dialogue close-up backgrounds: **512×307px** — a simplified, desaturated excerpt of the scene environment. A separate painted asset, not a crop of the scene background.

**Loft variant requirement**: The Loft requires four background paintings: Act 1, Act 2, Act 3, and Show state (Section 6.4). Plan for four at the start of production, not one. Ghost wall overlays (Section 6.4, Section 7.5 flag) are a dynamic layer composited over the background at runtime — they are not painted into the background itself.

---

**Character sprites**

Walking body sprites at world scale (reference scale — protagonist is the anchor):

| Character tier | Dimensions |
|---|---|
| Protagonist (reference) | 154×230px |
| Gallerist (tall, 6.5–7 head ratio) | 154×269px |
| The Artist (shorter, denser) | 141×210px |
| The Collector (wide trapezoid) | 169×246px |
| The Rival (close to protagonist height) | 154×238px |
| Background figures (Tier 3, simplified) | 115×192px |

Protagonist at 230px tall = 30% of screen height at 1024×768. Validate this reads correctly against painted backgrounds in the first prototype before locking as the pipeline standard.

Dialogue close-up: **307×256px** face area within a full close-up composition of **512×384px**. Face fills at minimum 60% of the close-up frame.

---

**Inventory items**

Cell size: **115×115px** (scaled from 36×36px at 320×200 via ×3.2 factor; maintains the same proportional grid footprint at 1024×768)
Sprite within cell: **102×102px**, tilt baked in at authoring time (see 8.4)
Oversized items (large canvases, rolled documents, objects): **2×1 cell** (230×115px), **205×102px** sprite — requires art direction approval per item.

---

**UI elements**

| Element | Dimensions |
|---|---|
| Dialogue panel background | 1024×215px (28% of 768px height) |
| Inventory panel | 461×768px (45% of 1024px width) |
| Inventory cell | 115×115px |
| Location name text | Rendered via font sprite — no separate image asset |
| Hotspot chalk outlines | Sized per hotspot (see 8.6) |

UI elements are sized to pixel-exact screen fractions. No UI asset is upscaled or downscaled at runtime.

---

**Cursors**

All cursor states: **32×32px**

Hot spot coordinates (the active click point) are documented in a companion manifest at `assets/art/cursors/hotspots.json`: `{"cursor_default_open_hand": [5, 2], "cursor_examine_pointed": [8, 1], ...}`.

Hardware cursor implementation (recommended): `Input.set_custom_mouse_cursor(texture, shape, hotspot)` — OS composites the cursor outside the GPU frame, zero draw call cost. If cursor animation effects are needed, fall back to a software cursor (Sprite2D on a top-level CanvasLayer tracking `get_viewport().get_mouse_position()`, with `MOUSE_MODE_HIDDEN`). The dual-focus system in Godot 4.6 separates mouse from keyboard focus — cursor state changes driven by `Area2D` hover or raycasting are unaffected.

---

**VFX / transitions**

| Asset | Dimensions | Frames |
|---|---|---|
| Ink-splash click confirmation | 32×32px | 3 |
| Blot transition (per variant) | 1024×768px | 3 |
| Chalk outline appear/disappear | Per-hotspot size | 2 (appear) + 2 (disappear) |

4 blot variants × 3 frames = **12 source images total**. Each variant has a distinct organic silhouette — not scaled or rotated versions of each other.

---

### 8.4 Export Settings and Key Production Rules

**Color depth**: 8-bit indexed (256 colors), palette-locked per scene. Each scene's palette file lives at `assets/palettes/[scene_name].pal`. The 7 named primaries must be set as forced/locked entries in the quantization tool — the optimizer fills remaining slots but cannot displace the named primaries.

**Compression**: Lossless PNG only. No JPEG. No WebP. No BCn/DXT (block compression introduces color blending between palette entries, producing colors outside the palette — visibly wrong on dithered pixel art).

**Godot importer settings for all sprite and background assets**:
```
compress/mode = 0       # Lossless
flags/mipmaps = false   # Off — mipmaps blur palette-strict art at any zoom
flags/filter = false    # Nearest (false = no linear filter)
flags/srgb = 1          # sRGB on for color art; off for glyph sheets (UI alpha masks)
```

Set `Texture Filter: Nearest` on all Sprite2D nodes, or globally via Project Settings → Rendering → Textures → Default Texture Filter: Nearest. A single background imported with linear filtering will produce a blurred, interpolated result that violates every principle in Section 6.2. Create a `.import` override preset for the `assets/art/` directory tree to enforce these settings by default, or a second artist importing a new asset will use Godot's defaults and corrupt the pixel art.

**Inventory item tilt — baked in, not computed**:
Every inventory item is authored at its final 5–15° tilt angle drawn directly within the 102×102px canvas. The tilt is not applied at runtime via Godot's `rotation_degrees`. Reason: at pixel-art resolutions with nearest-neighbor rendering, Godot's runtime rotation produces stairstepping artifacts that read as software error, not authorship. Baked tilt preserves the pixel-exact drawn quality.

Tilt angles are recorded per item in `assets/art/items/tilt-ledger.json`:
```json
{"item_catalogue_raisonee": 7, "item_business_card_scrawled": -11}
```
Adjacent items in the inventory grid must not share the same tilt angle — it reads as systematic.

**Dialogue box opacity**: The dialogue box background (410×72px) is authored in PNG-8 with the dark wash rendered as 85% of Soot Black's value range in the palette — baked visual darkness, not a runtime alpha fade. This preserves the "painted wash" appearance. Flag for technical validation: confirm that Godot 4.7's CanvasItem modulate does not need to be set on this node, and that the baked darkness reads correctly at 1024×768 viewport. If the baked approach reads incorrectly (too dark, wrong value relationship), the dialogue box may require PNG-32 with an actual alpha channel — document the decision when integration begins.

**Color profile**: All assets authored in sRGB. No wide-gamut profiles. No embedded color profile metadata in exported PNGs — Godot does not use it, and different tools may interpret it differently.

**Export checklist (required for every asset entering production)**:
1. Source file exists in `src/` subfolder
2. Export is PNG-8 (or approved PNG-32 exception with written justification)
3. Named palette file used at quantization; all 7 primaries present (pixel-count verified)
4. Filename matches convention in 8.2
5. Import settings verified: Nearest, Lossless, Mipmaps Off
6. Viewed in-engine at 1024×768 viewport before marked approved

---

### 8.5 Animation Frame Specifications

All character animation runs at **12 fps** (every other frame at 60fps game rate). This is the animation frame rate, not the game frame rate. The VGA period aesthetic operates at 12fps. Smoother rates break the period feel.

---

**Walk cycle**

Frames: **8 frames per direction** (East facing; West = horizontal mirror via Godot's `flip_h` on the Sprite2D node). No separate west-facing sprite sheets — the VGA point-and-click convention does not require costume detail visible only from the west.

Exception: If a character has an asymmetric costume element that reads incorrectly when mirrored (text on a shirt, a pocket only on one side), an exception west-facing sprite set is required. Document the exception in the asset ledger before production begins.

Required keyframes (minimum; not the only frames): contact, recoil, passing, high point — both sides = 4 unique frames cycling to 8.

---

**Idle**

Frames: **6 frames**, looping. Required vocabulary: weight shift (1–2 frames), glance (1 frame), hand settle (1 frame). Idle must not read as a mechanical loop — introduce slight asymmetry in timing if the system supports variable frame duration. Each NPC's idle loop expresses their dominant character note (Section 5.2).

---

**Talk / Dialogue**

Frames per character: **4 mouth-state frames** (closed, narrow open, mid open, wide open), used in close-up dialogue views. Cycled via a simple state machine driven by text advance — no lip-sync, no phoneme data. Mouth states are visual rhythm.

Walking-sprite dialogue (character speaks without close-up): a single talking overlay, 2 alternating frames at 6fps, replaces the idle.

---

**Reaction / Emotion**

Frames: **4–6 frames** per named expression. Minimum structure: anticipation (1 frame), peak expression (2 frames held), release (1 frame). 5th "settle" and 6th "residual" frames permitted for emotionally weighted expressions.

Reactions are non-looping: play once, return to idle or talk state.

Special rule — "Caught Out" expression: peak expression holds for **1 frame only** (83ms at 12fps). This timing is intentional. Do not extend the peak for legibility. The brevity is the meaning.

---

**Object interaction**

Frames: **3 frames** (reach, contact, withdraw) for simple interactions. Up to **6 frames** for complex interactions (hanging artwork, opening doors) with narrative justification and art direction approval.

---

**Scene transition (blot)**

12 frames total (4 variants × 3 frames). Blot runs at **24 fps** (every game frame, not the 12fps animation standard) — the transition must feel like a cut, not animation. Framerate of the expand/hold/recede sequence (12 expand + 4 hold + 8 recede) is the game's frame timing, not a separate asset spec.

---

### 8.6 Per-Asset-Category Production Rules

---

**Backgrounds**

Every background is a unique hand-painted scene. No tiling texture fills. No layer-composited renders. Visible brushwork is required (Section 1, Principle 1), without exception.

Layer discipline in source files: Maintain minimum three layers corresponding to the three surface registers in Section 6.2 (primary value blocking, secondary detail, local incident). Flatten only at export.

Hotspot chalk outlines are separate sprite assets composited at runtime — not painted into the background. Hotspot areas in the background must have sufficient value contrast to read a chalk-white overlay. Flag any background region where chalk-white would be invisible and request a value adjustment before the background is marked final.

Art object palette zone: Each background's palette file reserves 40 slots for the artwork currently hanging on the walls (Section 4.3). These slots are left empty at background export and populated separately when specific artworks are placed. This keeps artwork colors visually distinct from the background palette at all times.

Sign-off requirement: Every background requires art direction approval at three stages — (1) value/composition sketch, (2) color rough (palette-quantized), (3) final export at 1024×768 in-engine. No background advances to integration without all three documented.

---

**Character sprites**

Silhouette test (mandatory before production begins): Convert the character design to a solid black shape at walking-sprite size. Name the character from the shape alone. Failure = redesign required.

Protagonist scale anchor: The protagonist's walking sprite (48×60px) is drawn first. All other characters are sized relative to her in a side-by-side reference sheet before individual production begins. This reference sheet is a production deliverable.

Identity color (Section 5.2): Each Tier 2 NPC's identity color must appear at the same body location in every frame. It cannot disappear in a close-up because the garment is cropped.

Hand rule (protagonist only): Hands at 115–125% proportion in every frame, measured per frame individually.

Expression sheets before walking sprites: Protagonist's 12 expressions and each NPC's minimum 6 expressions are drawn at close-up scale (96×80px face within 160×120px) and approved before any walking animation frames are produced.

---

**Inventory items**

Tilt is drawn at authoring time, never at runtime (see 8.4 for rationale).

Every item must communicate its identity at 80×80px — the dominant shape reads in isolation. Items that fail this test are redesigned, not scaled up.

Item wear and origin: Items from the Bronx/street carry handling wear (bent corner, water ring). Items from uptown are pristine. Item visual condition is a narrative signal and must match the item's story origin.

No gray box placeholders in playtest builds. Every inventory slot visible to the player requires a commissioned sprite.

---

**UI elements**

No pixel-perfect borders: Every panel border and button outline is drawn with 1–2px stroke weight variation at corners (Section 3.3). This variation is drawn into the source asset — it is not a post-process effect. Borders generated from Godot's `StyleBoxFlat` or similar nodes are prohibited for any UI element visible during gameplay.

`StyleBoxTexture` is the correct Godot node for the dialogue box and inventory panel backgrounds (nine-patch stretch preserving corner art). The LCD batching flag bug is fixed in 4.6.2 — `StyleBoxTexture` is safe to use without rendering artifacts.

Hotspot chalk outlines are sized per interactive hotspot — each is a unique pre-drawn sprite at the hotspot's bounding dimensions in 1024×768 space. For MVP scope (1 Loft, 1 Scouting location), estimate 15–25 hotspot outline sprites. These must be planned and budgeted at the start of each scene's production, not added reactively.

---

**VFX / transitions**

No particle systems. Every visual effect is a pre-drawn sprite cycle. This is both an aesthetic rule (procedural particle motion violates the hand-made character of the art) and a production commitment (pre-drawn VFX are palette-constrained by default).

Ink-splash: 3 frames at 32×32px. Verify at 1080p display that the effect reads as a cursor-scale event, not oversized. Test against the lightest and darkest backgrounds in the game.

Blot transition: 4 variants, each a distinct organic silhouette — not transforms of a single blot. Soot Black, hard edges, no dithering on the blot outline.

Chalk outline appear/disappear: 2 frames each direction (0% → 50% → 100% opacity appear; reverse for disappear). PNG-32 for the opacity range. 1–2 pixels of partial transparency at the chalk edge to simulate chalk on a textured surface.

---

### 8.7 Memory Budget Summary

| Asset category | VRAM estimate | Draw calls (steady state) | Notes |
|---|---|---|---|
| Background (1 active) | ~3.0 MB | 1 | 1024×768 RGBA8 |
| Characters (5 visible) | ~5–15 MB | 1 per character | Individual frames, per-scene load |
| Inventory atlas | < 50 KB | 1 (full panel) | 3×5 grid, single atlas |
| UI panels | < 500 KB | 2–4 | Nine-patch StyleBoxTexture |
| VFX (active) | < 300 KB | 1–2 | Transient; blot loads on demand |
| Cursor | < 10 KB | 0 (hardware) or 1 (software) | Hardware cursor preferred |
| Audio (streaming music) | ~2 MB RAM | n/a | OGG decode buffer |
| Audio (WAV SFX pool) | ~5 MB RAM | n/a | ~50 short clips |
| Fonts | < 200 KB | n/a | Glyph sheet texture |
| **Total (typical frame)** | **~11–16 MB VRAM** | **~10–20** | Far under all budgets |

At 1024×768, background textures are ~3.0 MB each in VRAM (1024 × 768 × 4 bytes RGBA8). With 512 MB ceiling and stream-per-scene loading, the active footprint stays well within budget — 5–6 backgrounds loaded = ~18 MB. The binding constraint for this project is not memory — it is production time. The pipeline discipline (palette sign-off, silhouette test, export checklist) is what protects quality, not the memory ceiling.

---

## 9. Reference Direction

*6 references, each pointing a different direction. For each: what to take, what to avoid, which sections it supports.*

---

### 9.1 Simon the Sorcerer 2 (1995, Adventure Soft)

**Take:** The inventory and environment rendering pipeline — specifically, how background objects are given legibility through a dark outline pass applied selectively rather than universally. Foreground objects the player can interact with carry a slightly heavier, slightly irregular outline weight than purely decorative background elements. This technique creates visual hierarchy without a HUD or highlight system.

Also take the color temperature discipline: backgrounds hold cooler, more neutral mid-tones; interactive characters and key props are the warm, saturated pops. The background never competes.

**Do not take:** The art nouveau fantasy whimsy — the flourished linework, the rounded fantasy architecture, the slightly twee pastel shadow work. Simon's world is charming and European. This game's world is hard-edged, post-industrial, and American. Any Simon-esque softness in the environmental painting will read as wrong-decade and wrong-continent.

**Supports:** Section 4 (Color System — warm/cool temperature hierarchy), Section 6 (Environment — hotspot legibility without HUD), Section 8 (UI — chalk hotspot outlines use variable weight derived from this principle).

---

### 9.2 Leisure Suit Larry Series (1987–1991, Sierra On-Line)

**Take:** The comedic exaggeration in character silhouette — specifically how secondary characters are defined by exactly one overdone physical feature (the enormous glasses, the absurd pompadour, the impossible waistline) that reads instantly from across a scene at SVGA distance. The caricature is never mean; it is affectionate. It makes characters memorable from a single frame.

Also take the spatial compression of interiors: rooms in Leisure Suit Larry are impossibly efficient — a full bar, a kitchen, a manager's office are implied by three props and a color zone shift. The player reads "location" from a handful of well-chosen signals, not from architectural completeness.

**Do not take:** The pixel-grid rigidity of the early Sierra walking character system, where characters move in clearly mechanical unit steps and scale in obvious discrete jumps. This game's characters should feel physically present and idiosyncratic in motion. Do not take the dated treatment of women or the frat-house default register — the absurdist comedy in Blue Chip comes from the art world, not from Larry's source material.

**Supports:** Section 5 (Character Design — one-feature silhouette rule, social tier readability), Section 6 (Environment — spatial compression, zone-reading from minimal props).

---

### 9.3 Basquiat / SAMO Tags (1978–1982, Jean-Michel Basquiat)

**Take:** The specific grammar of the tag as environmental annotation. SAMO tags appear on surfaces not as decoration but as argument — they respond to the surface they are on. A tag on a boarded window says something different than the same words on a gallery wall. The line weight is not uniform: pressure-sensitive variation creates rhythm within a single word. Crowns, arrows, and repeated sigils function as punctuation marks in a visual language.

Apply this directly: the game's graffiti layer should feel authored, not stenciled. Each tag in a Bronx environment should look like it was made by a specific hand with a specific intention — irregular baseline, variable letter spacing, deliberate placement relative to the surface below. Not a generic graffiti brush preset.

**Do not take:** The full compositional density of the mature Basquiat canvas — layering of text over text over figure over text. That is gallery-scale work designed to reward long looking. Environment graffiti in a point-and-click must read in a glance. Take the grammar, not the density.

**Supports:** Section 3 (Visual Principles — Roughness Is the Signal), Section 6 (Environment — ghost wall system, Bronx architectural surface vocabulary), Section 4 (Color — Soot Black / Chalk as the tag palette).

---

### 9.4 Keith Haring (1980–1990, Keith Haring Foundation)

**Take:** The silhouette-first drawing discipline. Haring's figures are legible as complete shapes before any interior detail is read — the radiant lines, the cross-hatch fills, the dog outlines all work as pure silhouette at any scale. This is the technique, not the iconography: draw the boundary first, fill second, and ensure the filled boundary reads alone.

Apply to: UI icon design, character idle frames, and any in-game artwork assets the player can acquire and hang in the loft. Props that are artworks should be designed Haring-first — readable as shape before readable as image.

Also take the joy in the line itself: Haring's lines are fast, slightly wobbly, obviously made by a hand moving with intention. The line believes in itself. Apply this to the chalk hotspot outlines — they should feel like someone drew them quickly, not like a vector stroke.

**Do not take:** The specific Haring iconography — the barking dog, the radiant baby, the crawling figures. Those are Haring's images and will read as direct quotation rather than influence. The technique belongs to anyone; the symbols belong to him.

**Supports:** Section 5 (Character Design — silhouette-first construction, 12-expression sheet must read in silhouette), Section 8 (UI — chalk hotspot line character), Section 3 (Visual Principles — Silhouettes Read in One Glance).

---

### 9.5 Wild Style (1983, dir. Charlie Ahearn)

**Take:** The documentary color temperature of locations — not stylized, not glamorized, but the actual 1983 Bronx color range: burnt sienna masonry, washed-out sky, the intense local color of a fresh tag against an otherwise desaturated urban surface. This film is the primary color reference for Bronx street environments because it is not art-directed toward nostalgia. It looks like that place at that time — grittier and more specific than what popular memory provides.

Also take the spatial grammar of the rooftop — how an angled exterior environment organizes characters vertically with the city implied below and behind rather than shown. Environments that imply more space than they contain are a compositional principle this film uses consistently.

**Do not take:** The documentary staging of characters — figures in Wild Style stand and address camera in ways that read as documentary interview, not as game character blocking. Do not carry the flatness of figure placement that comes from real-world shooting constraints. Game characters need to own their space and read as actors in a scene.

**Supports:** Section 4 (Color System — Bronx Amber, Verdigris Rust, and Soot Black are calibrated against this film's palette, not against generic "1980s" references), Section 6 (Environment — Bronx architectural vocabulary and spatial compression of exterior locations).

---

### 9.6 Alley Cat (1984, Bill Williams / Synapse Software)

*Note: This is a structural and spatial reference, not an aesthetic one. No visual DNA from Alley Cat should enter the actual pixel work.*

**Take:** The treatment of urban vertical space. Alley Cat is an outlier here — it is a structural reference for how 2D game art can make a multi-story urban exterior readable as a single composed image. Each floor of the building is visually distinct (different window states, different light levels, different interior glimpses) while reading as one unified facade. The building is not a backdrop; it is a diagram of social space.

Apply specifically to any exterior Bronx scene: each floor of a building visible in a background should carry enough information to imply a different world inside — not illustrated in detail, but differentiated in light, color temperature, and silhouette of what is visible through the window. Verticality is social information.

**Do not take:** Anything from Alley Cat's actual rendering style — the chunky CGA color limitations, the mechanical movement, the abstract platform geometry. If any Alley Cat visual aesthetic enters the pixel work, it is a mistake. The principle is borrowed; the look is not.

**Supports:** Section 6 (Environment — Bronx architectural vocabulary, exterior location design, the social information encoded in building facades), Section 3 (Visual Principles — Painted Not Rendered; a well-differentiated building facade reads as painted observation, not technical drawing).
