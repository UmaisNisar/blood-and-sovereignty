<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-03-final-m11-api-approval-and-closure-authorization. Received: 2026-11-03T14:02:31.120Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# Final M11 API approval and closure authorization

I've reviewed the complete condition/effect proposal.

I approve the API with the following decisions.

### 1. Dialogue condition
- Approve `INTEL_TIER_IN`.

### 2. Political effects
- Approve all 14 proposed political effects.
- This includes effects not yet used by M11 content, where they support already-established future mechanics.
- Do not add additional effect types.

### 3. Political conditions
Approve the following 11:
- `ATTRIBUTE_AT_LEAST`
- `RELATION_IN`
- `STANDING_IN`
- `REPUTATION_LEVEL_IN`
- `HARM_BAND_IN`
- `CRISIS_ACTIVE`
- `FIGURE_STATE_IN`
- `FIGURE_REPLACEMENT_IN`
- `HEAD_STATE_IN`
- `NOTORIETY_AT_LEAST`
- `UNSOLVED_ATTACK_ON`

Remove:
- `ATTRIBUTE_AT_MOST`: redundant with negated `ATTRIBUTE_AT_LEAST`.
- `NIGHT_AT_LEAST`: unused and replaceable with authored story flags.

Keep `HEAD_STATE_IN` separately from `CRISIS_ACTIVE`. Leadership state and political crisis state are distinct concepts, even when their conditions overlap during succession.

### 4. Q-61
Confirm the approved implementation:
- Detection formula: victim Intelligence + exposure >= 6.
- Exposure range: 0–5.
- Threshold: 6.
- Preserve the corrected demo values and boundary tests.

### 5. Finalize M11

You are authorized to:
- Remove the two rejected condition types cleanly.
- Update affected content, tests and documentation.
- Update TDD §5.1 and the decision log to record these owner decisions.
- Record all approved effects and conditions.
- Run focused tests for the removals and affected content.
- Run the complete M11 test suite and validator.
- Confirm the balance results remain valid.
- Formally mark M11 complete and accepted in the Roadmap and M11 plan.

Do not perform broad refactoring or introduce additional features.

Preserve all existing test evidence and user saves. Never access or modify the user's real save directory.

Do not commit anything. Do not start M12.

Provide one concise final M11 closure handoff, including test results, documentation updates, and confirmation that M12 remains unstarted.

The next authorized milestone after M11 is M12 — Audio & Sound Design Foundation, following the revised owner-approved roadmap.
