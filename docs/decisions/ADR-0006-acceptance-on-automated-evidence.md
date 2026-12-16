# ADR-0006: Milestones accepted on automated evidence; hands-on checks deferred

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0006 |
| Date | 2026-11-01 (M4 acceptance; brief received 2026-11-02 04:55 UTC) |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | – |
| Superseded by | – (amended in practice by the M14 hands-on gate, below) |
| Affected systems | Milestone governance, testing, camera, input and controllers, combat readability |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
M4 needed a visual check of the camera, a physical-controller test and a movement-feel assessment. The owner chose
not to play intermediate milestones.

## Decision
> "I am not going to manually inspect or play individual milestones. I will review and playtest the game once the
> complete game has been built. Therefore, accept M4 based on the completed implementation, automated test results,
> scripted playthrough, validator, and code review already reported." … "The full-game review is the manual
> acceptance gate."

Manual visual acceptance, physical controller testing and movement feel are recorded as deferred to the full-game
review. The same deferral was repeated for M5 to M9 (for M8 also "the playtester readability requirement").

## Rationale
Recorded only as the owner's words above.

## Alternatives considered
Not recorded.

## Consequences and trade-offs
- Milestones M4 to M12 were accepted on automated tests, scripted or real-game QA, restart tests, review and the
  validator. A clean build is not proof of feel; the deferred checks accumulate (issue register; Roadmap lines per
  milestone).
- **Amended in practice:** the owner's resequencing made M14 "an important owner review gate. I intend to personally
  evaluate the game at this stage" ([ADR-0013](ADR-0013-milestone-resequencing.md)). The owner evaluated the slice
  hands-on (M14 brief, 2026-11-07). The full-game review remains the final manual gate.
- Agents must not imply the owner has seen or played something: only automated evidence is claimed.

## Evidence
- [OB-2026-11-02-m4-acceptance-decision](../owner-briefs/OB-2026-11-02-m4-acceptance-decision.md)
- [OB-2026-11-02-m8-acceptance-decision](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md); [OB-2026-11-02-q-09-q-16-q-18-q-21-…](../owner-briefs/OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization.md)
- [OB-2026-11-03-one-important-roadmap-clarification-…](../owner-briefs/OB-2026-11-03-one-important-roadmap-clarification-before-proceeding-our-de.md)
- `CLAUDE.md` "Current state"; Roadmap M4–M9 status lines
