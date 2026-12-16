# ADR-0003: Collaboration and autonomy workflow

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0003 |
| Date | 2026-11-01 (items 1–6); item 7 received 2026-11-02 03:28 UTC, dated 2026-11-01 in CLAUDE.md |
| Status | Accepted |
| Provenance | Owner instructed |
| Supersedes | – |
| Superseded by | – |
| Affected systems | All work; agent workflow; documentation |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner reviews work through ChatGPT. Frequent small handoffs slowed development.

## Decision
The owner's default workflow "for the entire project":
1. **Batch related work** within the approved milestone before a handoff.
2. **Make routine decisions independently** when they stay within the approved architecture and design, don't
   contradict established decisions, don't materially change scope, and are reversible without significant cost.
   Document them.
3. **Escalate only** changes to established design or canon, architecture with significant long-term consequences,
   spending or external dependencies, a meaningful risk of losing work, visual assets needing approval, and
   ambiguities the documentation can't resolve.
4. **One consolidated handoff** per review.
5. **Preserve checkpoints:** never pass an explicit approval gate; **no commit unless explicitly authorized**.
6. Concise communication.
7. **Progress over approval cycles:** complete whole milestones without intermediate reviews; keep gates for major
   creative decisions, irreversible changes, spending and scope changes.

## Rationale
"The goal is to maximize uninterrupted development while preserving quality and human control over consequential
decisions." "The default objective is uninterrupted development, not repeated consultation."

## Alternatives considered
Not recorded (the previous practice was a review after each step).

## Consequences and trade-offs
- "Claude decided (delegated)" provenance in this register rests on item 2; such decisions are recorded in the plan
  and the TDD or GDD log, and the owner sees them in the handoff.
- The gates and the no-commit rule bind every agent. The KB framework's owner approval matrix
  ([GOVERNANCE.md](../governance/GOVERNANCE.md), [ADR-0022](ADR-0022-knowledge-base-and-governance.md)) restates the
  escalation list as categories.
- Related process decisions: [ADR-0011](ADR-0011-risk-based-testing.md), [ADR-0019](ADR-0019-agent-efficiency-policy.md).

## Evidence
- [OB-2026-11-01-i-want-to-reduce-the-frequency-of-handoffs-…](../owner-briefs/OB-2026-11-01-i-want-to-reduce-the-frequency-of-handoffs-between-claude-co.md)
- [OB-2026-11-02-effective-immediately-prioritize-development-progress-…](../owner-briefs/OB-2026-11-02-effective-immediately-prioritize-development-progress-over-r.md)
- `CLAUDE.md` "Collaboration workflow (owner, 2026-11-01)"
