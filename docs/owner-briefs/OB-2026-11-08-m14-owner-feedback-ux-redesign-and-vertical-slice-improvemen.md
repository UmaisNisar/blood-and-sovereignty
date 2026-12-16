<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen. Received: 2026-11-08T01:58:51.381Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M14 — Owner Feedback, UX Redesign and Vertical Slice Improvement

I've completed my first hands-on evaluation of the M13 vertical slice. The following are my actual observations. Treat them as owner-reported usability and quality problems, not subjective suggestions to acknowledge and leave unresolved.

I want you to investigate the underlying causes, redesign the affected systems and implement the improvements across the playable slice.

**The objective is to make the game intuitive, atmospheric, visually cohesive and enjoyable without requiring the player to guess what to do.**

Do not begin Act I production. M14 is the redesign checkpoint before main-story production.

## 1. Direction, onboarding and mission clarity

My biggest problem was not knowing what I was supposed to do.

1. The game needs clear objectives and progression. The player should understand what they're doing, why they're doing it and where to go next.
2. Explain what "Plan Mission" actually does. Planning should have a visible purpose and meaningful relationship with the mission that follows.
3. The Tab interface provides some guidance, but it is insufficient. Redesign it into a genuinely useful objective/journal interface.
4. Explain controls and abilities contextually. In particular, explain Q and every other gameplay key. Remove unused or meaningless prompts.
5. Make the warehouse encounter understandable. Explain how to approach guards, how combat works and how to rescue captives. Do not expect players to figure this out through experimentation alone.

Design an onboarding experience that teaches through gameplay rather than overwhelming the player with a wall of instructions.

At every critical point, the player should know the next actionable objective. Guidance should be helpful without constantly interrupting exploration.

## 2. Audio and environmental presentation

6. Remove the ticking clock sound from the HQ completely. I dislike it.
7. The HQ has fireplace ambience, but there is no visible fireplace. Add a properly designed, animated fireplace with visible flames, lighting and appropriate environmental interaction/presentation. The sound should correspond to something that actually exists in the environment.
8. Add a soft, subtle typing sound as dialogue text appears. It must be pleasant, not irritating. Avoid excessively loud or repetitive typing. Consider an audio setting if appropriate.

Preserve the cozy, comforting identity of the HQ. It should feel like a place Adrian actually lives and returns to for safety.

## 3. Dialogue and character presentation

9. Dialogue currently feels AI-written. There is excessive comma usage, repetitive sentence structures and unnatural phrasing.

Rewrite the dialogue across the slice.

Requirements:
- Natural, believable human conversation.
- Distinct voices and personalities for each character.
- More variation in sentence length and structure.
- Avoid unnecessary commas, excessive dramatic pauses and generic atmospheric statements.
- Characters should not all sound like the same writer.
- Use subtext, personality and context instead of explaining everything explicitly.
- Preserve the intended story, decisions, consequences and established canon.

Do not simply run an automated punctuation replacement. Review the actual dialogue in context.

10. After speaking to the Factor, he disappears when the conversation ends. Fix the character and scene behaviour. Dialogue should not unexpectedly make characters disappear unless the story explicitly requires it. Make the transition and consequences clear.

## 4. Interaction system and information accessibility

11. The game offers prompts such as Inspect and Read that sometimes do nothing. Audit every interactable and every interaction prompt in the entire slice.

A prompt must correspond to a working action. If something cannot currently be interacted with, do not present it as interactive.

12. When the player has already read something, provide an option to read it again. Do not show a misleading Read prompt that produces nothing. Previously discovered documents and notes should remain accessible through an appropriate journal or information interface.

13. Add a simple pocket-items interface. I do not want a complex inventory, equipment, crafting or loot system. However, when I pick something up, I need to know:
- What I picked up.
- Where I can see it again.
- What it is used for or why it matters.

Keep it lightweight and consistent with the existing binary evidence/key-item possession system.

14. Investigate the building block/building-related visual I reported. It currently looks like a black mat placed on the screen. Identify the exact object or feature responsible and redesign it so it looks like a deliberate part of the world, not an unfinished placeholder.

Do not guess which object I meant if the scene and existing implementation can establish it.

## 5. World, buildings and visual quality

15. The outdoor maps currently feel like collections of unrelated objects scattered around. For example, an anchor sitting randomly in the middle of a road.

Review the entire playable environment, not just individual props.

Requirements:
- Every environmental object needs a believable reason to exist where it is placed.
- Improve composition, visual hierarchy and environmental storytelling.
- Make paths, entrances, buildings and important locations immediately recognizable.
- Improve the visual cohesion of Lowtown and its surroundings.
- Make the world feel inhabited, functional and beautiful.
- Preserve the 1890s northern European port-city identity.
- Maintain the balance between gothic atmosphere and warmth.

16. The canal hatch is poorly communicated. The game tells me to go through a hatch, but I cannot visually identify the hatch. Instead, I reach the end of the waterway and get a prompt to climb down.

Redesign this route so the entrance is physically visible, recognizable and understandable before the player reaches it. The interaction should correspond to the actual hatch, not an arbitrary position at the end of the waterway.

17. Improve building presentation. Buildings and interiors should feel architecturally intentional and integrated into their environments, not like flat shapes or disconnected assets.

Continue using the approved M3 pixel-map art production method. Maintain the $0 budget. New assets remain `candidate` until I approve them. Do not download third-party art packs without permission.

## 6. Combat and abilities

18. I dislike the current dash mechanic. Repeatedly pressing Shift to dash feels like button-spamming and doesn't fit the fantasy.

My proposed replacement is **Blood Veil**:

- Adrian briefly dissolves into flowing crimson-black mist.
- He reforms a short distance away in the chosen direction.
- A polished transformation/reformation animation makes it feel supernatural.
- Give it a meaningful cooldown so it cannot be spammed.
- Preserve combat readability and appropriate defensive utility.
- Make it responsive and satisfying without turning it into an animation that interrupts gameplay.

This is the preferred direction. Evaluate how it integrates with existing combat and abilities, particularly Shadow Step, before implementation. Avoid creating two abilities that perform essentially the same function.

19. Guards need better visual communication. In the warehouse, I saw two guards without an obvious vision indicator and didn't understand what they were doing or how to approach them.

Introduce clear, polished visual language for:
- Patrol and idle states.
- Detection and suspicion.
- Full alert.
- Enemy attacks and wind-up warnings.
- Opportunities for stealth takedowns.

Do not rely exclusively on UI bubbles. Animation, posture, facing direction and other environmental cues should communicate enemy behaviour too.

Combat controls and enemy behaviour must be taught clearly.

## 7. Map and territorial intelligence

20. Redesign the map into an actual illustrated, interactive map of Gravenholm.

I want it to communicate:
- Districts and their boundaries.
- Territories controlled by the four vampire families.
- Important known buildings and locations.
- Relevant mission destinations.
- Intelligence about family presence and influence.
- Locations discovered by Adrian.

Territory ownership should be visually understandable. The map should distinguish confirmed intelligence from rumours and unknown territory.

Allow the player to interact with districts and locations to see useful information.

This is especially important because the political and faction simulation is one of the game's major differentiators. The map should help the player understand the world and make strategic decisions.

Preserve established information-disclosure rules: do not expose hidden numerical faction attributes or information Adrian has not learned.

## 8. Acceptance criteria

M14 is not complete merely because the changes compile or automated tests pass.

The improved slice must demonstrate:

1. A first-time player can understand the opening and identify their next objective.
2. Mission planning has a clear, understandable purpose.
3. The player can identify and reach the intended warehouse entrance.
4. Stealth and combat mechanics are understandable.
5. The player can free the captives without guessing.
6. All advertised interactions work.
7. Documents can be revisited after being read.
8. Picked-up items can be reviewed.
9. Characters behave consistently before, during and after dialogue.
10. The map communicates districts, territories and discovered locations.
11. The HQ has visible fireplace ambience and no ticking clock sound.
12. Dialogue sounds natural and characters have distinct voices.
13. Blood Veil feels like a deliberate vampire ability rather than repetitive dash input.
14. The environment feels cohesive, intentional and visually polished.

The first-time-player test must still be performed by someone unfamiliar with the game. Automated testing cannot substitute for that.

## 9. Implementation and working requirements

Follow our established development process:

- Use multiple agents/subagents for substantial parallel work.
- Have a coordinator own integration and milestone completion.
- Give implementation agents explicit file ownership.
- Have QA own executable tests and real-game scenarios.
- Have an independent reviewer check architecture, correctness, regressions and edge cases.
- Have documentation updated alongside implementation.
- Produce one consolidated handoff, not multiple competing reports.

Do not create unnecessary systems or expand the game's scope. Reuse existing architecture wherever sensible.

Preserve all established canon and approved decisions. Do not silently change story outcomes, character relationships, vampire rules or political simulation mechanics.

Keep the existing testing policy: focused checks during implementation, integration and real-game QA, selective mutation testing for critical logic, and one full regression at milestone completion.

**Data safety is mandatory:**
- Never access my real save directory or settings.
- Use the isolated owner-review profile and isolated test directories.
- Automated QA must run hidden and silent. Do not bring test windows onto my desktop or play audio without authorization.
- Do not launch the production export during testing.
- No commits without explicit authorization.

Do not ask me to review intermediate work or approve routine implementation decisions. Work autonomously through the complete M14 implementation. Escalate only genuinely consequential creative decisions or issues that cannot be resolved within the established design direction.

## 10. Final handoff

When M14 is complete, provide:

- A concise summary of every major improvement.
- The updated isolated Windows review build and launch instructions.
- Before/after explanations of the most important UX changes.
- Test and real-game QA results.
- Independent review findings.
- Remaining limitations and decisions requiring my input.
- A list of assets and creative elements still awaiting my approval.
- An updated Roadmap and CLAUDE.md.

Do not begin Act I until I have reviewed the improved slice.

The goal is simple: I want to play Blood & Sovereignty and feel like I'm playing a carefully crafted game, not testing a collection of systems. It should be intuitive, atmospheric, beautiful, immersive and enjoyable.
