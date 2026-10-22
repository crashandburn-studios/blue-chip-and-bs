# ADR-0010: Reputation System Architecture

## Status
Proposed

## Date
2026-10-22

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `deprecated-apis.md`, `current-best-practices.md` (no Core/Scripting module doc exists) |
| **Post-Cutoff APIs Used** | `Dictionary[K, V]` typed dictionaries (4.4+); `Array[T]` of a `class_name` `RefCounted` element; `roundi()` returning `int` (4.4+); `Callable.is_valid()` / `.call()` (stable 4.x); `StringName` literals |
| **Verification Required** | (1) **JSON numbers are always floats**: `JSON.parse_string` returns `2.0` for a saved `2` — confirm `ReputationEntry.from_dict` accepts `TYPE_INT` and `TYPE_FLOAT` and converts with `int()`, and that a save → load → save round trip keeps every history entry. (2) Typed arrays: assigning an *untyped* `Array` to `Array[ReputationEntry]` is a runtime error — always `append()` null-checked typed objects. (3) `FileAccess` + `JSON.parse_string()` on `res://assets/data/reputation/npc_weights.json` in an **exported** build: non-resource files are excluded unless the export preset include filter lists them. (4) Re-entrancy: `SceneActManager.set_flag()` / `clear_flag()` emit `flag_changed` synchronously — confirm a listener that triggers a nested `recompute()` is dropped without leaving `_recomputing` set. (5) Tier boundaries: confirm the integer-milli comparison classifies `60.0` as `respected` for weights such as `0.1 + 0.2`. (6) `Callable` wiring: confirm `GameCoordinator` handler methods (not `.bind()`) receive the signals' full argument lists. |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 (`DialogueMemory.get_trust`, `session_completed`, `trust_changed`); ADR-0002 (`register_serializer`, EC-SAVE-10 post-load sequence); ADR-0003 (`set_flag` / `clear_flag` / `has_flag`, `get_current_act()`); ADR-0004 (`NpcSystem.is_valid_npc_id`); ADR-0009 (GameCoordinator as the single signal-wiring location). All Accepted. |
| **Enables** | Future ADRs for Social Events, Art Critics and Rival Curator (they read tier / trend / `reputation.tier.*` flags) |
| **Blocks** | Reputation System epic and stories (Vertical Slice tier) |
| **Ordering Note** | ReputationSystem is Autoload #8, after `WallArrangementManager` (#7). `SaveSystem` (#1) must exist before its `_ready()` registers the serializer. `NpcSystem` is a scene node and is NOT ready during any Autoload `_ready()` — everything that needs it happens in `configure()`, called by GameCoordinator. |

## Context

### Problem Statement
The revised Reputation System GDD (`design/gdd/reputation-system.md`, 2026-10-21) defines behaviour: a hidden score derived from the trust of an authored set of NPCs, recomputed on events, exposed as a tier, a trend and `reputation.tier.*` flags. It does not define architecture: where `ReputationSystem` lives, how it receives its dependencies testably, who wires its triggers, how its weights file is loaded and validated when `NpcSystem` is not yet ready, how it persists, and how it reconciles with the registered `dialogue_trust_changed` contract. Without this ADR, implementers would diverge on all of these.

### Constraints
- Godot 4.7 / GDScript; an Autoload script cannot reuse the Autoload's name as `class_name` (same constraint as `ArtworkCatalog`).
- ADR-0009 / control manifest: `GameCoordinator` is the single place where cross-system signals are connected; Autoloads are referenced by global name, never `get_node()`.
- Registry: `dialogue_session_completed` (connect, don't poll) and `dialogue_trust_changed` ("Reputation must respond to trust changes via this signal; must not read trust per-frame").
- Pillar 2: no public method may expose the raw score.
- Unit-testable without an engine boot (project DI standard).
- `SceneActManager.has_flag(key)` is **presence-based** (true for any stored value, including `false`), so a flag is cleared with `clear_flag`, never set to `false`.
- Save file budget < 50 KB (ADR-0002).

### Requirements
- Derive the score per GDD R-F1 from `DialogueMemory.get_trust` for met, weighted NPCs; unmet NPCs contribute `UNMET_TRUST`.
- Recompute on `session`, `show`, `load`, `init`, `trust_event`; `trust_changed` only marks the score dirty; only the `session` reason honours the dirty flag.
- Keep exactly one `reputation.tier.*` world_state flag set (never zero for an observer).
- Expose `get_reputation_tier()` and `get_reputation_trend()`; expose nothing else that returns the score.
- Persist `history`, `last_tier`, `checkpoint_score`; never the score.
- Load and validate `assets/data/reputation/npc_weights.json`.

## Decision

**`ReputationSystem` is Autoload #8 (`src/core/reputation_system.gd`, no `class_name`). It holds no references to other systems: `GameCoordinator` injects every dependency as a `Callable` through a one-time, idempotent `configure(...)` call and wires every trigger through handler methods. The score is a cached derived value recomputed on explicit events; `trust_changed` only marks it dirty.**

### Architecture

```
 DialogueManager.trust_changed ──────┐
 DialogueManager.session_completed ──┤
 ShowOutcomeManager.show_resolved ───┼──►  GameCoordinator  ──configure()──►  ReputationSystem (Autoload #8)
 SaveSystem.load_completed ──────────┤      (sole wiring        mark_dirty()      │
 game_initialized(true) ─────────────┤       location,          recompute(reason) │
 act-advance signal ─────────────────┘       handler methods)  set_act_checkpoint()
                                                                                   │
   reads:  trust_reader  → DialogueMemory.get_trust(npc_id) -> int                 │
           met_checker   → SceneActManager.has_flag("npc.introduced.<id>")          │
           act_provider  → SceneActManager.get_current_act()                        │
   writes: flag_setter / flag_clearer → SceneActManager.set_flag / clear_flag       │
                                        ("reputation.tier.<tier>")                  │
   persists: SaveSystem key "reputation" {history, last_tier, checkpoint_score}
   consumers read: get_reputation_tier() / get_reputation_trend() / tier flags
```

### Files
```
src/core/reputation_system.gd     ← Autoload "ReputationSystem" (no class_name)
src/core/reputation_entry.gd      ← class_name ReputationEntry extends RefCounted
assets/data/reputation/npc_weights.json
tests/unit/reputation/reputation_system_test.gd
```

### Key Interfaces

```gdscript
# reputation_system.gd — Autoload #8. NO class_name (Autoload name constraint).
extends Node

const TIER_DISMISSED := &"dismissed"
const TIER_UNKNOWN   := &"unknown"
const TIER_RESPECTED := &"respected"
const TIER_RENOWNED  := &"renowned"
const TIERS: Array[StringName] = [TIER_DISMISSED, TIER_UNKNOWN, TIER_RESPECTED, TIER_RENOWNED]
const FLAG_PREFIX := "reputation.tier."        # plain String keys (ADR-0003); build with String(tier)
const WEIGHTS_PATH := "res://assets/data/reputation/npc_weights.json"

# Tuning knobs (GDD Tuning Knobs) — script-scope constants
const UNMET_TRUST        := 50.0
const DEFAULT_SCORE      := 50.0
const TIER_UNKNOWN_MIN   := 35.0
const TIER_RESPECTED_MIN := 60.0
const TIER_RENOWNED_MIN  := 85.0
const TREND_EPSILON      := 3.0

## Inject dependencies and load + validate weights. Called by GameCoordinator after
## NpcSystem discovery and before game_initialized. IDEMPOTENT: re-calling re-reads
## weights and rebinds Callables but never touches _history, _tier or the checkpoint.
## trust_reader: (npc_id: String) -> int      met_checker: (npc_id: String) -> bool
## id_validator: (npc_id: String) -> bool     act_provider: () -> int
## flag_setter:  (key: String) -> void        flag_clearer: (key: String) -> void
## weights_override: non-empty => used instead of the file (tests). Must be a typed
## Dictionary[String, float] literal/variable — an untyped Dictionary fails at runtime.
## Every Callable is checked with is_valid(); id_validator is used here and NOT stored.
func configure(trust_reader: Callable, met_checker: Callable, id_validator: Callable,
		act_provider: Callable, flag_setter: Callable, flag_clearer: Callable,
		weights_override: Dictionary[String, float] = {}) -> void

## Mark the cached score stale. Wired to DialogueManager.trust_changed. Cheap; no recompute.
func mark_dirty() -> void

## Recompute the score. reason: &"session" | &"show" | &"load" | &"init" | &"trust_event".
## &"session" is skipped when not dirty; every other reason always runs.
## Unconfigured => push_error + return. Re-entrant call => dropped (dirty stays set).
func recompute(reason: StringName) -> void

## Store the current score as the trend checkpoint. Wired to the act-advance signal.
func set_act_checkpoint() -> void

func get_reputation_tier() -> StringName       # one of TIERS; &"unknown" (+ one-time warning) if unconfigured
func get_reputation_trend() -> StringName      # &"rising" | &"steady" | &"falling"
# No other public method returns the score. _serialize() / _deserialize() are underscore-prefixed.
```

```gdscript
# reputation_entry.gd
class_name ReputationEntry
extends RefCounted

var act: int = 0
var reason: StringName = &""
var score: float = 0.0
var tier_before: StringName = &""
var tier_after: StringName = &""

static func create(p_act: int, p_reason: StringName, p_score: float,
		p_tier_before: StringName, p_tier_after: StringName) -> ReputationEntry
func to_dict() -> Dictionary                              # reason / tiers written as String
static func from_dict(d: Dictionary) -> ReputationEntry   # null on missing / mistyped / non-finite fields
```

**Recompute.** State: `_weights: Dictionary[String, float]`, `_history: Array[ReputationEntry]`, `_score: float`, `_tier: StringName = &""`, `_checkpoint_score: float`, `_has_checkpoint: bool`, `_dirty: bool = true`, `_recomputing: bool`, `_configured: bool`. GDScript has no `try/finally` and a runtime error aborts only the current function, so the guard is a **wrapper** around an implementation function — control always returns to the wrapper, which always resets the flag:

```gdscript
func recompute(reason: StringName) -> void:
	if not _configured:
		push_error("ReputationSystem.recompute(%s) called before configure()" % reason)
		return
	if _recomputing:
		_dirty = true                 # dropped nested request is not lost
		return
	if reason == &"session" and not _dirty:
		return
	_recomputing = true
	_recompute_impl(reason)           # may abort on a runtime error; control still returns here
	_recomputing = false

func _recompute_impl(reason: StringName) -> void:
	_dirty = false                    # cleared first so a mark_dirty() fired by a listener survives
	var new_score: float = _compute_score()
	var new_tier: StringName = _classify(new_score)
	var old_tier: StringName = _tier
	_score = new_score                # assign BEFORE flag writes: flag_changed listeners may
	_tier = new_tier                  # call get_reputation_tier() and must see the new value
	if not _has_checkpoint:
		_checkpoint_score = new_score
		_has_checkpoint = true
	if new_tier != old_tier:
		_write_tier_flags(old_tier, new_tier)
	elif reason == &"load" or reason == &"init":
		_reconcile_tier_flags(new_tier)           # restored world_state may disagree
	_history.append(ReputationEntry.create(
			int(_act_provider.call()), reason, new_score, old_tier, new_tier))

func _compute_score() -> float:
	var weighted_sum: float = 0.0
	var weight_total: float = 0.0
	for npc_id: String in _weights:
		var w: float = _weights[npc_id]
		var trust: float = UNMET_TRUST
		if bool(_met_checker.call(npc_id)):
			var raw: Variant = _trust_reader.call(npc_id)
			if raw is int or raw is float:
				trust = float(raw)
		weighted_sum += w * trust
		weight_total += w
	if weight_total <= 0.0:
		return DEFAULT_SCORE
	var result: float = weighted_sum / weight_total
	return clampf(result, 0.0, 100.0) if is_finite(result) else DEFAULT_SCORE

func _classify(score: float) -> StringName:
	var milli: int = roundi(score * 1000.0)       # integer compare: no float-noise flicker at 60.0
	if milli >= roundi(TIER_RENOWNED_MIN * 1000.0):  return TIER_RENOWNED
	if milli >= roundi(TIER_RESPECTED_MIN * 1000.0): return TIER_RESPECTED
	if milli >= roundi(TIER_UNKNOWN_MIN * 1000.0):   return TIER_UNKNOWN
	return TIER_DISMISSED
```

**Tier flags.** Flags are set with `flag_setter.call(FLAG_PREFIX + String(tier))` (value `true`) and removed with `flag_clearer.call(...)` — **never** set to `false`, because `has_flag` is presence-based. `_write_tier_flags(old, new)` sets the new flag **first**, then clears the old one, so a synchronous `flag_changed` listener never observes zero tier flags (it may transiently observe two); when `old == &""` there is nothing to clear. `_reconcile_tier_flags(tier)` sets the current flag and clears the other three.

**Persistence.** Key `"reputation"`, registered in `_ready()` (SaveSystem is Autoload #1): `{ "history": [ {act, reason, score, tier_before, tier_after}, … ], "last_tier": "<tier>", "checkpoint_score": <float> }`. The score is NOT saved. Because `JSON.parse_string` returns every number as a float, `_deserialize()` and `ReputationEntry.from_dict()` accept `TYPE_INT` **and** `TYPE_FLOAT` and convert with `int()` / `float()` after a `typeof` check (never `is int` alone). They reject non-finite numbers (`is_finite()`), convert strings with `StringName(s)` and require `StringName(s) in TIERS` for tiers, drop malformed history entries, clamp `checkpoint_score` to [0, 100], treat an unknown `last_tier` as `&""`, treat a missing `checkpoint_score` as "no checkpoint", and set `_dirty = true`. `_deserialize()` restores `_tier` from `last_tier` so the following `recompute(&"load")` logs a real `tier_before`.

**Weights file** — `assets/data/reputation/npc_weights.json`:
```json
{ "npc_weights": { "marco": 1.0, "dealer_x": 1.0, "mentor_y": 2.0 } }
```
Loaded in `configure()` with `FileAccess.file_exists` → `FileAccess.get_file_as_string` → `JSON.parse_string()`. Checks: the parsed value `is Dictionary` and its `npc_weights` entry `is Dictionary`. Entries are copied key by key into the typed `_weights`. Each entry is validated: `id_validator.call(id)` must be true and the weight must be a positive finite number; invalid entries are skipped with `push_warning`. A weight outside the safe range 0.5–3.0 is kept with a warning. A missing / empty / unparsable file yields no weights, so `score == DEFAULT_SCORE`.

**GameCoordinator wiring contract.** All connections live in `GameCoordinator._ready()` and use **handler methods that accept the signal's full argument list** — never `Callable.bind()`, which appends bound arguments *after* the signal's own arguments and would deliver them in the wrong position:

| Trigger | GameCoordinator handler → call | Notes |
|---|---|---|
| Startup | after NpcSystem discovery: `ReputationSystem.configure(...)`; then `_on_game_initialized(true)` → `recompute(&"init")` | `configure()` must precede every other call |
| `DialogueManager.trust_changed(npc_id, old_value, new_value)` | `_on_trust_changed(_a, _b, _c)` → `mark_dirty()` | Satisfies the registered `dialogue_trust_changed` contract without mid-session recompute |
| `DialogueManager.session_completed(npc_id, session_id, result)` | `_on_session_completed(...)` → `recompute(&"session")` **before** `SaveSystem.save_game()` | History is saved with this recompute |
| `ShowOutcomeManager.show_resolved(outcome_quality, show_type_id)` | `_on_show_resolved(...)` → `recompute(&"show")` | Must run before `act_show_completed()` — cross-ADR requirement below |
| `SaveSystem.load_completed` | `_on_load_completed()` → `recompute(&"load")` as EC-SAVE-10 step 5 | After the four cleanup steps |
| Act-advance signal | `_on_act_boundary_entered(...)` → `set_act_checkpoint()` | Runs after the `show` recompute, so the checkpoint equals the post-show score |

**Cross-ADR ordering requirement (ADR-0008):** `ShowOutcomeManager` must emit `show_resolved` after every show-night `DialogueMemory.set_trust` call and before it calls `SceneActManager.act_show_completed()`. Signals are synchronous, so the `recompute(&"show")` listener completes before the act advances. If violated, the history entry's `act` is off by one and the trend checkpoint is wrong.

## Alternatives Considered

### Alternative 1: Scene node under `main.tscn` (the `NpcSystem` pattern)
- **Description**: `ReputationSystem` as a root-scene node found by group lookup.
- **Pros**: Always ready after all Autoloads; also sidesteps the NpcSystem-readiness problem.
- **Cons**: `NpcSystem` is a scene node only because its `_ready()` registers a serializer (ordering hazard), which does not apply here. Callers would need a node reference or group discovery instead of a global name, and future readers (Art Critics, Social Events) inherit that cost.
- **Rejection Reason**: No benefit that `configure()` doesn't already provide; worse ergonomics for readers.

### Alternative 2: Component owned by `DialogueManager`
- **Description**: Reputation as a sub-object of the Dialogue Autoload.
- **Pros**: Direct, no-injection access to `DialogueMemory`.
- **Cons**: Dialogue would own a system that depends on its own data and is read by others — the ownership direction is wrong; blurs the registered state owner of `dialogue_memory`.
- **Rejection Reason**: Violates single ownership; couples two GDD systems.

### Alternative 3: Compute on every read, no cached state
- **Description**: `get_reputation_tier()` recomputes from live trust each call.
- **Pros**: Never stale; no triggers or wiring.
- **Cons**: No moment at which to write tier flags, append history, or detect a tier change; trend has no checkpoint semantics; recomputation scattered across every caller.
- **Rejection Reason**: The flag / history / trend design requires discrete recompute events.

### Alternative 4: `ReputationSystem` subscribes to Dialogue / Show Outcome signals itself
- **Description**: `_ready()` connects directly to `session_completed`, `trust_changed`, etc.
- **Pros**: Fewer GameCoordinator lines.
- **Cons**: Breaks ADR-0009's single-wiring-location rule; couples the Autoload to Dialogue and Show Outcome; the `show` ordering guarantee relative to the act advance can no longer be controlled in one place.
- **Rejection Reason**: Contradicts ADR-0009 and the control manifest.

### Alternative 5: Recompute on every `trust_changed`
- **Description**: Treat each trust change as a recompute trigger.
- **Pros**: Most literal reading of the registered `dialogue_trust_changed` contract.
- **Cons**: A conversation with several choices would flip tier flags mid-dialogue and append a history entry per choice.
- **Rejection Reason**: Adopted in reduced form — `trust_changed` marks the score dirty and recompute happens at session end — which honours the contract without the side effects.

### Alternative 6: Bind real dependencies in `_ready()`, `configure()` only overrides for tests
- **Description**: The Autoload resolves `DialogueMemory`, `SceneActManager` etc. itself.
- **Pros**: Less GameCoordinator ceremony.
- **Cons**: `NpcSystem` is not ready during an Autoload `_ready()`, so weights-file id validation must be deferred to the first recompute; two initialization paths to keep consistent.
- **Rejection Reason**: One explicit configuration path is simpler and removes the readiness hazard.

### Alternative 7: Pass the flag target as an `Object` (`flag_writer.set_flag(...)`)
- **Description**: One injected object exposing `set_flag` / `clear_flag`.
- **Pros**: One parameter instead of two.
- **Cons**: Calling methods on an untyped `Object` raises UNSAFE_METHOD_ACCESS warnings, and a freed Node becomes an invalid instance; inconsistent with the other `Callable` dependencies.
- **Rejection Reason**: Two `Callable`s (`flag_setter`, `flag_clearer`) match the other dependencies and are `is_valid()`-checkable.

## Consequences

### Positive
- One dependency-injection seam makes every GDD acceptance criterion testable with `.new()` + doubles and no engine boot.
- Weights are validated against `NpcSystem` exactly once, at a moment when it is ready.
- Honours the registered `session_completed` and `trust_changed` contracts and ADR-0009's single wiring location.
- Dirty-marking removes history spam from conversations in which trust did not change.
- Future readers get a stable, number-free surface: tier, trend, flags.

### Negative
- `GameCoordinator` gains a configuration call and six handlers; forgetting `configure()` yields a no-op system (guarded by `push_error`).
- A cross-ADR ordering contract with ADR-0008 (`show_resolved` before `act_show_completed`) must be kept.
- Tests must call `configure()` explicitly; the Autoload cannot take constructor arguments.

### Risks
- **Forgotten / late `configure()`** → recompute is a no-op and `get_reputation_tier()` returns `&"unknown"`. Mitigation: `push_error` / one-time warning, plus a startup integration test asserting the system is configured before `game_initialized`.
- **`DialogueMemory.set_trust` called from Show Outcome may not emit `trust_changed`** → the dirty flag would be missed. Mitigation: only the `session` reason honours dirty; `show`, `load`, `init`, `trust_event` always run.
- **Show Outcome emission order** (cross-ADR requirement). Mitigation: amend ADR-0008 and cover with the GDD's AC-15 integration test.
- **JSON round trip**: every saved number returns as a float. Mitigation: numeric `typeof` checks plus a save → load → save test (Validation Criteria).
- **NaN / INF**: `clampf(NaN)` stays NaN and fails every tier comparison. Mitigation: `is_finite()` guards in `_compute_score()`, `from_dict()` and the checkpoint restore.
- **Stuck re-entrancy flag after a runtime error**: mitigated by the wrapper/impl split. A dropped nested request sets `_dirty = true` so the next `session` recompute runs.
- **`has_flag` is presence-based**: setting a tier flag to `false` would leave it "present". Mitigation: only `clear_flag` removes a tier flag (reflection/grep check in review).
- **Forward-looking — `set_flag` side effects**: today `SceneActManager.set_flag` only stores the value and emits `flag_changed` (it always emits, even for an unchanged value; `clear_flag` emits only when the key exists). When the Scene/Act GDD's act-advancement check lands (Story-002), an authored `required_story_flags` entry naming a `reputation.tier.*` flag could fire `act_advancement_ready` during a recompute. The re-entrancy guard drops any nested recompute; handlers must not assume the history entry already exists.
- **`configure()` called twice** (e.g. `GameCoordinator._ready` re-run): idempotent by design — does not clear history, tier or checkpoint.
- **JSON weights file missing from the export** → silent `DEFAULT_SCORE`. Mitigation: add `assets/data/reputation/*.json` to the export include filter and the export smoke check.
- **Save size**: ~100–200 history entries ≈ 8–20 KB of the 50 KB budget. Mitigation: the GDD keeps history unbounded; revisit (cap or ring buffer) if a playthrough exceeds ~300 entries.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `reputation-system.md` | Rule 1 — derived score, no direct writer | `_compute_score()`; no setter; the only public mutators are `configure` / `mark_dirty` / `recompute` / `set_act_checkpoint` |
| `reputation-system.md` | Rules 2, 3 — weighted met NPCs, `trust_stored`, unmet default | `_weights`, `trust_reader`, `met_checker`, `UNMET_TRUST` |
| `reputation-system.md` | Rules 4, 5, 11 — recompute events, show ordering, act checkpoint | Wiring contract table; `show_resolved` ordering requirement; `set_act_checkpoint()` |
| `reputation-system.md` | Rule 6 — exactly one tier flag | `_write_tier_flags` (set new, then clear old) and `_reconcile_tier_flags` |
| `reputation-system.md` | Rules 7, 8 — tier / trend reads, no raw score | `get_reputation_tier()` / `get_reputation_trend()`; reflection-testable public surface |
| `reputation-system.md` | Rule 10 — history | `ReputationEntry`, `Array[ReputationEntry]` |
| `reputation-system.md` | R-F1, R-F2, R-F3, Edge Cases, Tuning Knobs | `_compute_score()`, `_classify()`, trend logic, constants, weights validation |
| `reputation-system.md` | Acceptance Criteria test seam | `configure(...)` with injected Callables and a typed weights override |
| `save-load.md` | EC-SAVE-10 step 5 `recompute(&"load")`; `reputation` serializer key | Wiring contract; `_serialize` / `_deserialize` |
| `dialogue-system.md` | Reputation derives from `trust_stored`; Dialogue does not call Reputation | `trust_reader` bound by GameCoordinator; one-way read |
| `scene-act.md` | `reputation.tier.*` flag family | Plain `String` keys via `FLAG_PREFIX`; set / clear only |

## Performance Implications
- **CPU**: `recompute()` is O(N) in weighted NPCs (about 5–8) — a handful of `Callable` calls, well under 0.1 ms; roughly 100–200 recomputes per playthrough; never per frame.
- **Memory**: negligible (a dictionary of weights plus ~200 small `RefCounted` entries).
- **Load Time**: one small JSON file parsed in `configure()`.
- **Save size**: see Risks.

## Migration Plan
No existing Reputation code. Implementation steps:
1. Create `reputation_entry.gd`, `reputation_system.gd`, `npc_weights.json`; add the Autoload as #8 in `project.godot`.
2. `GameCoordinator`: call `configure(...)` after NpcSystem discovery; add the six handlers; add EC-SAVE-10 step 5.
3. ~~Amend ADR-0008 (`show_resolved` emission ordering) and ADR-0002 (move the show recompute out of the `act_show_completed` handler into a `show_resolved` handler; add the `trust_changed` → `mark_dirty` and `init` handlers).~~ **Done 2026-10-22.**
4. Registry updates (state ownership, interface contracts, forbidden pattern); amend the `dialogue_trust_changed` consumer note.
5. Regenerate `architecture.md` and `control-manifest.md`.

## Validation Criteria
- All 20 acceptance criteria of `reputation-system.md` pass using injected doubles (no engine boot).
- `recompute()` before `configure()` → `push_error` and no state change; `configure()` called twice keeps history, tier and checkpoint.
- A nested `recompute()` is dropped, leaves `_recomputing == false` afterwards, and sets `_dirty`.
- `&"session"` recompute with no `mark_dirty()` since the last recompute appends no history entry; `&"show"`, `&"load"`, `&"init"` always append one.
- Save → load → save round trip: a history entry with `act = 2` survives JSON (`2.0` on read) and re-serializes identically; a `NaN` checkpoint is rejected.
- Tier boundaries `35.0 / 60.0 / 85.0` classify upward for weights such as `0.1 + 0.2`.
- A tier change leaves exactly one `reputation.tier.*` key present in `world_state`; no flag is ever stored as `false`.
- Startup integration test: `configure()` has run before `game_initialized` is emitted.
- Integration test: `show_resolved` → `recompute(&"show")` runs before the act advances (history `act` equals the show's act).
- Reflection test: no public (non-underscore) method on the script returns `int` or `float`.
- `assets/data/reputation/npc_weights.json` loads in an exported build.
- ReputationSystem is Autoload #8 and its `_ready()` registers `"reputation"` only after `SaveSystem` exists.

## Related Decisions
- ADR-0001 — `get_trust`, `session_completed`, `trust_changed`
- ADR-0002 — serializer registration; EC-SAVE-10 (step 5 added); handler sketch amended 2026-10-22 (`_on_show_resolved`, `_on_trust_changed`, `_on_act_boundary_entered`, `init` recompute)
- ADR-0003 — flag API (presence-based `has_flag`); `get_current_act()`
- ADR-0004 — `is_valid_npc_id`; scene-node pattern contrasted in Alternative 1
- ADR-0008 — `show_resolved` ordering contract added 2026-10-22; Reputation stub removed
- ADR-0009 — GameCoordinator single wiring location
- `design/gdd/reputation-system.md`, `design/gdd/dialogue-system.md`, `design/gdd/save-load.md`, `design/gdd/scene-act.md`
