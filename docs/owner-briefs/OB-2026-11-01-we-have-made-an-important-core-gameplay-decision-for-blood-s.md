<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-we-have-made-an-important-core-gameplay-decision-for-blood-s. Received: 2026-11-01T18:56:57.051Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

We have made an important core gameplay decision for Blood & Sovereignty.

**Adrian's approach to dismantling the four vampire families is BOTH political manipulation and aggressive operations.**

The player should be able to use whichever methods best serve their objectives.

This is now an established design direction.

Please update the GAME_DESIGN_DOCUMENT.md, TECHNICAL_DESIGN_DOCUMENT.md, NARRATIVE_BIBLE.md and ROADMAP.md consistently.

## 1. Establish manipulation as a core gameplay pillar

The revised core gameplay pillars are:

1. Exploration – Discover Gravenholm, its people and secrets.
2. Recruitment – Build and develop an independent fifth vampire faction.
3. Manipulation – Weaken the four established families through political manoeuvring, espionage, deception and internal conflict.
4. Combat – Fight when diplomacy, infiltration and manipulation are insufficient or when the player deliberately chooses violence.

## 2. Political and aggressive operations

Document the following possible approaches:

Political:
- Blackmail.
- Disinformation.
- Planting evidence.
- Double agents.
- Intelligence gathering.
- Secret alliances.
- Negotiations.
- Recruiting defectors.
- Exposing internal corruption.

Aggressive:
- Assassinations.
- Sabotage.
- Raids.
- Kidnapping.
- Ambushes.
- Destruction of resources.
- Direct military confrontation.

These are design possibilities, not a requirement to implement every operation independently. Reuse existing mission mechanics wherever possible.

## 3. Family simulation

Propose a lightweight political simulation.

Potential family attributes:

- Military strength.
- Political influence.
- Intelligence network.
- Resources.
- Internal stability.

Track relationships between the four families, including alliances, hostility and distrust.

Operations should affect the world state and create opportunities or consequences that can appear in later missions.

The four families must also operate independently. They should investigate threats, retaliate, negotiate alliances, experience internal disputes and react to Adrian's growing influence.

Do not build a complex real-time simulation. Use authored events, mission outcomes and controlled world-state updates.

## 4. The manipulation gameplay loop

Document this progression:

Gather intelligence → Identify vulnerabilities → Develop a plan → Execute an operation → Observe consequences → Exploit the resulting opportunities.

Allow multiple approaches to important objectives where practical.

For example, a rival commander could be recruited, blackmailed, exposed, assassinated or defeated in combat.

Not every objective needs every possible approach.

## 5. Adrian's reputation

Propose a reputation system that reflects his methods.

Possible reputations:
- The Ghost.
- The Diplomat.
- The Butcher.
- The Architect.

These should emerge from player behaviour rather than be selectable character classes.

They may influence NPC reactions, dialogue and opportunities.

## 6. Narrative integration

Seraphina and other important characters must react to Adrian's methods.

Political manipulation and violence should have moral and interpersonal consequences.

The game should explore whether Adrian is dismantling an oppressive system or simply becoming a more sophisticated version of its rulers.

The final war must reflect the weakened state of the four families, the alliances established, the characters recruited and the consequences of previous operations.

## 7. Scope constraints

Keep the political system achievable for a small indie game.

Prefer reusable mission templates, authored consequences and a lightweight world-state model.

Avoid building a full grand-strategy simulation.

Do not implement anything yet.

Clearly distinguish established decisions from proposed mechanics. Update open questions and roadmap dependencies accordingly.
