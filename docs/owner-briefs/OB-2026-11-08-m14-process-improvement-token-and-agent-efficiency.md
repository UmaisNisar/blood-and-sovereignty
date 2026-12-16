<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency. Received: 2026-11-08T09:02:24.401Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M14 Process Improvement — Token and Agent Efficiency

I've reviewed the agent map and am concerned about excessive token consumption.

The screenshot shows 45 agents, with individual agents reporting hundreds of thousands of tokens. Some agents appear to have overlapping responsibilities.

I want you to address this immediately and apply the following rules to all future work on Blood & Sovereignty.

## 1. Reduce unnecessary agent spawning

- Do not spawn agents simply because parallel execution is available.
- Use parallel agents only when tasks are genuinely independent and have clear ownership.
- Prefer a small number of focused implementation agents.
- Avoid spawning multiple agents to investigate, implement or review essentially the same feature.
- Do not recursively delegate work unless there is a compelling technical reason.
- The coordinator should handle integration rather than delegating every small decision.

For a typical milestone, aim for approximately 5–8 active agents, including the coordinator, QA, documentation and independent reviewer where appropriate.

This is a guideline, not a hard limit. Larger work may justify more agents, but every additional agent must have a clear reason.

## 2. Reduce context duplication

Agents should not independently read the entire project documentation and entire codebase.

Instead:
- Give each agent a concise task-specific brief.
- Provide only the relevant architecture, canon and implementation documentation.
- Identify the specific files and systems they own.
- Share concise findings and interfaces between agents.
- Reuse existing documentation and previous accepted decisions.
- Avoid repeatedly rediscovering established project facts.

The coordinator should provide a concise shared project context rather than making every agent independently reconstruct it.

## 3. Control token consumption

Before spawning an agent, consider whether the task genuinely requires a separate context.

Avoid:
- Repeated full-project audits.
- Repeated reading of large documentation files.
- Duplicated codebase exploration.
- Excessively long progress reports.
- Repeating the same findings in multiple agent handoffs.
- Generating enormous test logs when a concise summary and failure details are sufficient.
- Re-running unchanged test suites unnecessarily.

Agents should report:
1. What they changed.
2. Important implementation decisions.
3. Tests performed and results.
4. Remaining problems.
5. Files modified.

Keep reports concise and actionable.

## 4. Make QA more efficient without reducing confidence

Preserve our established testing policy.

- Focused tests during development.
- Integration tests for affected systems.
- Real-game QA for critical gameplay.
- Selective mutation testing for critical logic.
- One full regression at milestone completion.
- Reuse accepted evidence for unchanged systems.
- Do not duplicate test suites or independently repeat identical QA scenarios.

Do not reduce test coverage, weaken acceptance criteria or conceal failures to save tokens.

## 5. Independent review

The independent reviewer should receive:
- The requirements.
- Relevant architectural context.
- The implementation summary.
- The changed files.
- Relevant test results.

They should investigate correctness, architectural problems, security, regressions and missed edge cases.

They do not need to reconstruct the entire project from scratch or repeat every test already performed.

## 6. Visibility and accountability

At milestone completion, include a short resource-efficiency summary:

- Total agents spawned.
- Peak concurrent agents.
- Approximate total token usage, if available.
- Tasks delegated in parallel.
- Any duplicated or unnecessary work identified.
- Whether the token usage was justified by the complexity.

Do not invent token measurements if the tooling does not expose reliable figures.

If an agent's token usage becomes disproportionately high, investigate why rather than allowing it to continue indefinitely.

## 7. Most important principle

**Optimize for finished game quality per unit of effort, not the number of agents, tests, reports or tokens consumed.**

I still expect professional architecture, thorough testing, independent review and complete implementation.

I simply do not want 45 agents and millions of tokens being spent on work that could be accomplished by a smaller, better-coordinated team.

Apply this policy immediately to the remaining M14 work. Do not restart completed work or make unnecessary changes just to comply with it.
