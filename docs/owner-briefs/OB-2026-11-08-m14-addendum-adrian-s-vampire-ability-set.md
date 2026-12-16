<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set. Received: 2026-11-08T02:33:21.197Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M14 Addendum — Adrian's Vampire Ability Set

I want to expand M14 to include the proposed vampire abilities below so I can personally test them in the improved vertical slice.

These are now approved as the intended ability direction for Adrian. Implement them as playable abilities, not merely design documents or placeholders.

## 1. Blood Feeding — Core ability

Adrian grabs an enemy and feeds on their blood.

- Restores Health and Blood.
- Can be performed as a stealth takedown from behind.
- Can be performed on weakened enemies during combat when an appropriate opening exists.
- Adrian is vulnerable during the feeding animation.
- Different enemy types may provide different recovery amounts, subject to balance.
- Feeding on innocents retains its established narrative consequences.
- Feeding on hostile enemies does not automatically create a moral penalty.

Make the feeding animation satisfying, readable and appropriately supernatural. Preserve the existing feeding embrace and crimson visual treatment, improving it where necessary.

## 2. Blood Veil — Replacement for Dash

Replace the current repetitive Shift dash with Blood Veil.

- Adrian dissolves into flowing crimson-black mist and reforms a short distance away.
- Directional movement.
- Brief defensive invulnerability during the transformation.
- Cannot pass through walls or solid obstacles.
- Meaningful cooldown and resource cost.
- Distinctive transformation and reformation animations.
- Clear feedback when unavailable.

It should feel elegant, supernatural and responsive. Do not simply reuse the old dash animation with a different name.

Review the relationship with Shadow Step. Avoid redundant abilities that perform essentially the same function. Consolidate or redefine existing functionality where necessary, while preserving the intended combat balance.

## 3. Blood Bolt — Ranged attack

Retain and improve the existing Blood Bolt.

- Ranged crimson blood projectile.
- Consumes Blood.
- Moderate damage.
- Can interrupt selected enemy actions.
- Distinctive projectile, impact and enemy reaction animations.
- Clear targeting and feedback.

## 4. Enhanced Senses — Exploration and detection

Retain and improve Enhanced Senses as a core exploration ability.

- Reveals nearby enemies.
- Highlights blood trails and evidence.
- Reveals hidden entrances, mechanisms and environmental clues.
- Helps distinguish important interactive objects.
- Can provide additional contextual information about important characters or objects where appropriate.

Do not reveal information Adrian has not legitimately discovered. Respect the existing intelligence and narrative disclosure rules.

## 5. Blood Frenzy — Temporary offensive enhancement

Introduce Blood Frenzy as a playable ability.

- Temporarily increases melee attack speed and damage.
- Uses Blood over its duration.
- Provides more aggressive melee animations and visual effects.
- Has clear activation, active and expiration feedback.
- Does not make combat trivial.

## 6. Predatory Grasp — Supernatural control

Introduce Predatory Grasp as a playable ability.

- Crimson-black supernatural tendrils reach towards an enemy.
- Pulls lightweight enemies towards Adrian.
- Briefly interrupts selected enemy actions.
- Stronger enemies can resist or partially resist it.
- Creates opportunities for Blood Feeding.
- Has an appropriate resource cost and cooldown.

The intended interaction is:

Predatory Grasp → Blood Feeding → Health and Blood recovery.

This should be a satisfying combat interaction, not a guaranteed infinite resource loop.

## 7. Resource and progression design

Use the existing Blood resource. Do not introduce another resource.

The proposed initial costs are starting balance values, not immutable requirements:

| Ability | Initial cost |
|---|---:|
| Blood Bolt | 20 Blood |
| Blood Veil | 15 Blood |
| Blood Frenzy | 30 Blood |
| Predatory Grasp | 15 Blood |
| Enhanced Senses | Existing drain behaviour |
| Blood Feeding | Restores Blood and Health |

Review these values against actual combat encounters and adjust if necessary. Prevent resource exploits and infinite feeding loops.

Keep Adrian's basic three-hit melee combo.

The player should have a clear ability interface showing:
- Available abilities.
- Their assigned controls.
- Blood costs.
- Cooldowns.
- Active effects.
- Unavailable-state feedback.

Teach each ability through contextual onboarding or a safe practice opportunity. I should not have to guess which key activates an ability or what it does.

## 8. Progression and scope

For M14, make all six abilities available for testing in the slice. Do not hide the new abilities behind story progression yet.

This is a testing arrangement, not a decision that Adrian canonically possesses all these powers at the beginning of the main story.

Keep the future progression design flexible. Adrian should gradually become more powerful throughout the main story.

## 9. Animation and visual quality

These abilities are an important part of the game's identity.

Prioritize:
- Distinctive silhouettes and animation.
- Smooth transitions between movement and ability states.
- Clear visual feedback.
- Cohesive crimson-black supernatural effects.
- Responsive controls.
- Readable combat telegraphs.
- Appropriate sound effects.

Avoid excessive particle effects that obscure enemies or the environment. Maintain the established pixel-art style and M3 production method. New assets remain `candidate` pending my review.

## 10. Testing and integration

Integrate these abilities with the existing:
- Combat system.
- Enemy AI.
- Blood resource.
- Health system.
- Feeding mechanics.
- Stealth and detection.
- Save/load architecture.
- Audio system.
- Controller and keyboard input.

Test actual exported gameplay, not only isolated ability functions.

Include scenarios for insufficient Blood, cooldowns, interrupted abilities, blocked movement, enemy resistance, feeding during combat, death/respawn and save/restart.

Preserve all save-data safety rules. Continue using isolated test profiles and the isolated owner-review build. Automated QA must remain hidden and silent.

Use the established multi-agent implementation, QA, independent review and documentation workflow.

Do not commit anything.

**The objective is for me to experience and evaluate Adrian's complete proposed vampire combat identity during M14, before we finalize the ability set and begin Act I.**
