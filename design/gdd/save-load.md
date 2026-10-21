# Save / Load System

> **Status**: In Review
> **Author**: Gregor Rosenauer + Claude Code agents
> **Last Updated**: 2026-05-24 (revised post /design-review — second revision, 6 blockers resolved)
> **Implements Pillar**: Pillar 4 (Flow Over Friction)

## Overview

The Save / Load System is the persistence layer for *Blue Chip and Bullsh\*t*. It maintains a single auto-managed save file that captures the complete game state at every natural checkpoint — the end of each NPC session and each location transition — so the player can quit at any moment without losing progress. Internally, the system uses a registration-based serializer pattern: each game system registers a serialize/deserialize callable pair at startup, and the `SaveSystem` Autoload calls them without knowing about any specific system's schema. The save file is JSON (`user://save/game.json`), human-readable and diff-friendly; writes use an atomic `.tmp` → rename swap to prevent corruption on crash or force-quit. From the player's perspective, the system is invisible: there is no save menu, no save confirmation, no loading screen for normal play. The game simply picks up exactly where it was left. This is a direct expression of Pillar 4 (Flow Over Friction) — saving must never be a source of friction, anxiety, or loss. The technical contract is defined in ADR-0002 (`docs/architecture/adr-0002-save-load-system.md`); this GDD defines what is saved, when, and the behavioral rules that govern edge cases.

## Player Fantasy

You close the game at 2 AM because the deal with Marco needs to breathe overnight. When you come back — Tuesday, next weekend, three weeks later — the loft is exactly as you left it. The Basquiat is still over the couch. Marco still owes you a favor. Eleanor still hasn't forgiven you for the Schnabel thing. The game doesn't ask you to remember; it remembers for you. Your world persists because it's yours, and a world that's yours doesn't evaporate when you look away. The fantasy is **permanence without ceremony** — no save icon, no "Are you sure?", just the quiet certainty that the life you're building is real enough to come back to.

Real galleries don't reload. Real artists don't forget you stiffed them. In 1980s New York, every conversation leaves a residue — every favor, every burn, every late-night promise made in a SoHo loft sticks to you whether you want it to or not. *Blue Chip and Bullsh\*t* treats your time the same way. There is no "load last save" because there is no last save — there's only the life you've been living, and the next thing that happens in it. This is a feature, not a constraint. Choices are permanent because they're *yours*, and a game that lets you undo your choices is a game that doesn't really believe they matter.

## Detailed Design

### Core Rules

1. **Auto-save only.** There is no manual save, no save menu, and no explicit player-facing save action. The game saves automatically at defined checkpoints. The player never thinks about saving.

2. **Single save slot.** One continuous playthrough per installation. There is no save-slot selection, no cloud slot list, and no "load game" menu during play.

3. **No mid-session saves.** Saves occur only at defined trigger points: NPC dialogue session completion, location transitions, show completion, loft arrangement changes, and new game initialization. The game state inside an active dialogue session is never written to disk. If the player quits mid-session, the session state is discarded on load; the session replays from its opener (see EC-SAVE-13 for the re-entry experience). No partial session state leaks (aligned with Dialogue System Rule 1.6).

4. **Saves happen before scene changes.** When a location transition is triggered, the save must complete before `SceneTree.change_scene_to_file()` executes. The ordering is: `scene_transition_requested` fires → save completes → `save_completed` emits → scene changes. Systems must not initiate a scene change without going through this chain.

5. **Registration contract.** Every game system with persistent runtime state must register a serialize/deserialize callable pair with `SaveSystem` at startup. `SaveSystem` is agnostic of all system schemas; it calls each registered pair on save and load. Systems that forget to register will have their state silently lost. This is an author error, not a runtime error — it will surface as missing state during playtesting. (Registration interface: `SaveSystem.register_serializer(key: String, serialize_fn: Callable, deserialize_fn: Callable)`. Duplicate keys trigger an assert in debug builds.)

6. **Atomic write.** Writes go to `game.json.tmp` first. On successful write, the file is renamed to `game.json`. If the process is killed mid-write, `game.json` is not corrupted. On next launch, if `.tmp` exists and `game.json` is absent or older, the rename is retried automatically before loading. From the player's perspective: a write interrupted by a crash is recovered silently on next launch.

7. **Initial save on new game.** When the player starts a new game, an initial save fires immediately after all systems have initialized and registered their serializers — before the first player input. This ensures that even a crash in the opening scene doesn't lose the new-game state.

---

### Save Triggers

| Trigger | Signal | Notes |
|---|---|---|
| NPC session completed | `DialogueManager.session_completed` | Fires after all flags and trust deltas are committed to `DialogueMemory`. Save captures post-session state. **Suppressed** while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state — show-night dialogue sessions defer their save to the `act_show_completed` trigger instead. |
| Location transition | `SceneActManager.scene_transition_requested` | Save fires before scene changes. Blocking on `save_completed` before `change_scene_to_file()`. |
| Show resolution completed | `ShowOutcomeManager.act_show_completed` | Fires after all show flags, trust deltas, artwork ownership transitions, and `show.interested.*` entries are committed. This is the most data-dense save trigger in the game — show outcome state is only safe after it fires. Save fires immediately; act transition UI begins only after `save_completed` emits. |
| New game initialized | `GameCoordinator.game_initialized(is_new_game: bool)` | **New-game path only.** Signal carries an `is_new_game: bool` parameter. `GameCoordinator` connects `save_game()` conditionally: `game_initialized.connect(func(is_new_game: bool): if is_new_game: save_game())`. One-time write immediately after all systems initialize and register serializers — before first player input. On the load path, `game_initialized` fires with `is_new_game = false`; `save_game()` is not called. |
| Loft arrangement changed | `WallArrangementManager.arrangement_changed` | Fires when any artwork is placed, moved, or removed from a wall slot. Suppressed while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state (loft rearrangement during an active show is blocked by show flow). Resolves the Pillar 2 / Pillar 4 collision: wall placement is no longer lost between other save triggers. |

Act transitions are covered by the combination of `act_show_completed` (show outcome save) and `scene_transition_requested` (pre-scene-change save). No separate act-transition trigger is needed.

Saves do not fire mid-dialogue or during the show setup phase.

---

### Save Scope — What Is Persisted

Each row names the owning system, the serializer key, and what runtime state is captured. Authored data (character definitions, artwork catalog, session scripts) is never included — it is re-read from disk on load.

| Owning System | Key | Runtime State Saved |
|---|---|---|
| Dialogue System | `dialogue_memory` | Per-NPC: `trust_stored`, `flags`, `session_results`. Global: `world_state` (all `set_flag` entries). |
| Scene / Act System | `scene_act` | `current_act`, per-scene `bark_rotation` cursors (per-band position). |
| Location / Navigation System | `navigation` | `current_location_id` — which location the player was in at save time. |
| Artwork / Loft System | `artwork_state` | Per `ArtworkItem` instance: `ownership_state`, `wall_slot_id`, `hung_in_act`, `curse_revealed`, `curse_triggered`, `market_value`, `price_paid`. (Wall arrangement is implicit in `wall_slot_id` per artwork.) |
| NPC / Character System | `npc_state` | Per NPC: `is_permanently_departed` and any other runtime fields that diverge from the authored `CharacterDefinition`. Authored fields (trust_baseline, etc.) are not saved — they are read from the character definition file on load. |
| Economy System | `economy` | **Pending Economy GDD.** Reserved key. When the Economy GDD is authored and approved, the Economy System registers this key with cash balance, debt, and any other runtime financial state. |
| Show Outcome System | `show_interest_state` | Per interest flag key `"{npc_id}.{artwork_id}"`: `{ "created_act": int }`. Written when Show Outcome System sets a `show.interested.*` flag — the bool value goes to `world_state` via `set_flag`; the creation-act metadata goes here. Used by post-load expiry cleanup only. (See Show Flags note below for the dual-write contract.) |

**What is NOT saved:**
- Authored `CharacterDefinition` resources (re-read from `assets/data/characters/` on load)
- Authored artwork catalog entries (re-read from `assets/data/artworks/`)
- Authored session scripts (re-read from `assets/data/sessions/`)
- Authored `ActDefinition` resources
- `trust_effective` — session-ephemeral, re-computed at session entry (Dialogue System Rule)
- Show result tier context strings (narration-only, not state)

**Show flags:** Most show-related world state (`show.attended.[npc_id]`, `show.left_hostile.[npc_id]`, `show.outcome_quality.[show_type]`, `show.completed.[show_type]`, etc.) is written to `world_state` via `set_flag` and captured by the `dialogue_memory` serializer. **Exception: `show.interested.*` flags** use a dual-write contract: (1) the bool flag is set in `world_state` via `set_flag` (for `check_flag()` lookups by the Dialogue System), AND (2) a companion entry `{ "created_act": current_act }` is written to `show_interest_state` at the same time (for post-load expiry cleanup). The Show Outcome System owns both writes and must keep them in sync. Post-load cleanup (EC-SAVE-10 steps 1 and 4) clears both entries when a flag expires or the artwork is sold.

**Post-show interest flag cleanup:** Interest flags set by the Show Outcome System expire at the end of act N+1. On every game load, `SceneActManager` checks all `show.interested.*` flags in `world_state` against the loaded `current_act` and clears any that have expired. This cleanup runs before `LOADING → IDLE` completes.

---

### New Game and Save Recovery

**Starting a new game (save exists):**
If `SaveSystem.has_save()` returns true, starting a new game presents a single confirmation modal: *"Starting a new game will erase your current playthrough. There is no way back."* Two buttons: "Start New Game" (destructive — calls `SaveSystem.delete_save()` then initializes fresh state) and "Return to Menu." No second confirmation, no countdown, no checkbox. One clear acknowledgement and one deliberate action.

**Modal UX requirements:** "Return to Menu" must have default keyboard focus when the modal opens. `ESC` maps to "Return to Menu." Clicking outside the modal boundary is equivalent to "Return to Menu." The destructive button ("Start New Game") must be visually de-emphasized in the UI System implementation (secondary weight, right-aligned, or otherwise subordinate). Final modal copy must be authored in the game's voice by the Narrative Director — "Starting a new game will erase your current playthrough. There is no way back." is a working placeholder only.

If `SaveSystem.has_save()` returns false (first launch, or save was already deleted), the confirmation is skipped. The game starts directly.

**Load failure — version mismatch:**
If the save file's `version` field does not match `SAVE_VERSION`, a migration is attempted. If a migration path exists, the file is migrated and load continues normally. If no migration path exists for that version delta, fall through to the corrupt-file path below. The player does not see a message for a successful migration.

**Load failure — corrupt save:**
If the save file cannot be parsed (invalid JSON, missing required keys, truncated data), the file is renamed to `game.json.corrupt` (preserving it for diagnostics) and the game presents a message: *"Your save file couldn't be loaded. Your previous save has been kept in your game folder — check there if you'd like to try to recover it."* Two buttons: "Start New Game" (triggers confirmation flow as above, since no valid save exists) and "Return to Main Menu." The game does not silently discard player progress without acknowledgement.

**Corrupt save modal UX requirements:** "Return to Main Menu" must have default keyboard focus when the modal opens. `ESC` maps to "Return to Main Menu." Clicking outside the modal boundary is equivalent to "Return to Main Menu." The "Start New Game" button must be visually de-emphasized. Final copy assigned to Narrative Director.

**Load failure — missing save on launch:**
`has_save()` returns false. No `load_game()` is called, no error is shown. This is the expected state for a first launch. The game proceeds directly to a new game start.

**Failed write during play:**
If `save_failed` fires during normal play, a non-blocking HUD notification appears briefly (3–5 seconds, auto-dismisses). The game continues without interruption — no modal, no forced acknowledgement. If 3 or more consecutive save attempts fail, the notification escalates to a more prominent but still non-blocking message suggesting the player check available disk space. The failure escalation threshold is a tuning knob (see Tuning Knobs). On the next successful save, the notification state resets.

---

### SaveSystem API Contract

The `SaveSystem` Autoload exposes the following public interface. All implementation details are in ADR-0002; this table defines the behavioral contract this GDD's rules depend on.

| Method / Signal | Signature | Behavior |
|---|---|---|
| `save_game()` | `() -> bool` | Writes save file. Returns `true` on success, `false` on failure. Emits `save_completed` on success, `save_failed(reason)` on failure. |
| `load_game()` | `() -> bool` | Reads and deserializes save file. Returns `true` on success. Emits `load_completed` on success, `load_failed(reason)` on failure. |
| `has_save()` | `() -> bool` | Returns `true` if `user://save/game.json` exists. Returns `false` on first launch or after `delete_save()`. Does NOT check `.tmp` file. |
| `delete_save()` | `() -> void` | Deletes `game.json`. Used by new-game wipe flow. |
| `register_serializer()` | `(key: String, serialize_fn: Callable, deserialize_fn: Callable) -> void` | Registers a system's serialize/deserialize pair. Asserts on duplicate `key` in debug builds. |
| `save_completed` | signal `()` | Emitted after a successful write and rename. |
| `load_completed` | signal `()` | Emitted after all deserializers run successfully. `GameCoordinator` connects to this signal to orchestrate post-load cleanup (EC-SAVE-10). `SaveSystem` is not involved in cleanup — it emits and stops. |
| `save_failed` | signal `(reason: String)` | Emitted when `save_game()` fails (open error, write error, rename error). |
| `load_failed` | signal `(reason: String)` | Emitted when `load_game()` fails (missing file is NOT a failure — use `has_save()` to check first). |

### Interactions with Other Systems

| System | Direction | Interface |
|---|---|---|
| Dialogue System | Downstream consumer | Calls `register_serializer("dialogue_memory", ...)` at `_ready()`. `SaveSystem` calls the serialize callable on each save trigger and the deserialize callable on load. |
| Scene / Act System | Downstream consumer | Calls `register_serializer("scene_act", ...)`. Also emits `scene_transition_requested` — a save trigger. Save must complete before scene change; `GameCoordinator` enforces ordering. |
| Location / Navigation System | Downstream consumer | Calls `register_serializer("navigation", ...)`. |
| Artwork / Loft System | Downstream consumer | Calls `register_serializer("artwork_state", ...)`. |
| NPC / Character System | Downstream consumer | Calls `register_serializer("npc_state", ...)`. `is_permanently_departed` and other runtime-divergent fields persisted per `npc_id`. Authored `CharacterDefinition` fields are not saved. |
| Reputation System | Downstream consumer | Calls `register_serializer("reputation", ...)` at `_ready()`. Persists `history`, `last_tier` and `checkpoint_score` only. The score is **not** saved — it is derived from NPC trust and recomputed after load (EC-SAVE-10 step 5). *(Added 2026-10-22 — see `reputation-system.md`.)* |
| Economy System | Downstream consumer (pending) | Will call `register_serializer("economy", ...)` when designed. `economy` key is reserved. |
| GameCoordinator | Orchestrator | Connects `DialogueManager.session_completed`, `SceneActManager.scene_transition_requested`, `ShowOutcomeManager.act_show_completed`, and `WallArrangementManager.arrangement_changed` to `SaveSystem.save_game()`. Connects `game_initialized(is_new_game: bool)` — calls `save_game()` only when `is_new_game == true`. Enforces ordering: `scene_transition_requested` → `save_game()` → on `save_completed` → `change_scene_to_file()`. Connects to `load_completed` to orchestrate EC-SAVE-10 cleanup: calls `SceneActManager.cleanup_expired_show_flags()`, `WallArrangementManager.validate_slot_ids()`, `DialogueManager.clamp_rotation_indices()`, `WallArrangementManager.clear_sold_artwork_flags()`, then `ReputationSystem.recompute(&"load")` in that order before transitioning systems to `IDLE`. |

**Autoload ordering requirement:** `SaveSystem` must be initialized before any system that calls `register_serializer()`. In Godot's autoload order, `SaveSystem` must appear above `DialogueManager`, `SceneActManager`, `NpcSystem`, `LocationNavigationSystem`, `ArtworkStateManager`, and `ShowOutcomeManager`. This is an implementation constraint, not a runtime check — incorrect ordering fails silently (systems register against an uninitialized SaveSystem). The ordering must be documented in the project's autoload configuration and verified at setup.

## Formulas

### F-1: Save Version Gate

The version gate formula determines how to handle a save file whose version number does not match the current game binary.

```
load_action = version_gate(file_version, SAVE_VERSION)
```

**Variables:**

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| File version | `file_version` | float (JSON) | ≥ 0.0 | `version` field read from `game.json`. GDScript note: `JSON.parse_string()` returns all numbers as `float` — `typeof(1.0) == TYPE_INT` is always false. Use `floor(file_version) != file_version` to detect non-integer values. |
| Binary version | `SAVE_VERSION` | int const | ≥ 1 | Hardcoded in `save_system.gd`; current value: 1 |

**Decision table:**

| Condition | `load_action` |
|---|---|
| `floor(file_version) != file_version` OR `file_version < 0` | `REJECT` — invalid format; treat as corrupt save (pre-gate validation) |
| `file_version == SAVE_VERSION` | `ACCEPT` — load normally |
| `file_version < SAVE_VERSION` AND migration path exists | `MIGRATE` — run migration, then load |
| `file_version < SAVE_VERSION` AND no migration path | `REJECT` — treat as corrupt save (see New Game and Save Recovery) |
| `file_version > SAVE_VERSION` | `REJECT` — save is from a future binary; cannot safely load |

**Output:** One of `ACCEPT`, `MIGRATE`, `REJECT`. `REJECT` triggers the corrupt-save recovery flow. `MIGRATE` is transparent to the player if successful. `ACCEPT` emits `load_completed`.

**Example:** `file_version = 1`, `SAVE_VERSION = 1` → `ACCEPT`. `file_version = 0`, `SAVE_VERSION = 1`, migration path for v0→v1 exists → `MIGRATE`.

---

### F-2: Save Failure Escalation

The escalation formula determines the notification level shown to the player when the auto-save system fails to write.

```
notification_level = escalate(consecutive_failure_count, SAVE_FAILURE_ESCALATION_THRESHOLD)
```

**Variables:**

| Variable | Symbol | Type | Range | Description |
|---|---|---|---|---|
| Consecutive failures | `consecutive_failure_count` | int | 0–N | Increments on each `save_failed` signal; resets to 0 on `save_completed` |
| Escalation threshold | `SAVE_FAILURE_ESCALATION_THRESHOLD` | int tuning knob | 2–5 | Number of consecutive failures before escalating to prominent notice; default: 3 |

**Decision table:**

| Condition | `notification_level` |
|---|---|
| `consecutive_failure_count == 0` | `NONE` — no notification shown |
| `0 < consecutive_failure_count < SAVE_FAILURE_ESCALATION_THRESHOLD` | `SUBTLE` — brief auto-dismissing edge notice (3–5 sec) |
| `consecutive_failure_count >= SAVE_FAILURE_ESCALATION_THRESHOLD` | `PROMINENT` — persistent notice; dismissed by any player input after a 3-second minimum display time, or auto-dismissed on next `save_completed`; suggests checking disk space |

**Output range:** One of `NONE`, `SUBTLE`, `PROMINENT`. All levels are non-blocking — the game continues regardless.

**Example:** 2 consecutive failed writes, `SAVE_FAILURE_ESCALATION_THRESHOLD = 3` → `SUBTLE`. On the third failure → `PROMINENT`. Next successful write resets counter to 0 → `NONE`.

## Edge Cases

The following edge cases are specified in resolution order. **P0** items are data-integrity blockers. **P1** items are ordering/contract requirements. **P2** items are defensive boundary and validation rules. **By-design** items are volatile-state situations that are intentional and documented.

---

**EC-SAVE-01 — Scene transition during show resolution:**
If `scene_transition_requested` fires while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state (triggered by a navigation action or authored beat), the scene transition is queued and suppressed until `act_show_completed()` fires and show state reaches `COMPLETED`. Navigation during an active show is never processed immediately. This mirrors the Scene/Act `ADVANCING` queuing pattern.

**EC-SAVE-02 — Save ordering vs. act boundary listeners:**
When `scene_transition_requested` fires on an act boundary: all `act_boundary_entered` listeners execute synchronously first (NPC state is updated to act N+1), then `save_game()` fires (capturing post-boundary NPC state), then `save_completed` emits, then `change_scene_to_file()` executes. The save always captures post-boundary state, not pre-boundary state. This must be enforced by `GameCoordinator`'s signal connection ordering.

**EC-SAVE-03 — `.tmp` file itself corrupt after crash recovery:**
On startup: if `game.json.tmp` exists and `game.json` is absent or older, the rename is attempted first. After renaming: if the recovered file fails to parse (truncated mid-write), apply the corrupt-save path — rename the file to `game.json.corrupt.{timestamp}` to distinguish it from a primary-save `.corrupt` file. Offer fresh start. If both `game.json.corrupt` and `game.json.corrupt.{timestamp}` exist, preserve both with distinct names — never overwrite a prior corrupt backup.

**EC-SAVE-04 — `wall_slot_id` references a nonexistent slot (content patch):**
On Loft/Wall restore: for each artwork with a non-empty `wall_slot_id`, verify the slot ID exists in the currently registered `PlacementSlot` set. If the slot no longer exists: set `ownership_state = OWNED_STORAGE`, clear `wall_slot_id = &""`, log a warning. Artwork is preserved; only placement is lost. Not a corrupt-save condition.

**EC-SAVE-05 — `bark_rotation` cursor out of range after content patch:**
On Scene/Act restore: for each `(scene_id, band, cursor)` entry in saved `bark_rotation`, clamp the cursor to `[0, current_authored_array.size() - 1]`. If the array is now empty, set cursor to 0. Clamp is applied silently.

**EC-SAVE-06 — `current_act` out of valid range:**
If the deserialized `current_act` value is outside `[1, 5]`: treat the save as corrupt (same path as parse failure). A structurally valid save with a semantically invalid act number cannot be migrated — it indicates either a migration error or data corruption. Log the out-of-range value in the error message.

**EC-SAVE-07 — `consecutive_failure_count` is session-memory only:**
`consecutive_failure_count` (Formula F-2) is held in memory for the current session. It is never written to the save file. On any new session launch, the counter starts at 0. Rationale: a one-off disk error during a prior session should not persist as a PROMINENT alert in future sessions; a systematic failure will re-escalate within the same session.

**EC-SAVE-08 — `npc_id` in `DialogueMemory` references a removed character:**
On `dialogue_memory` restore: for each `npc_id` key, verify the NPC exists in the current catalog. If not found (character removed by content patch): log a warning, discard the orphaned entry. Orphaned entries are not corrupt-save conditions — they are forward-compatibility losses from content changes. The remaining save state is valid and load continues.

**EC-SAVE-09 — `npc_state` deserialization ordering:**
`CharacterDefinition` resources are loaded from authored JSON files at startup (authored defaults, e.g. `is_permanently_departed = false`). The `npc_state` serializer deserializer runs *after* all `CharacterDefinition` resources are loaded. Saved runtime fields (`is_permanently_departed` and any other runtime-divergent fields) are applied as overrides onto the loaded `CharacterDefinition` objects. Save state is authoritative over authored defaults for all runtime-divergent fields. If a content patch changes an authored default *after* a save was made, the saved value takes precedence.

**EC-SAVE-10 — Post-load cleanup ordering:**
After `SaveSystem.load_completed` emits, `GameCoordinator` orchestrates a cleanup phase before any system transitions to `IDLE` state. `SaveSystem` is not involved — it emits `load_completed` after all deserializers complete and stops there. `GameCoordinator` connects to `load_completed` and calls the named systems in this order:
1. `SceneActManager.cleanup_expired_show_flags()` — for each key in `show_interest_state`, check if `show_interest_state[key].created_act + 1 ≤ current_act`. If expired: remove the entry from `show_interest_state` and clear the corresponding bool flag from `world_state`.
2. `WallArrangementManager.validate_slot_ids()` — validates slot IDs (EC-SAVE-04).
3. `DialogueManager.clamp_rotation_indices()` — clamps `interstitial_rotation_index` values (EC-SAVE-11 below).
4. `WallArrangementManager.clear_sold_artwork_flags()` — clears `show.interested.*` flags where the referenced artwork has `ownership_state == SOLD`: removes the entry from `show_interest_state` and clears the corresponding bool flag from `world_state`.
5. `ReputationSystem.recompute(&"load")` — recomputes the derived reputation score from the restored `DialogueMemory` trust and NPC state, and reconciles the `reputation.tier.*` world_state flags so exactly one is set. Must run after the `dialogue_memory` and `npc_state` deserializers (guaranteed: it is part of this post-load phase). *(Added 2026-10-22.)*

Steps execute in the order listed. Step 2 sets invalid artworks to `OWNED_STORAGE` — not `SOLD`. Step 4 operates only on artworks with `ownership_state == SOLD`. These two steps do not interact: step 2 cannot cause step 4 to over-fire. Step 5 only reads trust and writes its own tier flags, so it does not interact with steps 1–4. `GameCoordinator` must not transition systems to `IDLE` until all five steps return.

**EC-SAVE-11 — `interstitial_rotation_index` out of range:**
On `dialogue_memory` restore: for each NPC, clamp `interstitial_rotation_index` to `[0, neutral_band_size - 1]` where `neutral_band_size` is the current authored `CharacterDefinition.interstitial_lines.neutral.size()`. If the band is empty, set index to 0. Clamp applied silently.

**EC-SAVE-12 — `world_state` entry has invalid value type:**
On `world_state` restore: validate each entry — value must be `bool` or `float ≥ 0.0`. If the value is `null`, a String, or a negative float: log a warning with the key and value, then discard the entry (treat the flag as not set). Do not treat as corrupt save.

**EC-SAVE-13 — Mid-session quit re-entry experience:**
When the player quits mid-dialogue session and returns, the session replays from its opener with no special acknowledgment of the interruption. The NPC opens the session normally as if starting fresh — no authored `interrupted_session_greeting` variant, no diegetic cover story, no indication that a prior attempt occurred. This is the correct expression of the Player Fantasy ("permanence without ceremony"): the save system must be invisible. An authored variant that acknowledges the interrupted session makes the system visible to the player, directly violating the stated fantasy. The Dialogue System is not required to implement `interrupted_session_greeting` on `SessionDefinition`. Any perception of repetition from replaying the opener is the player's lived experience, not a system defect.

---

**By Design — Volatile State Between Triggers:**

The following represent deliberate design choices, not gaps:

- **Bark cursor advancement between saves**: A bark cursor advanced by clicking a `SceneInteractable` after a `session_completed` save (but before the next trigger) is lost on quit. The cursor resets to the saved position. Accepted as volatile.

- **Unbounded save gap at late acts**: In Act 5 with no active dialogue, no navigation, and no loft changes, no auto-save trigger fires. All unsaved `set_flag` calls accumulate. The save gap is bounded by player activity across all trigger types but remains theoretically unbounded (e.g., extended loft viewing without placement changes). An idle-duration save trigger is not included in the MVP design; if post-launch telemetry shows meaningful save-loss reports in late acts, an idle timer trigger should be added. (See OQ-SL-1.)

## Dependencies

### Upstream Dependencies

None. `SaveSystem` is a pure service layer. It does not call into any other system at runtime — other systems register with it.

### Downstream Dependents (systems that must register a serializer)

| System | Direction | Dependency Type | Interface |
|---|---|---|---|
| Dialogue System | Depends On Save/Load | Hard — cannot persist without it | Registers `dialogue_memory` serializer. `DialogueMemory.serialize()` / `deserialize()` are the interface (defined in ADR-0001). |
| Scene / Act System | Depends On Save/Load | Hard — `world_state` and `bark_rotation` lost without it | Registers `scene_act` serializer. Also emits `scene_transition_requested` (a save trigger). |
| Location / Navigation System | Depends On Save/Load | Hard — current location lost without it | Registers `navigation` serializer. |
| Artwork / Loft System | Depends On Save/Load | Hard — loft arrangement and artwork ownership lost without it | Registers `artwork_state` serializer covering both `ArtworkItem` runtime fields and wall placement. |
| NPC / Character System | Depends On Save/Load | Hard — departure state and other runtime NPC fields lost without it | Registers `npc_state` serializer. Runtime-divergent fields only; authored `CharacterDefinition` fields re-read from JSON on load. |
| Economy System | Depends On Save/Load | Hard (pending Economy GDD) | Will register `economy` serializer. Key reserved. |
| Show Outcome System | Downstream consumer + trigger source | Registers `register_serializer("show_interest_state", ...)` at `_ready()`. Also emits `act_show_completed` — a direct save trigger. | `show_interest_state` stores per-interest-flag creation metadata `{ "created_act": int }`. Non-interest show flags still written to `world_state` via `set_flag`. |

### Bidirectional Consistency

The following GDDs must list Save/Load as a dependency (verified at authoring):
- Dialogue System GDD ✓ — lists Save/Load as hard upstream dependency
- Scene/Act System GDD ✓ — lists Save/Load as bidirectional (`Depends On`)
- NPC/Character System GDD ✓ — updated 2026-05-23: `npc_state` key; `is_permanently_departed` serialized; `set_permanently_departed` runtime write API; AC-NPC-017 revised
- Location/Navigation System GDD ✓ — dependency listed
- Loft/Wall Arrangement System GDD ✓ — updated 2026-05-23: `artwork_state` key
- Show Outcome System GDD ✓ — updated 2026-05-23: `show_interest_state` serializer; dual-write contract in Rule 12

### ADR Reference

This GDD is the design contract addressed by ADR-0002 (`docs/architecture/adr-0002-save-load-system.md`). ADR-0002 defines the implementation approach (JSON format, atomic write, Autoload pattern, `GameCoordinator` signal connections). This GDD defines *what* is saved and the behavioral rules. Both documents must remain consistent — if a serializer key changes here, the ADR's Save File Format section must be updated to match.

## Tuning Knobs

| Knob | Constant | Default | Safe Range | What breaks if too low | What breaks if too high |
|---|---|---|---|---|---|
| Save schema version | `SAVE_VERSION` | 1 | N/A — increment only, never decrement | N/A | N/A — higher value forces migration of older saves; only change when schema actually changes |
| Failure escalation threshold | `SAVE_FAILURE_ESCALATION_THRESHOLD` | 3 | 2–5 | At 1: any single transient failure triggers PROMINENT notice — false alarm rate too high | At 5+: players may quit without seeing any notice after 4 consecutive failures — progress loss goes unannounced |
| Subtle notice duration | `SAVE_FAIL_NOTICE_DURATION_SEC` | 4.0 | 2.0–8.0 | Too short: player misses the notice entirely | Too long: intrusive; player notices the HUD element more than the game |

**Knob interactions:**
- `SAVE_FAILURE_ESCALATION_THRESHOLD` and `SAVE_FAIL_NOTICE_DURATION_SEC` are independent — changing one does not affect the other.
- `SAVE_VERSION` is not a tuning knob in the gameplay sense — it is a schema version counter. It must only be incremented when the save file format changes in a way that requires migration. Do not increment it for additive changes (new keys with defaults) that existing load code handles gracefully.

**What is NOT a tuning knob:**
- Save trigger events — these are hardcoded signal connections, not configurable.
- Serializer key names — these are implementation constants shared across GDD and code; changing them is a breaking change requiring a `SAVE_VERSION` bump.
- `SAVE_PATH` / `SAVE_TMP_PATH` — platform paths defined in `save_system.gd`; not gameplay-tunable.

## Visual / Audio Requirements

The Save/Load System has no visual or audio output during normal operation. The following player-facing elements require minimal visual specification:

**Save failure notification (SUBTLE level):** A small, non-intrusive notice element at the edge of the screen. Period-appropriate styling (consistent with game's EGA aesthetic). Auto-dismisses after `SAVE_FAIL_NOTICE_DURATION_SEC`. Does not interrupt dialogue, loft interaction, or any other system. Specific visual design (icon, color, text) is an implementation decision for the UI System GDD.

**Save failure notification (PROMINENT level):** A larger but still non-modal notice. Persists until the player dismisses it (any player input after a 3-second minimum display time) or until the next successful save. Does not block player input. Visual design: UI System GDD.

**New game confirmation modal:** A blocking modal dialog (player cannot interact with the game behind it). Two buttons with clear labels. Period-appropriate styling. No countdown timer or animation urgency — a calm, clear choice. Visual design: UI System GDD.

**Corrupt-save / load-failure message:** Same modal structure as new game confirmation but with different copy. Two buttons: "Start New Game" and "Return to Main Menu."

No sound effects, music stings, or audio feedback are required for any save/load event. Save is silent by design — audio would draw attention to a system that should be invisible.

## UI Requirements

| Element | Trigger | Required Behavior |
|---|---|---|
| Save failure notice (SUBTLE) | `save_failed` (consecutive count 1 to threshold−1) | Non-blocking, auto-dismissing, edge-of-screen, ≤ 1 line of text |
| Save failure notice (PROMINENT) | `save_failed` (consecutive count ≥ threshold) | Non-blocking; dismissed by any player input after 3-second minimum display, or auto-dismissed on next `save_completed`; suggests checking disk space |
| New game confirmation modal | Player selects "New Game" while `has_save() == true` | Blocking modal, two explicit buttons, single acknowledgement, no second confirmation |
| Corrupt/failed load message | `load_failed` signal fires | Blocking modal, two explicit buttons: "Start New Game" / "Return to Main Menu" |

All UI elements above are *specified here* but *implemented by the UI System*. This GDD owns the behavioral requirements; the UI System GDD owns the visual design and interaction detail.

## Acceptance Criteria

**Total: 67 ACs.** Story type and gate level noted per AC. Integration tests require a test harness with scene-load or signal-spy infrastructure — flagged explicitly. Manual walkthrough ACs are advisory gates.

---

### Group 1 — Auto-Save and Single Slot

**AC-1** *(Logic — Blocking)*
GIVEN the game is running in any state, WHEN the player opens any menu, navigates any UI panel, or presses any input, THEN no "Save Game" button, "Save" menu item, or save-game input binding exists anywhere in the game. [Unit test: verify `SaveSystem` has no `save_game_manual()` method. Manual: full menu traversal.]

**AC-2** *(Logic — Blocking)*
GIVEN a save file exists at `user://save/game.json`, WHEN `SaveSystem.save_game()` executes, THEN no second save file is created; `user://save/` contains at most `game.json`, `game.json.tmp`, and `game.json.corrupt` variants — no slot-N files. [Unit test: enumerate `user://save/` after save; assert only expected filenames.]

---

### Group 2 — Save Triggers

**AC-3** *(Integration — Blocking)*
GIVEN `ShowOutcomeManager` is NOT in `HOSTING` or `RESOLVING` state, WHEN `DialogueManager.session_completed` fires, THEN `SaveSystem.save_game()` is called exactly once and `save_completed` emits before the next player input is accepted. [Integration test. Requires test double for `ShowOutcomeManager` state.]

**AC-4** *(Integration — Blocking)*
GIVEN `ShowOutcomeManager` is in `HOSTING` state, WHEN `DialogueManager.session_completed` fires, THEN `SaveSystem.save_game()` is NOT called. [Integration test. Spy on `save_game()` call count; assert 0.]

**AC-5** *(Integration — Blocking)*
GIVEN `ShowOutcomeManager` is in `RESOLVING` state, WHEN `DialogueManager.session_completed` fires, THEN `SaveSystem.save_game()` is NOT called. [Integration test. Separate fixture from AC-4; `RESOLVING` is a distinct state.]

**AC-6** *(Integration — Blocking)*
GIVEN `ShowOutcomeManager.act_show_completed` has fired and all show flags, trust deltas, and ownership transitions are committed, WHEN `act_show_completed` emits, THEN `SaveSystem.save_game()` is called exactly once and `save_completed` emits before the act-transition UI begins. [Integration test.]

**AC-7** *(Integration — Blocking)*
GIVEN `SceneActManager.scene_transition_requested` has fired, WHEN the save sequence begins, THEN `change_scene_to_file()` is NOT called until `save_completed` has emitted; verified call order is `scene_transition_requested` → `save_game()` → `save_completed` → `change_scene_to_file()`. [Integration test. Use call-order spy — do not rely on timing.]

**AC-8** *(Logic — Blocking)*
GIVEN `SaveSystem.has_save()` returns false at startup (new-game path), WHEN `GameCoordinator.game_initialized(is_new_game: true)` fires, THEN `SaveSystem.save_game()` is called exactly once and `user://save/game.json` exists before the first player input is accepted. [Unit test.]

**AC-9** *(Logic — Blocking)*
GIVEN `SaveSystem.has_save()` returns true at startup (load path), WHEN `GameCoordinator.game_initialized(is_new_game: false)` fires, THEN `SaveSystem.save_game()` is NOT called; the existing save file is unchanged. [Unit test. Spy on `save_game()` call count; assert 0.]

---

### Group 3 — Atomic Write and Crash Recovery

**AC-10** *(Logic — Blocking)*
GIVEN `SaveSystem.save_game()` is called, WHEN the write sequence executes, THEN data is written to `user://save/game.json.tmp` first; only after a successful write is `.tmp` renamed to `game.json`; `game.json` is never written to directly. [Unit test. Intercept file operations; assert `.tmp` written before rename.]

**AC-11** *(Logic — Blocking)*
GIVEN `user://save/game.json.tmp` exists and `user://save/game.json` is absent, WHEN `SaveSystem` initializes on launch, THEN the `.tmp` file is renamed to `game.json` before `load_game()` is attempted; load proceeds with the recovered file; no error is shown. [Unit test.]

**AC-12** *(Logic — Blocking)*
GIVEN `user://save/game.json.tmp` exists and `user://save/game.json` exists but is older than `.tmp`, WHEN `SaveSystem` initializes on launch, THEN `.tmp` replaces `game.json` via rename and load proceeds with the recovered file. [Unit test.]

**AC-13** *(Logic — Blocking)*
GIVEN `user://save/game.json.tmp` exists, `user://save/game.json` is absent, and the `.tmp` file contains invalid JSON, WHEN `SaveSystem` initializes on launch, THEN the file is renamed to `game.json.corrupt.{timestamp}`; the corrupt-save recovery modal is presented; no silent data discard occurs. [Unit test for rename logic. Manual walkthrough for modal. Note: assert log/file-system spy infrastructure required.]

**AC-14** *(Logic — Blocking)*
GIVEN `user://save/game.json.corrupt` already exists, WHEN a second crash-recovery rename produces another corrupt file, THEN the second file is named `game.json.corrupt.{timestamp}`; the original `game.json.corrupt` is preserved unchanged; no prior backup is overwritten. [Unit test.]

---

### Group 4 — Registration Contract

**AC-15** *(Logic — Blocking)*
GIVEN `SaveSystem` is running in a debug build, WHEN `register_serializer()` is called twice with the same key string, THEN an assert fires; the duplicate does not silently replace the original entry. [Unit test. Debug build only — do not run in release configuration.]

**AC-16** *(Integration — Blocking)*
GIVEN the game initializes normally, WHEN all Autoloads complete their `_ready()` calls, THEN `SaveSystem`'s internal registry contains exactly these keys: `dialogue_memory`, `scene_act`, `navigation`, `artwork_state`, `npc_state`, `show_interest_state`. No required key is absent. [Integration test.]

**AC-17** *(Logic — Blocking)*
GIVEN a system does NOT call `register_serializer()` before the first save trigger, WHEN `save_game()` executes, THEN no key for that system appears in `game.json`; no error is thrown; save completes normally. [Unit test. Register only a subset of serializers; assert only those keys appear in output JSON.]

---

### Group 5 — Save Scope

**AC-18** *(Logic — Blocking)*
GIVEN NPC sessions with trust deltas and flag changes have completed, WHEN `save_game()` executes, THEN `game.json` contains per-NPC `trust_stored`, `flags`, and `session_results` in the `dialogue_memory` entry, and a global `world_state` dictionary. [Unit test.]

**AC-19** *(Logic — Blocking)*
GIVEN `current_act` is 3 and one or more `bark_rotation` cursors have been advanced, WHEN `save_game()` executes, THEN the `scene_act` entry in `game.json` contains `current_act: 3` and the per-scene per-band cursor positions. [Unit test.]

**AC-20** *(Logic — Blocking)*
GIVEN the player is at location `"loft_main"`, WHEN `save_game()` executes, THEN the `navigation` entry in `game.json` contains `current_location_id: "loft_main"`. [Unit test.]

**AC-21** *(Logic — Blocking)*
GIVEN an `ArtworkItem` with known values for all seven runtime fields (`ownership_state`, `wall_slot_id`, `hung_in_act`, `curse_revealed`, `curse_triggered`, `market_value`, `price_paid`), WHEN `save_game()` executes, THEN all seven fields appear in the `artwork_state` entry with their current runtime values. [Unit test.]

**AC-22** *(Logic — Blocking)*
GIVEN a `CharacterDefinition` with authored fields (e.g. `trust_baseline`), WHEN `save_game()` executes, THEN the `npc_state` entry in `game.json` does NOT contain those authored fields; only runtime-divergent fields appear. [Unit test. Assert authored field keys are absent from `npc_state` JSON output.]

**AC-23** *(Logic — Blocking)*
GIVEN an NPC has a computed `trust_effective` value during a session, WHEN `save_game()` executes, THEN `trust_effective` does not appear in any serializer output in `game.json`. [Unit test.]

**AC-24** *(Logic — Blocking)*
GIVEN `set_flag("show.attended.marco", true)` has been called, WHEN `save_game()` executes, THEN `world_state` in the `dialogue_memory` entry contains `"show.attended.marco": true`. [Unit test.]

---

### Group 6 — New Game and Save Recovery

**AC-25** *(UI — Advisory)*
GIVEN `SaveSystem.has_save()` returns true, WHEN the player selects "New Game", THEN a blocking modal appears with text warning about permanent erasure; two buttons present: "Start New Game" and "Return to Menu"; no second confirmation; no countdown. [Manual walkthrough.]

**AC-26** *(Integration — Blocking)*
GIVEN the confirmation modal is displayed, WHEN the player selects "Start New Game", THEN `SaveSystem.delete_save()` is called; `has_save()` returns false immediately after; fresh game state is initialized. [Integration test.]

**AC-27** *(Integration — Blocking)*
GIVEN the confirmation modal is displayed, WHEN the player selects "Return to Menu", THEN `SaveSystem.delete_save()` is NOT called; `has_save()` still returns true; game state is unchanged. [Integration test.]

**AC-28** *(Logic — Blocking)*
GIVEN `SaveSystem.has_save()` returns false, WHEN the player selects "New Game", THEN no confirmation modal appears; the game starts directly. [Unit test. Assert modal node is not instantiated.]

---

### Group 7 — Version Gate (F-1)

**AC-29** *(Logic — Blocking)*
GIVEN a save file where `version == SAVE_VERSION` (both equal 1), WHEN `SaveSystem` processes the version gate on load, THEN load proceeds normally and `load_completed` emits. [Unit test.]

**AC-30** *(Logic — Blocking)*
GIVEN a save file where `file_version = 0`, `SAVE_VERSION = 1`, and a migration callable for v0→v1 is registered, WHEN the version gate runs, THEN the migration callable executes; load continues; `load_completed` emits; no player-visible message appears. [Unit test.]

**AC-31** *(Logic — Blocking)*
GIVEN a save file where `file_version = 0`, `SAVE_VERSION = 1`, and no migration path exists for v0→v1, WHEN the version gate runs, THEN the corrupt-save flow is entered (modal presented, two buttons). [Unit test.]

**AC-32** *(Logic — Blocking)*
GIVEN a save file where `file_version = 2` and `SAVE_VERSION = 1`, WHEN the version gate runs, THEN the corrupt-save flow is entered regardless of any registered migration callables. [Unit test.]

---

### Group 8 — Corrupt and Missing Save Recovery

**AC-33** *(Logic — Blocking)*
GIVEN `game.json` exists but contains invalid JSON, WHEN `load_game()` attempts to parse it, THEN the file is renamed to `game.json.corrupt`; the corrupt-save modal is presented with "Start New Game" and "Return to Main Menu" buttons; no silent discard. [Unit test for rename. Manual for modal. Log-capture or file-system spy required.]

**AC-34** *(Integration — Blocking)*
GIVEN the corrupt-save modal is displayed, WHEN the player selects "Start New Game", THEN `has_save()` is false (no valid save); no second confirmation modal appears; fresh state is initialized. [Integration test.]

**AC-35** *(Logic — Blocking)*
GIVEN `user://save/game.json` does not exist at launch, WHEN `SaveSystem` initializes, THEN `load_game()` is NOT called; no error message or modal is shown; the game proceeds to new-game state. [Unit test.]

---

### Group 9 — Save Failure Escalation (F-2)

**AC-36** *(Logic — Blocking)*
GIVEN `consecutive_failure_count` is 0 and `SAVE_FAILURE_ESCALATION_THRESHOLD` is 3, WHEN the first `save_failed` fires (count becomes 1), THEN `notification_level` is `SUBTLE`. [Unit test for formula. Manual for visual confirmation — advisory.]

**AC-37** *(Logic — Blocking)*
GIVEN `consecutive_failure_count` is 1 and `SAVE_FAILURE_ESCALATION_THRESHOLD` is 3, WHEN a second `save_failed` fires (count becomes 2), THEN `notification_level` is `SUBTLE`. [Unit test.]

**AC-38** *(Logic — Blocking)*
GIVEN `consecutive_failure_count` is 2 and `SAVE_FAILURE_ESCALATION_THRESHOLD` is 3, WHEN a third `save_failed` fires (count becomes 3), THEN `notification_level` is `PROMINENT`. [Unit test.]

**AC-39** *(Logic — Blocking)*
GIVEN the PROMINENT notice is displayed (count ≥ threshold), WHEN `save_completed` fires, THEN `consecutive_failure_count` resets to 0; `notification_level` becomes `NONE`; the PROMINENT notice is dismissed. [Unit test.]

**AC-40** *(Logic — Blocking)*
GIVEN `consecutive_failure_count` is 0, WHEN `save_completed` emits, THEN no save-failure notification element is shown. [Unit test.]

**AC-41** *(Logic — Blocking)*
GIVEN one or more save failures have occurred in a session (count > 0), WHEN `save_game()` eventually succeeds and writes `game.json`, THEN `consecutive_failure_count` does not appear in `game.json`; on next session launch the counter starts at 0. [Unit test. Parse `game.json`; assert key absent.]

**AC-42** *(UI — Advisory)*
GIVEN the SUBTLE notice is displayed with `SAVE_FAIL_NOTICE_DURATION_SEC = 4.0`, WHEN 4.0 seconds elapse, THEN the notice has disappeared without player interaction. [Manual walkthrough.]

**AC-43** *(UI — Advisory)*
GIVEN a save-failure notice (SUBTLE or PROMINENT) is displayed, WHEN the player interacts with dialogue, navigation, or loft arrangement, THEN the notice does not prevent input; no modal is shown; no confirmation is required. [Manual walkthrough.]

**AC-65** *(UI — Advisory)*
GIVEN the PROMINENT notice is displayed, WHEN at least 3 seconds have elapsed since it appeared and the player presses any input (button, click, or key), THEN the PROMINENT notice is dismissed immediately; the player input that triggered dismissal still registers normally (input is not consumed by the notice). [Manual walkthrough.]

---

### Group 10 — Post-Load Cleanup

**AC-44** *(Integration — Blocking)*
GIVEN a save file is loaded successfully, WHEN `load_completed` emits, THEN `GameCoordinator` runs all five EC-SAVE-10 steps (four cleanup phases, then `ReputationSystem.recompute(&"load")`) in order before any system transitions to `IDLE` state; the game does not accept player input until all five steps return. [Integration test.]

**AC-45** *(Logic — Blocking)*
GIVEN a save file contains `show.interested.marco.artwork_001: true` in `world_state` AND entry `"marco.artwork_001": { "created_act": 2 }` in `show_interest_state`, AND `current_act` is 4 (> 2 + 1), WHEN `_post_load_cleanup()` runs, THEN `show.interested.marco.artwork_001` is cleared from `world_state` AND the `show_interest_state` entry is removed; `load_completed` emits with both absent. [Unit test.]

**AC-46** *(Logic — Blocking)*
GIVEN a save file contains `show.interested.marco.artwork_002: true` in `world_state` AND entry `"marco.artwork_002": { "created_act": 3 }` in `show_interest_state`, AND `current_act` is 4 (= 3 + 1, within window), WHEN `_post_load_cleanup()` runs, THEN `show.interested.marco.artwork_002` is present in `world_state` after cleanup AND the `show_interest_state` entry remains; neither is cleared. [Unit test.]

**AC-47** *(Logic — Blocking)*
GIVEN a save file contains `show.interested.eleanor.artwork_003: true` in `world_state` AND entry `"eleanor.artwork_003"` in `show_interest_state`, AND `artwork_003` has `ownership_state == SOLD`, WHEN `_post_load_cleanup()` runs, THEN `show.interested.eleanor.artwork_003` is cleared from `world_state` AND the `show_interest_state` entry is removed. [Unit test.]

**AC-48** *(Logic — Blocking)*
GIVEN a save file contains `interstitial_rotation_index: 7` for NPC "marco" and the current authored neutral band has 4 entries (valid range: 0–3), WHEN `_post_load_cleanup()` runs, THEN `interstitial_rotation_index` for "marco" is clamped to 3; no error or corrupt-save flow triggered. [Unit test.]

**AC-49** *(Logic — Blocking)*
GIVEN a save file contains any `interstitial_rotation_index` for NPC "marco" and the current authored neutral band has 0 entries, WHEN `_post_load_cleanup()` runs, THEN `interstitial_rotation_index` for "marco" is set to 0. [Unit test.]

---

### Group 11 — Edge Cases

**AC-50** *(Logic — Blocking)*
GIVEN a save file contains `bark_rotation` cursor value 5 for scene `"gallery_main"` band `"ambient"` and the current authored array for that scene/band has 3 entries (valid range: 0–2), WHEN Scene/Act deserializer runs, THEN the cursor is clamped to 2; no error triggered; clamp is silent. [Unit test.]

**AC-51** *(Logic — Blocking)*
GIVEN a save file contains any cursor value for scene `"gallery_main"` band `"ambient"` and the current authored array has 0 entries, WHEN Scene/Act deserializer runs, THEN the cursor is set to 0. [Unit test.]

**AC-52** *(Logic — Blocking)*
GIVEN a save file where `current_act` is 6 (outside valid range 1–5), WHEN the Scene/Act deserializer processes `current_act`, THEN the corrupt-save flow is entered; a warning log message contains the out-of-range value. [Unit test. Log-capture infrastructure required.]

**AC-53** *(Logic — Blocking)*
GIVEN a save file where `current_act` is 0 (outside valid range 1–5), WHEN the Scene/Act deserializer processes `current_act`, THEN the corrupt-save flow is entered. [Unit test. Separate fixture from AC-52 — both boundary values exercised.]

**AC-54** *(Logic — Blocking)*
GIVEN an artwork with `wall_slot_id: "slot_east_04"` and `slot_east_04` does not exist in the registered `PlacementSlot` set, WHEN the Artwork/Loft deserializer runs, THEN `ownership_state` is set to `OWNED_STORAGE`; `wall_slot_id` is cleared to `&""`; a warning is logged containing the missing slot ID; no corrupt-save flow triggered. [Unit test. Log-capture infrastructure required.]

**AC-55** *(Logic — Blocking)*
GIVEN an artwork with `wall_slot_id: "slot_west_01"` and `slot_west_01` exists in the registered `PlacementSlot` set, WHEN the Artwork/Loft deserializer runs, THEN `ownership_state` and `wall_slot_id` are unchanged; no warning is logged. [Unit test.]

**AC-56** *(Logic — Blocking)*
GIVEN a save file contains `dialogue_memory` data for `npc_id: "removed_npc"` and that NPC is not in the current catalog, WHEN the `dialogue_memory` deserializer runs, THEN the orphaned entry is discarded; a warning is logged; all other NPC entries load normally; `load_completed` emits; no corrupt-save flow triggered. [Unit test. Log-capture required.]

**AC-57** *(Logic — Blocking)*
GIVEN NPC "marco" has authored default `is_permanently_departed: false` and the save file's `npc_state` contains `is_permanently_departed: true` for "marco", WHEN load completes, THEN `is_permanently_departed` for "marco" is `true`; the saved runtime value overrides the authored default. [Unit test. Assert `npc_state` deserialization executes after `CharacterDefinition` load; verify runtime value is authoritative.]

**AC-58** *(Logic — Blocking)*
GIVEN a save file contains `world_state: { "show.attended.marco": null }`, WHEN `world_state` is restored, THEN the entry is discarded (flag treated as not set); a warning is logged; no corrupt-save flow triggered. [Unit test. Log-capture required.]

**AC-59** *(Logic — Blocking)*
GIVEN a save file contains `world_state: { "some_flag": "unexpected_string" }`, WHEN `world_state` is restored, THEN the entry is discarded; a warning is logged; remaining valid entries load normally. [Unit test. Separate fixture from AC-58.]

**AC-60** *(Logic — Blocking)*
GIVEN a save file contains `world_state: { "temperature.gallery": -1.5 }`, WHEN `world_state` is restored, THEN the entry is discarded; a warning is logged; remaining valid entries load normally. [Unit test.]

**AC-61** *(Logic — Blocking)*
GIVEN a save file contains `world_state: { "temperature.gallery": 0.75 }`, WHEN `world_state` is restored, THEN the entry is present in the loaded `world_state` with value `0.75`. [Unit test.]

**AC-62** *(Logic — Blocking)*
GIVEN a save file contains `world_state: { "show.attended.marco": true }`, WHEN `world_state` is restored, THEN the entry is present in the loaded `world_state` with value `true`. [Unit test.]

---

### Group 12 — Save Scope Gaps and Data Integrity

**AC-63** *(Integration — Blocking)*
GIVEN an act boundary has been crossed and `act_boundary_entered` listeners have updated NPC state to act N+1, WHEN `scene_transition_requested` fires and `save_game()` executes, THEN the `npc_state` in the resulting save file reflects act-N+1 state, not act-N state. [Integration test. Verifies EC-SAVE-02 ordering guarantee.]

**AC-64** *(Config/Data — Advisory)*
GIVEN the player moves artwork from slot A to slot B between save triggers (no session end, no scene change), WHEN the player quits and the game reloads, THEN the loaded `wall_slot_id` for that artwork reflects slot A (last saved state), not slot B. [Smoke check / manual walkthrough. By-design volatile state — documents expected revert behavior.]

---

### Coverage Gap Notes

- **Economy serializer (AC deferred):** The `economy` key is reserved but unregistered. The Economy GDD's AC section must include a registration test when that system is designed. Note: AC-16 uses "exactly" language — it must be updated when `economy` registers to include that key.
- **Show interest state serializer (AC deferred):** The `show_interest_state` key is registered per Show Outcome GDD (updated 2026-05-23). The Show Outcome GDD's AC section must still include a round-trip test; AC-16 now lists `show_interest_state` as a required key.
- **Loft arrangement trigger ACs:** Added in this revision as AC-66 and AC-67 (Group 13). Both integration tests for the `WallArrangementManager.arrangement_changed` trigger are now written.
- **Autoload ordering:** Cannot be unit-tested. Verify via project-setup smoke check that `SaveSystem` appears above all downstream systems in `project.godot`'s autoload list.
- **By-design bark cursor revert:** Similar to AC-64 but for bark cursors — bark position advanced after a `session_completed` save reverts on load. Accepted volatile behavior; document as smoke check if regression reports arise post-launch.

## Open Questions

**OQ-SL-1 — Idle-duration save trigger for late acts**
In Act 5 with no active dialogue and no location navigation, no auto-save fires. The save gap is theoretically unbounded. An idle-duration trigger (e.g., every 10 minutes of uninterrupted play) was considered but excluded from MVP. If post-launch telemetry shows meaningful save-loss reports in late acts, an idle trigger should be added. Owner: post-launch review.

**OQ-SL-2 — Economy GDD serializer key**
The `economy` serializer key is reserved but unimplemented. The Economy GDD must specify: what runtime financial state is saved, whether cash/debt round-trips cleanly through JSON, and which system owns the `economy` registrar call. Owner: Economy GDD author.

**OQ-SL-3 — `game_initialized` trigger implementation** ✅ *Resolved 2026-05-24*

Option A selected: `game_initialized(is_new_game: bool)`. The signal carries a boolean parameter; `GameCoordinator` conditionally calls `save_game()` only when `is_new_game == true`. Save triggers table updated; AC-8 and AC-9 updated; Interactions table updated. ADR-0002 requires an implementation update to reflect this signal signature before the first implementation sprint.

**OQ-SL-4 — Cross-GDD updates required after Save/Load approval** ✅ *Resolved 2026-05-23 via `/consistency-check`*

All cross-GDD changes applied:

- **NPC/Character System GDD** ✅: (a) Serializer key `npc_catalog` → `npc_state`; (b) Rule 7.4 revised — payload contains `is_permanently_departed: true` for runtime-departed NPCs; (c) Rule 7.2 revised — `set_permanently_departed(npc_id)` added as save/load-only runtime write API; (d) AC-NPC-017 updated.
- **Loft/Wall Arrangement System GDD** ✅: Serializer key `loft_wall` → `artwork_state`.
- **Dialogue System GDD** ✅: Already resolved — `world_state: Dictionary[String, Variant]` was applied by cross-review A on 2026-05-04. `String` (not `StringName`) is correct per scene-act.md:285 Godot implementation note. VERSION.md requires no change.
- **Show Outcome System GDD** ✅: (a) Serializer key updated to `show_interest_state`; (b) Dual-write contract for `show.interested.*` flags documented in Rule 12.

---

### Group 13 — Loft Arrangement Trigger

**AC-66** *(Integration — Blocking)*
GIVEN `ShowOutcomeManager` is NOT in `HOSTING` or `RESOLVING` state, WHEN `WallArrangementManager.arrangement_changed` fires, THEN `SaveSystem.save_game()` is called exactly once and `save_completed` emits. [Integration test. Requires test double for `ShowOutcomeManager` state.]

**AC-67** *(Integration — Blocking)*
GIVEN `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state, WHEN `WallArrangementManager.arrangement_changed` fires, THEN `SaveSystem.save_game()` is NOT called. [Integration test. Spy on `save_game()` call count; assert 0. Test both `HOSTING` and `RESOLVING` as separate fixtures.]
