# Blood & Sovereignty: knowledge base

Authority: the index. It says where each kind of truth lives and never outranks those documents.
Status: current. Last reviewed: 2026-11-11.

New here? Start with [ONBOARDING.md](ONBOARDING.md). Operating rules for Claude Code are in
[CLAUDE.md](../CLAUDE.md).

## Where truth lives

The order is the precedence order, explained in full in [governance/AUTHORITY.md](governance/AUTHORITY.md).

| # | Kind of truth | Document |
|---|---|---|
| 1 | The owner's decisions and instructions | [owner-briefs/](owner-briefs/README.md) (verbatim); decided questions in [GDD §17](GAME_DESIGN_DOCUMENT.md#17-open-questions); the [decision register](decisions/README.md) |
| 2 | Established canon | [NARRATIVE_BIBLE.md](NARRATIVE_BIBLE.md) (`[ESTABLISHED]`, §10 facts) |
| 3 | Current game design | [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md); art, UI and audio direction in [ART_BIBLE.md](ART_BIBLE.md) |
| 4 | Current architecture | [TECHNICAL_DESIGN_DOCUMENT.md](TECHNICAL_DESIGN_DOCUMENT.md) |
| 5 | What is built and how it behaves | the code and tests, summarised per system in [systems/](systems/README.md) |
| 6 | Milestones: scope, status, acceptance | [project/MILESTONES.md](project/MILESTONES.md); sequencing and "Done when" in [ROADMAP.md](ROADMAP.md); plans in `.claude/plans/` |
| 7 | Proposals and open questions | `[PROPOSED]` text, open Q-xx (GDD §17), [project/ISSUES.md](project/ISSUES.md) (open decisions) |
| 8 | History | decision and change logs in each document, superseded text, closed plans, [owner-briefs/](owner-briefs/README.md) |

## Map of the knowledge base

| Area | Go to |
|---|---|
| **Governance** | [AUTHORITY.md](governance/AUTHORITY.md) (precedence, status words, ids) · [GOVERNANCE.md](governance/GOVERNANCE.md) (approval matrix, change management, the continuous-maintenance rule) · [AGENT_WORKFLOW.md](governance/AGENT_WORKFLOW.md) (roles, briefs, efficiency) · [TESTING_POLICY.md](governance/TESTING_POLICY.md) · [COMMANDS.md](governance/COMMANDS.md) |
| **Decisions** | [decisions/README.md](decisions/README.md): every Q-xx and ADR, with status and provenance |
| **Project registers** | [MILESTONES.md](project/MILESTONES.md) · [REQUIREMENTS.md](project/REQUIREMENTS.md) (traceability) · [ISSUES.md](project/ISSUES.md) (bugs, debt, limitations, open decisions) · [GLOSSARY.md](project/GLOSSARY.md) |
| **Systems** | [systems/README.md](systems/README.md): one current-state sheet per gameplay, meta and technical system |
| **Project foundation** | [GDD §1, §1A](GAME_DESIGN_DOCUMENT.md#1-game-overview) (overview, genre and identity, emotional identity) · [GDD §2](GAME_DESIGN_DOCUMENT.md#2-core-pillars) (pillars) · [GDD §8](GAME_DESIGN_DOCUMENT.md#8-gameplay-loops) (loops) · [GDD §16](GAME_DESIGN_DOCUMENT.md#16-scope-and-target-playtime) (scope) · the budget and licensing rules in [CLAUDE.md](../CLAUDE.md) and [ART_BIBLE.md §10](ART_BIBLE.md) |
| **Narrative and world** | [NARRATIVE_BIBLE.md](NARRATIVE_BIBLE.md) (Gravenholm, the families, the vampire rules, Adrian, Clara, Seraphina, the people, the facts list) · [GDD §4](GAME_DESIGN_DOCUMENT.md#4-setting) (setting; §4.1 the town vision) · [docs/quests/](quests/) (quest and dialogue design notes) · [docs/templates/](templates/) |
| **Art and presentation** | [ART_BIBLE.md](ART_BIBLE.md) (pixel standards, palette, characters, environments, UI, typography, map, audio direction, the AI-assisted pipeline) · ledgers [assets/ASSET_LICENSES.md](../assets/ASSET_LICENSES.md) and [assets/PROVENANCE.md](../assets/PROVENANCE.md) |
| **Engine notes** | [engine-reference/godot/](engine-reference/godot/) (third-party, MIT; the installed engine and the validator win) |

## Keeping it true

Documentation is part of the definition of done ([GOVERNANCE.md §3](governance/GOVERNANCE.md#3-continuous-knowledge-base-maintenance-permanent-rule-owner-2026-11-11)).
Every task updates the documents it affects. Superseded text is marked, never deleted. Run the validator
(`py -I tools/docs/check_kb.py`, see [COMMANDS.md](governance/COMMANDS.md)) after documentation changes. It reports
problems for a person to reconcile and never rewrites anything.
