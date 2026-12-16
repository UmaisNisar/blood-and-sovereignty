# ADR-0013: Milestone resequencing (M12 to M18A)

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0013 |
| Date | 2026-11-03 |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | The earlier ordering of M12 to M19 |
| Superseded by | – |
| Affected systems | Milestone governance; the Roadmap; every plan |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The roadmap had been revised since the original M11 planning documents, which still used the old numbers.

## Decision
"You must use the following sequence as the current owner-approved roadmap going forward. The older roadmap sequence
is superseded."
- M12 Audio and sound design foundation
- M13 Vertical slice
- M14 Scope review, hands-on evaluation and redesign ("an important owner review gate. I intend to personally evaluate
  the game at this stage")
- M15, M16, M17 Main story Acts I, II, III
- M18 Integration, polish and release preparation
- M18A Optional content, deferred until the main story plays end to end and the scope review is done

"Do not rename or retroactively change completed milestones." "Preserve historical milestone records and original
numbering."

## Rationale
For M12: "a dedicated milestone before the vertical slice", so the slice has representative audio. For M14: "Do not
assume that all systems are frozen after M13. M14 must provide room to address significant problems before full
main-story production begins."

## Alternatives considered
The previous order (old M12 slice, old M13 review, old M14 to M17 acts, old M18 polish and audio, old M19 release).

## Consequences and trade-offs
- Text written before 2026-11-03 keeps old numbers; "story unlocks (M14)" in old text means the old M14, now M15
  (Roadmap mapping table; issue register).
- M14 became the owner's first hands-on gate ([ADR-0006](ADR-0006-acceptance-on-automated-evidence.md)).

## Evidence
- [OB-2026-11-03-one-important-roadmap-clarification-…](../owner-briefs/OB-2026-11-03-one-important-roadmap-clarification-before-proceeding-our-de.md)
- [OB-2026-11-03-m11-consolidated-owner-decisions](../owner-briefs/OB-2026-11-03-m11-consolidated-owner-decisions.md) §4
- [Roadmap, "Current sequence"](../ROADMAP.md); [MILESTONES.md](../project/MILESTONES.md)
