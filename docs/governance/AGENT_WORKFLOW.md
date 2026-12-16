# Agent workflow

Authority: how Claude Code and its subagents organise milestone work (roles, briefs, file ownership, efficiency, data
safety).
Status: current. Last reviewed: 2026-11-11.
Sources:
- the owner's efficiency policy ([OB-2026-11-08-m14-process-improvement](../owner-briefs/OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency.md));
- the testing policy ([TESTING_POLICY.md](TESTING_POLICY.md));
- the [KB brief](../owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md) §6;
- practice recorded in the M6–M14 plans (shared-context blocks, ownership tables).

Related: [GOVERNANCE.md](GOVERNANCE.md) (who decides), [AUTHORITY.md](AUTHORITY.md).

## 1. Roles

| Role | Owns | Never |
|---|---|---|
| **Coordinator (the lead, the main session)** | Milestone execution; the plan; task allocation and file ownership; the shared contracts and context; integration; conflict resolution; small decisions and fixes (about 50 lines or fewer is cheaper done than delegated); final validation; the export; the consolidated handoff; the decision and governance records | Handing off integration or the final report; letting two agents own one file |
| **Implementation agents** | Only their assigned files and work; focused tests for what they change; their part of the documentation (the docs that describe their system) | Editing files they don't own without asking the coordinator; reading whole design documents or the whole codebase; writing that the owner approved anything |
| **QA agent** (one per milestone) | Executing the suites; real-game scenarios through `tools/qa/hidden_run.py`; exported-build smoke tests; triage (stale test vs product bug); selective mutation in an isolated copy; evidence | Product fixes beyond small, clearly-owned ones (it reports them); touching personal saves or settings; launching the production export |
| **Documentation agent** (when the work warrants one) | Keeping the affected docs, registers and decision records in step with the implementation, without duplicating information | Changing canon; upgrading provenance |
| **Independent reviewer** | Read-only review of correctness, architecture, security, data integrity and regressions, from the requirements, the changed files and the test results; findings ranked S1–S4, each verified against the code | Re-running QA's suites; repeating a whole-project audit |

In practice each implementer documents its own system in the same task (GOVERNANCE §3), and the coordinator does the
cross-cutting records. A separate documentation agent is used only for documentation-heavy work, like the 2026-11-11
knowledge-base initiative.

## 2. The brief (what every delegation carries)

1. **The goal,** the owner's points it serves (cite the owner brief or plan ids), and the acceptance it must meet.
2. **What to read:** the plan section by number, the named doc sections, and the shared contracts. Never "read the
   GDD".
3. **Ownership:** the files and folders it may write, and the shared files it may append to (re-read just before
   each edit).
4. **Interfaces and contracts** fixed by the coordinator: names, signals, flags, ids.
5. **Commands:** Godot, tests, validator, import. Refer to [COMMANDS.md](COMMANDS.md); machine paths come from
   `CLAUDE.local.md`.
6. **Data safety (always, verbatim in spirit):**
   - never access `%APPDATA%\Godot\app_userdata\Blood & Sovereignty` or
     `%APPDATA%\BloodAndSovereignty_OwnerReview`, not even to list them;
   - every real-game run goes through `tools/qa/hidden_run.py` (hidden, silent, sandbox APPDATA);
   - tests use `user://test_saves/` and `user://test_settings/`;
   - never launch the production export;
   - no `git add` or commits;
   - delete only what you created, or archive first.
7. **A size budget and a stop rule:** "expected about N lines; if it passes M, stop and report".
8. **The decision rule:** "If you hit a decision that changes canon, scope or design, list the options and stop that
   part."
9. **The report format,** five parts:
   - what changed;
   - key decisions;
   - tests and results (counts, and details only for failures);
   - remaining problems;
   - files.

   No logs. "Report only what you did and saw; you never hear from the owner, so never write that they approved
   anything."

## 3. Ownership and shared files

- **Ownership is decided before spawning** and written into the plan as a table. Two agents never own the same file.
- **Shared files are append-only or coordinated,** and re-read just before each small edit: `project.godot`,
  `player.tscn` and `player.gd`, `main.tscn`, `event_bus.gd`, `AudioIds` and the audio builder, and the asset ledgers.
- **Generated scenes are never edited by hand.** Edit the builder, then re-run it. Its owner is whoever owns the
  builder's part.
- **Cross-owner findings go through the coordinator:** an agent that finds a problem in another agent's file reports
  it, or writes it to an intake file the coordinator merges.

## 4. Parallel work and messages

- Parallel agents only where the work is genuinely independent. Prefer 3–5 implementers with clear ownership.
- Resume an agent that already holds the context (`SendMessage`) rather than spawning a fresh one for follow-up work
  in its area.
- Relay findings between agents as short messages with the exact names and ids. Never ask agents to rediscover them.
- When code changes under a running QA pass, tell QA which areas changed, so it re-checks before calling a failure
  a bug.
- Before exporting a build, pause QA's runs of the exe and check that no `BloodAndSovereignty_OwnerReview` process is
  running.

## 5. Efficiency (owner policy, 2026-11-08)

- **Team size:** about 5–8 active agents a milestone, counting the coordinator, QA, documentation and the reviewer,
  adjusted to the real complexity. Every extra agent needs a clear reason.
- **No recursive delegation** without justification.
- **No repeated full-project exploration:** audits are written once, to files, and later agents read those.
- **Concise briefs** and five-part reports; no log dumps.
- **Testing:** don't re-run unchanged suites. Large test logs stay in `reports/`, summarised by counts.
- **Watch for runaway context:** investigate an agent whose context grows disproportionately (for example past about
  400k tokens) and wrap it up.
- **Don't optimise for agent count, token count or test count.** Optimise for finished game quality per unit of
  effort.
- **Every milestone handoff ends with a short resource-efficiency summary:**
  - agents spawned and resumed;
  - peak concurrency;
  - the work done in parallel;
  - any duplicated work;
  - whether the cost was justified.

  **Never invent token figures.**

## 6. Milestone flow (summary)

1. Read the owner's brief; archive it in [docs/owner-briefs/](../owner-briefs/README.md).
2. Plan: write the plan file with the requirements, decisions, ownership and contracts. Get approval where a gate
   requires it ([GOVERNANCE.md](GOVERNANCE.md)).
3. Build: implementers in parallel; the coordinator integrates and fixes small things.
4. Verify per [TESTING_POLICY.md](TESTING_POLICY.md): focused tests, then QA's real-game scenarios, then the
   independent review, then fixes, then one full regression, then the validator and the ledgers.
5. Update the documentation: same-task updates, then milestone consolidation (GOVERNANCE §3.7).
6. Export the owner-review build (sandbox verify) and write the consolidated handoff, which includes the KB and
   efficiency summaries.
7. Stop. No commit and no next milestone until the owner says so.

## 7. Change log

| Date | Change | Provenance |
|---|---|---|
| 2026-11-11 | First written: consolidates the efficiency policy (2026-11-08), the M14 shared-context practice and the KB brief §6 | Owner instructed (KB brief); text by Claude |
