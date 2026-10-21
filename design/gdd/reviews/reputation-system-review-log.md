## Review — 2026-10-21 — Verdict: NEEDS REVISION

Scope signal: M
Specialists: game-designer, systems-designer, qa-lead, economy-designer, narrative-director, creative-director (senior)
Blocking items: 9 | Recommended: 8 | Nice-to-have: 3
Summary: The core holds up (one hidden score, locked `add_reputation_delta` write interface, tier-only read API, no player-visible number). The failures are fit with surrounding documents: wrong scope tier (concept lists reputation tracking as NOT in MVP), a model conflict with the Dialogue and NPC/Character GDDs (they describe Reputation reading NPC trust; this GDD is a show-delta accumulator), nonexistent Scene/Act API calls (`get_flag`, public `current_act`), wrong ownership of `reputation_contribution_weight`, tier maths that holds only upward (90 − 31 = 59 skips RESPECTED downward; knob ranges self-inconsistent), a false pacing claim (only 3 shows in acts 3–5), and 5 of 16 ACs that cannot pass as written. With about 5 deltas per playthrough, three tiers with the start inside the widest band make reputation imperceptible, and nothing in MVP reads it. Eight design decisions (D1–D8) were put to the user.
Prior verdict resolved: First review
