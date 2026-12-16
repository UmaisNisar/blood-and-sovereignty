# ADR-0017: Six abilities for testing (the owner's ability addendum)

Authority: decision record. Status: historical (superseded). Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0017 |
| Date | 2026-11-07 (received 2026-11-08 02:33 UTC) |
| Status | Superseded |
| Provenance | Owner instructed |
| Supersedes | GDD §9's "at most 4 active abilities", for testing only |
| Superseded by | Costs: the owner's M14 addendum 2 (2026-11-08: Veil, Senses and Feeding free). The set: [ADR-0020](ADR-0020-three-abilities-all-free.md) (2026-11-08: three abilities) |
| Affected systems | Abilities, combat, input, HUD and ability bar, journal, audio, art |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
After the first hands-on evaluation of the slice, the owner wanted to test a fuller vampire ability set in M14.

## Decision
"I want to expand M14 to include the proposed vampire abilities below so I can personally test them in the improved
vertical slice": **Blood Feeding, Blood Veil** (replacing the dash), **Blood Bolt, Enhanced Senses, Blood Frenzy,
Predatory Grasp**. "Use the existing Blood resource. Do not introduce another resource." Starting costs were balance
values, "not immutable requirements". "For M14, make all six abilities available for testing in the slice … This is a
testing arrangement, not a decision that Adrian canonically possesses all these powers at the beginning of the main
story."

## Rationale
Recorded only as the owner's words above.

## Alternatives considered
Not recorded.

## Consequences and trade-offs
- Built in M14 (§4A): new nodes, an ability bar with Blood costs, sounds and art.
- The name "Blood Frenzy" met the terminology guardrail; Claude opened Q-62.
- Superseded within a day: addendum 2 made three abilities free; addendum 3 removed Bolt, Grasp and Frenzy, and the
  Blood decision removed the Blood meter ([ADR-0021](ADR-0021-remove-combat-blood-meter.md)). The removed code and art
  were archived outside the project (M14 plan §5).
- The record is kept in GDD §9 ("As built (M14): Adrian's six abilities", marked as the earlier state) and §18.

## Evidence
- [OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set](../owner-briefs/OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set.md)
- GDD §18 (2026-11-07, "Owner's ability addendum"); GDD §9; `.claude/plans/m14-ux-redesign.md` §4A
