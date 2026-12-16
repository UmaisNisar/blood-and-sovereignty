# Known issues and open decisions

Authority: index of known bugs, UX problems, technical and documentation debt, art concerns, unapproved assets,
proposed content, open decisions, deferred features, external dependencies and accepted limitations. The sources
linked on each row win on any disagreement; open Q-xx questions live in
[GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions) and the [decision register](../decisions/README.md).
Status: current. Last reviewed: 2026-11-11.
Sources: [audit B §7](../../.claude/plans/kb-audit-b.md#7-known-issues-and-debt-already-recorded-seed-list),
[audit A §5–§7](../../.claude/plans/kb-audit-a.md#5-conflicts-and-contradictions),
[M14 plan §4B–§5](../../.claude/plans/m14-ux-redesign.md#5-record), the milestone plans' "known limitations" sections,
the [owner briefs](../owner-briefs/README.md), and the agents' intake files (see "Intake merged" at the end).

## How to use this register
- **Ids** are `ISS-NNN`, never reused or renumbered. Gaps in the numbering leave room inside each group.
- **Status** uses the issue vocabulary of [AUTHORITY.md §4](../governance/AUTHORITY.md#4-status-and-provenance-words):
  Open · In progress · Fixed (awaiting verification) · Verified · Accepted limitation · Deferred · Rejected.
  Writing an issue down never closes it. "Accepted limitation" says who accepted it: *owner* (an owner brief or an
  owner acceptance that listed it) or *lead* (a lead or review decision the owner has not confirmed).
- **Category:** bug · UX · debt · art · unapproved asset · proposed content · open decision · deferred feature ·
  external dependency · accepted limitation.
- **Priority:** **P1** blocks M14 acceptance or a release, or risks data or canon; **P2** decide or fix before the
  milestone that needs it; **P3** low, fix when the area is next touched.
- **Milestone:** where it was found → where it must be settled.
- **Owner?** "Yes" when only the owner can settle it ([GOVERNANCE.md](../governance/GOVERNANCE.md)).
- **Source shorthand:** B-K*n* = audit B §7 row K*n*; B-#*n* = audit B §5 row *n*; A-C*n*, A-S*n*, A-M*n* = audit A
  §5, §6, §7 rows; M14 §x = the [M14 plan](../../.claude/plans/m14-ux-redesign.md).

## 1. Project safety and process

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-001 | **No commits since M3.** Git holds 4 commits (M1–M3 and one docs commit); all M4–M14 work, 13 of 15 plans and `.claude/agents/` exist only on disk. A backup outside the repo exists (`R:\repos\bas-archive\snapshots\2026-11-08_m14c_midwork\`), not a commit. The M14 plan recommends the owner authorise a commit at M14 acceptance | open decision | P1 | Open | everything | M4 → M14 | Yes (commit authorisation) | B-K38, M14 §5 "A1 and N" |
| ISS-002 | Machine-specific paths in files meant for commit: the Godot path in the M14 plan §4B, user paths in `CLAUDE.md`. `CLAUDE.md` says machine values belong in the git-ignored `CLAUDE.local.md` | debt | P3 | Open | docs | M14 | No | B-#52, audit B G18 |
| ISS-003 | The six agent files predate the M12–M14 rules (hidden and silent runs, personal saves, `settings_path`, risk-based testing, isolated-copy breakage) and say "there are no ADRs" | debt | P2 | Open | `.claude/agents/` | M14 | No | B-#51, audit B G14 |
| ISS-004 | `CLAUDE.md` command rows open visible windows (the editor, "Run the game", "Run a scene", the M4 playthrough, the M2 and M3 scenes) and still describe export QA "from a renamed copy", against the M14 rule that every run is headless or hidden and silent and the production exe is never launched. Related: `CLAUDE.md` "Verifying work" reads as a visible run, and its renamed-copy route for ad-hoc runs is superseded by `hidden_run.py` (D3-06, D3-07); the `export_windows.ps1` header still says QA runs the build in a renamed copy (D3-02); the M14 plan §4A input table still lists Bolt, Grasp and Frenzy keys (D3-05) | debt | P2 | Open | commands, QA | M14 | No | B-#46–#49; P-M13 H8 |
| ISS-005 | `CLAUDE.md` restart-test descriptions are stale (versions 3, 4 and 5, "spend Blood on a Blood Bolt") and there is no M14 restart row, although `tests/m14/qa_restart/` exists | debt | P3 | Open | commands, tests | M14 | No | B-#16–#19 |
| ISS-006 | Stale header comments in code: `SaveEnvelope` shows version 1; `tests/m10/qa_restart/restart_harness_m10.gd` L3 and L16 say version 5 (it asserts 7); also `tests/m9/qa_restart/run_restart_test.py` L1 ("version 4"), `tests/m11/qa_restart/run_restart_test.py` L1, L7 and `restart_harness_m11.gd` L3, L17 ("version 6") (D3-04) | debt | P3 | Open | save, tests | M7, M10 | No | B-K39 |
| ISS-007 | Bridge method count is stale: `CLAUDE.md` L20 says "eleven since M11", the TDD §8.1 "eight since M7"; addendum 4 brought it to 13 (TDD §13, 2026-11-11). The TDD lines are now marked; `CLAUDE.md` is the lead's | debt | P3 | In progress | dialogue | M14 | No | B-#43, B-#44 |
| ISS-008 | Owner briefs sent before the 2026-11-01 session or through other channels are not archived; where a plan quotes one, the plan is the only record. Q-19's owner decision (2026-11-02) has no archived brief; the register cites GDD §17 and §18 only (D1) | accepted limitation | P3 | Accepted limitation (lead) | docs | M1–M14 | No | [owner-briefs README](../owner-briefs/README.md) |
| ISS-009 | Plan-local ids collide across plans (E1–E13 in M10 and M14; F, G, H series; D1–D14 in M4–M6; agent letters next to decision letters). Mitigated by the rule to cite them qualified ("M14 plan §4D H7") | accepted limitation | P3 | Accepted limitation (lead) | docs | M3–M14 | No | audit B §2.2, A-M19 |

## 2. Testing and evidence

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-010 | **42 failing real-game `qa_*` cases** at the addendum-3 integration run (2,132 cases); handed to the final QA agent to triage as harness drift or product bug. The triage result is not recorded. **Result (2026-11-11):** all 42 were stale tests, none a product bug; each fixed in its driver or suite; the 12 acceptance points pass in `tests/m14/qa3_*` | bug | P1 | Verified | QA harness, slice | M14 → M14 | No | B-K24; [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) |
| ISS-011 | The M14 full regression at milestone completion is not yet recorded (the testing policy requires one). **Done 2026-11-11:** 2,202 cases, 5 stale tests fixed, re-run 29/29; validator 839/0. The record does not say whether the restart tests and `check_kb` ran in it (ISS-125) | debt | P1 | Verified | all suites | M14 → M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) |
| ISS-012 | No genuine version-6 slice save fixture: the `6 → 7` Hanne step is proven only on made-up data | accepted limitation | P2 | Accepted limitation (lead, M14 review) | save | M14 | No | B-K29, M14 §5 "review of addendum 3" |
| ISS-013 | No genuine M11, M12 or M13 save fixtures exist (genuine fixtures cover versions 1–5) | debt | P2 | Open | save tests | M11–M13 | No | audit B §9.1 |
| ISS-014 | The M10 full-regression count is not in the docs ("final numbers in the handoff") | debt | P3 | Open | evidence | M10 | No | B-K40 |
| ISS-015 | Real-time waits in the M8 arena QA flake under host suspension (2 failures in the M11 full run) | debt | P3 | Open | tests/m8 | M8, M11 | No | B-K23, P-M11 §4 |
| ISS-016 | M9's save and money paths are not mutation-tested: 22 planned mutants were not run (listed in the M9 plan §6). Unit-, fixture- and restart-tested | accepted limitation | P2 | Accepted limitation (owner, [OB-2026-11-02 M9 mutation](../owner-briefs/OB-2026-11-02-m9-mutation-testing-results-reviewed-and-accepted.md)) | save, HQ | M9 | No | B-K22 |
| ISS-017 | The agent files require every new test to be broken once on purpose; the testing policy limits mutation to critical logic in an isolated copy, and the M6 parallel-work rules allow breakage only in an isolated copy | debt | P3 | Open | process | M10–M14 | No | audit B §4 "Testing policy" |
| ISS-018 | No test-suite inventory or regression definition (which folders are the full regression, which are disposable, the restart tests and their PASS lines) | debt | P2 | In progress (D3, TESTING_POLICY) | tests | all | No | audit B G11 |
| ISS-019 | `qa_start` "notebook names real keys" needed J2's page; `qa2_feed_test` still expected the removed hints (N's open items). The stale tests were fixed and the 2,202-case regression passed (2026-11-11) | bug | P2 | Verified | tests/m13, tests/m14 | M14 | No | B-K25, M14 §5 "A1 and N" |

## 3. M14: open product items

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-020 | The quay door is not gated: the player can leave the HQ without planning | UX | P2 | Open | slice, guidance | M14 | No | B-K25, M14 §5 "A1 and N" |
| ISS-021 | The empty board says "Nothing to play tonight." without pointing to Hanne. Lead fix (QA S3): the empty board now names the next objective | UX | P2 | Fixed (awaiting verification) | HQ board | M14 | No | B-K25; [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) |
| ISS-022 | **The HQ Blood reserve's future** (addendum 4 H8). It starts at 20, only the demo's restock operation fills it, only turning spends it, and no slice recruit can be turned, so in the slice it is a number with no source and no use. Lead action: hidden wherever nothing can use it (`ReserveUse.in_play`). Owner choice: keep it for turning with a narrative frame, or replace the turning cost with a story requirement and remove it | open decision | P1 | Open | HQ, recruitment, turning | M14 | **Yes** | B-K26, M14 §4D "Lead findings, H8"; [addendum 4 §8](../owner-briefs/OB-2026-11-11-m14-addendum-4-living-characters-cinematic-personality-world.md) |
| ISS-023 | Whether the warehouse tallyman and loader should be feedable | open decision | P2 | Open | feeding, slice | M14 | **Yes** | B-K27, M14 §5 "review of addendum 2" |
| ISS-024 | A willing donor (a feeding source that is not a hostile) is the owner's decision; none was added | open decision | P3 | Open | feeding, Civilian Harm | M14 | **Yes** | B-K28, M14 §4B F5 |
| ISS-025 | The quay lookout planned in M14 §4B F5 was not built: the yard guards' 400 px alarm would pull it into the gate fight | accepted limitation | P3 | Accepted limitation (lead) | slice population | M14 | No | M14 §5 "addendum 2 as built" |
| ISS-026 | Expression budget: the Factor, Ida, Hanne and Bram exceed their tier budgets (key figure 3, recruit 4, minor named NPC 1–2) because the slice's lines use the faces; "the owner's to confirm or raise" | open decision | P2 | Open | portraits, art | M14 | **Yes** | [Art Bible §5.3](../ART_BIBLE.md#53-portraits-proposed); A-M17 |
| ISS-027 | Expression portrait counts disagree inside the Art Bible: §11.4 says thirteen, the change log row says eight | debt | P3 | Open (D1 owns the AB) | docs | M14 | No | A-C17 |
| ISS-028 | **Both off-shift dockhands share one character id**, `char_slice_dockhand` (`tools/world/build_slice_docks.gd` L206–207). Conversation memory counts `talks_<character id>` and witnessing sets `flag_seen_*_<character id>`, so the two would share one count and one set of flags | bug | P2 | Open | NPCs, dialogue memory, reactivity | M14 | No | lead's D4 brief; [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) (open list); verified in code |
| ISS-029 | Stagger arms-out frames aren't drawn (M14 handoff open list). The stagger reads through a code-driven whole-pixel lean (`actors/enemies/enemy_stagger_look.gd`) | art | P2 | Open | enemies | M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11); M14 §4D H6 |
| ISS-030 | The Factor's back-stair door doesn't open: his walk to the back stair is StoryExit's, and StoryExit has no door (`tools/world/build_slice_warehouse.gd` L141, L415, L428–431) | art | P3 | Open | warehouse, the Factor's exit | M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11); D2 intake |
| ISS-031 | Art pass-2 limitations: the captives are still close to one template, and the seamstress's bundle reads as a box. Pass 2 varied build and height for the four principals and redrew the expressions ([Art Bible §11.4](../ART_BIBLE.md#114-as-built-m14-the-redesigns-art)) | art | P3 | Open | characters | M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) |
| ISS-032 | Synthesised M14 sounds (`tools/audio/make_m14_*.gd`: claw, feeding, abilities, awareness) have not been listened to; the old swishes and the fast heartbeat are no longer played but remain on disk | unapproved asset | P1 | Open | audio | M14 | **Yes** (listening) | B-K33, M14 §5 "addendum 2 as built" |
| ISS-033 | Code-synthesised audio (`procedural`) has no classification ruling against the rule "no AI-generated audio without a separate owner decision" | open decision | P2 | Open | audio, licensing | M12–M14 | **Yes** | audit B G15 |
| ISS-034 | Scripts over about 300 lines added in M14: `journal.gd` 513, `journal_view.gd` 317, `ability_page.gd` 322, `gravenholm_map.gd` about 330; the review counted fifteen, but its list is not in the docs. D3 measured on 2026-11-11: `operations_board.gd` 536, `night_cycle.gd` 512, `factions_section.gd` 509, `guidance_director.gd` 480, `guidance_card.gd` 408, `title_screen.gd` 398, `debug_menu.gd` 391, `audio_manager.gd` 386, `audio_settings_screen.gd` 350, `faction_manager.gd` 345, `audio_director.gd` 341, `roster_manager.gd` 580, `game_state.gd` 417, `save_manager.gd` 408; builders `build_demo.gd` 927, `build_slice.gd` 765, `build_m11_content.gd` 536, `build_m13_slice.gd` 412 (D3-22) | debt | P3 | Open | UI | M14 | No | B-K10 |
| ISS-035 | The hint zone keeps node `HintGrasp` and id `hint_grasp` but teaches the Veil; an addendum-2 save that saw the old Grasp hint won't see the Veil hint | accepted limitation | P3 | Accepted limitation (lead, M14 review) | guidance | M14 | No | B-K30 |
| ISS-036 | Player `State.ABILITY` can no longer be reached; kept for the enum's stability | accepted limitation | P3 | Accepted limitation (lead, M14 review) | player | M14 | No | B-K30 |
| ISS-037 | A version-6 save from before addendum 2 has no visited, read or hint flags: the map may miss a visited place, every note shows as new, early hints may show again | accepted limitation | P3 | Accepted limitation (lead, M14 review) | save, journal, map | M14 | No | B-K31 |
| ISS-038 | The letter at the desk stays a dialogue reading, an exception to M14 §4C G5's "one document presentation" | accepted limitation | P3 | Accepted limitation (lead, M14 review) | documents | M14 | No | B-K32 |
| ISS-039 | **Proposed characters awaiting the owner's review:** the Factor (Anselm Wyck, Q-50 delegated draft), Ida Kessel, Hanne and Bram Toller, the quay contact, the lamplighter, the fishwife, two dockhands, the warehouse crew, five captives, the quay guards and hold keepers. All `[PROPOSED]` | proposed content | P1 | Open | narrative, art | M13 → M14 | **Yes** | A §3.3; [OB-2026-11-04 five decisions](../owner-briefs/OB-2026-11-04-all-five-decisions.md) |
| ISS-040 | Proposed canon added for the warehouse motive (M14 §4C G7): Adrian pays quay informants; the letter came via Hanne; the contact counts "five or six"; Hanne knows Adrian; the letter may be bait; Adrian's editor spiked his story. All `[PROPOSED]` | proposed content | P2 | Open | narrative | M14 | **Yes** | M14 §5 "A1 and N" |
| ISS-041 | The larger town vision (addendum 4 H9): districts, the central square and the map's new places are `[PROPOSED]` design only; the town is not built in M14 | proposed content | P2 | Open | world, map | M14 → M15+ | **Yes** | [GDD §4.1](../GAME_DESIGN_DOCUMENT.md#41-the-town-vision-owner-m14-addendum-4-2026-11-11); [Art Bible §6.1](../ART_BIBLE.md#61-gravenholm-as-a-town-proposed-m14-plan-4d-h9-narrative-bible-1-a-town-not-a-stage) |
| ISS-042 | All M14 numbers (Veil distance and 2.5 s cooldown, feeding duration, notice timings, awareness ranges) are `[PROPOSED]` tuning; feel is the owner's judgement | proposed content | P2 | Open | abilities, UI | M14 | **Yes** (feel) | M14 §4C G4; TDD §9 "The UX redesign (M14)" |

## 4. M14 owner gates (open until the owner acts)

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-045 | **The first-time-player test** by a person unfamiliar with the game (deferred from M13; required by the M14 brief §8: "Automated testing cannot substitute for that") | deferred feature | P1 | Open | whole slice | M13 → M14 | **Yes** | [M14 brief §8](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md); B-K35 |
| ISS-046 | Playtests with 3–5 people, the time the slice took to build, and the Roadmap's five M14 "Done when" questions are not recorded | deferred feature | P1 | Open | scope | M14 | **Yes** | [Roadmap M14](../ROADMAP.md#m14-scope-review-hands-on-evaluation-and-redesign); B-K35 |
| ISS-047 | **The owner's listening review**: every third-party audio file stays `candidate` until it; `check_ledgers --release` fails by design until then | unapproved asset | P1 | Open | audio | M12 → M14 | **Yes** | B-K16; [OB-2026-11-04 M12 closure](../owner-briefs/OB-2026-11-04-m12-handoff-reviewed-i-approve-m12-for-closure.md) |
| ISS-048 | **Every M13 and M14 asset is `candidate`** (135 `candidate` rows in `assets/ASSET_LICENSES.md`); release builds include only `release-approved` assets | unapproved asset | P1 | Open | art, audio, release | M13 → M14 / M18 | **Yes** | B-K17 |
| ISS-049 | The M14 consolidated handoff (with its efficiency summary and the list of assets and creative decisions awaiting the owner) is pending | debt | P1 | Open | M14 | M14 | No | [M14 brief §10](../owner-briefs/OB-2026-11-08-m14-owner-feedback-ux-redesign-and-vertical-slice-improvemen.md); [efficiency brief §6](../owner-briefs/OB-2026-11-08-m14-process-improvement-token-and-agent-efficiency.md) |

## 5. Assets and licensing

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-050 | Five assets are flagged `uncertain: review` for Steam classification (procedural audio and the board surface) | open decision | P2 | Open | licensing | M12–M14 → M18 | **Yes** | B-K18; `assets/PROVENANCE.md` |
| ISS-051 | One placeholder asset: the gas lamp | art | P3 | Open | audio | M12 | No | B-K19 |
| ISS-052 | `assets/PROVENANCE.md` still describes the §4A ability art (Frenzy, Grasp, Bolt); those files and their 27 ledger rows were deleted | debt | P3 | Open | provenance | M14 | No | B-#15 |
| ISS-053 | `CLAUDE.md` lists four production methods and omits `ai-pixel-map` (114 of 142 ledger rows) and `ai-referenced` | debt | P3 | Open | docs | M3 | No | B-#45 |
| ISS-054 | `CLAUDE.md` L10–11 says `check_ledgers --release` passes; it fails by design since M12 | debt | P3 | Open | docs | M12 | No | B-#42 |
| ISS-055 | D12 (licence tolerance for third-party assets) has no recorded status: the GDD log says open, the Art Bible says `[PROPOSED]`. The two owner briefs disagree: [OB-2026-11-01 remaining M3 decisions](../owner-briefs/OB-2026-11-01-the-following-remaining-m3-decisions-are-approved.md) (20:54 UTC) approves D12, and [OB-2026-11-01 final M3 planning](../owner-briefs/OB-2026-11-01-we-have-now-approved-the-final-m3-planning-decisions.md) (21:14 UTC) says D11, D12 and Q-52 remain open (D1) | open decision | P2 | Open | licensing | M3 → before more third-party use | **Yes** | A-C31 |
| ISS-056 | `export_presets.cfg` does not exclude `assets/placeholder/` (it holds the gas-lamp placeholder audio), although the TDD §13 row of 2026-11-01 says the export preset excludes it. `check_ledgers --release` still fails on the placeholder. More generally there is no release asset filter: the presets exclude folders, not `candidate` assets, so `check_ledgers --release` is the only gate (D3-11) | bug | P2 | Open | export, licensing | M13 → M18 | No | found by D4, 2026-11-11 (`export_presets.cfg` `exclude_filter`) |

## 6. Deferred to the full-game review (owner, M4 onwards)

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-060 | Visual check of the whole-pixel camera with real art in motion | deferred feature | P2 | Deferred (owner) | camera | M4 → full-game review | **Yes** | [OB-2026-11-02 M4 acceptance](../owner-briefs/OB-2026-11-02-m4-acceptance-decision.md) |
| ISS-061 | Physical-controller testing | deferred feature | P2 | Deferred (owner) | input | M4 → full-game review | **Yes** | same; M5–M8 acceptances |
| ISS-062 | Final movement feel (56 px/s walk is the lead's choice) and gameplay feel | deferred feature | P2 | Deferred (owner) | movement | M4 → full-game review | **Yes** | same |
| ISS-063 | NPC visual readability, final NPC art, portraits, the final font, the dialogue box's position | deferred feature | P2 | Deferred (owner) | UI, art | M5 → full-game review | **Yes** | [OB-2026-11-02 M5 acceptance](../owner-briefs/OB-2026-11-02-m5-acceptance-and-m6-handoff-saving-system.md) |
| ISS-064 | M8 "Done when": "a playtester other than the developer finds the combat readable" is not assessed | deferred feature | P2 | Deferred (owner) | combat | M8 → full-game review | **Yes** | [OB-2026-11-02 M8 acceptance](../owner-briefs/OB-2026-11-02-m8-acceptance-decision.md) |
| ISS-065 | The translucent sight cone blends off-palette pixels (an art-review item) | art | P3 | Deferred (art review) | enemies | M8 | No | P-M8 §6 |
| ISS-066 | M3 future work: mirrored baked-in lighting, thin Enhanced Senses contrast margins, production light occluders, the placeholder font, coat-hem animation | deferred feature | P3 | Deferred | art | M3 | No | B-K21; P-M3 §11.5 |
| ISS-067 | The disposable M2 and M3 scenes (`tests/tech_trial/`, `tests/art_scene/`) are kept until a milestone needs them gone (M4 D14); the Roadmap's M2 "delete before M4" line is now marked superseded. Deleting them needs authorisation. Their scenes (and `tests/m4_playthrough/`) open windows and haven't been run through `hidden_run.py` since M14 (D3-12) | debt | P3 | Deferred | tests | M2–M4 | Yes (delete) | B-#40 |

## 7. Limitations carried from accepted milestones (M4–M13)

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-070 | Dialogue Manager v4.1.0: leak noise on `--import`; the `DialogueSession._unlink()` workaround; re-spike at v4.2.x once mature. Keep the dependency (owner, M5) | external dependency | P2 | Open | dialogue | M5 → later | No | B-K14; [OB-2026-11-02 M5](../owner-briefs/OB-2026-11-02-m5-acceptance-and-m6-handoff-saving-system.md) |
| ISS-071 | The Dialogue Manager's update check is set per machine; another machine must set it again | external dependency | P3 | Open | setup | M7 | No | B-K15 |
| ISS-072 | Save limitations: an abandoned load, the DST offset, no delete-save, a refused save deleted on the next save, `fsync` best-effort | accepted limitation | P3 | Accepted limitation (owner, with M6/M7) | save | M6, M7 | No | B-K37; P-M6 §5.3; P-M7 §6.3 |
| ISS-073 | `night_cycle.gd` over the ~300-line guideline (about 430, then about 508) | debt | P3 | Accepted limitation (owner: carry forward, reassess when next modified) | night cycle | M9 → | No | B-K1; [OB-2026-11-03 M10](../owner-briefs/OB-2026-11-03-m10-handoff-reviewed-i-approve-m10-for-closure-subject-to-tw.md) |
| ISS-074 | `roster_manager.gd` about 570 lines | debt | P3 | Accepted limitation (owner, same) | recruitment | M10 → | No | B-K2 |
| ISS-075 | `WorldView` and `ConsequenceRunner` find the `Roster` autoload directly | debt | P3 | Accepted limitation (owner, same) | recruitment | M10 → | No | B-K3 |
| ISS-076 | No real-game scenario for a failed turning or a betrayal | debt | P2 | Accepted limitation (owner, same) | recruitment | M10 → | No | B-K4 |
| ISS-077 | Script sizes over ~300 lines accepted in M7, M8, M11, M12 and M13 (`game_state.gd`, `save_manager.gd`, `debug_menu.gd`, `journal.gd`, `build_demo.gd`, `enemy.gd`, `player.gd`, `factions_section.gd`, the factions lint, `audio_manager.gd`, the slice builders, `title_screen.gd` and others) | debt | P3 | Accepted limitation (owner, with each milestone) | several | M7–M13 | No | B-K5–K9 |
| ISS-078 | The political dawn-report text is hard-coded in the rule classes, not content | debt | P3 | Accepted limitation (owner, M11) | family simulation | M11 | No | B-K11 |
| ISS-079 | Informants and double agents exist only as state an effect sets; `SET_STANDING` is unvalidated; a replacement figure reuses the original's vulnerability text | accepted limitation | P3 | Accepted limitation (owner, M11) | family simulation | M11 → M16 | No | B-K12 |
| ISS-080 | `WarResolver` and war modifiers are not built | deferred feature | P2 | Deferred | finale | M11 → M17 | No | Roadmap M11 "Not in M11" |
| ISS-081 | Draven starts isolated: monitor its balance; change the start only on evidence and a separate design decision | open decision | P3 | Open (watch) | family simulation | M11 → | **Yes** (if changed) | B-K13 |
| ISS-082 | M9: after 3 refused trips to the HQ, dawn runs where Adrian stands; the save checks don't compare sections | accepted limitation | P3 | Accepted limitation (owner, M9) | night cycle | M9 | No | Roadmap M9 |
| ISS-083 | M10: `choice_recorded` comes after the quest fail checks (one change late; no content relies on it) | accepted limitation | P3 | Accepted limitation (owner, M10) | quests | M10 | No | Roadmap M10 |
| ISS-084 | M8: only the guard's takedown is a real stealth feed in the demo; loading while dead shows the defeated look for about 0.3 s; the corridor stores tuning as instance overrides | accepted limitation | P3 | Accepted limitation (owner, M8) | combat | M8 | No | Roadmap M8 |
| ISS-085 | M12: MP3 loops may gap at the seam; no captions until M18; no demo place is uncanny, so that music is unheard in play | accepted limitation | P3 | Accepted limitation (owner, M12) | audio | M12 → M18 | No | Roadmap M12 |
| ISS-086 | M13: the slice's length is estimated, not measured; an alarm followed by a feed counts as "sneak"; notoriety is the same for every method; the frame's tracing happens after the slice ends | accepted limitation | P2 | Open (for the M14 review) | slice | M13 → M14 | **Yes** | B-K34; P-M13 §5 |
| ISS-087 | M13 review, accepted: Ida's promise isn't recorded by the fail-forward assignments; a save restored in its last 120 s skips first light | accepted limitation | P3 | Accepted limitation (lead, M13 review) | slice, night | M13 | No | P-M13 §5 "Review" |
| ISS-088 | The production export shares the project's user folder (its Continue would list the owner's saves). Mitigated by the isolated owner-review build; since M14 the production exe is never launched | accepted limitation | P2 | Accepted limitation (mitigated) | export, save | M13 | No | B-K36; [OB-2026-11-04 M13](../owner-briefs/OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte.md) |
| ISS-089 | Earlier limitations of M4, M5, M6 and M7 not repeated here | accepted limitation | P3 | Accepted limitation (owner) | — | M4–M7 | No | P-M4 §5.3, P-M5 §5.3, P-M6 §5.3, P-M7 §6.3 |

## 8. Design and documentation reconciliation

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-090 | Q-19 (light stealth: "no noise system, no body hiding") vs addendum 3 (guards notice bodies, missing partners and noises; an investigating state). Amended by owner instruction; the GDD and decision register record the amendment | debt | P2 | In progress (D1) | stealth | M14 | No (owner instructed) | A-C8; plan kb-governance §6 |
| ISS-091 | Q-20 ("evidence and key items only") vs the M14 DOCUMENT item kind. Amended by owner instruction (addendum 3). Whether reading a document counts as "item use" (which Q-20 excludes) is not stated (D1) | debt | P2 | In progress (D1) | items, journal | M14 | Yes (confirmation) | A-C14 |
| ISS-092 | Superseded design text still reads as current in the GDD, NB, AB and quest notes (the Blood meter, hold-to-feed, Bolt, Grasp, Frenzy, the objective tracker, Q-04/Q-37/Q-62 copies, headers) | debt | P2 | In progress (D1) | design docs | M14 | No | A §5–§6 |
| ISS-093 | Stale technical text in the TDD and Roadmap (save version 6, `Vitals`, the autoload table, Blood sections, M11–M13 status rows, headers) | debt | P2 | Fixed (awaiting verification) (D4, 2026-11-11) | TDD, Roadmap | M8–M14 | No | B §5 |
| ISS-094 | Milestone numbers written before 2026-11-03 read as current ("story unlocks (M14)", "(M12)" for the export, "before M19"). Left as written by the owner's roadmap instruction; the mapping is in the [milestone register](MILESTONES.md#old-to-new-numbering) | accepted limitation | P3 | Accepted limitation (owner instruction) | docs | M1–M11 | No | audit B §3.2 |
| ISS-095 | HQ identity: GDD §11.1 "an abandoned chapel, theatre or distillery; to be decided" vs the Narrative Bible's `[PROPOSED]` upper room above a chandler's in Lowtown | open decision | P2 | Open | HQ, narrative | M13 → M15 | **Yes** | A-C21 |
| ISS-096 | The Factor's office: dialogue drafts say "above the counting-room" / "Upstairs"; the quest note says the office is on the warehouse floor | proposed content | P3 | Open | slice | M13 | No | A-C22 |
| ISS-097 | District contents disagree (the town council in Old Town or the Heights; the hospital's district; the fighting pits; whether the Vale home is on the map); now also bears on the town vision (H9). The new GDD §4.1 Old Town list repeats the council conflict; `content/world/gravenholm_map.tres` puts `place_council` in `dist_heights`, as the NB does (D2) | open decision | P3 | Open | world | M15 | **Yes** | A-C6b–C6d |
| ISS-098 | Dominate is still in the proposed ability set (GDD §9) and is not addressed by the M14 addenda | open decision | P2 | Open | abilities | M15 | **Yes** | A-M14 |
| ISS-099 | **Adrian's final ability set and progression**: the M14 abilities are available from the start for testing only ("not a decision that Adrian canonically possesses all these powers"); how and when he gains them is open, with no Q-id | open decision | P1 | Open | abilities, story | M14 → M15 | **Yes** | [ability addendum §8](../owner-briefs/OB-2026-11-08-m14-addendum-adrian-s-vampire-ability-set.md); A-M15 |
| ISS-100 | Missing design homes: save and load, NPC routines, settings and options, accessibility, a Health spec, the dawn report's structure, exploration mechanics, the Blood reserve's source | debt | P3 | In progress (system sheets D2/D3) | design docs | — | No | A-M4–M13 |
| ISS-101 | Rules referenced but undefined: the GDD's Infirmary ("turning is safer") vs authored turning results; "confidence" for recruits is not a stored value; war modifiers have no data definition | debt | P3 | Open | recruitment, finale | M10 → M17 | No | A-M16 |
| ISS-102 | The milestone status was restated in `CLAUDE.md`, the Roadmap table, the TDD log and plan headers, and they disagreed (M11–M13). The [milestone register](MILESTONES.md) is now the status index; the plan headers (P-M13 L3 and others) are not yet marked | debt | P3 | In progress | docs | M11–M14 | No | B-#20–#23 |

## 9. Open Q-xx questions (linked, not copied)

The text and options live in [GDD §17](../GAME_DESIGN_DOCUMENT.md#17-open-questions) and the
[decision register](../decisions/README.md). "Needed by" is from the [Roadmap](../ROADMAP.md#phase-4-main-story-production).

| Needed by | Open (O) or partly decided (P) |
|---|---|
| M15 (Act I) | Q-02, Q-03, Q-06, Q-08, Q-12, Q-13, Q-14, Q-50 (P: Act I key figures) |
| M16 (Act II) | Q-01, Q-11, Q-30, Q-32, Q-38, Q-39, Q-40, Q-50 (P: Act II key figures) |
| M17 (Act III and finale) | Q-07 |
| M18 (release) | Q-23 (P: date and commercial decision), Q-52 |


## 10. Added 2026-11-11: the M14 handoff's open list and the agents' intake

| Id | Description | Category | Pri. | Status | Affected | Milestone | Owner? | Source |
|---|---|---|---|---|---|---|---|---|
| ISS-104 | About 50 s of back-to-back notices at the start of the game | UX | P2 | Open | guidance, notices | M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) (QA S4) |
| ISS-105 | The quay townsfolk are far from the gate fight | UX | P3 | Open | slice population, reactivity | M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) |
| ISS-106 | Agent L passed its size budget in addendum 4 | debt | P3 | Open | process | M14 | No | [M14 plan §5](../../.claude/plans/m14-ux-redesign.md#record-addendum-4-built-reviewed-and-verified-2026-11-11) |
| ISS-107 | Seraphina's state milestone: GDD l.773 and l.936 and the dialogue template say M10 (from the owner's Q-53 brief); GDD l.2056 and the quest note say M16; GDD §18 says "designed in TDD §10, not built" | open decision | P3 | Open | Seraphina, dialogue | M10 → M16 | **Yes** | D1 intake; A-C15 |
| ISS-108 | Blood Veil absorbing Shadow Step was recorded "for the owner's M14 review"; no owner statement approves the absorption itself ([ADR-0018](../decisions/ADR-0018-blood-veil-absorbs-dash-and-shadow-step.md)) | open decision | P2 | Open | abilities | M14 | **Yes** (confirmation) | D1 intake |
| ISS-109 | Q-23's "needed by" ("Before M13 (scope gate M14 at the latest)") is stale; the owner sets a new one | open decision | P3 | Open | release | M14 → M18 | **Yes** | D1 intake; A-S24 |
| ISS-110 | Q-01's "needed by": GDD §17 says Act II writing (M16), NB §11 says Act II–III writing | debt | P3 | Open | narrative | M16 | No | D1 intake; A-C28 |
| ISS-111 | Stale text in `docs/quests/` and the templates: `slice_world_hooks.md` still lists the `blood_bolt`, `blood_frenzy`, `predatory_grasp` actions and their hints; `quest_slice_factors_books.md` l.506–507 (§4A notebook, "Blood Veil costs Blood") and l.428–429 ("not yet in GDD §17"); the templates' "Templates: <T1–T4>" while the slice uses T5. The 7 quest notes lacked the KB header; D4 added a one-line header to each (2026-11-11), the stale text itself is unmarked | debt | P3 | Open (no owner for `docs/quests/` in the KB plan) | docs | M13–M14 | No | D1 intake; D3-18; A-S33–S35, S40 |
| ISS-112 | Art Bible tags: what validates a remaining `[PROPOSED]` art standard after M3 is not stated; AB l.86 uses a non-standard `[DECIDED]` tag | debt | P3 | Open | docs | M3 | No | D1 intake |
| ISS-113 | NB §10 lists F-53 before F-52 (cosmetic; canon rows not reordered) | debt | P3 | Open | docs | — | No | D1 intake |
| ISS-114 | Art Bible numbers disagree: palette "about 48 colours" vs `gravenholm.gpl` 51; HUD "122×36" vs "122×51" | debt | P3 | Open | docs | M3, M8 | No | D1 intake; A-C16, A-C18 |
| ISS-115 | Art Bible l.990 "a heart and a blood drop with thin bars" (addendum 2) predates the Blood decision; whether the HUD still shows a blood drop is unchecked | debt | P3 | Open | UI | M14 | No | D1 intake |
| ISS-116 | GDD §9 text vs the code: Enhanced Senses persists through menus, dialogue and location changes (only the toggle, death or a load end it); nothing regenerates Health, the HQ included (a save point, dawn, a load and a respawn refill it; feeding raises it) | debt | P3 | Open (D1 owns the GDD) | abilities, Health | M14 | No | D2 intake |
| ISS-117 | Code and script comments that drifted: `core/main/respawn.gd` L8–9 (Blood kept); `world/components/story_exit.gd` L49 and `actors/npcs/npc.gd` L85 ("walks at about 90"; `max_speed` is 56); `npc.gd` L8–11 ("Only IDLE in M5"); `actors/player/player_melee.gd` L6 ("no attack frames"); `systems/combat/feedable.gd` L37 (points at superseded plan values); `systems/audio/audio_world_cues.gd` L15–16 ("Blood running out") | debt | P3 | Open | several | M14 | No | D2 intake; D3-03 |
| ISS-118 | The `KEY` item kind (`core/content/item_data.gd`) has no content | accepted limitation | P3 | Open (info) | items | M7 | No | D2 intake |
| ISS-119 | Blood Veil makes Adrian invulnerable but does not hide him from a guard's cone (worth stating for stealth design) | accepted limitation | P3 | Open (info) | abilities, stealth | M14 | No | D2 intake |
| ISS-120 | TDD §11 had no M13 or M14 rows, and its "manual play in the editor" row and "run in Godot" rule predated the hidden-run rule; now marked and pointed at TESTING_POLICY | debt | P3 | Fixed (awaiting verification) (D4) | docs | M13–M14 | No | D3-01 |
| ISS-121 | **Headless runs use the real `APPDATA`**, so `user://test_saves/`, `user://test_settings/` and Godot's logs land inside the game's normal user folder (beside, not in, the real saves). Consistent with the 2026-11-02 rule (isolated test directories) but not with the M14 plan §4B wording "Never touch %APPDATA%\Godot\app_userdata\Blood & Sovereignty". Candidate fix (unverified): a sandbox `APPDATA` for headless runs | open decision | P2 | Fixed (awaiting verification) | tests, data safety | M14 | **Yes** (or lead) | D3-08; TESTING_POLICY §4; **decided by the owner's fun brief §9 (2026-11-11): headless runs use a sandbox `APPDATA`** (TESTING_POLICY §4) |
| ISS-122 | The restart tests' `--window` option (M6–M13) opens a visible window, forbidden since M14; documented "never use" but still present | debt | P3 | Open | tests | M6–M13 | No | D3-09 |
| ISS-123 | `tools/qa/hidden_run.py` posts keyboard keys only (no gamepad, mouse or modifiers): real-game gamepad coverage is synthetic only | accepted limitation | P3 | Open | QA | M14 | No | D3-10 |
| ISS-124 | The full-regression definition in TESTING_POLICY §8 (validator, whole suite, every restart test, both ledger checks, `check_kb`) is Claude decided (delegated) and accepted by the lead; not yet logged in the decision register or the GOVERNANCE change log | debt | P3 | Open | process | — | No | D3-14, D3-25 |
| ISS-125 | The M14 record doesn't say whether the restart tests and `check_kb` ran in the 2,202-case regression | debt | P2 | Open | evidence | M14 | No | D3-27 |
| ISS-126 | The validator's exemptions (`docs/engine-reference/**`; the milestone check skipping `.claude/` and refs after a hyphen) need the lead's confirmation | debt | P3 | Open | tooling | — | No | D3-15 |
| ISS-128 | In the journal's Map tab the notebook's centre spine runs through the legend's last entry ("You are here"). Pre-existing (the §4E capture shows it too) | UX | P3 | Open | journal map | M14 | No | lead, §4F exe check |
| ISS-129 | **Do fed-on enemies survive?** Since M14 §4G (F1) a finished feed leaves the enemy pale and breathing (incapacitated), unlike a killed one. Canon doesn't say whether feeding kills (Q-09, Q-37). Removing the breath is one constant | open decision | P2 | Open | combat, feeding, canon | M14 | **Yes** | F1 report |
| ISS-130 | A Draven watch patrol on nights 2+ (humans of the law; Civilian Harm). Not built: Sable's replacement lookouts patrol instead (Claude decided, delegated) | open decision | P3 | Open | stealth, Civilian Harm | M14 | **Yes** | F4 report |
| ISS-131 | The night-4 coal lad has no sprite (every townsfolk sheet is an adult); he is a voice behind the boarded door, found with Senses. Needs a 32×32 child townsperson sheet | art | P3 | Open | night events | M14 | No | F4 report |
| ISS-132 | §4G's new `[PROPOSED]` story details need the owner's canon review: Sable pays Draven's watchman in pewter tags; the cart fetches people near the cathedral bells; a buyer in the Heights; the boat off the gate is bait; the unnamed collector, warden and coal lad; the mission's unnamed warden as a contact; the Factor recovers a blackmail loss from the quay; he paid his keepers in advance; Hanne lights a candle at the mission | canon review | P2 | Open | narrative | M14 | **Yes** | F2, F4, F5 reports |
| ISS-133 | The five new combat sounds (`hit_heavy`, `enemy_fall`, `enemy_strike`, `feed_break`, `veil_evade`) have not been listened to (no audio in runs); see ISS-032 | evidence | P3 | Open | audio | M14 | **Yes** (listening) | F1 report |
| ISS-134 | Lowtown is crowded on the map when every category shows (ring, pin, lead tag, safehouse badge, seal, people eye); the legend filters help | UX | P3 | Open | map | M14 | No | F3 report |
| ISS-135 | Size debt after §4G: `roster_manager.gd` about 750 lines, `roster_panel.gd` about 560, `enemy_visuals.gd` 558, `enemy.gd` 532, `guard.gd` about 475, `gravenholm_map.gd` about 370, `map_knowledge.gd` about 320 (aim 300) | debt | P3 | Open | code | M14 | No | agents' reports |
| ISS-127 | The Gravenholm map reads as a zoning diagram (hatching, block grid, generic buildings, disconnected water, competing layers); the owner asked for an illustrated whole-town map with a clear hierarchy ([brief](../owner-briefs/OB-2026-11-11-the-current-gravenholm-map-is-visually-unsatisfactory-i-want.md); [M14 plan §4E](../../.claude/plans/m14-ux-redesign.md#4e-the-illustrated-map-of-gravenholm-owner-2026-11-11)) | UX | P1 | Verified | map, journal, HQ | M14 | Yes (hands-on review; not owner accepted) | lead: the §4F game-world plate built (MC), reviewed (S2 slice-quay mismatch and S3 mask fragments fixed), 12 map suites 61/61, validator 843/0, exe map check on the owner-review build (journal and chart table). **Owner rejected the §4E plate (2026-11-11):** still a city-planning map, not a game-world map ([brief](../owner-briefs/OB-2026-11-11-i-am-rejecting-the-latest-map-redesign-it-is-an-improvem.md)); redone under [§4F](../../.claude/plans/m14-ux-redesign.md#4f-an-illustrated-game-world-map-not-a-city-plan-owner-2026-11-11). The §4E functionality checks (`qa5_map_test`) still pass |

## Needs owner decision

ISS-001 (commit authorisation), ISS-022 (the Blood reserve), ISS-023 (feedable tallyman and loader), ISS-024 (a
willing donor), ISS-026 (expression budgets), ISS-032 and ISS-047 (listening review), ISS-033 (synthesised audio
classification), ISS-039 (the proposed characters, including the Factor under Q-50), ISS-040 (the motive canon),
ISS-041 (the town vision), ISS-042 (M14 feel and tuning), ISS-045 (the first-time-player test), ISS-046 (playtests and
the "Done when" questions), ISS-048 (asset approvals), ISS-050 (Steam classification), ISS-055 (D12), ISS-060–ISS-064
(the full-game review), ISS-081 (Draven, only if changed), ISS-086 (the M13 slice limitations), ISS-095 (HQ
identity), ISS-091 (reading documents under Q-20), ISS-097 (district contents), ISS-098 (Dominate), ISS-099 (the final ability
set), ISS-107 (Seraphina's state milestone), ISS-108 (Blood Veil absorbing Shadow Step), ISS-109 (Q-23's date), ISS-129 (do fed-on enemies survive), ISS-130 (a Draven watch patrol), ISS-132 (§4G's proposed story details), ISS-133 (listening to the new sounds), ISS-127 (the §4F map: hands-on review, and its proposed geography and canon amendments: twin spires, the fountain over the old well, the moat as a promenade), and the open Q-xx in §9.
Before Act I (M15) the owner must also approve the improved slice ([M14](MILESTONES.md#m14-scope-review-hands-on-evaluation-and-redesign)).

## Intake merged

Merged by D4 on 2026-11-11 at about 10:25 EST. The lead merges anything appended after the times below.

| Intake file | Last modified (EST) | Merged into |
|---|---|---|
| [kb-intake-D1.md](../../.claude/plans/kb-intake-D1.md) | 2026-11-11 10:13 | ISS-008, ISS-055, ISS-091, ISS-095–ISS-099 (existing), ISS-107–ISS-115; the UTC-vs-local date note in [MILESTONES.md](MILESTONES.md#rules); the M4 camera line (already marked in the TDD §13) |
| [kb-intake-D2.md](../../.claude/plans/kb-intake-D2.md) | 2026-11-11 10:14 | ISS-010, ISS-030, ISS-097, ISS-116–ISS-119; the `loc_demo_hq` naming in the [glossary](GLOSSARY.md) |
| [kb-intake-D3.md](../../.claude/plans/kb-intake-D3.md) | 2026-11-11 10:15 | ISS-004, ISS-006, ISS-034, ISS-056, ISS-067, ISS-111, ISS-117, ISS-120–ISS-126; D3-17, D3-19 and D3-20 fixed in place (headers, the REQUIREMENTS status column, the anchor) |
