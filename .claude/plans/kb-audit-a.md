# KB audit A: design-side documents (read-only)

Auditor A, 2026-11-11. Scope: `docs/GAME_DESIGN_DOCUMENT.md` (GDD, 2,308 lines), `docs/NARRATIVE_BIBLE.md` (NB, 861),
`docs/ART_BIBLE.md` (AB, 1,209), `docs/quests/*.md` (7 files, 1,214), `docs/templates/*.md` (3 files, 531). Every file
was read in full. Line numbers are from the working tree on 2026-11-11. Nothing else was changed.

**Repository state (affects every claim below).** `git fetch` ran. Branch `development` is 1 commit ahead of
`origin/development`; last commit `ae14c42` (2026-11-01). All eight audited/related docs are **modified and uncommitted**
(`git diff --stat HEAD -- docs`: 4,972 insertions, 239 deletions) and `docs/quests/` is **untracked**. So everything
from M5 to M14 addendum 4 in these docs exists only in the working tree. There is no `origin/main`.

Abbreviations: ✔ = agrees, ✘ = disagrees, "marked" = the text itself flags the item as superseded/removed.

---

## 1. Per-document profile

### 1.1 GDD (`docs/GAME_DESIGN_DOCUMENT.md`)
Purpose: game design: identity, pillars, systems, romance, politics, scope, open questions and decision log.
Header (l.3): "Version 0.1, 2026-11-01. Status: draft for owner review." (stale: see §6).

| Line | Heading | Line | Heading |
|---|---|---|---|
| 11 | How to read this document | 920 | 9. Combat direction |
| 24 | 1. Game overview | 1112 | 10. Recruitment (10.1 l.1119 … 10.5 l.1193) |
| 51 | 1A. Genre and creative identity (1A.1–1A.5, l.61–144) | 1240 | 11. Faction progression (11.1 l.1268, 11.2 l.1291) |
| 174 | 2. Core pillars | 1300 | 12. Manipulation and the family simulation |
| 203 | 3. Story premise | 1302/1347/1370/1434 | 12.0 / 12.1 / 12.2 / 12.3 |
| 215 | 4. Setting (4.1 town vision l.230) | 1441 | 12.4 family sim (12.4.1 l.1443 … 12.4.8 l.1684) |
| 262 | 5. The four families | 1775/1833/1891/1977 | 12.5 key figures / 12.6 reputation / 12.7 moral weight / 12.8 guardrails |
| 279 | 6. Adrian Vale | 1999 | 13. Narrative structure |
| 298 | 7. Clara | 2037 | 14. Final war |
| 318 | 7A. Romance (7A.1–7A.6, l.329–460) | 2090 | 15. Visual direction |
| 503 | 8. Gameplay loops (8.1 l.505, 8.2 l.509, 8.3 l.568, 8.3a l.573, 8.4 l.577) | 2105 | 16. Scope (16.1 l.2109, 16.2 l.2129) |
| 663 | 8A. Dialogue and branching (8A.1–8A.9, l.688–897) | 2167 | 17. Open questions (Story 2174, Design 2194, Production 2201, Resolved 2207) |
| | | 2262 | 18. Decision log |

- **Tags** (l.13–17): `[ESTABLISHED]` 96 hits, `[PROPOSED]` 98, `[OPEN Q-xx]` only 2 inline uses (l.313, l.2025);
  `candidate` 15 (art status, borrowed from AB). Untagged categories used heavily: **"As built (M8…M14)"** blocks
  (≈30), "decided by the owner on …", "Superseded …", "Moot", "Removed in M14". As-built blocks repeatedly say
  "building the `[PROPOSED]` design doesn't make it established" (l.539, l.987). Consistency: tags are applied per
  bullet/table cell, often mixed in one paragraph (e.g. l.1231–1236, l.1817); as-built notes are the de facto status
  for anything implemented.
- **Authority claims:** NB is "story canon, source of truth" (l.6) and "authoritative for anything about story or
  characters" (l.19). §17 resolved table: "The decision is recorded in the section shown, which is authoritative"
  (l.2212), i.e. §17 is an index, not the record. §17 calls itself "the master list of unresolved questions" (l.2169).
- **Decision/change log:** §18 (l.2262–2308), 43 rows. §17 resolved table (l.2214–2258) holds decision texts.

### 1.2 NB (`docs/NARRATIVE_BIBLE.md`)
Purpose: story canon (world, families, characters, themes, writing rules, established facts, open mysteries).

| Line | Heading | Line | Heading |
|---|---|---|---|
| 6 | 0. How to read | 361 | 5. Clara Vale |
| 21 | 0A. Genre and creative identity | 413 | 5A. Seraphina |
| 47 | 1. Gravenholm (Established 49, Open 65, Proposed 69) | 586 | 6. Central conflict |
| 111 | 2. Vampire society (rules 133, proposed rules 148, establishment 159, guardrails 167) | 620 | 7. Themes |
| 187 | 3. The four families (Veyr 192, Draven 207, Morvane 222, Sable 235) | 648 | 8. Character-writing guidelines |
| 268 | 3A. The people of the slice | 692 | 9. Glossary |
| 291 | Relationships between families | 704 | 10. Established facts F-01–F-53 |
| 316 | 4. Adrian Vale | 766 | 11. Unresolved mysteries (sire 795) |
| | | 838 | 12. Change log |

- **Tags** (l.8–14): `[ESTABLISHED]` 73, `[PROPOSED]` 62, `[OPEN Q-xx]` 13 inline. Rule (l.16–17): an approved
  proposal is re-tagged, moved into §10 and logged in §12. Applied consistently for Q-04, Q-05/26, Q-09, Q-60 (F-47–F-53);
  **not** for decisions with no F-row (Q-16 deaths, Q-37, Q-57/58, Q-59; see §3). §3A and the M14 rows are all
  `[PROPOSED]`. Section-level "Established / Open / Proposed" sub-headings in §1, §2, §4, §5.
- **Authority claim** (l.3–4): "the single source of truth for story canon … If a summary elsewhere disagrees with this
  file, this file wins and the summary is fixed." §0 table: `[ESTABLISHED]` changeable "Only the project owner" (l.12).
- **Change log:** §12 (l.838–861), 20 rows, chronological, with a "By" column (Claude / owner decision recorded by
  Claude / "agent N").

### 1.3 AB (`docs/ART_BIBLE.md`)
Purpose: visual and audio standards, licensing and AI policy, asset pipeline, as-built art records.
Header (l.3): "Version 0.1, 2026-11-01. Status: draft for owner review." and l.9–10 "Nothing visual has been made yet."

| Line | Heading | Line | Heading |
|---|---|---|---|
| 14 | 1. Art direction | 389 | 8. Lighting and VFX (8.1 l.391, 8.2 l.426, 8.3 l.434) |
| 64 | 2. Technical canvas | 502 | 9. UI visual direction |
| 81 | 3. Colour palette (3.1–3.4, l.87–133) | 587 | 10. Licensing (AI policy l.621, process l.692) |
| 141 | 4. Pixel-art consistency (4.1–4.4) | 703 | 11. Asset pipeline (11.1 l.715, 11.2 l.772, 11.3 l.805, 11.4 l.856) |
| 213 | 5. Characters (5.1–5.4, l.215–264) | 1014 | 12. Review checklist |
| 302 | 6. Environments (6.1 town l.319) | 1033 | 13. Change log |
| 343 | 7. Animation | 1063 | 14. Audio direction (14.1–14.7, l.1067–1123) |

- **Tags** (l.5–7): `[ESTABLISHED]` 16 ("from the owner's brief"), `[PROPOSED]` 34 ("to be validated in the M3 art test"),
  `[OPEN Q-xx]` 3 (Q-11 l.127, Q-52 l.617). **Non-standard tag `[DECIDED]`** (l.74). Asset statuses `placeholder`,
  `candidate`, `release-approved` (l.695) are a second, per-asset status scheme (17 `candidate` hits).
- **Authority claims:** palette file `gravenholm.gpl` "is the single source" (l.770); GDD §15 defers "all specifics" to
  AB (GDD l.2100). Audio §14 is the detail target of GDD §1A.3a (GDD l.108).
- **Change log:** §13 (l.1033–1059), 23 rows, mostly newest-first but the M3 rows are out of order (l.1049–1052).
  §13 sits **before** §14, so audio changes are logged in a log that precedes the audio section.

### 1.4 Quests (`docs/quests/`)

| File | Lines | Purpose | Status line | Logs |
|---|---|---|---|---|
| `quest_slice_factors_books.md` | 596 | M13 slice quest note (17 fields), content contract, art list, lead decisions D1–D11 | `[PROPOSED] design note, 2026-11-04` (l.5) | "As built (M13)" l.471; M14 writing pass l.498; addendum 3 l.514; addendum 4 l.578 |
| `dlg_slice_factor.md` | 163 | Factor profile, `factor`, `watch_box` | `[PROPOSED]`, 2026-11-04 (l.3) | M14 rewrite l.144; addendum 3 l.157 |
| `dlg_slice_hold_and_ida.md` | 158 | `hold`, `ida`, `ida_dusk` | `[PROPOSED]` (l.3) | l.145, l.153 |
| `dlg_slice_quay_and_hq.md` | 111 | packet, Hanne, reunion, pay desk | `[PROPOSED]` (l.2) | l.93, l.105 |
| `slice_world_hooks.md` | 204 | world-node wiring ids for agent W | `[PROPOSED]` (l.5) | inline "M14" edits only |
| `quest_demo_broken_seal.md` | 183 | M7 non-canon demo quest | `[PROPOSED]`, non-canon (l.3) | none |
| `dlg_demo_ferryman_letter.md` | 99 | M7 demo dialogue | `[PROPOSED]`, non-canon (l.3) | none |

Authority: `slice_world_hooks.md` l.97 says `tools/world/slice_texts.gd` "is the source" of inspect lines; each dlg note
says "The dialogue file is now the source of the words; the lines quoted above are the M13 drafts" (e.g. dlg_slice_factor l.146).

### 1.5 Templates (`docs/templates/`)

| File | Lines | Status claim | Notes |
|---|---|---|---|
| `QUEST_DESIGN_TEMPLATE.md` | 181 | 17 fields `[ESTABLISHED]` (B-5), guidance `[PROPOSED]` (l.3–4) | adds owner rule G7 "Motive before choice" (l.22) |
| `DIALOGUE_DESIGN_TEMPLATE.md` | 105 | 8 fields `[ESTABLISHED]`, guidance `[PROPOSED]` (l.3–4) | adds owner rule G11 "Intent reads in the line" (l.28) |
| `EXAMPLE_DRAVEN_WAREHOUSE.md` | 245 | "Illustrative only … not canon" (l.3) | `_ex_` ids |

Authority: quest template l.26 "The Narrative Bible is the source of truth."

---

## 2. Decision inventory

### 2.1 Q-ids (all 62 exist; each appears exactly once as a §17 row)
Status key: **D** decided · **P** partly decided · **O** open · **M** moot · **S** superseded. "Date" is as stated; where
only the §17 preamble applies ("All decided by the owner on 2026-11-01, except …", l.2209) it is marked *(preamble)*.

| Q | Title | St. | Date | Decision / state (≤1 line) | §17 line | Other homes |
|---|---|---|---|---|---|---|
| 01 | Who turned Adrian | O | – | Constraint settled: sire ≠ Seraphina (2026-11-01); identity open | 2177 | NB 334, 773, 795 |
| 02 | Turning→Clara's death timeline | O | – | Proposal: playable prologue, Adrian hides | 2178 | GDD 313; NB 374 |
| 03 | Who killed Clara | O | – | Proposal: someone in a needed family | 2179 | GDD 313; NB 376 |
| 04 | Clara's death permanent? | D | 2026-11-04 | Yes, permanent (option A); twist may complicate, never reverse | 2218 | NB 367, F-53; GDD 313 still `[OPEN]` |
| 05 | Era | D | 2026-11-01 | The 1890s | 2216 | GDD 220; NB 55; AB 38; F-47 |
| 06 | Why "former" journalist | O | – | Proposal: fired for refusing to drop the story | 2180 | NB 335, 339 |
| 07 | Endings | O | – | Proposal: 3 + failure, epilogue cards | 2181 | GDD 2025; NB 616 |
| 08 | What humans know / hunters | O | – | Proposal: secret with rumours; no hunter faction | 2182 | NB 66 |
| 09 | Vampire rules | D | 2026-11-02 | Option B: sunlight (minutes), feeding, turning (can fail, never kills, never retried), transition | 2222 | GDD 981, 1194; NB 133; F-48–F-51 |
| 10 | Consent-only turning | D | 2026-11-01 *(§18 l.2298)* | Informed consent required; no forced-turning option | 2228 | GDD 1116, 1202; NB 607; F-41 |
| 11 | Faction name/symbol | O | – | Proposal: fixed name chosen in story | 2183 | AB 127; NB 700 (**absent from NB §11**) |
| 12 | Name of the truce | O | – | Working name "the Compact" | 2184 | NB 146, 160 |
| 13 | Clara's age/occupation | O | – | – | 2185 | NB 377 |
| 14 | Family leaders | O | – | – | 2186 | NB 303 |
| 15 | Romance options | D | 2026-11-01 *(§18 l.2296)* | One meaningful love interest; follow-ups Q-28–35 | 2229 | – |
| 16 | Recruit deaths outside finale | D | 2026-11-02 | Only story-flagged missions and finale; betrayal split to Q-60 | 2223 | GDD 1150 (no NB F-row) |
| 17 | Visible morality meter | D | 2026-11-01 *(§18 l.2301)* | None; internal systems reach player only narratively | 2230 | GDD 1892; F-43 |
| 18 | Calendar / time limit | D | 2026-11-02 | No calendar; night count only | 2225 | GDD 532 |
| 19 | Stealth depth | D | 2026-11-02 | Light stealth: patrols, cone+LOS, 3 alert states; no light/noise/body hiding | 2232 | GDD 604; **✘ addendum 3 (§5 C8)** |
| 20 | Inventory scope | D | 2026-11-02 (lead, owner-confirmed same day) | Evidence and key items only, held or not; GIVE/TAKE_ITEM | 2231 | GDD 741, 809; templates; **✘ DOCUMENT kind (C18)** |
| 21 | Fail forward | D | 2026-11-02 | Authored consequences; no hidden random failure | 2226 | GDD 625 |
| 22 | Art source / AI policy | D (3 revisions) | 2026-11-01 | $0 AI-assisted pipeline, per-asset approval, provenance ledger, Steam disclosure | 2233 | AB 589–700, 705; §18 l.2304–2307 |
| 23 | Release date / commercial decision | P | 2026-11-01 (part) | Solo, $0, Steam possible; date and firm decision open | 2204 | AB 589 |
| 24 | Audio direction | D | 2026-11-03 | Restrained gothic chamber music; free CC0/CC-BY/OGA-BY; no AI audio | 2217 | GDD 103; AB §14 |
| 25 | Voice acting | D | 2026-11-03 | No dialogue VO; vocalisations as SFX | 2221 | AB 1096 |
| 26 | Regional flavour | D | 2026-11-01 | Fictional northern European port city | 2234 | GDD 222; NB 60; F-47 |
| 27 | Controller at launch | D | 2026-11-01 (owner's M4 brief) | Keyboard + gamepad from M4; named actions | 2235 | §18 l.2292 |
| 28 | Who is the love interest | D | 2026-11-01 | Independent vampire survivor | 2236 | NB 439 |
| 29 | Her gender | D | 2026-11-01 | Female | 2237 | NB 440 |
| 30 | Her name | O | – | "Seraphina" working name, provisional | 2187 | NB 441 (tagged `[ESTABLISHED]` as working name), 782 |
| 31 | Authored vs optional romance | D | 2026-11-01 | Central; player decides outcome | 2238 | NB 442; F-22 |
| 32 | Seraphina ↔ Clara | O | – | Constraint settled: not responsible for Clara's death | 2188 | NB 443, 564; F-24 |
| 33 | Can Seraphina die | D | 2026-11-01 | No; survival guaranteed | 2239 | GDD 435; NB 444, 578; F-23 |
| 34 | Intimacy | D | 2026-11-01 | Fade to black; rating moved to Q-37 | 2240 | NB 445 (**still says Q-37 open**) |
| 35 | Member vs ally | D | 2026-11-01 | Independent ally | 2241 | GDD 453; NB 446; F-21 |
| 36 | Romance always begins | D | 2026-11-01 *(§18 l.2301)* | Yes, during Act III; not skippable; no guaranteed happy end | 2242 | GDD 371; NB 447; F-44 |
| 37 | Content rating | D | 2026-11-04 | Mature but restrained (~PEGI 16/ESRB M); no gratuitous gore | 2219 | GDD 1018; AB 832, 852 (no NB F-row) |
| 38 | Which family Seraphina escaped | O | – | Proposal: former captive turned as a novelty | 2190 | NB 464 |
| 39 | Seraphina's sire / age | O | – | – | 2191 | NB 468 |
| 40 | Her personal quest | O | – | Proposal: unfinished business with her old family | 2192 | NB 470 |
| 41 | Assassination and F-05 | D | 2026-11-01 | Disruption by rank; families always replace their dead | 2243 | GDD 1336, 1534; NB 121; F-34 |
| 42 | Kidnapping | D | 2026-11-01 | Enemy vampires, collaborators, rival captives (rescue); never routine innocents | 2244 | GDD 1416; NB 604; F-35 |
| 43 | Reputation presentation | D | 2026-11-01 | Internal, qualitative, several coexist | 2245 | GDD 1833; F-32 |
| 44 | Mandatory combat | D | 2026-11-01 | ≥1 encounter per major act; finale combat; ~25–35% of play | 2246 | GDD 926, 1339; F-40 |
| 45 | Key figures | D | 2026-11-01 | 2 per family, 8, archetypes set; identities open (Q-50) | 2247 | GDD 1776; F-36 |
| 46 | Family collapse | D | 2026-11-01 | None eliminated before finale; crises allowed | 2248 | GDD 1634; NB 310; F-37 |
| 47 | Seraphina's hard lines | D | 2026-11-01 | Four hard lines + tolerated methods | 2249 | GDD 461; NB 526; F-38 |
| 48 | Civilian Harm | D | 2026-11-01 | One internal variable, no dashboard | 2250 | GDD 1906; F-39 |
| 49 | Hard-line crossing | D | 2026-11-01 *(§18 l.2298)* | Serious rupture; reconcile by acknowledgement+action; no strike count | 2251 | GDD 386; NB 550; F-42 |
| 50 | The eight key figures | P | 2026-11-04 (Sable operator, option A) | Archetypes decided; Factor drafted `[PROPOSED]` for M14 review; 7 open | 2189 | GDD 1817; NB 248 |
| 51 | Numbers on screen | D | 2026-11-01 *(§18 l.2299)* | Never; qualitative intel by tier | 2258 | GDD 151, 1684; F-46 |
| 52 | AI images in marketing | O | – | Until decided: no | 2205 | AB 617 |
| 53 | Dialogue condition/effect vocabulary | D | 2026-11-01 *(§18 l.2293)* | Approved list; items deferred to Q-20; money and generic consent effects excluded | 2257 | GDD 901; templates |
| 54 | Approaches automatic effects | D | 2026-11-01 *(§18 l.2294)* | None; effects authored | 2252 | GDD 752 |
| 55 | NPC relationship storage | D | 2026-11-01 *(§18 l.2294)* | One qualitative attitude, named NPCs only | 2253 | GDD 809 |
| 56 | Optional content | D | 2026-11-01 *(§18 l.2293–2294)* | Required ops = main story; optional = side content after main story | 2254 | GDD 868 |
| 57 | Threatening an innocent | D | 2026-11-01 *(§18 l.2294)* | Strain (`threatened_innocent`), not Civilian Harm | 2255 | GDD 1915; NB 547 |
| 58 | Threats, leverage, harm | D | 2026-11-01 *(§18 l.2293)* | Leverage via innocents = Civilian Harm without injury; crosses hard line 2 | 2256 | GDD 1913; NB 544 |
| 59 | Tag for feeding on hostile human | D | 2026-11-04 | None (option A); `fed_on_innocent` stays | 2220 | GDD 1015 |
| 60 | Recruit betrayal | D | 2026-11-02 | Option A, defectors only, return rule (ii) | 2224 | GDD 1126, 1153; NB 215; F-52 |
| 61 | Exposure meaning | D | 2026-11-03 | Option B: Int + exposure ≥ 6 traces; exposure 0–5 | 2227 | GDD 1509, 1527 |
| 62 | "Blood Frenzy" vs guardrail | M | moot since 2026-11-08 | Ability removed; reopen if it returns | 2199 (still in **Design/open** table) | NB 181 (**still "keeps the name"**) |

Counts: **62 Q-ids** · decided 43 · partly decided 2 (Q-23, Q-50) · open 16 (Q-01–03, 06–08, 11–14, 30, 32, 38–40, 52) ·
moot 1 (Q-62). Q-22 is the only id with recorded superseded revisions (§18 l.2304 "Superseded the same day").

### 2.2 GDD §18 decision log (l.2266–2308, 43 rows)
- **Order is broken:** row 1 is 2026-11-01, then 2026-11-03 → 11-11 ascending (l.2267–2276), then 2026-11-03 → 11-01
  descending (l.2277–2308).
- **Row kinds:** owner decisions on Q-ids (≈16); "M_n built" milestone records (M8–M14, 8 rows); owner briefs/addenda
  (M14 brief, ability addendum, addenda 2–4: 5 rows); lead consolidations (Blood Veil absorbs Shadow Step l.2272;
  Q-20 by lead l.2291); requirements (dialogue l.2295; romance l.2296; identity l.2300).
- **Status vocabulary (free text, ≈14 variants):** "Decided", "Decided by the owner", "Decided by the owner (direction)",
  "Built; in verification", "Built; design proposed", "Built; in verification; design proposed", "Open",
  "Open (schedule decided); decided later…", "Superseded the same day…", "Requirement established; design proposed",
  "Draft, awaiting owner review", "§12.4, TDD §5.1, §13" (l.2278: a location, not a status), "Lead's consolidation …".
- Rows record M12, M13, M14 as **"Not accepted by the owner yet"** (l.2267, 2269, 2273); M9 accepted 2026-11-02
  (l.2283); M11 accepted 2026-11-03 (l.2278). M8, M10 rows say "Not accepted by the owner yet" (l.2284, 2280).
- Addendum 4 (l.2276) is an owner direction but carries status "Built; in verification".

### 2.3 NB §12 change log (l.842–861, 20 rows)
Chronological. Characterised: 1 first version; 12 owner decisions/directions "recorded by Claude"; 1 schedule note
(Q-09 stays open, l.855); 3 M14 documentation rows (l.859–861, all "nothing established"). It records F-row additions
consistently (F-19–F-26, F-27–F-32, F-33–F-40, F-41–F-42, F-43–F-44, F-45, F-46, F-47, F-48–F-51, F-52, F-53).
Missing: no row for Q-16, Q-37 (except l.858), Q-59 canon effects as F-rows.

### 2.4 AB §13 change log (l.1037–1059, 23 rows)
Mostly newest first; M3 rows out of order (l.1049 "M3 approved and closed" above l.1050 "M3 completed", above l.1051
"First version"). Kinds: owner art decisions (6), M3 milestone (4), as-built records M4–M14 (11), audio (2). Almost every
as-built row ends "No art standard changed".

### 2.5 Other id schemes found (collisions in bold)

| Scheme | Meaning | Where | Notes |
|---|---|---|---|
| F-01–F-53 | NB established facts | NB §10 | F-53 listed before F-52 (l.761–762) |
| R-1–R-10 | Romance requirements | NB 420–433; GDD 323, 340, 432 | **collides with R1–R20** |
| R1–R20 | Owner's M14 observations | GDD 2270; 111, 633, 1033, 1754; AB, quests | no hyphen is the only difference from R-x |
| B-1–B-10 | Dialogue/quest requirement | GDD 688–702; templates | ✔ unique |
| RS-1–RS-6 | Romance scenes | GDD 340–350 | ✔ |
| T1–T5 | Mission templates | GDD 1374–1380 | **M3-T1** (art test step) in AB 166, 1052 |
| D1–D11 | Slice lead decisions | quest_slice 438–465 | **D11 also = M3 plan "ai-pixel-map" decision** (AB 679, GDD 2308); GDD 1233 "plan H10, D11" means the slice D11 |
| D2, D6, D7, D9, D10, D13 | M7/M5 plan decisions | quest_demo 3, 50, 77, 81, 116 | third D-namespace |
| D12 | M3 plan licensing decision | AB 601; GDD 2308 | status unclear (§5 C46) |
| E1–E13 | M14 plan items | GDD 633, 1033, 1754; AB 857 | **E1/E1a/E1b also = M3 experiments** (GDD 2140, 2308; AB 181) |
| F1, F6–F10 | M11 plan items | GDD 1512, 1565, 1617, 1662, 1731, 1803 | **F6 also = M14 addendum-2 plan item** (AB 933); visually close to F-xx facts |
| G2, G3, G7, G11 | M14 addendum 3 plan items | quests; templates | G7/G11 are cited as owner rules in templates |
| H1, H2, H10 | M13 plan items | GDD 555, 1233, 2269 | **H2/H3/H4/H7/H9 = M14 addendum 4 plan §4D** (NB 97, 268, 284; AB 264) |
| §4A–§4D | M14 plan sections | GDD 2274–2276; AB | GDD l.2274 "Supersedes §4A's Veil 15" reads like a GDD section (none exists) |
| Agents A–W letters | build agents | quests ("agent C/N/W/L/E/G/V"), B3 (world_hooks 146) | not an id scheme but used as provenance |
| Content ids | `quest_…`, `csq_…`, `flag_…`, `kf_…`, `fe_…`, `rm_…`, `op_…` | quests; TDD §5.2 | ✔ |

---

## 3. Canon inventory

### 3.1 NB §10 established facts (l.708–762)
| ID | Fact | ID | Fact |
|---|---|---|---|
| F-01 | Fictional gothic European town | F-28 | Both kinds of method have moral consequences |
| F-02 | Four families and domains | F-29 | Families act independently |
| F-03 | Families exploit humans | F-30 | Central question: dismantler or sophisticated ruler |
| F-04 | Rival but all benefit | F-31 | Final war reflects weakness, alliances, recruits |
| F-05 | System replaces its dead | F-32 | Reputation emerges; several coexist; qualitative |
| F-06 | Not every vampire evil | F-33 | Seraphina ≠ sire; sire undecided |
| F-07 | Adrian 27, ex-journalist, traits | F-34 | Assassination tiers; replacements |
| F-08 | Raised Clara | F-35 | Kidnapping limits; Clara parallel |
| F-09 | Discovered captives, turned by unknown | F-36 | Key-figure archetypes per family |
| F-10 | Clara investigated, killed | F-37 | No family eliminated before finale |
| F-11 | Clara's death foundational, lasting | F-38 | Seraphina's hard lines / tolerated / judged |
| F-12 | Revenge → destroy the establishment | F-39 | Civilian Harm internal, proportional |
| F-13 | Not chosen one | F-40 | Combat mandatory, not dominant |
| F-14 | Independent fifth faction | F-41 | Informed consent for turning |
| F-15 | Recruits incl. turning | F-42 | Hard-line rupture and reconciliation |
| F-16 | Escalation → final war | F-43 | No morality meter |
| F-17 | Sire undecided | F-44 | Romance always develops in Act III |
| F-18 | One love interest (R-1–R-10) | F-45 | Genre identity |
| F-19 | Seraphina profile | F-46 | No numerical family stats shown |
| F-20 | Seraphina's view/arc | F-47 | 1890s; northern European port city |
| F-21 | Independent ally | F-48 | Sunlight lethal over minutes; sleep by day |
| F-22 | Romance central, outcome player-shaped | F-49 | Human blood needed; animal weakens |
| F-23 | Seraphina cannot die | F-50 | Turning can fail; never kills; once only |
| F-24 | Not responsible for Clara's death | F-51 | Transition several nights |
| F-25 | Fade to black | F-52 | Only defectors betray (Q-60) |
| F-26 | Not Clara's replacement | F-53 | Clara's death permanent (Q-04) |
| F-27 | Manipulation and aggression both | | |

### 3.2 Other `[ESTABLISHED]` items with no F-row
| Item | Where | Note |
|---|---|---|
| R-1–R-10 romance requirements | NB 420–433 | cited, not F-numbered |
| Clara/Seraphina role contrast (owner's writing direction) | NB 482–495 | `[ESTABLISHED]` heading |
| Seraphina's "what she judges", accidental ≠ deliberate, Q-57/58 wording | NB 536–548 | partly in F-38/F-39 |
| Q-16 recruits die only in story-flagged missions/finale | GDD 1150, 2223 | only implicit in F-52 ("never kills") |
| Q-37 mature but restrained | GDD 2219 | presentation canon, no F-row |
| Q-59 no tag for feeding on hostile humans | GDD 1015, 2220 | no F-row |
| Glossary "Fifth faction" `[ESTABLISHED]` as a concept | NB 700 | |
| Design-level `[ESTABLISHED]` (GDD, not story): genre/identity §1A; emotional identity §1A.3a (owner 2026-11-03); pillars §2; mission types §8.4 l.578; Q-18/19/21; B-1–B-10, six approaches, templates (§8A); Q-44 combat; Q-10/60/16; Q-41–48, Q-51, 12.0 direction; key-figure archetypes and "only Sable's operator before the slice" (l.1796); 4–6 h, PC, single-player (§16) | GDD | |
| Art/audio `[ESTABLISHED]`: art direction and refs (AB 16, 47), vampire skin variants (AB 105), dark-clothing rule and readability metric (AB 166, 174), $0 free-asset rules (AB 189), smooth falloff (AB 395), licensing (AB 589), AI policy (AB 622), production methods (AB 670), $0 AI pipeline (AB 705), M3 style spec (AB 773), audio direction §14 (AB 1065) | AB | |

### 3.3 `[PROPOSED]` characters
| Character | Where | Status |
|---|---|---|
| The Factor, Anselm Wyck (Sable economic operator, `kf_slice_factor`) | NB 250–252, 278; dlg_slice_factor 8–23; quest_slice 44; AB 287; GDD 1817 | `[PROPOSED]`, owner review at M14 |
| Ida Kessel (human recruit, broker, not turnable) | NB 255, 277; quest_slice 43, 302; dlg_slice_hold_and_ida 51; GDD 1231; AB 288 | `[PROPOSED]` |
| Hanne Toller, Bram Toller | NB 256, 275–276, 265; quest_slice 41–42; AB 289–290 | `[PROPOSED]` |
| The quay contact (unnamed, signs with a fish) | NB 279; quest_slice 40; dlg_slice_quay_and_hq 8 | `[PROPOSED]` |
| Matthias Pell (lamplighter), Marta Brink (fishwife), two dockhands | NB 280–282, 861; AB 291–293 | `[PROPOSED]` (addendum 4) |
| Warehouse crew (tallyman, loader), five captives, Sable quay guards / hold keepers | NB 860; quest_slice 45–47, 407–410; AB 294 | `[PROPOSED]` |
| Clara's "A." (named in her page) | dlg_slice_quay_and_hq 72 | draft line, unexplained |
| The sire (profile direction, three motives) | NB 800–834 | `[PROPOSED]`, Q-01 open |
| Recruit archetypes (7, unnamed) | GDD 1139–1142 | `[PROPOSED]` |
| Key-figure vulnerabilities/approaches (7 others) | GDD 1781–1790 | archetype `[ESTABLISHED]`, rest `[PROPOSED]` |
| Demo: the Lamplighter (female), the Ferryman | quest_demo 37–38 | non-canon greybox |
| Example: `char_ex_dockworker` | EXAMPLE 41 | illustrative only |

### 3.4 `[PROPOSED]` content (major)
World: districts and holders (NB 70–96; GDD 224, 242–258, 1764), central square (GDD 243; NB 101; AB 332), the Compact
(NB 160), death/ageing/folklore rules (NB 151–155), heartbeat and Adrian's powers' look (NB 156–157), family seats,
methods, internal conflicts (NB §3), winter setting and "Bram never past the harbour wall" (NB 263–265), HQ above a
chandler's (NB 258). Story: why "former" (NB 339), six-stage arc and voice (NB 342–357), Clara casebook/timeline/motif
(NB 384–397; GDD 306–311), five-part structure (GDD 2004–2012), endings (GDD 2025–2033), RS-1–RS-6 and relationship
states (GDD 340–430), war resolver (GDD 2042–2086). Systems: almost all mechanics in GDD §7A.2–7A.3, §8.2, §9, §10.1–10.4,
§11, §12.1–12.8, §16.1; every as-built number.

---

## 4. Duplication (same rule or fact in several places)

| Topic | Locations | Agree? |
|---|---|---|
| Seraphina's hard lines (Q-47) | GDD 461–468; NB 526–534; F-38; GDD 1342; GDD 2249 | ✔ |
| Hard-line rupture (Q-49) | GDD 386–393; NB 550–556; F-42; GDD 2251 | ✔ |
| Q-57/58 threat vs leverage | GDD 1913–1917, 2255–2256; NB 544–548; templates (dialogue 103–105) | ✔ |
| Vampire rules (Q-09) | GDD 981–985, 1194–1198, 2222; NB 133–143; F-48–F-51 | ✔ |
| Informed consent (Q-10) | GDD 1116, 1202–1206, 483; NB 607–610, 629–632; F-41; GDD 2228 | ✔ |
| Betrayal (Q-60) | GDD 1126, 1153–1168, 1183, 2224, 2281; NB 215–216; F-52 | ✔ |
| Assassination tiers (Q-41) | GDD 1336, 1534–1540, 2243; NB 121–128; F-34 | ✔ |
| Key-figure archetypes (Q-45) | GDD 1340, 1781–1790, 2247; NB 205/220/233/246; F-36 | ✔ |
| Family relations matrix | GDD 1474–1481 vs NB 296–301 | ✔ (NB words ↔ GDD states) |
| Families' "when threatened" styles | GDD 1609–1613 vs NB 203/218/231/244 | ✔ |
| No numbers on screen (Q-51) | GDD 151, 1445, 1472, 1686, 2053, 2258; NB 43; F-46 | ✔ |
| Genre identity | GDD §1A; NB §0A; F-45 | ✔ |
| Emotional/audio identity | GDD 92–108; AB 1065–1083; GDD 2217, 2221 | ✘ partly: Q-24 row still lists "clocks" (l.2217) vs "no ticking clock" (GDD 113; AB 1081) |
| Romance always begins (Q-36) | GDD 371–377; NB 447; F-44; GDD 2242 | ✔ |
| Seraphina survival (Q-33) | GDD 435–437, 2079–2082, 2239; NB 444, 578–583; F-23 | ✔ |
| Combat share (Q-44) | GDD 129, 926–933, 1339, 2014, 2124, 2246; F-40 | ✔ |
| Era/region (Q-05/26) | GDD 220–223; NB 55–63; AB 38–41; F-47 | ✔ |
| AI art policy (Q-22) | GDD 2095–2098, 2135–2141, 2233; AB 621–690, 705–770 | ✔ |
| Q-20 items | GDD 741, 778, 807, 813, 2231, 2290–2291; templates; EXAMPLE 11–13 | ✔ among themselves; ✘ vs M14 DOCUMENT kind (C18) |
| Night length | GDD 545–547 (480/90), 556–560 (960/120); quest_slice 250, 442, 475 | ✔ (older value marked) |
| Feeding look (Q-37) | GDD 1018–1021, 2219; AB 852–854, 902, 976–978, 996; quest_slice 411 | ✔ (evolves by addendum) |
| District list and contents | NB 73–79, 84–96, 97–107; GDD 242–258, 1764–1769; AB 324–339 | ✘ (C6) |
| Town vision / central square | GDD 230–258; NB 97–107; AB 319–339 | ✔ (GDD "fountain or well", NB/AB "old well") |
| HQ identity | GDD 1269–1270, 1284–1289, 120; NB 258; quest_slice 414–417; AB 813, 888–891 | ✘ (C22) |
| Slice canon (Factor, Ida, Hanne, Bram, watch box) | NB 248–266; quest_slice 428–434; dlg notes; GDD 1231, 1817 | ✔ |
| Factor's office position | dlg_slice_factor 32; dlg_slice_quay 13; quest_slice 510 | ✘ (C23) |
| Ability set | GDD 948–964, 1000–1010, 1033–1090; NB 157; AB 365–384, 900–918, 990–998, 1153–1156, 1203–1206; world_hooks 16–17, 127–144; quest_slice 255–258, 506, 571–576; GDD 2271–2275 | ✘ (C2, C5) |
| Expression budgets/counts | AB 237–256, 841–843, 1005–1007, 1037 | ✘ (C17) |
| Story-question list | GDD §17 Story (2174–2192) vs NB §11 (771–787) | ✘ NB omits Q-11; Q-01 "Needed by" differs (C31) |
| Open/decided status of a Q | GDD §17 row + §18 row + NB §5A/§10/§11 + GDD section text | up to 5 copies per decision (e.g. Q-36) |

---

## 5. Conflicts and contradictions

| # | Topic | Side A (quote, line) | Side B (quote, line) | Marked superseded? |
|---|---|---|---|---|
| C1 | **Combat Blood meter** | GDD 953 "Blood \| A second meter that powers abilities. Filled by **feeding**"; GDD 997 "A second meter, 0–100 … Only feeding refills it. Saved"; GDD 1264–1265 reserve "does not refill Adrian, whose Blood only feeding refills"; AB 569–574 HUD rows "Health" and "Blood" | GDD 1043 "**Adrian has no Blood meter** (blood stays a narrative, visual and audio concept)"; §18 l.2275 | GDD 953, 997, 1264 **no**; AB 970 marks only "§9's HUD box is superseded", not the Blood bar |
| C1b | Blood costs in UI text | GDD 642 Abilities tab "its Blood cost"; 649 hint "Blood too low for an ability, the first Grasp"; 1085–1090 bar "Blood cost … shows each ability's Blood cost as a figure" | GDD 1042 "all free" | **no** |
| C2 | **Blood Bolt, Predatory Grasp, Blood Frenzy** | GDD 962 Blood Bolt row (Act I); GDD 1005 "Blood Bolt: 20 Blood, 25 damage"; GDD 1064–1065 "Grasp costs Blood"; GDD 1077–1079 input rows Bolt/Grasp/Frenzy; NB 157 "Adrian's powers (M14) … **Predatory Grasp** … **Blood Frenzy**"; AB 375 "the bolt is a drawn sprite (§11.4)"; AB 384 "Frenzy frames"; AB 915–916 "the Bolt's aim line"; AB 1153–1156, 1203–1206 ability sounds; world_hooks 16–17 actions `blood_bolt`, `blood_frenzy`, `predatory_grasp`; world_hooks 127–128, 136–137, 141–144 hints | GDD 1043 "**Blood Bolt, Predatory Grasp and Blood Frenzy are removed**"; AB 991; NB 860; quest_slice 572–574 | GDD 1049–1054 table **yes** (l.1040–1045 "kept as the record"); GDD 962, 1005, 1064, 1077–1079 **no / ambiguous**; NB 157 **no**; AB 375, 384, 915, 1153–1156, 1203–1206 **no** (AB 991 removes the art only); world_hooks **no** (quest_slice 572–574 says the hints are out of play) |
| C3 | **Shadow Step → Blood Veil** | GDD 963 "~~Shadow Step~~ … Act II"; GDD 1006 "Shadow Step: 25 Blood"; AB 373; quest_slice 240 "dash, Bolt, Shadow Step"; quest_slice 257 notebook "dash; … Shadow Step"; AB 351 "Dash \| 3" frames | GDD 1050, 1056–1062, 2272; world_hooks 17–18 | GDD 963, 1007–1008, AB 374, AB 1156, world_hooks 17 **yes**; quest_slice 240/257 **yes** via l.575–576; AB 351 Dash row **no** |
| C3b | When story unlocks arrive | GDD 1000–1001 "until story unlocks exist (M15)" | GDD 2285 "until story unlocks exist (M14)" | no |
| C4 | **Hold-to-feed vs one press** | GDD 955 "Hold a button on a staggered or unaware target"; GDD 1012 "hold `feed` for 0.8 s"; GDD 1081 "Feed (hold) \| F \| LT"; GDD 1104 "when holding Feed would take an unaware enemy"; quest_slice 257 "hold beside someone staggered" | GDD 1049 "Press (since addendum 2; was a hold)"; GDD 1042 "Feeding (F; one press, about 1.1 s)" | GDD 955, 1012, 1081, 1104 **no**; quest_slice 257 yes (l.575–576) |
| C4b | Feeding duration and yield | GDD 1049 "One press commits to 0.6 s … Restores Blood and Health"; GDD 955 "Restores Blood and some Health" | GDD 1042 "about 1.1 s; restores **Health**" | 1049 yes (table marked); 955 **no** |
| C5 | **Older ability tables / counts** | GDD 954 Abilities "at most 4 … **Superseded for testing** by … six abilities"; GDD 957–964 four-ability set (incl. Dominate); GDD 1000 "three of the at most four"; GDD 2117 §16.1 "Abilities \| 4"; GDD 2271 six | GDD 1040–1045 three abilities (addendum 3); GDD 2275 | 954 cites the six-set, itself superseded: **stale**; 957–964 partial (only Shadow Step struck); §16.1 **no** |
| C5b | Enhanced Senses cost | GDD 1002 "1 Blood per second while on"; GDD 2287 | GDD 1052 "No cost, no drain" (addendum 2); 1042 | 1002 **no** (2274 row says "Supersedes … the Senses drain") |
| C6 | **Districts: count and contents** | GDD 224 "About five compact districts"; NB 70 "About five"; GDD 2112 "4–5 small districts plus the HQ" | GDD 1756 "the five districts of Narrative Bible §1"; GDD 246–252 lists five | count: ✔ within tolerance |
| C6b | Town council | GDD 247 "**Old Town:** the cathedral, **the town council** …" | NB 76 Heights "Mansions, **the town council**, the bank"; NB 90 Heights "the council" | no |
| C6c | Garrison Quarter / Scholars' Hill | GDD 251 "barracks, the fort, the watch house"; GDD 250 + AB 328 "the hospital" | NB 77 "Town watch, barracks, fighting pits"; NB 78/93 no hospital; NB 92 "The map doesn't show the fighting pits" | no |
| C6d | Vale family home | NB 75 Old Town includes "the Vale family home" | NB 96 "The Vale family home is not on the map"; NB 95 / AB 829 Adrian's rooms in Lowtown | n/a (not contradictory, unresolved) |
| C7 | **Save versions** | Only mention in my scope: quest_slice 541 "a v7 save migration … (not in my files)" | No save-format/version design in GDD/NB/AB | Save versioning is not described in these docs (B's TDD scope) |
| C8 | **Stealth (Q-19, ESTABLISHED) vs addendum 3** | GDD 605–609 "a three-step alert state … No light/shadow visibility, **no noise system, no body hiding**"; GDD 2232; GDD 1095–1099 three stances | GDD 2275 "guards that notice **bodies, missing partners and noises** (unaware, suspicious, **investigating**, alerted)"; AB 998 "an investigating guard's cone … glyph '??'" | **no**; Q-19 row not amended, no Q opened |
| C9 | Objective tracker | GDD 635–638 "**The objective tracker:** one line at the top of the screen"; quest_slice 499 "the HUD tracker" | GDD 2275 "**no persistent objective** (fading notices only)" | **no** |
| C10 | Q-04 still open in GDD | GDD 313 "`[OPEN Q-02, Q-03, Q-04]` … Recommendation: her death is permanent." | GDD 2218 decided 2026-11-04; NB 367, F-53 | **no** |
| C11 | Q-37 still open in NB | NB 445 "(The game's overall content rating is still open: Q-37.)" | GDD 2219 decided 2026-11-04; NB 858 | **no** |
| C12 | Q-62 in NB | NB 181–183 "Until then the game keeps the name as built." | GDD 2199 "Moot since 2026-11-08"; NB 860 "Q-62 is moot for the slice" | NB body **no** |
| C13 | Q-62 placement | GDD 2199 sits in the **open** Design table | its own text: "Moot" | n/a |
| C14 | Q-20 vs DOCUMENT items | GDD 2231 "**Evidence and key items only**" | GDD 643 "a document is a third kind of item"; world_hooks 103–113 `DOCUMENT` | no Q-20 amendment recorded |
| C15 | Seraphina state milestone | GDD 743 "deferred until her **M10** state design (Q-53)"; dialogue template 77 same; GDD 904 "Seraphina conditions to M10" | GDD 1974 "wait for her state (**M16**)"; GDD 2280 "designed in TDD §10, not built"; quest_slice 133 "(Seraphina, M16)" | no |
| C16 | AB HUD size | AB 568 "a 122×36 panel"; AB 1044 "the 122×36 HUD" | AB 970 "instead of the **122×51** panel" | – |
| C17 | Expression portraits | AB 1005 "**Thirteen** expression portraits"; AB 255 "The Factor, Ida, Hanne and Bram now exceed their tiers" | AB 1037 "**eight** expression portraits"; "the Factor and Hanne exceed their tier budgets" | – |
| C18 | Palette size | AB 83 "about 48 colours" | AB 770 "51 colours, exactly the §3 values" | – |
| C19 | §8A implementation status | GDD 678–686 "(2026-11-02) … Recruit and loyalty effects (M10), political consequences (M11) … are not built yet" | GDD 2279–2280 M10, M11 built | **no** |
| C20 | Plans touching dialogue | GDD 894 "No plan in `.claude/plans/` touches dialogue, quests or world state. The M3 plans cover only the art test." | plans `m5-dialogue-and-game-state.md`, `m7-quests-evidence-investigation.md`, `m13…`, `m14…` exist | **no** |
| C21 | HQ identity | GDD 1269–1270 "acquired in Act I (for example an abandoned chapel, theatre or distillery; to be decided)"; GDD 1284 "no building identity (still to be decided)" | NB 258 "**The HQ** is a rented upper room above a chandler's in Lowtown" (`[PROPOSED]`); GDD 120 "a lived-in upper room" | no |
| C22 | Factor's office | dlg_slice_factor 32 "His office above the counting-room"; dlg_slice_quay 13 "Upstairs, nights" | quest_slice 510 "the office is on the warehouse floor" | partly (dlg lines are "M13 drafts", context line is not) |
| C23 | Q-24 text vs no clock | GDD 2217 "warm interiors (fires, wooden creaks, **clocks**, room tone)" | GDD 113 "**No ticking clock anywhere**"; AB 1081 | §1A.3a yes ("narrows the 'clocks'"); §17 row **no** |
| C24 | Broken reference | GDD 2274 "Supersedes **§4A**'s Veil 15" | GDD has no §4A (plan §4A) | – |
| C25 | M14 as "scope gate" | GDD 861 "checked at the M14 scope gate"; GDD 2160; GDD 2204 Q-23 "scope gate M14 at the latest" | GDD 2270 M14 = UX redesign of the slice | ask auditor B (roadmap) |
| C26 | AB status header | AB 9–10 "**Nothing visual has been made yet.** No placeholder art has been generated and no assets have been downloaded." | AB 772–1011 (M3 approved, M13/M14 art), AB 1129–1165 (downloaded audio) | **no** |
| C27 | Doc version headers | GDD 3, AB 3 "Version 0.1, 2026-11-01. Status: draft for owner review." | dozens of owner decisions through 2026-11-11 | **no** |
| C28 | Q-01 "needed by" | GDD 2177 "Act II writing (M16)" | NB 773 "Act II–III writing" | – |
| C29 | Q-02 "needed by" | GDD 2178 "Prologue writing (M13 if the slice includes it)" | GDD 2268 "no prologue in the slice" | no |
| C30 | Blood reserve display | GDD 1262 "Money and the reserve are resources and are shown as numbers" | GDD 2276 "the Blood reserve shown only while something can use or change it (the owner decides its future)" | no |
| C31 | D11/D12 status | GDD 2308 "D11, D12 and Q-52 stay open" (2026-11-01) | AB 1049 "D11 decided"; AB 601 "`[PROPOSED]` (owner decision D12 …)" | D11 superseded only in AB; D12 status not stated |
| C32 | Ability-bar input key | GDD 1042 "Blood Veil (Shift…)" | GDD 1076 "Shift or L" | minor |
| C33 | Feeding takedown cue vs Feed slot | GDD 1104–1107 cue on unaware enemies | addendum 2/3 feed limits (GDD 2274–2275) | table superseded; prose not |
| C34 | Draven–Sable start (slice) | GDD 1480 Hostile; quest_slice 192–193 frame changes nothing (D8) | – | consistent (recorded tension, not conflict) |

**Count:** 34 numbered rows plus 7 sub-rows. Three numbered rows are recorded but are not contradictions: C6 (the
counts agree within tolerance), C7 (no data in scope) and C34 (consistent). C6d is unresolved rather than
contradictory. That leaves **37 genuine conflicts**. In 26 of them (C1–C5b, C6b, C6c, C8–C15, C19–C23, C29, C30), the
superseded or older side is not marked as superseded. The rest are numeric or wording mismatches inside one document.

---

## 6. Obsolete or stale content not marked superseded

| # | Location | Stale content | Why stale |
|---|---|---|---|
| S1 | GDD 3; AB 3 | "Version 0.1 … draft for owner review" | many owner-established sections since |
| S2 | AB 9–10 | "Nothing visual has been made yet …" | M3 approved, M13/M14 art built |
| S3 | AB 5–7 | `[PROPOSED]` = "to be validated in the M3 art test" | M3 closed 2026-11-01 (AB 1049) |
| S4 | GDD 313 | `[OPEN … Q-04]` | decided 2026-11-04 |
| S5 | NB 445 | "content rating is still open: Q-37" | decided 2026-11-04 |
| S6 | NB 157 | Adrian's powers: Grasp, Frenzy | removed 2026-11-08 |
| S7 | NB 181–183 | Q-62 "keeps the name as built" | moot |
| S8 | GDD 678–686 | §8A implementation status (2026-11-02) | M10/M11 built |
| S9 | GDD 894–895 | "No plan … touches dialogue …" | false now |
| S10 | GDD 953, 955, 997 | Blood meter; hold to feed; Blood refill | addendum 2/3 |
| S11 | GDD 962, 1005, 1009 | Blood Bolt rows and non-combat uses | removed |
| S12 | GDD 1002, 2287 | Senses 1 Blood/s | addendum 2 |
| S13 | GDD 1012 | hold 0.8 s | one press |
| S14 | GDD 1056–1090 | Veil "Blood cost", "No feeding loop" (Grasp), input table (Bolt/Grasp/Frenzy, Feed hold), ability bar Blood costs | addendum 3; only the table at 1047–1054 is explicitly "the earlier state" |
| S15 | GDD 1104 | "holding Feed" | one press |
| S16 | GDD 1264–1265 | reserve vs Adrian's Blood | no Blood meter |
| S17 | GDD 954 | "six abilities, all available" | now three |
| S18 | GDD 2117 | §16.1 "Abilities \| 4" | final count open; slice has 3 |
| S19 | GDD 635–649 | objective tracker; journal "five tabs" incl. Abilities with "Blood cost"; hints "Blood too low", "first Grasp" | addendum 3: "no persistent objective", "a notebook journal" (GDD 2275) |
| S20 | GDD 605–609, 2232 | Q-19 three-step, no noise/body | addendum 3 guards notice bodies/noises, 4 states |
| S21 | GDD 743; DIALOGUE template 77 | Seraphina state "M10" | M16 elsewhere |
| S22 | GDD 1269–1270, 1284 | HQ "chapel, theatre or distillery" | slice HQ = upper room (proposed) |
| S23 | GDD 2178 | Q-02 needed by M13 | no prologue in slice |
| S24 | GDD 2204 | Q-23 needed "Before M13" | M13 built |
| S25 | GDD 2199 | Q-62 in open table | moot |
| S26 | GDD 2217 | Q-24 "clocks" | no ticking clock |
| S27 | AB 351, 353 | Animation "Dash 3", "Cast ability 4" | dash removed; cast abilities removed |
| S28 | AB 372–375, 384 | M8 bolt "now a drawn sprite"; "Frenzy frames" | removed |
| S29 | AB 565–575 | Combat HUD Health+Blood bars | AB 970 superseded box; Blood bar gone |
| S30 | AB 911–918 | six ability icons; Bolt aim line | AB 990 "now three" (icons marked; aim line not) |
| S31 | AB 1153–1156, 1203–1206 | Frenzy/Grasp/Bolt sounds | removed |
| S33 | world_hooks 16–17, 127–128, 136–144 | `blood_bolt`, `blood_frenzy`, `predatory_grasp` actions; hint_grasp/hold/blood_bolt/grasped/blood_low | quest_slice 572–574 |
| S34 | quest_slice 428–429 | "not yet in GDD §17 or Narrative Bible §5, §11" | now recorded (GDD 2218–2220, NB 367, 858) |
| S35 | quest_slice 506–507 | plan 4A: notebook adds Frenzy/Grasp, "Blood Veil costs Blood" | later reversed at l.571–572 (same file; not marked at 506) |
| S36 | dlg_slice_factor 32; dlg_slice_quay 13 | office "above"/"Upstairs" | quest_slice 510 |
| S37 | GDD 2274 | "§4A" | broken ref |
| S38 | GDD 861, 2160, 2204 | "M14 scope gate" | M14 is the UX redesign (verify with B) |
| S39 | NB 789–793 | §11 "decided" summary stops at Q-60 | omits Q-04 (2026-11-04) |
| S40 | QUEST template 7; EXAMPLE 19 | "Templates: <T1–T4>" header | slice uses T5 assignments too (quest_slice 358) |

**Count: 39 stale items** (S32 intentionally unused).

---

## 7. Missing information the KB will need

| # | Gap | Evidence |
|---|---|---|
| M1 | **No consolidated current-state spec per system.** Current behaviour must be reconstructed from layered "As built (M8…M14)" notes plus §18 addenda rows | e.g. feeding: GDD 955, 1012, 1018, 1042, 1049, 2274, 2275 |
| M2 | Addendum 3 designs exist **only as §18 rows** (no section): guard perception of bodies/partners/noises and the "investigating" state; fading notices instead of objective; notices timed/deferred/dismissable; narrative dawn report; board separating info from choices; map "you are here" | GDD 2275; AB 980–998 (art only) |
| M3 | Addendum 2/4 designs only in §18/AB: claw attack, minimal HUD, cartographic map, conversation memory, reactivity, Factor's entrance, Blood reserve visibility | GDD 2274, 2276; NB 284–289 (memory) |
| M4 | **Save/load**: no design text in GDD/NB/AB (only "autosave at dawn" GDD 526, 552; checkpoints GDD 998; quest_slice 270–274); save versioning absent | – |
| M5 | **NPC routines**: named in GDD 253 and 2276 ("routines") but never designed | – |
| M6 | **Settings/options**: "Hints", "Text sounds" settings (GDD 650, 119), audio settings (AB 539); options menu deferred to M18 (AB 517, 485); no settings design | – |
| M7 | **Accessibility**: rules scattered (colour-not-alone AB 580; captions M18 AB 1095; shake off AB 485); no section | – |
| M8 | **Health** has no current design: regeneration rule (GDD 952), respawn refill (996), dawn refill (552), feeding restores Health (1042) | – |
| M9 | **Dawn report** structure: GDD 1746–1750 (M11 order) vs "narrative dawn report" (2275) | – |
| M10 | **Journal/documents/pocket**: M14 five-tab design (GDD 639) vs "notebook journal and one document reader" (2275; AB 981–986); no single spec | – |
| M11 | **Exploration**: only GDD 505–507 and town vision; no exploration mechanics section (§18 l.2293: "exploration content is built by the main-story milestones") | – |
| M12 | **Enhanced Senses** has no home section; split across GDD 197, 585, 961, 1002, 1052; AB 440–499, 924–928, 995 | – |
| M13 | **Blood reserve sources** and human/animal distinction "wait for the recruits" (GDD 1265); "the owner decides its future" (2276) | – |
| M14 | **Dominate**: still in the proposed set (GDD 964), not built, not addressed by addenda | – |
| M15 | **Final ability count / progression**: "how and when he gains them stays open (M15–M17)" (GDD 1036) with no Q-id | – |
| M16 | Rules referenced but undefined: "Infirmary … turning is safer" (GDD 1275) vs authored turning results (1227); "confidence" for recruits (1953) not a stored value; war modifiers "not built" (template 123) with no data definition; "contenders as opportunities are not built" (1580) | – |
| M17 | **Open-question candidates without Q-ids**: addendum 3 vs Q-19; DOCUMENT kind vs Q-20; Draven isolated balance (GDD 1671); D12 status; expression budget "the owner's to confirm or raise" (AB 256); Blood reserve future (GDD 2276); Ida's "eight vs thirteen" | – |
| M18 | **Acceptance status per milestone** only in §18 prose ("Not accepted by the owner yet") | GDD 2267–2284 |
| M19 | **Requirements traceability**: B-1–B-10, R-1–R-10, R1–R20 have no status/trace columns; the M14 "fourteen acceptance criteria" (GDD 2270) are not listed in these docs | – |
| M20 | **Version control**: all M5–M14 doc content is uncommitted; `docs/quests/` untracked | git status above |

---

## 8. System coverage map

Judgement key: **Cur** = describes current implementation (as-built note is the latest word) · **Plan** = design not
built · **Sup** = text that reads as current but is superseded · **Mixed** = several of these layered.

| System | Designed in | State of the text |
|---|---|---|
| Player movement | GDD 949 (8-way, 4-dir sprites); AB 226–229, 787–788 | Plan/Cur (no as-built note in GDD; AB style spec describes built frames) |
| Combat (melee) | GDD §9 945–955, 991–998; addendum 2 claw (2274; AB 971–975) | Mixed: M8 combo Cur; claw only in log/AB |
| Stealth | GDD §8.4 604–623; Q-19 2232; addendum 3 (2275) | **Sup**: §8.4 text current per Q-19, but addendum 3 changes perception (no section) |
| Blood Veil | GDD 1042, 1050, 1056–1062; AB 900–905, 993 | Mixed: table marked "earlier state"; summary l.1042 Cur |
| Enhanced Senses | GDD 961, 1002, 1052; AB 440–499, 924–928, 995 | Mixed; l.1002 **Sup** |
| Blood Feeding | GDD 955, 1012–1021, 1042, 1049, 1064–1068; AB 852, 976, 996 | Mixed; l.955, 1012 **Sup**; l.1042 Cur |
| Health | GDD 952, 996, 552, 1042 | Mixed; no single spec (M8) |
| Enemy behaviour and perception | GDD 966–979 (plan), 1023–1031 (M8/M13), 1092–1108 (M14 stances); 2275 | Mixed; addendum 3 perception **missing** |
| NPC routines | GDD 253; 2276 | Plan (one line) |
| Dialogue / conversation state | GDD §8A (665–916); NB 284–289 (memory, H3); templates | Plan principles ✔ + M5/M7 status line **Sup** (678) |
| Quests | GDD §8A.3–8A.5; templates; quest notes | Cur for slice (quest notes "As built") |
| Investigation | GDD 287–290, 585, 6 §8A; quest notes field 6 | Plan + slice Cur |
| Journal and documents | GDD 639–645; 2275; AB 550–564, 980–986; world_hooks 101–115 | Mixed: GDD l.639 **Sup** by notebook (2275) |
| Pocket items | GDD 640–644; Q-20 2231; world_hooks 103–113 | Cur, but conflicts with Q-20 wording (C14) |
| Exploration | GDD 505–507, 230–258 | Plan (thin) |
| Map | GDD 1754–1773; NB 84–96; AB 335–339, 933–958, 987, 1010 | Cur (M14 + addenda in AB) |
| HQ | GDD 11.1 1268–1289; 1A.3a 111–121; AB 888–891 | Mixed; §11.1 HQ identity **Sup** |
| Recruitment and loyalty | GDD §10 (1112–1236) | Cur (M10/M13 as-built) over Plan |
| Family simulation | GDD §12.4 (1441–1773) | Cur (M11 as-built) over Plan |
| Operations | GDD §12.2 (1370–1432); §8.4 | Cur (M9/M13) over Plan; addendum 3 board change only in 2275 |
| Night cycle | GDD §8.2 (509–566) | Cur (M13 960 s) |
| Dawn report | GDD 524–527, 551–553, 1746–1750; 2275 | Mixed; "narrative dawn report" missing |
| Save and load | none (GDD 526, 552, 998; quest_slice 270) | **Missing** (TDD scope, B) |
| Audio | GDD 103–121; AB §14 (1063–1208) | Cur (M12/M14), all `candidate`; AB 1153–1156, 1203–1206 **Sup** |
| UI | AB §9 (502–583), 960–998; GDD 633–659, 1084–1090 | Mixed; AB 565–575 HUD **Sup**; GDD 1084–1090 bar **Sup** |
| Art pipeline | AB §11 (703–1011) | Cur (M3 method `ai-pixel-map`) |
| Licensing | AB §10 (587–700), §14.5 | Cur; D12 status unclear |

---

## 9. Top problems (ranked)

1. **Superseded combat design still reads as current** across GDD §9, the AB and the world-hooks note: the Blood meter,
   hold-to-feed, Blood Bolt, Grasp and Frenzy (C1–C5, S10–S19, S27–S33). Only the M14 six-ability table is explicitly
   marked.
2. **Owner addendum 3 contradicts an `[ESTABLISHED]` decision (Q-19)**, and the M14 DOCUMENT item kind contradicts
   another (Q-20). Neither Q-id was amended and no new Q was opened (C8, C14). Addenda 2–4 exist only as §18 rows.
3. **The decision record is split** between the §17 tables (index), the §18 log (unordered, free-text statuses), NB §5A,
   §10 and §11, and section text. Copies have drifted: Q-04 is still open in GDD l.313, Q-37 is still open in NB
   l.445, Q-62 is listed as open and "kept", and Q-11 is missing from NB §11.
4. **The id namespaces collide**: R-x vs R1–R20, three D-series (D11 twice), E1 (M3 vs M14), F6 (M11 vs M14), and
   H2/H3 (M13 vs M14). Plan ids are cited in the canonical docs without saying which plan they come from.
5. **Governance hygiene**: the doc headers claim "v0.1 draft" and "nothing visual made". All the M5–M14 documentation
   is uncommitted and `docs/quests/` is untracked.
