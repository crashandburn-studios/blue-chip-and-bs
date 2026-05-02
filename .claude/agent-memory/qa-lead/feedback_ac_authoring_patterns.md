---
name: AC Authoring Patterns — Recurring Failures
description: Patterns that have caused BLOCKING findings across multiple GDD reviews on this project
type: feedback
---

These patterns have each caused at least one BLOCKING finding. Flag them immediately when reviewing any GDD's AC section.

**Why:** The same structural errors recur across passes because authors write ACs from the design perspective (what is true) rather than the test perspective (what a tester can independently verify).

**How to apply:** Run this as a checklist on every AC before passing to QA review. Any "yes" answer is a candidate blocker.

1. "Either/or" in Given + mandatory dual-fixture in Fixture Requirement: these contradict each other. The AC is two tests written as one. Split it. (Seen in AC-NPC-003 pass 4.)

2. Test exercises behavior in System B, filed in System A's GDD: the AC cannot be executed at System A's boundary alone. Move it to System B's GDD; replace in System A's GDD with a data-contract AC covering only what System A owns. (Seen in AC-NPC-031/032 pass 4 — Dialogue System hysteresis behavior filed in NPC GDD.)

3. "(or [alternative fixture])" in a fixture clause: the "or" permits a tester to satisfy the AC with only one sub-case, leaving the other code branch uncovered. Use "and" with explicit separate-fixture language, or split the AC. (Seen in AC-NPC-011b pass 4.)

4. Rule with no AC: a rule that has testable assertions but no corresponding AC passes QA by default. Every rule with a Failure mode needs an AC. (Seen in portrait priority rule pass 4.)

5. API property mandated by an AC but absent from the API spec table: creates an unspecified contract. The implementer may not add the property; the test will fail at setup. Add the property to the API table before the AC is filed. (Seen in AC-NPC-016 `catalog_reload_count` pass 4.)

6. Mixed verification modes in a single Then clause with no note: return-value assertions and log-capture assertions require different test infrastructure (mock logger vs. direct assertion). If an AC mixes them, note which assertions require log capture so the tester knows to set up the infrastructure. (Seen in AC-NPC-012 assertion 4 pass 4.)
