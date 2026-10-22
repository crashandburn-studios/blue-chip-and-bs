# ADR-0001: Dialogue System Implementation Approach

## Status
Accepted

## Date
2026-04-24

## Amendment History

- **2026-10-22 — aligned with the Approved GDD** (`design/gdd/dialogue-system.md`, Rules 2.2/2.3, Formula 3, Formula 6, Rule 7.4). The decision (custom GDScript + JSON) is unchanged. Corrected: (1) Threshold Locks are **invisible**, exactly like Path-Exclusive Locks — there is no greyed-out button and no `lock_reason`; (2) choice gating uses `trust_stored`; `trust_effective` is portrait-state only; (3) `DialogueMemory` does not expose `world_state` — world flags go through the `SceneActManager` API (single dot-notation key); (4) engine references updated to Godot 4.7 / GdUnit4. The alternatives analysis was re-worded accordingly (see Alternative A).

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Scripting |
| **Knowledge Risk** | HIGH — Godot 4.4–4.7 are post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/deprecated-apis.md` |
| **Post-Cutoff APIs Used** | `Resource.duplicate_deep()` (added 4.5) — required if `DialogueMemory` stores nested Resource subclasses; `JSON.parse_string()` (stable in 4.x) |
| **Verification Required** | (1) Confirm project is running Godot 4.7 — `String.split()` on empty string was fixed in 4.6.2; 4.7 carries this fix forward; (2) Confirm `duplicate_deep()` behaviour on `DialogueMemory` if nested Resources are used; (3) Profile JSON cold-load time at content-complete milestone (20+ session files) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | Save/Load ADR (must know `DialogueMemory.serialize()` schema before designing persistence); `DialogueScreen` UI implementation story |
| **Blocks** | All Dialogue System implementation stories — cannot start until Accepted |
| **Ordering Note** | Save/Load ADR should follow this one; it needs the `DialogueMemory` interface defined here |

## Context

### Problem Statement
The Dialogue System GDD specifies a bespoke architecture — sequential NPC sessions, a two-class lock system (Path-Exclusive Locks keyed on flags, Threshold Locks keyed on `trust_stored`; both are simply not rendered while unmet), per-NPC trust with `npc_consistency` noise computed at session entry, and a persistent `DialogueMemory` resource. An implementation approach must be chosen before any code can start.

### Constraints
- Engine: Godot 4.7 / GDScript only (no C#, no GDExtension)
- The two-class lock system (PEL and TL, both invisible while unmet; no `lock_reason` text) is a core GDD requirement and must be supported natively — not bolted on after the fact
- `npc_consistency` noise is computed once at session entry and cached as `trust_effective`, which drives **portrait state only**; the condition evaluator gates on the persisted `trust_stored` (GDD Formula 3) and never receives `trust_effective`
- Dialogue content must be editable by non-programmers without opening Godot Editor
- No in-house runtime authoring tooling budget at this stage

### Requirements
- Must support `DialogueSession`, `DialogueMemory`, and `DialogueManager` as specified in `design/gdd/dialogue-system.md`
- Must distinguish PEL (flag-keyed) from TL (trust-keyed) locks when evaluating a beat; both result in the choice not being rendered
- Must support the 8-state `DialogueManager` state machine exactly as specified in the GDD
- Must persist NPC state and `world_state` across sessions via the Save/Load system
- Content format must be human-readable and diff-friendly for version control

## Decision

**Custom GDScript implementation with JSON content files.**

The dialogue system will be built entirely in GDScript with no third-party plugin dependency. Dialogue session content is authored as JSON files; the runtime parses them into typed GDScript objects on load.

### Architecture

```
assets/data/dialogue/
  [npc_id]/
    [session_id].json        ← authored content files (one per session)

src/dialogue/
  dialogue_manager.gd        ← Autoload; 8-state state machine
  dialogue_memory.gd         ← Resource subclass; persisted by Save/Load system
  dialogue_session.gd        ← typed wrapper around loaded JSON session data
  dialogue_beat.gd           ← typed beat struct (class_name DialogueBeat)
  dialogue_choice.gd         ← typed choice struct (class_name DialogueChoice)
  lock_condition.gd          ← condition evaluator; PEL/TL distinction
  lock_result.gd             ← typed result of LockCondition.evaluate()
  npc_state.gd               ← per-NPC flags, trust, session results

src/ui/dialogue/
  dialogue_screen.gd         ← full-viewport scene (see UI Requirements in GDD)
  choice_button.gd           ← available-choice visuals (marker indicator, focus); locked choices are never instantiated
```

### State Machine

`DialogueManager` implements exactly the 8 states from the GDD:

```
IDLE → EVALUATING → NARRATING → AWAITING_CHOICE → APPLYING_EFFECT → TRANSITIONING → RESOLVING_S3 → EXITING
```

All state transitions are explicit. Invalid transitions are guarded. Input is disabled during `APPLYING_EFFECT`.

### Key Interfaces

**Signals emitted by `DialogueManager` (Autoload):**
```gdscript
signal session_started(npc_id: String, session_id: String)
signal session_completed(npc_id: String, session_id: String, result: Dictionary)
signal beat_changed(beat: DialogueBeat)
signal choice_resolved(choice: DialogueChoice, was_locked: bool)
signal trust_changed(npc_id: String, old_value: int, new_value: int)
```
All types used in signal parameters must be registered with `class_name` in their respective `.gd` files. Receiving methods must use identical type signatures or the connection will generate a runtime warning.

**`DialogueManager` public API:**
```gdscript
func start_session(npc_id: String) -> void
func select_choice(choice_index: int) -> void
func advance_beat() -> void
func get_current_beat() -> DialogueBeat
```
`DialogueManager` is an Autoload and must never hold direct references to scene-tree nodes. All communication with the active scene is via signals and method parameters — never via `get_node()` calls into the active scene.

**`DialogueMemory` public API:**
```gdscript
func get_trust(npc_id: String) -> int
func get_flags(npc_id: String) -> Dictionary
func set_flag(npc_id: String, flag_id: String) -> void
func get_session_result(npc_id: String, session_id: String) -> Dictionary
func serialize() -> Dictionary       # called by Save/Load system
func deserialize(data: Dictionary) -> void
```
`DialogueMemory` does **not** own `world_state` (GDD Rule 7.4): world-flag reads and writes go through the `SceneActManager` public API, which takes a single dot-notation `String` key (`event` or `event.entity`). Per-NPC flags stay in `DialogueMemory`.

If `DialogueMemory` stores nested Resource subclasses (e.g., `NpcState`), use `duplicate_deep()` (4.5+) when copying — plain `duplicate()` produces shared references that corrupt NPC state silently.

**`LockCondition.evaluate()` — returns a typed result:**
```gdscript
# lock_result.gd
class_name LockResult
var locked: bool
var lock_class: String   # "pel" | "tl" | "none"
var reason: String       # unused under the Approved GDD (no lock_reason is authored); kept empty

# lock_condition.gd
func evaluate(memory: DialogueMemory, npc_id: String) -> LockResult   # reads trust_stored itself
```
`DialogueScreen` checks `lock_class`:
- `"pel"` → do not instantiate the choice button
- `"tl"` → do not instantiate the choice button (identical to PEL — GDD Rule 2.3)
- `"none"` → instantiate a fully interactive button

The pel/tl distinction is retained for authoring diagnostics and tests, not for rendering.

**JSON loading pattern (idiomatic for Godot 4.7):**
```gdscript
var json_text := FileAccess.get_file_as_string(path)
var data = JSON.parse_string(json_text)
if data == null:
    push_error("DialogueSession: failed to parse %s" % path)
    return null
```
Use `JSON.parse_string()` — not the deprecated two-step `JSON.new()` + `parse()` pattern from early Godot 4.x. Always null-check the return value before accessing parsed data.

### JSON Content Format (per session file)

Condition objects use a three-field shape: `type` (the subject being compared), `op` (the comparison operator), and `value` (the operand). This separates subject from operator cleanly and allows the evaluator to be generic across condition types.

**Supported `op` values:** `gte` (≥), `lte` (≤), `gt` (>), `lt` (<), `eq` (equals / flag is set), `neq` (not-equals / flag is not set)

```json
{
  "id": "marcus_s1",
  "session_type": "normal",
  "unlock_after": null,
  "prerequisite_flags": [],
  "interstitial": "Marcus is somewhere inside the noise of his own thoughts today.",
  "opener_block": [
    {
      "conditions": [{ "type": "prior_trust", "op": "gte", "value": 55 }],
      "text": "He looks up before you reach the door. Rare."
    },
    {
      "conditions": [],
      "text": "The canvas gets a long look before you do."
    }
  ],
  "beats": [
    {
      "speaker": "marcus",
      "text": "You're not from around here.",
      "choices": [
        {
          "label": "No. But I know your work.",
          "effects": [{ "trust_delta": 8, "set_flag": "flattery_used" }],
          "lock_condition": null
        },
        {
          "label": "I represent the Loft Gallery. We have a show next month.",
          "effects": [{ "trust_delta": 5, "set_flag": "direct_used" }],
          "lock_condition": null
        },
        {
          "label": "I heard you're the one to know.",
          "effects": [{ "trust_delta": 12, "set_flag": "insider_path_open" }],
          "lock_condition": { "type": "trust", "op": "gte", "value": 55 }
        },
        {
          "label": "I came back because I owe you an apology.",
          "effects": [{ "trust_delta": 6, "set_flag": "apology_given" }],
          "lock_condition": { "type": "flag", "op": "eq", "value": "money_first" }
        }
      ]
    }
  ]
}
```

**Condition type reference:**

| `type` | `op` values | `value` | Lock class when unmet | Reads |
|---|---|---|---|---|
| `trust` | `gte`, `lte`, `gt`, `lt` | int | TL | `trust_stored` (live, persisted — never `trust_effective`) |
| `prior_trust` | `gte`, `lte`, `gt`, `lt` | int | TL | trust recorded at the prior session's exit |
| `flag` | `eq` (set), `neq` (not set) | flag_id string | PEL | the NPC's own flag dictionary |
| `world_flag` | `eq`, `neq` | flag_id string | PEL | `SceneActManager.has_flag(key)` |
| `prior_outcome` | `eq`, `neq` | outcome string | PEL | prior session result |
| `composite` | — | `{ "op": "and"|"or", "conditions": [...] }` | TL if the failing leaf is trust-keyed, otherwise PEL | its leaves |

There is no `visible` or `lock_reason` field: an unmet condition of either class removes the choice from the rendered list. Legacy `visible` / `lock_reason` keys in old content are ignored with a deprecation warning.

## Alternatives Considered

### Alternative A: nathanhoad's Dialogue Manager plugin
- **Description**: A popular Godot 4 addon using a custom `.dialogue` DSL text format. Provides a `DialogueManager` singleton, condition/mutation evaluation against a game state node, and example balloon UI scenes meant to be replaced.
- **Pros**: Proven runtime parser; writer-friendly DSL; active community; handles conventional dialogue trees well.
- **Cons**: *(re-worded 2026-10-22)* With TL choices now invisible, the plugin could express the lock model by omitting choices, so the original UI-based objection no longer carries the decision. The remaining objections stand: the `npc_consistency` trust noise computed at session entry sits outside the plugin's condition evaluation loop. The `.dialogue` DSL's if/else block structure does not map to the GDD's beat/choice/lock_condition model cleanly; significant custom wrapper code would be required, negating the plugin's value proposition.
- **Rejection Reason**: Trust semantics (`trust_stored` gating, `trust_effective` portrait noise, session-exit commits, S3 outcome tables, openers keyed on prior-session results) sit outside the plugin's condition model and would need a custom evaluation layer around it. The decision to build custom stands; the rationale is narrower than originally written.
- **Reconsideration trigger**: Re-evaluate only if the authoring cost of raw JSON becomes the bottleneck (see Risks); user preference for this plugin as an authoring tool is noted.

### Alternative B: JSON data + nathanhoad plugin as authoring layer only
- **Description**: Writers author in `.dialogue` format; a build-time converter generates JSON that the custom runtime reads. Plugin used as authoring tool only, not at runtime.
- **Pros**: Writer-friendly authoring experience; preserves the custom runtime.
- **Cons**: Requires building and maintaining a converter; creates a two-format pipeline that diverges under content iteration. The `.dialogue` format's if/else blocks still do not map to PEL/TL lock conditions cleanly — the converter would need to invent conventions not supported by the plugin's syntax.
- **Rejection Reason**: Converter maintenance cost without clear authoring benefit over well-documented JSON; DSL mismatch means the converter solves only a partial problem.

## Consequences

### Positive
- Full control over PEL/TL distinction, `npc_consistency` noise, and the 8-state machine — no plugin fighting the design
- JSON is human-readable, diff-friendly, and editable in any text editor without Godot
- No third-party plugin dependency — no compatibility risk on future Godot upgrades
- `LockCondition` evaluator is testable in isolation with GdUnit4 unit tests
- `LockResult` typed return keeps condition evaluation statically typed throughout

### Negative
- No ready-made authoring tooling — writers edit raw JSON. Authoring errors (malformed JSON, missing fallback outcomes) are caught at load time, not edit time
- Authoring friction increases with NPC count — at 20+ NPCs, consider commissioning a Godot editor plugin for dialogue authoring or re-evaluating nathanhoad's plugin
- State machine and condition evaluator are bespoke; no community knowledge base to draw from

### Risks
- **JSON authoring friction at scale**: Mitigated by clear JSON schema documentation, a validator script (`tools/validate_dialogue.gd`), and authoring guidelines in the GDD Narrative Authoring Standards section. Re-evaluate at 10 NPCs.
- **`String.split()` crash on empty JSON fields**: Fixed in Godot 4.6.2 and carried forward. Confirm project and CI export templates are on 4.7 (CI was bumped from 4.6 on 2026-10-21). Affects JSON parsing of empty string fields in session files.
- **`duplicate_deep()` required for nested Resources**: If `NpcState` is a `Resource` subclass stored inside `DialogueMemory`, use `duplicate_deep()` (4.5+) for any copy operation. Plain `duplicate()` produces shared references that silently corrupt NPC state across sessions.
- **Performance at cold load**: JSON parsing is synchronous. Mitigated by loading sessions on-demand. Validate with profiling at first content-complete milestone.
- **Missing fallback outcome (authoring error)**: `DialogueManager` asserts in debug, emits warning and uses hardcoded fallback in release. See Acceptance Criteria 99–101.
- **Autoload scene-tree coupling**: `DialogueManager` must never call `get_node()` into the active scene. Enforced in code review; violation creates hidden dependencies and breaks signal architecture.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `dialogue-system.md` | `DialogueSession` resource type — authored content, not hardcoded arrays | JSON files parsed into typed GDScript objects at load time |
| `dialogue-system.md` | `DialogueMemory` persistent Dictionary | `DialogueMemory` Resource subclass with `serialize()` / `deserialize()` API |
| `dialogue-system.md` | PEL and TL choices are both not rendered while unmet (GDD Rules 2.2, 2.3) | `LockCondition.evaluate()` returns `LockResult` with `lock_class`; `DialogueScreen` instantiates buttons only for `"none"` |
| `dialogue-system.md` | 8-state `DialogueManager` state machine | Implemented as GDScript state machine in `dialogue_manager.gd` (Autoload) |
| `dialogue-system.md` | `npc_consistency` noise computed at session entry, cached for session | `EVALUATING` state computes `trust_effective` once; it drives portrait state only. `LockCondition.evaluate()` gates on `trust_stored` (GDD Formula 3) |
| `dialogue-system.md` | Lock condition types (flag set / not set, trust threshold, composite) | `LockCondition` supports `trust`, `prior_trust`, `flag`, `world_flag`, `prior_outcome`, `composite`; JSON `lock_condition` object specifies `type` / `op` / `value` |
| `dialogue-system.md` | Signals on session end for downstream systems (Reputation, Show Outcome) | `session_completed` signal carries result dict; downstream systems connect and read as needed |

## Performance Implications
- **CPU**: Negligible — dialogue is turn-based; no per-frame evaluation. Condition evaluation fires only on beat load and choice render.
- **Memory**: `DialogueMemory` is one Resource in memory for the full session. Session JSON files loaded on-demand, freeable after session exit. Estimated peak: < 1 MB for full NPC roster.
- **Load Time**: JSON parsing is synchronous; each session file < 10 KB estimated. Load on first access, not at startup. Profile at content-complete milestone.
- **Network**: N/A — single-player.

## Migration Plan
No existing dialogue code to migrate — the prototype (`prototypes/artist-dialogue/`) is throwaway per prototype rules. The custom implementation starts from scratch in `src/dialogue/`.

## Validation Criteria
- `LockCondition` GdUnit4 unit tests: PEL evaluation returns `lock_class == "pel"` and `locked == true`; TL evaluation returns `lock_class == "tl"`; trust-threshold evaluation uses `trust_stored` (never `trust_effective`)
- `DialogueMemory` round-trip: `serialize()` → `deserialize()` produces identical state for all NPC state fields
- `DialogueManager` state machine: all 8 states reachable; invalid transitions do not fire; input is disabled during `APPLYING_EFFECT`
- All 104 Acceptance Criteria from `design/gdd/dialogue-system.md`

## Related Decisions
- `design/gdd/dialogue-system.md` — full system specification this ADR implements
- Save/Load ADR (to be written) — must consume `DialogueMemory.serialize()` schema defined here
