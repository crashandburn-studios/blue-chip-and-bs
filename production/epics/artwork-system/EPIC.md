# Epic: Artwork System

> **Layer**: Foundation
> **GDD**: `design/gdd/artwork-system.md`
> **Architecture Module**: `ArtworkCatalog` (Autoload) + `ArtworkItem` (RefCounted)
> **Status**: Ready
> **Stories**: 2 stories — see table below

## Overview

Implements the Artwork System: a static catalog of all artworks in the game, each described by a three-layer schema (Layer A: Permanent Identity, Layer B: Social Metadata, Layer C: Runtime State). `ArtworkItem` is a `RefCounted` data class loaded from JSON at startup. `ArtworkCatalog` is the sole Autoload — all other systems access artworks exclusively through `get_artwork(id)`. Layer A and B fields are immutable after load; Layer C runtime state (ownership, discovery, wall placement) is mutable and is the only state persisted to save data. This epic implements the full catalog lifecycle: load, read API, curse magnitude calculation, `mark_artwork_sold()`, and save/load serializer registration.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|-----------------|-------------|
| ADR-0005: Artwork System Architecture | ArtworkItem as `class_name extends RefCounted`; JSON catalog at `res://assets/data/artwork/`; ArtworkCatalog Autoload with single read API; Layer C serializer for `artwork_catalog` key | LOW |
| ADR-0002: Save/Load System | Serializer registration pattern (`register_serializer("artwork_catalog", ...)` called in `ArtworkCatalog._ready()`) | MEDIUM (FileAccess.store_string() bool return — 4.4+, verified) |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-ART-001 | ArtworkItem three-layer schema (Layer A Permanent Identity, Layer B Social Metadata, Layer C Runtime State) | ADR-0005 ✅ |
| TR-ART-002 | Single read API: `ArtworkCatalog.get_artwork(id)` is the canonical read path (Rule 5) | ADR-0005 ✅ |
| TR-ART-003 | Layer A + Layer B immutable after catalog load (Rules 1, 2) | ADR-0005 ✅ |
| TR-ART-004 | NEGOTIATING ownership state collapses to UNCLAIMED on load (Rule 13) | ADR-0005 ✅ |
| TR-ART-005 | Cursed artwork magnitude sum floor enforced pre-delivery (AC-ART-011) — clamps to 1 if triggered sum is 0 | ADR-0005 ✅ |

## Implementation Notes

- `ArtworkItem` must use **typed** fields: `var _catalog: Dictionary[String, ArtworkItem]` (ADR-0005 §Risks — untyped forms produce GDScript static analysis warnings)
- `arrangement_clue: ArrangementClue = null` stays untyped until ADR-0007 (Loft/Wall Arrangement) is implemented; update then
- `mark_artwork_sold()` is the **only** way to transition `ownership_state` to `SOLD` — called exclusively by `ShowOutcomeManager`
- `NpcSystem.is_valid_npc_id(artist_id)` must be called at catalog load time; log warning on invalid reference, do not crash
- Serializer omits Layer A and B entirely; only Layer C runtime fields are persisted
- Autoload load order: 3rd (after SaveSystem and SceneActManager) — enforce via Project Settings → Autoloads

## Definition of Done

This epic is complete when:
- All stories are implemented, reviewed, and closed via `/story-done`
- `get_artwork("valid_id")` returns correct ArtworkItem; `get_artwork("unknown")` returns null
- Layer A/B snapshot test passes (AC-ART-001): no modification after processing
- NEGOTIATING collapse test passes (AC-ART-008)
- Curse magnitude floor test passes (AC-ART-011c)
- `mark_artwork_sold()` idempotency test passes
- Layer C round-trip save/load test passes (AC-ART-012a)
- `_serialize()` omits Layer A/B (AC-ART-012b)
- Unit tests in `tests/unit/artwork_catalog/` pass headlessly via GdUnit4
- Integration test in `tests/integration/save_load/` passes
- Code review confirms: no untyped Dictionary/Array declarations in production code

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | [ArtworkItem Data Model + ArtworkCatalog Load API + Discovery State Gates](story-001-artwork-item-data-model.md) | Logic | Ready | ADR-0005 |
| 002 | [Ownership State Machine + Curse System + Serializer Registration](story-002-artwork-catalog-state-and-serialization.md) | Integration | Ready | ADR-0005 + ADR-0002 |

**AC-ART-010** (cursed artwork deniable NPC remark timing) — deferred to Feature layer sprint; requires NpcSystem + ShowOutcomeManager.

## Next Step

Run `/story-readiness production/epics/artwork-system/story-001-artwork-item-data-model.md` before starting Story 001, then `/dev-story` to begin implementation.
