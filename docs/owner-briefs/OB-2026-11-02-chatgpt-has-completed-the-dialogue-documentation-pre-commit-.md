<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-chatgpt-has-completed-the-dialogue-documentation-pre-commit-. Received: 2026-11-02T03:27:57.850Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

ChatGPT has completed the dialogue documentation pre-commit review.

Record the following decisions.

### Q-53: Approved with modifications
Approved:
- Named NPC attitude conditions and effects.
- Recruit state and loyalty-band conditions.
- Quest status, approach and outcome conditions.
- Recorded choice-tag conditions and effects.
- Family intelligence-tier conditions.
- Story flags.
- Quest progress effects.
- Recruit state changes, subject to existing recruitment rules.

Deferred:
- Inventory/item conditions and item effects until Q-20 is resolved.
- Seraphina relationship conditions until her M10 state design.

Excluded:
- Money effects for now.
- Generic informed-consent effects.

Informed consent must be recorded exclusively through the recruitment flow after explicit consent. It cannot be inferred from dialogue approaches or generic consequence bundles. Intimidation and deception cannot establish consent.

Political effects continue to apply through the existing dawn-processing system.

### Q-58: Resolved
Clarify Civilian Harm and Seraphina's hard line:

- Threatening an innocent without using them as leverage and without causing harm creates relationship strain, but is not automatically Civilian Harm.
- Threatening an innocent's family to coerce or manipulate someone constitutes deliberate use of innocents as leverage. This counts as Civilian Harm even without physical injury.
- Actual harm to innocents is assessed separately according to severity and intent.
- Deliberately using innocents as leverage or deliberately targeting them crosses Seraphina's established hard line.

Update GDD §12.7 and related documentation consistently.

### Main-story operations
Required operations that advance the central conflict, essential recruitment or main narrative count as main-story content.

Optional operations providing additional rewards, discoveries or optional character content remain side content.

Players should have meaningful choices about which required operation to pursue and how to approach it. Do not require every available operation to be completed.

Keep the existing optional-operation budget.

### Exploration milestone
Do not create a separate exploration milestone.

M4 remains the world foundation milestone, including movement, camera, locations, scene transitions, doors, interactables and controller input.

Gravenholm's explorable content will be developed through the main-story milestones.

### Final documentation and commit

1. Update the decision register, GDD, TDD, roadmap and templates as necessary.
2. Resolve Q-53 and Q-58 with the approved wording.
3. Check all cross-references and existing canon.
4. Ensure no new condition or effect types were introduced beyond the approved list.
5. Ensure the optional-content and main-story distinction is consistent throughout.
6. Verify that M4 and the established roadmap sequence remain intact.
7. Run documentation consistency checks and relevant project validators.
8. Review the complete staged diff.

**Commit authorization:** Once these exact decisions are incorporated and the checks pass, you are authorized to commit the dialogue and branching documentation as a separate commit from M3.

Do not include M3 changes in this commit. Do not start M4 or implement the dialogue system yet.

After committing, report the commit hash, changed files and validation results. Stop there.
