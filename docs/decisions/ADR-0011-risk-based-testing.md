# ADR-0011: Risk-based testing

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0011 |
| Date | 2026-11-02 ("effective now" for M9's remaining verification; "permanently from M10 onward") |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | "previous instructions that could be interpreted as requiring exhaustive mutation testing for every milestone" (the owner's words) |
| Superseded by | – (reaffirmed by [ADR-0019](ADR-0019-agent-efficiency-policy.md)) |
| Affected systems | Test architecture; every milestone's verification |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
M9's verification included long mutation-testing runs. The owner judged that testing was "taking too long and
consuming excessive tokens".

## Decision
- **During implementation:** focused tests for changed components, relevant integration tests, static checks and
  validators; no repeated full historical suite after minor changes.
- **At milestone completion:** one full automated regression; the validator and release-ledger checks; focused
  real-game scenarios for every new acceptance criterion; independent review; **selective mutation tests on critical
  new logic only** (save integrity and migration, player-state transitions, consent and turning, quest progression,
  resource accounting, security-sensitive validation).
- Not exhaustively mutated: UI presentation, static content, trivial accessors, code already covered, unchanged
  systems.
- One QA agent owns test execution and evidence; the reviewer doesn't repeat QA.
- Reporting per milestone: full-suite result; focused and real-game QA; mutation scope and why; intentionally untested
  areas; review findings; remaining quality risk.

## Rationale
"Testing must provide meaningful confidence, not become a second development project." "Do not optimize for
mutation counts, test counts, agent counts or token consumption metrics."

## Alternatives considered
Not recorded (the previous practice was broad mutation testing).

## Consequences and trade-offs
- M9's save and money paths were left partly unmutated (22 mutants not run), recorded as an accepted risk.
- Tests are never weakened and acceptance criteria are never lowered to save time.
- Deliberate breakage happens only in isolated copies (M6 plan §4, the parallel-work rules; date not stated).
- The full policy text for agents: [TESTING_POLICY.md](../governance/TESTING_POLICY.md).

## Evidence
- [OB-2026-11-02-immediate-testing-efficiency-directive-effective-now](../owner-briefs/OB-2026-11-02-immediate-testing-efficiency-directive-effective-now.md)
- [OB-2026-11-02-q-60-owner-decision-recruit-betrayal](../owner-briefs/OB-2026-11-02-q-60-owner-decision-recruit-betrayal.md) (restated for M10)
- `CLAUDE.md` "Testing policy (owner, 2026-11-02; from M10 on)"; Roadmap M9
