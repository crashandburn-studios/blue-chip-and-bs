# ADR-0007: Loft / Wall Arrangement System Architecture

## Status
Accepted

## Date
2026-05-25
Updated: 2026-05-26 — §Requirements: corrected stale `evaluate_arrangement_unlocks()` to `evaluate_loft_reactions(npc_id)` (matches §Key Interfaces). Resolves CONFLICT-3 from architecture-review-2026-05-25.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/deprecated-apis.md` |
| **Post-Cutoff APIs Used** | `Dictionary[StringName, PlacementSlot]` typed dict (4.4+); `Array[StringName]` typed array (stable 4.x); `@export var adjacent_slot_ids: Array[StringName]` on Resource (stable) |
| **Verification Required** | (1) Non-`@export` fields on a Resource subclass retain their default values when loaded via `ResourceLoader.load()` — confirm Layer B defaults to EMPTY state on fresh load; (2) `DirAccess.get_files_at("res://assets/data/loft/")` in exported builds (same concern as ADR-0006 item 6 — export preset must include `assets/data/loft/*.tres`) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 — `SaveSystem.register_serializer("wall_arrangement", ...)` in `WallArrangementManager._ready()`; ADR-0003 — reads `SceneActManager.current_act`, calls `has_flag()` and `set_flag()`; ADR-0004 — reads `CharacterDefinition.loft_reactions` (LoftReaction authored per NPC in JSON); ADR-0005 — writes `ArtworkItem` Layer C fields (`wall_slot_id`, `ownership_state`, `hung_in_act`); reads Layer A and B metadata; calls `ArtworkCatalog.get_artwork()`; ADR-0006 — calls `LocationManager.is_valid_location_id()` at load time (not a structural dependency; informational only) |
| **Enables** | ADR-0008 (Show Outcome System) — Show Outcome calls `WallArrangementManager.build_snapshot()` at show-start |
| **Blocks** | Loft placement gameplay stories; Show Outcome implementation — WallSnapshot schema must be defined before Show Outcome can be implemented |
| **Ordering Note** | WallArrangementManager is Autoload #7 (SaveSystem → SceneActManager → ArtworkCatalog → DialogueManager → LocationManager → ShowOutcomeManager → WallArrangementManager). ArtworkCatalog (#3) must restore `artwork.hung_in_act` before WallArrangementManager (#7) `_deserialize()` runs — guaranteed by registration order |

## Context

### Problem Statement
No ADR defines `PlacementSlot` schema, `WallArrangementManager` behavior, the data classes needed for loft reactions and arrangement clues (`LoftReaction`, `ArrangementClue`, etc.), or the `WallSnapshot` structure consumed by Show Outcome. ADR-0005 leaves `ArtworkItem.arrangement_clue` untyped pending this ADR. Show Outcome (ADR-0008) cannot be designed without knowing the `WallSnapshot` contract.

### Constraints
- Godot 4.7 / GDScript only
- `PlacementSlot` Layer A is authored in Godot Inspector (uses `@export` fields); Layer B is **runtime state only** — not `@export`, not authored in .tres, managed exclusively by WallArrangementManager
- `LoftReaction`, `LoftReactionCondition`, `ArrangementClue`, `ClueSlotCondition` are loaded from JSON (CharacterDefinition via ADR-0004; ArtworkItem via ADR-0005) → must use `extends RefCounted`, not `extends Resource`
- `WallSnapshot` is ephemeral — never persisted to disk; built on demand and garbage-collected after use
- Serializer key must be `"wall_arrangement"` (not `"artwork_state"` as listed in GDD — avoids confusion with ArtworkCatalog's `"artwork_catalog"` key)
- No arrangement score, no optimization signal — the system must not surface feedback beyond NPC dialogue (Pillar 2)

### Requirements
- Define `PlacementSlot` as Resource subclass with Layer A (@export, authored) and Layer B (plain var, runtime)
- Define `LoftReaction`, `LoftReactionCondition`, `ArrangementClue`, `ClueSlotCondition` as RefCounted classes
- Define `WallSnapshot` and `SnapshotEntry` as RefCounted classes
- `WallArrangementManager` as Autoload #7: scan `res://assets/data/loft/` at startup; own `_slots: Dictionary[StringName, PlacementSlot]`
- Implement `place_artwork()`, `remove_artwork()`, `can_place()`, `build_snapshot()`
- Implement `evaluate_loft_reactions(npc_id)` for NPC visit handler (handles both arrival reactions and arrangement-clue unlock evaluation in one pass)
- Register `"wall_arrangement"` serializer with SaveSystem
- Update `ArtworkItem.arrangement_clue` to typed `ArrangementClue` (ADR-0005 update)

## Decision

**`WallArrangementManager` Autoload #7 with `PlacementSlot extends Resource` (`.tres`, Layer A only). All reaction and clue data classes (`LoftReaction`, `ArrangementClue`, etc.) are `extends RefCounted` JSON-loaded classes. `WallSnapshot extends RefCounted` is built on demand and never persisted.**

`PlacementSlot` uses `.tres` for Inspector-native authoring of Layer A (adjacency lists, capacity, placement_type, prominence_tier). Layer B (`current_artwork_id`, `hung_in_act`) are non-`@export` plain vars initialized to empty defaults; WallArrangementManager writes them directly at runtime. This pattern matches ADR-0006's LocationDefinition for authored spatial data.

### Architecture

```
assets/data/loft/
  north_wall_a.tres           ← PlacementSlot (Layer A authored; Layer B defaults = empty slot)
  south_wall_b.tres
  floor_corner_east.tres
  ceiling_center.tres
  east_wall_a.tres
  west_wall_a.tres
  ...

src/core/
  placement_slot.gd           ← class_name PlacementSlot extends Resource
  wall_arrangement_manager.gd ← Autoload #7
  loft_reaction.gd            ← class_name LoftReaction extends RefCounted
  loft_reaction_condition.gd  ← class_name LoftReactionCondition extends RefCounted
  arrangement_clue.gd         ← class_name ArrangementClue extends RefCounted
  clue_slot_condition.gd      ← class_name ClueSlotCondition extends RefCounted
  wall_snapshot.gd            ← class_name WallSnapshot extends RefCounted
  snapshot_entry.gd           ← class_name SnapshotEntry extends RefCounted
```

### PlacementSlot Class

```gdscript
# placement_slot.gd
class_name PlacementSlot
extends Resource

enum PlacementTypeEnum { WALL, FLOOR, CEILING }

# ── Layer A — Identity and Spatial (authored in Inspector, saved to .tres) ───
@export var slot_id: StringName = &""
@export var placement_type: PlacementTypeEnum = PlacementTypeEnum.WALL
@export_range(1, 4) var max_width: int = 2
@export_range(1, 4) var max_height: int = 2
@export var adjacent_slot_ids: Array[StringName] = []  # authored adjacency; must be symmetric
@export_enum("focal", "secondary", "peripheral") var prominence_tier: int = 1  # 0=focal,1=secondary,2=peripheral

# ── Layer B — Runtime State (NOT @export; managed by WallArrangementManager) ─
# Defaults = EMPTY slot. Never saved to .tres — persisted via "wall_arrangement" serializer.
var current_artwork_id: StringName = &""   # &"" = slot is EMPTY
var hung_in_act: int = 0                   # 0 = empty or never filled

# Convenience
func is_empty() -> bool:
    return current_artwork_id == &""
```

### Reaction and Clue Data Classes

```gdscript
# loft_reaction_condition.gd
class_name LoftReactionCondition
extends RefCounted

# All fields optional (omitted = no constraint); all present constraints AND-joined
var min_displayed_count: int = 0
var min_movement_counts: Dictionary[StringName, int] = {}  # movement → min count
var required_adjacent_movements: Array = []  # Array[Array[StringName]] — movement pairs
var requires_fresh_placement: bool = false   # at least one piece with hung_in_act == current_act
var requires_established: bool = false       # at least one piece with hung_in_act < current_act
var required_movement_temperature: Dictionary[StringName, int] = {}  # movement → -1|0|+1
var min_floor_pieces: int = 0
var min_ceiling_pieces: int = 0
var min_wall_pieces: int = 0
var clue_id: StringName = &""               # non-empty only for arrangement_unlock type

# loft_reaction.gd
class_name LoftReaction
extends RefCounted

var reaction_type: StringName = &""         # "loft_reaction" | "loft_resonance" | "arrangement_unlock"
var condition: LoftReactionCondition = null
var dialogue_session_id: StringName = &""
var reaction_line_id: StringName = &""
var fires_once_per_act: bool = true
var fires_once_per_playthrough: bool = false
var flag_event: StringName = &""
var flag_entity: StringName = &""
var clue_id: StringName = &""               # for arrangement_unlock — matches ArrangementClue.clue_id
```

```gdscript
# clue_slot_condition.gd
class_name ClueSlotCondition
extends RefCounted

var required_placement_type: StringName = &""   # "" = any; or "wall"|"floor"|"ceiling"
var required_movement: StringName = &""          # "" = any
var min_width: int = 0
var max_width: int = 0
var min_height: int = 0
var max_height: int = 0
var required_tags: Array[StringName] = []

# arrangement_clue.gd
class_name ArrangementClue
extends RefCounted

var clue_id: StringName = &""
var inspect_reveal_text: String = ""   # 20–80 words; diegetic in-world text
var slot_conditions: Array[ClueSlotCondition] = []  # must have >= 1 entry
```

### WallSnapshot and SnapshotEntry Classes

```gdscript
# snapshot_entry.gd
class_name SnapshotEntry
extends RefCounted

var artwork_id: StringName = &""
var artwork: ArtworkItem = null          # direct reference (snapshot is ephemeral; safe)
var hung_in_act: int = 0
var placement_type: StringName = &""     # "wall" | "floor" | "ceiling"
var prominence_tier: StringName = &""    # "focal" | "secondary" | "peripheral"
var adjacent_artwork_ids: Array[StringName] = []  # pre-computed at build_snapshot() time

# wall_snapshot.gd
class_name WallSnapshot
extends RefCounted

var act_at_show: int = 0
var movement_temperature: Dictionary[StringName, int] = {}   # movement → -1|0|+1
var entries: Array[SnapshotEntry] = []                        # one per occupied slot

# Convenience method — returns all entries as a typed Array[ArtworkItem]
# NOTE: Array.map() returns untyped Array in GDScript 4.x — must use explicit loop
func get_displayed_artworks() -> Array[ArtworkItem]:
    var result: Array[ArtworkItem] = []
    for entry in entries:
        result.append(entry.artwork)
    return result
```

### Key Interfaces — WallArrangementManager

```gdscript
# wall_arrangement_manager.gd — Autoload #7

const SLOT_DIR: String = "res://assets/data/loft/"
const KNOWN_MOVEMENTS: Array[StringName] = [
    &"neo_expressionism", &"graffiti", &"street_art", &"conceptual",
    &"photorealism", &"sculpture_found", &"installation", &"textile"
    # Canonical list — keep in sync with authored ArtworkItem movement values
]

var _slots: Dictionary[StringName, PlacementSlot] = {}
var _fired_unlocks: Dictionary[StringName, bool] = {}  # clue_id → true (fired)
var _per_act_fired: Dictionary[StringName, Dictionary] = {}  # npc_id → { condition_hash → true }

# ── Snapshot (called by Show Outcome and NPC visit handler) ──────────────
func build_snapshot() -> WallSnapshot

# ── Placement state (called by UI) ───────────────────────────────────────
func get_placement_state() -> Dictionary[StringName, StringName]  # slot_id → artwork_id
func get_slot(slot_id: StringName) -> PlacementSlot               # null if not found
func get_slot_for_artwork(artwork_id: StringName) -> PlacementSlot  # null if not displayed

# ── Placement actions (called by UI player interaction) ──────────────────
func can_place(artwork_id: StringName, slot_id: StringName) -> bool
func place_artwork(artwork_id: StringName, slot_id: StringName) -> bool  # returns false on guard failure
func remove_artwork(artwork_id: StringName) -> bool                      # returns false if not displayed

# ── NPC visit evaluation (called by NPC/Character System or GameCoordinator) ─
func evaluate_loft_reactions(npc_id: StringName) -> void
    # Takes snapshot, evaluates CharacterDefinition.loft_reactions, fires matching reactions

# ── Signals ──────────────────────────────────────────────────────────────────
signal artwork_placed(artwork_id: StringName, slot_id: StringName, placement_type: StringName)
signal artwork_removed(artwork_id: StringName)
```

### LOC-1-style Placement Guard (`can_place`)

```gdscript
func can_place(artwork_id: StringName, slot_id: StringName) -> bool:
    var artwork: ArtworkItem = ArtworkCatalog.get_artwork(artwork_id)
    if artwork == null: return false
    if artwork.ownership_state != ArtworkItem.OWNERSHIP_OWNED_STORAGE: return false
    var slot: PlacementSlot = _slots.get(slot_id)
    if slot == null or not slot.is_empty(): return false
    return artwork.dimensions.get("w", 0) <= slot.max_width \
        and artwork.dimensions.get("h", 0) <= slot.max_height
```

### Build Snapshot (Formula LW-2)

```gdscript
func build_snapshot() -> WallSnapshot:
    var snap := WallSnapshot.new()
    snap.act_at_show = SceneActManager.get_current_act()
    # Movement temperatures (world_state flags — String keys, ADR-0003 constraint)
    for movement in KNOWN_MOVEMENTS:
        var temp := 0
        if SceneActManager.has_flag("scene_temp_positive." + String(movement)):
            temp = 1
        elif SceneActManager.has_flag("scene_temp_negative." + String(movement)):
            temp = -1
        snap.movement_temperature[movement] = temp
    # One SnapshotEntry per occupied slot
    for slot_id in _slots:
        var slot: PlacementSlot = _slots[slot_id]
        if slot.is_empty(): continue
        var artwork: ArtworkItem = ArtworkCatalog.get_artwork(slot.current_artwork_id)
        if artwork == null: continue
        var entry := SnapshotEntry.new()
        entry.artwork_id = slot.current_artwork_id
        entry.artwork = artwork
        entry.hung_in_act = artwork.hung_in_act
        # Bounds clamp guards against out-of-range authored values
        var pt_index: int = clampi(slot.placement_type, 0, PlacementSlot.PlacementTypeEnum.size() - 1)
        entry.placement_type = PlacementSlot.PlacementTypeEnum.keys()[pt_index].to_lower()
        var tier_index: int = clampi(slot.prominence_tier, 0, 2)
        entry.prominence_tier = ["focal", "secondary", "peripheral"][tier_index]
        # Pre-compute adjacency
        for adj_id in slot.adjacent_slot_ids:
            var adj: PlacementSlot = _slots.get(adj_id)
            if adj != null and not adj.is_empty():
                entry.adjacent_artwork_ids.append(adj.current_artwork_id)
        snap.entries.append(entry)
    return snap
```

### Serializer — "wall_arrangement" key

```gdscript
func _serialize() -> Dictionary:
    var slot_assignments := {}
    for slot_id in _slots:
        var slot: PlacementSlot = _slots[slot_id]
        if not slot.is_empty():
            slot_assignments[String(slot_id)] = {
                "artwork_id": String(slot.current_artwork_id),
                "hung_in_act": slot.hung_in_act
            }
    var fired := []
    for clue_id in _fired_unlocks:
        fired.append(String(clue_id))
    return { "slots": slot_assignments, "fired_unlocks": fired }

func _deserialize(data: Dictionary) -> void:
    # Reset all slots to empty
    for slot_id in _slots:
        _slots[slot_id].current_artwork_id = &""
        _slots[slot_id].hung_in_act = 0
    # Restore slot assignments
    var slot_data: Dictionary = data.get("slots", {})
    for slot_id_str in slot_data:
        var slot: PlacementSlot = _slots.get(StringName(slot_id_str))
        if slot == null:
            push_error("WallArrangementManager: unknown slot in save data: %s" % slot_id_str)
            continue
        var entry: Dictionary = slot_data[slot_id_str]
        slot.current_artwork_id = StringName(String(entry.get("artwork_id", "")))
        slot.hung_in_act = int(entry.get("hung_in_act", 0))
    # Restore fired unlock set
    _fired_unlocks.clear()
    for unlock_id_str in data.get("fired_unlocks", []):
        _fired_unlocks[StringName(String(unlock_id_str))] = true
```

### ArrangementClue Match (Formula LW-1)

```gdscript
func _is_arrangement_matched(clue: ArrangementClue, clue_artwork_id: StringName,
        displayed: Array[ArtworkItem]) -> bool:
    # Guard: clue-artwork must itself be displayed
    var clue_displayed := displayed.any(func(a): return a.artwork_id == clue_artwork_id)
    if not clue_displayed: return false
    # Edge case: zero-condition clue never matches (E7 guard)
    if clue.slot_conditions.size() == 0:
        push_warning("WallArrangementManager: zero-condition ArrangementClue '%s' — treated as unmatched" % clue.clue_id)
        return false
    # Subset match — each ClueSlotCondition must be satisfied by a distinct artwork
    var unmatched: Array = clue.slot_conditions.duplicate()
    var used: Dictionary[StringName, bool] = {}
    for artwork in displayed:
        var i := 0
        while i < unmatched.size():
            var cond: ClueSlotCondition = unmatched[i]
            if _matches_condition(artwork, cond) and not used.has(artwork.artwork_id):
                unmatched.remove_at(i)
                used[artwork.artwork_id] = true
                break
            i += 1
    return unmatched.is_empty()

func _matches_condition(artwork: ArtworkItem, cond: ClueSlotCondition) -> bool:
    if cond.required_placement_type != &"":
        var slot := get_slot_for_artwork(artwork.artwork_id)
        if slot == null: return false
        var pt_index: int = clampi(slot.placement_type, 0, PlacementSlot.PlacementTypeEnum.size() - 1)
        var pt := PlacementSlot.PlacementTypeEnum.keys()[pt_index].to_lower()
        if StringName(pt) != cond.required_placement_type: return false
    if cond.required_movement != &"" and artwork.movement != String(cond.required_movement): return false
    var w: int = artwork.dimensions.get("w", 0)
    var h: int = artwork.dimensions.get("h", 0)
    if cond.min_width > 0 and w < cond.min_width: return false
    if cond.max_width > 0 and w > cond.max_width: return false
    if cond.min_height > 0 and h < cond.min_height: return false
    if cond.max_height > 0 and h > cond.max_height: return false
    for tag in cond.required_tags:
        if String(tag) not in artwork.thematic_tags: return false
    return true
```

### ADR-0005 Update Required

`ArtworkItem.arrangement_clue` updates from untyped to `ArrangementClue`:

```gdscript
# Before (ADR-0005 as written):
var arrangement_clue = null

# After (this ADR defines ArrangementClue):
var arrangement_clue: ArrangementClue = null
```

`ArtworkCatalog._load_catalog()` must construct `ArrangementClue` and `ClueSlotCondition` objects from the JSON data in `artwork.arrangement_clue` field. This is an additive update to ADR-0005 — no behavior changes.

## Alternatives Considered

### Alternative A: LoftReaction as Resource (.tres embedded in CharacterDefinition)
- **Description**: Define LoftReaction as `extends Resource` with `@export` fields, embed in CharacterDefinition via an `@export var loft_reactions: Array[LoftReaction]` in a hypothetical CharacterDefinition Resource (instead of JSON).
- **Pros**: Inspector-editable reaction data; @export array support.
- **Cons**: ADR-0004 established CharacterDefinition as JSON-loaded (`extends RefCounted`). Changing character data to `.tres` format would contradict ADR-0004's established JSON convention and make character files editor-only. Character data is writer-edited frequently — JSON is the correct format.
- **Rejection Reason**: JSON convention is established by ADR-0004. LoftReaction must follow the same convention as its container (CharacterDefinition).

### Alternative B: WallArrangementManager as scene node (like NpcSystem)
- **Description**: WallArrangementManager as a root scene node in a group, following NpcSystem's pattern.
- **Pros**: Avoids Autoload ordering concerns.
- **Cons**: WallArrangementManager is called by Show Outcome (potentially another Autoload) and by UI System; scene node access requires group lookup which is fragile if WallArrangementManager is in a different scene than the caller. Autoload #7 is safe because SaveSystem is #1 — `register_serializer()` in `_ready()` is always safe.
- **Rejection Reason**: WallArrangementManager's callers (Show Outcome, UI) benefit from direct Autoload access. The ordering concern that made NpcSystem a scene node does not apply here.

### Alternative C: PlacementSlot as JSON (consistent with other content files)
- **Description**: Store PlacementSlot as JSON at `assets/data/loft/[slot_id].json`.
- **Pros**: Consistent with dialogue, NPC, artwork content format.
- **Cons**: PlacementSlot contains `Array[StringName]` adjacency lists and enum types that are cumbersome in JSON. The adjacency graph authoring requires seeing all slot IDs in context — Inspector is more helpful here. PlacementSlot is authored once per loft layout (very rarely edited), unlike dialogue scripts.
- **Rejection Reason**: Inspector-native types and low authoring frequency justify `.tres`, following the ADR-0006 precedent for LocationDefinition.

## Consequences

### Positive
- `PlacementSlot` Layer A is Inspector-editable; Layer B is hidden from .tres serialization and managed entirely by WallArrangementManager — no authoring error can corrupt runtime slot state
- `WallSnapshot` is ephemeral and garbage-collected — no persistent snapshot lifecycle management needed
- `KNOWN_MOVEMENTS` constant on WallArrangementManager makes movement temperature reads explicit — missing movements produce temperature 0 (neutral) by default, not a crash
- All loft reaction types share the same evaluation path — LoftReactionCondition fields are uniformly optional

### Negative
- `PlacementSlot.placement_type` is stored as `int` (enum index) but `SnapshotEntry.placement_type` is stored as `StringName` — conversion needed in `build_snapshot()`. Documented in the implementation code above.
- `KNOWN_MOVEMENTS` must be kept in sync with authored ArtworkItem `movement` values manually — no compile-time enforcement. Movements in `ArtworkItem` JSON not in `KNOWN_MOVEMENTS` silently get temperature 0.
- `ArtworkItem.npc_reactions: Array` and `curse_effects: Array` should be `Array[Dictionary]` per ADR-0005 engine specialist WARN — update at implementation time (not a blocking ADR change).

### Risks
- **`PlacementSlot.prominence_tier` int-to-string conversion**: `["focal", "secondary", "peripheral"][slot.prominence_tier]` in `build_snapshot()` will throw an array-out-of-bounds exception if `prominence_tier` is authored with an invalid value (>2 via Inspector). Mitigate: use `slot.prominence_tier` clamped to `[0, 2]` and log an authoring error.
- **`KNOWN_MOVEMENTS` drift**: When a new ArtworkItem movement is added to content, it must also be added to `KNOWN_MOVEMENTS`. If omitted, movement temperature for that movement always reads as 0. Add to authoring checklist: "New movement → update `KNOWN_MOVEMENTS` in `wall_arrangement_manager.gd`."
- **`required_adjacent_movements` condition evaluation**: Formula LW-1 defines this field as `Array[Array[StringName]]` (movement pairs that must share an adjacency edge). Evaluating this condition requires iterating `snap.entries` adjacency — O(entries × max_adjacency). Not complex but needs a dedicated sub-function in `evaluate_loft_reactions()`. Do not implement this in the placement hot path.
- **Layer B ResourceLoader cache collision**: If any code outside WallArrangementManager calls `ResourceLoader.load()` on a PlacementSlot .tres file, it receives the same cached object with potentially modified Layer B state. Mitigated by the `direct_placement_slot_tres_access` forbidden pattern (registered below).
- **Export preset**: `assets/data/loft/*.tres` must be in the project export preset resource include filter (same risk as ADR-0006 Item 6). Silent empty loft in shipped builds if omitted.
- **Placement type enum-to-string in `_matches_condition()`**: Uses `PlacementSlot.PlacementTypeEnum.keys()[slot.placement_type].to_lower()` → compare to `cond.required_placement_type`. This produces `"wall"`, `"floor"`, `"ceiling"` as lowercase. Condition values must use these exact strings. Authoring guard: document in LoftReaction/ClueSlotCondition JSON schema. Bounds clamp (`clampi`) applied in code above.
- **`prominence_tier` default is `1` (secondary)** — all newly authored `.tres` files default to secondary unless the author changes the Inspector value. This is intentional (most slots are secondary; focal is reserved for the primary wall position), but must be noted in the authoring guide. Bounds clamp applied in code.
- **`required_adjacent_movements: Array = []` is untyped** — `Array[Array[StringName]]` nested generics are not supported in GDScript 4.x. This field must remain untyped. Comment required in implementation: `# Array[Array[StringName]] — nested generics unsupported in GDScript 4.x; validated at use site`.
- **`artwork.movement` type comparison in `_matches_condition()`** — uses `artwork.movement != String(cond.required_movement)`. Ensure `ArtworkItem.movement` is typed as `String` (JSON-loaded). If typed as `StringName`, use `StringName(artwork.movement) != cond.required_movement` instead to avoid StringName/String coercion ambiguity.
- **`const KNOWN_MOVEMENTS: Array[StringName]` is not deeply immutable** — `const` prevents rebinding but the Array contents can still be mutated at runtime. Add a comment in `wall_arrangement_manager.gd`: `# const binding only — do not append/modify at runtime`.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `loft-wall.md` | PlacementSlot schema (LW-S1) | `PlacementSlot` Resource with Layer A @export + Layer B plain var |
| `loft-wall.md` | LoftReaction / LoftReactionCondition schema (LW-S2) | `LoftReaction` + `LoftReactionCondition extends RefCounted` (JSON-loaded) |
| `loft-wall.md` | ArrangementClue / ClueSlotCondition schema (LW-S3) | `ArrangementClue` + `ClueSlotCondition extends RefCounted` (JSON-loaded from ArtworkItem) |
| `loft-wall.md` | WallSnapshot schema (LW-S4) | `WallSnapshot` + `SnapshotEntry extends RefCounted` (ephemeral) |
| `loft-wall.md` | Formula LW-1 — ArrangementClue match | `_is_arrangement_matched()` + `_matches_condition()` on WallArrangementManager |
| `loft-wall.md` | Formula LW-2 — snapshot assembly | `build_snapshot()` with movement temperature reads using single-key flag format |
| `loft-wall.md` | Rule 4 — placing (OWNED_STORAGE → OWNED_DISPLAYED) | `place_artwork()` guards + ArtworkItem Layer C writes + signals |
| `loft-wall.md` | Rule 5 — removing (OWNED_DISPLAYED → OWNED_STORAGE) | `remove_artwork()` + ArtworkItem Layer C writes + signals |
| `loft-wall.md` | Rule 8 — NPC loft reactions | `evaluate_loft_reactions(npc_id)` snapshots at arrival; fires matching reactions |
| `loft-wall.md` | Rule 11 — Show Outcome snapshot | `build_snapshot()` returns `WallSnapshot` consumed by Show Outcome (ADR-0008) |
| `loft-wall.md` | E7 — zero-condition clue guard | `push_warning()` + returns false when `slot_conditions.size() == 0` |
| `loft-wall.md` | E12 — save/load slot assignment | `"wall_arrangement"` serializer saves slot assignments + fired unlock set |
| `artwork-system.md` | `arrangement_clue: ArrangementClue` typed field | ADR-0005 ArtworkItem field updated from untyped `null` to `ArrangementClue` |
| `save-load.md` | "wall_arrangement" serializer | `SaveSystem.register_serializer("wall_arrangement", _serialize, _deserialize)` |

## Performance Implications
- **CPU**: `build_snapshot()` O(slots × max_adjacency_degree): MVP 6 slots × ≤3 adjacency = ≤18 lookups. Post-expansion 10 slots: ≤30. Fast enough for on-demand call at NPC arrival and show-start.
- **Memory**: ~6–10 PlacementSlot Resource objects. All LoftReaction/ArrangementClue objects loaded into CharacterDefinition/ArtworkItem on game start. Total < 200 KB.
- **`evaluate_loft_reactions()`**: O(reactions × conditions) where reactions ≤ ~10 per NPC and conditions ≤ ~5 per reaction. Always sub-millisecond.
- **Network**: N/A.

## Migration Plan
No existing loft/wall code. New implementation in `src/core/`.

**Updates to existing ADRs (additive):**
1. **ADR-0005**: `ArtworkItem.arrangement_clue` → typed to `ArrangementClue`. `npc_reactions: Array` → `Array[Dictionary]`; `curse_effects: Array` → `Array[Dictionary]` (per engine specialist WARNs). Add `ArtworkCatalog._load_artwork_from_json()` note about constructing `ArrangementClue` from JSON.

## Validation Criteria
- `can_place(artwork_id, slot_id)` returns false if artwork not `OWNED_STORAGE`, slot not empty, or dimensions exceed slot capacity (AC-LW-3)
- `place_artwork()` sets `artwork.ownership_state == OWNED_DISPLAYED`, `artwork.wall_slot_id == slot_id`, `slot.current_artwork_id == artwork_id`, both `hung_in_act` values equal `SceneActManager.get_current_act()` (AC-LW-1, AC-LW-2)
- `remove_artwork()` sets `artwork.ownership_state == OWNED_STORAGE`, `artwork.wall_slot_id == &""`, `artwork.hung_in_act == 0`, `slot.current_artwork_id == &""`, `slot.hung_in_act == 0` (AC-LW-4)
- `build_snapshot()` entry for slot A includes B's `artwork_id` in `adjacent_artwork_ids` when B is placed in a slot listed in A's `adjacent_slot_ids` — and vice versa (AC-LW-10)
- `_is_arrangement_matched()` returns true for the example clue (graffiti wall + any floor piece) when the displayed set contains both; returns false after floor piece is removed (Formula LW-1 example)
- Save/load: all placed artworks restore to correct slots with correct `hung_in_act` values; all fired unlock IDs persist (AC-LW-14)
- `KNOWN_MOVEMENTS` contains at least the movements present in authored ArtworkItem JSON files — no movement silently missing
- `assets/data/loft/*.tres` included in export preset — `get_placement_state()` returns the loft LOFT_ID location's slot definitions in exported build (export smoke check)

## Related Decisions
- ADR-0002 — SaveSystem `"wall_arrangement"` serializer registration
- ADR-0003 — SceneActManager: `get_current_act()`, `has_flag()`, `set_flag()`, `act_boundary_entered` signal
- ADR-0004 — NpcSystem: `CharacterDefinition.loft_reactions: Array[LoftReaction]`; LoftReaction/LoftReactionCondition constructed by NpcSystem JSON loader
- ADR-0005 — ArtworkCatalog: `ArtworkItem.arrangement_clue: ArrangementClue`; ArrangementClue/ClueSlotCondition constructed by ArtworkCatalog JSON loader; **update required**: type `arrangement_clue`, `npc_reactions`, `curse_effects`
- ADR-0008 — Show Outcome calls `WallArrangementManager.build_snapshot()` — `WallSnapshot` schema defined here is the contract ADR-0008 must consume
- `design/gdd/loft-wall.md` — full system specification; **GDD sync required**: (1) flag API calls in LW-2 use two-arg form → update to single-key String form; (2) serializer key `"artwork_state"` → `"wall_arrangement"`
