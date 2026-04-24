# Prototype Report: Artist Dialogue with Memory

*Date: 2026-04-23*
*Engine: Godot 4.6 / GDScript*
*Status: Concluded*

---

## Hypothesis

A dialogue system that remembers previous choices and closes future options will
feel meaningfully different from a flat tree. The player will feel the relationship
building or burning in real time — not just from different text, but from doors
that close permanently. Specifically: seeing a greyed-out option with the reason it
is locked should feel informative and consequential, not arbitrary or punishing.

---

## Approach

Single GDScript scene (~400 lines), no art assets. Three sequential sessions with
one NPC (Marcus V.). Trust variable (0–100) displayed live with a colour-coded bar.
Six choices in S2, several locked by prior session flags or trust thresholds.
Locked choices shown greyed-out with the reason inline. S3 deal determined entirely
by accumulated trust + flags, with a breakdown of what shaped the outcome.

Shortcuts taken: no art, no money system, no inventory, no show — dialogue only.
One restart to try a different path; no mid-session branching save.

---

## Results

### What happened, specifically

**The memory system is legible.** The trust number changing, the flags ticking over,
and the locked options in S2 all communicated causality. The player understood that
prior choices had changed what was available — the system was not opaque.

**The content felt synthetic despite the system working.** The S2 entry beat
("You came back.") is identical regardless of S1 path — Marcus doesn't acknowledge
whether you flattered him yesterday or tried to buy from him cold. Options are
locked correctly, but the NPC's *opening posture* doesn't adapt, which undermines
the feeling that he remembers you specifically.

**Showing path-exclusive locked options created noise.** Option C in S2
("I led with money last time — that was wrong") is always visible, greyed-out with
its lock reason, even if the player never led with money. The player saw money
being discussed in every run regardless of their approach. This is the opposite of
the intended effect: instead of the player feeling their path was unique, they saw
all possible paths simultaneously. The locked-option display surfaced topics that
weren't part of their conversation.

**The insider path was inaccessible.** Trust ≥ 55 at S2 entry is only achievable
via flattery in S1 (+15, total 55). Any other S1 choice leaves the player short
(direct: 45, coffee: 43, money: 30). The lock reason ("trust too low: need 55,
have X") showed the number but gave no signal that a specific prior choice was the
only route there. The path felt accidentally hidden rather than deliberately teased.

**Marcus's character voice reads as imperious rather than hungry.** A Bronx
underground painter in 1988 still trying to make it would be more ambivalent —
protective of his time but aware he needs the platform. The current lines
("Come back when you know what you want") read as an established artist gatekeeping,
not a struggling one protecting himself. This is a character accuracy failure, not
a system failure.

**UI: dialogue text area too short.** With 155px of text height, longer beats
(especially S3's deal breakdown) required scrolling. There was unused vertical space
below the choices. Proportion should be ~75/25 text-to-choices, not the current
inverse.

---

## Metrics

- Sessions completed per run: all 3 within ~4 minutes
- Insider path unlocked: no (threshold too tight, not signalled)
- "Try another path" motivation: moderate — the S3 breakdown sparked curiosity about
  what a better deal would have looked like, but the synthetic feel of S2 reduced urgency
- Trust-as-score vs. trust-as-consequence: felt like a score — didn't feel earned
  because the S2 opening didn't acknowledge S1 choices in text, only in option availability
- Locked option feel: informative for threshold gates (trust number made sense),
  confusing for path-exclusive locks (why is money being discussed if I never mentioned it?)

---

## Recommendation: PROCEED (with design rules)

**The system is validated. The content execution is not.**

The core question — does dialogue memory feel meaningfully different from a flat
tree? — gets a **qualified yes**: the causality is legible, the trust meter works,
and the S3 deal breakdown landed as a satisfying reveal. The player understood that
their choices changed what was available.

What doesn't work is specific to this prototype's content choices, not the system
architecture. These are fixable in the GDD as design rules, not reasons to
iterate the prototype again.

---

## Design Rules for Production GDD

These rules are binding constraints derived from prototype findings. Any dialogue
system implementation must follow them.

### Rule 1: Two classes of locked option — hide path-exclusive, show threshold-based

- **Path-exclusive locks** (requires a different S1 choice): **do not show**.
  The player should only see the options that exist on their path. Seeing locked
  options for routes not taken surfaces topics that weren't part of the conversation
  and makes all paths feel the same.
- **Threshold locks** (requires trust/stat above a value on any path): **show
  greyed-out with reason**. These tell the player "you could have had this if
  you'd built more trust" — that's useful information and motivates replaying.

### Rule 2: Session entry text must adapt to prior session state

Every session's opening beat must have at least two variants: one for high-warmth
prior sessions and one for low-warmth. Marcus should acknowledge whether you two
parted well or badly before the player sees any choices. The options can be the
same; the NPC's opener cannot be.

### Rule 3: Character voice — hungry and self-protective, not imperious

Marcus is a working artist who needs money and recognition but won't admit either
directly. His guardedness is self-protection, not power. He doesn't send the
player away imperiously — he keeps painting and talks around the corner of his
canvas. Revision benchmark: every Marcus line should be readable as something a
real person says to avoid showing they care, not to demonstrate they don't need you.

### Rule 4: Gated paths need a hint, not just a number

A threshold lock that reads "trust too low: need 55, have 43" tells the player the
gap but not how to close it. Every threshold-locked option should have a visible
hint: a line of dialogue earlier in the session where Marcus gestures toward the
topic without offering it. The player should feel "I should have said something
different" not "I should have had a higher number."

### Rule 5: Layout — dialogue text at ≥ 70% of vertical space

Choices are secondary to reading. The dialogue text panel must be at least 70% of
the available vertical height. Choices compress; dialogue does not scroll.

---

## Architecture Requirements (if Proceeding)

- `DialogueSession` — a resource type, not a hardcoded array. Each session is an
  authored `.tres` or JSON file with speaker, beats, choices, lock conditions, and
  effects. No dialogue data in code.
- `DialogueMemory` — a persistent Dictionary (or Resource) that accumulates flags
  and numeric values across sessions. Must be saveable. Used as the single source
  of truth for all lock conditions.
- Lock condition types: `flag_required`, `flag_forbidden`, `stat_threshold` (gte/lte),
  `composite` (AND/OR of the above). Path-exclusive locks = `flag_required` with
  `visible: false`. Threshold locks = `stat_threshold` with `visible: true`.
- `DialogueManager` — state machine, not a beat array. Manages session progression,
  evaluates lock conditions at display time (not authoring time), applies effects,
  and emits signals on session end.

---

## CD-PLAYTEST: Skipped — Lean mode.

*Prototyper recommendation stands: PROCEED with design rules.*

---

## Lessons Learned

1. **Memory is legible; content must earn it.** The system communicating "this door
   is closed" is not enough — the NPC must *behave* differently based on history.
   Memory in options without memory in demeanour feels mechanical.

2. **Show threshold locks, hide path locks.** Visible locked options for paths not
   taken undermine the feeling of a unique conversation. The player sees the branching
   structure of the system, not the texture of their own path.

3. **The S3 reveal is the strongest moment.** The deal breakdown showing what each
   prior choice contributed landed as intended. This format — "here is what you got
   and here is why" — is worth expanding in production. Consider showing it at
   every relationship milestone, not just the negotiation.

4. **Threshold gates need signal, not just value.** A locked option with a number
   is information; a locked option with a hint is design. The path to the insider
   option should be seeded earlier in the conversation naturally, so hitting the
   threshold feels like reward for attentiveness, not luck.

5. **Character voice is a system constraint.** Marcus reading as imperious made
   the trust meter feel wrong — why am I building trust with someone who clearly
   doesn't need me? Character accuracy and system feel are coupled: if the NPC
   doesn't seem to want the relationship, the relationship meter loses meaning.
