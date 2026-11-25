# Prototype Release Plan

**Created**: 2026-11-26
**Engine**: Godot 4.7 stable (local binary `4.7.stable.official.5b4e0cb0f`; CI pins `4.7`)
**Status**: Draft. Part A (Godot 4.7 adoption) is settled; Part B (roadmap to the prototype) is pending scope decisions.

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

*Pending scope decisions. See the planning discussion; to be filled in once agreed.*
