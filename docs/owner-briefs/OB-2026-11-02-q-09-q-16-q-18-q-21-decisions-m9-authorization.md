<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-q-09-q-16-q-18-q-21-decisions-m9-authorization. Received: 2026-11-02T19:34:37.897Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# Q-09, Q-16, Q-18, Q-21 Decisions — M9 Authorization

The owner has made the following decisions. These are now established design decisions, not proposals awaiting confirmation.

## 1. Q-09 — Vampire rules

Approve Option B.

Adopt these four rules as canon:

1. **Sunlight:** Lethal over minutes, not seconds. Vampires sleep through the day.
2. **Feeding:** Vampires require human blood. Animal blood can sustain them but leaves them weak.
3. **Turning:** A candidate is drained close to death and given vampire blood. Turning is not guaranteed to succeed.
4. **Transition:** Newly turned vampires need several nights to stabilise.

The remaining three rules stay proposed, not canon:
- Death methods.
- Ageing.
- Folklore.

### Failed turning

The owner explicitly selects outcome (b):

- The candidate survives as a human.
- The turning fails permanently for that individual.
- They cannot be turned again.
- Failed turning does not cause death.
- Do not invent additional consequences or symptoms without an authored design requirement.

Keep informed consent mandatory. Candidates must understand the risks before agreeing. Intimidation, deception or generic dialogue consequences cannot establish consent.

## 2. Q-18 — Calendar

Approve the proposal: **no calendar**.

- Retain the existing night progression and dawn cycle.
- Do not introduce dates, weekdays, months or calendar simulation.
- Do not build calendar UI or calendar-dependent systems.

## 3. Q-21 — Fail-forward

Approve the proposal: **yes**.

- Main-story failures should generally produce authored consequences and new situations rather than dead ends.
- Do not make every operation automatically succeed.
- Failure may cost resources, opportunities, trust, information or strategic advantage where authored.
- Preserve meaningful consequences and player agency.
- Do not introduce a generic morality score or hidden random failure system.

## 4. Q-16 — Recruit deaths

Approve the proposed restriction:

- Recruits may die only in explicitly story-flagged missions and the finale.
- Do not allow ordinary gameplay, failed turning or routine system simulation to kill recruits.
- Failed turning follows the Q-09 outcome: the candidate survives as a human and cannot be turned again.

## 5. Documentation and consistency

Update all authoritative project documents and decision references:
- GDD.
- TDD and decision log.
- Narrative Bible.
- Roadmap.
- CLAUDE.md.
- Recruitment and turning documentation.
- Relevant quest, dialogue and consequence templates.

Mark the four questions as resolved and owner-approved.

Check for contradictions across existing documentation. Do not silently rewrite unrelated canon.

Preserve the distinction between:
- Established canon.
- Approved mechanical rules.
- Proposed rules that remain unresolved.

Do not accidentally promote the proposed death, ageing or folklore rules to canon.

## 6. M9 authorization

Q-09, Q-18 and Q-21 no longer block M9. Q-16 is also resolved for M10 planning.

Proceed with M9 after updating the documentation.

First inspect the actual Roadmap to establish the precise M9 scope and acceptance criteria. Do not assume the milestone title or expand its scope based on this prompt.

Follow the established multi-agent workflow:
- Coordinator owns architecture, contracts and integration.
- Multiple implementation agents work in parallel with clear file ownership.
- Independent QA and code review.
- Documentation agent updates project records.
- Mutation testing only after implementation settles, in isolated copies.
- Coordinator performs final integrated validation.
- One consolidated handoff.

Preserve the existing systems and decisions from M1–M8.

Use the newly approved vampire rules wherever M9 requires them. Do not implement M10 prematurely.

No paid dependencies or spending. Escalate consequential decisions outside the approved scope, major architecture changes or irreversible actions.

The owner will not manually playtest intermediate milestones. Visual review, controller testing and gameplay-feel assessment remain deferred until the complete game is built.

Do not commit anything without separate authorization.

Do not start M10.

## 7. Final handoff

Return one consolidated M9 report with:
- Confirmation of all four decisions and documentation updates.
- Completed M9 deliverables.
- Agent contributions.
- Architecture and technical decisions.
- Automated tests and real-game QA.
- Mutation testing and independent review.
- Save/load and migration results, if applicable.
- Validator and release-ledger results.
- Known limitations and deferred work.
- Confirmation that M9 acceptance criteria are met.
- Recommendation on whether M9 is ready to close.
