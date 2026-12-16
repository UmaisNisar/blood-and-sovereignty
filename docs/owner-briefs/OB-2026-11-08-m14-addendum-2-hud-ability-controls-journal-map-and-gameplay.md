<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-08-m14-addendum-2-hud-ability-controls-journal-map-and-gameplay. Received: 2026-11-08T09:01:34.838Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M14 Addendum 2 — HUD, Ability Controls, Journal, Map and Gameplay Polish

I've reviewed the latest build and attached screenshots. There are still significant usability and presentation problems.

I want these addressed as part of the current M14 redesign. Do not treat them as a new milestone.

The overall direction is:

**Minimal interface, maximum game visibility, clear visual hierarchy and responsive gameplay.**

## 1. Minimal HUD — Give the game view priority

The current interface takes up too much screen space.

Redesign the HUD so the actual game world occupies as much of the screen as possible.

Requirements:

- Health and Blood should be compact, unobtrusive indicators.
- Remove the large objective banner across the top.
- Keep the current objective accessible through a small, subtle objective tracker.
- Important objective changes may briefly appear as notifications, then disappear.
- Ability indicators should be compact and should not compete with the environment.
- Avoid permanently displaying large instructional panels.
- Avoid unnecessary borders, boxes and repeated information.
- Keep important information readable without overwhelming the player.

The objective should remain accessible during gameplay, but it should not dominate the screen.

The player should be looking at Gravenholm, not a collection of interface panels.

## 2. Ability resource and cooldown changes

This is an explicit change to the earlier ability design.

**Shift, Q and F must NOT consume Blood.**

- **Shift — Blood Veil:** No Blood cost. Use a short cooldown of a few seconds. It should remain responsive and useful in combat.
- **Q — Enhanced Senses:** No Blood cost, no duration limit and no resource drain. Adrian should be able to keep it active indefinitely. Do not introduce an arbitrary timer or force it to deactivate.
- **F — Blood Feeding:** No Blood cost. Feeding restores Health and Blood. Use appropriate animation and target restrictions rather than a Blood cost to prevent abuse.

Other abilities, including Blood Bolt, Blood Frenzy and Predatory Grasp, may retain their Blood costs where appropriate.

Make sure the ability bar accurately communicates cooldowns, availability, controls and resource costs. Do not show Blood costs for abilities that are free.

## 3. Clear visual hierarchy throughout the interface

Currently, different interface elements look almost identical.

Introduce a consistent visual design system with meaningful distinctions between:

- Primary actions.
- Secondary actions.
- Interactive objects.
- Important story information.
- Optional information.
- Warnings and enemy alerts.
- Completed objectives.
- Unavailable abilities.
- Selected and active journal tabs.

Use typography, spacing, contrast, restrained colour accents and iconography to establish hierarchy.

Do not solve this by adding more decorative borders or making everything colourful.

The visual language should feel premium, cohesive and appropriate for the gothic 1890s setting.

## 4. Feeding — Make it satisfying and concise

The current feeding experience is not satisfying and takes too long.

Redesign the animation and interaction.

Requirements:
- A decisive grab and feeding motion.
- Distinctive vampire bite animation.
- Brief crimson blood effect.
- Clear Health and Blood restoration feedback.
- A satisfying sound effect.
- Short overall duration.
- Responsive return to gameplay.

The animation should communicate power and predatory instinct without becoming excessively graphic.

Also, there are too few NPCs available to feed from.

Review the slice's NPC population and identify appropriate opportunities for feeding. Populate the world with believable human characters and suitable hostile enemies, rather than placing arbitrary targets solely for the mechanic.

Preserve all existing consent rules, Civilian Harm rules and narrative consequences. Do not make innocent civilians disposable health containers.

## 5. Redesign the Gravenholm map

I am still unhappy with the map.

The current map does not feel like a convincing, useful representation of a town.

Redesign it as a proper illustrated cartographic interface.

Requirements:
- Clearly defined districts and geographical boundaries.
- Readable streets, roads, waterways, docks and major landmarks.
- Distinct territorial ownership for Veyr, Draven, Morvane and Sable.
- Visually distinguish confirmed information, rumours and unknown areas.
- Show discovered buildings and important locations.
- Show active mission destinations without covering the underlying map.
- Allow selection of districts, territories and locations.
- Selecting a district should display meaningful contextual information.
- Family intelligence should be accessible without exposing hidden numerical attributes.
- Use a restrained, coherent colour palette.

The map must be useful for both navigation and political intelligence.

Avoid random icons scattered over an otherwise decorative image. Geography, roads, buildings and territorial divisions must make sense together.

## 6. Journal redesign

The current Journal interface has five tabs:

- Objectives
- Notes
- Pocket
- Abilities
- Map

They currently look too similar and don't feel like distinct information experiences.

Give each tab a layout suited to its purpose.

**Objectives**
- Clear active mission.
- Main objective and optional objectives.
- Current progress.
- Next actionable objective.
- Relevant contextual information.

**Notes**
- Previously discovered letters, documents and information.
- Ability to revisit and reread everything.
- Distinguish new and previously read entries.
- Organize information sensibly.

**Pocket**
- Simple list or grid of collected key items.
- Item name, icon and description.
- Why the item matters and its known purpose.
- No complicated inventory, crafting or equipment systems.

**Abilities**
- Distinct ability presentation.
- Description, controls, costs and cooldown information.
- Explain each ability's function clearly.
- Show which abilities are currently available.

**Map**
- Use the redesigned cartographic map.
- Allow meaningful interaction and selection.

Each tab should have its own information hierarchy and layout. Do not simply reuse the same two-column panel with different text.

Keep the interface readable and avoid excessive screen occupation.

## 7. Interaction prompts

There are still prompts that appear but do nothing when activated.

Audit every interaction in the slice.

- Only show a prompt when its action is genuinely available.
- Ensure the correct action executes when the assigned key is pressed.
- Remove stale prompts after an object becomes unavailable.
- Handle repeated interactions sensibly.
- Ensure doors, documents, pickups, NPCs, mechanisms and mission objects behave consistently.
- Make the interaction feedback clear.

This is a mandatory functional acceptance criterion.

## 8. Basic melee attack — K

The current K attack animation needs substantial improvement.

I want Adrian to look like a vampire attacking with his claws, not a character simply swinging an ordinary weapon.

Requirements:
- Distinctive claw-slashing animation.
- Clear anticipation and follow-through.
- Visible claw trails or restrained supernatural effects.
- Satisfying impact feedback.
- Appropriate enemy hit reactions.
- Clear directional attack.
- Cohesive pixel-art animation.

The attack should feel fast, brutal and supernatural while remaining readable.

Preserve the existing three-hit melee combo and its intended combat balance unless an actual gameplay issue requires adjustment.

## 9. Text overflow and responsive UI

Some text currently extends beyond the visible screen.

Audit every UI screen and dialogue presentation.

- Text must wrap correctly.
- No text should be clipped or extend beyond its container.
- Panels should adapt to available space.
- Scrolling should be available where content requires it.
- Keyboard and gamepad navigation must remain functional.
- Test at the exported game's actual resolution and supported window sizes.

Do not simply shrink all text until it fits. Preserve readable typography and adjust layout appropriately.

## 10. Overall visual direction

The screenshots show that the interface still feels like a collection of similarly styled panels.

I want a more deliberate design language:

- The world is the primary visual experience.
- The HUD is minimal.
- The journal feels like Adrian's personal records and field notebook.
- The map feels like an old cartographic document.
- Abilities feel supernatural.
- Notifications are subtle and temporary.
- Important actions are immediately recognizable.
- Text and controls have clear hierarchy.

Keep the cozy-gothic identity. The game should feel beautiful, atmospheric and welcoming, with darkness underneath.

Continue using the approved M3 pixel-map asset pipeline and $0 budget. New art remains `candidate` until my approval.

## 11. Verification and handoff

Integrate these changes with the current M14 work rather than creating duplicate systems.

Use the established multi-agent workflow, file ownership, QA, independent review and documentation process.

Test:
- All three free abilities and their cooldown/resource behaviour.
- Enhanced Senses remaining active indefinitely.
- Feeding recovery and target restrictions.
- Feeding animation duration and interruptions.
- Melee combo animation and hit registration.
- All journal tabs.
- Map navigation and selection.
- Text overflow at different supported resolutions.
- Every interaction prompt and its corresponding action.
- Keyboard and gamepad navigation.
- Save/load/restart compatibility.

Continue to use isolated saves and the isolated owner-review build. Automated QA must remain hidden and silent. Never access my real saves or settings. No commits.

Include these changes in the final M14 handoff and provide an updated isolated Windows build for my next evaluation.

**Do not begin Act I.** I want to evaluate the improved gameplay, UI, combat, map and overall presentation before approving the next stage.
