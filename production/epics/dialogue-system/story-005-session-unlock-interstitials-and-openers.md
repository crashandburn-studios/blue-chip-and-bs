# Story 005: Session Unlock, Interstitial Rotation and Opener Selection

> **Epic**: Dialogue System
> **Status**: Ready
> **Layer**: Core
> **Type**: Logic
> **Estimate**: ~4 hours
> **Manifest Version**: 2026-10-22
> **Last Updated**: —

## Context

**GDD**: `design/gdd/dialogue-system.md` (Rules 1.5, 5, 6; ACs 1–4, 31–37)
**Requirement**: `TR-DLG-002`
*(Requirement text lives in `docs/architecture/tr-registry.yaml` — read fresh at review time)*

**ADR Governing Implementation**: ADR-0001: Dialogue System Implementation
**ADR Decision Summary**: Sessions are sequential, played once, authored as JSON; the dialogue state lives in `DialogueMemory`. Interstitial lines and trust bands come from the NPC/Character catalog.

**Engine**: Godot 4.7 | **Risk**: HIGH (ADR-0001)
**Engine Notes**: `NpcSystem` is a scene node, not an Autoload — look it up by group after `await get_tree().process_frame` (NPC GDD Rule 7.6), never in an Autoload `_ready()` directly. Use `contact_priority`-style `get(key, null)` handling for optional fields.

**Control Manifest Rules (Core layer)**:
- Required: deferred connection to `NpcSystem` signals (`await get_tree().process_frame` before the group lookup)
- Required: world flags read through the `SceneActManager` API only
- Forbidden: `DialogueManager` holding node references into the active scene

---

## Acceptance Criteria

*From GDD `design/gdd/dialogue-system.md`, scoped to this story:*

- [ ] Starting dialogue with an NPC whose current session has not been played begins that session at its opener (AC 1)
- [ ] With the current session complete and the next one locked, the next `interstitial_lines` entry is returned and no session starts; the rotation index increments and wraps to 0 after the last entry (AC 2)
- [ ] Band selection uses `trust_stored`: ≤ 30 → `low` (if authored, else `neutral`), 31–59 → `neutral`, ≥ 60 → `warm` (if authored, else `neutral`) (Rule 1.5)
- [ ] Session N+1 cannot start until Session N reached normal completion — with N incomplete, N is presented again (AC 3)
- [ ] Prerequisite flags (own flags, another NPC's flags, world events) must all be true; unlock is evaluated at initiation (pull model, Rule 5.3)
- [ ] The prior session's result record (id, outcome, trust at exit, flags set) is available to the next opener evaluation (AC 4)
- [ ] Opener selection returns the first block whose AND-joined conditions are all true; no match → the default (no-condition) opener (AC 34, 35)
- [ ] A net-positive prior session (trust above baseline at exit) selects the net-positive opener; net-negative / unresolved selects the net-negative opener (AC 31, 32)
- [ ] `prior_trust_gte` / `prior_trust_lte` use trust recorded at prior session exit, not live `trust_stored` or `trust_effective` (AC 37)
- [ ] The opener is returned flagged non-skippable (AC 36 — enforcement is Presentation)
- [ ] On `character_definition_reloaded(npc_id)` the rotation indices for that NPC reset to 0 before the next interstitial is served
- [ ] A content lint fails if any authored opener is the prohibited "You came back." or a functional equivalent (AC 33)

---

## Implementation Notes

- Logic lives in `src/dialogue/session_selector.gd` (`RefCounted`, dependencies injected: memory, session catalog, character lookup, flag reader). `DialogueManager` (Story 006) calls it.
- Supported opener condition types: `prior_trust_gte`, `prior_trust_lte`, `prior_flag_set`, `prior_outcome`, `world_state_flag`. `world_state_flag` can read the `reputation.tier.*` flags for standing-aware openers (Reputation GDD).
- Rotation indices: the NPC/Character GDD makes them **per band**; GDD Formula 6 lists a single `interstitial_rotation_index`. Implement per-band indices (GDD Rule 1.5 and the Formula 6 schema were updated to per-band on 2026-10-22). Persisted by Story 009.
- The "You came back." lint (AC 33) is a content test over `assets/data/dialogue/**`; it exercises Story 010's fixtures.

---

## Out of Scope

- Story 006: running the session once selected
- Story 009: persisting rotation indices; `clamp_rotation_indices()`
- NPC availability windows (NpcSystem) and location presence (Location epic)

---

## QA Test Cases

- **AC-1 (fresh NPC)**: no results → session 1, opener evaluated.
- **AC-2 (interstitial)**: Given 3 entries → When 4 requests → Then entries 0,1,2,0. Edge: `low` band absent at trust 20 → falls back to `neutral`.
- **AC-3 (sequencing)**: Given session 1 incomplete → Then session 1 again, never session 2.
- **AC-4 (prerequisites)**: Given prerequisite flag from another NPC unset → Then locked → interstitial; set → session starts.
- **AC-5 (opener order)**: Given two matching openers → Then the earlier one wins; none match → default.
- **AC-6 (prior trust)**: Given exit trust 55, live trust 30, condition `prior_trust_gte: 50` → matches.
- **AC-7 (reload reset)**: Given indices at 2 → When `character_definition_reloaded` fires → Then 0.
- **AC-8 (lint)**: A fixture opener "You came back." fails the lint.

---

## Test Evidence

**Story Type**: Logic
**Required evidence**: `tests/unit/dialogue/session_selector_test.gd` — must exist and pass

**Status**: [ ] Not yet created

---

## Dependencies

- Depends on: Story 001 (memory), Story 002 (session model)
- Unlocks: Story 006, Story 009
