# Cross-GDD Review Report

**Date**: 2026-05-04
**GDDs Reviewed**: 3 (Approved Foundation/Core layer)
**Systems Covered**: Dialogue System, Artwork System, NPC/Character System
**Mode**: Full review (parallel specialist delegation)
**Specialists**: systems-designer (Phase 2), game-designer (Phase 3)
**Registry baseline**: 8 entries (2 formulas, 6 constants — bootstrapped this session)

---

## Verdict: **CONCERNS**

One blocking item (internal contradiction in npc-character.md) and several warnings. No anti-pillar violations, no fundamental design conflicts. The Foundation layer is coherent and pillar-aligned. The blocker is a stale-text bug of the same pattern as the artwork-system.md fix earlier this session — a one-line edit. After that, the document set is implementation-ready.

---

## Consistency Issues (Phase 2)

### 🔴 Blocking

**C1 — `npc-character.md` States table contradicts Rule 6.4 / NPC-3 on departure gate semantics**

| Source | Text |
|--|--|
| `npc-character.md` line 376 (States table, DEPARTED row) | "Character is gone; next entry from departed variant's `interstitial_lines` is shown; **all artwork gates for this artist evaluate as satisfied**" |
| `npc-character.md` Rule 6.4 (lines 266–268) | Conditional bypass: `min_trust` is bypassed only if `trust_stored(npc_id) >= gate.min_trust`; trust-gated artworks remain inaccessible to players who never built the relationship |

This is the same stale-text bug pattern that existed in `artwork-system.md` line 285 (already fixed earlier this session). The States table here was never updated when the conditional bypass design was made (5th revision pass, 2026-05-02). NPC-3 and Rule 6.4 are the authoritative spec; the table is stale.

**Resolution**: Update the DEPARTED row, third column to: `"Character is gone; next entry from departed variant's interstitial_lines is shown; artwork gates evaluate per NPC-3 conditional bypass (Rule 6.4) — required_flag is bypassed; min_trust is bypassed only if trust_stored >= gate.min_trust at evaluation time."`

---

### ⚠️ Warnings

**C2 — `character_definition_reloaded` signal connection contract mandated by NPC GDD is missing from Dialogue System GDD**

NPC/Character Rule 7.6 (lines 310–320) specifies in detail how the Dialogue System must subscribe (the mandatory `await get_tree().process_frame` deferred-connection pattern) and explicitly states: *"The Dialogue System GDD must specify this pattern explicitly. Until it does, this is an open integration point."*

The Dialogue System GDD's Dependencies section does not mention `character_definition_reloaded`, the deferred-connection pattern, or NPC/Character Rule 7.6.

**Resolution**: Add a Dependencies entry in `dialogue-system.md` for NPC/Character: subscription to `character_definition_reloaded` using the deferred-connection pattern from NPC/Character Rule 7.6, triggering Dialogue System Rule 1.5 rotation index reset. Or add an explicit Open Question tracking it.

---

**C3 — Interstitial band selection thresholds (`≤30 → low`, `31–59 → neutral`, `≥60 → warm`) are not referenced in Dialogue System GDD despite it being the implementing system**

The thresholds live in `npc-character.md` line 87 (Layer A schema) and line 747 (V/A Requirements). The Dialogue System owns the rotation logic (Rule 1.5) but does not normatively cite these thresholds — an implementer reading only the Dialogue System would not know the band-selection rule.

**Resolution**: Add a cross-reference in Dialogue System Rule 1.5 to NPC/Character Layer A for band selection thresholds.

---

**C4 — `artwork-system.md` Tuning Knobs table contradicts the Formulas table on Act Price Multipliers**

| Knob | Tuning Knobs default | Formulas table value |
|---|---|---|
| `ACT_PRICE_MULTIPLIER_ACT_2` | 1.5× | 1.3× |
| `ACT_PRICE_MULTIPLIER_ACT_3` | 2.0× | 1.7× |
| `ACT_PRICE_MULTIPLIER_ACT_4` | 3.0× | 2.2× |

The worked example on line 236 uses `$400 × 1.3` for Act 2, which matches the Formulas table. The Tuning Knobs values are inconsistent.

**Resolution**: Align Tuning Knobs defaults to (1.3×, 1.7×, 2.2×, 3.0×) from the Formulas table. Or audit the worked example and update both to a single canonical set.

---

**C5 — Hysteresis ACs promised to Dialogue System (per AC-NPC-032) are missing**

NPC/Character AC-NPC-032 explicitly states the hysteresis tests (warm-maintain, exit-warm, cold-maintain, exit-cold) were moved to the Dialogue System GDD. They are not present in the Dialogue System AC section. Existing Dialogue System ACs only test the entry thresholds (`>= 65` for warm, `<= 25` for cold).

**Resolution**: Add four ACs to Dialogue System covering: (a) trust drops 67 → 62, portrait stays warm; (b) trust drops 67 → 58, portrait reverts to neutral; (c) trust rises 23 → 28, portrait stays cold; (d) trust rises 23 → 32, portrait reverts to neutral. Each must reference `WARM_ENTER`/`WARM_MAINTAIN`/`COLD_ENTER`/`COLD_MAINTAIN` by name.

---

### ℹ️ Info

**C6 — Registry gap**: Interstitial band thresholds (30 / 31 / 60) are cross-system facts not yet registered in `entities.yaml`. Optional addition: `INTERSTITIAL_LOW_MAX = 30`, `INTERSTITIAL_NEUTRAL_MIN = 31`, `INTERSTITIAL_WARM_MIN = 60` (the last equals `WARM_MAINTAIN`, deliberately).

---

### Clean ✓

- **2a — Dependency Bidirectionality**: All declared dependencies between approved GDDs are reciprocal.
- **2d — Tuning Knob Ownership**: No knob duplicated across Tuning Knobs sections. `npc_consistency` and `trust_baseline` appear in both NPC/Character and Dialogue System but consistently — one as a guideline, one as the authored field. Not a conflict.
- **2e — Formula Range Compatibility**: The chain `trust_baseline → trust_init → trust_stored → trust_effective → portrait/AC threshold evaluation` is range-consistent end-to-end. All values stay in [0, 100]; trust_noise [0, 9] composes correctly.

---

## Game Design Issues (Phase 3)

### 🔴 Blocking

None.

---

### ⚠️ Warnings

**D1 — Aspirant trust_baseline floor (20) puts first encounters in cold portrait territory**

Aspirant role baseline is 20–40 (NPC/Character line 697). With cold portrait at `trust_effective ≤ 25`, Aspirants near baseline 20 will frequently appear in the cold portrait state on first encounter. The cold portrait's authored emotional register ("has decided you are not worth the performance") reads as social rejection — a mismatch with the Aspirant's narrative role (uncertain scene-adjacent newcomer who should be *seeking* the player's attention).

**Player impact**: First encounters with Aspirants will read as hostile rather than uncertain. Misdirects the player's emotional read of new scene-adjacent characters.

**Recommendation**: (a) Raise Aspirant trust_baseline floor from 20 to 30 (one-line tuning change), or (b) add a fifth `uncertain` portrait state for Aspirants only (scope increase). Pillar 4 favors (a).

---

**D2 — Cold-recovery has no authoring constraint**

The trust math supports climbing out of cold (3+ positive sessions at +20 each from 0 → 60), but no authoring rule requires that every character has at least one net-positive trust path available even when relationship is cold. A character that is content-locked behind warm-band openers but has no cold-band recovery path is content the player cannot reach.

**Player impact**: Possible permanent cold lockout of individual characters' content if writers don't actively author recovery paths.

**Recommendation**: Add a narrative authoring standard to the Dialogue System GDD: every character must have at least one session whose openers are reachable from `cold` portrait state and whose effects can produce a net-positive trust delta. Authoring constraint, not a code change.

---

### ℹ️ Info

**D3 — Save-scumming trust_effective re-roll**: Players who save before initiating a dialogue session can reload to re-roll `trust_effective`. The Dialogue System writes session state on exit, not entry. The GDD does not address this. Per Pillar 4 (Flow Over Friction), this likely should be allowed — but make the design decision explicit in Dialogue System Edge Cases ("we allow it because preventing it costs more friction than it costs to allow").

**D4 — Trust noise cognitive load**: Once players know `npc_consistency` exists, the `guarded` portrait state becomes load-bearing as the signal that "something unexpected is happening." Worth a note in the Tuning Knobs section.

**D5 — Cursed artwork tone risk**: The Artwork System's curse mechanic ("sometimes the painting sees you") could drift to grimdark if written carelessly. Pillar 3 demands "Comedy as Skin, Heart as Core." Recommend an authoring standards note that curse outcomes are narrated through comedy and consequence, not horror.

**D6 — "Stay neutral forever" has no current counter**: The trust system as designed does not penalize permanent neutrality. The intended counter is the Show Outcome System (shows built on shallow relationships should produce tepid results). Correctly deferred — but flag this as a design obligation for the Show Outcome GDD when authored.

---

### Strong ✓ (genuine design strengths)

- **Trust as subtext, not score**: All three GDDs treat trust as infrastructure and resist surfacing it as a UI metric. Portrait state, interstitial bands, and lock reason strings communicate relationship temperature through in-world signals.
- **The `angle` field as a structural quality gate**: Mandatory pipe separator + non-empty editorial gate + `angle_test_scenes` predictive field is unusually mature content quality enforcement for an indie project.
- **Departure arc escalation**: The act-variant convention + `pending_departure_revision_acts` planning field closes a common indie failure mode (NPC leaves, same departure line for the rest of the game).
- **The fantasy-gap table in NPC/Character**: Honest scope disclosure ("until Social Events is authored, the Zurich buyer doesn't exist") instead of vague gestures at future systems.
- **Single coherent player identity**: Three Player Fantasy sections triangulate one self-concept — the underground tastemaker who sees it before anyone else, in a world that doesn't know you're watching.

---

## Cross-System Scenario Issues (Phase 4)

Phase 4 was folded into Phase 2/3 outputs above. The Phase 2 agent walked the departure → gate evaluation chain (surfacing C1). The Phase 3 agent walked the dialogue session → trust update → portrait/band display chain (surfacing D1). Additional explicit walkthroughs:

**Scenario A — Act-boundary character reload mid-render**

1. Trigger: Scene/Act System advances act, triggers `_reload_character_definitions()`
2. NPC System: loads variant file, replaces catalog entry, emits `character_definition_reloaded(npc_id)`
3. Dialogue System: receives signal (assuming subscription is wired per C2), resets rotation index
4. Edge: if Dialogue System is mid-render (holding a `CharacterDefinition` reference), the EC-15 reference-stability contract guarantees the existing reference remains valid (RefCounted, not in-place mutation)

**Verdict**: ✓ No race condition. EC-15 + RefCounted base class handles this correctly. Subscription gap (C2) is the only remaining concern.

**Scenario B — Player initiates dialogue with departed character, then attempts acquisition**

1. Trigger: Player clicks Marco's portrait in loft (Marco departed in act 3)
2. NPC System: `get_character_location("marco")` returns DEPARTED state
3. Dialogue System: shows next entry from `interstitial_lines.neutral` band of departed variant (rotation index per Rule 7.5)
4. Player attempts to acquire a Marco artwork with `artist_relationship_gate.min_trust = 60`
5. Acquisition System: checks `is_character_departed("marco") = true`, calls `gate_satisfied(gate, artwork_id)`
6. NPC-3 formula: in departed branch, returns `trust_stored("marco") >= 60`

**Verdict**: ✓ Conditional bypass works correctly. The C1 fix (States table update) brings the documentation into line with the actual behavior.

---

## GDDs Flagged for Revision

| GDD | Reason | Type | Priority |
|-----|--------|------|----------|
| `npc-character.md` | C1: States table contradicts Rule 6.4 (line 376) | Consistency | **Blocking** |
| `dialogue-system.md` | C2: Missing signal subscription contract; C5: Missing hysteresis ACs | Consistency | Warning |
| `artwork-system.md` | C4: Tuning Knobs table inconsistent with Formulas table | Consistency | Warning |
| `dialogue-system.md` | C3: Missing band selection threshold cross-reference | Consistency | Warning |
| `npc-character.md` | D1: Aspirant trust_baseline floor causes cold-portrait first-encounter | Design Theory | Warning |
| `dialogue-system.md` | D2: Missing cold-recovery authoring standard | Design Theory | Warning |
| `dialogue-system.md` | D3: Save-scumming design decision not documented | Design Theory | Info |
| `artwork-system.md` | D5: Cursed artwork tone authoring note | Design Theory | Info |

---

## Required Actions Before Architecture Begins

1. **Fix C1 immediately** (one-line edit to npc-character.md line 376) — internal contradiction is implementation-blocking.
2. **Decide on D1** (Aspirant baseline) — one-line tuning change or scope increase. Recommend (a).
3. **Fix C4** (Artwork System Tuning Knobs vs Formulas) — small clerical edit, but pricing values are load-bearing for downstream Acquisition/Economy GDDs.
4. **Address C2 and C3 in Dialogue System** when next revising it (or as a small dedicated pass).
5. **Address C5** (hysteresis ACs in Dialogue System) when revising — these are testable contracts the Dialogue System needs.
6. **Defer D6** (neutral-forever counter) explicitly to the Show Outcome GDD design brief.

After C1 and C4 are fixed, the document set is architecture-ready.
