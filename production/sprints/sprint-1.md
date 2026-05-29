# Sprint 1 — 2026-06-02 to 2026-06-13

> **Stage**: Pre-Production
> **Goal**: Foundation layer implementation

## Sprint Goal

Implement all Foundation-layer systems so Core-layer work is unblocked. At sprint end: `ArtworkCatalog`, `NpcSystem`, `SceneActManager`, and `SaveLoadManager` all run in Godot, pass unit tests, and `GameCoordinator` connects them in `main.tscn`.

## Capacity

- Total days: 10
- Buffer (20%): 2 days reserved for unplanned work
- Available: **8 days**

## Tasks

### Must Have (Critical Path) — 7.5 days

| ID | Task | Specialist | Est. | Dependencies | ADR | Acceptance Criteria |
|----|------|-----------|------|-------------|-----|-------------------|
| F1-S01 | `ArtworkItem` (RefCounted) + `ArtworkCatalog` Autoload + seed `artwork_catalog.json` | godot-gdscript-specialist | 1.5d | — | ADR-0005 | `get_item("id")` returns typed `ArtworkItem`; enum states match ADR-0005; JSON loads without error; unit tests cover discovery/ownership state transitions |
| F1-S02 | `CharacterDefinition` (RefCounted) + `NpcSystem` scene node + seed `character_catalog.json` | godot-gdscript-specialist | 1.5d | — | ADR-0004 | `get_character("id")` returns CharacterDefinition; availability state tracks correctly; `loft_reactions` field present; unit tests pass |
| F1-S03 | `SceneActManager` Autoload + `ActDefinition` resource + `world_state` + transition handshake signals | godot-gdscript-specialist | 2.0d | — | ADR-0003 | world_state read/write; `request_scene_transition()` fires `scene_transition_requested`; all 5 additive APIs wired (`on_scene_loaded`, `scene_transition_complete`, `scene_transition_failed`, `bark_triggered`); act advancement fires `act_changed`; unit tests pass |
| F1-S04 | `SaveLoadManager` Autoload + `SaveData` resource + serializer registration pattern | godot-gdscript-specialist | 1.5d | — | ADR-0002 | Serializer registers/deregisters; `save_game()` writes to disk; `load_game()` restores state; round-trip integration test passes in `tests/integration/save_load/` |
| F1-S05 | `main.tscn` + `GameCoordinator` root node + `SceneContainer` child setup | godot-specialist | 1.0d | F1-S01–S04 | ADR-0009 | Game launches without error; Autoloads load in correct order (ArtworkCatalog → NpcSystem → SceneActManager → SaveLoadManager); SceneContainer node present; no circular-dependency errors |

### Should Have — 0.5 days

| ID | Task | Specialist | Est. | Dependencies | Acceptance Criteria |
|----|------|-----------|------|-------------|-------------------|
| F1-S06 | Create Foundation-layer epics in `production/epics/` | producer | 0.5d | Sprint 1 written | `production/epics/foundation-epic.md` exists with Foundation stories broken out and TR-IDs embedded; required for Pre-Production → Production gate |

### Nice to Have — 0.5 days

| ID | Task | Specialist | Est. | Dependencies | Acceptance Criteria |
|----|------|-----------|------|-------------|-------------------|
| F1-S07 | `LoftRoom.tscn` placeholder scene | godot-specialist | 0.5d | F1-S05 | Scene loads cleanly via SceneContainer; no artwork content required |

## Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|------------|
| SceneActManager complexity underestimated | Medium | Medium | Additive APIs from CONFLICT-2 fix add surface area. Can defer `bark_triggered` signal to Sprint 2 if needed — transition handshake is the critical path item. |
| Godot 4.7 beta API drift from ADR assumptions | Low | High | All Foundation APIs are stable 4.4+ GDScript patterns. Verify each in the editor before starting each story. |
| GdUnit4 addon not yet installed in Godot project | Low | Low | Install via AssetLib before F1-S01 unit tests run. Documented in `tests/README.md`. |

## Dependencies on External Factors

- **Godot 4.7 final** (~June 2026): CI pinned to Godot 4.6 until then. No implementation work is blocked; update `.github/workflows/tests.yml` `godot-version` after 4.7 ships.
- **GdUnit4**: Must be installed via Godot AssetLib before first unit test run.

## Carryover from Previous Sprint

None — this is Sprint 1.

## Definition of Done for this Sprint

- [ ] All Must Have tasks completed and acceptance criteria verified
- [ ] QA plan exists at `production/qa/qa-plan-sprint-1-2026-05-29.md` ✅
- [ ] All Foundation systems have unit tests in `tests/unit/[system]/`
- [ ] Round-trip save/load integration test passes in `tests/integration/save_load/`
- [ ] Smoke check run against `main.tscn` launch (no crash, correct Autoload order)
- [ ] QA sign-off report: APPROVED or APPROVED WITH CONDITIONS
- [ ] No S1 or S2 bugs in delivered systems
- [ ] Design documents updated for any deviations from ADR specs

---

> ⚠️ **QA Plan**: Run `/qa-plan sprint` before starting F1-S01. This defines the test evidence required per story type so implementation targets QA specs, not a blank slate.

---

## Story File Paths

Story files will be created at `production/stories/foundation/` when Foundation-layer epics are written (F1-S06 — `/create-epics layer: foundation`). Until then, use the IDs above to reference stories.

## Scope Check

This sprint covers Foundation-layer stories only — the layer defined in `docs/architecture/architecture.md` §"Foundation Layer". If any story added during the sprint touches Core or Feature-layer scope, run `/scope-check foundation` before starting it.
