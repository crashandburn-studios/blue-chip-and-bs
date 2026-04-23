---
name: Blue Chip and Bullsh*t — UX Context
description: Core UX-relevant facts about the game: genre, platform, input, experience target, and established design decisions that UX must respect
type: project
---

Game is a point-and-click adventure + light sim hybrid set in 1987 NYC underground art scene.

**Why:** UX decisions must serve the relaxation/flow experience target and defer to the locked visual direction.

**Platform:** PC/Steam, Godot 4.6, 2D, 256-color VGA palette. Mouse-driven. Protagonist's hand as cursor.

**Experience target:** Relaxation and flow. No fail states — failure redirects. Solo player.

**Game pillars relevant to UX:**
- Pillar 4: Flow Over Friction — "wrong" choices complicate, never block or dead-end the player
- Pillar 1: Everyone Has an Angle — dialogue is the primary mechanic, moment-to-moment verb is listen/respond
- Pillar 2: The Loft Tells Your Story — spatial arrangement, no optimization score

**Locked visual direction UX must respect:**
- Roughness is signal — irregular edges, non-centered text, irregular leading are intentional
- No hotspot-reveal mode (no flood-the-screen highlights)
- Cursor = protagonist's specific hand, 4 states (open/hover-grip/dialogue-fingers/blocked)
- Hotspot indicator = chalk-white irregular outline, appears on hover, fades at one edge
- Inventory = notebook pinned to corkboard, items tilted, hand-lettered labels
- Dialogue box = Ink Black background, Bronx Amber border, Gallery White primary text

**How to apply:** Never propose UX changes that contradict the roughness aesthetic or the no-hotspot-reveal policy without flagging it explicitly as a conflict and offering a minimum-adjustment alternative.
