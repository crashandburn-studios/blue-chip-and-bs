---
name: Blue Chip and Bullsh*t — UX Blocking Issues (Pre-Section 7)
description: Three unresolved decisions that are blocking Section 7 (UI/HUD Visual Direction) authoring, identified in the 2026-04-20 UX alignment review
type: project
---

These three issues were flagged as BLOCKING in the UX alignment review of the visual direction. They require art direction decisions before Section 7 of the art bible can be drafted.

**Why:** Section 7 (UI/HUD Visual Direction) cannot be authored without resolving these — any spec written before they are decided will need to be rewritten.

**How to apply:** If the user asks to author Section 7, check whether these are resolved first. If unresolved, surface them before proceeding.

---

## Blocker 1: Dialogue body text leading
Decision needed: Does irregular leading apply to dialogue body text, or only to surrounding frame elements and labels?

UX recommendation: body text uses consistent leading; every other dialogue system element (speaker label, frame, surrounding UI) carries the irregular aesthetic.

Owner: Art Direction decides; UX implements.

---

## Blocker 2: Hover vs. selected state structural differentiator
The active/selected state (Cadmium Loud) and hover state (brightened Bronx Amber) are too close in hue to be reliably distinct, including under colorblind conditions.

Decision needed: What structural element (beyond hue) differentiates active/selected from hover? The art bible mentions "thin accent mark" — this needs to be specified enough for an artist to draw.

Options: underline mark, marginal tick, fill shift inside the selection area, position shift.

Owner: Joint Art Direction + UX decision.

---

## Blocker 3: Pixel font choice and size specification
No specific pixel font has been chosen or validated at VGA resolution. Hand-lettered/distressed typeface at VGA has hard minimum readable sizes (~8px per character).

Decision needed: Which pixel font (or hand-lettered bitmap font) is used for: (a) dialogue body text, (b) inventory labels, (c) other UI elements? Each must be validated at actual VGA resolution.

This gates every text element implementation in the game.

Owner: Art Direction chooses font; UX validates sizes and legibility.

Status as of 2026-04-20: All three unresolved.
