# KB audit B: technical and process documents

Auditor B, 2026-11-11. Read-only audit. The only file written is this report.

**Baseline.** This audit reads the local working tree on branch `development`. `git fetch` failed (exit 128), so
the remote state was not checked. The last known `origin/development` is 1 commit behind the local branch.
Git holds 4 commits (M1–M3 and one docs commit), and `git status` lists 273 changed or untracked paths. All work
from M4 to M14, including 13 of the 15 plans and `.claude/agents/`, exists only on disk (M14 plan L526 says
so too).

**Scope.** `CLAUDE.md`, `docs/ROADMAP.md`, `docs/TECHNICAL_DESIGN_DOCUMENT.md` (TDD), `.claude/plans/*.md` (15
files), `.claude/agents/*.md` (skimmed), and the structure of `assets/ASSET_LICENSES.md` and
`assets/PROVENANCE.md`. The `tests/` and `tools/` folders are listed as an inventory. Line numbers are `L<n>`.
Abbreviations: CL = CLAUDE.md, RM = ROADMAP, TDD, P-Mx = the plan for milestone x.

---

## 1. Per document

### 1.1 CLAUDE.md (523 lines, 54,141 bytes)
| Section | Lines | Purpose |
|---|---|---|
| Title and "Current state" (no heading) | L1–81 | Game summary; the status of every milestone M1–M14; save version; autoload list; Blood rule; agents |
| Collaboration workflow (owner, 2026-11-01) | L82–121 | Batching, autonomy, escalation list, one handoff, gates, item 7 "progress over approval cycles" |
| Read before working | L122–135 | Routing table to the NB, the templates, the GDD, the TDD, the Art Bible and the RM |
| Genre and creative identity | L136–158 | GDD §1A summary; emotional identity (owner, 2026-11-03) |
| Canon and design rules | L159–190 | Tags, `[PROPOSED]` discipline, fixed points (Q-09, Q-16, Q-60 and others) |
| Code rules | L191–351 | General rules plus per-system rule blocks for M5–M14, saves, input and pixel art |
| Assets | L352–404 | $0, art pipeline, AI-art rules, audio permission (2026-11-03), ledgers |
| The owner's personal saves (owner, 2026-11-02) | L405–418 | `user://saves/` is off limits; ad-hoc run redirection; backup location |
| Testing policy (owner, 2026-11-02; from M10 on) | L419–437 | Risk-based testing; milestone-completion set; selective mutation |
| Verifying work | L438–446 | Verification honesty |
| Commands | L447–508 | 36-row command table plus runner noise notes |
| Keeping documents current | L509–516 | Which log gets which kind of decision |
| Git | L517–523 | Branch, no commit without the owner, personal email, `development` |

- **Status tags used:** `[ESTABLISHED]`, `[PROPOSED]`, `[OPEN Q-xx]` (L161–166); asset statuses `candidate` and
  `release-approved`; "complete, accepted by the owner (date)".
- **Authority claims:**
  - the Narrative Bible is "the source of truth for canon" (L126);
  - Narrative Bible §10 lists the fixed points (L171);
  - where the agent notes disagree with the engine or the validator, "the engine and the validator win" (L79–80);
  - once a scene is edited in the editor, "the scene is the source of truth" (L475);
  - the Roadmap holds the current milestone (L74, L131).
- **Decision and record log:** none of its own. L509–515 sends technical decisions to the TDD log, design decisions
  to the GDD log and §17, and story to the NB change log.

### 1.2 docs/ROADMAP.md (769 lines)
| Section | Lines |
|---|---|
| Header: "Version 0.1, 2026-11-01. Status: draft for owner review." | L3 |
| Principles | L5–21 |
| Current sequence (owner, 2026-11-03): status table and the mapping from old numbers | L23–48 |
| Phase 0, M1 | L52–58 |
| Phase 1: M2 L64, M3 L92, M4 L151, M5 L182, M6 L223, M7 L256, M8 L316 | L62–379 |
| Phase 2: M9 L385, M10 L436, M11 L500 | L383–588 |
| Phase 3: M12 L594, M13 L638, M14 L681 | L592–701 |
| Phase 4: M15–M17 table | L705–724 |
| Phase 5: M18 L730, M18A L747 | L728–753 |
| Decision dependencies at a glance | L757–769 |

- **Status tags used:** ✅, "Status: complete, accepted by the owner on <date>", "Not yet committed", `[PROPOSED]`,
  `[ESTABLISHED]` (L489), "Planned", "Deferred", "In progress".
- **Authority claims:** "This is the owner-approved order from now on; the earlier ordering of M12–M19 is
  superseded" (L25–26). Earlier references "are left as written" (L43–44).
- **Decision and record log:** none. Each milestone carries Status, As built, Decisions as built, Known
  limitations, Done when and Needs. The "Decision dependencies" table (L757) maps open questions to milestones.

### 1.3 docs/TECHNICAL_DESIGN_DOCUMENT.md (3,909 lines)
| Section | Lines | Section | Lines |
|---|---|---|---|
| Header and tags | L1–13 | 8 Dialogue and quests | L1728 |
| 1 Principles | L17 | 8.1 Dialogue `[DECIDED]` | L1730 |
| 2 Engine and settings (table) | L36 | 8.2 Quests `[PROPOSED]` | L1822 |
| 2.1 M2 trial; 2.2 camera | L52, L115 | 8.3 Operations and night `[PROPOSED]` | L1881 |
| 3 Folder structure (as-built blocks per milestone, M7–M14) | L215 (M14 at L363) | 8.4 Player-driven dialogue (8.4.1–8.4.6) | L2003–2411 |
| 4 Scene organisation (4.1–4.4) | L389–663 | 9 NPC architecture and per-feature subsections | L2412 |
| 5 Data (5.1–5.4) | L664–884 | 9 "Audio (M12)" | L2928 |
| 6 Save and load (6.1–6.6) | L885–1500 | 9 "The vertical slice (M13)" | L3026 |
| 6.4 Versioning | L1319 | 9 "The UX redesign (M14)", addenda 2 and 3 | L3103, L3285, L3347 |
| 7 Autoloads (table L1507) | L1501 | 10 Faction and recruitment; 10.1 | L3426, L3555 |
| | | 11 Testing; 12 Future; 13 Decision log | L3671, L3704, L3722 |

- **Status tags used:** `[DECIDED]`, `[PROPOSED]` and `[OPEN]` (L12–13), plus inline "As built (Mx)" and "As used
  in M14". §13 has no controlled status values. Values in use include Decided, Done, Done (lead),
  **Decided by the owner**, Proposed, Built and verified, "not accepted by the owner yet", Recorded and
  `[PROPOSED]`.
- **Authority claims:**
  - L3: "Status: draft for owner review. Sections built so far are marked 'as built' (M2 … M9 the night cycle and
    the HQ)". The list stops at M9.
  - `[DECIDED]` means "settled for now (record any change in §13)" (L12).
  - §11 (L3696): "The exact commands are in `CLAUDE.md`".
- **Decision log:** §13, L3722–3909. See §2.1 below.

### 1.4 Plans (`.claude/plans/`)
| File | Lines | Status line as written | Decisions | Record or closure |
|---|---|---|---|---|
| m3-art-direction.md | 520 | L3 "**COMPLETE. The owner approved M3 for closure on 2026-11-01**" | §1 L17 (owner-approved table, "Still open" table) | §11 L306; limits §11.5 L474; closure §11.6 L495 |
| m3-e1a-adrian-reference.md | 463 | L3 "**PASSED. The owner approved the front and side frames on 2026-11-01.**" | §10 routine decisions L393; owner L453 | §10 execution log L332 |
| m4-world-foundation.md | 154 | L3 "authorised by the owner on 2026-11-01 for autonomous completion"; L54 "complete, accepted by the owner" | §2 L11, D1–D14 | §5 L53; limits §5.3 L105 |
| m5-dialogue-spike.md | 188 | L6 "Decision: adopted (lead, 2026-11-02)" | criteria L87; options L161 | — |
| m5-dialogue-and-game-state.md | 250 | no status at the top (L3–5 authorisation); L142 "complete, accepted by the owner" (2026-11-02) | §2 L21, D1–D14 | §5 L141; limits §5.3 L230 |
| m6-save-load-and-debug.md | 297 | none at the top; L176 "complete, accepted by the owner" (2026-11-02) | §2 L21, D1–D14; owner's parallel-work rules §4 L155 | §5 L172; limits §5.3 L274 |
| m7-quests-evidence-investigation.md | 457 | none at the top; L273 "complete, accepted by the owner" (2026-11-02) | Q-20 §2 L38; §3 L62, D1–D10 | §6 L269; limits §6.3 L427 |
| m8-combat-core-and-light-stealth.md | 400 | L3 "✅ complete, accepted by the owner on 2026-11-02 … Q-09 and Q-59 stay open" | §2 L30, D1–D16 | §5 L307; limits §6 L375 |
| m9-night-cycle-and-hq.md | 192 | L3 "✅ complete, accepted by the owner on 2026-11-02 (record §6)" | §2 owner L16; §3 L26, D1–D17; contracts C1–C4 | §6 L129; limits L186 |
| m10-recruitment-and-loyalty.md | 173 | L3 "complete, accepted by the owner on 2026-11-02" | §2 L40, E1–E13 | §4 L117; §5 closure L157 |
| m11-family-simulation.md | 175 | L3 "complete, accepted by the owner on 2026-11-03" | §2 L30, F1–F10 | §4 L106; §5 closure L161 |
| m12-audio-foundation.md | 104 | L3 "complete and accepted by the owner (2026-11-04)" | §3 L35, G1–G7 | §5 L78 |
| m13-vertical-slice.md | 174 | L3 "**built and verified; not accepted by the owner yet** (lead, 2026-11-04)" | §3 L25, H1–H10 (H10 holds the design note's D1–D11) | §5 L99; owner-review build L152 |
| m14-ux-redesign.md | 582 | L3 "**in progress** (lead, 2026-11-07)" | §3 E1–E11; §4A E1 revised, E12, E13; §4B F1–F10; §4C G1–G12; §4D H1–H10 (the owner's points) | §5 L436–582 (six sub-records, the last dated 2026-11-08) |
| q09-vampire-rules-decision-brief.md | 135 | L3 "decided by the owner on 2026-11-02" | Option B | — |
| q60-recruit-betrayal-decision-brief.md | 70 | L3 "decided by the owner on 2026-11-02: option A … return rule (ii)" | Option A | — |

- **Authority claims:**
  - Q-09 brief L5–7: where the brief differs, the owner's decision in the NB wins.
  - P-M14 L99: the lead owns "this plan, contracts, integration, CLAUDE.md, Roadmap".
- **Note:** P-M1 and P-M2 don't exist. The M2 record lives in TDD §2.1–2.2 and RM L64–90.

### 1.5 Agents (`.claude/agents/`, 7 files)
- Six agents: gameplay-programmer, godot-gdscript-specialist, godot-specialist, qa-tester, technical-artist and
  ui-programmer. All have `model: inherit` and the tools Read, Glob, Grep, Write, Edit and Bash.
  `THIRD_PARTY_NOTICE.md` records the MIT source, commit `05ad7c8…` (2026-10-19).
- **Authority claim:** each has a "Project overrides: Blood & Sovereignty (these win over everything below)" block
  (for example gameplay-programmer L12–41). It says "The project's rules come first. Read `CLAUDE.md`…".
- **Process rules embedded in the agents:**
  - "decisions go in the milestone plan … and the TDD decision log (**there are no ADRs**)";
  - "Never `git add`, commit or push";
  - "Any new test must be shown to fail once by breaking the code on purpose".
- **Not in any agent file** (grep counts 0): `hidden_run`, `test_saves`, `settings_path`, the personal-saves rule
  and the testing policy. Agents tell themselves to "run it in Godot" without the M14 hidden or silent rule. See §5.

### 1.6 Asset ledgers
| Ledger | Structure | Status and method values |
|---|---|---|
| `ASSET_LICENSES.md` (163 lines) | One 10-column table: Path, Method, Source, Author, Licence, Verified, Attribution, Modifications, Status, Added | 142 rows. Status: `release-approved` 6 (unquoted), `` `candidate` `` 135 (backticked), `` `placeholder` `` 1. Method: `ai-pixel-map` 114 (6 unquoted, 108 backticked), `third-party` 23, `procedural` 5. L13 defines three statuses: `placeholder`, `candidate`, `release-approved` |
| `PROVENANCE.md` (417 lines) | Methods L15 (`generative-ai`, `ai-assisted`, `procedural`, `ai-referenced`, `ai-pixel-map`, `human-made`); tools and terms L35; main "Assets" table L41 (columns include "Steam classification" and "Final approval (owner, date) or 'not approved'"); hash tables "Rendering records" L146; per-milestone hash sections "M13 environment (candidate)" L166, "M13 characters" L185, "M14 map" L208, "M14 environment" L222, "M14 characters" L244, "M14 population" L278, "M14 identity" L311; generation records L383 | `uncertain: review` on 5 asset rows (L53–57). Approval lives in the "Final approval" column and in the section headings ("(candidate)") |

---

## 2. Decision inventory

### 2.1 TDD §13 (L3722–3909): 184 rows
| Date | Rows | Line range |
|---|---|---|
| 2026-11-01 | 49 (22 + 27) | L3726–3747 and **L3883–3909** (out of order: they come after the 2026-11-11 row) |
| 2026-11-02 | 101 | L3748–3848 |
| 2026-11-03 | 12 | L3849–3860 |
| 2026-11-04 | 9 | L3861–3869 |
| 2026-11-07 | 11 | L3870–3880 |
| 2026-11-08 | 1 | L3881 |
| 2026-11-11 | 1 | L3882 |

**Significant rows** (status column as written):
| Line | Date | Decision (one line) | Status as written |
|---|---|---|---|
| 3726 | 11-01 | Godot 4.7, GDScript, standard build | Decided |
| 3728 | 11-01 | M2 complete: 4.7.2, Forward+, snapping, camera rules, GdUnit4 | Done |
| 3729–3731 | 11-01 | Forward+; transform snap on and vertex snap off; whole-pixel camera with `floor(v+0.5)` | **Decided by the owner** (3731: "implemented in M4, which must also validate it visually") |
| 3732 | 11-01 | M4 built, D1–D14 | Built; "**Accepted by the owner on 2026-11-01**"; visual, controller and feel deferred |
| 3745 | 11-01 | M4 D14: keep `tests/tech_trial/` and `tests/art_scene/` until a milestone needs them gone | Decided (owner, 2026-11-01) |
| 3748 | 11-02 | M5 built, D1–D14 | accepted by the owner on 2026-11-02 (337/337) |
| 3749 | 11-02 | M5 D1: Dialogue Manager v4.1.0 adopted | **Decided** (lead, under the owner-approved spike procedure) |
| 3750–3752 | 11-02 | DM known issues: leak noise, ref cycle `_unlink()`; never self-update; re-spike v4.2.x | Known issue / Workaround / Decided (lead) |
| 3753 | 11-02 | Dialogue restricted to `StoryBridge` (4 methods) | Done |
| 3763 | 11-02 | M6 built | accepted by the owner on 2026-11-02 (494/494) |
| 3765 | 11-02 | M6 D2: atomic write never renames onto an existing file | Done |
| 3767 | 11-02 | M6 D4: migrations as a mechanism with a test-only step | Done |
| 3773 | 11-02 | M7 built | accepted by the owner on 2026-11-02 (730/730) |
| 3774–3775 | 11-02 | Q-20 inventory scope: lead decision, then owner confirmation | Decided by the lead under delegation; **Decided by the owner** |
| 3781 | 11-02 | M7 D5: save version 2, first real migration | Done |
| 3792 | 11-02 | M8 built (D1–D16 + Shadow Step) | **Accepted by the owner on 2026-11-02** |
| 3798–3801 | 11-02 | M8 D6 Blood costs; D7 feeding +40 Blood; D8 `Vitals` autoload; D9 save version 3 with `vitals` | Done (**not marked superseded** by L3881) |
| 3815 | 11-02 | Q-09, Q-16, Q-18, Q-21 decided by the owner (architecture effects) | "Decided (owner); M9, M10 not built" |
| 3816 | 11-02 | M9 built, D1–D17 | "ready to close only after QA and mutation testing finish. **Accepted by the owner on 2026-11-02**" |
| 3821 | 11-02 | M9 D9: `Headquarters` and `NightCycle` autoloads, a deviation from §7 | Done |
| 3827 | 11-02 | Q-60 decided by the owner: defectors only, return rule (ii) | "Decided (owner); M10 not built" |
| 3828 | 11-02 | M10 built, E1–E13 | **Complete, accepted by the owner on 2026-11-02** |
| 3830 | 11-02 | M10 E5: consent only through `RecruitmentFlow`; consent must be current | (lead decision) |
| 3831 | 11-02 | M10 E6: authored turning result; cost 30 | **`[PROPOSED]`** |
| 3838 | 11-02 | M11 built, F1–F10 | "**Built and verified; not accepted by the owner yet**" (stale; see L3850) |
| 3843 | 11-02 | M11 F6: no randomness, deterministic tie-break, replacing the seeded one | Done (lead) |
| 3849 | 11-03 | Owner decisions on M11: Q-61 option B and leads a–f | **Decided by the owner**; `TRACE_THRESHOLD` `[PROPOSED]` |
| 3850 | 11-03 | Owner approval of the M11 API (INTEL_TIER_IN, 14 effects, 11 conditions) and closure | Decided (owner) |
| 3851 | 11-03 | M12 built, G1–G7 | "**Built; in verification; not accepted by the owner yet**" (stale; no acceptance row anywhere in §13) |
| 3852–3857 | 11-03 | M12 G1 `Audio` autoload plays ids only; G5 per-machine settings; G6 asset rules | Done; G6 "every file awaits the owner's approval" |
| 3861–3869 | 11-04 | M13 H1 title screen; H2 960/120 s night; H7 frames; H8 export … | Done (agents). **No "M13 built" or acceptance row** |
| 3870 | 11-07 | M14 built (E1–E13, §4A) | "**Built; in verification; not accepted by the owner yet**" |
| 3871 | 11-07 | M14 E1: Blood Veil replaces the dash and Shadow Step | Done; numbers `[PROPOSED]` |
| 3872–3873 | 11-07 | §4A `AbilityStatus` contract; Frenzy and Grasp nodes; enemy API with `feed_blood_gain` | Done (**not marked superseded** by §4C) |
| 3880 | 11-07 | `tools/qa/hidden_run.py` for every non-headless run | Done (agent H); "The owner's mandatory data-safety rule" |
| 3881 | 11-08 | §4C: save version 7, `Vitals` removed, `6 → 7` drops `vitals` | "Owner decisions; implementation by the lead's team; plan §4C" |
| 3882 | 11-11 | §4D: expressions, conversation memory, witnessing, the Factor's entrance … | "Built; in verification" |
| 3883 | 11-01 | Development aids: six agents adapted from Claude Code Game Studios | Done (lead) |
| 3885 | 11-01 | Release builds include only `release-approved` assets | "Proposed: … the export filter when the preset is created (M12)" (old numbering; built M13) |
| 3887 | 11-01 | M3 art authored as text pixel maps | Done; approved by the owner 2026-11-01 |
| 3890 | 11-01 | GdUnit4 6.2.2 | Decided by the owner |
| 3893 / 3894 | 11-01 | 640×360 integer scaling; Forward+ | "Proposed" (**superseded** by L3729–3730 and the M3 work, but not marked) |
| 3897 | 11-01 | No CombatManager or NPCManager | Proposed; Outcome 2026-11-02: "the only M8 autoload, `Vitals`…" |
| 3898, 3900–3903, 3905–3906 | 11-01 | Registries; closed condition and effect sets; five templates; qualitative reputation; rule-based replacement; violation record; Civilian Harm weight | "Proposed" (built in M5, M9, M11; no outcome note) |
| 3904, 3907 | 11-01 | Informed-consent gate (Q-10); IntelAssessment-only UI (Q-51) | Decided (owner decision) |
| 3908 | 11-01 | Player-driven dialogue and quests (§8.4) | "Proposed … the recruit and political parts are still proposed" (built in M10 and M11) |
| 3909 | 11-01 | DM for lines and flow only, behind `StoryBridge` | Proposed; Outcome 2026-11-02: built, "four methods" |

### 2.2 Plan-level decision ids
| Plan | Ids | Reviews and other ids |
|---|---|---|
| P-M3 | Q-22, Q-05, Q-26, D14/T1 (owner table, L19–35); D8, D9, D11, D12, D13 ("Still open", L37–45; D11 decided L495) | E1, E1a, E1b, E2 are experiments |
| P-M3 E1a | Option B (owner, L362); routine decisions L393 | — |
| P-M4 | D1–D14 (D2 revised) | A1–A7 agents |
| P-M5 | D1–D14 (§2), with as-built changes §5.2 | A1–A4 agents |
| P-M6 | D1–D14 | Owner's parallel-work rules §4 |
| P-M7 | Q-20 (§2), D1–D10 | Review W1–W3, S3 |
| P-M8 | D1–D16 | Review W1–W3; A1–A7 agents |
| P-M9 | D1–D17; contracts C1–C4 | Review W1, W2, I1–I4 |
| P-M10 | E1–E13 | Review W1–W3; closure fixes 1–2 |
| P-M11 | F1–F10 | Review W1–W3; owner leads a–f |
| P-M12 | G1–G7 | — |
| P-M13 | H1–H10 (H10 = design-note D1–D11) | Review warnings |
| P-M14 | R1–R20 (requirements); E1–E13; F1–F10; G1–G12; H1–H10 (the owner's points) | QA B1–B4, O1; review S3 and S4; agents A1, A2, A3, B, B2, B3, C, E, G, G2, H, J, J2, L, M, N, U, UI, UI2, V, W |

**Id collisions.** Ids are local to each plan and reused across plans. CL and the TDD cite them without a plan
prefix:
- E1–E13: M10 and M14 (the RM L684 "E1–E13" means M14);
- F1–F10: M11 and M14;
- G1–G7 / G1–G12: M12 and M14. CL L287 "plan G1" is M12, while CL L245 "(G3)" and L320 "G8" are M14;
- H1–H10: M13 and M14;
- D1–D14: M4, M5 and M6 (RM L200 "M5 plan D2"; CL L74 "M4 plan D14");
- agent letters collide with decision series inside P-M14 ("**H, hidden-run tool**" L89 next to H1–H10; agent
  "E" L339 next to E1–E13; agent "G" next to G1–G12).

### 2.3 Owner decisions in CL and the RM (process and policy)
| Decision | Date as written | Location | Notes |
|---|---|---|---|
| Collaboration workflow items 1–6 | 2026-11-01 | CL L82–112 | — |
| Item 7, "progress over approval cycles" | 2026-11-01 | CL L113–120 | — |
| The owner doesn't playtest individual milestones; visual, feel and controller checks are deferred to the full-game review | 2026-11-01 (M4); 2026-11-02 (M5–M8) | CL L15–17; RM L154, L186, L229, L353 | Repeated per milestone |
| Testing policy (risk-based) | 2026-11-02, "from M10 on" | CL L419–437 | M9's "testing-efficiency directive" (P-M9 L164, RM L389) gives no date or text |
| Personal saves protection | 2026-11-02 | CL L405–417 | Backup at `C:\Users\umais\Documents\Blood and Sovereignty save backups\2026-11-02\` (L415) |
| Parallel-work rules (breakage only in isolated copies; QA after integration) | not stated ("after M5's process issue") | P-M6 §4 L155–163; repeated in P-M7 §5 L249 | Not in CL |
| Audio download permission (CC0, CC-BY, OGA-BY); no AI audio; no voice acting | 2026-11-03 (Q-24, Q-25) | CL L383–400; RM L634–636 | — |
| Emotional identity (cozy gothic) | 2026-11-03 | CL L151–157 | — |
| Revised milestone sequence | 2026-11-03 | RM L23–48; CL L43–48 | — |
| $0 budget (Q-22) | not stated in CL (Q-22) | CL L354; RM L20 | P-M3 L19 says 2026-11-01 |
| Third-party audio `candidate` until the M14 listening review | 2026-11-04 (M12 acceptance) | CL L49–51, L59–61; RM L34, L595 | — |
| M14 data safety: every run headless, or hidden and silent | CL: not stated; P-M14 L14 "(owner, mandatory)", plan authorised 2026-11-07; TDD L3880 dated 2026-11-07 | CL L325–326, L474; P-M14 L14–17 | — |
| Production exe never launched | "Since M14" | CL L471 | — |
| No Blood meter for Adrian | 2026-11-08 | CL L70–72; P-M14 §4C G3 | — |
| No ticking clock (R6) | M14, 2026-11-07 | CL L394 | — |
| Efficiency policy (five or six implementers, one QA, one reviewer, concise briefs) | 2026-11-08 | **only** P-M14 L152, L258, L470 | Its full text isn't recorded anywhere |
| No commit until authorised | standing | CL L111, L520 | P-M14 L528 "recommends that the owner authorise a commit at M14 acceptance" |

---

## 3. Milestone inventory

### 3.1 M1–M18A
| M | Objective | Plan | Implementation status as written | Owner acceptance as written | Evidence pointers | Limitations carried forward |
|---|---|---|---|---|---|---|
| M1 | Design foundation | none | RM L54 "✅ (this milestone)" | CL L8 "complete and approved by the owner"; date not stated | RM L55–58 | — |
| M2 | Engine setup and spike | none | RM L65 "complete" | "approved by the owner", 2026-11-01 (RM L65; TDD L3728) | TDD §2.1–2.2; `tests/tech_trial/` | Compatibility measurement optional (RM L74) |
| M3 | Art direction and pipeline | P-M3, P-M3 E1a | Complete; outcome **Mixed** | 2026-11-01 (P-M3 L3, §11.6; RM L93) | P-M3 §11 L306–520; PROVENANCE hashes L146 | Future work: mirrored lighting, thin Senses contrast, occluders, placeholder font, coat hem, deleting the test scenes (P-M3 L514–520; RM L102) |
| M4 | Movement and world foundation | P-M4 | Complete | 2026-11-01 "on automated evidence" (CL L13–14; RM L152) | P-M4 §5 L53; TDD L3732 | P-M4 §5.3 L105–119; camera, controller and feel deferred |
| M5 | Dialogue and game state | P-M5, spike | Complete, 337/337 | 2026-11-02 (RM L183) | P-M5 §5 L141 | P-M5 §5.3 L230–250; DM v4.2.x reassessment |
| M6 | Save, load and debug | P-M6 | Complete, 494/494 plus restart | 2026-11-02 (RM L224) | P-M6 §5 L172; `tests/m6/qa_restart/` | P-M6 §5.3 L274–297 |
| M7 | Quests, evidence, investigation | P-M7 | Complete, 730/730 | 2026-11-02 (RM L257) | P-M7 §6 L269; genuine M6 fixtures | P-M7 §6.3 L427–457 |
| M8 | Combat and light stealth | P-M8 | Complete, 1,034/1,034 | 2026-11-02 (RM L317) | P-M8 §5 L307 | P-M8 §6 L375–400; **"a playtester … finds the combat readable" not assessed** (RM L321–323) |
| M9 | Night cycle and HQ | P-M9 | Complete, 1,208/1,208 | 2026-11-02 (RM L386) | P-M9 §6 L129; 28/28 mutants | P-M9 L186–192; "principal remaining verification risk is the save and money paths" (RM L394) |
| M10 | Recruitment and loyalty | P-M10 | Complete | 2026-11-02 after two closure fixes (RM L437) | P-M10 §4 L117, §5 L157. **No full-regression count in the docs** (P-M10 L119 "final numbers in the handoff") | Debt carried forward (owner): script sizes, `Roster` coupling, missing real-game failed-turning and betrayal scenarios (P-M10 L171–173; RM L466–468) |
| M11 | Family simulation | P-M11 | Complete; 1,467 cases, 1,465 passed (2 flaky M8 timing failures; P-M11 L109) | 2026-11-03 (RM L501; P-M11 §5) | P-M11 §4 L106, §5 L161 | P-M11 known limitations; RM L542–546; "Monitor Draven's balance" (CL L41) |
| M12 | Audio foundation | P-M12 | Complete; 1,601 cases, 0 failures | 2026-11-04 (CL L49; RM L595) | P-M12 §5 L78–104 | Assets stay `candidate`; `--release` fails by design; MP3 seams; the gas-lamp placeholder; script sizes (P-M12 L101–104) |
| M13 | Vertical slice | P-M13 | Built and verified; 1,724 cases, 0 failures (P-M13 L140) | **Conflicting.** "Implementation accepted by the owner" with no date (CL L53; RM L35). "not accepted by the owner yet" (P-M13 L3; RM L639). P-M13 L152: "after accepting M13's implementation, 2026-11-04" | P-M13 §5 L99–173; `R:\repos\bas-review-sandbox\evidence\verify_20261104\` | P-M13 L144–151; the first-time-player test is deferred to M14 |
| M14 | Scope review, hands-on evaluation, redesign | P-M14 | **In progress** (P-M14 L3; CL L52; RM L36, L682) | Not accepted (RM L36; TDD L3870, L3882) | P-M14 §5 L436–582 | §7 below |
| M15–M17 | Main story Acts I–III (the finale in M17) | none | "Planned" (RM L37–39) | — | RM L709–724 | — |
| M18 | Integration, polish, release preparation | none | "Planned" (RM L40) | — | RM L730–745 | — |
| M18A | Optional content | none | "Deferred until the main story plays end to end and the M14 review is done" (RM L41) | — | RM L747–753 | — |

### 3.2 Old and new numbering (RM L43–48, owner 2026-11-03)
| Old | New |
|---|---|
| old M12 vertical slice | **M13** |
| old M13 slice review and scope gate | **M14** |
| old M14 prologue and Act I | **M15** |
| old M15 Act II | **M16** |
| old M16 Act III and old M17 finale | **M17** |
| old M17A | **M18A** |
| old M18 polish, audio, accessibility, and old M19 release | **M18** (the audio foundation is now **M12**) |

Old numbers still read as if current. These appear in text written before 2026-11-03, which the RM L43–44 says is
"left as written":
- RM L286 "its story unlock (M14)";
- RM L347 and L349 "story unlocks (M14)", "(M12 onward)";
- P-M7 L429 "no story unlock (M14)";
- P-M8 L17 and L382 "until story unlocks exist (M14)";
- TDD L3782 "(story unlock M14)";
- TDD L3885 "(M12)" for the export preset;
- P-M3 L43 "Decide before M19", L44 "Before M12 or M13".

TDD L2683 already uses the new number ("story unlock M15"). Under the new numbering, "M14" in these lines reads as
the current UX milestone, which in fact made all three abilities free.

### 3.3 M14's current state
- **Plan L3 (2026-11-07):** "in progress … Act I is not started".
- **RM L36:** "In progress (2026-11-07 to 08): … addendum 3 … are built and in final QA and review; not accepted
  (plan … §4–§4C)". It doesn't mention **§4D (2026-11-11)**.
- **RM M14 section (L682–685):** "R1–R20, E1–E13, and §4A". It leaves out §4B–§4D.
- **CL L52:** "M14 … is in progress (2026-11-07 …)". No addendum 4.
- **TDD:** L3870 "Built; in verification; not accepted"; L3882 (§4D) "Built; in verification". TDD §9 has as-built
  blocks for the base, addendum 2 (L3285) and addendum 3 (L3347). **There is no as-built block for addendum 4.**
- **P-M14 §5 records, in order:**
  - causes (L437);
  - ability values (L448), later superseded by §4B and §4C, **not marked**;
  - QA pass 1 (2026-11-08, L461);
  - addendum 2 as built (L472);
  - review of addendum 2 (L491);
  - QA pass 2 (L503);
  - A1 and N (L515);
  - addendum 3 integration (L564): "Full suite … 2132 cases, 42 failing, all in real-game `qa_*` suites … handed to
    the final QA agent for triage" (L571), and "Final QA and the independent review are running in parallel"
    (L573);
  - review of addendum 3 (L575).
- **Not recorded:**
  - the final QA result and the triage of the 42 failures;
  - any §4D build or QA record;
  - the owner's listening review;
  - the first-time-player test;
  - RM M14 "Done when" questions L691–697;
  - playtests with 3–5 people;
  - the time-to-build measurement.

---

## 4. Duplication

| Rule | Locations | Agree? |
|---|---|---|
| **Godot commands** (validator, gdUnit, `--import`) | CL L462–497; P-M14 §4B L223–227 (adds `-c -rd reports/<dir>`); TDD §11 L3696 points to CL; agents point to CL | Mostly. **P-M14 L224 hard-codes the machine path `C:\Users\umais\Tools\Godot\4.7.2\…`**, which CL L458–460 says belongs in the git-ignored `CLAUDE.local.md` (the plan is untracked but meant for commit) |
| **Save access only through `SaveManager`; tests use `user://test_saves/`** | CL L337–340, L405–417, L488; TDD §6; P-M6 L167–168; P-M14 L14, L235–236 | Agree |
| **Ad-hoc run data safety** | CL L409–412 (redirect `save_dir` and `settings_path`, or a renamed copy); CL L488 (same); CL L325–326 and L474 (every run hidden through `hidden_run.py`, sandbox APPDATA); CL L307–308 (the export is QA'd "from a renamed copy"); CL L471 ("Since M14 the production exe is never launched at all"); P-M13 H8 L83 ("QA of the exported build runs only in a renamed project copy") | **Partly conflict.** The M14 rule supersedes the renamed-copy route for the export, but CL L308 and P-M13 L83 still state it. See §5 |
| **Testing policy** | CL L419–437; TDD §11 rows reference it; P-M10 L3, P-M11 L4, P-M12 L5, P-M13 L4, P-M14 L5; agents: "Any new test must be shown to fail once by breaking the code on purpose" | Tension. The agents require a breakage check for every new test. The policy limits mutation to "critical new logic only" in an isolated copy, and P-M6 §4 says breakage happens "only in an isolated copy". The agents don't mention isolation |
| **Audio rules** | CL L285–298 (code), L383–400 (assets), L49–51 and L59–61 (state, said twice); RM L594–636; TDD §9 "Audio (M12)" L2928, §6.6 L1471, L3852–3860; P-M12 §2–3 | Agree. CL repeats the `candidate`/`--release` statement twice (L50–51, L59–61) |
| **Abilities and Blood** | CL L70–72, L245, L313–317; TDD L3347–3362, L3871–3873, L3881; P-M14 §4A, §4B F2, §4C G2–G3; RM L36 | CL agrees with §4C. The TDD and the RM keep unmarked pre-M14 text (§5) |
| **Autoload list** | CL L67–69; TDD §7 table L1507–1519 and "Built so far" L1521; `project.godot` | CL matches `project.godot` (11 plus DialogueManager, no `Vitals`). **The TDD doesn't** (§5) |
| **Bridge methods** | CL L20 (count), L205–209 (list); TDD §8.1 L1758; `systems/dialogue/story_bridge.gd` (13 `func`s) | Counts disagree (§5) |
| **Milestone status** | CL L8–61; RM L29–41 plus each section; TDD §13 header rows; plan status lines | Disagree for M11 (TDD), M12 (TDD), M13 (P-M13 and RM section vs CL and the RM table) and M14 (scope of the addenda) |
| **Pixel-art camera rules** | CL L342–346; TDD §2 L47, §2.2; agents (every override block) | Agree, except CL L346, which is stale (§5) |
| **Asset production methods** | CL L373–376; ASSET_LICENSES L9–11; PROVENANCE L15–25; P-M3 L64 | **Conflict.** CL lists four methods and omits `ai-pixel-map` and `ai-referenced` (§5) |
| **Deferred-to-full-game-review items** | CL L15–19, L28; RM L154, L186, L229, L288, L321, L353, L396, L441, L505; P-M4 L117, P-M5 L247, P-M6 L291, P-M7 L456, P-M8 L376 | Agree, but scattered across 15+ places with no single list |
| **Personal-data paths** | CL L202 (DM config under app_userdata), L407, L415–416; P-M14 L236 | Agree |
| **The dialogue addon's update check** | CL L200–203; TDD L3752, L3776; RM L274–276; P-M7 L448 | Agree |

---

## 5. Conflicts, and stale content not marked superseded

### 5.1 Saves, `Vitals` and Blood
| # | Location | Exact text | Current fact |
|---|---|---|---|
| 1 | TDD L1325 | "**`SAVE_VERSION` is 6** (M11). … version 6 (M11) adds `factions`." | `core/autoload/save_manager.gd:56` `const SAVE_VERSION := 7`; CL L62; TDD L971 and L3351 |
| 2 | TDD L3106 (M14 as-built header) | "No new save section and no `SAVE_VERSION` change" | Version 7 since addendum 3 (TDD L3351, same section) |
| 3 | TDD L1511 (autoload table) | "\| 4 \| `Vitals` \| `systems/combat/vitals_manager.gd` \| Adrian's Blood meter (0–100). **Built in M8**" | Removed in M14 (`project.godot` has no `Vitals`) |
| 4 | TDD L1521 | "**Built so far (M4–M12):** `EventBus`, `GameState`, `Quests`, `Vitals`, …" | No `Vitals`; not updated for M13 or M14 |
| 5 | TDD L1623–1633 | "**`Vitals`** (M8; …): **Adrian's Blood**, 0–100; a new game starts at 100" | Removed (L3353) |
| 6 | TDD L270 (folder table) | "… and the `Vitals` autoload's `vitals_manager.gd`" | File deleted (`systems/combat/` listing) |
| 7 | TDD L1200–1222 | "**Two kinds of Blood** … `vitals.blood` is **Adrian's meter**"; "Adrian's Blood is not in `game_state`: it is the `vitals` section (M8)" | `vitals` dropped by `6 → 7` |
| 8 | TDD L1236, L1258–1262, L1449–1450, L1601, L1679 | `vitals` → `/root/Vitals`; the `vitals` section rules; corruption rows; `Vitals.reset()` | Historical but present-tense, with no "removed in M14" marker |
| 9 | TDD L2681–2683, L2899 | Senses "only whole Blood is spent through `Vitals`"; HUD "Blood `Vitals.blood_changed`" | Senses free; HUD shows Health only (P-M14 G3, UI2) |
| 10 | TDD L3798–3801, L3872–3873, L3897 | M8 D6–D9 (Blood costs, +40 Blood, `Vitals`, `vitals` save); §4A "Blood Frenzy and Predatory Grasp as new nodes", "`feed_blood_gain`"; "the only M8 autoload, `Vitals`" | Superseded by L3881 (§4C); rows not marked |
| 11 | RM L337 | "the `Vitals` autoload with Adrian's Blood" | As built in M8; no M14 note |
| 12 | RM L400–401 | "both new and between `Vitals` and `SaveManager`" | — |
| 13 | RM L430–431 | "It is **not Adrian's Blood meter**, which M8 built in the `Vitals` autoload and saves in the `vitals` section." | — |
| 14 | P-M14 §5 L448–455 | "Blood Veil … 15 Blood, 1.6 s cooldown … Blood Frenzy … Predatory Grasp … Blood Bolt 20 Blood … feeding quay guard 35 Blood / 20 Health" | Superseded by §4B F2 (Veil free, 2.5 s) and §4C G2–G3 (three abilities, no Blood); not marked |
| 15 | PROVENANCE L247 | "the §4A addendum's ability art (Frenzy, Grasp, Bolt, …)" | Those files and "their 27 ledger rows were deleted" (P-M14 L566) |

### 5.2 Restart-test descriptions in CL (Commands)
| # | Location | Exact text | Current fact |
|---|---|---|---|
| 16 | CL L479 (M8) | "start the M7 quest, **spend Blood on a Blood Bolt** in the arena … checks **version 4 (3 in M8), Blood**, full Health" | Script header: "checks the current save_version and no `vitals` (Adrian's Blood and the Blood Bolt were removed in M14)"; the harness asserts `== 7` (`restart_harness_m8.gd:108`) |
| 17 | CL L480 (M9) | "checks version 4, phase, …" | `restart_harness_m9.gd:103` asserts version 7 |
| 18 | CL L481 (M10) | "a fresh start checks version 5" | `restart_harness_m10.gd:136` asserts version 7; its header comments L3 and L16 still say version 5 |
| 19 | CL Commands | No M14 restart row | `tests/m14/qa_restart/run_restart_test.py` exists; P-M14 L469 says `RESTART_TEST_M14 PASS` |

### 5.3 Status conflicts
| # | Location | Exact text | Conflicts with |
|---|---|---|---|
| 20 | P-M13 L3 | "**built and verified; not accepted by the owner yet**" | CL L53 "M13 (vertical slice): implementation accepted by the owner"; RM L35; P-M13 L152 "after accepting M13's implementation, 2026-11-04" |
| 21 | RM L639 | "**Status: built and verified; not accepted by the owner yet**" | RM L35, in the same file |
| 22 | TDD L3838 | M11: "**Built and verified; not accepted by the owner yet**" | TDD L3850; RM L501 (accepted 2026-11-03) |
| 23 | TDD L3851 | M12: "**Built; in verification; not accepted by the owner yet**" | CL L49, RM L595 (accepted 2026-11-04). No acceptance row in §13 |
| 24 | TDD L3816 | M9: "ready to close only after QA and mutation testing finish. **Accepted by the owner on 2026-11-02**" | Self-contradictory, but resolved by its last sentence |
| 25 | TDD L3815, L3827 | "M9, M10 not built"; "M10 not built" | Point-in-time statuses |
| 26 | TDD L3 | "Sections built so far are marked 'as built' (M2 … M9 the night cycle and the HQ)"; "Status: draft for owner review" | As-built blocks exist through M14 |
| 27 | RM L3 | "Version 0.1, 2026-11-01. Status: draft for owner review." | The RM is the owner-approved sequence (L25) |
| 28 | RM L36, L684 | "(plan … §4–§4C)"; "R1–R20, E1–E13, and §4A" | §4B–§4D exist; §4D is dated 2026-11-11 |
| 29 | RM L54 | "M1 … ✅ (this milestone)" | — |
| 30 | RM L21 | "Add estimates once the M3 outcome is known." | M3 has been closed since 2026-11-01; there are still no estimates |
| 31 | RM L244 | "QA was still writing this test when this was written." | The M6 restart test exists |
| 32 | RM L325–326, L364–365; P-M8 L3, L386–387 | "Q-59 (… open until M12 needs it)"; "Q-09 and Q-59 stay open"; "Q-09 is still open" | Q-09 decided 2026-11-02 (RM L376 notes it); Q-59 decided 2026-11-04 (CL L33; RM L670) |
| 33 | RM L346–347 | "all three abilities are available from the start until story unlocks exist (M14)" | M14 made Veil, Senses and Feeding free; Bolt and Shadow Step are removed |
| 34 | RM L509 | "`PoliticalConditionData` (13)" | 11 approved (RM L540; CL L40). Explained later in the same section, not at this line |
| 35 | RM L711 (M15 needs) | "Q-02, … Q-04, …" | Q-04 decided 2026-11-04 (RM L670) |
| 36 | TDD L3908 | "the recruit and political parts are still proposed" | Built in M10 and M11 |
| 37 | TDD L3893, L3894, L3898, L3900–3903, L3905–3906 | "Proposed" | Decided or built; no outcome note (unlike L3895–3897 and L3909, which have one) |
| 38 | P-M11 L3, P-M12 L6, P-M13 L5 | "M12 is not started"; "M13 is not started"; "M14 … is not started" | Point-in-time statuses |
| 39 | P-M11 known limitations | "(14 political effects, **13** political conditions, `INTEL_TIER_IN`)" | 11 approved (§5 closure L167) |

### 5.4 Rules and other content
| # | Location | Exact text | Conflicts with |
|---|---|---|---|
| 40 | RM L75 | "**Clean-up:** delete `tests/tech_trial/` before M4 starts" | CL L73–74 and TDD L3745 (M4 D14): kept until a milestone needs them gone (owner, 2026-11-01). The folder still exists |
| 41 | CL L346; TDD L3731 | "M4 must still validate the camera visually with real game assets in motion."; "implemented in M4, which must also validate it visually" | Deferred to the full-game review (CL L15–17; TDD L47) |
| 42 | CL L10–11 | "All six M3 asset files are `release-approved` … `check_ledgers --release` passes." | `--release` fails by design since M12 (CL L60–61, P-M12 L101, P-M13 L141) |
| 43 | CL L20 | "four methods in M5, eight since M7, ten since M10, eleven since M11" | `story_bridge.gd` has **13** (M14 added `talks_with` and `talked_recently`; CL L209 lists them) |
| 44 | TDD L1758–1759, L1787 | "four methods in M5, eight since M7" | 13 |
| 45 | CL L373–376 | "production method: `generative-ai`, `ai-assisted`, `procedural` or `human-made`" | D11 (2026-11-01) added `ai-pixel-map` (114 of 142 ledger rows); PROVENANCE L15–25 also has `ai-referenced` |
| 46 | CL L307–308 | "never launch the export from this project (shared user folder): QA runs it from a renamed copy." | CL L471: "**Since M14 the production exe is never launched at all**"; `hidden_run.py` refuses it |
| 47 | P-M13 H8 L83–84 | "**QA of the exported build runs only in a renamed project copy**" | Same as #46 |
| 48 | CL L464, L473, L476, L496, L497 | Commands that open a visible window: the editor `-e`; "Run a scene `& $env:GODOT_BIN --path . --scene …`" (no `--headless`); the M4 playthrough with `--gpu-index 0 --fixed-fps 60`; the M2 trial; the M3 art scene | CL L325–326: "**Every game run is headless, or hidden and silent through `tools/qa/hidden_run.py`.**" The table doesn't flag these rows as superseded or restricted |
| 49 | CL L470 | "**Run the game** `& $env:GODOT_BIN --path .`" (reads the real `settings.cfg` and `user://saves/`) | Same rule as #48 |
| 50 | CL L472 (header), `tools/build/export_owner_review.ps1` header | "Export the owner-review build (**M13**)" vs the script's "(M14)" | Minor |
| 51 | Agents (all 6) | "run it in Godot and say exactly how you verified it"; "there are no ADRs" | The M14 hidden-run rule (not mentioned); the planned ADR register |
| 52 | P-M14 L224 | `$env:GODOT_BIN = "C:\Users\umais\Tools\Godot\4.7.2\…"` | CL L458–460: machine-specific values live in `CLAUDE.local.md` |
| 53 | TDD L3726–3909 ordering | Rows L3883–3909 (2026-11-01) come after L3882 (2026-11-11) | The log isn't chronological |
| 54 | CL L33 (inside the M8 sentence) and CL L57 | Q-59 is recorded twice, both dated 2026-11-04 | Duplicate, not a conflict |
| 55 | P-M14 L476 | "`senses_drain.gd` unreferenced; deletion awaits approval" | Gone from `systems/abilities/`; removal assigned to A1 (L337) and done (L566). The L476 text isn't marked |

---

## 6. CLAUDE.md analysis

### 6.1 Size by section
| Section | Lines | Bytes | Share |
|---|---|---|---|
| Current state (no heading) | 81 | 7,777 | 14% |
| Collaboration workflow | 40 | 2,355 | 4% |
| Read before working | 14 | 896 | 2% |
| Genre and identity | 23 | 1,794 | 3% |
| Canon and design rules | 32 | 2,274 | 4% |
| **Code rules** | 161 | **13,995** | 26% |
| Assets | 53 | 4,248 | 8% |
| Personal saves | 14 | 1,033 | 2% |
| Testing policy | 19 | 1,604 | 3% |
| Verifying work | 9 | 446 | 1% |
| **Commands** | 62 | **16,907** | 31% |
| Keeping docs current, Git | 15 | 812 | 2% |
| **Total** | 523 | 54,141 | |

The single "Rebuild the demo locations" row (L475) is about 2,000 bytes.

### 6.2 Entry-point material vs reference detail
| Keep in the entry point (hard rules, routing) | Move to a linked document (no hard rule lost if a one-line rule plus a link stays) |
|---|---|
| Game identity: L3–6, plus a 3–5 line current-state pointer to the RM or milestone register | **L8–61, the milestone history:** acceptance dates, Q-decision narrative and the M12/M13 caveats. They belong in the milestone and decision registers. Keep "current milestone: see RM" and the 3–4 live constraints (save version 7, no Blood meter, no Act I) |
| Collaboration workflow L82–120 (owner policy) | The autoload list L67–69: move to the TDD §7 system reference (it drifts; see TDD #3–4) |
| Read before working L122–135 | **Code rules per milestone, L204–326** (dialogue, quest, combat, night, recruitment, factions, audio, slice, M14). Mostly system reference. Each block holds 1–3 hard invariants to keep as a one-line rule with a link: never call an autoload from dialogue; consent only through `RecruitmentFlow`; no story effect may reach consent; politics only at dawn and no randomness; no digit in player-facing political text; `main.tscn` defaults unchanged; `flag_slice_active` gating; builder exports stable |
| Genre and identity L136–157; canon fixed points L159–189 | **Commands L462–497:** a full command reference with per-milestone restart-test prose. Keep the validator, the unit tests, `--import` after a dialogue edit, `hidden_run.py` and "every run is hidden" in CL; move the rest to a `docs/` commands reference |
| General code rules L193–203, L327–341 (saves only through `SaveManager`, no `class_name` equal to the autoload, `.uid` files, input actions) | Runner noise notes L501–507 (reference) |
| Pixel-art rules L342–345 (drop L346) | AI-art policy detail L366–382: keep the bans; move the process to the Art Bible §10–11, which it already cites |
| Assets: $0, no downloads except audio, ledgers before commit (L354–356, L383–391, L401–402) | — |
| Personal saves L405–417; testing policy L419–436; Verifying L438–445; Keeping docs current; Git | The backup path L415–416 is machine-specific; it could go to `CLAUDE.local.md` |

### 6.3 Out-of-date statements in CL
- L10–11: `check_ledgers --release` passes (#42).
- L20: bridge count "eleven since M11" (#43).
- L52–53: the order (M14 is stated before M13); "authorized 2026-11-04" is the only date given for M13, with no
  acceptance date; no addendum 4.
- L346: M4 must validate the camera (#41).
- L373–376: production methods (#45).
- L307–308: renamed-copy export QA (#46).
- L464, L470, L473, L476, L496–497: visible-window commands (#48–49).
- L479–481: restart-test descriptions with versions 4, 3 and 5 and the Blood Bolt (#16–18).
- L472 vs the script: M13 vs M14 labels (#50).
- Missing: the M14 restart test row (#19); the M14 synthesised-audio tools (`tools/audio/make_m14_*.gd`); the
  `tools/content/build_m11_content.gd` and `build_m13_slice.gd` builders; `tools/art/make_board_surface.gd`.

---

## 7. Known issues and debt already recorded (seed list)

| # | Issue | Kind | Location(s) |
|---|---|---|---|
| K1 | Scripts over about 300 lines: `night_cycle.gd` (~430 → ~520 → ~508) | Debt, carried forward by the owner | RM L420, L463, L466, L543; P-M9 L187; P-M10 L150, L171; P-M11 limits |
| K2 | `roster_manager.gd` ~570 lines | Debt (owner) | RM L463, L466; P-M10 L150 |
| K3 | Direct `Roster` autoload coupling (`WorldView`, `ConsequenceRunner`) | Debt (owner) | RM L464, L467; P-M10 L151 |
| K4 | No real-game scenario for a failed turning or a betrayal | Debt (owner) | RM L467–468; P-M10 L153 |
| K5 | `factions_section.gd` ~490, factions lint ~476, `debug_menu.gd` ~377 | Accepted limitation | RM L542–543; TDD L3848 |
| K6 | M8 script sizes: `enemy.gd`, `save_manager.gd`, `debug_menu.gd`, `player.gd` | Accepted | RM L363; P-M8 L400 |
| K7 | M7 script sizes: `game_state.gd`, `save_manager.gd`, `debug_menu.gd`, `journal.gd`, `build_demo.gd` (744) | Accepted | P-M7 L454 |
| K8 | M12: `audio_manager.gd` ~371, the builder and the lint over 300 | Script-size note, carried forward | P-M12 L103; CL L51 |
| K9 | M13: `build_demo.gd`, `build_m11_content.gd`, `build_slice.gd`, `enemy.gd`, `build_m13_slice.gd`, `title_screen.gd`, `player.gd` "and others" | Accepted, no refactor | P-M13 L149–151 |
| K10 | M14: `journal.gd` 513, `journal_view.gd` 317, `ability_page.gd` 322, `gravenholm_map.gd` ~330; "Fifteen scripts are over 300 lines (listed by the review)", but **the list isn't in the docs** | Info | P-M14 L489, L582 |
| K11 | Political dawn-report text hard-coded in rule classes | Accepted (M11) | RM L544; P-M11 limits |
| K12 | Informants and double agents are state only; `SET_STANDING` is unvalidated; the replacement figure reuses the vulnerability text; no `WarResolver` | Limitation | RM L544–546; P-M11 limits |
| K13 | Draven's balance: monitor it; change it only on evidence | Owner instruction | CL L41–42; RM L532–533 |
| K14 | DM v4.1.0 leak noise on `--import`; `_unlink()` workaround; re-spike v4.2.x | Known issue | TDD L3750–3752; CL L20, L504–507; P-M5 L231–233 |
| K15 | DM update check is per machine; other machines need it set | Setup risk | P-M7 L449–451; CL L200–203 |
| K16 | All third-party audio is `candidate`; `check_ledgers --release` fails by design | Open approval | CL L49–51, L59–61; RM L34, L617; P-M12 L101 |
| K17 | Every M13 and M14 asset is `candidate`: 135 `candidate` rows in ASSET_LICENSES; PROVENANCE sections L166–382 | Open approval | ASSET_LICENSES; PROVENANCE |
| K18 | 5 assets flagged `uncertain: review` (procedural audio and the board surface) | Steam classification | PROVENANCE L53–57; RM L744 |
| K19 | One placeholder: the gas lamp | Placeholder | P-M12 L84, L101–102; ASSET_LICENSES (`placeholder`) |
| K20 | Deferred to the full-game review: camera visual check, physical controller, movement feel (56 px/s), NPC readability, font, the box's position, combat readability by a playtester, and the translucent off-palette cone | Deferred acceptance | P-M4 L117; RM L154, L186, L321–323, L353–357; P-M8 L376, L399 |
| K21 | M3 future work: mirrored baked lighting, thin Senses contrast, occluders, placeholder font, coat hem, deleting the disposable test scenes | Future work | P-M3 L514–520; RM L102; P-M4 L106 |
| K22 | M9's main verification risk: the save and money paths, not mutation-tested (22 mutants not run) | Accepted risk | RM L392–395; P-M9 L170–181 |
| K23 | Flaky real-time waits in the M8 arena QA under host suspension | Test flakiness | P-M11 L109 |
| K24 | M14: 42 failing real-game `qa_*` cases at integration, handed to final QA; no result recorded | **Open** | P-M14 L571 |
| K25 | M14 N open items: the quay door isn't gated; the empty board doesn't point to Hanne; `qa_start` needs J2's page; `qa2_feed_test` expects the removed hints | **Open** | P-M14 L558–562 |
| K26 | M14 H8: the Blood reserve has no source or use in the slice. Owner decision needed: keep it with a narrative frame, or replace it | **Open owner decision** | P-M14 L390–401 |
| K27 | Whether the tallyman and loader should be feedable | **Open owner decision** | P-M14 L495 |
| K28 | A willing donor | Owner's decision, not taken | P-M14 L192 |
| K29 | No genuine version-6 slice fixture; the 6 → 7 Hanne step is proven on made-up data | Accepted | P-M14 L582 |
| K30 | `HintGrasp` node and `hint_grasp` id now teach the Veil; `State.ABILITY` unreachable but kept | Accepted | P-M14 L548, L581–582 |
| K31 | Addendum-2-era saves lack visited, read and hint flags | Accepted | P-M14 L500 |
| K32 | The letter at the desk stays a dialogue reading, an exception to G5 | Accepted | P-M14 L579 |
| K33 | Synthesised M14 sounds not listened to; old swishes and heartbeat still on disk | Open | P-M14 L476 |
| K34 | M13 limitations: length estimated, not measured; the loud/quiet gap; the same notoriety for every method; expressions drawn but only the default shown; unused props | Limitation (for M14) | P-M13 L144–151 |
| K35 | The first-time-player test, playtests with 3–5 people, the listening review, and the RM M14 "Done when" questions | Open M14 gates | RM L684–701; P-M13 L144; CL L58–59 |
| K36 | M13 export shares the project's user folder, so Continue lists the owner's demo saves | Limitation, mitigated by the owner-review build | P-M13 L149, L152–163 |
| K37 | M6/M7 save limitations: abandoned load, DST offset, no delete-save, a refused save deleted on the next save, fsync best-effort | Accepted | P-M6 L274–297; P-M7 L447–448 |
| K38 | No commits since M3: all M4–M14 work exists only on disk; snapshot `R:\repos\bas-archive\snapshots\2026-11-08_m14c_midwork\`; archive `R:\repos\bas-archive\m14-removed-abilities\` | **Data-loss risk** | P-M14 L269–271, L526–528; `git status` (273 paths) |
| K39 | `SaveEnvelope` header comment shows version 1; restart-harness header comments are stale (M10 "version 5") | Doc debt | P-M7 L452–453; `tests/m10/qa_restart/restart_harness_m10.gd` L3, L16 |
| K40 | M10 full-regression count isn't in the docs ("final numbers in the handoff") | Evidence gap | P-M10 L119 |

---

## 8. Missing information the knowledge base will need

| # | Gap |
|---|---|
| G1 | **No source-of-truth hierarchy** across CL, the RM, the TDD and the plans. CL, the RM table and the plan headers each restate milestone status, and they disagree (#20–23). Nothing says which wins |
| G2 | **No controlled status vocabulary** for decisions (§13 uses 10+ phrasings), milestones ("complete", "accepted", "implementation accepted", "built and verified") or assets (backticked vs plain values) |
| G3 | **No global decision ids.** Plan ids collide (§2.2). §13 has no id column, so a row can only be cited by date and text. "Superseded by" or "Outcome" notes exist on only 6 rows (L3849, L3895–3897, L3899, L3909) |
| G4 | **No owner-acceptance record** separate from implementation status: no acceptance date for M1 or M13 (only implied at P-M13 L152); no §13 acceptance rows for M12 or M13; no field for "accepted on automated evidence" vs played |
| G5 | **The owner briefs aren't in the repo.** Plans cite "Owner's brief: 'M7 Acceptance and M8 Handoff — Combat System'" (P-M8 L3), "the owner's 14 criteria (brief §8)" (P-M14 L26) and "the owner's 12 points" (L256). The acceptance criteria for M14 can't be traced without them |
| G6 | **The efficiency policy (2026-11-08)** and the **testing-efficiency directive (M9)** are referenced but their text isn't recorded. The parallel-work rules (P-M6 §4) never reached CL |
| G7 | **No requirements traceability.** P-M14 R1–R20 map to E- and F-ids in prose only. The RM "Done when" items have no link to tests. The 14 and 12 owner acceptance criteria aren't listed |
| G8 | **No known-issues register.** About 40 items sit in 15+ plan and RM sections (§7). The "deferred to the full-game review" list isn't consolidated |
| G9 | **No current-state system reference** separate from history. The TDD's autoload table, save-section shapes, bridge list, input map and abilities are layered milestone by milestone ("As built (M8)" … "As used in M14"), and some layers are stale (§5.1). The current input map after M14 isn't in one place |
| G10 | **No addendum 4 as-built section** in the TDD §9, and no §4D record in P-M14 §5 (only TDD L3882) |
| G11 | **No test-suite inventory or regression definition.** Which folders are the full regression and which are disposable (`tech_trial`, `art_scene`, `m4_playthrough`) isn't recorded together. There is no list of restart tests with their PASS lines (M11 and M12 say "at the top of the script") |
| G12 | **No tools reference.** The commands table covers most tools, but not `make_m14_*` audio, `build_m11_content.gd`, `build_m13_slice.gd` or `make_board_surface.gd` |
| G13 | **No backup and commit register.** Snapshot and archive locations live only in P-M14. Git holds M1–M3 only, and there is no recorded plan for when M4–M14 get committed |
| G14 | **Agent governance.** The agent files predate M12–M14 rules: hidden or silent runs, personal saves, `settings_path`, risk-based testing, isolated-copy breakage. They also assert "there are no ADRs". Briefs carry the rules today (P-M14 §4B "Shared context"), but nothing records which rules every brief must carry |
| G15 | **No classification note for code-synthesised audio** (M14 `make_m14_*`, `procedural`, `uncertain: review`) against CL L389, "No AI-generated audio … without a separate owner decision". The ledger rows exist; no owner ruling is recorded in the documents audited here |
| G16 | **No glossary** of process terms: "full-game review", "complete-game review", "owner-review build", "acceptance on automated evidence", "lead", agent letters |
| G17 | **P-M1 and P-M2 don't exist.** M2's acceptance evidence lives only in TDD §2 and RM L64 |
| G18 | **Machine-specific data in tracked or meant-for-commit files:** P-M14 L224 (the Godot path), CL L202, L407, L415 (user paths). There is no rule for which paths may appear in docs |

---

## 9. Inventory

### 9.1 `tests/` (314 `*_test.gd` suites)
| Folder | Suites | `qa_*` suites | Restart test | Fixtures | Notes |
|---|---|---|---|---|---|
| `art/` | 7 | 0 | — | — | Art-tool tests |
| `art_scene/` | 0 | — | — | — | Disposable M3 scene (D14) |
| `tech_trial/` | 0 | — | — | — | Disposable M2 trial (D14) |
| `m4/` | 12 | 2 | — | yes | — |
| `m4_playthrough/` | 0 | — | — | — | Scripted playthrough plus Python analysers and `window_capture.ps1` |
| `m5/` | 16 | 2 | — | yes | Dialogue lint |
| `m6/` | 14 | 1 | yes | yes | — |
| `m7/` | 25 | 2 | yes | yes; 3 genuine M6 saves | Quest lint |
| `m8/` | 27 | 4 | yes | yes; 4 genuine M7 saves | — |
| `m9/` | 28 | 5 | yes | yes; 4 genuine M8 saves | Operation lint |
| `m10/` | 21 | 3 | yes | yes; 3 genuine M9 saves | Recruit lint, consent guard |
| `m11/` | 23 | 3 | yes | yes; 4 genuine M10 saves | Factions lint, balance helper |
| `m12/` | 17 | 4 | yes | yes | Audio lint |
| `m13/` | 25 | 7 | yes | yes | — |
| `m14/` | 98 | 9 (+ `qa2_*`) | yes | yes | Not in CL Commands |
| `tools/` | 0 | — | — | — | `validate_project.gd` |
| root | 1 | — | — | — | `project_settings_test.gd` |

Genuine fixtures cover save versions 1–5 (M6–M10 saves). There are no genuine M11, M12 or M13 save fixtures, so no
genuine version-6 fixture exists (P-M14 L582).

### 9.2 `tools/` (purpose from the header comments)
| Tool | Purpose |
|---|---|
| `art/art_check.gd`, `check_asset.gd` | Validate a sprite, sheet or tile against Art Bible rules |
| `art/art_convert.gd`, `convert_reference.gd` | Reference image → palette-locked sprite |
| `art/art_ledger.gd`, `check_ledgers.gd` | Check ASSET_LICENSES and PROVENANCE (and `--release`) |
| `art/art_palette.gd`, `make_swatch.gd` | Master palette from `.gpl`; regenerate the swatch |
| `art/art_pixel_map.gd`, `render_pixel_map.gd` | Text pixel maps → PNG |
| `art/art_readability.gd` | Readability against a real capture |
| `art/art_cli.gd` | Shared CLI helpers |
| `art/make_board_surface.gd` | M14 G6 board cork tile |
| `audio/asset_credits.gd`, `make_credits.gd` | `assets/CREDITS.md` from the licence ledger |
| `audio/make_placeholder_sounds.gd` | M12 procedural placeholders |
| `audio/make_m14_ability_sounds.gd`, `make_m14_awareness_sounds.gd`, `make_m14_combat_sounds.gd`, `make_m14_feed_sounds.gd` | M14 synthesised sounds (§4B F4/F9, §4C G4/G8, §4D H5/H6) |
| `build/export_windows.ps1` | Production export (M13 H8) |
| `build/export_owner_review.ps1` | Owner-review export (header says M14; CL says M13) |
| `content/build_m11_content.gd` | M11 politics content |
| `content/build_m12_audio.gd` | `AudioContent` |
| `content/build_m13_slice.gd` | Slice politics content (called by the M11 builder) |
| `qa/hidden_run.py` | Run Godot on a hidden desktop, silent and sandboxed (M14) |
| `world/build_demo.gd` (+ `build_demo_combat.gd`, `build_demo_hq.gd`, `build_slice.gd`, `build_slice_docks.gd`, `build_slice_warehouse.gd`) | The all-or-nothing world builder and its sub-builders |
| `world/slice_texts.gd` | Every player-facing string the slice builders write (M14) |
