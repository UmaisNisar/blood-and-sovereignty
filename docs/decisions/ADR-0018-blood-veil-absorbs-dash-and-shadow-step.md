# ADR-0018: Blood Veil replaces the dash and absorbs Shadow Step

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0018 |
| Date | 2026-11-07 |
| Status | Accepted |
| Provenance | Owner instructed (Blood Veil replaces the dash: M14 brief item 18 and the ability addendum §2); Claude decided (delegated) (Shadow Step absorbed into Blood Veil, M14 plan E1), "recorded for the owner's M14 review" |
| Supersedes | The M8 dash; Shadow Step (M8, an Act II ability in GDD §9) |
| Superseded by | – (Veil's cost and cooldown changed by addendum 2; see [ADR-0020](ADR-0020-three-abilities-all-free.md)) |
| Affected systems | Abilities, movement, combat, input, art, audio |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner: "I dislike the current dash mechanic. Repeatedly pressing Shift to dash feels like button-spamming and
doesn't fit the fantasy. My proposed replacement is **Blood Veil**." The game also had Shadow Step, a short teleport
through enemies.

## Decision
One ability, **Blood Veil**, on the old `dash` input, replaces both the dash and Shadow Step. Shadow Step's planned
non-combat uses (barred gates, gaps) move to Blood Veil and are not built yet. The name "Shadow Step" is retired.

## Rationale
"Shadow Step was already a short teleport through enemies with arrival invulnerability and a cooldown, which is what
Blood Veil describes; two such abilities would duplicate each other" (GDD §9; M14 plan E1).

## Alternatives considered
Keeping Shadow Step beside Blood Veil (rejected as duplication, above).

## Consequences and trade-offs
- An approval gap: no owner statement approving the Shadow Step absorption itself is recorded. The owner's later
  briefs name Blood Veil on Shift as one of the current abilities (the Blood decision, 2026-11-08). Open for the
  owner's confirmation at the M14 review (issue register).
- The input key freed by Shadow Step went to Predatory Grasp, later removed.
- Old text naming Shadow Step is marked superseded in place (GDD §9, AB §7, AB §14.7).

## Evidence
- [OB-2026-11-08-m14-owner-feedback-…](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md) item 18
- [OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set](../owner-briefs/OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set.md) §2
- [OB-2026-11-08-m14-design-decision-…](../owner-briefs/OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete.md) (current abilities)
- GDD §9 ("Why Blood Veil absorbed Shadow Step"); GDD §18 (2026-11-07, "Blood Veil absorbs Shadow Step"); TDD §13 (2026-11-07, "M14 E1"); `systems/abilities/blood_veil.gd`
