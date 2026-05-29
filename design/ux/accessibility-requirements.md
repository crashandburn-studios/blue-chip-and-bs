# Accessibility Requirements

> **Status**: Committed
> **Author**: Gregor Rosenauer + ux-designer
> **Last Updated**: 2026-05-29
> **Tier**: Game Accessibility Guidelines (GAG) — Basic, with two Intermediate features

---

## Committed Tier

This project targets the **Game Accessibility Guidelines Basic tier** as a minimum
for all MVP screens, with the two Intermediate features listed below delivered as a
consequence of existing design decisions (not added cost).

Reference: [gameaccessibilityguidelines.com](https://gameaccessibilityguidelines.com)

---

## Commitments by Category

### Input & Controls

| Requirement | How Delivered | Source |
|---|---|---|
| Controls are remappable | Settings menu — dialogue advance, inventory (Tab/I), examine (E) | UI System GDD §Settings |
| All menus keyboard-navigable | Title, Settings, Travel Screen, Inventory Panel, Dialogue Panel | UI System GDD §UI Requirements |
| No single-button time-pressured inputs | No fail states; no timed choices | Pillar 4 — Flow Over Friction |
| Gamepad navigation of menus and dialogue | Partial gamepad support (menus + dialogue only; world is mouse-only) | technical-preferences.md |

**Known limitation — world interaction is mouse-only**: World hotspot interaction (examine, grab, use) requires a mouse. Keyboard cannot activate world hotspots. This is a fundamental constraint of the point-and-click genre and is not mitigated at MVP. Document clearly in store metadata.

---

### Visual

| Requirement | How Delivered | Source |
|---|---|---|
| Colorblind-safe semantic colour use | Three at-risk pairs identified with non-colour backups (shape, texture, position, context) | Art Bible §4.7 |
| Semantic information not colour-alone | All semantic states use ≥2 visual channels (colour + shape or texture or position) | Art Bible §4.7 general principle |
| Display scaling | 1×, 2×, fullscreen — nearest-neighbour scaling; no bilinear smoothing | UI System GDD §Settings |
| Hotspot outlines always visible | Chalk outlines at 40% opacity at rest — not hover-reveal; reduces need to hunt for interactables | UI System GDD §Hotspot Outlines |
| Pixel snapping on all text | `pixel_snapping = true` on all Labels; font renders at designed pixel size with no subpixel blur | UI System GDD §Technical |

**Risk — chalk outline contrast at rest**: 40% opacity Institutional Grey on varied backgrounds may fall below WCAG-AA contrast ratios for non-text UI elements (3:1 minimum). Mitigation already in place: outlines are always-visible (not hidden); shape and position communicate interactability independent of opacity level. A player-adjustable `HOTSPOT_REST_OPACITY` knob is defined in the UI System GDD tuning table — recommend exposing this in Settings (MVP+).

**Known limitation — custom pixel font**: The bespoke BMFont pixel typeface with intentional irregular weight variation cannot be swapped for a system or dyslexia-friendly font at MVP without destroying the visual identity. Minimum rendered line height is 23px at 1024×768 canvas (effective on-screen size scales with display scaling setting). This limitation should be revisited for the Vertical Slice if playtest feedback identifies readability as a barrier.

---

### Audio

| Requirement | How Delivered | Source |
|---|---|---|
| Volume controls — music and SFX separately | Settings menu sliders | UI System GDD §Settings |
| No audio-only information | All dialogue is on-screen text; no game-critical information is audio-only | Dialogue Panel design |
| Game can be played with audio off | All narrative is text-based; audio is atmospheric only | Game Concept — dialogue is the primary mechanic |

---

### Cognitive

| Requirement | How Delivered | Source |
|---|---|---|
| Game can be paused at any time | Escape opens Settings (pauses game world) from WORLD state | UI System GDD §Settings |
| No fail states or game-over screens | Wrong choices redirect, complicate, and create comedy — never dead-end | Pillar 4 — Flow Over Friction |
| No tutorial overlays | The game teaches through the world; UI surfaces carry no tutorial text | UI System GDD §UI Requirements |
| Clear navigation hierarchy | All menus use Hover/Selected Disambiguation pattern (shape + colour, not colour alone) | interaction-patterns.md pattern 4 |
| Save is automatic | No manual save required; no risk of losing progress by forgetting to save | ADR-0002 — Save/Load System |

---

## Deferred — MVP+

These items are out of scope for the MVP but should be revisited before the
Pre-Production → Production gate or at first public playtest:

| Feature | Priority | Notes |
|---|---|---|
| Player-adjustable hotspot outline opacity | High | `HOTSPOT_REST_OPACITY` knob exists; expose in Settings |
| Reduced motion option for blot and pan transitions | Medium | Blot and pan are fast (1.0–1.5s) and infrequent; unlikely to cause motion sickness but flag for playtesting |
| Alternative font option | Low | Requires a second BMFont compatible with the EGA palette; significant art cost |
| Subtitles for any voiced dialogue | N/A at MVP | No voice audio at MVP; revisit if VA is added |

## Deferred — Post-Launch

| Feature | Notes |
|---|---|
| Screen reader / NVDA support | Godot 4.7 includes AccessKit (4.5+); architecture is not screen-reader-aware at MVP |
| High contrast mode | Would require an alternative UI palette; significant art cost |
| Full keyboard world navigation | Fundamentally incompatible with the point-and-click interaction model |

---

## Per-Screen Accessibility Checklist

Every screen UX spec must address the following before it is marked APPROVED:

- [ ] All interactive elements reachable by keyboard (menus) or mouse (world scenes)
- [ ] No information conveyed by colour alone — shape, position, or texture backup present
- [ ] Text elements render at minimum 23px line height at 1×; legible at 2× scaling
- [ ] Hover and selected states are visually distinct by shape as well as colour
- [ ] Any animation that could cause motion issues is noted (flag for reduced-motion option)
- [ ] Error and empty states are described in text, not icon-only

---

## Open Questions

**OQ-A-1 (MVP+)**: `HOTSPOT_REST_OPACITY` (default 40%) should be exposed as a
player-facing Settings option before the first public demo. Recommend adding to the
Settings Menu UX spec when that screen is designed.

**OQ-A-2 (Vertical Slice)**: Custom pixel font readability — validate with at least
one playtester who identifies as having a reading or vision impairment, or who plays
with display accessibility features enabled. If readability is flagged, assess cost
of a secondary font option before committing to Production.

**OQ-A-3 (Pre-Production gate)**: The `/gate-check` skill checks for this file at
`design/accessibility-requirements.md`. This file lives at
`design/ux/accessibility-requirements.md` per `design/CLAUDE.md`. The gate-check
definition should be updated to check the canonical path.
