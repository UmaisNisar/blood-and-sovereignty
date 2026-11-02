# M3 plan: art direction test and asset pipeline ($0, AI-assisted)

Status: **COMPLETE. The owner approved M3 for closure on 2026-11-01** (consolidated review): every M3
asset, the test scene, the pipeline, palette, lighting demonstration and validation. Outcome: Mixed.
D11 decided. The record, definition-of-done status and future work are in section 11. Earlier status: **M3-T1
(Phase 1 tooling) approved on 2026-11-01. E1a was approved the same day, with Adrian's design, and its
brief is final.** The execution checklist, generation brief and provenance templates
are in [m3-e1a-adrian-reference.md](m3-e1a-adrian-reference.md). The gate was confirmed on 2026-11-01. Image #1 failed the
reference gate. **E1a now runs under Option B** (hand-built 32×32 sprites, with image #1 as an
unselected design reference). The owner approved the front and side frames, so E1a passed.

**The aim:** a repeatable, **$0** pipeline that a solo developer can run. Generated images are
**references**. A deterministic conversion plus human cleanup turns them into consistent
low-resolution sprites. The riskiest step is tested first on the smallest useful asset. Where the
pipeline fails, greybox or labelled placeholders keep technical work moving.

## 1. Decisions

### Approved by the owner (2026-11-01)
| ID | Decision |
|---|---|
| Q-22 | **$0, AI-assisted pipeline.** AI-generated artwork may become final game assets, but only through the conversion workflow (section 4) and after **individual review and approval**. Free, commercially usable third-party assets stay allowed where they fit |
| Q-05 | **The game is set in the 1890s** |
| Q-26 | **Gravenholm is a fictional northern European port city**, with period-inspired gothic architecture rather than strict historical reconstruction |
| D14 / T1 | **Reference images come from ChatGPT's built-in image generation.** No external image-generation subscriptions or paid services. Generated references are not assumed to be production-ready pixel art |
| Data controls | **The owner turns off "Improve the model for everyone"** (ChatGPT Settings → Data Controls) before generating any project reference |
| E1 split | **E1a** (static character consistency) first. **E1b** (animation feasibility) only if E1a passes |
| Roles | **Claude Code** owns the conversion pipeline, image processing, palette validation, asset integration and documentation. **The owner** runs ChatGPT, chooses images and approves assets |
| Classification | Each asset records its **actual production method** (section 3). Procedural or code-made assets are **not** automatically classified as generative AI. Where Steam's classification is uncertain, the asset is flagged for review |
| AI rules | No copyrighted game characters, game sprites or other artists' work as generation references without permission. Unapproved assets stay out of the release. Each service's terms are reviewed. No claim of automatic copyright. Human modifications are recorded. Shipped generative-AI content is disclosed to Steam as Pre-Generated |
| Q-04 | **A pre-M12 narrative decision; it does not block M3** |
| M3-T1 review | **Approved** after technical and visual review (2026-11-01; see Phase 1) |
| Reduction method | **Area sampling is the preferred initial method for E1a**; nearest-neighbour is kept as an alternative and compared on every conversion sheet. **Both need manual pixel cleanup** |
| Rendering and camera | **No rendering or camera changes are authorised** in M3 |
| Unchanged | $0 budget; no subscriptions, purchases, financial commitments or contact with artists; no downloading assets without approval; a commercial Steam release remains possible; cohesion over gap-filling; Enhanced Senses as the effect test; one Adrian portrait desired (placeholder allowed); NPC and attack swing deferred; all rendering and camera decisions |

### Still open
| ID | Decision | Blocks M3 start? | Recommendation |
|---|---|---|---|
| E1a precondition | **Confirm ChatGPT's live terms** before the first generation, as Art Bible §10 requires ("review the terms of each image-generation service before its first use"). Automated access to OpenAI's policy pages was blocked (section 2) | No: M3 starts with tooling, which generates nothing. **Yes for E1a's first image** | The owner reads the output-ownership and commercial-use clauses and the usage-policy wording on artist styles and characters. Claude records the result in `assets/PROVENANCE.md` |
| D11 | How Claude-made assets are labelled | No | **Decided by the owner, 2026-11-01:** `ai-pixel-map`, "AI-authored pixel maps / deterministically rasterized"; not human-authored or procedural; Steam Pre-Generated AI content if shipped |
| D12 | Licence tolerance for free third-party assets | No (only matters if they are used) | CC0 preferred; CC-BY and OGA-BY with credits; CC-BY-SA case by case; avoid GPL-only and unclear custom licences |
| Q-52 | AI-generated images in store pages and marketing (no, until decided) | No | Decide before M19 |
| Q-23 (rest) | Target release date; firm commercial decision | No | Before M12 or M13 |
| D8, D9, D13 | Palette approach; environment path; scale flexibility | No | **Settled in M3, section 11:** master palette plus vampire skin; in-house pixel maps; everything at 1× |

## 2. The ChatGPT terms review so far (2026-11-01)
OpenAI's policy pages returned HTTP 403 to automated fetching, so this comes from openai.com search
results, not from reading the live pages:
- **Output ownership:**
  - the consumer Terms of Use say users own their output to the extent the law allows, and OpenAI
    assigns to them whatever rights it has in it ("if any");
  - outputs may not be unique, so other users can receive similar results;
  - the terms do not say whether output is copyrightable.
- **Provenance:** OpenAI's help article says ChatGPT images carry C2PA Content Credentials and a SynthID
  watermark, and that the metadata can be lost through ordinary actions such as converting a file or
  taking a screenshot. **So the original download is archived unmodified**, and converted files are not
  expected to keep the metadata.
- **Training use:** handled by the owner's decision to turn off "Improve the model for everyone" before
  generating project references.
- **Not verified from official text:** any free-versus-paid difference, and the usage-policy wording on
  imitating artists or characters. That is the E1a precondition.

## 3. Production-method classification (per asset)
| Method | Meaning | Steam "Pre-Generated AI content"? |
|---|---|---|
| `generative-ai` | Produced by a generative image model (for example ChatGPT image generation). Used after only mechanical processing: conversion, palette quantisation, artefact cleanup | **Yes**: disclose |
| `ai-assisted` | A generative-AI image used as the source, then **substantially** modified by a human (redrawn pixels, new poses, recomposition). The changes and the time spent are recorded | **Yes** (our reading: it was "created with the help of AI tools"). The human contribution is recorded for copyright purposes |
| `procedural` | Produced by an algorithm or code: noise and gradient textures, palette tools, code-specified pixel maps. Records who wrote the code, and whether an AI tool wrote the code or chose the pixel values | **No** when the code is human-written with no AI input. **`uncertain: review`** when an AI tool (including Claude) wrote the code or chose the pixels. Valve's definition is broad, and its page also says AI efficiency tools are "not the focus". Flag it; don't decide it |
| `human-made` | Drawn or edited by a person, with no generative-AI source | No |
| `third-party` | An external asset; its licence is in `assets/ASSET_LICENSES.md` | Depends on its own provenance; AI-generated third-party packs are excluded (Art Bible §10) |

The owner confirms the method and the Steam classification when approving each asset. Uncertain cases
stay flagged until Valve's current wording is re-checked before release.

## 4. The conversion workflow `[PROPOSED]`, proven by E1
1. **Prompt template** (Claude writes it): a fixed style block covering the 1890s, a northern European
   port city with period-inspired gothic architecture, night, a plain background and a neutral pose. **No artist names, no
   game titles, no third-party images.** Only our own approved images may be reused as references.
2. **Generate in ChatGPT** (the owner): one conversation per asset, so follow-up edits keep the
   character. Record the prompt text, and save each **original PNG unmodified**. Rejected images stay
   outside the repository; the selected original goes to `art_source/ai/<asset_id>/`.
3. **Convert automatically** (Claude):
   - remove the background and crop;
   - downscale to the target canvas. **Area sampling is the default** (owner decision, 2026-11-01).
     Nearest-neighbour is kept as an alternative and compared, but it picks up anti-aliased edge pixels
     from a noisy source. Either way, manual cleanup follows;
   - quantise to the master palette, without dithering;
   - make alpha fully opaque or fully transparent;
   - optionally apply the §4.2 selective outline.
4. **Clean up by hand** in Pixelorama or LibreSprite: fake-pixel artefacts, symmetry, faces, and
   readability at 1×. Log the time spent and what changed. This decides whether the method is
   `generative-ai` or `ai-assisted`.
5. **Animate from the cleaned master frame** with pose edits. Frames are never generated one by one.
6. **Automated checks:**
   - size and grid;
   - palette membership;
   - transparency;
   - pixel alignment;
   - frame consistency (canvas, feet baseline, colour count).
7. **Review:** the owner approves the asset individually and confirms its method and Steam
   classification. Its status becomes `release-approved`.

## 5. Practical limitations
1. Generators produce "fake pixels": an irregular grid, anti-aliased edges and too many colours. Every
   image needs conversion and cleanup.
2. **Consistency across views and frames is the weak point.** Reliable sprite sheets and walk cycles
   should not be expected from generation.
3. At 32×32, identity lives in a few deliberate pixels, so cleanup is partly redrawing.
4. Tiles (seamless, 3/4 view, 16 px grid) are harder than characters. Portraits are the best fit.
5. Effects gain little: Enhanced Senses, rain and fog are code.
6. Copyright in raw generated output is weak (US Copyright Office, January 2025). Human contributions
   are recorded. This is not legal advice.
7. Shipped generative-AI and AI-assisted content is disclosed on Steam, where some players avoid such
   games. That is a commercial consideration.
8. ChatGPT's terms, limits and features can change, and free-plan limits on image generation may slow
   iteration. Nothing is bought to get around them.
9. **$0 in money is not $0 in time.** Cleanup time is measured, not assumed.

## 6. Phases

Owner review gates are marked ◆.

### Phase 0: decisions (owner). Done on 2026-11-01
- ◆ The owner approves the first implementation task (Phase 1).

### Phase 1: minimal tooling (Claude). Implemented as M3-T1 and approved by the owner on 2026-11-01; no images were generated
- The master palette `art_source/palette/gravenholm.gpl` (46 colours from Art Bible §3 at M3-T1; 51 after
  the vampire skin variants in Phase 5) and its swatch
  beside it.
- `tools/art/convert_reference.gd`: explicit-only background removal, area or nearest resize, palette
  mapping without dithering, hard alpha, optional outline, and 1×/2×/4× comparison sheets.
- `tools/art/check_asset.gd`: size, grid, palette, pure black or white, alpha, and the configured feet
  baseline.
- GdUnit4 tests in `tests/art/`, each shown failing on deliberately broken code.
- `--sprite=<png>` in the disposable M2 trial room.
- **Known limits:**
  - Plain palette mapping can turn small details into a neighbouring colour (gold buttons on navy
    became grey in a test).
  - Nearest-neighbour picks up anti-aliased edge pixels.
  - Both are cleanup work in step 5, as planned.
- **Owner review (2026-11-01): approved, technically and visually.** The visual-review sheet was made
  from the synthetic fixture (`reports/m3_t1_visual_review/`, not tracked). Recorded findings:
  - **Area sampling is the preferred initial reduction method for E1a.** Nearest-neighbour is kept as
    an alternative.
  - **Both methods need manual pixel cleanup.**
  - **The synthetic fixture showed the conversion's limits, not production-art quality.** No art
    judgement is drawn from it.
  - **Dark navy clothing against dark floors needs attention in character palette design.** The
    fixture's Night 5 coat (greyscale luma 80) sits inside the trial-room floor's Stone 1–3 range
    (luma 44–96). Crimson accents (luma 62–86) don't help in greyscale. Recorded in Art Bible §4.3.
  - No rendering or camera changes are authorised.

### Phase 2: experiment E1 (section 7)
- ◆ Decide whether to continue with this pipeline for characters, or fall back to a placeholder or a
  free sprite.

### Phase 3: the environment path (proposed time box: two working days of research)
- **E2:** street and interior texture references from ChatGPT; build 6–10 tiles for one wall and one
  floor; test tiling and the 3/4 view under the M2 lighting.
- **In parallel,** free-asset research from public pages only, with a shortlist scored on licence,
  provenance, grid, cohesion and coverage.
- ◆ Recommend one cohesive approach, or greybox. Downloading any third-party asset needs approval.

### Phase 4: full tooling (Claude). Done 2026-11-01 (section 11)
- Pixel-alignment and frame-consistency checks.
- A ledger and provenance check: every file under `assets/` has a row and a production method, and a
  release-mode run fails if any referenced asset is not `release-approved`.
- The greyscale readability metric.

### Phase 5: test assets. Done and approved 2026-11-01 (section 11)
- Adrian's walk (6 frames) and idle (4 frames) in four directions, or the reduced placeholder set.
- One 64×64 portrait.
- Tiles and props by the chosen path.

### Phase 6: scenes and atmosphere (Claude). Built and approved 2026-11-01 (section 11)
1. Build the layout, apply the M2 lighting rules, and use a scripted camera that follows the approved
   rules.
2. Add rain, fog and **Enhanced Senses** (the world dims; clues get a crimson rim, a pulse and 1×
   particles; no bloom or blur; it passes the greyscale test).
3. ◆ The owner approves the compositions.

### Phase 7: validation and outcome. Done; outcome Mixed; approved 2026-11-01 (section 11)
- **Automated checks:**
  - the validator, GdUnit4 tests, asset checker, ledger check and readability metric;
  - GPU time on both GPUs;
  - the jitter analysis (informative only).
- ◆ The owner approves the scene and each asset individually.
- **Outcome:**
  - **A:** the standards are established and a style spec sheet is written, with the prompt template;
  - **B:** placeholders, with a limitations report;
  - **Mixed:** some of each.

## 7. Experiment E1: Adrian, static references first

**Question:** can ChatGPT references plus our conversion and cleanup produce a 32×32 Adrian who reads
well, stays consistent between views, and could realistically be animated in four directions at an
acceptable cleanup cost?

**E1a: static references** (always done). **Execution checklist, exact prompt, reference gate,
conversion variants, cleanup targets, evaluation and provenance templates:
[m3-e1a-adrian-reference.md](m3-e1a-adrian-reference.md)**. Approved on 2026-11-01, with the character
design in that file's section 1. Waiting on the execution gate.
0. Preconditions before the first image:
   - the owner has turned off "Improve the model for everyone";
   - the owner has confirmed ChatGPT's live terms (output ownership, commercial use, usage policy),
     and Claude has recorded the result in `assets/PROVENANCE.md`;
   - the Phase 1 tooling exists and its tests pass.
1. Claude writes the prompt. The owner generates **one character reference sheet** in ChatGPT: front,
   side and back views, neutral standing pose, plain background. A few follow-up edits are allowed in
   the same conversation; at most about 6 images in total. The prompts and original PNGs are archived.
2. Claude converts the **front and side** views into 32×32 candidates (2–3 downscale variants each) and
   shows them at 1×, 2× and 4×. The back view stays a reference only.
3. Cleanup of the chosen front and side frames: time-boxed to 60 minutes each and logged, by the owner
   in Pixelorama or LibreSprite, or by Claude in code. The production method is recorded either way.
4. Evaluation:

   | Criterion | How it is judged |
   |---|---|
   | 32×32 proportions and silhouette | Measured: body about 14–16 px wide and 28–30 px tall (Art Bible §5.1), feet on the baseline. Owner: does the solid silhouette read as Adrian (long coat, collar or scarf)? |
   | Front and side consistency | Owner: same character? Measured: same palette entries per material, same height, same head size (±1 px) |
   | Palette and outline consistency | Checker: palette membership; selective 1 px outline from the object's own darkest ramp colour (§4.2), applied the same way in both views |
   | Readability in the M2 trial room | Both frames placed in the actual candlelit trial room at 1× under night lighting. Greyscale test: the figure stands out from the floor by brightness. Captured at 1× and 2× |
   | Cleanup time | Minutes logged per frame |

**E1b: animation feasibility probe.** **Gate:** E1b starts only after the owner has recorded E1a as
passed against every criterion in the table above. If E1a fails, E1b is not run.
- From the cleaned front frame, make **two walk keyframes** (the two contact poses) by hand edits,
  time-boxed to 60 minutes in total, and play them in the trial room.
- **Four-direction feasibility** is judged from three things:
  1. how easily these poses were made;
  2. whether the side view supports a plausible leg cycle;
  3. whether the back-view reference agrees with the front.

  The result is extrapolated to the full set (idle 4 and walk 6 frames per direction, three directions
  drawn plus a mirror): **estimated hours, with a range**.
- No full walk cycle is produced in E1.

**Success:**
- the front and side frames pass the checks and the measured proportions;
- you judge them to be the same character and recognisably Adrian;
- the greyscale test passes in the trial room;
- the cleanup time and the extrapolated animation estimate are acceptable to you.

**Failure:** Adrian falls back to a placeholder or a free sprite, and the findings go into the
limitations report.

**Size:** $0, about a day of combined effort, at most about 6 generated images, 2 static frames and 2
keyframes. The results are `candidate` status, kept in `art_source/experiments/e1/`.

## 7A. M3 definition of done (measurable)
M3 is complete when **all** of these are true:
1. **Tooling.** The palette (`.gpl` plus swatch), the conversion script and the asset checker exist.
   Every check has at least one test that fails on a deliberately bad input. The project validator and
   all GdUnit4 tests pass.
2. **E1.** E1a's result is recorded against every criterion in its table. E1b was run only if E1a
   passed, and its hour estimate (with a range) is recorded.
3. **The test scene runs from one command** and contains:
   - a street corner (at least 1.5 screens wide) and one interior room;
   - Adrian idle and walking in four directions (or the reduced placeholder set) and one 64×64
     portrait (or a placeholder);
   - rain, fog, and Enhanced Senses playing on a timer.
4. **Ledgers.**
   - Every file under `assets/` has a row in `ASSET_LICENSES.md`.
   - Every asset made for the project has a `PROVENANCE.md` entry with its production method and Steam
     classification.
   - The release-mode ledger check exits non-zero when any referenced asset is not `release-approved`,
     and a test proves it.
5. **Readability.** The greyscale metric passes for Adrian and every interactable in both scenes. The
   threshold is fixed and recorded in Phase 4, before any art is judged against it.
6. **Performance.** GPU frame time on the Radeon 610M stays under half the 16.7 ms frame budget in both
   scenes with all effects on.
7. **Rendering unchanged.** `project.godot` keeps the M2 settings, and the settings tests still pass.
8. **Outcome recorded.** A, B or mixed is recorded in the Art Bible and the Roadmap, with a style spec
   sheet (A) or a limitations report (B). The owner's approval of the scene is recorded.
9. **$0 spent,** with no subscriptions or commitments.

## 8. Owner actions
1. ~~Approve the first implementation task.~~ Done: M3-T1 approved on 2026-11-01. Next, approve the E1a
   checklist (owner decisions A1–A4 are in it).
2. Before E1a: turn off "Improve the model for everyone" and confirm ChatGPT's live terms.
3. Generate images in ChatGPT, archive the originals and record the prompts (Claude prepares the
   prompts).
4. Do the cleanup, or delegate it.
5. Review at the gates.
6. Approve each asset individually, including its method and Steam classification.
7. Later, decide Q-52.

## 9. Risks
- **Consistency fails:** caught by E1a within about a day.
- **Cleanup time turns "free" into many hours:** measured, and extrapolated in E1b.
- **Metadata and provenance loss:** the original PNGs are archived and the ledger is filled when each
  image is generated.
- **Terms or plan limits change:** re-checked before release; nothing is bought.
- **Wrong classification:** the method is recorded as it actually happened, and uncertain Steam cases
  are flagged for review, not guessed.
- **Placeholder or unapproved art ships:** the ledger status plus the release-mode check.
- **Muddy night scenes:** the readability metric and the lighting pass.

## 10. Out of scope
- Purchases, subscriptions, new service sign-ups, and contacting anyone.
- Player input, movement and the real camera (M4).
- Combat, an animation system, the NPC and the attack swing.
- Changes to the approved rendering or camera decisions.

## 11. M3 execution record (2026-11-01)

The owner authorised the rest of M3 on 2026-11-01 and approved:
- Adrian's front and side frames, so **E1a passed**;
- the classification "human-authored / AI-referenced", recorded as the method `ai-referenced` (replaced at
  closure by D11: `ai-pixel-map`, because Claude placed the pixels);
- a vampire skin palette alongside the warm one.

The owner also asked for one consolidated review at the end, with no intermediate approvals.

### E1b: animation feasibility (gate met: E1a passed)
- **Done as full production, not two keyframes.** The owner authorised the complete walk and idle, so the
  feasibility probe was answered by doing the work:
  - 6 walk frames and 4 idle frames for down, up and right;
  - left is the right side mirrored at runtime.
- **Method:** parts-based frames.
  - The approved upper body is reused unchanged.
  - Hand-drawn leg poses: contact, down (a 1 px body bob), and passing (the foot lifted 2 px).
  - Side-view arm swing of ±2 px at the hand; front and back views hide the back-swinging hand.
  - Idle: the head, collar and shoulder line sink 1 px on frames 3–4.
  - The back view is new, drawn to the same row structure as the front.
- **Time:**
  - About 30 minutes of Claude's session time for all 30 drawn frames, including two visual revisions.
  - **Estimate for a person** drawing the same set by hand in Pixelorama from the approved frames: **6–12
    hours** (30 frames at 10–25 minutes each), or 3–6 hours if the parts approach is reused with
    layers.
  - The 160-frame full set in Art Bible §7 would scale to roughly **30–60 person-hours** at that rate.
- **Verdict:** feasible and cheap with the pixel-map approach. Quality is functional rather than polished:
  - the stride is readable at 1×;
  - the passing pose and the hem do not sway;
  - see the limitations in section 11.5.

### Phase 3: environment path
- **E2 (AI tile references from ChatGPT): not run.** It needs the owner to generate images, and the
  owner asked for no intermediate handoffs. E1a already showed that converting a realistic generated
  image does not survive 16–32 px. The in-house path below met the need, so E2 is **not blocking**.
  It can be run later as an optional comparison.
- **Free-asset research** (public pages only, no downloads, 2026-11-01): five sets were checked:
  - Kenney Roguelike/RPG + Roguelike Indoors (CC0);
  - Ninja Adventure (CC0, "no generative AI");
  - Dark City 16x16 (CC0 statement);
  - DawnLike and Zelda-like on OpenGameArt (licence pages returned 403, so not verified).

  **None fits.** All use 16 px characters (ours are 32), none covers canals, docks or gas lamps, and the
  verified ones are medieval, ninja or modern in theme. The Kenney pair is the only one clean enough
  for a later remap trial, and only as placeholder art.
- **Decision (routine, reversible):** in-house tiles and props drawn by Claude as palette-locked pixel
  maps. They were first classified `procedural` with Steam `uncertain: review`; at closure the owner
  decided D11 (`ai-pixel-map`, Pre-Generated) and approved them. **D9 (environment path) is settled as
  in-house pixel maps.**

### Phase 5: test assets
| Asset | File | Status |
|---|---|---|
| Adrian idle, 4 frames × down/up/right | `assets/characters/adrian/adrian_idle.png` (128×96), source `art_source/characters/adrian/adrian_idle.txt` | release-approved |
| Adrian walk, 6 frames × down/up/right | `assets/characters/adrian/adrian_walk.png` (192×96), source `…/adrian_walk.txt` | release-approved |
| Adrian portrait, 64×64, neutral | `assets/portraits/portrait_adrian.png`, source `art_source/portraits/portrait_adrian.txt` | release-approved |
| Street tiles: 17 tiles (cobbles, flagstones, kerb, masonry, brick, roof, water, canal edge) | `assets/environment/street_tiles.png`, source `art_source/environment/street_tiles.txt` | release-approved |
| Interior tiles: 11 (boards, wallpaper, wainscot, wall cap, rug) | `assets/environment/interior_tiles.png` | release-approved |
| Props and clues: 13 (lamp post, crate, barrel, door, windows lit, dark and rain, bookshelf, desk, candelabra, chair, letter, notebook) | `assets/props/props.png` (32×48 cells) | release-approved |

- **One source format for all M3 art:** text pixel maps that name master-palette colours, rendered by
  `tools/art/render_pixel_map.gd`. Off-palette colours are impossible by construction, every pixel is
  reviewable in a diff, and the output can be rebuilt with no external dependency.
- The scripts that composed the maps (Claude's drawing aids) are not project code. The maps are the
  source of truth.
- **Palette (D8 settled): the master palette stays the base.** It gained 5 vampire skin variants (46 → 51
  colours, Art Bible §3.2). The E1a frames used warm skin; the game sheets use the vampire variants
  (Vampire skin 2 base, 3 shadow). The owner asked for this, and it does not change the approved
  design.
- **D13 (scale flexibility) settled:** 32×32 characters, 16 px tiles, everything at 1×. Nothing in M3
  needed another scale.

### Phase 4: full tooling (review fixes included)
- `check_asset` gained **pixel_scale** (the GCD of opaque runs; catches upscaled art) and **frames** (per
  sheet row: bob ≤ 2 px, centre shift ≤ 3 px, no colour missing from the row's first frame). `--atlas`
  skips frames for tilesets and prop atlases.
- **`check_ledgers`** (`ArtLedger`): coverage, valid and unique rows, a provenance entry with a matching
  method, and a recorded final approval for anything `release-approved`. `--release` fails on every
  file under `assets/` that is not `release-approved` (except `assets/placeholder/`) and on any
  referenced asset that is not.
- **Readability metric** (`ArtReadability`, Art Bible §4.3): edge luma difference ≥ 16 on ≥ 80% of the
  object's boundary pairs. **Disclosure:** fixed after E1a's informative numbers had been seen, before any
  production asset was judged, and not changed since. DoD item 5 asked for "before any art is judged";
  E1a's frames were measured informatively first.
- **Pixel maps** (`ArtPixelMap`, `render_pixel_map.gd`): the source format for all M3 art.
- An independent review found one high and three medium problems. All were fixed with tests:
  - **High:** release mode only checked referenced assets;
  - **Medium:** shifting art by 1 px bypassed pixel_scale;
  - **Medium:** duplicate rows were not reported;
  - **Medium:** provenance method and approval mismatches were not caught.
- Every new rule has a test that was shown to fail on broken code. There are 98 GdUnit4 tests in total.

### Phase 6: test scene (`tests/art_scene/`, disposable, about 1,240 lines)
- **One command:** `& $env:GODOT_BIN --path . --scene res://tests/art_scene/art_scene.tscn`. It plays the
  street for about 20 s, fades, plays the interior for about 15 s, then repeats. The options are in
  `CLAUDE.md` and at the top of `art_scene.gd`.
- **Street:** 64×23 tiles (1,024 px, 1.6 screens wide). A building front with lit, dark and rainy windows and a
  door; three gas lamps; cobbles, flagstones and kerb; a canal edge and water; crates and a barrel.
  Moonlight fill.
- **Interior:** 25×13 tiles. A reading corner (two bookshelves and a chair), a rainy window and the door
  on the back wall, a desk cluster (desk, candelabra, chair, rug and the letter clue), and storage in a
  corner. One candelabra is the strong warm light, with weak window moonlight. The room sits in Night 1
  darkness with no light spill.
- **Adrian** walks a scripted route in all four directions (left is right mirrored), idling at the
  stops: walk at 10 fps, idle at 6 fps, 56 px/s, whole-pixel camera as in M2 (no camera changes).
- **Rain:** 1 px streaks in two layers. **Fog:** slow drifting layers.
- **Enhanced Senses** on a 10 s timer, active for 4 s: tone-curve dimming, crimson rim and pulse,
  1×1 particles. **Without Senses**, a warm glint. Details are in Art Bible §8.3.
- **Portrait panel:** the 64×64 portrait with a line of dialogue in a pixel-crisp label (the default
  font without anti-aliasing, Bone 2 on Night 2: exactly 2 colours).
- **Light falloff decision: smooth** (Art Bible §8.1). Stepped also passes readability but draws ring
  targets across Adrian and the rug.
- **One art fix came out of the scene:** the door's Stone 1 outline matched the masonry mortar and failed
  readability (0.19–0.24). It was removed, and the pale frame is the edge (Art Bible §4.2).

### Phase 7: validation (final runs, 2026-11-01)
- **Readability, smooth falloff** (`reports/art_scene/run6_smooth.log`): all 12 measurements pass, with
  edge fraction 0.938–1.0:

  | Location | State | Adrian | Door | Clue |
  |---|---|---|---|---|
  | Street | normal | 0.99 | 0.938 | 1.0 |
  | Street | Senses | 0.98 | 1.0 | 1.0 |
  | Interior | normal | 1.0 | 0.948 | 1.0 |
  | Interior | Senses | 0.98 | 1.0 | 1.0 |

  Stepped (`run6_stepped.log`) also passes all 12, with a minimum of 0.969.
- **GPU time, all effects on** (`--perf`, 300 frames):

  | GPU | Street | Interior |
  |---|---|---|
  | RTX 5070 Ti | 0.041 ms | 0.037 ms |
  | Radeon 610M | 1.063 ms | 0.765 ms |

  The target is under 8.35 ms.
- **Rendering unchanged:** `project.godot` is not modified, and the settings tests pass.
- **Jitter analysis:** not re-run on the M3 scene; the M2 result stands. The camera-motion check with
  real art is an M4 item (TDD §2.2).
- The validator, the tests, `check_asset` on all six assets and `check_ledgers` were run at the end.
  The results are in the handoff report.

### Outcome: **Mixed**
**Established (A):**
- the standards and the style spec sheet (Art Bible §11.2);
- a palette-locked source format;
- a working check pipeline;
- a full Adrian idle and walk set, a portrait, tiles and props;
- a lit scene that passes the readability and performance targets.

**Not established (B):**
- the generated-reference conversion route (§4) did not produce usable 32 px art (E1a image #1 failed;
  E2 was not run);
- at review, no asset was approved yet and D11 was open. Both were resolved at closure (section 11.6).

### Definition of done (section 7A), status
| # | Item | Status |
|---|---|---|
| 1 | Tooling, tests that fail on bad input, validator and GdUnit4 pass | **Met** |
| 2 | E1 recorded; E1b only after E1a, with an hour estimate | **Met.** E1a passed (Option B); E1b answered by full production, with an estimate of 6–12 person-hours and 30–60 for the full set |
| 3 | Test scene from one command: street (≥ 1.5 screens), interior, Adrian idle and walk in four directions, portrait, rain, fog, Senses on a timer | **Met** |
| 4 | Every asset has a licence row and a provenance entry; release check fails on non-approved assets, proven by a test | **Met.** The release check failed while the assets were `candidate`; after approval it passes (section 11.6) |
| 5 | Readability passes for Adrian and every interactable in both scenes; threshold fixed beforehand | **Met, with the timing disclosure in Phase 4** |
| 6 | Radeon 610M GPU time under 8.35 ms in both scenes | **Met** (1.063 ms worst) |
| 7 | Rendering settings unchanged; settings tests pass | **Met** |
| 8 | Outcome recorded with a style spec sheet or limitations report; **the owner's scene approval recorded** | **Met.** Outcome Mixed; scene and assets approved 2026-11-01 |
| 9 | $0, no subscriptions or commitments | **Met** |

### 11.5 Limitations
- **D11 is open.** The Claude-drawn tiles and props are `procedural` with Steam `uncertain: review`.
- **"Human-authored / AI-referenced" is the owner's label.** Claude, an AI tool, placed the pixels, from
  an AI-generated reference. The ledger method is `ai-referenced`, and the recommendation is to
  **disclose on Steam (Pre-Generated)** if these ship. The owner decides; human cleanup does not remove
  the obligation.
- **E2 (AI tile references) was not run.** It is optional.
- **Approval is needed** for the new frames (the back view, idle and walk), the portrait, the tiles and
  props, and the scene.
- **Mirrored left sprites** flip the baked-in light direction.
- **Thin Senses margins:** Adrian's body contrast with Senses on is 1.8–6.3. His edges carry the
  readability.
- **The interior camera is static** (the room fits on screen), so camera motion was tested on the street
  only.
- **No `LightOccluder2D`.** The interior avoids light spill by sitting in unlit darkness. Real
  locations still need occluders or masks (Art Bible §8.1).
- **The label uses Godot's default font** with anti-aliasing off. It is a stand-in until a real pixel
  font is chosen.
- **Animation quality is functional**, not polished: no hem sway, a simple passing pose.
- `tests/art_scene/` and `tests/tech_trial/` are disposable and are deleted before M4.

### 11.6 Closure (2026-11-01)
- **Owner approval** (consolidated review, relayed through ChatGPT):
  - Adrian's front, back and side sprites, idle and walk, and the portrait;
  - all 17 street tiles, 11 interior tiles, and 13 props and clues;
  - the test scene;
  - the pipeline, palette, lighting demonstration and automated validation.
- **D11 decided:** Claude-made art is `ai-pixel-map`, "AI-authored pixel maps / deterministically
  rasterized". It is not human-authored or procedural, and is disclosed on Steam as Pre-Generated AI
  content if shipped.
  - The tool gained this method value, with a test; no release rule changed.
  - `ai-referenced` now means person-drawn pixels only.
  - The E1a experiment frames were relabelled the same way.
- **Ledgers:**
  - all six asset files are `release-approved`, with the owner's final approval in `PROVENANCE.md`;
  - the hashes of the approved pixel maps and PNGs are recorded there, so a changed asset needs a new
    approval;
  - `check_ledgers --release` passes.
- **The outcome stays Mixed,** as recorded at review: the conversion route did not work at 32 px. With
  everything approved, the remaining B part is only that the pipeline is pixel maps, not conversion.
- **Future work, not M3** (the owner asked for these to be kept, not fixed now):
  - mirrored baked-in lighting;
  - thin Enhanced Senses contrast margins;
  - production light occluders;
  - the placeholder font;
  - animation polish (coat-hem movement);
  - deleting the disposable M2 and M3 test scenes when the relevant milestone requires it.
