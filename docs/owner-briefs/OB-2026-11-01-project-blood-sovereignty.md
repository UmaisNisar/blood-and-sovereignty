<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-project-blood-sovereignty. Received: 2026-11-01T18:22:43.282Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# Project: Blood & Sovereignty
## Milestone 1 – Game Design Foundation and Project Architecture

You are acting as an experienced indie game director, narrative designer, game systems architect and senior Godot developer.

We are creating an original, single-player, top-down 2D gothic vampire RPG called **Blood & Sovereignty** (working title).

Your first responsibility is to establish the game's complete design foundation and technical architecture.

**IMPORTANT: Do not start implementing gameplay yet.** This milestone is about planning, documentation, project structure and preparing the development environment.

---

# 1. GAME VISION

Blood & Sovereignty is a stylized gothic, narrative-driven RPG featuring:

- Top-down 2D exploration.
- Pixel-art environments and characters.
- Narrative-driven gameplay.
- Dialogue and consequential decisions.
- Vampire abilities and occasional action combat.
- Recruitment and management of an independent vampire faction.
- Political manipulation, espionage, alliances and sabotage.
- A major final war determined by the player's decisions throughout the game.

The game should feel atmospheric, immersive, character-driven and polished.

Primary inspiration:
- Stardew Valley: readable top-down perspective and approachable world exploration.
- Eastward: detailed pixel-art environments and atmosphere.
- Moonlighter: accessible top-down action combat.
- Vampire: The Masquerade: vampire politics, factions, moral ambiguity and supernatural society.

These are design references only. Do not copy their characters, artwork, stories, assets or intellectual property.

Target experience: approximately 4–6 hours for the main storyline.

Platform: Windows PC initially.

Single-player only.

---

# 2. STORY FOUNDATION

The game takes place in a fictional gothic European town called Gravenholm.

The town is secretly governed by four ancient vampire families.

These families have built a society based on exploiting humans. They manipulate institutions, control criminal networks, conduct secret experiments and treat humans as disposable resources.

The four families are:

1. House Veyr – aristocracy, wealth and political influence.
2. House Draven – military strength, enforcement and violence.
3. House Morvane – occult knowledge, blood rituals and supernatural research.
4. House Sable – underground economy, criminal networks and intelligence.

They are not necessarily united. They have competing ambitions, internal conflicts and historical rivalries.

However, they collectively benefit from the existing vampire establishment.

The player will eventually establish an independent fifth faction that threatens all four families.

The player does NOT join any of the four existing families.

---

# 3. PROTAGONIST: ADRIAN VALE

Adrian Vale is the predefined protagonist.

- Age: 27.
- Former occupation: Investigative journalist.
- Personality: Intelligent, observant, ambitious, determined and occasionally sarcastic.
- Background: He lives in Gravenholm with his younger sister, Clara, whom he essentially raised after their parents died.

Adrian investigates disappearances and corruption in Gravenholm.

During an investigation, he discovers that vampires are holding humans captive and treating them as entertainment and food.

He is discovered, mortally wounded and transformed into a vampire by a mysterious individual.

His sister Clara subsequently investigates his disappearance, gets too close to the vampire underworld and is abducted and killed by vampires.

Her death becomes the emotional foundation of Adrian's hatred of the established vampire families.

Adrian initially seeks revenge.

Eventually, he realises that killing individual vampires accomplishes very little. The four-family system simply replaces those who die.

His objective evolves into destroying the existing vampire establishment and building something different.

Important narrative principles:

- Clara must remain emotionally relevant throughout the story.
- Her death must have lasting consequences.
- Adrian must have a believable psychological journey.
- His hatred must evolve beyond simple revenge.
- Not every vampire should be evil.
- Some vampires should protect humans, oppose the establishment or become allies.
- The story must explore whether Adrian can build a better society without becoming the monster he hates.
- Avoid making Adrian a generic chosen one or an instantly powerful vampire.

The person who turns Adrian is currently undecided. Do not invent a definitive explanation without documenting it as a proposal.

---

# 4. CORE GAMEPLAY PILLARS

The game revolves around four interconnected activities.

## Exploration
- Explore Gravenholm.
- Visit buildings and locations.
- Interact with NPCs.
- Discover hidden areas and secrets.
- Investigate vampire activities.

## Missions
- Infiltration.
- Investigation.
- Surveillance.
- Combat.
- Sabotage.
- Rescue operations.
- Recruiting potential allies.

## Faction management
- Establish a headquarters.
- Recruit and turn suitable humans into vampires.
- Manage relationships and loyalty.
- Develop specialists.
- Expand faction facilities.
- Acquire resources and intelligence.

## Politics
- Manipulate rival families.
- Gather blackmail material.
- Establish alliances.
- Recruit defectors.
- Sabotage operations.
- Exploit rivalries between families.

Recruitment is a central progression mechanic.

Characters must have personalities, individual motivations, skills, loyalty and personal storylines.

Turning someone into a vampire should be a meaningful decision.

The initial design preference is consent-based recruitment, but this is not yet finalised.

---

# 5. COMBAT

Combat should be hybrid: present and satisfying, but not the dominant gameplay activity.

Potential mechanics:

- Basic melee attacks.
- Dash and evasion.
- Blood projectile.
- Shadow-based abilities.
- Enhanced senses.
- Feeding mechanics.
- Unique supernatural abilities.

Do not overcomplicate the combat system.

Combat should support the narrative and missions rather than turn the game into a pure action RPG.

---

# 6. PROGRESSION

The protagonist starts with almost nothing.

The player gradually builds a fifth vampire faction.

Progression should be reflected in:

- Headquarters expansion.
- Recruitable characters.
- Military strength.
- Intelligence network.
- Political influence.
- Resources.
- Personal reputation.
- Supernatural abilities.

The four-family conflict should escalate as the player's faction grows.

The final war must reflect decisions made throughout the game.

Recruited characters and established alliances should have meaningful consequences during the finale.

---

# 7. VISUAL DIRECTION

The art direction should be stylized gothic pixel art.

Visual characteristics:

- Dark navy and desaturated blue environments.
- Deep crimson accents.
- Warm orange candlelight.
- Atmospheric lighting.
- Rain and fog.
- Detailed interiors.
- Distinctive character portraits.
- Readable top-down environments.

The game should look beautiful and atmospheric, not excessively grim or visually muddy.

Maintain consistent pixel resolution, sprite proportions, palettes and animation standards.

Do not use random combinations of incompatible asset packs.

We will decide the precise asset pipeline in a later milestone.

---

# 8. TECHNICAL STACK

Use:

- Godot 4.x.
- GDScript.
- VS Code as the primary code editor.
- Claude Code as the AI development assistant.
- Git for version control.
- 2D rendering.

Use modular, maintainable architecture.

Avoid giant scripts and tightly coupled systems.

Potential future modules include:

- PlayerController
- CharacterInteraction
- DialogueManager
- QuestManager
- InventoryManager
- CombatManager
- VampireAbilities
- NPCManager
- RecruitmentManager
- FactionManager
- RelationshipManager
- WorldStateManager
- SaveManager

These are preliminary architectural concepts, not mandatory implementation requirements.

Prefer Godot-native functionality over unnecessary external dependencies.

---

# 9. YOUR TASK FOR THIS MILESTONE

Complete the following:

### A. Create the Game Design Document

Create `docs/GAME_DESIGN_DOCUMENT.md`.

Include:

- Game overview.
- Core pillars.
- Story premise.
- Setting.
- Four vampire families.
- Adrian's character profile.
- Clara's narrative significance.
- Gameplay loops.
- Combat direction.
- Recruitment system.
- Faction progression.
- Political systems.
- Narrative structure.
- Final war concept.
- Visual direction.
- Scope and target playtime.
- Open creative questions.

Clearly distinguish established decisions from proposed ideas and unresolved questions.

Do not silently turn speculative ideas into established canon.

### B. Create the Technical Design Document

Create `docs/TECHNICAL_DESIGN_DOCUMENT.md`.

Include:

- Godot project architecture.
- Scene organisation.
- Script organisation.
- Resource/data architecture.
- Autoload/singleton strategy.
- Save/load approach.
- Dialogue and quest architecture.
- NPC architecture.
- Faction and recruitment architecture.
- Future expansion considerations.

Do not overengineer. We are building a relatively short indie game.

### C. Create the Narrative Bible

Create `docs/NARRATIVE_BIBLE.md`.

Document:

- Gravenholm.
- The four vampire families.
- Adrian Vale.
- Clara Vale.
- Vampire society.
- The central conflict.
- Narrative themes.
- Character-writing guidelines.
- Established story facts.
- Unresolved story mysteries.

### D. Create the Asset Bible

Create `docs/ART_BIBLE.md`.

Define:

- Art direction.
- Colour palette.
- Pixel-art consistency requirements.
- Character sprite guidelines.
- Environmental asset guidelines.
- Animation requirements.
- Lighting and visual effects.
- UI visual direction.
- Asset licensing requirements.

### E. Create the development roadmap

Create `docs/ROADMAP.md`.

Break development into small, independently testable milestones.

Prioritise a playable vertical slice before building the entire game.

### F. Project setup

If the current folder is empty, prepare a clean Godot project structure.

Create only necessary directories and configuration files.

Do not implement gameplay systems yet.

Do not download random assets.

Do not generate placeholder artwork.

Do not build the entire town.

### G. Development rules

Create `CLAUDE.md` at the project root.

This file must contain permanent instructions for future Claude Code sessions:

- Always read relevant documentation before implementing features.
- Respect established story canon.
- Do not introduce major narrative changes without discussing them.
- Keep systems modular.
- Avoid unnecessary dependencies.
- Prefer reusable scenes and resources.
- Keep scripts focused.
- Test changes inside Godot where possible.
- Never claim a feature works without verifying it.
- Update documentation when architecture or design decisions change.
- Never replace existing working functionality without understanding its dependencies.

---

# 10. IMPORTANT WORKING INSTRUCTIONS

Work methodically.

First inspect the current workspace.

Then create the documentation and project foundation.

If you encounter important unanswered creative questions, document them instead of inventing arbitrary answers.

Do not begin gameplay implementation.

At the end, provide:

1. Files created.
2. Project structure.
3. Key architectural recommendations.
4. Unresolved creative decisions.
5. Recommended next development milestone.

We will develop this game sequentially. Do not rush ahead into later milestones.
