# ADR-0014: Political change only at dawn, with no randomness

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0014 |
| Date | 2026-11-02 (the M11 authorization, received 2026-11-03 03:18 UTC; the principle was proposed on 2026-11-01); 2026-11-03 (the tie-break) |
| Status | Accepted |
| Provenance | Owner instructed (consequences queued and applied at dawn, a deterministic simulation: the M11 authorization; no hidden random failure or random betrayal: Q-21, Q-60); Owner approved (the fixed tie-break, 2026-11-03) |
| Supersedes | The seeded tie-break of GDD §12.4.5 and §10.1 and the planned `rng_seed` |
| Superseded by | – |
| Affected systems | Family simulation (`Factions`), operations, dawn report (`DawnProcessor`), recruitment (betrayal), dialogue and consequences |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The family simulation must stay lightweight and testable ([ADR-0004](ADR-0004-lightweight-family-simulation.md)).
Q-21 forbids a hidden random failure system; Q-60 forbids random betrayal.

## Decision
- **Political state changes only at dawn.** A consequence's `political_effects` and `harm` are queued by `GameState`
  and applied by the dawn processing (`systems/operations/dawn_processor.gd`, `Factions`). No dialogue or quest code
  applies them directly (the debug menu and tests may).
- **No randomness** in politics, operations or dialogue: the same state, content and input give the same dawn.
- **The family turn's tie-break** is priority, then least recently fired, then id. The owner: "Fixed deterministic
  ordering (priority, least recently fired, then ID). No seeded random tie-break."

## Rationale
"Q-21 and the owner's rule of no hidden probability: the same state gives the same dawn, and nothing can be rerolled"
(TDD §13, M11 F6).

## Alternatives considered
A seeded random tie-break saved with the game (the earlier GDD and TDD proposal).

## Consequences and trade-offs
- Results are reproducible in tests and can't be save-scummed.
- Variety must be authored; nothing surprises the designer.
- Effects of a night are visible only at dawn, which shapes pacing and the dawn report.

## Evidence
- [OB-2026-11-03-authorization-m11-vampire-family-simulation](../owner-briefs/OB-2026-11-03-authorization-m11-vampire-family-simulation.md) ("Ensure political consequences are queued and applied at dawn"; "a lightweight, deterministic political simulation")
- [OB-2026-11-03-m11-consolidated-owner-decisions](../owner-briefs/OB-2026-11-03-m11-consolidated-owner-decisions.md) §2 item 1
- [OB-2026-11-01-we-have-reviewed-…-q-41-thr](../owner-briefs/OB-2026-11-01-we-have-reviewed-the-outstanding-creative-questions-q-41-thr.md) ("deterministic where practical")
- Q-21, Q-60 in [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); GDD §12.4.5; TDD §8.4.3, §10.1; TDD §13 rows "M11 F4, F5", "M11 F6", 2026-11-01 "Family simulation …"
