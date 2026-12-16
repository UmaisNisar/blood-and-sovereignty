# ADR-0016: Every game run headless, or hidden and silent

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0016 |
| Date | 2026-11-07 (the owner's M14 brief, received 2026-11-08 01:58 UTC; the tool is dated 2026-11-07 in TDD §13) |
| Status | Accepted |
| Provenance | Owner instructed (the rule: "Data safety is mandatory"); Claude decided (delegated) (the tool, `tools/qa/hidden_run.py`) |
| Supersedes | The earlier route of QA'ing the export "from a renamed copy" (CLAUDE.md; M13 plan H8), for launching the production export |
| Superseded by | – |
| Affected systems | QA tooling, test architecture, export, every agent brief |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
The owner began evaluating the game hands-on on the same machine where agents run QA. Test windows and sounds on the
owner's desktop, and runs that touch the real user folder, would interfere with that and risk the owner's data
([ADR-0012](ADR-0012-personal-saves-protection.md)).

## Decision
The owner's M14 brief:
> "Data safety is mandatory: Never access my real save directory or settings. Use the isolated owner-review profile and
> isolated test directories. Automated QA must run hidden and silent. Do not bring test windows onto my desktop or play
> audio without authorization. Do not launch the production export during testing. No commits without explicit
> authorization."

Implementation: every non-headless run goes through `tools/qa/hidden_run.py`: a hidden desktop, Dummy audio, posted
input, `PrintWindow` captures, a kill-on-close job, a sandbox `APPDATA` for every run, and refusals (for example of the
production export). The owner repeated the rule in the ability addendum and addenda 2–4.

## Rationale
Recorded only as the owner's words above.

## Alternatives considered
Running QA from a renamed project copy (the M13 route), which still opened visible windows. Why it was replaced beyond
the owner's rule: not recorded.

## Consequences and trade-offs
- Commands that open a visible window (the editor, a plain scene run, the M4 playthrough) are not used for QA; the
  commands reference marks them (issue register).
- Visual checks rely on captures, not on watching the game.
- The production executable is never launched by agents.

## Evidence
- [OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md) ("Data safety is mandatory")
- [OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set](../owner-briefs/OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set.md) §10
- TDD §13 (2026-11-07, "`tools/qa/hidden_run.py`"); `.claude/plans/m14-ux-redesign.md` (top, "owner, mandatory"); [COMMANDS.md](../governance/COMMANDS.md)
