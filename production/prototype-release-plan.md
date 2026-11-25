# Prototype Release Plan

**Created**: 2026-11-26
**Engine**: Godot 4.7 stable (local binary `4.7.stable.official.5b4e0cb0f`; CI pins `4.7`)
**Status**: Draft for approval. Part A (Godot 4.7 adoption) is settled; Part B (roadmap) reflects the scope decisions of 2026-11-26.

---

## Part A: Godot 4.7 adoption

Result of the 2026-11-22 alignment check: no breaking changes touch `src/`, `tests/` or `prototypes/`, and 157/157 tests pass on 4.7 stable. Release notes and migration guide were read; **no bug-fix list was reviewed** (that lives in the GitHub changelog, not on those pages).

### A1. Done (2026-11-26)

- Removed stale "4.7 beta" wording from technical-preferences, ADR-0003, ADR-0008, ADR-0009 and the control manifest. Verification Required items in those ADRs are now runnable on final.
- `project.godot` viewport changed 800×600 to 1024×768 to match the UI GDD, ADR-0009 and the Art Bible. Window override is 2048×1536 (2×).

### A2. Actions to schedule

| # | Item | Why it applies | Lands in | When |
|---|------|----------------|----------|------|
| 1 | **Run the ADR Verification Required items on 4.7 final**: ADR-0003 (`Array[FlagAssignment]` Inspector rendering and deep copy), ADR-0008 (`roundi()` tie-breaking; nested Resource arrays in `.tres`), ADR-0009 (`mouse_filter` subtree suppression, dual-focus `grab_focus()`, SceneContainer swap) | They were written against beta; final is the first stable target | Each as an acceptance step in the story that first exercises it (ADR-0009 items in the first UIManager story) | Near |
| 2 | **Pixel-scaling check at the new 1024×768 base**: verify nearest-neighbor rendering at 1×, 2× and fullscreen (`stretch/mode=canvas_items`, `scale_mode=viewport`) | Viewport size changed; the UI GDD requires no bilinear smoothing at all three scales | Manual check recorded in `production/qa/evidence/`, first Presentation story | Near |
| 3 | **Re-check the two prototypes at 1024×768** (both were built for 800×600) | Viewport change | Smoke note, or retire them once the real vertical slice runs | Near |
| 4 | **Enable the new joypad project setting "Ignore Joypad on Unfocused Application"** (exact setting key to be confirmed in the editor) | Partial gamepad support is in scope (menus, dialogue); avoids stray input while the window is unfocused. Off by default. | Project settings, with the first gamepad-navigation story | Near |
| 5 | **Use `Tween.tween_await()` for signal-gated sequences** (blot, save, scene-swap handoff in GameCoordinator and UIManager; dialogue-screen fade-in over the loft) | Replaces hand-written `await tween.finished` plus signal chains in ADR-0009's TRANSITION flow | UIManager and transition stories | Mid |
| 6 | **Evaluate Control `offset_transform_*` for UI slides** (inventory 8-frame slide, inspection panel, bark card fade, pan transition) | Moves or scales a Control without a parent Container resetting it; visual-only by default, so hit areas need care | Presentation epic spike: decide per panel whether to tween `position` or use offset transforms. Verify the mouse-input behavior and exact property names first. | Mid |
| 7 | **Revisit `[img height=1em]` in `RichTextLabel`** if dialogue body text needs inline glyph or icon images (also relevant to the location `symbol` field, `location-navigation.md` l.502) | Font-size-aware inline images | Dialogue Screen story, only if the unicode symbol approach proves unreliable | Mid, optional |

### A3. Deferred (not applicable before the first prototype)

- **Screen-reader landmark navigation**: revisit with `design/ux/accessibility-requirements.md` once screens exist.
- **Text-reveal shader**: 4.7 adds nothing for the handwritten-scribble reveal (`dialogue-system.md` OQ); it stays a shader question for the shader specialist.
- **Godot 4.8**: stay on 4.7; re-check when 4.8 ships (see `docs/engine-reference/godot/VERSION.md`).
- HDR output, `AreaLight3D`, Asset Store, Android/XR changes: not applicable to this 2D PC target.

---

## Part B: Roadmap to the next prototype

### B1. Decisions (2026-11-26)

| Question | Decision |
|----------|----------|
| Scope | **Dialogue + travel** on the real systems: Core epics (Dialogue, Location/Navigation) plus a minimal UI shell. Loft wall and Show Outcome stay out; the April loft prototype remains the reference for them. |
| Distribution | **itch.io, private (password-protected) link**; Mac and Windows exports, produced by CI. |
| Art | **Placeholder visuals with the real UI font, nine-patch panels and palette** from the Art Bible. Flat-colour rooms and figures. |

### B2. What the prototype is

A tester launches the build, starts in the loft, talks to Marco Ruiz through a real dialogue session (trust-gated choices, locked-choice rendering, interstitials, session unlock), travels to a second location through the travel screen with the blot transition, and returns. State persists across quit and relaunch via autosave. It answers: does listening and responding carry the game without the loft or show loop around it, and does the dialogue writing and UI feel right.

**Out of scope** (cut list): Loft/Wall, Show Outcome, Reputation (ADR-0010 stays Proposed), Economy, Acquisition, inventory panel, bark cards (unless time remains), audio beyond an optional ambient loop, settings screen (fullscreen toggle key only), gamepad navigation, save/load menus.

### B3. Sequencing

No calendar dates: this is a side project and sprints run when time allows. Estimates are rough working days.

| Sprint | Theme | Work | Est. |
|--------|-------|------|------|
| **2** | Core logic, data layer | `scene-act-system` Story-002 (transition handshake, `act_boundary_entered` rename, serializer); Dialogue 001-005 (memory/trust API, content model + loader, lock evaluator, trust-effective + portrait state, unlock/interstitials); Location 001-002 (definitions, availability). **In parallel, no code:** UX specs for Dialogue Screen, Travel Screen and minimal HUD (`/ux-design`), entity inventory lite (one NPC, two locations, UI kit). | ~9 |
| **3** | Core complete | Dialogue 006-010 (state machine, S3 resolution, authoring errors, serializer + save wiring, seed content for Marco); Location 003-005 (travel state machine, serializer, `GameScene` base and round trip). Writer pass on Marco's sessions. | ~9 |
| **4** | Presentation shell | `/create-epics layer: presentation` scoped to the prototype: minimal UIManager (CanvasLayers, DIALOGUE / MODAL / TRANSITION states), Dialogue Screen, Travel Screen, blot transition, location nameplate. Font import, nine-patch panels, placeholder loft and second location, switch `run/main_scene` to `main.tscn`. 4.7 items A2-1, 2, 5, 6 land here. | ~10 |
| **5** | Release | Export presets (macOS, Windows), CI export job producing artifacts, build smoke check, playtest script and feedback form (`/playtest-report`), upload to itch.io private page, tester notes, retire or archive the April prototypes. | ~5 |

Each sprint closes with `/smoke-check`, `/story-done` for each story, and a short retro. `/sprint-plan new` creates Sprint 2 from this table.

### B4. Definition of done for the prototype release

1. All 15 Core stories plus `scene-act-system` Story-002 are Complete; test suite green on CI (Godot 4.7).
2. Manual walkthrough of loft, dialogue with Marco, travel out, travel back, quit, relaunch, resume, recorded in `production/qa/evidence/`.
3. Nearest-neighbor scaling verified at 1x, 2x and fullscreen (Part A item 2).
4. macOS and Windows builds exported by CI and launched on a clean machine (or clean user profile).
5. itch.io private page live with tester notes, known issues and a feedback link.
6. At least one tester playthrough (not the author) captured in a playtest report.

### B5. Risks

| Risk | Mitigation |
|------|------------|
| Dialogue Screen is the first real UI; ADR-0009's dual-focus and `mouse_filter` assumptions are unverified on 4.7 final | Run ADR-0009 verification items (A2-1) in the first UIManager story, before building screens on top |
| Presentation work has no epic or stories yet (largest unknown) | Create the presentation epic and stories at the start of Sprint 3, once UX specs exist, so Sprint 4 is ready to start |
| Marco's session content is thin for a playtest | Story 010 seeds one NPC; budget a writer pass in Sprint 3 and keep tester notes honest about length |
| Mac export needs signing/notarization for friction-free launch | Accept right-click-open instructions for a private prototype; revisit before any public build |
| Scope creep toward Loft/Show | Cut list in B2; `/scope-check` at each sprint close |

### B6. Open items to settle early

- itch.io account, page name and password (yours to create; nothing is published without your go-ahead).
- Whether the prototype's second location is the gallery or a street scene (affects placeholder art and the Location seed data).
- Whether to use the Reputation GDD re-review slot (fresh session) during Sprint 2-3 so Reputation is ready for the next milestone.
