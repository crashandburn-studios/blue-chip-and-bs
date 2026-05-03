# Review Log: NPC / Character System

---

## Review — 2026-05-04 — Verdict: APPROVED
Scope signal: M
Specialists: lean mode (no specialist delegation — context management after full 5-agent Pass 6)
Blocking items: 1 (resolved same session) | Recommended: 4 (carried from Pass 6, non-blocking)
Summary: Seventh review. All 9 Pass 6 fixes confirmed cleanly applied (3 blockers + 5 recommended items from 2026-05-03). One new blocker found: NPC-3 Inputs description on line 475 said gate "(may be `null`)" — direct contradiction with the PRECONDITION added in Pass 6 stating gate must be non-null. Stale documentation fragment not updated during the Pass 6 edit. Fixed in same session: updated to "(non-null — see PRECONDITION above; Acquisition System must null-check per Rule 6.3 before invoking)". Document status updated to Approved. Recommended items carried forward (R2: connector warm-band on first encounter; R4: aspirant low-band authoring restriction not validated at load; R7: wildcard tag consistency not enforced; R12: catalog_reload_count review-log self-reference should be in-GDD) — none escalated to blocking.
Prior verdict resolved: Yes — all 3 items from 2026-05-03 Pass 6 confirmed resolved; this review found 1 new blocker (resolved same session). Final status: APPROVED.

---

## Review — 2026-05-03 — Verdict: NEEDS REVISION (revision completed same session)
Scope signal: M
Specialists: game-designer, systems-designer, narrative-director, godot-gdscript-specialist, creative-director (senior). qa-lead blocked by usage limits — findings supplemented by main reviewer.
Blocking items: 3 | Recommended: 15 (5 addressed in same session)
Summary: Sixth review. All 16 edits from the 2026-05-02 revision confirmed retained. Three new blockers found: (1) NPC-3 formula accessed `gate.npc_id` unconditionally before any null check — two dead `if gate == null` branches removed, explicit PRECONDITION added; (2) Tuning Knobs trust-noise band table claimed values 10–19 all produce ±9 — correct table shows only `npc_consistency=10` produces ±9, values 11–20 produce ±8 (integer division); (3) `String?`/`CharacterDefinition?` notation in Read API table is invalid GDScript 4 syntax — replaced with implementation guidance and valid signature patterns. Five recommended items addressed in same pass: signal subscription deferred-connection pattern (await required to prevent crash), Player Fantasy section now names MVP scope boundary explicitly, NPC-initiated contact table row reframed as act 1 intentional design, `angle_test_scenes` authoring field added with milestone trigger and solo-dev review guidance, `.json.import` filter requirement added to AC-NPC-002, shallow merge pseudocode added to Rule 7.1. Creative director estimated APPROVED on next review if no new issues surface.
Prior verdict resolved: Yes — all 16 items from 2026-05-02 sixth revision confirmed resolved; this review found 3 new blockers (all resolved in same session).

---

## Review — 2026-05-02 — Verdict: NEEDS REVISION (revision completed same session)
Scope signal: M
Specialists: game-designer, systems-designer, creative-director (senior). qa-lead, narrative-director, godot-gdscript-specialist blocked by usage limits — findings supplemented by main reviewer.
Blocking items: 5 confirmed + 1 user decision | Recommended: 7
Summary: Sixth review. All 26 blockers from the fifth review (2026-05-01) confirmed resolved. New blockers: AC-NPC-035 ownership violation (NPC System has no portrait state evaluation function — AC relocated to Dialogue System GDD), NPC-3 phantom artwork_id parameter + redundant npc_id signature (formula redesigned to `gate_satisfied(gate, artwork_id)` with npc_id extracted internally), departure variant merge semantics missing AC (AC-NPC-011d added), aspirant trust_baseline floor creating first-encounter tone contradiction in `low` band (authoring restriction added to Rule 3.5), departure arc escalation with no structural tracking hook (`pending_departure_revision_acts` authoring field added). User decision on acquisition gate bypass: conditional bypass adopted (bypass applies only if `trust_stored >= min_trust` at departure time). Threshold gap between interstitial warm band (≥60) and portrait warm-enter (≥65) documented as intentional with rationale. EC-13 extended for bidirectional shadow detection. Total 16 edits applied in same session. Creative director estimates document should reach APPROVED on next review.
Prior verdict resolved: Yes — all 26 items from 2026-05-01 fifth review confirmed resolved; this review found 5 new blockers (all resolved in same session).

---

## Review — 2026-05-01 — Verdict: MAJOR REVISION NEEDED
Scope signal: L
Specialists: game-designer, systems-designer, qa-lead, narrative-director, art-director, godot-gdscript-specialist, creative-director (senior)
Blocking items: 26 | Recommended: 9+
Summary: Fourth pass. Prior six fixes (palette constraint, compositing spec, portrait state priority, AC-NPC-002/003/011 rewrites) resolved all six third-review blockers but introduced a direct contradiction in the compositing spec (focal zone "center-left quadrant" vs. horizontal anchor "left edge flush" — these describe different regions). Creative-director verdict: REJECT. Six clusters identified: (A) Player Fantasy collapse — interstitials and portrait states are both context-blind; 3–5 rotating lines with no trust-awareness or departure escalation path; guarded>cold priority rule asserted without Player Fantasy argument. (B) Compositing regression — focal zone/anchor contradiction, warm highlight zone unspecified, z-order in two documents, crop boundary ambiguous, no palette enforcement mechanism. (C) Authoring failure modes without detection — EC-13 misses superset shadows, OQ-2 angle gate still unenforced, Layer F contact_channel enum bakes undesigned Social Events vocabulary, OutboundContactPredicate has zero EC/AC coverage. (D) AC ownership not internalized after four passes — hysteresis ACs in wrong system, priority rule has no AC, AC-003 and AC-011b conflated. (E) Technical errors — `rand_int` doesn't exist in GDScript 4 (should be `randi_range`), `res://` prefix absent from all paths, signal subscriber discovery unspecified. (F) Role taxonomy gap — no slot for scene-adjacent/aspirant characters. Creative-director recommends wave-based revision: Wave 1 compositing + technical + taxonomy, Wave 2 Player Fantasy architecture, Wave 3 AC hygiene.
Prior verdict resolved: Yes — all 6 items from 2026-04-26 third review confirmed resolved; this review found 26 new blockers.

---

## Review — 2026-04-25 — Verdict: NEEDS REVISION
Scope signal: L
Specialists: game-designer, systems-designer, qa-lead, narrative-director, ux-designer, art-director, audio-director, creative-director (senior)
Blocking items: 12 | Recommended: 15+
Summary: The architecture and data model are sound — a well-specified foundation-layer registry. The primary issue is a gap between the Player Fantasy's promises and what the system alone can deliver, compounded by several spec gaps that blocked asset authoring (compositing spec, portrait palette ownership) and implementation (act indexing, rand_int bounds, interstitial_line as single static string). All 12 blocking items were resolved in the same session, including a design decision to convert `interstitial_line` to a rotated `interstitial_lines` array and to explicitly reframe the departure gate bypass as a Pillar 4 (Flow Over Friction) trade-off. 11 new ACs added; 8 existing ACs rewritten or upgraded.
Prior verdict resolved: First review — no prior verdict.

---

## Review — 2026-04-25 — Verdict: NEEDS REVISION (revision in progress)
Scope signal: L
Specialists: game-designer, systems-designer, qa-lead, narrative-director, ux-designer, art-director, audio-director, creative-director (senior)
Blocking items: 6 | Recommended: 9+
Summary: The architecture survives the re-review — catalog/session-state separation, 4-layer definition model, and pillar alignment all hold. The prior 12-item revision introduced a cluster of cross-GDD contract gaps: an `artist_relationship_gate` schema mismatch with the Artwork System GDD, a three-part `interstitial_lines` rotation cluster (missing API, unspecified index reset on departure, stale Dialogue System Rule 1.5), EC-3 fallback contradicting Rule 7.3, a missing `get_characters_at_location()` formula (NPC-4), OQ-1 departure variant format baked into ECs without being resolved, and a non-deterministic AC-NPC-016. All 6 blockers resolved in session: schema fix in Artwork GDD, rotation index contract finalized (Rule 7.5), Dialogue System GDD Rule 1.5 updated, DEPARTURE_FALLBACK constant defined, NPC-4 formula added, OQ-1 resolved as option (a) `[npc_id]_act[N].json`, AC-NPC-016 rewritten with catalog_reload_count approach. Awaiting re-review in fresh session.
Prior verdict resolved: Yes — all 12 items from 2026-04-25 first review confirmed resolved.

---

## Review — 2026-04-26 — Verdict: MAJOR REVISION NEEDED (10 of 16 resolved this session)
Scope signal: L
Specialists: game-designer, systems-designer, qa-lead, narrative-director, art-director, godot-gdscript-specialist, creative-director (senior)
Blocking items: 16 | Recommended: 9+
Summary: The third fresh-session review found 16 new blockers — qualitatively different from rounds 1–2. Rounds 1–2 fixed completeness; this round surfaced cross-system contracts and spec precision. Key clusters: (1) Player Fantasy interface gap — characters never initiate contact and no interface existed for Social Events to change that; resolved by adding Layer F (Outbound Contact Interface with `outbound_trigger`, `contact_channel`, `contact_priority` fields). (2) Rule 7.5 signal architecture — the reload notification from NPC System to Dialogue System had no specified GDScript mechanism; resolved by adding Rule 7.6 and `character_definition_reloaded(npc_id)` signal. (3) `CharacterDefinition` base class unspecified — EC-15 reference-stability silently fails with `extends Object`; resolved by specifying `extends RefCounted`. (4) Multiple AC problems: AC-NPC-008 over-specified, AC-NPC-024/025 type/ownership fixes, new AC-NPC-031/032 for portrait hysteresis thresholds (no AC existed), AC-NPC-033 for `act_min: 0`. (5) API table contradictions: `get_characters_by_role()` Returns said "All characters" contradicting AC-NPC-015; NPC-2 null-safety language contradicted EC-11/NPC-4. (6) NPC-3 unknown `npc_id` behavior undefined. 10 of 16 blockers resolved in this session. 6 remaining blockers (art contract: compositing spec, guarded+cold conflict, warm palette; AC procedural: AC-NPC-002, -003, -011) deferred to next session.
Prior verdict resolved: Yes — all 6 items from 2026-04-25 second review confirmed resolved.
