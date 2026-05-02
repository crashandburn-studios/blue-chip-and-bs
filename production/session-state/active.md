# Active Session State

**Task**: NPC / Character System GDD — Fifth Revision In Progress
**Status**: Wave 1 complete (B1–B5, E1–E3, F1). Wave 2 complete (A1–A3, C1–C5). Wave 3 next.
**File**: design/gdd/npc-character.md
**Completed**: 2026-05-01

## Progress

- [x] Phase 1–5: Systems index, Artwork System GDD — done
- [x] NPC / Character System GDD — all sections written
- [x] First review: 12 blockers, all resolved
- [x] Second review: 6 blockers, all resolved
- [x] Third review: 16 blockers found; 10 resolved session 1, 6 resolved session 2
- [x] Fourth review: 26 new blockers — **MAJOR REVISION NEEDED (REJECT)**
- [x] Fifth revision pass — Wave 1 complete (2026-05-02)
- [x] Fifth revision pass — Wave 2 complete (2026-05-02)
- [ ] Fifth revision pass — Wave 3 (AC hygiene)

## Fourth Review Findings — 26 Blockers in 6 Clusters

### Cluster A — Player Fantasy Collapse *(pillar-level)*
- A1: `interstitial_lines` rotation context-blind (3–5 entries, no trust-awareness, no visit-count awareness). Fix: trust-qualified selection layer. Schema change.
- A2: Departed character interstitial has no escalation path — same lines cycle forever. Fix: act-indexed departure line sequences.
- A3: `guarded > cold` priority rule has no Player Fantasy argument — low-trust + guarded produces emotionally contradictory read.

### Cluster B — Compositing Regression *(regression introduced this session)*
- B1: **Direct contradiction**: focal zone says "center-left quadrant"; anchor spec says "portrait left edge flush with background left edge." Portrait covers x=0–640 (entire left half), not center-left. Background artists will protect the wrong region. Fix: decide anchor, update focal zone description to match ("entire left half" not "center-left quadrant").
- B2: Warm state highlight source unspecified — which VGA zone, must it be pre-allocated at neutral authoring time? Fix: specify zone + pre-allocation requirement.
- B3: Z-order values stated in GDD AND delegated to Art Bible — two authoritative documents, no conflict rule. Fix: make GDD values provisional placeholders, defer ownership to Art Bible.
- B4: "Crop recommended for MVP" — ambiguous between background canvas boundary and dialogue panel boundary. Fix: specify safe zone y-coordinate.
- B5: Palette zone enforcement has no mechanism — "authoring review" is not a pipeline gate. Fix: specify locked working file or reviewer checklist.

### Cluster C — Authoring Failure Modes Without Detection
- C1: EC-13 only catches identical-condition window shadows, not superset shadows (broad early window silently overrides specific later window). Fix: add superset-shadow detection to EC-13 logic.
- C2: OQ-2 (`angle` quality gate) still unresolved — no mechanism, no timeline. Fix: pick Option C (structural format convention) or assign owner + deadline.
- C3: Layer F `contact_channel` enum bakes Social Events design vocabulary before Social Events is designed. Fix: mark placeholder or remove until Social Events GDD lands.
- C4: `OutboundContactPredicate` has zero EC/AC coverage for malformed fields. Fix: add EC equivalents of EC-4, EC-5, AC-NPC-033 for OutboundContactPredicate.
- C5: OQ-7 (departure advance warning) deferred to two unwritten GDDs with no mandate. Fix: add design constraint + owner in Dependencies section.

### Cluster D — AC Ownership and Hygiene
- D1: AC-NPC-031 and AC-NPC-032 test Dialogue System from NPC System boundary. Fix: move to Dialogue System GDD; replace here with data-contract AC exporting 4 threshold constants (WARM_ENTER=65, WARM_MAINTAIN=60, COLD_ENTER=25, COLD_MAINTAIN=30).
- D2: Portrait priority rule (`guarded > cold`) has no AC anywhere. Fix: add AC-NPC-034 (prerequisite: define "TL-locked choice" in testable API terms).
- D3: AC-NPC-011b conflates no-field and empty-array sub-cases. Fix: split into 011b (no field) and 011c (empty array).
- D4: AC-NPC-003 has two fixture requirements in one Given/When/Then. Fix: split into AC-NPC-003a and AC-NPC-003b.
- D5: NPC-4 call frequency undefined; caching contract between Location/Navigation and NPC System unspecified. Fix: add call-frequency note to NPC-4 + UI Requirements.

### Cluster E — Technical Errors *(mechanical, fix in Wave 1)*
- E1: `rand_int` → `randi_range` (GDScript 4 API). One occurrence in Tuning Knobs.
- E2: `res://` prefix absent from all data/asset paths throughout GDD. All path examples need `res://` prefix.
- E3: Signal subscriber discovery unspecified — if NpcSystem is a scene node, Dialogue System needs node path/group/signal bus to connect to `character_definition_reloaded`. Fix: specify mechanism or delegate to Dialogue System GDD with explicit note.

### Cluster F — Taxonomy Gap
- F1: No role for scene-adjacent/aspirant characters — all 6 roles presuppose scene membership. Fix: add `aspirant` (or equivalent) role, or document why excluded.

## Recommended Items (not blocking)
- EC-2 / AC-NPC-003 partial contradiction on 1–2 entry arrays (three distinct cases; only two specified)
- Tuning table: npc_consistency=100 → noise ±0, not ±2 (table claim wrong at boundary)
- `contact_priority: 0` vs null parsing gap (JSON omit defaults to 0)
- Hysteresis first-encounter initialization unspecified; no AC tests it
- `arc_spine` drift risk — add optional `arc_checkpoint` field to act-variant spec
- `catalog_reload_count` not in Rule 8 API table
- AC-NPC-012 assertion 4 requires log capture infrastructure (not stated)
- "sort by file path" should say "sort by filename" (DirAccess.get_files() returns filenames only)
- `catalog_reload_count` read-only contract not specified in GDScript terms

## Creative-Director Revision Plan

**Wave 1** (single session, low design-decision work):
- Fix compositing contradiction (B1) — decide anchor, update focal zone language
- Fix B2: warm highlight zone + pre-allocation spec
- Fix B3/B4/B5: z-order ownership, crop boundary, palette enforcement mechanism
- Fix E1: `rand_int` → `randi_range`
- Fix E2: add `res://` prefix to all paths
- Fix E3: signal subscriber discovery
- Decide F1: taxonomy gap (add aspirant or document exclusion)

Pause and re-read entire doc for new contradictions before Wave 2.

**Wave 2** (heavier, design decisions needed):
- Fix A1: add trust-qualified interstitial selection layer (schema change)
- Fix A2: add departure arc escalation (act-indexed departure lines concept)
- Fix A3: write Player Fantasy argument for guarded>cold, or revise the rule
- Fix C1: EC-13 superset shadow detection
- Fix C2: OQ-2 angle gate enforcement decision
- Fix C3: Layer F contact_channel placeholder/removal
- Fix C4: OutboundContactPredicate EC/AC coverage
- Fix C5: OQ-7 design constraint + owner

Pause: spawn creative-director + narrative-director for Player Fantasy validation on interstitial/portrait architecture before Wave 3.

**Wave 3** (AC hygiene only):
- Fix D1-D5 + recommended items
- Add AC Ownership Rule subsection to Acceptance Criteria section
- Move hysteresis ACs to Dialogue System GDD

## Next Session

Start with: `/design-review design/gdd/npc-character.md` is NOT the next step — revision pass first.

Start Wave 1 directly (no skill needed, direct file edits). All Wave 1 items are non-design-decision fixes except F1 (taxonomy). Ask about F1 first, then batch all other Wave 1 fixes in one edit pass.

Use `/clear` before starting.
