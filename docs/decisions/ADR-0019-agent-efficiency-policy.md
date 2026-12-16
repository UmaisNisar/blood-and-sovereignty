# ADR-0019: Agent and token efficiency

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0019 |
| Date | 2026-11-08 |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Agent workflow; QA; reporting |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner saw an agent map with 45 agents, some reporting hundreds of thousands of tokens, with overlapping
responsibilities.

## Decision
The owner's rules "to all future work on Blood & Sovereignty":
1. **Spawn fewer agents:** only for genuinely independent work with clear ownership; no recursive delegation without
   a compelling reason; the coordinator handles integration. "For a typical milestone, aim for approximately 5–8
   active agents, including the coordinator, QA, documentation and independent reviewer where appropriate." A
   guideline, not a hard limit; every extra agent needs a clear reason.
2. **Less context duplication:** concise task-specific briefs with only the relevant documents and owned files;
   share findings and interfaces; don't rediscover established facts.
3. **Control tokens:** no repeated full audits, repeated reading of large documents, duplicated exploration,
   long reports or unchanged suites re-run.
4. **Agent reports in five parts:** what changed; important decisions; tests and results; remaining problems; files
   modified.
5. **QA:** keep the testing policy ([ADR-0011](ADR-0011-risk-based-testing.md)); reuse accepted evidence; don't
   duplicate suites.
6. **The reviewer** gets requirements, context, the summary, changed files and results, and doesn't rebuild the
   project from scratch.
7. **At milestone completion,** a short resource-efficiency summary (agents spawned, peak concurrency, tokens if
   reliably available, parallel tasks, waste found, whether usage was justified). "Do not invent token measurements."

"Optimize for finished game quality per unit of effort, not the number of agents, tests, reports or tokens consumed."

## Rationale
Recorded only as the owner's words above.

## Alternatives considered
Not recorded.

## Consequences and trade-offs
- Fewer agents means more integration work for the coordinator.
- "Do not reduce test coverage, weaken acceptance criteria or conceal failures to save tokens."
- The policy's full text was not in the repository until the owner-brief archive (2026-11-11); before that, only the
  M14 plan referred to it. Every brief carries it now ([AGENT_WORKFLOW.md](../governance/AGENT_WORKFLOW.md)).

## Evidence
- [OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency](../owner-briefs/OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency.md)
- `.claude/plans/m14-ux-redesign.md` (§4B, §5 references)
