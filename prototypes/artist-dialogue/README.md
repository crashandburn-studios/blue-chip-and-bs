# Prototype: Artist Dialogue with Memory

**Status**: Concluded — PROCEED (with design rules)
**Date**: 2026-04-23

## Hypothesis

A dialogue system that *remembers* previous choices and *closes* future options will
feel meaningfully different from a flat tree. The player will feel the relationship
building (or burning) in real time — not just from different text, but from doors
that close permanently. Specifically: seeing a greyed-out option with the reason it
is locked should feel informative and consequential, not arbitrary or punishing.

## How to Run

Open `project.godot` in Godot 4.6 and press F5. The prototype starts immediately.

**Playtest paths — try each run:**

| Path | Session 1 choice | Session 2 effect | Expected S3 deal |
|---|---|---|---|
| 1. Flattery → Insider | A (flattery) | D unlocked (trust ≥ 55), pick D | 3 pieces + Marcus attends + bonus piece |
| 2. Direct → Show | B (direct) | B available, A/C locked | 3 pieces discounted |
| 3. Money → Apology | C (money first) | C available, A/B locked, E blocked | 1–2 pieces |
| 4. Coffee only | D (coffee) | Most S2 options locked, low trust | 1 piece |

**What to evaluate per run:**
- Does the trust number changing feel like a consequence or just a score?
- When you see a greyed-out option in S2, does it feel like *your* fault or the system's fault?
- Do you know WHY an option is locked before you read the lock reason?
- In S3, does the deal breakdown ("how your choices shaped this") land as a satisfying reveal?
- Does the closed-door design motivate a restart, or does it feel frustrating?

## Findings

* ok feels more like a converation but still a bit synthetic: regardless of my first actions, always the same statements come up regarding talking about money.
* I was not able to unlock the insider path
* it's a bit awkward / unrealistic that the artist would be so cocky and distant if he was still trying to make it.
* the dialog area is too small and I have to scroll, although there is ample space below. The pane should not be 50/50 but 80/20.