# Epics Index

**Last Updated**: 2026-05-29
**Engine**: Godot 4.7 (target)
**Stage**: Pre-Production — Foundation layer

---

## Foundation Layer

| Epic | Slug | GDD | Architecture Module | Sprint | Status |
|------|------|-----|---------------------|--------|--------|
| Artwork System | `artwork-system` | `design/gdd/artwork-system.md` | `ArtworkCatalog` (Autoload) | Sprint 1 | 2 stories |
| NPC/Character System | `npc-character-system` | `design/gdd/npc-character.md` | `NpcSystem` (root scene node) | Sprint 1 | 2 stories |
| Scene/Act System | `scene-act-system` | `design/gdd/scene-act.md` | `SceneActManager` (Autoload) | Sprint 1 | 2 stories |
| Save/Load System | `save-load-system` | `design/gdd/save-load.md` | `SaveSystem` (Autoload) | Sprint 1 | 1 story |
| Game Coordinator | `game-coordinator` | None (ADR-0009 §GameCoordinator) | `GameCoordinator` + `main.tscn` + `SceneContainer` | Sprint 1 | 1 story |

---

## Core Layer

*(Not yet created — run `/create-epics layer: core` after Foundation implementation is complete)*

Anticipated systems: Dialogue System, Location/Navigation System

---

## Feature Layer

*(Not yet created — run `/create-epics layer: feature` after Core implementation is complete)*

Anticipated systems: Loft/Wall Arrangement, Show Outcome System

---

## Presentation Layer

*(Not yet created — run `/create-epics layer: presentation` after Feature implementation is complete)*

Anticipated systems: UI System (UIManager, screen specs)

---

## Next Steps

For each Foundation epic, run `/create-stories [epic-slug]` to generate implementable story files:

```
/create-stories artwork-system
/create-stories npc-character-system
/create-stories scene-act-system
/create-stories save-load-system
/create-stories game-coordinator
```
