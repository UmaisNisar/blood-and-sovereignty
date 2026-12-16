<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-08-m14-addendum-3-world-awareness-ability-refinement-journal-na. Received: 2026-11-08T18:40:29.700Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M14 Addendum 3 — World Awareness, Ability Refinement, Journal, Narrative Clarity and UI

I've completed another evaluation of the current M14 build. These are additional owner requirements to incorporate into the ongoing M14 redesign.

Do not create another milestone or restart completed work. Integrate these changes into the existing M14 implementation.

## 1. Map — Show the player's current location

The Gravenholm map must clearly indicate where Adrian currently is.

- Add a distinctive player-location marker.
- Show his current district and, where known, his specific location.
- Make the marker visually distinct from mission, discovered-location and territory markers.
- Update it correctly when Adrian moves between areas.
- Make it easy to distinguish the player's current position from the selected map location.
- Ensure the map opens centred or positioned appropriately so the player can find themselves easily.

Do not expose undiscovered locations or intelligence.

## 2. Reduce the ability roster to three

Remove the following abilities from the playable ability system:

- I — Blood Bolt.
- O — Predatory Grasp.

Remove their ability-bar slots, controls, onboarding, descriptions and associated unnecessary UI.

For the current M14 playable slice, Adrian should have exactly three active supernatural abilities:

| Control | Ability | Purpose |
|---|---|---|
| Shift | Blood Veil | Supernatural evasive movement |
| Q | Enhanced Senses | Unlimited supernatural perception |
| F | Blood Feeding | Health and Blood recovery |

Keep the abilities free of Blood costs as previously specified.

- Blood Veil uses a short cooldown.
- Enhanced Senses has no duration limit, no cooldown and no Blood drain.
- Blood Feeding is activated with one button press, not a hold interaction.

Do not leave obsolete I/O ability references in controls, tutorials or UI.

### Make the three abilities genuinely enjoyable

I don't want three ordinary abilities that merely work. They should feel like defining features of playing Adrian.

**Blood Veil**
- Elegant transformation into flowing crimson-black mist.
- Smooth directional movement and reformation.
- Strong visual and audio feedback.
- Responsive activation.
- Useful defensive timing and meaningful cooldown.
- Polished animation rather than a renamed dash.

**Enhanced Senses**
- Distinctive activation effect and atmospheric presentation.
- Clearly reveals supernatural information and relevant environmental clues.
- Subtle but satisfying visual treatment.
- Can remain active indefinitely.
- Must not obscure the normal game view with excessive effects.

**Blood Feeding**
- A powerful, recognizably vampiric animation.
- One button press initiates the action.
- Slightly longer than the previous overly brief version, but not tedious.
- A satisfying bite, blood effect, sound and recovery feedback.
- Adrian should feel vulnerable while feeding.
- Return control cleanly after the animation.

The abilities should have distinct identities, not just different icons on a hotbar.

Preserve the established vampire rules, feeding consequences and consent mechanics.

## 3. Journal — Make it look like an actual notebook

The Journal currently feels like a generic interface with tabs.

Redesign it to resemble Adrian's personal investigative notebook, appropriate to an 1890s investigative journalist.

Visual direction:
- Aged paper and subtle paper texture.
- Handwritten or typewritten accents used sparingly.
- Ink annotations, underlines and restrained markings.
- Page-like layouts and clear visual hierarchy.
- Subtle page transitions where appropriate.
- Distinct layouts for each section.

It should feel like an actual object belonging to Adrian, not another generic menu.

### Fix the Read interaction

The current Read behaviour in the journal is confusing.

Redesign how documents and notes are opened, read, stored and revisited.

- Reading an object should open its actual content in a readable document presentation.
- Previously read documents must remain accessible.
- New and previously read entries should be visually distinguishable.
- Do not show a meaningless Read prompt when no new action exists.
- The player must be able to reopen and reread documents from the Journal.
- Preserve discovered information across saves.

Keep the interface intuitive. Do not create unnecessary nested menus.

## 4. Operation board — Major visual redesign

The operation board currently presents text in a way that makes everything look selectable.

I cannot easily distinguish:
- Section headings.
- Explanatory information.
- Selectable approaches.
- Available actions.
- Unavailable actions.
- Selected options.
- Confirmation controls.

Redesign it with a strong visual hierarchy.

Use clearly identifiable selectable cards, buttons or other appropriate visual elements. Ordinary explanatory text must not look interactive.

Show:
- What operation is being planned.
- Why Adrian is undertaking it.
- Available approaches.
- Relevant intelligence.
- Important risks and constraints that Adrian knows.
- What the planning decision actually changes.

Make selected and unavailable choices immediately recognizable.

The board should feel like a physical planning surface in Adrian's HQ, not a wall of indistinguishable text.

## 5. Establish the reason for the Sable warehouse operation

I still don't understand why the player is undertaking the warehouse operation when starting the mission.

There needs to be a meaningful pre-operation narrative interaction.

Before the player plans the operation, establish:
- Who provided the information.
- Why the warehouse matters.
- What is believed to be happening there.
- Why Adrian wants to intervene.
- What he hopes to gain.
- What remains uncertain.

Use a conversation, letter, evidence or combination of these.

The player should understand the situation and Adrian's motivation before choosing an approach.

Do not simply add another large explanatory text panel. Deliver the information naturally through the story.

This principle should also inform future main-story mission design.

## 6. Enemy awareness — Make the world feel alive

Enemies currently do not react meaningfully when they discover another enemy has been incapacitated.

Improve enemy perception and coordination.

Examples:
- A guard notices a missing patrol partner.
- A guard discovers an unconscious or dead colleague.
- An enemy investigates suspicious sounds.
- Enemies become more cautious when something is wrong.
- Guards communicate or raise an alarm when appropriate.
- Their patrol patterns and alert states respond to discoveries.

Use distinct states such as unaware, suspicious, investigating and alerted.

Do not make every enemy omniscient. They must react to things they could reasonably perceive.

Preserve stealth balance and provide readable visual and audio feedback.

This should make the world feel inhabited and responsive rather than like isolated enemies waiting for the player.

## 7. Objective presentation — Remove persistent objective text

I previously requested this, and it remains important.

Remove the persistent objective display from the gameplay screen.

Instead:
- When an objective changes, briefly show a tasteful notification.
- Let it fade away naturally.
- Do not keep repeating instructions.
- The full objective list should be accessible through the Journal.
- Optional objectives should be distinguishable from primary objectives.
- Mission progression should be discoverable through the world, characters and evidence.

Find the middle ground between no guidance and excessive handholding.

## 8. Notes and notifications — Keep important information accessible

The note or notification currently disappears too quickly.

Important information should not vanish before the player has a reasonable opportunity to read it.

- Allow enough time to read notifications.
- Use sensible duration based on text length.
- Avoid stacking multiple messages over gameplay.
- Important discoveries should remain accessible in the Journal.
- Notifications should not interrupt combat or important dialogue.
- Allow the player to dismiss non-critical notifications where appropriate.

The Journal should be the reliable record, not temporary notification panels.

## 9. Dialogue choices and major consequences

This is one of the most important narrative issues.

In my conversation with the clerk, I told him that I didn't care what happened to him. He abruptly left.

The problem is that I did not understand that this dialogue choice would have such a significant consequence.

Similarly, during the conversation with the Factor, I couldn't understand what each response would actually mean.

I want meaningful, sometimes morally difficult choices, but players must understand the nature and approximate weight of what they are choosing.

### Introduce a subtle consequence-preview approach

Before a major or irreversible decision, provide sufficient contextual information for the player to understand its implications.

For example, instead of immediately letting the clerk leave after a dismissive statement:

- The clerk reacts to Adrian's words.
- There is a short follow-up exchange or clarification.
- Adrian makes it clear whether he is dismissing the clerk permanently or merely expressing frustration.
- The player gets a meaningful opportunity to clarify their intention before the consequential action happens.

This should be integrated naturally into dialogue.

Do not solve it with generic confirmation popups.

### Dialogue choice writing

Rewrite ambiguous choices so that they communicate Adrian's intent.

For example, instead of vague options such as:
- "Do what you want."
- "I don't care."
- "We'll see."

Use dialogue that makes the intention clearer without revealing the entire consequence.

The player should be able to distinguish between:
- Dismissal.
- Agreement.
- Refusal.
- Threat.
- Negotiation.
- Commitment.
- Indifference.

### Consequence communication principles

- Small consequences do not need warnings.
- Significant consequences should receive natural contextual foreshadowing.
- Irreversible decisions should receive a meaningful opportunity to clarify intent.
- Do not reveal hidden future outcomes or spoil narrative surprises.
- Do not turn every dialogue option into a mechanical explanation.
- Preserve ambiguity where it is intentionally part of the story.

The goal is informed roleplaying, not predictable outcomes.

Review the Factor conversation and the clerk interaction specifically. Also audit other major dialogue choices in the slice.

Preserve the established story canon and relationship rules.

## 10. Dawn report and end-of-night presentation

The end-of-night window still presents too much text without sufficient distinction.

Redesign it into a readable, atmospheric report that feels like Adrian reviewing the night's events.

Create a hierarchy between:
- Night summary.
- Important events.
- Operation outcome.
- Attribution and consequences.
- Family developments.
- Reputation rumours.
- Recruit developments.
- Next steps.

Use appropriate typography, spacing, restrained visual accents and meaningful grouping.

Important developments should stand out. Supporting details should be secondary.

Avoid showing everything as one continuous block of equally weighted text.

The report should feel like a meaningful narrative moment, not a debug report.

## 11. General implementation requirements

Apply these changes as part of M14.

- Reuse existing architecture wherever possible.
- Avoid creating duplicate journal, notification, dialogue or interaction systems.
- Preserve all established canon and gameplay rules.
- Maintain the $0 budget.
- Continue using the approved pixel-map art pipeline.
- New creative assets remain `candidate` pending my review.
- Use the established efficient multi-agent workflow. Do not repeat the previous excessive agent spawning and context duplication.
- Keep file ownership clear.
- QA owns executable tests and real-game verification.
- Independent review focuses on correctness, architecture, regressions and edge cases.
- Update documentation and the Roadmap.

Continue to respect save-data protection:
- Never access my real saves or settings.
- Use isolated review and test profiles.
- Automated QA must run hidden and silent.
- Never launch the production export.
- Do not commit anything.

## 12. M14 acceptance

The next owner-review build should demonstrate:

1. My current location is clearly visible on the map.
2. Only Shift, Q and F remain as active supernatural abilities.
3. All three abilities feel polished, responsive and satisfying.
4. The Journal feels like Adrian's personal notebook.
5. Reading and revisiting documents is intuitive.
6. The operation board clearly distinguishes information from choices.
7. The player understands why the warehouse operation matters before starting it.
8. Enemies respond believably to missing or incapacitated colleagues.
9. Objectives no longer occupy permanent HUD space.
10. Important notes remain readable and accessible.
11. Major dialogue choices communicate their intent and consequences fairly.
12. The dawn report feels like a polished narrative interface.

Do not begin Act I.

I want the next build to feel substantially closer to a finished game experience. I will evaluate it personally before approving further story production.
