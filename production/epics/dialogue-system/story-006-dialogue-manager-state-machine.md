# Story 006: DialogueManager Autoload — State Machine and Session Flow

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~5 hours (split into "state machine" and "effects + signals" at sprint planning if needed)
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rules 1.4, 1.6, 2.5; States and Transitions; ACs 5, 6, 8, 9, 59)
**Requirement**: `TR-DLG-004`, `TR-DLG-007`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: `DialogueManager` is an Autoload implementing exactly the 8-state machine; all transitions are explicit and guarded; input is disabled during `APPLYING_EFFECT`; it communicates only through signals and method parameters.

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: Autoload #4 (after SaveSystem, SceneActManager, ArtworkCatalog). `NpcSystem` is not ready during Autoload `_ready()`. Signal parameter types must be `class_name`-registered.

**Control Manifest Rules (Core layer)**:
- Required: exactly the 8 states `IDLE → EVALUATING → NARRATING → AWAITING_CHOICE → APPLYING_EFFECT → TRANSITIONING → RESOLVING_S3 → EXITING`
- Required: input disabled during `APPLYING_EFFECT`
- Forbidden: `get_node()` into the active scene; holding scene-tree node references
- Guardrail: evaluation only on beat load / choice render

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] `DialogueManager` is registered as Autoload #4 in `project.godot`
- [ ] Every transition in the GDD table is implemented; any transition not in the table is refused with a warning and leaves state unchanged
- [ ] `start_session(npc_id)` follows `IDLE → EVALUATING → NARRATING`, or `IDLE → NARRATING` (interstitial), or returns silently to `IDLE` when locked with nothing to show
- [ ] `select_choice(index)` indexes the **available** (filtered) list; an out-of-range index is ignored with a warning
- [ ] During `APPLYING_EFFECT`, `select_choice` and `advance_beat` produce no state transition (AC 59, logic side)
- [ ] Choosing a choice applies atomically: composed trust delta, then flags, then world-event effects, then the next beat loads (Rule 2.5)
- [ ] A session whose final beat has no choices and no next beat exits normally and writes a session result (AC 8)
- [ ] A choice with `end_session: true` exits and writes the result (AC 9)
- [ ] Session changes are committed to `DialogueMemory` at `EXITING` only; a session abandoned mid-way leaves trust and flags unchanged (AC 5, 6)
- [ ] Signals fire with the ADR signatures: `session_started`, `beat_changed`, `choice_resolved`, `session_completed(npc_id, session_id, result)` and `trust_changed(npc_id, old, new)` — the last emitted at commit, before `session_completed`, and only when trust actually changed
- [ ] `get_current_beat()` and `get_portrait_state()` return the current beat / state without side effects

---

## Implementation Notes

- File: `src/dialogue/dialogue_manager.gd` (Autoload, `extends Node`, no `class_name` — Autoload names conflict). State as an enum with a single `_transition(to)` choke point that validates against an allowed-transitions table.
- Work on a session-local working copy of the NPC's `NpcState` (`duplicate_deep()`); gating (Story 003) and portrait (Story 004) read the working copy; commit to `DialogueMemory` at `EXITING`. This satisfies GDD Rule 1.6 and AC 5/6 even if some other system saves mid-session.
- `choice_resolved(choice, was_locked)`: locked choices are not selectable under the Approved GDD, so `was_locked` is always `false`; keep the ADR signature for compatibility.
- Reputation (ADR-0010) is wired by `GameCoordinator`, not here: it listens to `trust_changed` (mark dirty) and `session_completed` (recompute). Keep the order `trust_changed` → `session_completed`.
- Do not request saves from this class — the save trigger on `session_completed` is wired in `GameCoordinator` (Story 009).
- Compose `world_state` keys for effects and conditions as dot-notation `String`s; `SceneActManager` takes a single key.
- NPC lookups use the group-based deferred pattern; never a direct node path.

---

## Out of Scope

- Story 007: S3 resolution internals
- Story 008: authoring-error recovery
- Story 009: serializer registration and GameCoordinator wiring
- Presentation: dialogue screen, input mapping (mouse / keyboard / gamepad), SFX, music ducking (AC 47–64, 71–95)

---

## QA Test Cases

- **AC-1 (autoload)**: `project.godot` lists `DialogueManager` fourth, after `ArtworkCatalog`.
- **AC-2 (transition table)**: Table-driven test over all state pairs: allowed pairs move, all others leave state unchanged.
- **AC-3 (start paths)**: unlocked session → NARRATING via EVALUATING; interstitial → NARRATING; locked and nothing to show → IDLE.
- **AC-4 (select)**: 3 available choices → index 3 ignored; index 1 selects the second *available* choice even if an earlier one was filtered.
- **AC-5 (input lock)**: Given APPLYING_EFFECT → When `select_choice` / `advance_beat` → Then no change.
- **AC-6 (atomic effects)**: trust 55, choice (+8, flag X) → next beat sees trust 63 and flag X; both visible before `beat_changed`.
- **AC-7 (exits)**: final narration beat → EXITING with result; `end_session: true` → EXITING with result.
- **AC-8 (abandon)**: Given 2 choices applied then the manager is discarded without exit → Then `DialogueMemory` trust / flags equal pre-session values.
- **AC-9 (signals)**: trust 55→63 emits `trust_changed("marco_ruiz", 55, 63)` once, before `session_completed`; trust unchanged emits none.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/dialogue_manager_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Stories 001, 002, 003, 004, 005
- Unlocks: Stories 007, 008, 009
