# Systems Index: Blue Chip and Bullsh*t

> **Status**: Approved
> **Created**: 2026-04-24
> **Last Updated**: 2026-05-24 (cross-GDD review PASS; Systems Design → Technical Setup gate: CONCERNS → resolved)
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

Blue Chip and Bullsh*t is a point-and-click adventure / light sim hybrid. Its mechanical scope is deliberately narrow: the core verb is *listen, then respond* — dialogue is the primary action, and every other system exists to give those conversations consequence. The Scout → Acquire → Hang → Show loop provides the session-level rhythm, with the loft wall as the player's accumulated self-portrait. Reputation stays hidden; social fallout is how the world tells you how you're doing. Sim pressure (debt, critics, rival curators) enters gradually across acts, always in service of story rather than mechanical optimization. The system set reflects Pillar 4 (Flow Over Friction): no grinding, no dead ends — only complications, comedy, and consequences.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Dialogue System | Narrative | MVP | **Approved** | design/gdd/dialogue-system.md | NPC/Character System, Save/Load, Scene/Act System |
| 2 | Artwork System | Economy | MVP | **Approved** | design/gdd/artwork-system.md | — |
| 3 | NPC / Character System | Core | MVP | **Approved** *(OQ-7 resolved; cross-GDD OQ-SL-4 applied 2026-05-23 — npc_state key, is_permanently_departed serializer, set_permanently_departed API)* | design/gdd/npc-character.md | Scene/Act System |
| 4 | Scene / Act System | Core | MVP | **Approved** *(2026-05-05)* | design/gdd/scene-act.md | Dialogue System, NPC/Character System, Artwork System, Save/Load |
| 5 | Location / Navigation System | Core | MVP | **Approved** *(2026-05-07)* | design/gdd/location-navigation.md | Scene/Act, NPC/Character |
| 6 | Loft / Wall Arrangement System | Gameplay | MVP | **Approved** *(2026-05-10; cross-GDD OQ-SL-4 applied 2026-05-23 — artwork_state serializer key)* | design/gdd/loft-wall.md | Artwork, NPC/Character |
| 7 | Show Outcome System | Gameplay | MVP | **Approved** *(2026-05-23 — Pass 7 re-review; cross-GDD OQ-SL-4 applied 2026-05-23 — show_interest_state serializer + dual-write contract)* | design/gdd/show-outcome.md | Dialogue, Loft/Wall, Economy *(no longer depends on Reputation — 2026-10-22; it influences reputation only through trust deltas)* |
| 8 | Save / Load System | Persistence | MVP | **Approved** ✅ *(2026-05-24 — lean re-review pass 3; GDD complete. Pre-implementation: update ADR-0002 to reflect game_initialized signal, all save triggers, GameCoordinator cleanup orchestration)* | design/gdd/save-load.md | All downstream GDDs updated via OQ-SL-4 (2026-05-23) |
| 9 | UI System | UI | MVP | **Approved** ✅ *(2026-05-24 — first review; 5 blockers resolved in-session. Art Bible §8 canvas 800×600→1024×768 patch pending.)* | design/gdd/ui-system.md | Dialogue (screen spec'd), Economy, Loft/Wall, Show Outcome |
| 10 | Reputation System | Progression | Vertical Slice | **In Review** *(2026-10-21 — `/design-review` NEEDS REVISION; see design/gdd/reviews/reputation-system-review-log.md)* | design/gdd/reputation-system.md | Dialogue (trust), Scene/Act, Save/Load, GameCoordinator (hard); NPC/Character (soft — id validation only) |
| 11 | Economy System | Economy | Vertical Slice | Not Started | — | Artwork, Scene/Act |
| 12 | Acquisition System | Gameplay | Vertical Slice | Not Started | — | Dialogue, Artwork, Economy |
| 13 | Social Events System | Gameplay | Vertical Slice | Not Started | — | Dialogue, NPC/Character, Location/Nav, Reputation |
| 14 | Audio System | Audio | Vertical Slice | Not Started | — | — |
| 15 | Art Critics System (inferred) | Progression | Alpha | Not Started | — | Show Outcome, Reputation |
| 16 | Rival Curator System (inferred) | Progression | Alpha | Not Started | — | NPC/Character, Reputation, Artwork |
| 17 | Player Identity System (inferred) | Core | Vertical Slice | Not Started | — | NPC/Character, Economy |
| 18 | Show Organization System (inferred) | Gameplay | MVP stub / VS full | Not Started | — | Show Outcome, Economy, NPC/Character |
| 19 | Artwork Transport System (inferred) | Gameplay | MVP stub / VS full | Not Started | — | Artwork, Acquisition, Economy, NPC/Character |

---

## Categories

| Category | Description | Systems in This Game |
|----------|-------------|----------------------|
| **Core** | Foundation systems everything depends on | NPC/Character, Scene/Act, Location/Navigation |
| **Gameplay** | The mechanics that make the loop satisfying | Loft/Wall, Show Outcome, Acquisition, Social Events |
| **Progression** | How the player's standing evolves | Reputation, Art Critics, Rival Curator |
| **Economy** | Resources and their exchange | Artwork catalog, Economy (cash/debt) |
| **Persistence** | Save state and continuity | Save/Load |
| **Narrative** | Story and dialogue delivery | Dialogue System |
| **UI** | Player-facing information displays | UI System |
| **Audio** | Sound and music | Audio System |

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for one complete Scout → Acquire → Hang → Show loop. Without these, the core hypothesis can't be tested. | First playable prototype | Design FIRST |
| **Vertical Slice** | Required for a complete, polished 2-act experience. Full reputation system, social pressure, period audio. | Vertical slice / demo | Design SECOND |
| **Alpha** | All features present in rough form. Critics, rivals, full debt mechanics. | Alpha milestone | Design THIRD |
| **Full Vision** | Content-complete, polished, full narrative arc. | Beta / Release | Design as needed |

---

## Dependency Map

### Foundation Layer (no dependencies)

1. **Artwork System** — pure data catalog of artwork objects with social metadata; everything that can be hung, acquired, or shown depends on this
2. **NPC / Character System** — character identity, availability state, and persistent non-dialogue state; every system that refers to a named character needs this
3. **Scene / Act System** — owns `world_state` (`Dictionary[String, Variant]`); manages act containers and scene transitions; Dialogue System's world_state writes go through here
4. **Save / Load System** — infrastructure; serializer registration pattern (ADR-0002); no game system depends on it, but all systems *register with* it
5. **Audio System** — no gameplay dependencies; fires on events emitted by other systems

### Core Layer (depends on Foundation)

1. **Dialogue System** ✓ — depends on: NPC/Character (character IDs + availability), Save/Load (DialogueMemory persistence)
2. **Reputation System** — depends on: Dialogue (reads NPC trust), Scene/Act (tier flags, act checkpoint), Save/Load, NPC/Character (id validation) *(revised 2026-10-22: trust-weighted composite)*
3. **Economy System** — depends on: Artwork (prices + ownership), Scene/Act (act-based financial events, loan shark deadline windows)
4. **Location / Navigation System** — depends on: Scene/Act (which locations available per act), NPC/Character (who is at which location)

### Feature Layer (depends on Core)

1. **Acquisition System** — depends on: Dialogue (negotiation outcome), Artwork (catalog + ownership transfer), Economy (price paid, cash deducted)
2. **Loft / Wall Arrangement System** — depends on: Artwork (objects being hung), NPC/Character (visitor presence model for show reactions)
3. **Show Outcome System** — depends on: Dialogue (world_state flags, NPC trust levels), Loft/Wall (what's hung and how), Economy (financial resolution: show revenue, critic fees)
4. **Social Events System** — depends on: Dialogue (conversations at events), NPC/Character (who attends), Location/Navigation (event location), Reputation (standing affects who approaches you)

### Presentation Layer (depends on Features)

1. **UI System** — surfaces all gameplay systems; Dialogue screen specified in ADR-0001/GDD; remaining surfaces: cash HUD, location nameplate, loft management view, artwork inspection, end-of-show screen

### Polish Layer

1. **Art Critics System** — depends on: Show Outcome (attends shows, reactions shape critical results), Reputation (critic opinions update the composite score)
2. **Rival Curator System** — depends on: NPC/Character (they are characters), Reputation (competing scores), Artwork (competing for same pieces)

---

## Recommended Design Order

| Order | System | Priority | Layer | Est. Effort |
|-------|--------|----------|-------|-------------|
| 1 | Dialogue System | MVP | Core | **Done** |
| 2 | Artwork System | MVP | Foundation | S |
| 3 | NPC / Character System | MVP | Foundation | S |
| 4 | Scene / Act System | MVP | Foundation | M |
| 5 | Location / Navigation System | MVP | Core | S |
| 6 | Loft / Wall Arrangement System | MVP | Feature | M |
| 7 | Show Outcome System | MVP | Feature | M |
| 8 | Save / Load System | MVP | Persistence | S (ADR done; GDD is scoping what/when) |
| 9 | UI System | MVP | Presentation | M |
| 10 | Reputation System | Vertical Slice | Core | M |
| 11 | Economy System | Vertical Slice | Core | M |
| 12 | Acquisition System | Vertical Slice | Feature | M |
| 13 | Player Identity System | Vertical Slice | Core | M — design before Reputation and Economy (modifies starting conditions) |
| 14 | Social Events System | Vertical Slice | Feature | M |
| 15 | Audio System | Vertical Slice | Presentation | S |
| 16 | Art Critics System | Alpha | Polish | M |
| 17 | Rival Curator System | Alpha | Polish | M |

*Effort: S = 1 session, M = 2–3 sessions. A "session" is one focused design conversation producing a complete GDD.*

*Systems 2–5 (Artwork, NPC/Character, Scene/Act, Location/Nav) can be designed in parallel — they have no dependencies on each other.*

---

## Circular Dependencies

- **Reputation ↔ Show Outcome**: the intended feedback loop — standing shapes how a show is received, and a show changes standing.
  **Resolution (revised 2026-10-22)**: there is no direct interface in either direction. Reputation is derived from NPC trust (`DialogueMemory`); Show Outcome changes standing only through the per-NPC trust deltas it already applies. In Vertical Slice, Show Outcome may read the tier (`get_reputation_tier()` / `reputation.tier.*` flags) for attendance (OQ-SO-3). `GameCoordinator` triggers the reputation recompute after a show, before the act advances. The old `add_reputation_delta` write interface was removed.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| Reputation System | Design | Hidden score must feel responsive without being gameable or opaque — the game's concept cites this explicitly as a tuning risk | Prototype NPC dialogue reaction to reputation changes before finalizing formulas; keep surfacing indirect (dialogue cues only) |
| Show Outcome System | Design | Supporting multiple show types (gallery, PR event, themed) while keeping the system non-complex risks scope creep | Define the minimum variant set in the GDD; add types as named configuration variants, not new code paths |
| Social Events System | Scope | "Party meets interesting contacts" can grow into a second relationship system that duplicates Dialogue System complexity | Design it as a thin wrapper on Dialogue System sessions with a specialized event context, not a new conversation engine |
| Show Organization System | Scope / Tone | Catering, performance artist booking, champagne quality — the comedy mini-sim must stay light and not become a resource management game. Pillar 4 (Flow Over Friction) is at risk if any element becomes a blocking optimization. | Every Show Org element is a modifier on Show Outcome, never a hard gate. Bad catering embarrasses, never prevents a show. |
| Artwork Transport System | Scope / Design | The risk/comedy elements (stolen van, friend who knows a guy) must stay narratively motivated. Risk of feeling punishing if artwork loss is common or unrecoverable without authored fallback. | Every LOST_TRANSIT outcome needs an authored NPC callback scene. Transport failure is comedy and consequence, not arbitrary loss. |
| Loft / Wall Arrangement | Design / Feel | Does hanging art feel satisfying as a play moment, or is it purely cosmetic? The prototype didn't test this directly | Prototype loft placement interaction before full GDD authoring — low-effort vertical slice question |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 19 |
| Design docs started | 0 |
| Design docs approved | 9 (Dialogue System, Artwork System, NPC/Character System, Scene/Act System, Location/Navigation System, Loft/Wall Arrangement System, Show Outcome System, Save/Load System, UI System) |
| Design docs in review | 1 (Reputation System — NEEDS REVISION 2026-10-21) |
| Design docs authored (pending review) | 0 |
| MVP systems designed | 9 / 9 ✅ |
| Vertical Slice systems designed | 1 / 5 (Reputation System) |
| Alpha systems designed | 0 / 2 |

---

## Next Steps

- [x] ~~Approve or lean-re-review Save/Load System~~ — **Approved 2026-05-24** ✅
- [x] ~~Design UI System~~ — **Approved 2026-05-24** ✅ (9 of 9 MVP GDDs complete)
- [x] ~~Run /review-all-gdds~~ — **PASS 2026-05-24** (`gdd-cross-review-2026-05-24.md`) ✅
- [x] ~~Run /gate-check (Systems Design → Technical Setup)~~ — **CONCERNS resolved 2026-05-24** ✅ — ADR-0001 promoted to Accepted, Art Bible §8 patched, cross-GDD review refreshed

## Phase Gate Status
**Systems Design → Technical Setup: READY TO ENTER** ✅

Remaining pre-implementation tasks (before first Technical Setup sprint):
- [ ] Add `suppress_nameplate_on_return: bool` to location-navigation.md LOC-S1 schema (W-NEW-1)
- [ ] Create `production/milestones/technical-setup.md` (PR recommendation)
- [ ] Decide engine version pin: VERSION.md targets 4.7, ADRs stamp 4.6 (TD-C5)
- [ ] Begin character visual profiles (AD recommendation)
