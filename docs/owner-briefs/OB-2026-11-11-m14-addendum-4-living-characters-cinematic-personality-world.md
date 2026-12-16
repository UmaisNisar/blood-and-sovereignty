<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-11-m14-addendum-4-living-characters-cinematic-personality-world. Received: 2026-11-11T13:03:02.681Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M14 Addendum 4 — Living Characters, Cinematic Personality, World Reactivity and Town Identity

I've played more of the current build. These are additional requirements for the M14 redesign.

I really like the current visual direction, but the world and characters need to feel much more alive.

## 1. Characters must physically exist in the world

I spoke with Hahm in the HQ. After the conversation ended, he simply disappeared.

This must be fixed throughout the slice.

- Characters should not disappear when dialogue ends.
- If a character needs to leave, they should physically walk to the appropriate exit.
- Doors should open and close where appropriate.
- Characters should move to their next activity or location.
- If a character is supposed to remain in the room, they should remain there.
- Use intentional scene transitions only when physically showing the movement is impractical.

Audit all important NPC interactions for similar behaviour.

The world must respect the physical presence of its characters.

## 2. Make characters distinctive and exaggerated

I want characters to have much stronger personalities and visual identities.

Use the broad character-design philosophy I admire in games such as Metal Gear Solid: memorable, expressive, distinctive and sometimes eccentric characters.

Do not imitate specific characters or copy another game's designs.

Aim for:
- Distinctive silhouettes and memorable appearances.
- Exaggerated but intentional facial expressions.
- Strong body language and characteristic gestures.
- Distinctive movement and idle animations.
- Memorable mannerisms and speech patterns.
- Characters with unusual, recognizable personalities.
- Dramatic reactions and cinematic presentation at important moments.

Characters should be recognizable even without their names appearing on screen.

Avoid making every NPC a generic person who stands still and delivers dialogue.

## 3. NPC conversations must remember previous interactions

Dialogue should not repeatedly restart when I speak to someone again.

Introduce sensible conversation state and contextual dialogue.

Examples:
- The first conversation establishes who someone is.
- Subsequent conversations acknowledge that Adrian has already met them.
- Important conversations should not repeat unnecessarily.
- NPCs should remember relevant promises, decisions and events.
- Characters should respond differently when circumstances change.
- Repeatedly interrupting someone should sometimes make them annoyed or impatient.
- Some NPCs should have things to do and may politely end a conversation because they are busy.

Give characters natural conversational variety.

Do not generate endless random dialogue. Use authored, contextual dialogue with meaningful state conditions.

Preserve important story information and ensure that essential information remains accessible through the Journal.

## 4. The world should react to what happens

I want Gravenholm to feel alive.

NPCs should react to meaningful events in their surroundings.

Examples:
- Guards notice missing or incapacitated colleagues.
- People react to disturbances, violence and suspicious activity.
- NPCs acknowledge relevant events they have witnessed or heard about.
- Characters react to Adrian's previous actions where appropriate.
- NPCs can become suspicious, frightened, annoyed or curious.
- People should have routines and activities rather than permanently standing in one location.

Reactions must be grounded in what an NPC could reasonably know. Do not give everyone omniscient knowledge.

Use a coherent lightweight system rather than creating an unnecessarily complex simulation.

The objective is believable reactivity, not simulating every resident of an entire city.

## 5. Blood Feeding — Sound and feedback

The F ability still lacks a satisfying sound.

Improve its audio presentation.

Include:
- A distinctive activation sound.
- Appropriate feeding and biting sounds.
- A subtle supernatural effect.
- Clear Health restoration feedback.
- A satisfying end to the animation.

The sound should be restrained, visceral and atmospheric, not excessively graphic.

Make sure the audio matches the actual animation timing.

## 6. Enemy stagger feedback

When an enemy is staggered, I cannot easily tell.

Improve the visual communication.

- Clear enemy stagger animation.
- Distinctive posture and reaction.
- Appropriate temporary loss of balance.
- Clear recovery animation.
- Appropriate impact sound.
- Distinguish stagger from death, ordinary hit reactions and full incapacitation.

The player should understand immediately when an attack has interrupted an enemy.

Do not rely exclusively on floating icons or UI text. The enemy's animation should communicate the state.

## 7. The Factor's office — Automatic confrontation

When Adrian enters the Factor's office, the Factor should immediately react to his unexpected arrival.

I should not have to walk up to him and manually initiate the conversation as though nothing unusual has happened.

Implement an appropriate entrance-triggered scene:
- Adrian enters.
- The Factor notices him.
- The Factor reacts to the intrusion.
- The conversation begins naturally.
- The player receives control at the appropriate moment.

The Factor should have a distinctive personality and react according to the situation.

Make the scene feel authored and cinematic without taking control away for unnecessarily long periods.

Ensure it only triggers once per appropriate story state and does not replay incorrectly after loading.

## 8. Clarify Blood reserves and simplify the resource economy

I want you to investigate exactly what "Blood reserves" means in the current implementation.

Historically, Blood reserve was a strategic Headquarters resource used by recruitment and turning mechanics, separate from the combat Blood meter.

Explain:
- Where the reserve comes from.
- Where it is displayed.
- Which systems consume it.
- Whether it is still necessary after removing the combat Blood meter.
- Whether the player has a meaningful way to understand its purpose.

Do not assume the player understands an internal game-design concept.

My preference is to simplify the resource economy wherever possible. If Blood reserve is still necessary for recruitment or turning, give it a clear narrative explanation and understandable presentation. If it no longer serves a meaningful purpose, propose its removal.

Do not silently break recruitment, turning or existing story mechanics.

## 9. Gravenholm — Preserve the larger town vision

I really like the current visual direction, but I want to clarify something important.

**The current Lowtown Docks and warehouse environment must not be treated as the complete vision or entire map of Gravenholm.**

I want a larger, interconnected town with the feeling of a lively European settlement.

One of my major visual inspirations is Stardew Valley's central town square, particularly the feeling of a place where people actually live, work, socialize and gather.

I want that general sense of place, adapted to our 1890s northern European gothic setting.

Think:
- A beautiful central town square.
- Shops, cafes, markets and businesses.
- Residential streets.
- A church and civic buildings.
- A university and hospital.
- A lively harbour and industrial docks.
- Taverns, meeting places and social establishments.
- People walking, working, gathering and conversing.
- Distinctive architecture and neighbourhood identities.

The town should feel functional, welcoming and lived-in.

There should be warmth, beauty and ordinary human life beneath the gothic atmosphere.

The vampire families' influence should exist within this functioning town rather than the entire environment feeling like a vampire dungeon.

### Important scope distinction

Do not attempt to build the entire expanded town during M14.

The current slice should demonstrate its own district convincingly, while the overall map and architecture support the larger interconnected Gravenholm vision.

The central square should be a major future location and an important part of the main world design.

Do not make Lowtown the entirety of Gravenholm.

## 10. General implementation and verification

Integrate these requirements into the current M14 work.

- Preserve all established story canon.
- Preserve the existing vampire rules and consent requirements.
- Do not introduce unnecessary NPC simulation complexity.
- Use authored dialogue and grounded state-based reactions.
- Maintain the $0 budget and approved pixel-map art pipeline.
- New creative assets remain `candidate`.
- Use the efficient multi-agent policy. Avoid excessive delegation and duplicated context.
- QA must verify NPC transitions, dialogue state, event reactions, stagger readability, feeding audio and the Factor's entrance scene.
- Automated QA must remain hidden and silent.
- Use isolated test saves and the isolated owner-review build.
- Never access my real saves or settings.
- No commits.

Update the relevant design documentation and include unresolved creative decisions in the consolidated M14 handoff.

Do not begin Act I.

The goal is for Gravenholm to feel like a real place populated by memorable people, where events matter and characters react naturally. I want to remember the people I meet, not just the quests they give me.
