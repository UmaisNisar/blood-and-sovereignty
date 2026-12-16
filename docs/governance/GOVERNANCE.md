# Governance

Authority: who may decide what, how changes are made and recorded, and the permanent rule that documentation is part
of every task.
Status: current. Last reviewed: 2026-11-11.
Sources:
- the owner's collaboration workflow (2026-11-01; CLAUDE.md) and "Development progress over approval cycles"
  (2026-11-01);
- the [KB brief](../owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md) §4–§5
  and §7;
- the [maintenance addendum](../owner-briefs/OB-2026-11-11-mandatory-addendum-continuous-knowledge-base-and-governance-.md).

Related: [AUTHORITY.md](AUTHORITY.md) (precedence, status words), [AGENT_WORKFLOW.md](AGENT_WORKFLOW.md) (how agents
work), [TESTING_POLICY.md](TESTING_POLICY.md).

## 1. Decision categories (the owner approval matrix)

The owner reviews work through ChatGPT. Handoffs between the two stay few and complete. Claude works autonomously
inside the approved vision, architecture, canon and constraints, and keeps the approval gates below.

### Category 1: owner approval required (stop and ask; keep working on what doesn't depend on it)

| Area | Examples |
|---|---|
| Canon | Any change to `[ESTABLISHED]` story, world or character facts; character deaths, identities and relationships; major narrative outcomes; promoting `[PROPOSED]` to `[ESTABLISHED]` |
| Fundamental rules | The vampire rules (Q-09), consent and turning, Seraphina's rules, betrayal (Q-60), Civilian Harm, the fixed points in NB §10 |
| Identity and scope | Genre or identity changes (GDD §1A); major scope changes; adding or removing a milestone; starting the next milestone (for example Act I, M15) |
| Money and dependencies | Any spending, paid tool or service; changing the $0 budget (Q-22); a new external dependency or addon |
| Risky operations | Irreversible or risky data operations; anything touching the owner's personal saves or settings; commits, pushes, history rewrites |
| Architecture | Major architecture changes with significant long-term consequences (new autoload, save-format overhaul, new engine version); new political effect, condition or mechanic types (M11 API rule) |
| Approved work | Changing an owner-approved creative decision; release-approving an asset (`candidate` to `release-approved`); AI-generated audio |
| Reserved governance | Changing the owner's reserved authority, approval requirements, data protections or fundamental constraints (this matrix included) |

### Category 2: Claude decides and reports (no approval loop)

Within approved architecture and design, cheap to reverse, not contradicting a decision:
- routine bug fixes;
- internal implementation details;
- small performance improvements;
- code organisation that keeps the architecture;
- test improvements;
- UI implementation details within the approved visual direction;
- animation refinements within the art standards;
- documentation improvements;
- non-canonical content adjustments (tagged `[PROPOSED]` when new);
- operational procedures (§4).

Record each meaningful one with provenance *Claude decided (delegated)* in the plan or the decision register, and
report it in the next handoff.

### Category 3: proposal required (consequential, not covered by an existing rule)

Write a short proposal in the plan or the handoff:
- the issue;
- a recommended solution;
- the alternatives and trade-offs;
- the affected systems and milestones.

If it touches canon, scope or other Category 1 matters, wait for the owner. Otherwise, proceed when it's reversible and
say so. Batch proposals into the consolidated handoff; never send them one at a time.

### Handoffs and checkpoints
- **Batch work.** Finish the logically related work in the approved milestone before a handoff.
- **Never pass an explicit approval gate silently.** Never commit without explicit authorisation.
- **One consolidated handoff per review.** It covers:
  - what was done, and the important decisions;
  - the files changed;
  - test and validation results;
  - screenshots or comparison sheets where relevant;
  - outstanding issues;
  - every decision that needs the owner, together;
  - (from 2026-11-11) a **Knowledge Base and Governance update** summary (§3.6);
  - (from 2026-11-08) a **resource-efficiency** summary ([AGENT_WORKFLOW.md](AGENT_WORKFLOW.md) §5).

## 2. Change management

For any meaningful change to an established system:

1. **Identify** the requirement or problem and its source: an owner brief, an issue or a requirement id.
2. **Find what it touches:** the systems, their [system sheets](../systems/README.md), the authoritative sections and
   the requirements.
3. **Check existing decisions** in the [decision register](../decisions/README.md) and GDD §17. Does it contradict
   one?
4. **Assess** the dependencies and regression risk: search every user of a script, signal, id or scene before
   changing or removing it.
5. **Decide the category (§1).** Category 1 waits for the owner; Category 3 needs a proposal.
6. **Implement.**
7. **Test** per [TESTING_POLICY.md](TESTING_POLICY.md).
8. **Update the documentation** affected (§3), in the same task.
9. **Update the decision record** when a significant decision was made or changed.
10. **Report the final state** with accurate statuses: implemented, verified, or waiting for the owner.

Nothing is documented as complete before it is implemented and verified. When a requirement changes, the authoritative
document is updated and the old text is marked superseded ([AUTHORITY.md](AUTHORITY.md) §5). Never keep two competing
current versions of one design.

## 3. Continuous knowledge-base maintenance (permanent rule, owner, 2026-11-11)

Documentation is part of the definition of done. This applies to every session, task, bug fix, design or
architectural change, test activity and owner decision, without the owner having to remind anyone.

### 3.1 Same-task updates
Whenever work does any of the following, assess the knowledge base and update what it affects **in the same task**,
not at the end of the milestone:
- implements or modifies a feature, or changes a system;
- fixes a bug;
- makes an architectural decision, or changes an API or dependency;
- changes gameplay;
- adds or changes narrative, art or audio;
- finds a limitation or debt;
- runs meaningful QA or regression testing;
- completes or closes a milestone;
- receives owner feedback.

### 3.2 Post-task documentation impact review
Before declaring a meaningful task complete, check whether it needs updates to:
- the knowledge base (system sheets, registers);
- the GDD, TDD, Narrative Bible or Art Bible (audio direction included);
- the decision register;
- requirements traceability;
- the milestone register and Roadmap;
- known issues;
- test and verification records;
- the asset ledgers;
- CLAUDE.md, where a permanent operating rule changed.

Update only what the work affects; no edits for show.

### 3.3 Provenance
Keep these distinct: owner instructed, owner approved, Claude proposed, Claude decided (delegated), implemented,
verified, owner accepted. Never upgrade a proposal without explicit approval. When an owner decision supersedes an
earlier one:
- keep the original;
- mark it superseded;
- link the new one;
- say what changed and why.

Never renumber ids. Archive every new owner brief verbatim in [docs/owner-briefs/](../owner-briefs/README.md) when it
arrives.

### 3.4 Docs match the implementation
For every meaningful implementation change, update:
- the design or technical doc;
- requirements traceability;
- the tests and evidence;
- known issues, if limitations remain;
- the milestone register, if the status changed;
- the decision records, if a significant decision changed.

A feature isn't "implemented" because a plan exists, and isn't "verified" until its verification passed.

### 3.5 History is append-only where it matters
- **Current-state documents** hold present truth: the GDD, TDD, NB and AB current sections, the system sheets and the
  registers.
- **Decision records** hold decision history.
- **Milestone records and plans** hold implementation and acceptance history.
- **Change logs** hold meaningful changes.

Never overwrite a past handoff, an accepted test result or a past decision to make things look current. Avoid
duplicate documents describing the same current state.

### 3.6 End-of-task check
Before reporting a task complete, confirm all of these:
- the relevant docs were reviewed;
- the required updates were made;
- no contradictory current-state statements were introduced;
- provenance is preserved;
- implementation and verification statuses are accurate;
- links and references are valid (run `tools/docs/check_kb.py`; see [COMMANDS.md](COMMANDS.md)).

If nothing needed updating, say why in one line. Never claim an update that wasn't made.

### 3.7 Milestone consolidation
At the end of each milestone:
- reconcile the current-state docs with what was built;
- update the [milestone register](../project/MILESTONES.md) and its evidence;
- close verified issues and carry forward the open ones;
- record new and superseded decisions;
- review the knowledge base for contradictions and stale text (run the validator);
- update [ONBOARDING.md](../ONBOARDING.md) if architecture or workflow changed materially.

The handoff includes a short **Knowledge Base and Governance update** summary.

## 4. Governance evolves

When work exposes any of the following, assess whether governance should improve:
- an unclear responsibility;
- a recurring coordination problem;
- an approval ambiguity;
- a testing gap;
- a documentation conflict;
- repeated waste of agent or token effort;
- a missing safety rule;
- an ineffective workflow.

Claude may improve operational procedures within the owner's authority and budget (Category 2). Changes to reserved
authority, approval requirements, data protections or fundamental constraints need the owner (Category 1). Record
each meaningful change in the log below, with its rationale and effective date.

## 5. Governance change log (append-only)

| Date | Change | Provenance | Rationale |
|---|---|---|---|
| 2026-11-01 | Collaboration workflow: batch work, routine decisions, escalation list, one consolidated handoff, checkpoints | Owner instructed (CLAUDE.md) | Few, complete handoffs between Claude Code and ChatGPT |
| 2026-11-01 | Development progress over approval cycles | Owner instructed | Fewer approval loops |
| 2026-11-02 | Personal saves are never accessed; isolated test saves | Owner instructed ([OB](../owner-briefs/README.md), M9 acceptance) | An autosave was overwritten during M9 |
| 2026-11-02 | Risk-based testing from M10 | Owner instructed | M9 testing was too slow |
| 2026-11-08 | Agent and token efficiency: about 5–8 agents a milestone, concise briefs, 5-part reports, an efficiency summary in handoffs | Owner instructed ([OB-2026-11-08-m14-process-improvement](../owner-briefs/OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency.md)) | Disproportionate token use |
| 2026-11-08 | Automated QA runs hidden and silent through `tools/qa/hidden_run.py`; never launch the production export | Owner instructed (M14 briefs) | QA windows and sound disturbed the owner |
| 2026-11-11 | Knowledge base and governance framework: this document, [AUTHORITY.md](AUTHORITY.md), [AGENT_WORKFLOW.md](AGENT_WORKFLOW.md), the registers and the decision register | Owner instructed (KB brief) | Reliable institutional memory without conversation history |
| 2026-11-11 | Continuous knowledge-base maintenance (§3) is permanent and part of the definition of done | Owner instructed (maintenance addendum) | Documentation matures with the game |
| 2026-11-11 | Owner briefs archived verbatim in `docs/owner-briefs/` and cited by id | Claude decided (delegated) | The audit found acceptance criteria that could not be traced to their source |
| 2026-11-11 | Every headless Godot run uses a sandbox `APPDATA` (`R:\repos\bas-review-sandbox\appdata_tests`), so no test data lands in the game's normal user folder ([TESTING_POLICY.md](TESTING_POLICY.md) §4; ISS-121) | Owner instructed (fun brief §9) | Test saves and application data must be isolated outside the normal game data folder |
