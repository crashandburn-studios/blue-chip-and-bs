# ADR-0004: NPC/Character System Architecture

## Status
Accepted

## Date
2026-05-25

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 are post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/current-best-practices.md` |
| **Post-Cutoff APIs Used** | `Array[CharacterDefinition]` typed arrays with RefCounted base class (confirmed supported in 4.x); `await get_tree().process_frame` for deferred signal connection (GDScript 4 await — stable) |
| **Verification Required** | (1) Confirm `class_name CharacterDefinition extends RefCounted` works as typed array element type in Godot 4.7 (`Array[CharacterDefinition]`); (2) Verify `get_tree().get_nodes_in_group("npc_system")` correctly returns NpcSystem when called one frame after root scene load — **only valid when NpcSystem is in the root game scene at startup, not dynamically loaded later**; (3) Confirm `JSON.parse_string()` null-return on parse failure is consistent in 4.7 — always null-check before accessing parsed dictionary; (4) Test shallow merge algorithm — confirm `base_def.duplicate()` before merge prevents dictionary aliasing with the live catalog entry |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 — `DialogueMemory` reads `trust_baseline` and `npc_consistency` from `CharacterDefinition` on first encounter; ADR-0002 — `NpcSystem` registers `"npc_state"` serializer with `SaveSystem`; ADR-0003 — `NpcSystem` calls `SceneActManager.has_flag()` for all availability window flag evaluation |
| **Enables** | ADR-0006 (Location/Navigation) — reads `get_characters_at_location()` / `get_character_location()` from NpcSystem; ADR-0007 (Loft/Wall) — reads `loft_reactions` from CharacterDefinition; ADR-0008 (Show Outcome) — reads `show_reactions` and `trust_band_barks` from CharacterDefinition |
| **Blocks** | All NPC-involving implementation stories — character catalog structure must be defined before Dialogue, Location, or Show Outcome systems can reference character data |
| **Ordering Note** | ADR-0001, ADR-0002, and ADR-0003 must be Accepted before this ADR can be Accepted |

## Context

### Problem Statement
Every system that involves named characters — Dialogue, Location/Navigation, Show Outcome, Loft/Wall Arrangement, Artwork Acquisition — needs to read character data from a shared catalog. No architectural decision currently defines the `CharacterDefinition` class structure, where character data lives, how `NpcSystem` is instantiated (Autoload vs. scene node), how act-boundary definition reloads work, or how the `character_definition_reloaded` signal is published to subscribers. These must be defined before any system can implement character access.

### Constraints
- Godot 4.7 / GDScript only
- `CharacterDefinition` must use `extends RefCounted` (not `Object`) for reference stability at act-boundary reload — GDD EC-15: when the catalog entry is swapped, in-flight callers retain a valid reference to the old definition for the duration of their call. `Object` is unsafe — no reference counting; the object may be freed if the catalog's reference drops before the caller finishes. `Resource` is acceptable per GDD Rule 2 but is unconventional for a JSON-populated data class that will never use `.tres` files.
- `NpcSystem` must be a root scene node, not an Autoload — it calls `SaveSystem.register_serializer()` in `_ready()`. A scene node's `_ready()` fires after all Autoloads are initialized, eliminating the ordering dependency entirely.
- Character content files must be editable outside the Godot Editor — JSON format required (consistent with dialogue session files, ADR-0001)
- Act variant files use shallow merge (top-level key replacement only) — a general-purpose recursive merge utility will incorrectly partial-merge nested objects like `interstitial_lines`
- `SceneActManager.has_flag()` is the only flag read path inside NpcSystem — no direct `world_state` dictionary access
- `set_permanently_departed()` is the only runtime write API — called exclusively by the save/load deserializer

### Requirements
- Define `CharacterDefinition` as a GDScript class with all Layer A–H fields from the GDD
- Load character catalog from `res://assets/data/characters/[npc_id].json` at game start
- Support act variant files (`[npc_id]_act[N].json`) with shallow merge at act boundaries
- Expose read API: `get_character()`, `get_character_location()`, `get_characters_at_location()`, `is_valid_npc_id()`, `is_character_departed()`, `get_characters_by_role()`
- Emit `character_definition_reloaded(npc_id: String)` after each catalog entry swap
- Register `"npc_state"` serializer with SaveSystem; serialize only `is_permanently_departed: true` overrides

## Decision

**`NpcSystem` as a root scene node, `CharacterDefinition` as `extends RefCounted`, character data from JSON files with shallow-merge act variants.**

`NpcSystem` is a scene node placed in the root game scene (not an Autoload). It loads the character catalog from JSON at `_ready()`, registers itself in the `"npc_system"` group for discovery by subscribers, and registers a `"npc_state"` serializer with `SaveSystem`. Because scene nodes' `_ready()` fires after all Autoloads are initialized, the `SaveSystem.register_serializer()` call is always safe.

`CharacterDefinition` is `class_name CharacterDefinition extends RefCounted`. `RefCounted` gives reference stability at act-boundary reloads (GDD EC-15): when a catalog entry is replaced with a new object, callers holding the old reference continue to receive valid data. The catalog Dictionary holds a strong reference to each entry — the reference count never drops unexpectedly unless a caller stores the value in an untyped `Variant` container and releases it without holding another reference. Typed catalog access (`_catalog[npc_id]: CharacterDefinition`) prevents the unintentional reference drop.

Character content is authored as JSON files. Act variants use a shallow merge: `base_def.duplicate()` first (mandatory — prevents aliasing with the live catalog entry), then top-level key replacement. A recursive merge utility will incorrectly partial-merge nested objects like `interstitial_lines`.

### Architecture

```
assets/data/characters/
  marco_ruiz.json          ← base CharacterDefinition (all layers A–H)
  marco_ruiz_act3.json     ← act variant — only changed fields; shallow-merged
  ...
  [npc_id].json
  [npc_id]_act[N].json

src/core/
  npc_system.gd            ← Root scene node; loads catalog, exposes read API
  character_definition.gd  ← class_name CharacterDefinition extends RefCounted
  availability_window.gd   ← class_name AvailabilityWindow extends RefCounted
```

### CharacterDefinition Class

```gdscript
# character_definition.gd
class_name CharacterDefinition
extends RefCounted
# extends RefCounted (not Object) — required for EC-15 reference stability at act-boundary reload.
# The catalog Dictionary holds a strong reference to each entry. In-flight callers hold an
# additional reference; the entry is not freed until all callers release it.

# Layer A — Identity and Voice
var npc_id: String = ""
var display_name: String = ""
var role: String = ""
var tags: Array[String] = []
var angle: String = ""
var interstitial_lines: Dictionary = {}  # { "neutral": Array[String], "low"?: [...], "warm"?: [...] }

# Layer B — Authored Attributes
var trust_baseline: int = 40
var npc_consistency: int = 70
var background_time_of_day: String = "afternoon"

# Layer C — Asset References
var portrait_asset_root: String = ""
var background_asset_root: String = ""
var ambient_sfx_palette: String = ""  # empty string = no palette (nullable field)

# Layer D — Availability
var home_location_id: String = ""
var availability_windows: Array = []  # Array[AvailabilityWindow]
var is_permanently_departed: bool = false

# Layer E — Artist / Acquisition
var is_artist: bool = false

# Layer F — Outbound Contact Interface (nullable fields; Social Events GDD specifies behavior)
var outbound_trigger = null      # OutboundContactPredicate or null
var contact_channel: String = "" # empty string = null
var contact_priority = null      # int or null — MUST parse JSON absence as null, not 0
                                 # Use json_dict.get("contact_priority", null) not json_dict["contact_priority"]

# Layer G — Loft Reactions (type owned by Loft/Wall Arrangement GDD)
var loft_reactions: Array = []   # Array[LoftReaction]

# Layer H — Show Reactions (types owned by Show Outcome GDD)
var show_reactions: Array = []           # Array[ShowReaction]
var trust_band_barks: Array = []         # Array[TrustBandBark]
var decline_trust_threshold: int = 0     # 0 = disabled
```

### AvailabilityWindow Class

```gdscript
# availability_window.gd
class_name AvailabilityWindow
extends RefCounted

var location_id: String = ""
var act_min: int = 1
var act_max: int = -1            # -1 sentinel = null (no upper bound; prefer -1 over 0 to avoid ambiguity)
var required_flag_event: String = ""    # empty = no requirement
var required_flag_entity: String = ""   # empty = no entity qualifier
var blocked_by_flag_event: String = ""  # empty = no suppression
var blocked_by_flag_entity: String = ""
```

### Key Interfaces

**`NpcSystem` public API (root scene node, registered in `"npc_system"` group):**

```gdscript
# Read-only catalog access — returns null / "" / [] for unresolved queries; never throws
func get_character(npc_id: String) -> CharacterDefinition       # null if not found
func get_character_location(npc_id: String, act: int) -> String  # "" if unavailable or departed
func get_characters_at_location(location_id: String, act: int) -> Array[String]
func is_valid_npc_id(npc_id: String) -> bool
func is_character_departed(npc_id: String) -> bool   # false for unknown IDs (+ warning log)
func get_characters_by_role(role: String) -> Array[CharacterDefinition]  # excludes departed

# Runtime write — called by save/load deserializer ONLY. Gameplay code must not call this.
func set_permanently_departed(npc_id: String) -> void

# Read-only counter — backed by private _catalog_reload_count
var catalog_reload_count: int:
    get: return _catalog_reload_count

# Signal — emitted after each catalog entry is replaced at an act boundary
signal character_definition_reloaded(npc_id: String)
```

**Deferred signal connection (required for all subscribers):**

```gdscript
# In Dialogue System _ready() or any subscriber _ready():
# The await is MANDATORY — without it, NpcSystem._ready() may not have run yet.
# This pattern is safe ONLY because NpcSystem is in the root game scene at startup.
# If NpcSystem were dynamically loaded later, the await would be insufficient.
func _ready() -> void:
    await get_tree().process_frame
    var systems := get_tree().get_nodes_in_group("npc_system")
    assert(systems.size() > 0, "NpcSystem not found — check that NpcSystem is in the root scene")
    systems[0].character_definition_reloaded.connect(_on_character_definition_reloaded)
```

**Shallow merge algorithm for act variants:**

```gdscript
# REQUIRED: duplicate() before merging — Dictionaries are passed by reference.
# Mutating base_def in-place without duplicate() would corrupt the live catalog entry
# and affect all callers holding a reference to that entry.
# Do NOT use a recursive/deep merge utility — it would incorrectly partial-merge
# nested objects like interstitial_lines, merging bands instead of replacing the object.
func _apply_variant(base_def: Dictionary, variant: Dictionary) -> Dictionary:
    var result: Dictionary = base_def.duplicate()
    for key in variant.keys():
        result[key] = variant[key]   # top-level replacement only; no recursive merge
    return result
```

**SaveSystem registration and serializer:**

```gdscript
# npc_system.gd _ready()
func _ready() -> void:
    add_to_group("npc_system")
    _load_catalog()
    SaveSystem.register_serializer("npc_state", _serialize, _deserialize)

# Only serialize runtime-divergent state: is_permanently_departed: true.
# Authored fields (trust_baseline, interstitial_lines, etc.) are NEVER saved.
# Omit-if-default: NPCs where is_permanently_departed is false are omitted entirely.
func _serialize() -> Dictionary:
    var payload := {}
    for npc_id in _catalog:
        var def: CharacterDefinition = _catalog[npc_id]
        if def.is_permanently_departed:
            payload[npc_id] = { "is_permanently_departed": true }
    return payload

# On deserialize: authored JSON is loaded first; this applies saved overrides on top.
func _deserialize(data: Dictionary) -> void:
    for npc_id in data:
        if data[npc_id].get("is_permanently_departed", false):
            set_permanently_departed(npc_id)
```

## Alternatives Considered

### Alternative A: CharacterDefinition extends Resource + .tres files
- **Description**: Define CharacterDefinition as a Godot Resource subclass, authored as `.tres` files editable in the Godot Inspector.
- **Pros**: Built-in Inspector UI for authoring; typed `@export` fields; integrates with ResourceLoader; supports `preload()`.
- **Cons**: `.tres` files require the Godot Editor to author — writers cannot edit them in a text editor. Inconsistent with the project's established JSON content convention (ADR-0001 uses JSON for all authored content). `ResourceLoader` duplicates Resource instances by default unless `CACHE_MODE_REUSE` is set — behavior worth verifying in 4.7 for mutable catalog entries. Hydrating `LoftReaction`, `ShowReaction` (types owned by other GDDs) as nested Resources would require cross-GDD Resource type coordination.
- **Rejection Reason**: Non-writer-editable format violates the GDD constraint that character content must be editable outside the Godot Editor. Inconsistent with established JSON content convention.

### Alternative B: CharacterDefinition extends Object + JSON files
- **Description**: Use `extends Object` for a pure GDScript data class.
- **Pros**: No overhead; semantically clean data class.
- **Cons**: `extends Object` provides no reference counting. The GDScript runtime may free an Object if the only strong reference (the catalog Dictionary entry) is replaced before an in-flight caller finishes. GDD EC-15 requires reference stability at act-boundary reload. `extends RefCounted` resolves this at zero additional cost.
- **Rejection Reason**: Unsafe for EC-15. `RefCounted` is the correct choice.

### Alternative C: NpcSystem as Autoload
- **Description**: Register NpcSystem as a Godot Autoload singleton.
- **Pros**: Globally accessible; consistent with other Autoloads.
- **Cons**: NpcSystem calls `SaveSystem.register_serializer()` in `_ready()`. If NpcSystem is listed before SaveSystem in Project Settings → Autoloads, the call will crash. Autoload ordering is a project-settings dependency that breaks silently on reorder. A scene node's `_ready()` always fires after all Autoloads, eliminating this ordering hazard.
- **Rejection Reason**: SaveSystem initialization ordering dependency. Scene node placement is safer and requires zero project-settings maintenance.

## Consequences

### Positive
- `extends RefCounted` gives EC-15 reference stability at zero additional cost
- Scene node placement eliminates Autoload initialization ordering hazard entirely
- JSON format is writer-editable, diff-friendly, and consistent with established content conventions (ADR-0001)
- Shallow-merge act variants allow departure definitions to specify only changed fields — base definition is the source of truth for all unchanged fields
- `"npc_system"` group allows other systems to find NpcSystem without Autoload coupling

### Negative
- `Array[CharacterDefinition]` typed arrays with RefCounted base require `class_name CharacterDefinition` to be globally registered — the file must be in the project (not a preload dependency) for typed arrays to resolve in other scripts
- `contact_priority` must parse JSON absence as `null`, not `0` — `0` is a valid explicit priority; implementation must use `json_dict.get("contact_priority", null)` not `json_dict["contact_priority"]`
- The `await get_tree().process_frame` pattern in subscriber `_ready()` methods is required but non-obvious; forgetting it produces an empty group array and a hard assert failure at act boundary rather than at signal connection time
- `NpcSystem` must be present in the root game scene at startup — the deferred group lookup pattern fails if NpcSystem is dynamically added to the scene tree after subscriber `_ready()` methods have run

### Risks
- **Dictionary aliasing in shallow merge**: Without `base_def.duplicate()`, the merge mutates the live catalog entry in-place, corrupting data for all callers holding a reference to that entry. The `_apply_variant()` implementation above includes the required duplicate. Any simplification of this function must preserve the duplicate.
- **JSON parse returns null on failure**: `JSON.parse_string()` returns `null` if input is malformed. The catalog loader must null-check every `parse_string()` result before accessing the dictionary. An unchecked null dereference crashes at startup.
- **contact_priority default value ambiguity**: `0` is a valid priority (lowest); absent means no priority (null). `json_dict["contact_priority"]` raises an error on absent key; `json_dict.get("contact_priority", null)` is correct. This is a common JSON-to-GDScript parsing mistake — note in implementation.
- **Deferred connection timing**: The `await get_tree().process_frame` pattern in subscriber `_ready()` is safe only because NpcSystem is in the root scene at game start. If the architecture changes to dynamic scene loading of NpcSystem, subscribers will need an explicit ready signal from NpcSystem rather than a one-frame defer.
- **group lookup empty array crash**: If `assert(systems.size() > 0)` fires, it means NpcSystem is not in the scene tree at connection time — most likely a scene tree ordering issue. This fails loudly in debug, which is correct; add a clear assertion message identifying the expected group name.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `npc-character.md` | `CharacterDefinition` as `class_name extends RefCounted` (Rule 2 / EC-15) | `CharacterDefinition extends RefCounted` — reference stability at act-boundary catalog swap; catalog dict holds strong reference |
| `npc-character.md` | Character catalog at `res://assets/data/characters/[npc_id].json` (Rule 1.3) | JSON catalog file location and naming convention defined here |
| `npc-character.md` | Act variant files with shallow merge (Rule 7.1) | `[npc_id]_act[N].json` convention; `_apply_variant()` with `base_def.duplicate()` and top-level replacement |
| `npc-character.md` | `character_definition_reloaded(npc_id: String)` signal after catalog swap (Rule 7.6) | Signal defined; `"npc_system"` group discovery pattern and required `await` defer specified |
| `npc-character.md` | `catalog_reload_count` read-only property (Rule 8) | GDScript 4 getter over private `_catalog_reload_count` backing variable |
| `npc-character.md` | `contact_priority` JSON absence parses as `null` not `0` (Rule 2 — Layer F) | `json_dict.get("contact_priority", null)` pattern required; noted as implementation constraint |
| `npc-character.md` | NpcSystem initialization order vs SaveSystem (Rule 2 Initialization note) | Scene node placement (not Autoload) resolves the ordering dependency |
| `npc-character.md` | `set_permanently_departed()` called by deserializer only (Rule 7.2) | Method is public API but documented as deserializer-only; gameplay code must not call it |
| `save-load.md` | `is_permanently_departed` serialized under `"npc_state"` key (Rule 7.4 / EC-SAVE) | `"npc_state"` serializer registered at `_ready()`; payload contains only departed-NPC overrides; authored fields never saved |
| `dialogue-system.md` | Reads `trust_baseline`, `npc_consistency`, `interstitial_lines` via `get_character(npc_id)` | Public `get_character()` returns full `CharacterDefinition`; fields are correct types for Dialogue System |
| `scene-act.md` | NpcSystem calls `SceneActManager.has_flag()` for window evaluation (Rule 5.7) | Availability window evaluation calls `SceneActManager.has_flag()` — no direct `world_state` dict access |

## Performance Implications
- **CPU**: `get_characters_at_location()` is O(N × M) where N = catalog size (≤20), M = max windows per character (≤8). Trivial at designed scale. Must not be called per-frame — Location/Navigation System owns the caching contract (GDD NPC-4).
- **Memory**: Full catalog in memory (~20 `CharacterDefinition` objects + `AvailabilityWindow` arrays). Negligible.
- **Load Time**: JSON parsing for ~20 character files estimated < 10 ms at startup. Not on critical load path.
- **Network**: N/A — single-player.

## Migration Plan
No existing NPC/Character code. New implementation starts from scratch in `src/core/`.

## Validation Criteria
- `get_character("marco_ruiz")` returns a `CharacterDefinition` with `npc_id == "marco_ruiz"` after catalog load
- `get_character("unknown_id")` returns `null` without crashing
- `get_character_location(npc_id, act)` returns the correct `location_id` for a window satisfying NPC-1; returns `""` when no window matches or character is departed
- `get_characters_at_location("loft", 2)` returns all `npc_id` values whose resolved location is `"loft"` at act 2; never includes departed characters
- `is_character_departed("unknown_id")` returns `false` and logs a warning — never returns `true` for unknown IDs
- `get_characters_by_role("artist")` excludes characters with `is_permanently_departed == true`
- Act variant `marco_ruiz_act3.json` with `{ "is_permanently_departed": true, "interstitial_lines": { "neutral": ["Gone."] } }` merges correctly: `is_permanently_departed` becomes `true`, `interstitial_lines` is fully replaced (base bands NOT preserved), all other fields retain base values
- `catalog_reload_count` increments by exactly 1 for each catalog entry replaced at act boundary (AC-NPC-016)
- `character_definition_reloaded("marco_ruiz")` is emitted exactly once after that entry is replaced
- `_serialize()` payload contains `{ "[npc_id]": { "is_permanently_departed": true } }` only for departed NPCs; non-departed NPCs are omitted
- `_deserialize(payload)` calls `set_permanently_departed(npc_id)` for each entry; does not modify authored fields
- `contact_priority` absent from character JSON parses as `null`, not `0`
- Duplicate `npc_id` in catalog asserts in debug; second definition discarded in release (EC-1)
- Shallow merge does not mutate the pre-merge base definition — post-merge changes to the result do not affect the original catalog entry
- `register_serializer("npc_state", ...)` duplicate call triggers assert in debug builds (ADR-0002 contract)

## Related Decisions
- ADR-0001 — Dialogue System reads `trust_baseline`, `npc_consistency`, `interstitial_lines` from `CharacterDefinition` via `get_character()`
- ADR-0002 — SaveSystem `"npc_state"` serializer registered in NpcSystem `_ready()`
- ADR-0003 — `SceneActManager.has_flag()` is the only flag-read path inside NpcSystem
- `design/gdd/npc-character.md` — full system specification (Layers A–H, availability formulas NPC-1/NPC-2/NPC-3/NPC-4, departure rules, edge cases)
