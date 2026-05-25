# ADR-0005: Artwork System Architecture

## Status
Accepted

## Date
2026-05-25
Updated: 2026-05-26 — Added `mark_artwork_sold(artwork_id: String)` to public API (single-writer for `ownership_state = SOLD`; called by ShowOutcomeManager per ADR-0008 §"ArtworkCatalog Additive Update"). Typed `arrangement_clue` field with `ArrangementClue` from ADR-0007. Resolves CONFLICT-6 and CONFLICT-7 from architecture-review-2026-05-26. No behaviour change — ADR-0008 already specifies the implementation; ADR-0007 already defines `ArrangementClue`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Core / Scripting |
| **Knowledge Risk** | MEDIUM — Godot 4.4–4.7 are post-LLM-cutoff |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md`, `docs/engine-reference/godot/current-best-practices.md` |
| **Post-Cutoff APIs Used** | `Array[ArtworkItem]` typed arrays with RefCounted base class (confirmed supported in 4.x); `Dictionary[String, ArtworkItem]` typed dictionary as catalog backing store |
| **Verification Required** | (1) Confirm `Dictionary[String, ArtworkItem]` typed dictionary with RefCounted value type works in Godot 4.7 — typed Dictionary[K,V] added in 4.4; (2) Confirm `JSON.parse_string()` null-checks are consistent in 4.7 (same as ADR-0004 requirement); (3) Test curse magnitude sum clamping logic in unit tests before content integration |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 — `ArtworkCatalog` registers `"artwork_catalog"` serializer with `SaveSystem`; ADR-0003 — `ArtworkCatalog` emits world_state flags at acquisition milestones for Dialogue System callbacks; ADR-0004 — `NpcSystem.is_valid_npc_id()` used to validate `artist_id` references at catalog load time |
| **Enables** | ADR-0007 (Loft/Wall Arrangement) — reads `dimensions`, `visual_asset`, Layer B social metadata, `wall_slot_id`; ADR-0008 (Show Outcome) — reads Layer B snapshot of `OWNED_DISPLAYED` artworks; ADR-0006 (Location/Navigation) — `origin_location_id` drives initial artwork placement |
| **Blocks** | Acquisition System implementation, Show Outcome System implementation, Loft/Wall Arrangement implementation — all require ArtworkItem schema to be defined |
| **Ordering Note** | ADR-0002, ADR-0003, and ADR-0004 must be Accepted before this ADR can be Accepted. `ArtworkCatalog` must be listed 3rd in Project Settings → Autoloads (after SaveSystem and SceneActManager) |

## Context

### Problem Statement
Every system that touches artworks — Acquisition, Loft/Wall Arrangement, Show Outcome, Economy, UI — needs a shared data model. No architectural decision currently defines `ArtworkItem` class structure, how the catalog is loaded, which Autoload handles it, how Layer C runtime state is mutated, or how the NEGOTIATING→UNCLAIMED save/load collapse is enforced. These must be defined before dependent systems can be implemented.

### Constraints
- Godot 4.7 / GDScript only
- `ArtworkItem` must use `extends RefCounted` — multiple systems hold references to catalog entries; RefCounted ensures in-flight references remain valid if catalog state is modified concurrently during a session
- `ArtworkCatalog` is an Autoload — it is in Project Settings Autoloads as item 3 (after SaveSystem, SceneActManager), ensuring `SaveSystem.register_serializer()` is always safe to call from `_ready()`
- Character content files must be editable outside the Godot Editor — JSON format at `assets/data/artworks/[id].json` (consistent with ADR-0001 dialogue files, ADR-0004 character files)
- Layer A and Layer B fields are **immutable after catalog load** — no system may modify them; only Layer C fields mutate during play
- Layer C mutations are **direct field writes** by owning systems on the returned `ArtworkItem` reference — `ArtworkCatalog` does not provide write-gating methods
- NEGOTIATING ownership state must collapse to UNCLAIMED on save/load restore (GDD Rule 13)
- Cursed artwork magnitude sum floor is enforced by ArtworkCatalog before delivery to Show Outcome (AC-ART-011): if the sum of magnitudes across all triggered curse effects in a show equals 0, it is clamped to 1

### Requirements
- Define `ArtworkItem` as a GDScript class with Layer A (permanent identity), Layer B (social metadata), and Layer C (runtime state) fields
- Load catalog from `assets/data/artworks/[id].json` at game start
- Expose read API: `get_artwork(id: String) -> ArtworkItem`, `get_artworks_at_location(location_id: String) -> Array[ArtworkItem]`, `get_owned_displayed() -> Array[ArtworkItem]`
- Register `"artwork_catalog"` serializer with SaveSystem — Layer C fields only; Layer A+B never saved
- Validate `artist_id` references against NpcSystem at load time
- Clamp `minimum_price` to `asking_price` if authored `minimum_price > asking_price` (Edge Cases)
- Enforce NEGOTIATING→UNCLAIMED collapse in `_deserialize()`

## Decision

**`ArtworkCatalog` Autoload with `ArtworkItem extends RefCounted`, JSON catalog, direct Layer C mutation by owning systems.**

`ArtworkCatalog` is a GDScript Autoload (3rd in load order) that loads the catalog from JSON, validates references, registers the `"artwork_catalog"` serializer, and exposes a read API. Systems that write Layer C fields (`ownership_state`, `discovery_state`, etc.) do so by calling `get_artwork(id)` to obtain the `ArtworkItem` reference, then writing the field directly. This keeps `ArtworkCatalog` as a pure catalog — it doesn't mediate writes or enforce field-level access control beyond the state collapse rules enforced in `_deserialize()`.

Discovery and ownership states are `const` string values defined on `ArtworkItem` (pseudo-enum pattern). State transitions are not validated at the catalog level — systems are responsible for calling `get_artwork()` and setting the correct state per the GDD transition table.

### Architecture

```
assets/data/artworks/
  marco_cop_car_1986.json    ← ArtworkItem (Layers A, B; Layer C defaults)
  ...
  [id].json

src/core/
  artwork_catalog.gd   ← Autoload; read API + serializer
  artwork_item.gd      ← class_name ArtworkItem extends RefCounted
```

### ArtworkItem Class

```gdscript
# artwork_item.gd
class_name ArtworkItem
extends RefCounted

# ── Discovery state constants (pseudo-enum) ──────────────────────────────────
const DISCOVERY_UNKNOWN         := "UNKNOWN"
const DISCOVERY_SCOUTED_REMOTE  := "SCOUTED_REMOTE"
const DISCOVERY_SCOUTED_IN_PERSON := "SCOUTED_IN_PERSON"

# ── Ownership state constants ─────────────────────────────────────────────────
const OWNERSHIP_UNCLAIMED       := "UNCLAIMED"
const OWNERSHIP_NEGOTIATING     := "NEGOTIATING"
const OWNERSHIP_IN_TRANSIT      := "IN_TRANSIT"
const OWNERSHIP_OWNED_STORAGE   := "OWNED_STORAGE"
const OWNERSHIP_OWNED_DISPLAYED := "OWNED_DISPLAYED"
const OWNERSHIP_SOLD            := "SOLD"
const OWNERSHIP_LOST_TRANSIT    := "LOST_TRANSIT"
const OWNERSHIP_LOST_DEBT       := "LOST_DEBT"
const OWNERSHIP_LOST_UNREACHABLE := "LOST_UNREACHABLE"

# ── Layer A — Permanent Identity (immutable after load) ───────────────────────
var id: String = ""
var title: String = ""
var artist_id: String = ""
var movement: String = ""
var act_available: int = 1
var asking_price: int = 0
var minimum_price: int = 0       # clamped to asking_price if authored > asking_price
var dimensions: Dictionary = {}  # { "w": int, "h": int }
var origin_location_id: String = ""
var visual_asset: String = ""
var inspect_description: String = ""
var short_label: String = ""

# ── Layer B — Social Metadata (immutable after load; never exposed in UI) ─────
var thematic_tags: Array[String] = []
var npc_reactions: Array = []        # Array of { npc_id, stance, reason } Dictionaries
var controversy_level: int = 0       # 0–3
var commercial_appeal: int = 0       # 0–3
var street_cred: int = 0             # 0–3
var artist_relationship_gate = null  # { npc_id, min_trust?, required_flag? } or null
var cursed: bool = false
var curse_effects: Array = []        # Array of { effect_type, magnitude, trigger_condition, target_npc_id? }
var arrangement_clue: ArrangementClue = null   # ArrangementClue defined in ADR-0007

# ── Layer C — Runtime State (serialized; mutates during play) ─────────────────
# Written directly by owning systems on the ArtworkItem reference returned by get_artwork().
# Each field's owning system is documented in ArtworkSystem GDD Rule 5.
var discovery_state: String = DISCOVERY_UNKNOWN
var ownership_state: String = OWNERSHIP_UNCLAIMED
var current_location: String = ""    # set from origin_location_id at load
var wall_slot_id: String = ""
var price_paid = null                # int or null
var market_value: int = 0            # initialized to asking_price at load
var acquired_in_act = null           # int or null
var curse_revealed: bool = false
var curse_triggered: bool = false
var hung_in_act: int = 0             # 0 = never hung
```

### Key Interfaces

**`ArtworkCatalog` Autoload — public API:**

```gdscript
# Read API — all callers use these; never access _catalog dict directly
func get_artwork(id: String) -> ArtworkItem          # null if not found
func get_artworks_at_location(location_id: String) -> Array[ArtworkItem]
func get_owned_displayed() -> Array[ArtworkItem]     # all OWNED_DISPLAYED artworks (Show Outcome snapshot)
func get_all_ids() -> Array[String]                  # all catalog IDs
func is_valid_artwork_id(id: String) -> bool

# Single-writer write API — ArtworkCatalog owns ownership_state transitions to SOLD.
# Called by ShowOutcomeManager after a successful sale negotiation. Idempotent.
# Does NOT clear wall_slot_id (artwork stays on wall until AcquisitionSystem collects).
# Does NOT change current_location (artwork stays at loft).
func mark_artwork_sold(artwork_id: String) -> void

# SaveSystem registration
func _ready() -> void:
    _load_catalog()
    SaveSystem.register_serializer("artwork_catalog", _serialize, _deserialize)
```

**Serializer — Layer C only, NEGOTIATING collapse:**

```gdscript
func _serialize() -> Dictionary:
    var payload := {}
    for id in _catalog:
        var item: ArtworkItem = _catalog[id]
        # Omit artworks with all-default Layer C values (UNKNOWN + UNCLAIMED)
        # to keep save files minimal
        if item.discovery_state == ArtworkItem.DISCOVERY_UNKNOWN \
                and item.ownership_state == ArtworkItem.OWNERSHIP_UNCLAIMED:
            continue
        payload[id] = {
            "discovery_state": item.discovery_state,
            "ownership_state": item.ownership_state,
            "current_location": item.current_location,
            "wall_slot_id": item.wall_slot_id,
            "price_paid": item.price_paid,
            "market_value": item.market_value,
            "acquired_in_act": item.acquired_in_act,
            "curse_revealed": item.curse_revealed,
            "curse_triggered": item.curse_triggered,
            "hung_in_act": item.hung_in_act,
        }
    return payload

func _deserialize(data: Dictionary) -> void:
    for id in data:
        var item: ArtworkItem = _catalog.get(id)
        if item == null:
            push_error("ArtworkCatalog: unknown id in save data: %s" % id)
            continue
        var saved := data[id]
        # GDD Rule 13: NEGOTIATING collapses to UNCLAIMED on load
        var saved_ownership: String = saved.get("ownership_state", ArtworkItem.OWNERSHIP_UNCLAIMED)
        if saved_ownership == ArtworkItem.OWNERSHIP_NEGOTIATING:
            saved_ownership = ArtworkItem.OWNERSHIP_UNCLAIMED
        item.discovery_state = saved.get("discovery_state", ArtworkItem.DISCOVERY_UNKNOWN)
        item.ownership_state = saved_ownership
        item.current_location = saved.get("current_location", item.origin_location_id)
        item.wall_slot_id = saved.get("wall_slot_id", "")
        item.price_paid = saved.get("price_paid", null)
        item.market_value = saved.get("market_value", item.asking_price)
        item.acquired_in_act = saved.get("acquired_in_act", null)
        item.curse_revealed = saved.get("curse_revealed", false)
        item.curse_triggered = saved.get("curse_triggered", false)
        item.hung_in_act = saved.get("hung_in_act", 0)
```

**Curse magnitude sum floor (ArtworkCatalog responsibility — AC-ART-011):**

```gdscript
# Called by ShowOutcomeManager to get the total curse magnitude for a set of artworks.
# Floor of 1 is enforced here — if triggered artworks sum to 0, returns 1.
# ShowOutcomeManager must not apply its own floor — this is the canonical value.
func get_curse_magnitude_sum(artwork_ids: Array[String]) -> int:
    var total := 0
    for id in artwork_ids:
        var item: ArtworkItem = _catalog.get(id)
        if item == null or not item.cursed:
            continue
        for effect in item.curse_effects:
            total += effect.get("magnitude", 0)
    if total == 0 and artwork_ids.size() > 0:
        return 1   # floor: triggered curse always has nonzero magnitude
    return total
```

## Alternatives Considered

### Alternative A: ArtworkItem extends Resource + .tres files
- **Description**: Author artwork definitions as `.tres` Resource files, editable in Godot Inspector.
- **Pros**: Inspector UI; typed `@export` fields; supports `preload()`.
- **Cons**: `.tres` files require Godot Editor to author — writers cannot edit them in a text editor. Inconsistent with the project's established JSON content convention. Layer B nested fields (`npc_reactions`, `curse_effects`) would require multiple Resource subclass types, adding cross-GDD Resource dependency complexity.
- **Rejection Reason**: Non-writer-editable format; inconsistent with project JSON convention established in ADR-0001.

### Alternative B: ArtworkItem extends Object
- **Description**: Use `extends Object` for a pure GDScript data class.
- **Cons**: No reference counting — multiple systems holding references to the same `ArtworkItem` risk use-after-free if the catalog is modified while references are outstanding. `extends RefCounted` resolves this at zero cost.
- **Rejection Reason**: Reference safety requires RefCounted.

### Alternative C: Centralized write methods on ArtworkCatalog
- **Description**: ArtworkCatalog provides `set_ownership_state(id, state)`, `set_discovery_state(id, state)`, etc. instead of letting owning systems write fields directly on the returned ArtworkItem.
- **Pros**: Centralized validation; ArtworkCatalog can emit signals on every state change; prevents invalid state values.
- **Cons**: Nine separate write methods for Layer C; high boilerplate for MVP; state validation belongs in the writing system (Acquisition, Loft/Wall, etc.) per the GDD's field-ownership model. State transition signals are emitted by the owning system, not the catalog.
- **Rejection Reason**: Over-engineered for MVP scope. Layer C field ownership is documented in GDD Rule 5; enforcement is by convention and code review, not runtime gating. Revisit if multiple systems start writing to the same fields incorrectly.

## Consequences

### Positive
- Simple Autoload catalog — systems call `get_artwork(id)` and write directly; minimal indirection
- JSON format is writer-editable and consistent with established content conventions
- NEGOTIATING collapse is enforced centrally in `_deserialize()` — no owning system needs to implement it
- Curse magnitude floor in `get_curse_magnitude_sum()` is authored once and is the canonical value for Show Outcome System
- Layer A+B immutability is documented in the class; violations are caught in code review and GUT unit tests (AC-ART-001)

### Negative
- No runtime enforcement of Layer A+B immutability — authors can accidentally write to `item.asking_price`, etc.; enforce in code review and GUT snapshot test (AC-ART-001)
- No centralized write gating — if an unauthorized system writes a Layer C field, the error is detectable only through GUT tests and review, not at runtime
- `Dictionary[String, ArtworkItem]` backing store with typed dict (4.4+) needs verification that typed Dictionary with RefCounted value type works correctly in 4.7

### Risks
- **Layer A+B mutation by unauthorized system**: Mitigated by GUT snapshot test (AC-ART-001) and code review enforcement. If a system modifies `asking_price`, the snapshot diff catches it.
- **JSON parse failure on malformed artwork file**: `JSON.parse_string()` returns null on failure. ArtworkCatalog must null-check every parse result and skip the malformed file with an error log — do not crash at startup on a bad file.
- **`artist_id` referencing unknown NPC**: Validated at load time via `NpcSystem.is_valid_npc_id()`. Load-time validation only — if an NPC is later removed from the catalog (post-patch), the artwork retains the stale `artist_id`. Log warning at load time; do not remove the artwork.
- **`minimum_price > asking_price` authoring error**: Clamped at load time with error log. Negotiation floor equals asking_price. AC-ART-002 tests this.
- **NEGOTIATING collapse and active negotiation UI**: If the player was mid-negotiation when the game was saved and force-quit, the next load collapses to UNCLAIMED. The negotiation must restart from the beginning. The Acquisition System must not assume NEGOTIATING state persists across loads — it must check `discovery_state` to re-enter negotiation, not `ownership_state`.
- **Untyped collection declarations (engine specialist WARN)**: The Key Interfaces section shows `var _catalog: Dictionary` and `var npc_reactions: Array = []` / `var curse_effects: Array = []`. In implementation, use typed forms: `var _catalog: Dictionary[String, ArtworkItem] = {}` and `Array[Dictionary]` for both array fields. The untyped forms defeat GDScript's static type inference and will emit static analysis warnings per `deprecated-apis.md`. This is an implementation detail — no ADR revision required, but implementation must use typed forms.
- **Untyped nullable Layer B fields**: `var arrangement_clue = null` and `var artist_relationship_gate = null` will produce GDScript static analysis warnings ("Variable is not typed") until the `ArrangementClue` type is defined in ADR-0007 (Loft/Wall Arrangement). Expected and intentional — update both fields to typed form (`var arrangement_clue: ArrangementClue = null`) when ADR-0007 is written.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|---|---|---|
| `artwork-system.md` | ArtworkItem three-layer schema (Permanent Identity, Social Metadata, Runtime State) | `ArtworkItem` class with Layer A, B, C fields exactly as specified in the GDD |
| `artwork-system.md` | One read API: `get_artwork(id)` (Rule 5) | `ArtworkCatalog.get_artwork()` is the canonical read path; no direct `_catalog` access from outside |
| `artwork-system.md` | Layer A+B immutable after load (Rules 1, 2) | Fields initialized from JSON at load; no write methods; immutability enforced by convention + AC-ART-001 snapshot test |
| `artwork-system.md` | NEGOTIATING collapses to UNCLAIMED on load (Rule 13) | `_deserialize()` converts NEGOTIATING → UNCLAIMED centrally; AC-ART-008 tests this |
| `artwork-system.md` | Cursed artwork magnitude floor enforced pre-delivery (AC-ART-011) | `get_curse_magnitude_sum()` clamps to minimum 1 when triggered artworks sum to 0 |
| `artwork-system.md` | `minimum_price` clamped to `asking_price` on authoring error | Load-time clamp with error log; AC-ART-002 tests this |
| `show-outcome.md` | Single-writer ownership_state transitions to SOLD (Rule 9/10) | `mark_artwork_sold(artwork_id)` is the canonical SOLD transition — called by ShowOutcomeManager after sale negotiation; idempotent on repeated calls |
| `save-load.md` | `"artwork_catalog"` serializer registered at `_ready()` | `SaveSystem.register_serializer("artwork_catalog", ...)` called in `ArtworkCatalog._ready()` |
| `save-load.md` | Only Layer C runtime fields in serialized payload (Rule 7.4 pattern) | `_serialize()` omits Layer A and B; only Layer C fields written; AC-ART-012 verifies |
| `npc-character.md` | `artist_id` must reference a valid NPC catalog entry | `NpcSystem.is_valid_npc_id(artist_id)` called at load time; warning logged for invalid references |
| `artwork-system.md` | `artwork_catalog` Autoload load order (3rd, after SaveSystem and SceneActManager) | Documented as Autoload constraint; enforced via Project Settings → Autoload ordering |

## Performance Implications
- **CPU**: `get_artwork(id)` is a single Dictionary lookup — O(1). `get_owned_displayed()` is O(N) where N = catalog size (≤ 100 artworks). Acceptable at designed scale.
- **Memory**: Full catalog in memory (~100 `ArtworkItem` objects with Layer A/B JSON data). Estimated < 1 MB.
- **Load Time**: JSON parsing for ~100 artwork files estimated < 20 ms at startup. Not on critical load path.
- **Network**: N/A — single-player.

## Migration Plan
No existing artwork code. New implementation starts from scratch in `src/core/`.

## Validation Criteria
- `get_artwork("marco_cop_car_1986")` returns an `ArtworkItem` with correct Layer A values matching authored JSON
- `get_artwork("unknown_id")` returns `null` without crashing
- After any system processes an `ArtworkItem`, Layer A and Layer B field values are unchanged (AC-ART-001 snapshot test)
- `minimum_price > asking_price` in authored JSON → clamped to `asking_price` at load with error log (AC-ART-002)
- `NEGOTIATING` ownership state in save data → restored as `UNCLAIMED` on load (AC-ART-008)
- `get_owned_displayed()` returns only artworks with `ownership_state == OWNED_DISPLAYED`
- `_serialize()` payload contains no Layer A or Layer B fields (AC-ART-012b)
- Cursed artworks with magnitude sum 0 in a show → `get_curse_magnitude_sum()` returns 1 (AC-ART-011c)
- `artist_id` referencing a non-existent NPC → warning logged at load; artwork remains in catalog
- Duplicate `register_serializer("artwork_catalog", ...)` call triggers assert in debug builds (ADR-0002 contract)
- Layer C fields restored to pre-save values after full save/load cycle (AC-ART-012a)
- `mark_artwork_sold("unknown_id")` pushes error and returns without crashing
- `mark_artwork_sold(id)` called twice on the same artwork is idempotent — second call is a no-op; no `push_error`, no signal re-emission
- `mark_artwork_sold(id)` sets `ownership_state == OWNERSHIP_SOLD`; does NOT modify `wall_slot_id` or `current_location`

## Related Decisions
- ADR-0001 — Dialogue System JSON content format established the convention followed here
- ADR-0002 — SaveSystem `"artwork_catalog"` serializer registered in `ArtworkCatalog._ready()`
- ADR-0003 — `SceneActManager` fires `LOST_UNREACHABLE` transitions when locations lock permanently
- ADR-0004 — `NpcSystem.is_valid_npc_id()` validates `artist_id` references at catalog load
- ADR-0007 — `ArrangementClue` class definition used in typed `arrangement_clue` field
- ADR-0008 — `mark_artwork_sold()` consumer; ADR-0008 §"ArtworkCatalog Additive Update" specifies the implementation that this ADR's Key Interfaces now documents
- `design/gdd/artwork-system.md` — full system specification (ArtworkItem schema, state machine, formulas, edge cases)
