<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-immediate-testing-efficiency-directive-effective-now. Received: 2026-11-02T21:54:37.202Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

## Immediate testing-efficiency directive — effective now

The owner has explicitly decided that the current testing process is taking too long and consuming excessive tokens.

This instruction applies immediately to M9's remaining verification and permanently from M10 onward.

### M9 — Stop excessive mutation testing

The current M9 mutation-testing agent must not spend hours pursuing exhaustive mutation coverage.

- Check its current progress.
- Preserve the results already obtained.
- If meaningful high-risk coverage has been demonstrated, stop the remaining exhaustive mutation work.
- Do not launch additional mutation agents.
- Do not repeat mutations that existing tests already cover.
- Record any untested areas honestly.
- Do not weaken or remove existing tests.

M9 already has 1,208 passing tests, real-game QA, restart tests, a clean validator and independent code review. We do not need hundreds of additional deliberate breakages to establish confidence.

### M10 onward — New testing strategy

Adopt risk-based verification as the default.

**During implementation:**
- Run focused tests for changed components.
- Run relevant integration tests.
- Use static checks and validators.
- Avoid repeatedly running the complete historical suite after minor changes.

**At milestone completion:**
- Run the full automated regression suite once.
- Run the project validator and release-ledger checks.
- Run focused real-game scenarios covering every new milestone acceptance criterion.
- Perform independent code review.
- Run selective mutation tests against critical new logic only.

**Mutation testing priorities:**
Prioritize:
- Save integrity and migration.
- Player-state transitions.
- Recruitment consent and turning.
- Quest progression and consequential branching.
- Resource accounting.
- Security-sensitive validation.
- Other genuinely high-risk new mechanics.

Do not exhaustively mutate:
- UI presentation.
- Static content.
- Trivial getters and setters.
- Straightforward code already covered by meaningful unit and integration tests.
- Unchanged systems from previously accepted milestones.

Use a small, representative set of mutations to verify important failure modes. Stop when the relevant confidence has been established.

### Agent and token efficiency

- Keep multiple agents for substantial parallel implementation.
- Avoid unnecessary agents and duplicated responsibilities.
- One QA agent should own test execution and evidence.
- The reviewer should focus on meaningful code and architectural risks, not repeat QA.
- Do not let agents independently rerun identical suites without a reason.
- Prefer concise reports over lengthy test-by-test narratives.
- Reuse established fixtures and test harnesses.

### Reporting requirement

For each milestone, report:
1. Full test-suite result.
2. Focused integration and real-game QA results.
3. Mutation-testing scope and why those areas were selected.
4. Any intentionally untested areas.
5. Independent review findings.
6. Whether any quality risk remains.

Do not optimize for mutation counts, test counts, agent counts or token consumption metrics.

**The objective is to build the complete game efficiently. Testing must provide meaningful confidence, not become a second development project.**

This policy overrides previous instructions that could be interpreted as requiring exhaustive mutation testing for every milestone.
