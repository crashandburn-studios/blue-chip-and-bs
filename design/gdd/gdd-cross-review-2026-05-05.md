# Cross-GDD Review — 2026-05-05

**Date:** 2026-05-05  
**GDDs Reviewed:** 4 — dialogue-system.md, artwork-system.md, npc-character.md, scene-act.md  
**Also loaded:** game-concept.md, systems-index.md, entities.yaml  
**Mode:** Full (lean — single-session analysis, no specialist sub-agents)  
**Verdict:** PASS — no blocking conflicts

---

## Consistency Issues

### Blocking
None. All core cross-GDD contracts are respected.

---

### Warnings — resolve before dependent GDDs are authored

**⚠️ W-1 — asking_price semantic ambiguity (double-application risk at show time)**

- `artwork-system.md` Formula 1 (authoring guideline): `asking_price = tier_base_price × act_price_multiplier` — the JSON value bakes in the act multiplier. A Raw Act 1 work: `$50 × 1.0 = $50`. A Blue-chip adjacent Act 5 work: `$10,000 × 3.0 = $30,000`.
- `scene-act.md` F2: `effective_price = base_price × act_price_multiplier`, where `base_price` = asking_price from ArtworkItem.

At Act 5 ceiling: `effective_price = $30,000 × 3.0 = $90,000` (consistent with Erratum D's note). But this means `effective_price = tier_base × act_multiplier²` — the multiplier is applied twice. This may be intentional (show market-heat premium above acquisition price) but is not stated as a design intent in either GDD.

**Resolution required before Show Outcome GDD and Acquisition GDD are authored.** Does `effective_price` use `tier_base_price` (clean, no double-application) or `asking_price` (already act-inflated, quadratic ceiling)? If asking_price is intended, document the quadratic ceiling explicitly. If tier_base_price is intended, remove the multiplier from the authoring guideline and store only the tier base in JSON.

---

**⚠️ W-2 — asking_price schema ceiling mismatch (Erratum D — pending)**

- `artwork-system.md` Layer A schema: `asking_price | $50–$50,000`
- `artwork-system.md` Formula 1 output range: `$50–$30,000`

The schema table hasn't been updated to match the formula. Non-blocking for the four approved GDDs. Must be resolved before Acquisition System GDD is authored (it references the asking_price range as an input).

*This is tracked as Erratum D in scene-act.md Required Cross-GDD Updates.*

---

### Informational — no cross-GDD conflict; internal to NPC GDD

**ℹ️ I-1 — `get_character_location` signature mismatch within npc-character.md**

- API table: `get_character_location(npc_id, act, world_state)` — three parameters
- Rule 5.7: function calls `SceneActManager.has_flag()` internally; no world_state parameter

The table is stale from before Rule 5.7 was written. Location/Navigation GDD will depend on this API — resolve before that system is authored.

---

**ℹ️ I-2 — NPC-2 formula types world_state as `{flag_id: bool}`**

NPC-2 documents world_state as `Dictionary of {flag_id: bool}`. Actual type (Scene/Act Rule 1): `Dictionary[String, Variant]` with both `true` (bool) and positive float values. No runtime risk — NPC formulas only call `has_flag()`, which handles both. Documentation imprecision only.

---

## Design Theory

### 3a — Progression Loop Competition: ✅ CLEAN
One dominant loop (Scout → Acquire → Hang → Show). Trust, economy, and reputation are feeders, not competitors. The game concept and all four GDDs agree on this structure.

### 3b — Cognitive Load: ✅ CLEAN
The single-verb core (listen, respond) ensures at most one system is active at any moment. Maximum concurrent active systems: 2 (dialogue + overworld bark). Well below the 4-system attention threshold.

### 3c — Dominant Strategy Detection: ✅ CLEAN
The design actively prevents dominant strategies. No "correct" acquisition target (Pillar 2). Trust cannot be gamed — characters reveal themselves over time, not in response to mechanical triggers. Show outcomes are not exposed as numbers to optimize against.

### 3d — Economic Loop: ⚠️ PARTIAL
Cash structure is conceptually correct (acquisition costs cash, shows generate cash, debt creates urgency). But Economy System, Acquisition System, and Show Outcome System are all undesigned — source-to-sink analysis is not yet possible.

**Risk flag for economy designer:** The first question when authoring Show Outcome is "what does a typical Act 2 show pay, relative to what a typical Act 2 acquisition costs?" If show revenue consistently exceeds acquisition cost, the economy becomes cash-positive by Act 3 and debt loses its teeth (anti-Pillar — not frustrating, but not funny either).

### 3e — Difficulty Curve: ⚠️ PARTIAL
What's visible is internally consistent: social complexity escalates through acts, price pressure escalates (act_price_multiplier 1.0 → 3.0), and trust relationships require more sessions per act. No curve mismatches between the designed systems. The risk surface is the undesigned systems (reputation scoring, debt escalation, show outcome tiers).

### 3f — Pillar Alignment: ✅ CLEAN
Every designed system cites its implementing pillar explicitly. Pillar 4 (Flow Over Friction) is actively enforced in four different GDDs: NPC cold-recovery requirement, Dialogue authoring Rule 7 (no all-negative exit path), Artwork cursed-piece score floor, Scene/Act nudge-without-lockout design.

### 3g — Player Fantasy Coherence: ✅ EXCELLENT
All four player fantasies are four angles on a single identity — the underground insider.

| GDD | Fantasy |
|---|---|
| Dialogue System | "Only sober read in a room full of performers" |
| Artwork System | "The person who sees it coming before the critics" |
| NPC/Character System | "The scene has its own weather; you're in it, not above it" |
| Scene/Act System | "Five acts; the city heating up around you" |

These reinforce one coherent identity, not competing fantasies. MDA aesthetic priorities (Fantasy #1, Submission #1, Narrative #3) are consistent across all four GDDs.

---

## Cross-System Scenario Issues

**Scenario 1 — Full core loop: acquire Act 1 → show Act 2 (Dialogue + Artwork + Scene/Act)**

Steps 1–6 (session → trust → acquisition → ownership state → `try_advance_act()` → `act_boundary_entered` → NPC reload → rotation reset) are correctly specified across all three GDDs. Step 7 (show revenue → economy) hits the undesigned Economy System gap. Not a blocker for current GDDs. ℹ️

**Scenario 2 — Character departure at Act 3 boundary (Scene/Act + NPC/Character + Dialogue)**

Show resolves → `try_advance_act()` → `act_boundary_entered` → NPC System loads departure variant → `character_definition_reloaded` emitted → Dialogue System resets rotation index → player gets authored departure interstitial. Artwork acquisition gate evaluates per NPC-3 conditional bypass (trust_stored honored; required_flag bypassed). **Fully consistent across all three GDDs.** ✅

**Scenario 3 — Trust-gated bark (Scene/Act + Dialogue)**

Interactable click → Scene/Act reads `DialogueMemory.trust_stored` → band selection → rotation cursor → bark served → `flag_set_on_click` fires → `_check_act_advancement_ready()`. All behavior correctly specified. ✅

**Scenario 4 — Save during NEGOTIATING (Artwork + Scene/Act)**

Artwork correctly reverts to `UNCLAIMED` on reload (Artwork Rule 13). If a `world_state` flag were set at negotiation entry, it would persist across save/reload while the artwork reverts. No current GDD specifies a flag being set at negotiation entry — theoretical trap to avoid when authoring Acquisition System content. ℹ️

---

## Summary

The four approved GDDs form a consistent, implementable foundation. All cross-system contracts are correctly specified: world_state API, flag naming convention, trust thresholds, act_price_multiplier ceiling, and the departure signal chain. The entity registry agrees with all GDD values.

**Two warnings need resolution before downstream GDDs are authored:**
- W-1: Clarify whether `effective_price` applies `act_price_multiplier` to `asking_price` (quadratic) or `tier_base_price` (linear) — answer in Show Outcome GDD scope.
- W-2: Update asking_price schema ceiling from $50,000 to $30,000 (Erratum D, already tracked).

**Primary risk surface:** The five undesigned MVP systems. The Scout → Acquire → Hang → Show loop has excellent plumbing. The show hasn't happened yet.
