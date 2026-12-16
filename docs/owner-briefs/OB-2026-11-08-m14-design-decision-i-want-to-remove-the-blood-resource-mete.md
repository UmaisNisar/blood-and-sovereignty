<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-08-m14-design-decision-i-want-to-remove-the-blood-resource-mete. Received: 2026-11-08T18:41:18.844Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

M14 design decision: I want to remove the Blood resource meter and its associated gameplay economy.

The current three abilities are:
- Shift — Blood Veil
- Q — Enhanced Senses
- F — Blood Feeding

All three are free. Blood Bolt and Predatory Grasp have been removed.

Therefore, a numerical Blood resource no longer serves a meaningful gameplay purpose.

Implement the following:

1. Remove the Blood meter from the HUD.
2. Remove Blood resource costs, regeneration, depletion and resource-management UI from the active gameplay system.
3. Blood Veil remains governed by its short cooldown.
4. Enhanced Senses remains unlimited, with no duration limit, cooldown or resource drain.
5. Blood Feeding restores Health and has appropriate target restrictions, animation and vulnerability.
6. Feeding on innocents retains all established narrative consequences and consent rules.
7. Preserve blood as a narrative, visual and audio concept. Removing the numerical resource does not remove vampire feeding from the game.
8. Audit combat, saves, abilities, recruitment, feeding, audio, UI, tests and documentation for obsolete Blood-meter references.
9. Preserve existing save compatibility. Existing saves must migrate or load safely without the old resource causing errors or being unnecessarily exposed to the player.
10. Do not introduce another resource to replace Blood.

Keep the HUD minimal, with Health as the primary survival indicator.

Before removing shared systems, check whether Blood reserve is used by existing HQ operations, recruitment, turning or other established mechanics. Do not silently break or remove those systems. Identify any remaining legitimate use and propose the smallest coherent solution if necessary.

This is an M14 design change. Update documentation and tests, use the established efficient agent workflow, maintain isolated save-data protections, and do not commit anything.
