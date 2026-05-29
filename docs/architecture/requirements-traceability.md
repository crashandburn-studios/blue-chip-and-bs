# Architecture Requirements Traceability

> **Canonical artifact**: `docs/architecture/tr-registry.yaml`
>
> This document is an index pointer. All TR-IDs, requirement text, coverage status,
> and ADR linkage live in the YAML registry, which is machine-readable and updated
> by `/architecture-review` Phase 8 on every run.

---

## Summary

| Field | Value |
|---|---|
| **Total requirements** | 67 |
| **Covered** | 66 |
| **Partial** | 0 |
| **Gap (intentionally deferred)** | 1 — TR-SO-007 (economy stub; deferred to Post-MVP) |
| **Foundation layer gaps** | **0** — all Foundation TRs covered before Pre-Production gate |
| **Baseline established** | 2026-05-25 (`architecture-review-2026-05-25.md`) |
| **Last verified** | 2026-05-26 (`architecture-review-2026-05-26.md`, verdict: PASS) |

---

## Registry Location

```
docs/architecture/tr-registry.yaml
```

**ID format**: `TR-[system-slug]-[NNN]` (three-digit, zero-padded per system)

**System slugs in use**:

| Slug | System | ADR |
|---|---|---|
| `SA` | Scene/Act System | ADR-0003 |
| `NPC` | NPC/Character System | ADR-0004 |
| `AW` | Artwork System | ADR-0005 |
| `LOC` | Location/Navigation System | ADR-0006 |
| `WA` | Loft/Wall Arrangement System | ADR-0007 |
| `SO` | Show Outcome System | ADR-0008 |
| `UI` | UI System | ADR-0009 |
| `DLG` | Dialogue System | ADR-0001 |
| `SL` | Save/Load System | ADR-0002 |

---

## Coverage by Layer

| Layer | TRs | Covered | Gap |
|---|---|---|---|
| Foundation (Scene, NPC, Artwork) | ~24 | 24 | 0 |
| Core (Location, Save/Load) | ~18 | 18 | 0 |
| Feature (Loft, Show, UI, Dialogue) | ~25 | 24 | 1 (TR-SO-007, deferred) |

> Layer boundary exact counts: see `docs/architecture/architecture.md` §Module Ownership.

---

## Governance Rules

- TR-IDs are **permanent**. Never renumber; use `status: deprecated` for removed requirements.
- New IDs are appended at the end of each system's list in `tr-registry.yaml`.
- Stories embed TR-IDs (e.g. `Requirement: TR-AW-003`) — stable IDs prevent story breakage
  when GDD requirement text is revised.
- `/create-stories` reads this registry to look up requirement text at story-write time.
- `/story-done` looks up current requirement text to detect drift between story and GDD.

---

## Review History

| Date | Report | Verdict | New TRs | Notes |
|---|---|---|---|---|
| 2026-05-25 | `architecture-review-2026-05-25.md` | CONCERNS | 67 (baseline) | 4 blocking conflicts found |
| 2026-05-26 | `architecture-review-2026-05-26.md` | PASS | 0 | All conflicts resolved; ADRs promoted to Accepted |
