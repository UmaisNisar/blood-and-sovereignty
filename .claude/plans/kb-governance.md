# Knowledge base and governance framework (owner, 2026-11-11)

Status: in progress. This plan is the coordinator's design. The audits are `kb-audit-a.md` (design documents) and
`kb-audit-b.md` (technical and process documents); work from their findings, not by re-reading everything.

The owner's two briefs are archived verbatim in `docs/owner-briefs/`:
- "Project Knowledge Base and Governance Framework";
- "Mandatory Addendum: Continuous Knowledge Base and Governance Maintenance".

**Scope:** documentation and governance only. No game behaviour changes, no new milestone, no commits. Save-data
protections apply as always.

## 1. Design principles
1. **Keep the existing authorities.** Each domain keeps its existing document:
   - the Narrative Bible (NB) for canon;
   - the GDD for game design;
   - the Art Bible (AB) for art and audio direction;
   - the TDD for architecture;
   - the Roadmap for sequencing.

   No restructuring and no mass rewrites.
2. **Add a thin layer:** governance, registers and current-state system sheets that *route to* the authorities and
   summarise current truth. Never copy whole sections.
3. **Mark stale text where it sits; never delete it.** Use a `> **Superseded (YYYY-MM-DD, by <id or source>):** <what
   replaced it>. Current: <link>.` note, or an inline `[SUPERSEDED by …]` tag.
4. **Provenance is never upgraded.** Missing dates or approvals stay "not stated". Conflicts we can't settle go to
   the issue register as owner decisions.
5. **Ids are kept.** Q-01 to Q-62 stay as they are. New global ids:
   - `ADR-NNNN` (decisions);
   - `REQ-<AREA>-NN` (requirements);
   - `ISS-NNN` (issues);
   - `OB-YYYY-MM-DD-<slug>` (owner briefs).

   Plan-local ids (D1, G6, H7) stay local and are cited qualified, for example "M14 §4D H7".

## 2. Structure
```
docs/
  README.md                 knowledge-base index: what lives where; the authority summary (lead)
  ONBOARDING.md             a new developer's or agent's route through the project (lead)
  governance/
    AUTHORITY.md            source-of-truth hierarchy, precedence, status vocabulary, provenance labels (lead)
    GOVERNANCE.md           the owner approval matrix, change management, the continuous-maintenance policy, the
                            governance change log (lead)
    AGENT_WORKFLOW.md       roles, briefs, file ownership, efficiency, data safety every brief carries (lead)
    TESTING_POLICY.md       the five levels, ownership, isolation, exported-build checks, evidence reuse, the
                            regression definition, restart tests (D3)
    COMMANDS.md             the full command reference, moved out of CLAUDE.md (D3)
  decisions/
    README.md               the decision register: every Q-xx and ADR, with status, provenance, date, source,
                            superseded-by (D1)
    TEMPLATE.md             (D1)
    ADR-NNNN-<slug>.md      significant decisions reconstructed from evidence (D1)
  project/
    MILESTONES.md           the canonical milestone register (D4)
    REQUIREMENTS.md         lightweight traceability (D4)
    ISSUES.md               known issues, limitations, debt, candidate assets, open decisions (D4)
    GLOSSARY.md             (D4)
  systems/
    README.md               index and the sheet template (D2)
    <system>.md             one current-state sheet per system (D2 and D3)
  owner-briefs/             owner briefs archived verbatim, with provenance (lead)
tools/docs/check_kb.py      the knowledge-base validator: stdlib Python, reports only, never rewrites (D3)
```

## 3. Vocabularies (fixed by the lead; everyone uses exactly these)

| Thing | Values |
|---|---|
| Document header | `Authority:` (what it is the source of truth for) · `Status:` current / historical / proposal / reference · `Last reviewed:` date |
| Decision status | Proposed · Accepted · Rejected · Superseded · Deferred (an open Q-xx is Proposed or "Open"; Q-62 is Superseded or moot) |
| Decision provenance | Owner instructed · Owner approved · Claude proposed · Claude decided (delegated) |
| Implementation status | Not started · Planned · Implemented · Verified · Owner accepted |
| Milestone status | Planned · In progress · Implemented · Verified · Handed off · Owner accepted · Closed |
| Issue status | Open · In progress · Fixed (awaiting verification) · Verified · Accepted limitation · Deferred · Rejected |
| Asset status | as in the ledgers: `candidate` · `release-approved` · placeholder |

## 4. Precedence (summary; AUTHORITY.md is the full text)
1. The owner's explicit instructions and decisions: decided Q-xx, owner-instructed or owner-approved ADRs, archived
   owner briefs. Later explicit ones win only where they say so, or where they plainly cover the same point; such a
   conflict is recorded.
2. Canon: the NB's `[ESTABLISHED]` statements and its §10 facts. Design: the GDD's `[ESTABLISHED]` statements.
3. Current approved design: the current sections of the GDD and AB (not the history layers).
4. Architecture: the TDD, current sections.
5. Implemented behaviour: the code and passing tests are the truth about *what exists*. A document that disagrees is
   stale (an issue). Code that contradicts 1–2 is a bug or an owner decision, never a canon change.
6. Milestone plans: acceptance criteria and decisions within delegated authority. They bind within their scope.
7. Proposals (`[PROPOSED]`, open Q-xx).
8. History: logs, superseded text, old plans.

The system sheets and registers are *indexes* and never outrank 1–4. If one disagrees with its source, the source
wins and the sheet gets fixed.

## 5. Ownership (no overlaps; small team)

| Agent | Owns (writes) | Work |
|---|---|---|
| **Lead** | `docs/README.md`, `ONBOARDING.md`, `docs/governance/AUTHORITY.md`, `GOVERNANCE.md`, `AGENT_WORKFLOW.md`, `docs/owner-briefs/**`, `CLAUDE.md`, `.claude/agents/*.md` (rule notes only), this plan | The framework text, the CLAUDE.md slimming, integration |
| **D1, decisions and canon** | `docs/decisions/**`; edits to the GDD, NB and AB (superseded notes, §17/§18 reconciliation, status headers, stale-text markers) | The decision register and ADRs; reconciling Q-xx statuses; Q-19 and Q-20 amended by owner instruction (addendum 3); marking the design-side stale text from audit A §5–6 |
| **D2, systems (play)** | `docs/systems/README.md` and the play sheets | Sheets for movement, combat, stealth, Blood Veil, Enhanced Senses, feeding, Health, enemies and perception, NPCs and routines, dialogue and conversation state, quests and objectives, investigation and evidence, the journal and documents, pocket items, exploration and the town, the map. Verified against the code. Read-only on the GDD and TDD; stale text goes to D1 or D4 through the lead |
| **D3, systems (meta and tech) and tooling** | its sheets, `docs/governance/TESTING_POLICY.md`, `COMMANDS.md`, `tools/docs/check_kb.py` | Sheets for the HQ, recruitment and loyalty, the family simulation, operations, the night cycle and dawn report, save and load, audio, UI, input and controllers, content pipelines, art pipeline and licensing, export, test architecture, autoloads. Plus the testing policy, the commands reference and the validator |
| **D4, registers and technical reconciliation** | `docs/project/**`; edits to the TDD and ROADMAP (superseded notes, status reconciliation, register links) | The milestone register, traceability, issues (seeded from audit B §7, audit A §7 and the M14 open items), the glossary; marking the TDD and ROADMAP stale text from audit B §5 |
| **Reviewer** (resumed) | read-only | The final consistency review |

## 5A. Shared conventions for the agents
- **The system-sheet template** (D2 and D3 use exactly this; D2 also puts it in `docs/systems/README.md`):
  ```
  # <System>
  Authority: index and current-state summary. The sources below win on any disagreement. Status: current.
  Last reviewed: <date> (against the code).
  Sources: <links to the GDD, TDD, NB and AB sections, decision ids (Q-xx, ADR-NNNN)>
  ## Purpose
  ## Player-facing behaviour (as implemented now)
  ## Rules and constraints (each with its source link or decision id)
  ## Implementation (key scripts, scenes, autoloads, signals, data, content; paths only, no code dumps)
  ## Dependencies and interactions
  ## Status (implementation status from §3, the milestone, and whether verified, with the evidence)
  ## Known limitations (ISS ids, once D4 assigns them; until then, list them in your intake file)
  ## Tests (suites, with what they cover)
  ## Planned or proposed (clearly marked; never described as built)
  ## History (superseded designs, with links)
  ```
- **Intake files:** anything an agent finds that belongs in another owner's document goes into its own
  `.claude/plans/kb-intake-<agent>.md` (append-only, one line per item, with the location and the suggested
  register). This covers issues, stale text, decision gaps and conflicts. D4 merges every intake file into
  `ISSUES.md` at the end; the lead merges whatever arrives later.
- **Links** are relative Markdown links. Section anchors are fine. The validator checks them.
- **Style:** short, plain sentences; tables where they help; no padding. Never copy whole sections from an authority;
  summarise and link.

## 6. Known resolutions (lead, with evidence)
- **M13 acceptance:** the owner's KB brief (2026-11-11) says "M1–M13 are completed and accepted according to the
  existing roadmap". Record M13 as Owner accepted, provenance "owner statement 2026-11-11 (KB brief)", and mark the
  older "not accepted yet" lines superseded. Do the same for M11 and M12 rows that still say "not accepted"; their
  acceptances are dated in CLAUDE.md and the ROADMAP.
- **Q-19 (no noise system) and Q-20 (evidence and key items only):** amended by owner instruction, M14 addendum 3
  (2026-11-08; the guards' noises, bodies and investigating state; DOCUMENT items). Keep the original text and add the
  amendment.
- **The removed combat Blood meter, Bolt, Grasp, Frenzy, hold-to-feed, `Vitals` and save version 6:** owner
  instructed (M14 addendum 3 and the Blood decision, 2026-11-08). Mark them superseded where they appear.
- **M14:** In progress, not accepted. The handoff is pending; addendum 4 is in QA.
- **Not decidable from evidence:** the issue register's "needs owner decision" list.

## 7. Record
- 2026-11-11: audits A and B written; plan drafted; owner briefs archived (65, `docs/owner-briefs/`); agents D1–D4
  dispatched.
- 2026-11-11, lead: wrote the following:
  - `docs/README.md` and `docs/ONBOARDING.md`;
  - `docs/governance/AUTHORITY.md`, `GOVERNANCE.md` (with the continuous-maintenance rule §3 and the governance change
    log) and `AGENT_WORKFLOW.md`;
  - the `.claude/agents/*.md` rule notes (the decision register, data safety, docs as part of done).

- 2026-11-11, D1–D4 done:
  - **D1:** decision register; 62 Q-ids (43 Accepted, 16 Open, 2 partly decided, 1 moot); ADR-0001 to ADR-0023.
  - **D2 and D3:** 30 system sheets; TESTING_POLICY.md, COMMANDS.md and `tools/docs/check_kb.py`.
  - **D4:**
    - MILESTONES.md (M1–M18A);
    - REQUIREMENTS.md (93 requirements);
    - ISSUES.md (ISS-001 to ISS-126, with a "needs owner decision" list);
    - GLOSSARY.md;
    - the TDD and ROADMAP reconciled.
  - Every intake file is merged (the last at 10:15, merged 10:18). The M14 sheets read "Verified" after QA.
  - `check_kb`: 167 files, 0 findings.
- **Paused here at the owner's request** ("pause at 90% session usage"). Steps 1–2 of §8 are done.

## 8. Resume point (for a new session, if this one stops)
**Done:** steps 1 and 2 below (merging and the validator). **Next:** steps 3–5.
- **Still to do by the lead:**
  1. Merge the D1–D4 reports and any `kb-intake-*.md` items D4 didn't merge into `docs/project/ISSUES.md`.
  2. Run `py -I tools/docs/check_kb.py` (D3) and reconcile its findings deliberately; never auto-rewrite.
  3. Slim CLAUDE.md into an entry point (audit B §6.2):
     - keep the identity, the hard rules, the routing table, data safety, the budget and licensing, commits, the
       milestone rule and the permanent continuous-maintenance rule;
     - move the milestone history to `MILESTONES.md` and the commands to `COMMANDS.md`;
     - fix its stale lines (audit B §6.3);
     - add the authority hierarchy and the continuous-maintenance policy pointers.
  4. A reviewer pass on consistency (resume the M14 reviewer, read-only).
  5. The consolidated KB handoff (the owner's KB brief §13, twelve items).
- **M14 addendum 4, in parallel:**
  - QA is running the full regression, the H1–H7 scenarios and the exe smoke test.
  - Review findings S2 and both S4s are fixed.
  - After QA: fix product bugs, re-export the exe (`tools/build/export_owner_review.ps1 -VerifyIn <sandbox>`, then
    delete the sandbox), and write the M14 consolidated handoff.
  - The handoff includes the efficiency and KB summaries.
- **The owner's standing rules:** no commits; don't begin Act I; never access real saves or settings; hidden QA only.
