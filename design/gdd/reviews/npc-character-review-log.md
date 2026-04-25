# Review Log: NPC / Character System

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
