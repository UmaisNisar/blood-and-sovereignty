# Authority, precedence and status

Authority: which document is the source of truth for what, how conflicts between documents are resolved, and the
status and provenance words every record uses.
Status: current. Last reviewed: 2026-11-11.
Sources: the owner's KB brief and maintenance addendum
([OB-2026-11-11 KB brief](../owner-briefs/OB-2026-11-11-blood-sovereignty-project-knowledge-base-and-governance-fram.md),
[OB-2026-11-11 maintenance addendum](../owner-briefs/OB-2026-11-11-mandatory-addendum-continuous-knowledge-base-and-governance-.md)).

## 1. Who decides

The owner is the final authority on creative direction and major project decisions. Claude implements, tests,
integrates and documents, and decides routine matters within the authority delegated in
[GOVERNANCE.md](GOVERNANCE.md). A document never grants itself authority the owner hasn't given.

## 2. The hierarchy

Higher wins over lower. Within a level, the more specific statement wins over the general one.

| Level | What | Where it lives | What it is the truth for |
|---|---|---|---|
| 1 | **Owner decisions and instructions** | [owner briefs](../owner-briefs/README.md) (verbatim); decided Q-xx in [GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions); decisions with provenance *Owner instructed* or *Owner approved* in the [decision register](../decisions/README.md) | Anything they cover |
| 2 | **Established canon** | `[ESTABLISHED]` statements and the facts list in the [Narrative Bible §10](../NARRATIVE_BIBLE.md); `[ESTABLISHED]` statements in the GDD | The story, world and fixed rules |
| 3 | **Current approved design** | The current sections of the [GDD](../GAME_DESIGN_DOCUMENT.md) (game design) and the [Art Bible](../ART_BIBLE.md) (art, UI and audio direction) | How the game should behave and look |
| 4 | **Current architecture** | The current sections of the [TDD](../TECHNICAL_DESIGN_DOCUMENT.md) | How the game is built |
| 5 | **Implemented behaviour** | The code, content and passing tests | What exists today |
| 6 | **Milestone plans** | `.claude/plans/*.md` and the [milestone register](../project/MILESTONES.md) | Scope, acceptance criteria and delegated decisions for that milestone |
| 7 | **Proposals** | `[PROPOSED]` statements, open Q-xx, decisions with status *Proposed* | Nothing yet: ideas waiting for the owner |
| 8 | **History** | Decision and change logs, superseded text, closed plans, accepted handoffs | What was true or decided before |

The indexes are [docs/README.md](../README.md), the [system sheets](../systems/README.md), and the
[milestone](../project/MILESTONES.md), [requirements](../project/REQUIREMENTS.md) and
[issues](../project/ISSUES.md) registers. They **summarise and route** and never outrank levels 1–4: when an index
disagrees with its source, the source wins and the index is corrected.

CLAUDE.md is the operating entry point. Its rules are the owner's standing instructions (level 1), restated briefly
with links. It is not a design or architecture authority.

## 3. Resolving a conflict

1. **Find the levels.** The higher level wins. Record the conflict as an issue ([ISSUES.md](../project/ISSUES.md))
   so the lower document gets fixed; don't leave two current statements that disagree.
2. **Implementation versus documents.**
   - **Code vs levels 3–4:** if the code differs from the current design or architecture and the difference was a
     recorded decision, the document is stale; update it and note the decision.
   - **Code vs levels 1–2:** if the code contradicts canon or an owner decision, it is a **bug or an owner decision,
     never a canon change**. Report it and don't "fix" the canon to match the code.
   - **No recorded decision:** it's an issue; find out which side is intended before changing either.
3. **Newer versus older owner instructions.** A later owner instruction supersedes an earlier one where it says so
   or plainly covers the same point. For example, the M14 addendum 3 amends Q-19 (noises and bodies) and Q-20 (document
   items). The older record stays, marked superseded or amended, with a link to the newer one. Where it isn't plain
   whether the newer instruction meant to override, ask the owner.
4. **Implementation documents never overwrite canon.** A plan, an as-built note or a system sheet may not change an
   `[ESTABLISHED]` statement. Only the owner promotes or changes canon.
5. **No silent reconciliation.** When two canon or design statements disagree and the evidence doesn't settle it, list
   it as "needs owner decision" in the issue register, quoting both sides. Don't pick one.
6. **Proposals stay proposals.** An old `[PROPOSED]` design is never treated as approved because it was built, has
   been around a long time, or appears in a plan. Building a proposal to evaluate it is allowed; its status stays
   *Proposed* until the owner decides.

## 4. Status and provenance words

Use exactly these. The validator ([COMMANDS.md](COMMANDS.md), `tools/docs/check_kb.py`) checks the register tables.

| Thing | Values |
|---|---|
| Document header | `Authority:` what it is the source of truth for · `Status:` current / historical / proposal / reference · `Last reviewed:` date |
| Canon and design tags (in the GDD, NB, AB) | `[ESTABLISHED]` · `[PROPOSED]` · `[OPEN Q-xx]` · `[SUPERSEDED by …]` |
| Decision status | Proposed · Accepted · Rejected · Superseded · Deferred. An open Q-xx is "Open"; a qualifier in brackets is allowed, for example "Open (partly decided)", "Superseded (moot)" or "Accepted (amended)" |
| Decision provenance | Owner instructed · Owner approved · Claude proposed · Claude decided (delegated) |
| Implementation status | Not started · Planned · Implemented · Verified · Owner accepted |
| Milestone status | Planned · In progress · Implemented · Verified · Handed off · Owner accepted · Closed |
| Issue status | Open · In progress · Fixed (awaiting verification) · Verified · Accepted limitation · Deferred · Rejected |
| Asset status | `candidate` · `release-approved` · placeholder (as in the ledgers) |

**Provenance is never upgraded.** A record moves from *Claude proposed* to *Owner approved* only on an owner
statement, and the record links it (an owner brief or a dated note of the owner's reply). Missing dates, approvals or
rationale are written as "not stated" or "not recorded", never guessed.

**Implemented is not verified, and verified is not accepted.**
- **Implemented:** the code exists.
- **Verified:** the relevant checks passed, and the evidence is cited.
- **Owner accepted:** the owner said so.

Accepting on automated evidence (owner, M4 onwards) is still an owner acceptance; the record says so.

## 5. Superseded text

Old text is never deleted. Mark it where it stands:

> **Superseded (YYYY-MM-DD, by <decision id or owner brief>):** <what replaced it>. Current: <link>.

or, inline, `[SUPERSEDED by Q-xx / ADR-NNNN / OB-…]` or `[SUPERSEDED YYYY-MM-DD: …]` (both forms are in use and
both are valid; each must name what replaced the text). Decision logs and change logs are append-only and stay in the
order they were written. The registers provide the sorted, current view.

## 6. Ids

| Id | Meaning | Where it is defined |
|---|---|---|
| Q-01 … Q-62 (and later) | Open or decided questions | [GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions); never renumbered |
| ADR-NNNN | Significant decisions without a Q-id | [docs/decisions/](../decisions/README.md) |
| REQ-<AREA>-NN | Traced requirements | [REQUIREMENTS.md](../project/REQUIREMENTS.md) |
| ISS-NNN | Issues, limitations, open decisions | [ISSUES.md](../project/ISSUES.md) |
| OB-YYYY-MM-DD-<slug> | Owner briefs, verbatim | [docs/owner-briefs/](../owner-briefs/README.md) |
| Plan-local (D1, G6, H7, R3 …) | Items inside one plan | That plan. Always cite them qualified, for example "M14 plan §4D H7" or "GDD R-3", because the letters repeat across plans |
