# ADR-0004: The family simulation stays lightweight

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0004 |
| Date | 2026-11-01 |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Family simulation (`Factions`), operations, dawn report, recruitment and loyalty |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner directed that Adrian uses both political manipulation and aggressive operations (GDD §12). That needs a
simulation of the four families, which could grow into a grand-strategy system the game's identity rules out
(GDD §1A: not primarily a strategy or management game).

## Decision
The owner's scope constraint (with the Q-41 to Q-48 decisions):

> "The family simulation should represent: four families; their important leaders and lieutenants; their
> relationships; a controlled collection of authored political events. Do not simulate every vampire or human in
> Gravenholm. Keep the simulation deterministic where practical, testable and lightweight."

As carried into the rules (GDD §12.8; CLAUDE.md): only the four families, their heads and key figures, their
relations and authored events; world changes only at dawn and through mission outcomes
([ADR-0014](ADR-0014-politics-at-dawn-deterministic.md)); conditions and effects from closed lists
([ADR-0015](ADR-0015-closed-political-vocabulary.md)); new operations reuse the five mission templates.

## Rationale
Recorded only as the owner's words above. TDD §13 (2026-11-01) adds "Owner direction: lightweight, no real-time or
grand-strategy simulation".

## Alternatives considered
Not recorded.

## Consequences and trade-offs
- M11 built authored events plus pure rules, resolved at dawn, with no seed (TDD §10.1; M11 plan F1–F10).
- Q-55 applies the same limit to NPCs: attitudes for named, important NPCs only, no population simulation.
- A new mechanic, condition type or effect type needs the owner's approval first.
- Depth comes from authored content, so political variety costs writing time rather than code.

## Evidence
- [OB-2026-11-01-we-have-reviewed-the-outstanding-creative-questions-q-41-thr](../owner-briefs/OB-2026-11-01-we-have-reviewed-the-outstanding-creative-questions-q-41-thr.md) ("Scope constraint")
- [OB-2026-11-03-authorization-m11-vampire-family-simulation](../owner-briefs/OB-2026-11-03-authorization-m11-vampire-family-simulation.md) ("Do not expand M11 into a grand-strategy or management simulation")
- [GDD §12.8](../GAME_DESIGN_DOCUMENT.md#12-manipulation-and-the-family-simulation); TDD §10.1; TDD §13 (2026-11-01, "Family simulation as authored events …")
- `.claude/plans/m11-family-simulation.md`
