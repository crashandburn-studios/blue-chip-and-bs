# Control Manifest

> **Engine**: Godot 4.7 (final)
> **Last Updated**: 2026-10-22
> **Manifest Version**: 2026-10-22
> **ADRs Covered**: ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007, ADR-0008, ADR-0009 (Accepted) — plus **ADR-0010 (Proposed)** in the clearly marked *Provisional* block of the Core Layer; those rules are not binding until ADR-0010 is Accepted
> **Status**: Active — regenerate with `/create-control-manifest update` when ADRs change
> **Change 2026-10-22**: ADR-0002/0003/0008/0009 amended for the Reputation System revision (EC-SAVE-10 step 5, `show_resolved` ordering contract, Reputation stub removed); ADR-0010 provisional rules added. Stories written against the 2026-07-06 manifest should be re-checked by `/story-readiness`.

This manifest is a programmer's quick-reference extracted from all Accepted ADRs,
technical preferences, and engine reference docs. For the reasoning behind each
rule, see the referenced ADR.

---

## Foundation Layer Rules

*Applies to: scene management, event architecture, save/load, engine initialisation
(ADR-0002 Save/Load, ADR-0003 Scene/Act, ADR-0004 NPC/Character, ADR-0009 GameCoordinator portion)*

### Required Patterns

- **Autoloads must be ordered exactly**: SaveSystem(1) → SceneActManager(2) → ArtworkCatalog(3) → DialogueManager(4) → LocationManager(5) → ShowOutcomeManager(6) → WallArrangementManager(7) → *ReputationSystem(8) — Vertical Slice tier, provisional, see ADR-0010 block* — source: ADR-0005, ADR-0006, ADR-0007, ADR-0008
- **`SaveSystem` must use a registration-based serializer pattern**: systems call `SaveSystem.register_serializer(key, serialize_fn, deserialize_fn)` in `_ready()`; `SaveSystem` must never hold direct references to game systems — source: ADR-0002
- **Save file must be JSON at `user://save/game.json`**, human-readable, version-controlled diff-friendly — source: ADR-0002
- **Writes must be atomic**: write to `game.json.tmp`, then delete existing `game.json` (if present), then rename `.tmp` over it — required for Windows compatibility (`DirAccess.rename()` fails with `ERROR_ALREADY_EXISTS` on Windows if destination exists) — source: ADR-0002
- **Use `DirAccess.make_dir_recursive("user://save")`** (virtual path variant) — not `make_dir_recursive_absolute()` — source: ADR-0002
- **Always check `FileAccess.store_string()` return value** (returns `bool` since Godot 4.4) — emit `save_failed` if `false` — source: ADR-0002
- **Saves must occur at exactly five triggers**: NPC session exit (`session_completed`), location transition (before scene change), show resolution (`act_show_completed`), loft arrangement change (`arrangement_changed`), new-game initialization (`game_initialized(true)`) — never mid-session — source: ADR-0002
- **`session_completed` and `arrangement_changed` save triggers must be suppressed** while `ShowOutcomeManager` is in `HOSTING` or `RESOLVING` state; defers to `act_show_completed` — source: ADR-0002
- **Scene transitions must block on save**: sequence is `scene_transition_requested` → `save_game()` → `save_completed` → scene change; `change_scene_to_file()` (or SceneContainer swap) must not fire until `save_completed` — source: ADR-0002, ADR-0009
- **`GameCoordinator` must perform post-load cleanup (EC-SAVE-10) in fixed order**: (1) `SceneActManager.cleanup_expired_show_flags()`, (2) `WallArrangementManager.validate_slot_ids()`, (3) `DialogueManager.clamp_rotation_indices()`, (4) `WallArrangementManager.clear_sold_artwork_flags()`, (5) `ReputationSystem.recompute(&"load")` — before any system transitions to IDLE. Step 5 was added by the 2026-10-22 ADR-0002 amendment; Reputation is Vertical Slice tier, so until `ReputationSystem` exists step 5 is a `TODO(Reputation)` stub — source: ADR-0002 (amended)
- **Duplicate `register_serializer()` key must assert in debug builds** — silent overwrite would cause data loss — source: ADR-0002
- **`SceneActManager` must own `world_state: Dictionary[String, Variant]` exclusively** — all reads/writes go through its public API; no direct dictionary access from outside — source: ADR-0003
- **`world_state` keys must always be `String`, never `StringName`** — composite/dot-notation keys built via `_make_key()` must always return `String` — source: ADR-0003
- **Act and scene definitions must be authored `.tres` Resource files** (`ActDefinition`, `SceneDefinition`, `FlagAssignment`, `SceneInteractable`) — source: ADR-0003
- **All `ActDefinition` copies must use `duplicate_deep()`**, never `duplicate()` — `Array[FlagAssignment]` is a nested Resource array; shallow copy shares instances and corrupts data silently — source: ADR-0003
- **`act_show_completed()` must guard against re-entry**: must not increment `current_act` beyond 5, and must check `current_act` hasn't already advanced before writing `flags_on_enter` — source: ADR-0003
- **Scene transitions must be authorized only via `SceneActManager.request_transition()`**, which emits `scene_transition_requested` for `GameCoordinator` to consume — source: ADR-0003
- **All signal parameter types must use `class_name`-registered classes**; receiving methods must use identical type signatures or a runtime warning fires — source: ADR-0001, ADR-0003
- **`NpcSystem` must be a root scene node, not an Autoload** — it calls `SaveSystem.register_serializer()` in `_ready()`; scene node `_ready()` fires after all Autoloads are initialized, eliminating ordering hazards — source: ADR-0004
- **`CharacterDefinition` must `extends RefCounted`** (not `Object`, not `Resource`) — required for EC-15 reference stability at act-boundary catalog swap — source: ADR-0004
- **`NpcSystem` must register itself in the `"npc_system"` group** for discovery by subscribers — source: ADR-0004
- **All subscribers to `NpcSystem` must use deferred signal connection**: `await get_tree().process_frame` before `get_tree().get_nodes_in_group("npc_system")` in `_ready()` — mandatory, and safe only because NpcSystem is in the root scene at startup — source: ADR-0004
- **Act variant character files must use shallow merge only** (`[npc_id]_act[N].json`): `base_def.duplicate()` first (mandatory — prevents catalog aliasing), then top-level key replacement only — never a recursive/deep merge — source: ADR-0004
- **`contact_priority` (and similarly nullable fields) must parse JSON absence as `null`, not `0`** — use `json_dict.get("contact_priority", null)`, never `json_dict["contact_priority"]` — source: ADR-0004
- **`set_permanently_departed()` must be called exclusively by the save/load deserializer** — gameplay code must never call it directly — source: ADR-0004
- **`NpcSystem` must call `SceneActManager.has_flag()` for all availability-window flag evaluation** — no direct `world_state` dict access — source: ADR-0003, ADR-0004
- **`GameCoordinator` must be the persistent root node of `res://main.tscn`**; game scenes load into a `SceneContainer` (empty sibling `Node`) via `load() + instantiate() + add_child()` — source: ADR-0009
- **`change_scene_to_file()` must never be called from GameCoordinator** — it replaces `SceneTree.current_scene` (= main.tscn), destroying GameCoordinator and UIManager — source: ADR-0009
- **All game scenes must extend `GameScene` (not `Node2D` directly)** and call `SceneActManager.on_scene_loaded()` in `_ready()` — source: ADR-0009
- **GameCoordinator's blot transition gate is two-condition**: both `blot_mid_hold` AND `save_completed` must be true before the scene swap executes — source: ADR-0009

### Forbidden Approaches

- **Never use `ConfigFile` for save data** — flat key/section structure is poorly suited to nested NPC/dialogue state; inconsistent with the project's JSON convention — source: ADR-0002
- **Never use binary `var_to_bytes`/`bytes_to_var` for save data** — not human-readable, not guaranteed stable across engine versions, not diff-friendly, does not survive engine upgrades — source: ADR-0002
- **Never store `world_state` as `Dictionary[StringName, Variant]`** — `StringName + "." + StringName` produces a `String` in GDScript 4, causing silent lookup failures against StringName keys — source: ADR-0003
- **Never split act progression and world_state into separate Autoloads (`ActManager` / `WorldStateManager`)** — act advancement must write world_state flags; splitting introduces cross-Autoload ordering/signal coupling for no benefit — source: ADR-0003
- **Never embed `world_state` inside `DialogueMemory`** — world_state is read by Show Outcome, Loft/Wall, Scene/Act, and all condition evaluators, not just Dialogue; embedding creates false coupling — source: ADR-0003
- **Never define `CharacterDefinition` as `extends Resource` + `.tres` files** — `.tres` requires the Godot Editor to author, contradicting the writer-editable JSON requirement established by ADR-0001 — source: ADR-0004
- **Never define `CharacterDefinition` as `extends Object`** — no reference counting; the runtime may free the object mid-use at act-boundary catalog swap, violating EC-15 — source: ADR-0004
- **Never register `NpcSystem` as an Autoload** — `SaveSystem.register_serializer()` call in `_ready()` would crash if Autoload order is wrong; this is a silent, reorder-fragile hazard — source: ADR-0004
- **Never call `act_def.duplicate()` (shallow) on `ActDefinition`** — must use `duplicate_deep()` — source: ADR-0003
- **Never let `SaveSystem` hold any direct reference to a game system** — all connections go through `GameCoordinator` — source: ADR-0002
- **Never use `get_node()` from an Autoload into the active scene tree** — breaks signal architecture, creates hidden dependencies (enforced in code review) — source: ADR-0001, ADR-0003

### Performance Guardrails

- **Save/serialize**: JSON serialization of full NPC roster estimated < 5 ms; save file target < 50 KB (revisit async write via `Thread` if > 100 KB) — source: ADR-0002
- **Save/load**: full save file load estimated < 10 ms; not on critical load path — source: ADR-0002
- **`world_state`**: estimated < 200 keys at full content-complete scope; negligible memory — source: ADR-0003
- **Act/scene `.tres` load**: 5 act files + ~10 scene files estimated < 5 ms total at startup — source: ADR-0003
- **NpcSystem catalog**: ~20 `CharacterDefinition` objects; JSON parsing for ~20 files estimated < 10 ms at startup — source: ADR-0004
- **`get_characters_at_location()`**: O(N×M), N≤20, M≤8 — must not be called per-frame; Location/Navigation System owns the caching contract (NPC-4) — source: ADR-0004

---

## Core Layer Rules

*Applies to: core gameplay loop, main player systems (ADR-0001 Dialogue, ADR-0006 Location/Navigation)*

### Required Patterns

- **Dialogue system must be custom GDScript with JSON content files** — no third-party plugin dependency — source: ADR-0001
- **`DialogueManager` (Autoload) must implement exactly the 8-state machine**: `IDLE → EVALUATING → NARRATING → AWAITING_CHOICE → APPLYING_EFFECT → TRANSITIONING → RESOLVING_S3 → EXITING`; all transitions explicit and guarded; input disabled during `APPLYING_EFFECT` — source: ADR-0001
- **`DialogueManager` must never hold direct references to scene-tree nodes** — all active-scene communication via signals and method parameters, never `get_node()` — source: ADR-0001
- **`LockCondition.evaluate()` must return a typed `LockResult`** with `locked: bool`, `lock_class: String ("pel"|"tl"|"none")`, `reason: String` (always empty; no `lock_reason` is authored) — evaluates on `trust_stored`, never `trust_effective` — source: ADR-0001 (amended 2026-10-22)
- **`DialogueScreen` instantiates a choice button only for `lock_class == "none"`**: both `"pel"` and `"tl"` choices are not rendered (no greyed button, no reason text, no gap) — source: ADR-0001 (amended 2026-10-22), GDD Rules 2.2/2.3
- **Use `JSON.parse_string()`** — never the deprecated two-step `JSON.new()` + `parse()` pattern — always null-check the return before use — source: ADR-0001
- **If `DialogueMemory` stores nested Resource subclasses (e.g. `NpcState`), use `duplicate_deep()` (4.5+)** — plain `duplicate()` produces shared references that silently corrupt NPC state — source: ADR-0001
- **`npc_consistency` noise must be computed once at session entry and cached**; `trust_effective` drives **portrait state only**; the condition evaluator gates on `trust_stored` — source: ADR-0001 (amended 2026-10-22), GDD Formula 3
- **Condition objects use the three-field shape**: `type`, `op`, `value` — supported `op` values: `gte`, `lte`, `gt`, `lt`, `eq`, `neq` — source: ADR-0001
- **`LocationDefinition` must be authored as `.tres` Resource files** — the one JSON-convention exception, justified by Inspector-native types (`Vector2`, enum, `StringName`) — source: ADR-0006
- **`LocationDefinition` fields are immutable after catalog load** — no runtime mutation — source: ADR-0006
- **LOC-1 availability must check, in order**: loft always available → act range → `required_flag` → `blocked_by_flag` — source: ADR-0006
- **Flag key construction in Location/Navigation must produce plain `String` keys** (mirrors ADR-0003 constraint) via `_make_loc_key()` — source: ADR-0006
- **TRANSITIONING state must never be persisted (EC-L8)** — `_deserialize()` always restores to `IDLE_AT_LOCATION` — source: ADR-0006
- **The loft (`&"players_loft"`) must always be available** — TRANSITIONING must never strand the player permanently — source: ADR-0006
- **`SceneActManager` must define `on_scene_loaded()` / `on_scene_load_failed()`** emitting `scene_transition_complete(location_id)` / `scene_transition_failed()` — resolves OQ-LOC-1 — source: ADR-0003 (amended), ADR-0006
- **`SaveSystem.register_serializer("location_manager", ...)`** must persist only `current_location_id` — visited state lives in world_state — source: ADR-0006
- **Cast save data defensively**: `StringName(String(data.get("current_location_id", ...)))` — explicit `String()` intermediate guards against corrupted non-string save Variants — source: ADR-0006
- **`assets/data/locations/*.tres` must be included in the export preset resource include filter** — omission causes silent empty registry in shipped builds (no crash, but all travel blocked) — source: ADR-0006

### Forbidden Approaches

- **Never adopt nathanhoad's Dialogue Manager plugin (or JSON+plugin hybrid) as-is** — trust semantics (`trust_stored` gating, `trust_effective` portrait noise, session-exit commits, S3 tables) sit outside the plugin's condition model and would need a custom layer around it — source: ADR-0001
- **Never store `LocationDefinition` as JSON** — `Vector2`, `StringName`, and enum types require manual parsing and lose Inspector dropdowns; rejected in favor of the `.tres` exception — source: ADR-0006
- **Never define locations as inline GDScript constants** — content belongs in data files, not code; designers cannot add locations without code edits — source: ADR-0006
- **Never let GameCoordinator emit its own ad hoc `scene_ready` signal to LocationManager** — routes location transitions only through `SceneActManager`, keeping LocationManager's external dependency surface limited to one system — source: ADR-0006
- **Never call `set string.split()` assumptions predating Godot 4.6.2** — the empty-string split crash fix must be present (confirm CI/export templates pinned ≥4.6.2, carried forward into 4.7) — source: ADR-0001

### Performance Guardrails

- **Dialogue**: condition evaluation only fires on beat load/choice render — never per-frame; `DialogueMemory` estimated < 1 MB peak; session JSON files < 10 KB each, loaded on-demand — source: ADR-0001
- **Location availability**: `_is_available()` ≈ 4 comparisons + ≤2 flag lookups per location; ~90 ops for 15 locations — negligible — source: ADR-0006
- **Location load**: `DirAccess` scan + ~15 `ResourceLoader.load()` calls estimated 5–20 ms; not on critical load path — source: ADR-0006

### Provisional — Reputation System (ADR-0010, **Proposed**, Vertical Slice tier)

*These rules come from a Proposed ADR and are NOT binding until ADR-0010 is Accepted (stories referencing a Proposed ADR are blocked). They are listed so nothing built now contradicts them.*

**Required Patterns**
- **`ReputationSystem` is Autoload #8 with no `class_name`** (an Autoload cannot reuse its own name as `class_name`); it registers the `"reputation"` serializer in `_ready()` — source: ADR-0010
- **All dependencies are injected by `GameCoordinator` through an idempotent `configure(trust_reader, met_checker, id_validator, act_provider, flag_setter, flag_clearer, weights_override)` using `Callable`s**, called after NpcSystem discovery and before `game_initialized`; `recompute()` before `configure()` is a `push_error` + no-op; every Callable is checked with `is_valid()` — source: ADR-0010
- **`GameCoordinator` wires all triggers with handler methods that take the signal's full argument list**: `trust_changed` → `mark_dirty()`; `session_completed` → `recompute(&"session")` before `save_game()`; `show_resolved` → `recompute(&"show")`; `load_completed` → `recompute(&"load")` (EC-SAVE-10 step 5); `game_initialized(true)` → `recompute(&"init")`; act advance → `set_act_checkpoint()` — source: ADR-0010
- **Only the `&"session"` reason honours the dirty flag**; `show`, `load`, `init`, `trust_event` always run — source: ADR-0010
- **The re-entrancy guard is a wrapper around an implementation function** (GDScript has no `try/finally`); a dropped nested request sets `_dirty`; `_score` and `_tier` are assigned before any flag write — source: ADR-0010
- **Tier flags `reputation.tier.<tier>` are plain `String` keys; set the new flag first, then `clear_flag` the old one**, so an observer never sees zero — source: ADR-0010, ADR-0003
- **Tier classification compares integer thousandths** (`roundi(score * 1000.0)`), not raw floats — source: ADR-0010
- **Reads use `trust_stored` via `DialogueMemory.get_trust(npc_id)`** (never `trust_effective`); "met" means the `npc.introduced.<npc_id>` flag; weights come from `assets/data/reputation/npc_weights.json`, validated once in `configure()` — source: ADR-0010
- **Persist only `history`, `last_tier`, `checkpoint_score`** (never the score); deserialize defensively — accept `TYPE_INT` and `TYPE_FLOAT`, reject non-finite values, drop malformed entries, clamp the checkpoint — source: ADR-0010
- **`assets/data/reputation/*.json` must be included in the export preset resource filter** — source: ADR-0010

**Forbidden Approaches**
- **Never expose the raw reputation score** (no public method, signal, UI or flag returns it); read `get_reputation_tier()`, `get_reputation_trend()` or the tier flags — source: ADR-0010
- **Never set a world_state flag to `false` to turn it off** — `has_flag` is presence-based; use `clear_flag` — source: ADR-0010, ADR-0003
- **Never use `Callable.bind()` to add a constant argument to a signal connection** (bound arguments are appended after the signal's own) — source: ADR-0010
- **Never let `ReputationSystem` subscribe to other systems' signals itself**, and never recompute on every `trust_changed` — source: ADR-0010, ADR-0009
- **Never validate data from `JSON.parse_string` with `is int` / `TYPE_INT` alone** — every JSON number parses as float — source: ADR-0010
- **Show Outcome never writes the Reputation System** (no `add_reputation_delta`) — it influences reputation only through `DialogueMemory.set_trust` — source: ADR-0008 (amended), ADR-0010

**Performance Guardrails**
- **`recompute()`**: O(weighted NPCs ≈ 5–8) `Callable` calls, < 0.1 ms; event-driven, ~100–200 calls per playthrough, never per frame; history ~8–20 KB of the 50 KB save budget — source: ADR-0010

---

## Feature Layer Rules

*Applies to: secondary mechanics (ADR-0005 Artwork, ADR-0007 Loft/Wall Arrangement, ADR-0008 Show Outcome)*

### Required Patterns

- **`ArtworkItem` must `extends RefCounted`** — multiple systems hold references to catalog entries; ensures valid in-flight references during concurrent session mutation — source: ADR-0005
- **`ArtworkCatalog` must be Autoload #3** (after SaveSystem, SceneActManager) — guarantees `register_serializer()` safety in `_ready()` — source: ADR-0005
- **Layer A (permanent identity) and Layer B (social metadata) fields on `ArtworkItem` are immutable after catalog load** — no system may modify them — source: ADR-0005
- **Layer C (runtime state) fields are mutated by direct field writes** on the `ArtworkItem` reference returned by `get_artwork(id)` — `ArtworkCatalog` does not gate writes — source: ADR-0005
- **NEGOTIATING ownership state must collapse to UNCLAIMED on save/load restore** (Rule 13) — enforced centrally in `_deserialize()` — source: ADR-0005
- **`minimum_price` must be clamped to `asking_price`** at load time if authored `minimum_price > asking_price`, with an error log — source: ADR-0005
- **Cursed artwork magnitude sum must be floored to 1** if triggered curse effects sum to 0 (AC-ART-011) — canonical value lives in `ArtworkCatalog.get_curse_magnitude_sum()`; Show Outcome must not apply its own floor — source: ADR-0005
- **`ownership_state` transition to SOLD must have a single writer**: `ArtworkCatalog.mark_artwork_sold(artwork_id)`, called by ShowOutcomeManager — idempotent; does not clear `wall_slot_id` or change `current_location` — source: ADR-0005, ADR-0008
- **`artist_id` references must be validated against `NpcSystem.is_valid_npc_id()`** at catalog load time; log warning (do not remove artwork) on invalid reference — source: ADR-0005
- **Use typed collection declarations in implementation**: `Dictionary[String, ArtworkItem]`, `Array[Dictionary]` for `npc_reactions`/`curse_effects` — untyped forms defeat static type inference — source: ADR-0005
- **`PlacementSlot` Layer A must be `@export`-authored `.tres`**; Layer B (`current_artwork_id`, `hung_in_act`) must be plain (non-`@export`) runtime vars managed exclusively by `WallArrangementManager` — source: ADR-0007
- **`LoftReaction`, `LoftReactionCondition`, `ArrangementClue`, `ClueSlotCondition` must `extends RefCounted`** (JSON-loaded) — matches their JSON-loaded containers (CharacterDefinition, ArtworkItem) — source: ADR-0007
- **`WallSnapshot` must be ephemeral** — built on demand via `build_snapshot()`, never persisted to disk, garbage-collected after use — source: ADR-0007
- **Serializer key must be `"wall_arrangement"`**, not `"artwork_state"` — avoids confusion with ArtworkCatalog's `"artwork_catalog"` key — source: ADR-0007
- **`can_place()` must guard**: artwork must be `OWNED_STORAGE`, slot must be empty, and artwork dimensions must fit slot `max_width`/`max_height` — source: ADR-0007
- **`place_artwork()` must set** `artwork.ownership_state = OWNED_DISPLAYED`, `artwork.wall_slot_id`, `slot.current_artwork_id`, and both `hung_in_act` values equal to `SceneActManager.get_current_act()` — source: ADR-0007
- **The system must not surface any arrangement score or optimization signal to the player** — feedback is NPC dialogue only (Pillar 2) — source: ADR-0007
- **`KNOWN_MOVEMENTS` constant must be kept in sync with authored ArtworkItem `movement` values manually** — omitted movements silently read as temperature 0 — source: ADR-0007
- **`required_adjacent_movements` must remain untyped (`Array`)** — `Array[Array[StringName]]` nested generics unsupported in GDScript 4.x; comment required at the declaration — source: ADR-0007
- **`ShowDefinition`, `WalkInEntry`, `ShowCrasherEntry` must be `.tres` Resources** — third documented `.tres` exception (after LocationDefinition, PlacementSlot) — source: ADR-0008
- **`ShowReaction`, `ShowReactionCondition`, `TrustBandBark` must `extends RefCounted`** (JSON-loaded, live inside CharacterDefinition) — source: ADR-0008
- **`ShowResult` must `extends RefCounted`**, ephemeral, never persisted — source: ADR-0008
- **`ShowOutcomeManager` must be Autoload #6**; registers two serializer keys: `"show_outcome"` (fired reactions, last-show history, hosted-this-act) and `"show_interest_state"` (interest flag expiry metadata) — kept separate because SaveSystem's EC-SAVE-10 expiry cleanup reads `"show_interest_state"` independently — source: ADR-0008
- **`dialogue_session_id` values must be globally unique across all CharacterDefinition JSON files** (namespaced per NPC, e.g. `"marcus_act1_hostile_arrival"`) — `_fired_once_reactions` keys on this — source: ADR-0008
- **`roundi()` tie-breaking behavior must be verified against SO-S5 boundary thresholds** before any tuning-constant change ships — source: ADR-0008
- **`show_hosted_this_act` reset must also occur in `_deserialize_show_outcome()`**, not only via the `act_boundary_entered` signal — source: ADR-0008
- **The Economy stub interface must exist before any Show Outcome story is implemented (AC-83)**: `src/economy/economy_system.gd` (`add_cash`, `deduct_cash`, `apply_show_multiplier`). There is **no Reputation stub** — `src/reputation/reputation_system.gd` and `add_reputation_delta` were removed from ADR-0008 on 2026-10-22; Show Outcome has no Reputation interface — source: ADR-0008 (amended)
- **`ShowOutcomeManager` must emit `show_resolved` after the last show-night `DialogueMemory.set_trust` call and before it calls `SceneActManager.act_show_completed()`** — GameCoordinator's reputation recompute listens to `show_resolved` and must finish before the act advances (signals are synchronous) — source: ADR-0008 (amended 2026-10-22), ADR-0010
- **`assets/data/loft/*.tres` and `assets/data/show/*.tres` must be included in the export preset resource filter** — source: ADR-0007, ADR-0008

### Forbidden Approaches

- **Never author `ArtworkItem` as `extends Resource` + `.tres`** — non-writer-editable; inconsistent with established JSON convention; nested Layer B fields would need cross-GDD Resource coordination — source: ADR-0005
- **Never author `ArtworkItem` as `extends Object`** — no reference counting; risks use-after-free with multiple concurrent references — source: ADR-0005
- **Never centralize Layer C writes behind `ArtworkCatalog` setter methods** (e.g. `set_ownership_state()`) — over-engineered for MVP; field ownership is documented by convention (GDD Rule 5), not runtime-gated — source: ADR-0005
- **Never author `LoftReaction` as `extends Resource`/`.tres` embedded in CharacterDefinition** — would contradict ADR-0004's established JSON convention for character data — source: ADR-0007
- **Never make `WallArrangementManager` a scene node (like NpcSystem)** — its callers (Show Outcome, UI) need direct Autoload access; the NpcSystem ordering concern does not apply here — source: ADR-0007
- **Never author `PlacementSlot` as JSON** — adjacency lists and enums are cumbersome in JSON; Inspector context is more useful, and layout changes rarely — source: ADR-0007
- **Never call `ResourceLoader.load()` on a `PlacementSlot .tres` file from outside `WallArrangementManager`** — returns the same cached object with potentially modified Layer B runtime state — source: ADR-0007
- **Never author `ShowDefinition` as JSON** — nested `Array[WalkInEntry]`/`Array[ShowCrasherEntry]` sub-objects and ranged floats are cleaner in Inspector; edit frequency is extremely low (2–3 files/act) — source: ADR-0008
- **Never author `ShowReaction` as `extends Resource`/`.tres`** — would break CharacterDefinition's established JSON convention — source: ADR-0008
- **Never use an inline untyped `Dictionary` for `ShowResult`** — a typed RefCounted class is required for testability and formula-correctness enforcement — source: ADR-0008
- **Never merge `"show_outcome"` and `"show_interest_state"` into a single serializer key** — SaveSystem's EC-SAVE-10 expiry cleanup must read interest metadata independently of show history — source: ADR-0008

### Performance Guardrails

- **ArtworkCatalog**: `get_artwork(id)` O(1); `get_owned_displayed()` O(N), N≤100; full catalog < 1 MB; JSON load ~100 files < 20 ms — source: ADR-0005
- **WallArrangementManager**: `build_snapshot()` O(slots × max_adjacency) — MVP ≤18 lookups, post-expansion ≤30; `evaluate_loft_reactions()` O(reactions × conditions), always sub-millisecond — source: ADR-0007
- **ShowOutcomeManager**: all resolution formulas O(entries) or O(reactions × conditions); worst case ~80 condition checks, sub-millisecond; cache quality/controversy/temperature sub-scores locally within `begin_show()` rather than recomputing per call — source: ADR-0008

---

## Presentation Layer Rules

*Applies to: rendering, audio, UI, VFX, shaders, animations (ADR-0009 UIManager/CanvasLayer portions)*

### Required Patterns

- **UIManager must be a persistent child scene of GameCoordinator**, never an Autoload — CanvasLayer nodes must live in the main scene tree to composite correctly above game scenes — source: ADR-0009
- **CanvasLayer hierarchy must use fixed layer numbers**: 20 (semi-diegetic), 30 (non-diegetic), 35 (blot transition), 40 (modals), 50 (cursor) — source: ADR-0009
- **`mouse_filter` must be set on the root `Control` inside each CanvasLayer** (e.g. `SemiDiegeticRoot`, `NonDiegeticRoot`) — never on the `CanvasLayer` node itself, which has no `mouse_filter` property — source: ADR-0009
- **UIState machine must have exactly six states**: `WORLD, DIALOGUE, OVERLAY, MODAL, TRANSITION, SHOW_NIGHT` — source: ADR-0009
- **Input routing per state must follow the documented table** (e.g. TRANSITION suppresses all layers; MODAL sets Layer 30 to STOP and Layer 20 to IGNORE) — source: ADR-0009
- **Dismiss-on-click-outside logic in UI panels must use the `gui_input` signal**, never `_unhandled_input()`/`_input()` — `MOUSE_FILTER_IGNORE` does not suppress those — source: ADR-0009 (Finding S2)
- **`grab_focus()` on MODAL entry must target the first focusable Control** via `_set_first_gamepad_focus()` — sets keyboard/gamepad focus only; must not assume it affects mouse hover (Godot 4.6 dual-focus) — source: ADR-0009
- **All UIManager CanvasLayer children must set `process_mode = PROCESS_MODE_ALWAYS` explicitly** — required so UI keeps functioning while `get_tree().paused = true` during Settings — source: ADR-0009
- **`hotspot_suppression_changed(bool)` must be emitted whenever entering/exiting DIALOGUE, TRANSITION, or MODAL** — every scene's `HotspotController` must connect to it on `_ready()` — source: ADR-0009
- **Hotspot outlines must be diegetic world-space elements (node z_index 5) owned by each scene**, not by UIManager — source: ADR-0009
- **Blot transition must fire on every scene change** — no direct cuts — source: ADR-0009
- **GameCoordinator's scene swap must occur via `SceneContainer.add_child(instantiate())`**, never `change_scene_to_file()` — source: ADR-0009

### Forbidden Approaches

- **Never register UIManager as an Autoload** — Autoloads cannot correctly parent CanvasLayer nodes that must composite in the standard scene tree — source: ADR-0009
- **Never implement UI as fully distributed surfaces with no coordinating manager** — the UIState machine requires centralized input-routing authority to implement semi-diegetic exclusivity and blot suppression correctly — source: ADR-0009
- **Never let GameCoordinator own UIState directly** — mixes scene/save orchestration with UI surface state; keep the boundary clean — source: ADR-0009
- **Never assume `MOUSE_FILTER_IGNORE` suppresses `_unhandled_input()`/`_input()`** — it only suppresses GUI event dispatch through the Control propagation chain — source: ADR-0009 (Finding S2)

### Performance Guardrails

- **UIState transitions are event-driven** — `_apply_input_routing()` fires only on state change, not per-frame; `MOUSE_FILTER_IGNORE` propagation is O(subtree size), negligible — source: ADR-0009
- **UI surfaces are always loaded/hidden via `visible = false`, never freed/reloaded** — `main.tscn` loads once; no incremental load cost on scene transitions — source: ADR-0009

---

## Global Rules (All Layers)

### Naming Conventions

| Element | Convention | Example |
|---------|-----------|---------|
| Classes | PascalCase | `DialogueManager`, `ArtworkItem` |
| Variables/Functions | snake_case | `move_speed`, `get_current_artist` |
| Signals/Events | snake_case, past tense | `dialogue_completed`, `artwork_acquired` |
| Files | snake_case matching class | `dialogue_manager.gd` |
| Scenes/Prefabs | PascalCase matching root node | `DialogueManager.tscn`, `LoftRoom.tscn` |
| Constants | UPPER_SNAKE_CASE | `MAX_REPUTATION`, `BASE_CASH_START` |

### Performance Budgets

| Target | Value |
|--------|-------|
| Framerate | 60 fps |
| Frame budget | 16.6 ms |
| Draw calls | ≤ 1000 per frame |
| Memory ceiling | 512 MB |

### Approved Libraries / Addons

- **GdUnit4** — test framework addon (installed via AssetLib); enables headless CI via `tests/gdunit4_runner.gd`

### Forbidden Patterns (from technical-preferences.md)

- None configured yet — the "Forbidden Patterns" section of `technical-preferences.md` is an empty placeholder ("add as architectural decisions are made"). No project-wide forbidden patterns have been formally logged there yet; the ADR-sourced forbidden approaches above are the current enforceable set.

### Forbidden APIs (Godot 4.7)

None found — `docs/engine-reference/godot/VERSION.md` reports the full breaking-changes list (4.6→4.7) was audited against `src/` with no matches: `Object.is_class()` signature change, `RichTextLabel.add_image`/`update_image` parameter changes, `AudioEffectSpectrumAnalyzer.tap_back_pos` (removed), `ZIPPacker.start_file()`, `PhysicsServer2D` one-way collision parameter, `AudioStreamPlayer.area_mask` default change, `LookAtModifier3D.relative` default change. No source changes required for the 4.6→4.7 upgrade.

### Confirmed-Available Engine Features (safe to use, Godot 4.7)

- `Dictionary[K, V]` typed dictionaries (4.4+) — used for `world_state`, catalogs, `BarkKeyList`-wrapped bark keys
- `FileAccess.store_string()` returns `bool` (4.4+, was `void` in 4.3-) — return value must be checked
- `@export_group`, `@export_range`, `@export_multiline` — stable since 4.0
- `Array[T]` typed array exports — stable since 4.0
- `randi_range(from, to)` — correct GDScript 4 API
- `Tween.tween_await()` (new in 4.7) — available for signal-gated tween chains
- `Resource.duplicate_deep()` (added 4.5) — required wherever a Resource contains nested Resource arrays/dicts (see Forbidden Approaches above)
- Dual-focus system (4.6) — `grab_focus()` affects keyboard/gamepad focus only, independent of mouse hover
- Recursive `MOUSE_FILTER_IGNORE` propagation on `Control` (4.5+) — event-routing suppression only, not `_input()`/`_unhandled_input()` suppression

### APIs Requiring Verification Before Use (post-cutoff, per ADRs)

- `@export var flags: Array[FlagAssignment]` — confirm typed Resource array renders correctly in 4.7 Inspector (ADR-0003)
- `Dictionary[String, ArtworkItem]` / `Dictionary[StringName, PlacementSlot]` typed dict with RefCounted value type — confirm correctness in 4.7 (ADR-0005, ADR-0007)
- `DirAccess.get_files_at(...)` in headless/export builds — confirm it returns `.tres` files, and confirm export preset resource filters include all authored `.tres` directories (`locations/`, `loft/`, `show/`) (ADR-0006, ADR-0007, ADR-0008)
- `roundi()` tie-breaking (`roundi(5.5) = 6`, `roundi(-4.5) = -5`, away from zero) — verify against SO-S5 boundary thresholds before committing tier classification tests (ADR-0008)
- Nested `Array[WalkInEntry]`/`Array[ShowCrasherEntry]` Resource arrays authored in Inspector — verify serialize/deserialize correctness in 4.7 (ADR-0008)
- `mouse_filter = MOUSE_FILTER_IGNORE` recursive GUI-dispatch suppression on a root `Control` inside a `CanvasLayer` — verify in 4.7 beta before writing input routing stories (ADR-0009)
- SceneContainer pattern (`load().instantiate()` + `add_child()` swap) — verify a loft → gallery → loft round-trip leaves GameCoordinator/UIManager untouched (ADR-0009)

### Cross-Cutting Constraints

- All authored gameplay content (dialogue, NPCs, artworks) uses JSON; the only `.tres` exceptions are `LocationDefinition` (ADR-0006), `PlacementSlot` Layer A (ADR-0007), and `ShowDefinition`/`WalkInEntry`/`ShowCrasherEntry` (ADR-0008) — each justified individually by Inspector-native types and low edit frequency
- Any class that needs reference stability across a catalog swap or concurrent access (`CharacterDefinition`, `ArtworkItem`, and all JSON-loaded reaction/clue data classes) must `extends RefCounted`, never `Object` or `Resource`
- Nested typed collections (`Dictionary[String, Array[String]]`) are unsupported in 4.7 — wrap the collection in a plain object (see `BarkKeyList` precedent) instead of waiting for engine support
- No system may bypass its designated Autoload's public read/write API to touch another system's internal state directly (`world_state`, `_catalog`, `_slots`, etc.) — enforced by code review across every ADR
- Every Autoload/system that registers a `SaveSystem` serializer must do so in `_ready()`, honoring the fixed Autoload load order — never assume ordering is safe outside the documented sequence
- No system may surface numeric scores, reputation deltas, or financial totals directly to the player (Pillar constraint) — feedback must route through NPC dialogue/bark content only
- Every deserializer or JSON data loader must treat JSON numbers as floats (accept `TYPE_INT` and `TYPE_FLOAT`, then convert; reject `NaN`/`INF`) — a saved `2` returns as `2.0` — source: ADR-0010 (provisional; applies to all serializers regardless)
- `SceneActManager.has_flag(key)` is presence-based: remove flags with `clear_flag`, never `set_flag(key, false)` — source: ADR-0003, ADR-0010
