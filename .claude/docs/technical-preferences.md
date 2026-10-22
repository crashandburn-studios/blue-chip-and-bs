# Technical Preferences

<!-- Populated by /setup-engine. Updated as the user makes decisions throughout development. -->
<!-- All agents reference this file for project-specific standards and conventions. -->

## Engine & Language

- **Engine**: Godot 4.7 (target — feature-complete beta, ~June 2026 final; see docs/engine-reference/godot/VERSION.md)
- **Language**: GDScript
- **Rendering**: Godot 2D renderer (CanvasItem / CanvasLayer)
- **Physics**: Godot 2D physics (static bodies + Area2D triggers only — no simulation needed)

## Input & Platform

<!-- Written by /setup-engine. Read by /ux-design, /ux-review, /test-setup, /team-ui, and /dev-story -->
<!-- to scope interaction specs, test helpers, and implementation to the correct input methods. -->

- **Target Platforms**: PC (Steam), possibly Mac
- **Input Methods**: Keyboard/Mouse
- **Primary Input**: Mouse (point-and-click)
- **Gamepad Support**: Partial (menu and dialogue navigation only)
- **Touch Support**: None
- **Platform Notes**: All UI must be navigable without hover-only interactions. Dialogue choices must be clearly clickable targets with sufficient hit area.

## Naming Conventions

- **Classes**: PascalCase (e.g., `DialogueManager`, `ArtworkItem`)
- **Variables/Functions**: snake_case (e.g., `move_speed`, `get_current_artist`)
- **Signals**: snake_case past tense (e.g., `dialogue_completed`, `artwork_acquired`)
- **Files**: snake_case matching class (e.g., `dialogue_manager.gd`)
- **Scenes/Prefabs**: PascalCase matching root node (e.g., `DialogueManager.tscn`, `LoftRoom.tscn`)
- **Constants**: UPPER_SNAKE_CASE (e.g., `MAX_REPUTATION`, `BASE_CASH_START`)

## Performance Budgets

- **Target Framerate**: 60 fps
- **Frame Budget**: 16.6 ms
- **Draw Calls**: ≤ 1000 per frame (2D — well within budget for this art style)
- **Memory Ceiling**: 512 MB

## Testing

- **Framework**: GdUnit4 — installed via AssetLib; runner at `tests/gdunit4_runner.gd`
- **Minimum Coverage**: Core systems (reputation scoring, dialogue branching, show outcome resolution)
- **Required Tests**: Reputation system logic, dialogue state machine, show outcome formulas

## Forbidden Patterns

<!-- Add patterns that should never appear in this project's codebase -->
- [None configured yet — add as architectural decisions are made]

## Allowed Libraries / Addons

<!-- Only add a library here when it is actively being integrated, not speculatively -->
- **GdUnit4** — test framework addon (install via AssetLib; enables headless CI via `tests/gdunit4_runner.gd`)

## Architecture Decisions Log

<!-- Quick reference linking to full ADRs in docs/architecture/ -->
- ADR-0001: Dialogue System Implementation (Accepted)
- ADR-0002: Save/Load System (Accepted)
- ADR-0003: Scene/Act System Architecture (Accepted)
- ADR-0004: NPC/Character System Architecture (Accepted)
- ADR-0005: Artwork System Architecture (Accepted)
- ADR-0006: Location/Navigation System Architecture (Accepted)
- ADR-0007: Loft/Wall Arrangement System Architecture (Accepted)
- ADR-0008: Show Outcome System Architecture (Accepted)
- ADR-0009: UI System Architecture (Accepted)
- ADR-0010: Reputation System Architecture (Proposed)

## Engine Specialists

<!-- Written by /setup-engine when engine is configured. -->
<!-- Read by /code-review, /architecture-decision, /architecture-review, and team skills -->
<!-- to know which specialist to spawn for engine-specific validation. -->

- **Primary**: godot-specialist
- **Language/Code Specialist**: godot-gdscript-specialist (all .gd files)
- **Shader Specialist**: godot-shader-specialist (.gdshader files, VisualShader resources)
- **UI Specialist**: godot-specialist (primary covers all UI — no dedicated UI specialist)
- **Additional Specialists**: godot-gdextension-specialist (GDExtension / native C++ bindings only)
- **Routing Notes**: Invoke primary for architecture decisions, ADR validation, and cross-cutting code review. Invoke GDScript specialist for code quality, signal architecture, static typing enforcement, and GDScript idioms. Invoke shader specialist for material design and shader code. Invoke GDExtension specialist only when native extensions are involved.

### File Extension Routing

<!-- Skills use this table to select the right specialist per file type. -->

| File Extension / Type | Specialist to Spawn |
|-----------------------|---------------------|
| Game code (.gd files) | godot-gdscript-specialist |
| Shader / material files (.gdshader, VisualShader) | godot-shader-specialist |
| UI / screen files (Control nodes, CanvasLayer) | godot-specialist |
| Scene / prefab / level files (.tscn, .tres) | godot-specialist |
| Native extension / plugin files (.gdextension, C++) | godot-gdextension-specialist |
| General architecture review | godot-specialist |
