# Epics Index

**Last Updated**: 2026-10-22
**Engine**: Godot 4.7 (target)
**Stage**: Pre-Production — Foundation implemented; Core epics defined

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

| Epic | Slug | GDD | Architecture Module | Stories | Status |
|------|------|-----|---------------------|---------|--------|
| Dialogue System | `dialogue-system` | `design/gdd/dialogue-system.md` | `DialogueManager` (Autoload #4) | Not yet created | Ready |
| Location/Navigation System | `location-navigation` | `design/gdd/location-navigation.md` | `LocationManager` (Autoload #5) | Not yet created | Ready — needs `scene-act-system` Story-002 for the travel sequence |

**Deferred Core-tier systems (no epic yet):**
- **Reputation System** — GDD in revision (awaiting fresh-session re-review), ADR-0010 still Proposed, no `TR-REP-*` entries in the registry. Create the epic after the re-review and `/architecture-review` accept ADR-0010.
- **Economy System** — no GDD and no ADR (Not Started). Design in Vertical Slice; Show Outcome stubs its interface (ADR-0008).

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

Foundation stories exist. For each Core epic, run `/create-stories [epic-slug]`:

```
/create-stories dialogue-system
/create-stories location-navigation
```

Original Foundation commands, for reference:

```
/create-stories artwork-system
/create-stories npc-character-system
/create-stories scene-act-system
/create-stories save-load-system
/create-stories game-coordinator
```
