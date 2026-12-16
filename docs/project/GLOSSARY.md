# Glossary

Authority: index of the process and game terms used across the project's documents. It defines how a word is used;
it decides nothing. Canon terms are owned by the [Narrative Bible §9](../NARRATIVE_BIBLE.md#9-glossary-proposed-working-terms),
status words by [AUTHORITY.md §4](../governance/AUTHORITY.md#4-status-and-provenance-words); they win on any
disagreement.
Status: current. Last reviewed: 2026-11-11.
Sources: [AUTHORITY.md](../governance/AUTHORITY.md), [GOVERNANCE.md](../governance/GOVERNANCE.md),
[AGENT_WORKFLOW.md](../governance/AGENT_WORKFLOW.md), the plans, the owner briefs.

## 1. People and roles

| Term | Meaning |
|---|---|
| **Owner** | The project's owner and final authority on creative direction and major decisions. Reviews the game (and some documents through ChatGPT) and sends instructions as owner briefs |
| **Lead** (coordinator) | The main Claude Code session for a piece of work. Owns the milestone's plan, shared contracts, task allocation, integration, final validation and the one consolidated handoff |
| **Agent** (subagent, implementer) | A Claude Code agent the lead starts with a brief, a narrow task and explicit file ownership |
| **QA agent** | Owns executable tests and the real-game scenarios; one per milestone (testing directive, 2026-11-02) |
| **Reviewer** (independent review) | An agent that checks correctness, architecture, security, regressions and edge cases from the requirements, the changed files and the test results, without redoing QA. Findings are graded S1 (critical) to S4 (minor), plus Info |
| **Agent letters** | Plan-local names for agents, reused across plans and even within one. In the M14 plan: **H** hidden-run tool; **G** guidance and journal; **C** writing and content; **W** world; **A1** environment art (§4) and later Blood and ability removal (§4C); **A2** character and VFX art (§4) and later ability feel (§4C); **A3** map art; **B** combat, **B2** abilities, **B3** senses; **G2** ability bar; **M** map UI; **U** audio; **UI** design system and HUD, **UI2** screens; **J** and **J2** journal (J2 also reading and the map); **E** enemy awareness; **N** narrative; **L** living presence; **V** character identity. In the knowledge-base work: **D1** decisions and canon, **D2** play-system sheets, **D3** meta and tech sheets and tooling, **D4** registers and technical reconciliation. They collide with decision ids (M14 "H, hidden-run tool" beside H1–H10), so always cite them qualified ("M14 plan §4 agent H") |

## 2. Reviews, acceptance and gates

| Term | Meaning |
|---|---|
| **Full-game review** (also "complete-game review") | The owner's planned play-through once the complete game is built. Visual acceptance, physical-controller testing, movement and gameplay feel, NPC readability and the M8 playtester check are deferred to it ([ISSUES.md §6](ISSUES.md#6-deferred-to-the-full-game-review-owner-m4-onwards)) |
| **Accepted on automated evidence** | From M4 the owner accepts a milestone on the reported tests, real-game QA, validator and review, without playing it. It is still an owner acceptance; the deferred checks are recorded |
| **Owner accepted / Closed** | Milestone statuses. Accepted: the owner said so. Closed: the owner's words also close the milestone ([MILESTONES.md](MILESTONES.md#rules)). Never the same as Implemented or Verified |
| **Hands-on evaluation** | The owner playing the slice personally, which M14 exists for. It produced the M14 brief and its addenda |
| **First-time-player test** | A play-through by a person unfamiliar with the game, without help. Required by M13's "Done when" and M14's acceptance; deferred from M13; "automated testing cannot substitute for that" |
| **Listening review** | The owner listening to the audio at M14. Until it, every third-party audio file stays `candidate` |
| **Scope gate** | The old name of the slice review (old M13, now M14; see the [numbering table](MILESTONES.md#old-to-new-numbering)) |
| **Handoff** (consolidated handoff) | The one report the lead gives the owner at the end of a milestone or task. M14's must include an efficiency summary and the list of assets and creative decisions awaiting the owner |
| **Owner brief** (OB) | An instruction or decision the owner sent, archived verbatim in [docs/owner-briefs/](../owner-briefs/README.md) with the id `OB-YYYY-MM-DD-<slug>` (UTC date received) |
| **Addendum** | An owner brief that adds requirements to the current milestone without creating a new one (M14 addenda 1–4) |
| **Escalation** | Stopping for the owner on a reserved decision (canon, scope, spending, irreversible actions); routine decisions are delegated ([GOVERNANCE.md](../governance/GOVERNANCE.md)) |

## 3. Testing and data safety

| Term | Meaning |
|---|---|
| **Personal saves** | The owner's real save folder and settings file. Never read, listed, inspected, modified or restored, metadata included ([REQ-SAVE-05](REQUIREMENTS.md#4-save-integrity-and-personal-save-protection)) |
| **Owner-review build** | The "Windows Owner Review" export (feature `owner_review`) whose user data lives in its own isolated folder; it fails closed if that isolation is missing (M13) |
| **Owner-review profile** | That isolated user-data folder |
| **Production export** | The normal Windows export. Since M14 it is never launched during testing |
| **Headless run** | Godot started with `--headless`: no window, no sound |
| **Hidden run** | A game run through `tools/qa/hidden_run.py`: a hidden Win32 desktop, the Dummy audio driver, no focus changes, sandboxed data. Every non-headless run since M14 is a hidden run |
| **Test saves** | `user://test_saves/` and other redirected folders that tests and ad-hoc runs use instead of the real saves and settings |
| **Real-game QA** | Scenarios that drive the real game (simulated keyboard and gamepad), as opposed to unit tests; suites named `qa_*` |
| **Restart test** | A two-process test: one game process saves and quits, a fresh one loads and checks (`tests/m*/qa_restart/`) |
| **Genuine fixture** | A save file captured from the real game at an earlier version, kept to prove migrations on real data |
| **Mutation testing** | Breaking the code on purpose, in an isolated copy, to prove a test catches it. Since the 2026-11-02 directive it is selective: critical new logic only |
| **Isolated copy** | A renamed copy of the project (with its own user folder) used for destructive work such as mutation testing |
| **Risk-based testing** | The owner's policy from M10: focused tests during development, real-game QA of new acceptance criteria, selective mutation, one full regression at milestone completion, reuse of accepted evidence |
| **Full regression** | One run of the whole automated suite at milestone completion |
| **Validator** | `tests/tools/validate_project.gd`, the headless project check (scripts, scenes, content) |
| **Five-part report** | An agent's report: what changed, decisions, checks done, remaining problems, files (owner, 2026-11-08) |

## 4. Documents, ids and status words

| Term | Meaning |
|---|---|
| **Authority** | The document that is the source of truth for a domain: NB canon, GDD design, Art Bible art and audio, TDD architecture, Roadmap sequence ([AUTHORITY.md](../governance/AUTHORITY.md)) |
| `[ESTABLISHED]` | Owner-approved canon or design. Changing it needs the owner |
| `[PROPOSED]` | A recommendation or draft not yet approved by the owner, even when built |
| `[OPEN Q-xx]`, `[OPEN]` | Undecided; see the question |
| `[DECIDED]` | TDD tag: settled for now; changes are recorded in TDD §13 |
| **As built (Mx)** | A note recording what a milestone actually built, layered over the earlier plan text |
| **Superseded** | Replaced by a later decision. The old text stays, marked `> **Superseded (date, by id):** …` or `[SUPERSEDED by …]` |
| **Q-xx** | A design question in GDD §17 (Q-01 to Q-62), open or decided; never renumbered |
| **ADR-NNNN** | A significant decision without a Q-id, in [docs/decisions/](../decisions/README.md) |
| **REQ-…, ISS-…** | Requirement and issue ids ([REQUIREMENTS.md](REQUIREMENTS.md), [ISSUES.md](ISSUES.md)) |
| **F-xx, R-x, B-x** | NB §10 established facts; the romance requirements R-1–R-10; the branching requirements B-1–B-10 (GDD §8A). Not to be confused with the M14 plan's R1–R20 (the owner's observations) |
| **Plan-local ids** | D1, E3, F6, G12, H7 and the like, inside one plan; cite them with the plan ("M14 plan §4C G3") |
| **Old numbering** | Milestone numbers before the owner's 2026-11-03 revision ([table](MILESTONES.md#old-to-new-numbering)) |
| **Intake file** | `.claude/plans/kb-intake-<agent>.md`: an agent's list of findings for another owner's document |

## 5. Assets

| Term | Meaning |
|---|---|
| `candidate` | An asset in use but not yet approved by the owner; excluded from release builds |
| `release-approved` | An asset the owner approved individually; the only kind a release build ships |
| `placeholder` | A stand-in that must be replaced (one: the gas lamp) |
| `ai-pixel-map` | "AI-authored pixel maps / deterministically rasterized": Claude writes a text pixel map, a renderer turns it into a PNG (the approved M3 method). Disclosed on Steam as Pre-Generated AI content if shipped |
| `ai-referenced` | Human-authored pixels drawn using AI images as reference |
| `procedural` | Made by code (for example the synthesised M14 sounds); classification against the no-AI-audio rule is open (ISS-033) |
| `uncertain: review` | A provenance flag: the Steam classification must be checked before release |
| **The ledgers** | `assets/ASSET_LICENSES.md` (every asset) and `assets/PROVENANCE.md` (how each project-made asset was made); `tools/art/check_ledgers.gd` checks them, `--release` fails on anything not `release-approved` |

## 6. Game terms

| Term | Meaning |
|---|---|
| **Gravenholm** | The fictional 1890s northern European port town; Lowtown is one district, not the whole town |
| **The four families** | Veyr (aristocracy and wealth), Draven (military and enforcement), Morvane (occult research), Sable (underground economy and intelligence) |
| **Fifth faction** | Adrian's independent faction, grown through recruitment |
| **The slice** (vertical slice) | The M13 night in the Lowtown Docks (the warehouse, the Factor, the captives), redesigned in M14 |
| **The demo** | The greybox locations and content from M4–M12 (`loc_demo_*`), kept beside the slice |
| **Greybox** | Built-in shapes standing in for art during system milestones; never shipped |
| **The Factor** | Anselm Wyck, Sable's economic operator in the slice; `[PROPOSED]` (Q-50) |
| **HQ** | Adrian's headquarters: the operations board, roster, facilities and the bed. In code the slice's HQ is still `loc_demo_hq` (the demo HQ scene, its slice parts gated by `flag_slice_active`), and `Main.start_location` defaults to `loc_demo_street`, used only when Main runs without the title screen |
| **Operation** | A night's mission chosen at the board, resolved at dawn; built from five mission templates |
| **Dawn report** | The end-of-night account: results, attribution, family developments, rumours, recruits |
| **Night cycle** | Dusk at the HQ, the night (960 s in the slice, first light at 120 s left), the forced retreat, dawn and the autosave |
| **Blood Veil** | Adrian's mist-step (Shift): free, short cooldown; replaced the dash and Shadow Step in M14 |
| **Enhanced Senses** | Adrian's perception (Q): free and unlimited; reveals enemies, trails and clues Adrian could discover |
| **Blood Feeding** | One press (F) on a staggered or unaware hostile; restores Health; Adrian is vulnerable meanwhile |
| **Blood reserve** | The HQ's stock of blood, spent only by turning; separate from Adrian (who has no Blood meter since M14); its future is open (ISS-022) |
| **Turning** | Making a consenting recruit a vampire: informed consent, can fail, never kills, never retried |
| **Informed consent** | The disclosure → ask → turn sequence, recorded only through `RecruitmentFlow` |
| **Defector** | A recruit who came from a family; the only kind that can betray (Q-60) |
| **Civilian Harm** | One internal, unseen measure of harm to innocents |
| **Notoriety** | How much attention Adrian's faction draws; kept in `Headquarters` |
| **Intelligence tier** | How much Adrian knows about a family; decides what the dawn report and the map may show, always in words |
| **Exposure** | The traces an attack left (alarms, witnesses, evidence), 0–5; with the victim's Intelligence it decides tracing (Q-61) |
| **Key figure** | One of eight important family members (two per family); archetypes set, identities mostly open (Q-50) |
| **Consequence** | A reusable `ConsequenceData` bundle shared by dialogue, quests and operations; political effects wait for dawn |
| **StoryBridge** | The only door from dialogue into game state (13 methods since M14 addendum 4) |
| **Stance** | An enemy's awareness state: unaware, suspicious, investigating, alerted |
| **Stagger** | A brief loss of balance after a hit that opens a feeding chance |
