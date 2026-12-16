# ADR-0010: Informed consent only through RecruitmentFlow

Authority: decision record. Status: current. Last reviewed: 2026-11-11.

| Field | Value |
|---|---|
| Id | ADR-0010 |
| Date | 2026-11-01 (the rule: Q-10, Q-53); 2026-11-02 (the mechanism: M10 plan E5) |
| Status | Accepted |
| Provenance | Owner instructed (the rule); Claude decided (delegated) (the mechanism, including "consent must be current") |
| Supersedes | – |
| Superseded by | – |
| Affected systems | Recruitment and loyalty, turning, dialogue, consequences, HQ roster |
| Related requirements | see [REQUIREMENTS.md](../project/REQUIREMENTS.md) |

## Context
Q-10 (owner): turning requires informed consent; Adrian can never turn anyone against their will. Q-53 (owner):
"Informed consent must be recorded exclusively through the recruitment flow after explicit consent. It cannot be
inferred from dialogue approaches or generic consequence bundles. Intimidation and deception cannot establish
consent." Q-09 adds that candidates must understand the risks.

## Decision
- Disclosure, the ask and the turning happen in one flow, `RecruitmentFlow` (`systems/roster/recruitment_flow.gd`).
- The Roster accepts a `ConsentRecord` only from the flow that issued it, after that disclosure, once.
- **Consent must be current:** a later declined ask withdraws earlier consent, and a turning uses up the agreement.
- No story effect, bridge method, dialogue or consequence reaches consent; a guard test and the dialogue lint enforce
  it.
- The owner's M10 closure fix: when an authored failure condition is already met, the disclosure states that known
  outcome rather than "isn't certain".

## Rationale
"The Q-10 fixed point: a consent given once, long ago, must not turn someone who would now say no" (TDD §13, M10 E5).

## Alternatives considered
Not recorded.

## Consequences and trade-offs
- No generic consent effect exists (Q-53 excludes it), so every turning scene goes through the flow.
- Writers cannot shortcut consent in dialogue; the lint rejects it.

## Evidence
- Q-10, Q-53 in [GDD §17](../GAME_DESIGN_DOCUMENT.md#resolved-questions); NB F-41
- [OB-2026-11-02-chatgpt-has-completed-the-dialogue-documentation-pre-commit-](../owner-briefs/OB-2026-11-02-chatgpt-has-completed-the-dialogue-documentation-pre-commit-.md)
- [OB-2026-11-03-m10-handoff-reviewed-…](../owner-briefs/OB-2026-11-03-m10-handoff-reviewed-i-approve-m10-for-closure-subject-to-tw.md) (fix 1)
- TDD §13 (2026-11-02, "M10 E5"); `.claude/plans/m10-recruitment-and-loyalty.md`; `tests/m10/vocab_consent_guard_test.gd`
