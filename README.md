<p align="center">
  <img src="assets/game-poster.webp" alt="Blue Chip and Bullsh*t — Bronx, NY, 1980s. Curate taste. Cut through noise. Make it legendary." width="420">
</p>

<h1 align="center">Blue Chip and Bullsh*t</h1>

<p align="center">
  <em>Curate taste. Cut through noise. Make it legendary.</em>
  <br />
  A game by <strong>Crash and Burn Studios</strong>
</p>

A story-driven point-and-click adventure with a light sim layer. You play a scrappy,
broke art curator in the late-1980s New York underground: scouting raw talent in the
Bronx, dealing with loan sharks and shady collectors, and hanging shows in your loft
before anyone tells you what "blue chip" is supposed to mean.

The core loop is **talk, deal, curate, buzz, legacy**: dialogue is the main verb, and
every other system exists to give it consequences.

## Status

Pre-Production. The Foundation systems are implemented and tested, and the Core layer
(Dialogue and Location/Navigation) is in progress. The next milestone is a playable
prototype of dialogue and travel on the real systems.

| | |
|---|---|
| **Engine** | Godot 4.7 (GDScript, 2D) |
| **Platform** | PC (Steam), possibly Mac |
| **Input** | Mouse-first, keyboard; partial gamepad for menus and dialogue |
| **Tests** | GdUnit4 |

## Run it

1. Install [Godot 4.7](https://godotengine.org/).
2. Open `project.godot` in the editor and press F5. It currently starts the dialogue
   prototype in `prototypes/`.

Run the test suite headless:

```bash
godot --headless --path . -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a tests --ignoreHeadlessMode
```

CI runs the same suite on every push (`.github/workflows/tests.yml`).

## Where things live

| Path | What |
|---|---|
| `design/gdd/` | Game design documents, one per system, starting with `game-concept.md` |
| `design/art/` | The art bible |
| `docs/architecture/` | Architecture decision records, the master architecture and the control manifest |
| `production/` | Sprint plans, epics and stories, QA plans, gate checks |
| `src/` | Game code |
| `tests/` | GdUnit4 unit and integration tests |
| `assets/data/` | Data-driven content (acts, characters, artworks, scenes) |
| `prototypes/` | Throwaway prototypes, isolated from `src/` |

## How it is built

The project uses the [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
framework: coordinated Claude Code agents and skills for design, architecture, planning
and QA, configured in `.claude/` and `project.yaml`. Its own README is kept in
[`docs/template-readme.md`](docs/template-readme.md), and `UPGRADING.md` explains how
to sync template updates.

## Credits

**Blue Chip and Bullsh*t** is created by **Crash and Burn Studios**.

Thank you to [**Donchitos**](https://github.com/Donchitos) for
[Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios), the
open-source studio framework this project is built on and keeps in sync with.

## License

[MIT](LICENSE). Copyright (c) 2026 Crash and Burn Studios for the game, its design and
its code; the studio framework in `.claude/` and its documentation remain
Copyright (c) 2026 Donchitos under the same license.
