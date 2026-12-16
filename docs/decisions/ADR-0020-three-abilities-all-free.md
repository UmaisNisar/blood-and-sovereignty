# ADR-0020: Three abilities, all free

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0020 |
| Date | 2026-11-08 (addendum 2: costs; addendum 3: the set) |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | [ADR-0017](ADR-0017-six-ability-test-set.md) (six abilities); GDD §9's "at most 4" for the slice; the M8 Blood costs (M8 plan D6) |
| Superseded by | – |
| Affected systems | Abilities, combat, feeding, enemies and perception, input, HUD and ability bar, journal, audio, art |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
After testing six abilities, the owner simplified twice on 2026-11-08: first the costs (addendum 2), then the set
(addendum 3).

## Decision
- **Addendum 2:** "Shift — Blood Veil: No Blood cost. Use a short cooldown"; "Q — Enhanced Senses: No Blood cost, no
  duration limit and no resource drain"; "F — Blood Feeding: No Blood cost … appropriate animation and target
  restrictions rather than a Blood cost to prevent abuse." Bolt, Frenzy and Grasp could keep their costs.
- **Addendum 3:** "Remove the following abilities from the playable ability system: Blood Bolt, Predatory Grasp" and
  their slots, controls, onboarding and UI. "For the current M14 playable slice, Adrian should have exactly three
  active supernatural abilities": **Blood Veil** (Shift), **Enhanced Senses** (Q), **Blood Feeding** (F), all free;
  Feeding "is activated with one button press, not a hold interaction."
- **Blood Frenzy** is gone too: the owner's Blood decision the same day lists the three as "the current three
  abilities", and the M14 plan §4C removed Frenzy with Bolt and Grasp.

## Rationale
The owner's acceptance criterion: "All three abilities feel polished, responsive and satisfying" (addendum 3 §12).
Further reasons: not recorded.

## Alternatives considered
The six-ability set ([ADR-0017](ADR-0017-six-ability-test-set.md)); keeping costs on Bolt, Frenzy and Grasp
(addendum 2).

## Consequences and trade-offs
- The removed abilities' nodes, art and sounds were archived outside the project; their ledger rows were deleted
  (M14 plan §5).
- Q-62 ("Blood Frenzy" against the guardrail) is moot.
- **Scope:** the owner's words cover the slice and "the playable ability system". The full game's ability count, and
  how and when Adrian gains abilities (M15–M17), stay open with no Q-id (issue register). Dominate (GDD §9) is not
  addressed.
- With all abilities free, the Blood meter served no purpose, which led to [ADR-0021](ADR-0021-remove-combat-blood-meter.md).

## Evidence
- [OB-2026-11-08-m14-addendum-2-hud-ability-controls-journal-map-and-gameplay](../owner-briefs/OB-2026-11-08-m14-addendum-2-hud-ability-controls-journal-map-and-gameplay.md) (ability controls)
- [OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na](../owner-briefs/OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na.md) §2
- [OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete](../owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md)
- GDD §9 (three-ability summary), §18 (2026-11-08 rows); TDD §13 (2026-11-08); `.claude/plans/m14-ux-redesign.md` §4B, §4C; `systems/abilities/`
