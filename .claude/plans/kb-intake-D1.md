# KB intake: agent D1 (decisions and canon)

Append-only. One item per line: location · finding · suggested register. Line numbers are the working tree on
2026-11-11, after D1's edits. "Needs owner decision" items quote both sides; D1 did not pick a side.

## Needs owner decision (conflicts D1 did not resolve)
- HQ identity · GDD §11.1 l.1344 "One HQ location, acquired in Act I (for example an abandoned chapel, theatre or distillery; to be decided)" and l.1359 "a one-room demo HQ with no building identity (still to be decided)" vs NB §3 l.267 `[PROPOSED]` "The HQ is a rented upper room above a chandler's in Lowtown" (also NB l.99; quest_slice l.414, l.433) · ISSUES (owner decision; both sides are proposals, so the owner picks at the M14 review)
- Seraphina's state milestone · GDD l.773 "deferred until her M10 state design (Q-53)", GDD l.936 "Seraphina conditions to M10", DIALOGUE template l.77 "deferred until her M10 state design" vs GDD l.2056 "Seraphina's reactions wait for her state (M16)" and quest_slice l.133 "(Seraphina, M16)"; GDD §18 (M10 row) says it is "designed in TDD §10, not built" · ISSUES (owner decision on when it is built; the M10 wording comes from the owner's Q-53 brief)
- Town council's district · GDD §4.1 l.254 "Old Town: the cathedral, the town council, the newspaper office…" vs NB §1 l.80 "The Heights | Mansions, the town council, the bank, the opera house" and l.94 "The Heights: mansions, the council…" (NB l.203 Veyr members "sit on the town council") · ISSUES (owner decision; all `[PROPOSED]`)
- Garrison Quarter and Scholars' Hill contents · GDD l.258 "the barracks, the fort, the watch house", l.257 Scholars' Hill "the hospital" (also AB §6.1) vs NB l.81 "Town watch, barracks, fighting pits", l.82 "University, observatory, asylum" (no hospital) · ISSUES (owner decision; proposals)
- Expression portraits and budgets (the "eight vs thirteen") · AB §11.4 l.1025 "Thirteen expression portraits" and §5.3 l.266 "The Factor, Ida, Hanne and Bram now exceed their tiers … the budget is the owner's to confirm or raise" vs AB §13 l.1058 "eight expression portraits" and "the Factor and Hanne exceed their tier budgets" · ISSUES (count: verify against `assets/` and the ledger, D3/D4; budget: owner decision)
- Factor's office position · dlg_slice_factor l.32 "His office above the counting-room" and dlg_slice_quay_and_hq l.13 "Upstairs, nights" vs quest_slice l.510 "the office is on the warehouse floor" · ISSUES (the dialogue files are the source of the words; verify the built `.dialogue` text, then owner review of slice canon at M14)
- D12 licence rule status · OB-2026-11-01-the-following-remaining-m3-decisions-are-approved (20:54 UTC) "D12: CC0 preferred; CC-BY and OGA-BY accepted …" approved vs OB-2026-11-01-we-have-now-approved-the-final-m3-planning-decisions (21:14 UTC) "D11, D12 and Q-52 remain open as documented"; AB l.618 still `[PROPOSED] (owner decision D12 in the M3 plan)`; GDD §18 l.2308 "D11, D12 and Q-52 stay open". D11 was later decided (ADR-0007); D12's status is not stated anywhere after that · ISSUES (owner decision; the two briefs disagree with each other)
- Blood Veil absorbing Shadow Step · recorded "for the owner's M14 review" (GDD §18 2026-11-07); no owner statement approves the absorption itself (ADR-0018) · ISSUES (owner confirmation at M14)
- Final ability count and progression for the full game · GDD §9 l.986 "The final count and how Adrian gains them stay open"; addendum 3 scopes three abilities to "the current M14 playable slice"; Dominate (GDD §9 table) is not addressed by any addendum · ISSUES (open owner decision; candidate for a new Q-id)
- Q-23 "needed by" · GDD §17 Production "Before M13 (scope gate M14 at the latest)": M13 is accepted and M14 in progress; tagged stale · ISSUES (owner sets a new "needed by")
- Q-20 and reading documents · Q-20 says "no … item use"; M14's `DOCUMENT` kind is opened and read from the journal. D1 recorded it as an amendment by M14 implementation of the owner's items 12–13 and addendum 3 §3; whether reading counts as "item use" is not stated · ISSUES (owner confirmation)
- Q-01 "needed by" · GDD §17 l.2263 "Act II writing (M16)" vs NB §11 l.794 "Act II–III writing" · ISSUES (minor; owner or lead picks one)

## Stale text outside D1's files
- `docs/quests/slice_world_hooks.md` l.16–17, l.127–144 · actions `blood_bolt`, `blood_frenzy`, `predatory_grasp` and hints hint_grasp, blood_bolt, blood_low still read as current (quest_slice l.572–574 says they are out of play) · lead (no owner for `docs/quests/` in plan §5)
- `docs/quests/quest_slice_factors_books.md` l.506–507 · plan §4A notebook adds Frenzy and Grasp and "Blood Veil costs Blood"; reversed at l.571–572, not marked at l.506 · lead
- `docs/quests/quest_slice_factors_books.md` l.428–429 · "not yet in GDD §17 or Narrative Bible §5, §11" is now false (Q-04, Q-37, Q-59 recorded) · lead
- `docs/templates/QUEST_DESIGN_TEMPLATE.md` l.7, `EXAMPLE_DRAVEN_WAREHOUSE.md` l.19 · "Templates: <T1–T4>" while the slice uses T5 · lead
- `.claude/agents/*.md` · "there are no ADRs" is now false (docs/decisions/) · lead
- TDD §13 and CLAUDE.md · "M4 must still validate the camera visually" contradicts the owner's M4 acceptance (ADR-0006) · D4 / lead
- GDD §18 l.2375 ("Shadow Step brought into M8") "until story unlocks exist (M14)" uses the pre-2026-11-03 numbering (now M15); left as history, not tagged · D4 glossary (old/new numbering note)

## Decision-record gaps
- Q-19's owner decision (2026-11-02) has no archived brief; the register cites GDD §17/§18 only · ISSUES (evidence gap; leave unless the owner supplies it)
- M10 acceptance date · OB-2026-11-03-m10-handoff-reviewed-… received 2026-11-03 03:08 UTC; Roadmap and M10 plan date it 2026-11-02 · D4 (MILESTONES.md: note the UTC difference, don't change the date)
- OB ids carry the UTC date; the project's documents use the local date (several "2026-11-02" briefs record 2026-11-01 decisions) · lead (AUTHORITY.md or the owner-brief README could say so once)
- AB tag definitions · AB l.10–13: what validates a remaining `[PROPOSED]` art standard after M3 is not stated; AB l.86 uses a non-standard `[DECIDED]` tag · lead (AUTHORITY.md tag list) / ISSUES
- NB §10 order · F-53 is listed before F-52 (cosmetic; D1 did not reorder canon rows) · ISSUES (low)
- AB internal numbers · palette "about 48 colours" (l.95) vs `gravenholm.gpl` "51 colours" (l.787); HUD "122×36" (l.581) vs "122×51" (l.990) · ISSUES (low; verify against the files)
- AB l.990 "a heart and a blood drop with thin bars" (addendum 2) predates the Blood decision; whether the HUD still shows a blood drop is not checked by D1 · D2/D3 (UI and HUD sheet, against the code)
- Blood reserve future · addendum 4 §8 asks to explain or simplify it, or propose removal; GDD §11 now carries a superseded note · ISSUES (open owner decision; matches audit B K26)
