# M3 plan: art direction test and asset pipeline ($0, AI-assisted)

Status: **ready to start; waiting for the owner to approve the first task.** All planning decisions were
approved on 2026-11-01. Nothing is generated, downloaded or built until the owner approves the first
implementation task (section 6, Phase 1).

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
| Unchanged | $0 budget; no subscriptions, purchases, financial commitments or contact with artists; no downloading assets without approval; a commercial Steam release remains possible; cohesion over gap-filling; Enhanced Senses as the effect test; one Adrian portrait desired (placeholder allowed); NPC and attack swing deferred; all rendering and camera decisions |

### Still open
| ID | Decision | Blocks M3 start? | Recommendation |
|---|---|---|---|
| E1a precondition | **Confirm ChatGPT's live terms** before the first generation, as Art Bible §10 requires ("review the terms of each image-generation service before its first use"). Automated access to OpenAI's policy pages was blocked (section 2) | No: M3 starts with tooling, which generates nothing. **Yes for E1a's first image** | The owner reads the output-ownership and commercial-use clauses and the usage-policy wording on artist styles and characters. Claude records the result in `assets/PROVENANCE.md` |
| D11 | How Claude-made assets (procedural or code-specified pixels) are labelled | No | Classify them as `procedural`, set Steam's classification to `uncertain: review`, and label them placeholders until the owner reviews each one |
| D12 | Licence tolerance for free third-party assets | No (only matters if they are used) | CC0 preferred; CC-BY and OGA-BY with credits; CC-BY-SA case by case; avoid GPL-only and unclear custom licences |
| Q-52 | AI-generated images in store pages and marketing (no, until decided) | No | Decide before M19 |
| Q-23 (rest) | Target release date; firm commercial decision | No | Before M12 or M13 |
| D8, D9, D13 | Palette approach; environment path; scale flexibility | No; decided during M3 | – |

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
   - downscale to the target canvas with area sampling (several variants compared), never nearest from
     a noisy source;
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

### Phase 1: minimal tooling (Claude). This is the first implementation task; no images are generated
- The master palette as a `.gpl` file plus a swatch.
- The conversion script (workflow step 3).
- A first checker (size, palette, alpha, baseline), with tests that are shown to fail on bad images.
- One small option in the disposable M2 trial room to load a sprite PNG as the walking figure, for the
  readability test.

### Phase 2: experiment E1 (section 7)
- ◆ Decide whether to continue with this pipeline for characters, or fall back to a placeholder or a
  free sprite.

### Phase 3: the environment path (proposed time box: two working days of research)
- **E2:** street and interior texture references from ChatGPT; build 6–10 tiles for one wall and one
  floor; test tiling and the 3/4 view under the M2 lighting.
- **In parallel,** free-asset research from public pages only, with a shortlist scored on licence,
  provenance, grid, cohesion and coverage.
- ◆ Recommend one cohesive approach, or greybox. Downloading any third-party asset needs approval.

### Phase 4: full tooling (Claude)
- Pixel-alignment and frame-consistency checks.
- A ledger and provenance check: every file under `assets/` has a row and a production method, and a
  release-mode run fails if any referenced asset is not `release-approved`.
- The greyscale readability metric.

### Phase 5: test assets
- Adrian's walk (6 frames) and idle (4 frames) in four directions, or the reduced placeholder set.
- One 64×64 portrait.
- Tiles and props by the chosen path.

### Phase 6: scenes and atmosphere (Claude)
1. Build the layout, apply the M2 lighting rules, and use a scripted camera that follows the approved
   rules.
2. Add rain, fog and **Enhanced Senses** (the world dims; clues get a crimson rim, a pulse and 1×
   particles; no bloom or blur; it passes the greyscale test).
3. ◆ The owner approves the compositions.

### Phase 7: validation and outcome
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

**E1a: static references** (always done)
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
1. Approve the first implementation task.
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
