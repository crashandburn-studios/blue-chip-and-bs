# Epic: Dialogue System

> **Layer**: Core
> **GDD**: `design/gdd/dialogue-system.md`
> **Architecture Module**: `DialogueManager` (Autoload #4)
> **Status**: Ready
> **Stories**: 10 stories — see table below

## Overview

Implements the Dialogue System — the game's primary mechanic. `DialogueManager` runs a custom, JSON-driven conversation engine as an 8-state machine (`IDLE → EVALUATING → NARRATING → AWAITING_CHOICE → APPLYING_EFFECT → TRANSITIONING → RESOLVING_S3 → EXITING`). It owns `DialogueMemory`, the persistent record of every NPC's trust, flags, session results and the world_state writes a conversation causes. Choices are gated by a two-class lock model — flag-keyed Path-Exclusive Locks and trust-keyed Threshold Locks (gated on `trust_stored`) — and a choice whose lock is unmet is simply not rendered. Trust is the mechanism behind most downstream reactions: the Reputation System (revised 2026-10-22) reads `DialogueMemory.get_trust` and the `trust_changed` signal, and Show Outcome reads trust and world_state flags, so this epic's read/signal surface is a hard dependency for both.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0001: Dialogue System Implementation | Custom GDScript + JSON content (no third-party plugin); `DialogueManager` Autoload with the 8-state machine; `LockCondition.evaluate()` returns a typed `LockResult` and gates on `trust_stored`; `npc_consistency` noise computed once per session and cached | HIGH |
| ADR-0002: Save/Load System | `"dialogue_memory"` serializer registered in `_ready()`; `clamp_rotation_indices()` participates in the EC-SAVE-10 post-load sequence | MEDIUM |
| ADR-0003: Scene/Act System | All world_state reads/writes go through the `SceneActManager` public API (flag-key composition rules apply) | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-DLG-001 | `DialogueSession` resource type — authored content, not hardcoded arrays | ADR-0001 ✅ |
| TR-DLG-002 | `DialogueMemory` persistent Dictionary (NPC state, flags, world_state, session results) | ADR-0001 ✅ |
| TR-DLG-003 | PEL and TL choices are both not rendered while unmet (no `lock_reason`); gating uses `trust_stored` | ADR-0001 ✅ |
| TR-DLG-004 | 8-state `DialogueManager` state machine | ADR-0001 ✅ |
| TR-DLG-005 | `npc_consistency` noise computed at session entry and cached for the session | ADR-0001 ✅ |
| TR-DLG-006 | Lock condition types: `flag_required`, `flag_forbidden`, `stat_threshold`, `composite` | ADR-0001 ✅ |
| TR-DLG-007 | Signals on session end for downstream systems (Reputation, Show Outcome) | ADR-0001 ✅ |

All 7 requirements are covered by an Accepted ADR. No untraced requirements.

## Implementation Notes

- `DialogueManager` must never hold references to scene-tree nodes — all active-scene communication goes through signals and method parameters (control manifest, Foundation/Core rules).
- Use `JSON.parse_string()` and null-check the result; never the two-step `JSON.new()` + `parse()` pattern.
- If `DialogueMemory` stores nested Resource subclasses, copy with `duplicate_deep()` (4.5+) — plain `duplicate()` shares references and silently corrupts NPC state.
- Condition objects use the three-field shape `type` / `op` / `value`; supported ops are `gte`, `lte`, `gt`, `lt`, `eq`, `neq`. The evaluator receives `trust_effective`, never raw `trust_stored`.
- Input must be disabled during `APPLYING_EFFECT`; every state transition is explicit and guarded.
- Signals consumed by other systems: `session_started`, `session_completed`, `beat_changed`, `choice_resolved`, `trust_changed`. Reputation (ADR-0010) depends on `trust_changed` and `get_trust`; keep their signatures stable.
- Autoload order is fixed (SaveSystem → SceneActManager → ArtworkCatalog → **DialogueManager** → LocationManager → …). `NpcSystem` is a scene node and is not available in Autoload `_ready()`.
- The dialogue *screen* (choice buttons, lock-class rendering) belongs to the Presentation-layer UI epic (ADR-0009); this epic delivers the logic and data, not the screen.

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | DialogueMemory, NpcState and trust API | Logic | Ready | ADR-0001 |
| 002 | Session content model and JSON loader | Logic | Ready | ADR-0001 |
| 003 | LockCondition evaluator and choice filtering | Logic | Ready | ADR-0001 |
| 004 | trust_effective noise and portrait state | Logic | Ready | ADR-0001 |
| 005 | Session unlock, interstitials and openers | Logic | Ready | ADR-0001 |
| 006 | DialogueManager Autoload — state machine and session flow | Logic | Ready | ADR-0001 |
| 007 | S3 resolution sessions | Logic | Ready | ADR-0001 |
| 008 | Authoring-error handling | Logic | Ready | ADR-0001 |
| 009 | dialogue_memory serializer, rotation clamp, GameCoordinator wiring | Integration | Ready | ADR-0001, ADR-0002 |
| 010 | Placeholder seed session content for Marco | Config/Data | Ready | ADR-0001 |

**Not covered here (Presentation layer):** GDD ACs 47–64 (panel layout, input handling), 71–75 (portrait cross-fade, choice rendering), 76–95 (audio) belong to the future Dialogue Screen epic (ADR-0009).

## Amendments (decision 2026-10-22: GDD wins over ADR-0001)

**Resolved 2026-10-22** — ADR-0001 (Amendment History), `TR-DLG-003` / `TR-DLG-006` in `tr-registry.yaml`, the control manifest and this epic's Overview now agree with the Approved GDD:
- TL choices are invisible (no greyed button, no `lock_reason`); PEL and TL are rendered identically.
- Gating uses `trust_stored`; `trust_effective` is portrait-only.
- `DialogueMemory` does not own `world_state`; world flags use the `SceneActManager` single-key API.

**Still open (GDD text, not ADRs):**
- GDD 7.1 still describes the two-argument `has_flag(event, entity)`; the implemented API takes one dot-notation key.
- Rotation indices are per band (NPC/Character GDD) vs. one `interstitial_rotation_index` in GDD Formula 6.
- Release behaviour for beats with 5+ choices is unspecified (Story 008 assumes "show first 4, log").
- Folder convention: ADR-0001 keeps dialogue code in `src/dialogue/` (Foundation code is in `src/core/`); confirmed as intentional per the ADR.

## Prerequisites

- Foundation epics `npc-character-system`, `scene-act-system` and `save-load-system` (Sprint 1 stories done). The remaining Foundation Story-002s (scene-act transition handshake, npc departure/serializer, artwork state/serializer) are not blockers for session logic, but the `"dialogue_memory"` serializer should be written against the SaveSystem pattern from F1-S04.
- Content: at least one authored session JSON for the seed NPC (`marco_ruiz`) to exercise the state machine end to end.

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- All acceptance criteria from `design/gdd/dialogue-system.md` are verified
- All Logic and Integration stories have passing test files in `tests/`
- The 8-state machine has transition tests covering every guarded edge
- The dialogue-memory serializer round-trips (save → load → save) without data loss
- All Visual/Feel and UI stories have evidence docs with sign-off in `production/qa/evidence/`

## Next Step

Run `/create-stories dialogue-system` to break this epic into implementable stories.
