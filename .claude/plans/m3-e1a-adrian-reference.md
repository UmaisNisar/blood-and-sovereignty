# M3 experiment E1a: Adrian's first character reference (execution checklist)

Status: **PASSED. The owner approved the front and side frames on 2026-11-01.** They were first
classified "human-authored / AI-referenced" (`ai-referenced`); at M3 closure the owner decided D11, and
they are now `ai-pixel-map` (AI-authored pixel maps, deterministically rasterized; Steam Pre-Generated). E1b and the rest of M3 were authorised the
same day (M3 plan §11). The history below is kept as it happened.

Previous status: **running under Option B (owner decision, 2026-11-01).**
- Image #1 failed the reference gate and is kept only as an unselected design reference.
- The first hand-built 32×32 front and side candidates exist and are **waiting for the owner's visual
  approval** (section 10).
- No cleanup beyond the candidates, no integration and no E1b until approved.
Parent plan: [m3-art-direction.md](m3-art-direction.md) §7. Scope is **static views only** (E1a). No
walk cycle, no keyframes (those are E1b, gated on E1a passing). $0. No rendering or camera changes.

## 0. Read first: the risks this brief is designed around

1. **The crimson accent does not help readability in greyscale.** Crimson 3 `#8C1A2B` has a greyscale
   brightness (ITU-R 601 luma) of 62. Crimson 4 `#B8293D` has 86. The M2 trial-room floor uses Stone 1–3,
   with luma 44–96. In greyscale the accent disappears into the floor. It helps in colour only.
2. **A "dark coat" collides with dark floors by value.** Night 5 `#3D5278` has luma 80, which is in the
   middle of the trial-room floor. That is why the synthetic fixture's navy coat read weakly. On a
   Night 3 street (luma 41) the same coat is fine. The coat therefore stays **mid-dark (Night 4–6), never
   Night 1–3** (Art Bible §4.3). On stone floors, separation comes from four things:
   - a pale shirt strip down the chest (Bone, luma 175–221);
   - the face;
   - lighter, warmer boots;
   - the Night 1 outline (luma 14.5).
3. **The stylised proportions can fight "dangerous".** Art Bible §5.1 asks for roughly 2.5 heads in
   28–30 px. A realistic 7-head figure converted to 30 px has a head of about 4 px, and cleanup becomes
   redrawing. The owner asked that Adrian must not look cute or childlike. So the reference asks for
   **about 3 heads tall**, still within the gate (2.2–3.3 heads), with explicitly adult features. The
   menace comes from posture, silhouette and expression.
4. **ChatGPT does not honour hex codes or turnaround consistency reliably.** The side view is the usual
   place for drift: coat length, collar or height. Colour accuracy comes from quantisation and cleanup,
   not from the prompt. The prompt names colours in words plus approximate values.
5. **Green-screen spill.** Anti-aliased edges against the green background leave green-tinted pixels.
   After quantisation they show up as Moss-ramp colours, which Adrian's design never uses. Their count is
   a measurable cleanup signal.
6. **Authorship.** Claude wrote this prompt. That does not make the image human-authored. The human
   contribution is the owner's selection, plus manual cleanup **only if the owner does it** (section 8).
   Human cleanup never removes the Steam disclosure: a frame derived from a generated image is
   disclosed either way.

## 1. Approved character design (owner, 2026-11-01)

**Adrian Vale:**
- male, 27, a former investigative journalist;
- **medium warm skin with natural peach-brown undertones**;
- short dark-brown hair, no hat;
- a **mid-dark navy or charcoal coat ending just below the knee**;
- a **turned-up collar with crimson lining** visible on both sides of the face;
- a **narrow pale shirt strip** down the chest;
- **lighter brown boots**;
- a dark, clean outline;
- intelligent, restrained and quietly dangerous.

**Direction:**
- an 1890s-inspired fictional northern European port city, with a gothic atmosphere;
- understated clothing and practical historical silhouettes;
- no vampire clichés: no cape, no glowing eyes, no oversized fangs, no unnecessary ornament;
- **not cute or childlike** despite the compact proportions. His menace comes from posture, silhouette
  and expression.

**How the brief applies three points (raise any of them before generating if this reading is wrong):**
1. **Skin and the vampire shift.**
   - The prompt uses the owner's description as written: warm, peach-brown undertones.
   - Art Bible §3.2 shows vampires by a desaturated, cooled shift of their own skin ramp. That
     contradicts "warm" in the image, so the prompt asks only for faintly shadowed eyes.
   - The shift is applied later, when Adrian's skin ramp is built. The palette has only five skin
     starting tones so far, and the face is about 4×4 px at 32×32.
   - This is an open palette task. It does not block E1a.
2. **"Plain, neutral background."** The prompt keeps a **flat pure green**, not a neutral grey:
   - green is plain and is the colour furthest from everything in the design;
   - a mid grey sits within about 55 levels per channel of the boots, skin and coat highlights;
   - a light grey such as `#D0D0D0` sits within about 25 of the pale shirt.
   
   So with grey, removing the background could eat into the figure. If the owner wants grey anyway:
   flat `#808080`, with the tolerance kept at or below 20.
3. **"Dark, clean outline."** The sprite's outline is added at conversion (`--outline=#0B0E1A`, Night 1,
   the coat's own darkest colour), then made selective by hand (§4.2). The reference asks for crisp
   edges and only thin contour lines: a thick drawn outline would downscale into a second, muddy dark
   ring inside ours.

## 2. Execution gate (all must be true before the first image)

**State:** the first two items were confirmed by the owner on 2026-11-01 (data controls OFF; terms and
image-generation policies reviewed that day). The confirmation reached Claude after image #1 was
generated. The answers on specific clauses were not provided.

- [ ] **Owner:** "Improve the model for everyone" is off (ChatGPT → Settings → Data Controls). Record
      the date.
- [ ] **Owner:** the live OpenAI pages are read. Claude could not fetch them (HTTP 403). For an account
      in Canada:
  - the Terms of Use, rest-of-world version: https://openai.com/policies/row-terms-of-use/
  - the Usage Policies: https://openai.com/policies/usage-policies/

  These URLs are from memory, because the site blocks automated access. If one has moved, use the
  Terms and Policies links in ChatGPT itself. The owner reports four answers, and Claude records them in `assets/PROVENANCE.md` (tools table):
  1. Who owns the output, and is there any restriction on commercial use?
  2. Does anything restrict using generated images in a commercial game?
  3. What do the pages say about imitating living artists, styles or existing characters?
  4. Does the free plan have different output terms?
- [ ] **Owner:** the generation is done on the free plan (no subscription, $0).
- [ ] **Claude:** the validator passes, and all 51 GdUnit4 tests pass on the current tree.
- [ ] **Claude:** the M3-T1 tooling is committed or confirmed unchanged, so the conversion is
      reproducible. Record the commit hash in the provenance record.

## 3. The reference-generation brief

### 3.1 Rules for the session
- **One new ChatGPT conversation** for this asset. Every follow-up stays in it.
- **No uploaded images.** E1a is text-only; there are no approved project images to reuse yet.
- **At most 6 images in total**, counting the first one. Each follow-up changes **one thing**.
- **Download each image with ChatGPT's download button.** Never take a screenshot: it removes the C2PA
  metadata.
  - Save them to `reports/e1a/generated/`, which Git ignores, so rejected images never enter version
    control and Claude can read them.
  - Name them `adrian_ref_e1_01.png` to `_06.png` in generation order.
  - Only the selected image is later copied to a tracked path.
- **Hand-over to Claude:** the image files, plus a text file `reports/e1a/generated/prompts.txt` with
  every message sent, verbatim, numbered by the image it produced. Note any refusal or rewrite there too.
- Copy each prompt **verbatim** into the record (section 7) as it is sent, with the image number it
  produced.
- **Stop early** when an image passes the reference gate (section 4).
- **Stop at 6** even if nothing passes. That is a finding, not a reason to keep going.
- If ChatGPT refuses or rewrites the request, record what it said. Don't work around a refusal.

### 3.2 Prompt 1 (final; send exactly as written)

```text
Character turnaround reference sheet of an original character, to be used as reference for a small top-down pixel-art game sprite. Wide landscape image.

LAYOUT: Perfectly flat, solid pure green background (#00FF00) everywhere: no floor, no ground shadow, no gradient, no vignette, no text, no labels, no border. The same character shown three times, left to right: FRONT view, SIDE view facing right (true profile), BACK view. Full body from the top of the head to the soles of the boots, nothing cropped. All three views are exactly the same height, stand on the same invisible horizontal line, and are evenly spaced with clear green space between them, never overlapping. Orthographic, eye level, no perspective.

CHARACTER: Adrian, a 27-year-old man, a former investigative journalist in a fictional northern European port city in the 1890s, with a gothic atmosphere. He has medium warm skin with natural peach-brown undertones. He has recently become a vampire, which shows only as faintly shadowed eyes. He looks intelligent, observant and restrained, with a quiet, dangerous presence: upright and very still, shoulders squared, chin slightly lowered, a level, watchful, unsmiling gaze, mouth closed.

PROPORTIONS: Stylised and compact so it stays readable at very small size, about 3 heads tall, but clearly an adult man and never cute, chibi or childlike: a narrow adult face with a defined jaw and straight brows, a lean build with squared shoulders. Arms hang straight down at his sides, close to the body. Feet slightly apart, both boots fully visible. The same neutral standing pose in all three views.

CLOTHING, practical and understated, identical in all three views:
- a single-breasted wool overcoat that ends just below the knee, worn open, mid-dark navy-charcoal, clearly lighter than black
- a high turned-up overcoat collar whose inner lining is deep crimson, visible on both sides of the face; the crimson shows only on the collar and lapel edges, the same on both sides
- an off-white shirt with a high collar, a dark charcoal waistcoat and a narrow dark necktie, so a narrow pale vertical strip shows down the centre of the chest
- dark grey trousers
- lighter brown leather ankle boots, clearly lighter and warmer than the trousers and the coat
- short dark-brown hair, slightly untidy, no hat
- no jewellery, no props, no bag, nothing in his hands, no ornamentation
- the outfit is left-right symmetric

STYLE: Clean flat-colour illustration with simple cel shading (2 to 3 tones per material), bold readable shapes, crisp clean edges with only thin dark contour lines, very little texture, no fine patterns, stripes or embroidery. Soft even light from the top left, no rim glow, no dramatic lighting. Muted cold palette: navy, charcoal, off-white and brown, with deep crimson as the only accent colour.

DO NOT INCLUDE: a cape or cloak, fangs, glowing or red eyes, blood, bats, a top hat, slicked-back hair, a widow's peak, a lace jabot or ruffled cravat, a medallion, a cane, any weapon, or decorative ornament. Not pixel art. Not cute.
```

**Why the prompt is written this way:**
- **"Not pixel art."** Generated "pixel art" has an irregular fake grid that converts worse than clean
  flat shapes.
- **Pure green background.** It is the colour furthest from everything in the design, so background
  removal can use a wide tolerance without eating the coat.
- **Side view facing right.** It becomes `right`; `left` is its mirror, which is why the outfit is
  symmetric.
- **No artist names, game titles or images.** Art Bible §10.

### 3.3 Follow-up prompts (one fix per message, only when needed)

| If the image has this problem | Send |
|---|---|
| The side or back view doesn't match the front (coat length, collar, colours, height) | `Keep the character and outfit exactly the same. Redraw only the SIDE and BACK views so they match the FRONT view exactly: same coat length, same collar, same colours, same height. Change nothing else.` |
| Realistic proportions (head much smaller than a third of the height) | `Same character, same outfit, same layout. Make the proportions more stylised: about 3 heads tall, larger head, compact body, still clearly an adult man. Change nothing else.` |
| Looks cute, chibi or childlike | `Same character, outfit and layout, but he must read as a grown man, not cute: a narrower adult face with a defined jaw, smaller eyes, straight brows, squared shoulders, a still and watchful stance. Change nothing else.` |
| The coat is near-black | `Same image, but make the overcoat one step lighter: a mid-dark navy-charcoal, clearly lighter than the darkest shadows. Keep the crimson only on the collar lining. Change nothing else.` |
| The background isn't flat (shadow, floor, gradient) | `Same image, but the background must be one perfectly flat pure green (#00FF00) with no shadow under the feet, no floor and no gradient. Change nothing else.` |
| A cliché crept in (cape, fangs, glowing eyes, top hat) | `Same image, but remove the [item]. Change nothing else.` |
| Views are cropped, overlapping or a different size | `Same character and outfit. Show all three views complete from head to boots, the same height, standing on one line, with clear space between them. Change nothing else.` |

## 4. Reference gate (before any conversion)

Claude measures; the owner judges. An image must pass every row to be selected.

| Check | Who | Pass when |
|---|---|---|
| Three complete views (front, right-facing side, back), uncropped, not overlapping | Claude measures the bounding boxes | All three are found, and each is surrounded by background |
| Same height across views | Claude | Heights within 3% of each other |
| Background | Claude samples it | One flat colour. Its measured value and spread are recorded and later passed to `--background` explicitly |
| Proportions | Claude | Head height is 30–45% of body height (about 2.2–3.3 heads) |
| Same character in all views | Owner | Same coat length, collar, crimson placement, hair, boots and colours |
| Brief followed | Owner | Mid-dark coat (not black), pale chest strip, crimson only on the collar lining, warm boots, nothing from the "do not include" list |
| Intelligence, restraint, a quietly dangerous presence; adult, not cute or childlike | Owner | Judged on the full-size image (the 32×32 sprite cannot carry expression) |
| Approved design details | Owner | Medium warm skin, short dark-brown hair, coat just below the knee, crimson collar lining on both sides, pale shirt strip, lighter brown boots |
| Originality | Owner | Does not resemble a specific existing character, actor or artwork. If in doubt, reject it |
| No stray marks | Owner and Claude | No text, signature-like marks or logos |

## 5. Conversion (Claude, after selection)

1. The owner copies the selected original, unmodified, to
   `art_source/ai/adrian_ref_e1/adrian_ref_e1_original.png`.
2. Claude records:
   - its SHA-256 hash and pixel size;
   - whether a C2PA manifest is present. This is a read-only byte check, and the method is recorded.
3. Claude measures the background colour and each view's region. These are measurements of the image,
   not guesses.
4. For the **front** and **side** views (the back view stays a reference only), convert three variants
   into `art_source/experiments/e1/`. All use the existing tool options, and the input is never
   modified:

   | Variant | Options added to `--in=… --region=<view> --background=<measured> --background-tolerance=<N> --trim --size=32x32 --outline=#0B0E1A` |
   |---|---|
   | **V1 (preferred)** | `--resize=area` |
   | V2 | `--resize=nearest` |
   | V3 | `--resize=area --alpha-threshold=160` (tighter edges, less green spill) |

   - The tolerance starts at 40 and is raised only while the coat stays intact. The value is recorded.
   - The outline gives a 30 px figure plus a 1 px outline: the §5.1 height, with the feet on row 30
     and the outline on row 31.
   - Every exact command line goes into the record.
5. Write one comparison sheet per view with `--sheet`, and one combined review sheet in the ignored
   `reports/e1a/` folder. The review sheet shows the variants at 1×, 2× and 4×, their silhouettes, and
   the colour count and Moss-pixel count of each.
6. The owner picks one variant per view for cleanup. **The default is V1 (area).**

## 6. Cleanup (time-boxed)

- **60 minutes per frame**, logged in minutes. The owner works in Pixelorama or LibreSprite; Claude
  works by editing pixels in code. **Who does it is recorded.** If the time box runs out, stop and
  record the state; don't extend it.
- **Targets:**
  - remove green spill (Moss pixels: 0);
  - the coat on a consistent Night 4/5/6 ramp, with no coat pixels in Night 1–3 except the outline;
  - a pale shirt strip of at least 1 px wide, at least 3 px tall;
  - the crimson collar lining on both sides, about 2–8% of the figure's pixels;
  - two eye pixels and a readable head shape;
  - boots in the Wood ramp, separated from the outline (the fixture's boots merged into it);
  - the selective outline from §4.2: lighter or absent on lit top-left edges;
  - a symmetric front view;
  - the same palette entries per material in both views.
- Save the editable source beside the PNG. The cleaned frames are
  `art_source/experiments/e1/adrian_e1_front.png` and `adrian_e1_side.png`.

## 7. Evaluation (E1a passes only if every row passes)

| # | Criterion | Measured (Claude) | Judged (owner) |
|---|---|---|---|
| 1 | Proportions and silhouette | Body 14–16 px wide (record the actual value), 28–30 px tall; head height recorded; `check_asset.gd --size=32x32 --baseline=31` exits 0 | The solid black silhouette at 1× reads as Adrian: open coat, turned-up collar |
| 2 | Front and side consistency | Same height (±1 px), same head size (±1 px), same palette entries per material | Same character |
| 3 | Palette and outline | Palette membership, no pure black or white, alpha 0/255 only, Moss pixels 0 | The outline is applied the same way in both views |
| 3a | Approved clothing details recognisable | Per frame, the pixels in each detail's palette ramp: crimson collar lining on both sides of the head; pale shirt strip (Bone) at least 1×3 px; boots (Wood) separate from the trousers and outline; hair (dark brown) distinct from the coat | At 1× and 2× you can point to the collar, the shirt strip, the boots and the coat length |
| 3b | Readability at native size | Review sheet at 1× (no zoom) on a checkerboard and on flat Night 2 and Stone 2 patches | At 1×: a man in a long coat, front and side distinguishable, not a blob |
| 4 | Contrast against dark environments | No coat pixels in Night 1–3 except the outline. Greyscale brightness of the figure versus the surrounding floor is **reported for information only**: the pass threshold is set in Phase 4, before any art is judged against it | In greyscale the figure stands out from the floor by brightness, in the trial room and on a flat Night 3 patch (a stand-in for a night street) |
| 5 | Readability in the M2 trial room | Captures at 1× and 2×, in normal colour and greyscale, standing and with `--walk`, using `--sprite=<png>`. No change to the trial room's rendering or camera | Readable at 1× in candlelight and in shadow |
| 6 | Crimson accent | Crimson pixels make up 2–8% of the figure, on both sides | Visible in colour at 1×; reads as an accent, not as "the red character" |
| 7 | No vampire clichés, period-appropriate | n/a | No cape, fangs, glowing eyes or Dracula collar. Reads as an 1890s man |
| 8 | Cleanup time and repeatability | Minutes per frame, within 60 each. Also counted: generations used (of 6), follow-ups needed, and the conversion settings that had to be tuned by hand | The time is acceptable, and the workflow is practical to repeat for other characters. Claude adds a one-paragraph estimate: what a second character would cost with the same steps |

**Result:** the owner records pass or fail per row, in the M3 plan §7. **E1b starts only if every row
passes.** On failure, follow the plan: a placeholder or a free sprite, plus findings for the
limitations report.

## 8. Provenance record templates (filled in while E1a runs, before anything is committed)

### 8.1 Rows for the `assets/PROVENANCE.md` Assets table

| Asset id and path | Method | Tool or code (and who wrote the code) | Created (date) | Prompt and settings, or code reference | Reference inputs (own approved images only) | Manual modifications (what, by whom, time) | Steam classification | Final approval (owner, date) or "not approved" |
|---|---|---|---|---|---|---|---|---|
| `adrian_ref_e1`: `art_source/ai/adrian_ref_e1/adrian_ref_e1_original.png` | `generative-ai` | ChatGPT built-in image generation (OpenAI), free plan | YYYY-MM-DD | See "Generation record: adrian_ref_e1" (prompts verbatim) | None (text-only) | None. The original is archived unmodified | Yes (Pre-Generated) **if any derivative ships** | Not approved (reference, `candidate`) |
| `adrian_e1_front`: `art_source/experiments/e1/adrian_e1_front.png` | `generative-ai` **or** `ai-assisted` (decision rule below) | `tools/art/convert_reference.gd` at commit `<hash>` (written by Claude), then cleanup in `<Pixelorama / LibreSprite / code>` | YYYY-MM-DD | Conversion commands in the generation record | `adrian_ref_e1` (front view) | `Human: <list / none> (<N> min); Claude: <list / none> (<N> min)` | Yes (Pre-Generated) if shipped | Not approved (`candidate`) |
| `adrian_e1_side`: `art_source/experiments/e1/adrian_e1_side.png` | as above | as above | YYYY-MM-DD | as above | `adrian_ref_e1` (side view) | `Human: <list / none> (<N> min); Claude: <list / none> (<N> min)` | Yes (Pre-Generated) if shipped | Not approved (`candidate`) |

**Method decision rule:**
- `ai-assisted` only if **a human (the owner)** substantially changed the pixels: redrawn areas, not
  just removed artefacts. Record what changed and the time spent.
- Conversion alone, artefact cleanup, or **any cleanup done by Claude** leaves the frame `generative-ai`.
  An AI tool's edits are not a human contribution.
- **The original is always `generative-ai`.**
- **Steam:** both methods are disclosed as Pre-Generated AI content if they ship. Human cleanup does not
  remove the disclosure obligation; it only changes what the copyright record can claim.
- In the "Manual modifications" column, write human and AI-tool edits separately: `Human: … (N min);
  Claude: … (N min)`.

### 8.2 Generation record block (appended to `assets/PROVENANCE.md` under "Generation records")

```markdown
### Generation record: adrian_ref_e1
- Experiment: M3 E1a (static character reference). Status: candidate.
- Tool: ChatGPT built-in image generation (OpenAI). Plan: free. Model as shown in the UI: <name or "not shown">.
- Data controls: "Improve the model for everyone" off, confirmed by the owner on <date>.
- Terms: live pages confirmed by the owner on <date>; summary in the tools table above.
- Generated by: the owner, <date>, in one conversation. Prompt written by Claude and approved by the owner.
- Images generated: <n> of at most 6. Selected: #<k>.
- Prompts, verbatim and in order:
  1. <prompt 1> → image #1: <kept / rejected: reason>
  2. <follow-up> → image #2: <kept / rejected: reason>
- Refusals or rewrites by ChatGPT: <none / text>.
- Selected original: adrian_ref_e1_original.png, <W>×<H> px, SHA-256 <hash>, downloaded with ChatGPT's
  download button (not a screenshot). C2PA manifest present: <yes / no> (checked by <method>).
- Rejected images: kept only in the ignored `reports/e1a/generated/` folder, never in a tracked path.
- Reference inputs: none (text-only prompts).
- Owner checks: no resemblance to an existing character, actor or artwork: <confirmed / note>.
- Conversion (Claude, convert_reference.gd at commit <hash>):
  - background <#RRGGBB measured>, tolerance <N>;
  - front region <x,y,w,h>; side region <x,y,w,h>;
  - exact commands: <V1, V2, V3 per view>;
  - chosen variant: front <V?>, side <V?>.
- Modifications, recorded separately by who made them (none of them changes the Steam answer):
  - Human (owner) edits: adrian_e1_front in <tool>, <N> min: <changes / none>.
    adrian_e1_side in <tool>, <N> min: <changes / none>.
  - AI-tool (Claude) edits: adrian_e1_front, <N> min: <changes / none>.
    adrian_e1_side, <N> min: <changes / none>.
  - Automated conversion (deterministic tool): as listed above.
- Human contribution (for the copyright record): the owner's selection of image #<k>; <the owner's
  pixel edits, or "none: cleanup by Claude">.
- Production method: front <generative-ai / ai-assisted>, side <…>. Steam: Pre-Generated if shipped.
- E1a result: <pass / fail per criterion, see the M3 plan §7>.
- Final approval: not approved (E1 candidates are never release assets without a separate approval).
```

**`assets/ASSET_LICENSES.md`:** no rows yet. E1 files stay under `art_source/`, and that ledger covers
`assets/`. A row is added only if a frame is later imported into `assets/`.

## 9. Files E1a creates

| Path | Tracked? | Content |
|---|---|---|
| `art_source/ai/adrian_ref_e1/adrian_ref_e1_original.png` | Yes, once approved for commit | The selected original, unmodified |
| `art_source/experiments/e1/` | Yes, once approved for commit | Variants, comparison sheets, cleaned frames and editable sources |
| `reports/e1a/generated/` | No (ignored) | Every downloaded generation (`adrian_ref_e1_01.png` …) and `prompts.txt`. The empty folder was created on 2026-11-01, ready for the owner |
| `reports/e1a/` | No (ignored) | Review sheets and trial-room captures |
| `assets/PROVENANCE.md` | Yes | Rows and the generation record above, filled in while E1a runs |

No change to `project.godot`, rendering, the camera, the tools or the tests. If E1a turns out to need a
tool change (for example a figure-height option), Claude stops and asks first.

## 10. Execution log

### Image #1 (reported 2026-11-01)

**Inputs and gate:**
- **Gate:** the data-controls and terms confirmations were not received before generation.
- **Prompt text:** not provided (see the provenance record).
- **Original:** `reports/e1a/generated/adrian_ref_e1_01.png`, copied unchanged (SHA-256 `09794e78…30a74`).
  It has a C2PA manifest from ChatGPT (gpt-image), created at 2026-11-01T22:36:40Z.
- The measurements below were taken on the chat copy. That copy is pixel-identical to the original,
  so they apply unchanged.

**Reference gate result: fails. Not selected; no conversion run.**

| Check | Result | Evidence |
|---|---|---|
| Views complete, uncropped, separated | Pass | Four views, not three: front, right, back, left. Spans x 408–605, 649–789, 847–1037 and 1085–1220 |
| Same height | Pass | 623–626 px (within 0.5%) |
| Flat background | Pass, for the turnaround area | Measured around (2, 151, 1): R 0–3, G 148–154, B 0–3 |
| **Layout and no text** | **Fail** | A full design sheet, not a plain turnaround: a portrait panel with the name, age, "Vampire" and a tagline; three head studies; four detail crops; a colour chart; a measurement line with text |
| **Proportions (head 30–45% of height)** | **Fail** | The head is about 68 of 626 px, about 11%: **about 9 heads tall**. The sheet's own label says "≈ 3 heads tall (for 32×32 sprite)", which is false. At 30 px tall the head would be about 3 px |
| Same character across views | Pass (Claude's view; owner to confirm) | Coat, collar, waistcoat, boots and hair agree across all four views |
| **Brief: coat mid-dark, not black** | **Fail** | Median greyscale brightness (luma) of the coat band is 29–32 in every view. That is Night 2–3, the background values (Art Bible §4.3) |
| **Brief: pale shirt strip down the chest** | **Fail** | Shirt visible only as a V at the throat. A brown waistcoat covers the chest |
| Brief: crimson collar lining on both sides | Pass | Visible on both sides in the front view |
| Brief: lighter brown boots | Pass | Clearly lighter and warmer than the trousers |
| Brief: style (flat colour, little texture) | **Fail** | Painterly and realistic, with weathered fabric texture and many brass buttons. It will quantise noisily |
| No clichés; adult, not cute | Pass | No cape, fangs or glowing eyes. Clearly an adult man |
| Skin, presence, originality | Owner to judge | – |

### Option B: hand-built 32×32 sprites (owner decision, 2026-11-01)

**Decision.** Image #1 is an **unselected visual design reference only**. It stays in the ignored
`reports/e1a/generated/` folder and is not copied to `art_source/ai/`. The 32×32 sprite is built largely
by hand from the owner's approved brief, with the master palette. This replaces sections 4–6 for these
candidates. The original question (can a converted ChatGPT reference become a sprite?) is answered for
image #1: **not at realistic proportions** (see the diagnostic conversion below).

**Who drew it.** Claude placed every pixel, as a text pixel map. There are **no human pixel edits**. The
production method is therefore not `ai-assisted` or `human-made` (see the provenance rows).

#### Candidates and review files

| File | What |
|---|---|
| `art_source/experiments/e1/adrian_e1_front.png` | Front candidate (source pixel map `adrian_e1_front.txt`, with its legend) |
| `art_source/experiments/e1/adrian_e1_side.png` | Side candidate, facing right (`adrian_e1_side.txt`) |
| `reports/e1a/e1a_adrian_review.png` (ignored) | Review sheet: reference and sprites, silhouettes, 1×/2×/4×/8×, greyscale, diagnostic conversions, candle-room renders and crops, measurements |
| `reports/e1a/room_front.png`, `room_side.png`, `room_front_walk.png` (ignored) | M2 candle-room captures: Forward+, RTX 5070 Ti, rendering and camera unchanged |
| `reports/e1a/diagnostic/` (ignored) | Automatic area and nearest conversions of the reference's front and side views, plus sheets. Not candidates |
| `reports/e1a/draw.py`, `compose.py` (ignored) | Copies of the scratch scripts that render the pixel maps and the review sheet |

#### Where each design element came from

| Element | Source |
|---|---|
| Coat colour role, coat length, crimson collar lining on both sides, pale shirt strip, lighter brown boots, short dark-brown hair, medium warm skin, about 3 heads, adult and not cute, quietly dangerous | **Owner's approved brief** (section 1; the owner's words) |
| Open single-breasted coat with a waistcoat under it; turned-up collar shape; ankle-boot style; untidy fringe; stern level brows | **Generated reference** `adrian_ref_e1_01`, used visually. No pixels were copied or converted |
| Pixel proportions (head 9 of 30 rows, body 15 px wide); colour choices; the waistcoat reduced to 1 px either side of the shirt strip; brows as the main expression; the vertical collar block that gives a shoulder step; the side-view lining placement; the 1 px nose; hands; top-left light shading | **Claude's interpretation** |
| Omitted from the reference | Brass buttons, cuff tabs, the back half-belt, fabric texture, the waistcoat pattern, stubble. Not readable at 32×32 |

#### Routine decisions (recorded, not escalated)

- **Coat ramp: Night 4/5/6, with Night 5 `#3D5278` as the base.**
  - It is the darkest base that keeps a 3-tone ramp outside Night 1–3 (Art Bible §4.3).
  - Night 4 as the base (luma 58) would sit at the trial-room floor's own brightness.
- **Waistcoat and dark trousers: Stone 1/2.** The eyes are Night 2. Neither is coat.
- **Outline: uniform Night 1.** The selective §4.2 outline (lighter or absent on lit edges) is left for a
  later pass.
- **Source format: a text pixel map** with a legend, so every pixel is reviewable and diffable. The PNG is
  rendered from it.
- **Diagnostic conversion of the reference** with the existing tool, to answer E1a's area-versus-nearest
  question. It is not a candidate.
- **No pipeline, palette, tool, rendering or camera change.**

#### Measurements (Claude)

| Criterion (section 7) | Front | Side |
|---|---|---|
| Size, with 1 px outline | 17 × 30 (body 15 × 28) | 12 × 30 (body 10 × 28) |
| Head | 9 of 30 rows (about 3.3 heads) | 9 of 30 rows |
| `check_asset.gd --size=32x32 --baseline=31` | valid (exit 0) | valid (exit 0) |
| Colours / Moss pixels | 17 / 0 | 16 / 0 |
| Crimson share (target 2–8%) | 14 px, 3.6% | 6 px, 2.2% |
| Pale shirt strip (at least 1×3) | 1 px wide, rows 11–19 (3 px at the collar) | 1 px at the chest front, rows 11–16 |
| Coat pixels in Night 1–3 | none | none |
| Front/side consistency | Same height (30), head rows (2–10), hem row (25), boot rows (28–30); identical colour per material | – |
| Candle room, median greyscale of figure vs floor | 62 vs 35 (ratio 1.8), standing | 63 vs 35 (1.8), standing |
| Candle room, walking (front) | 54 vs 45 (1.2), lighter floor patch | – |
| Build time | About 20 min of Claude's session time, 4 revisions; 0 human minutes | Same session |

The brightness ratios are **for information only**. The pass threshold is set in Phase 4, before art is
judged against it.

**Diagnostic conversion of the reference (area vs nearest):**
- Both modes keep the reference's realistic, roughly 9-head figure, so the head is about 3 px and the
  face is lost.
- Area: 11 colours (front), 9 (side); cleaner and flatter.
- Nearest: 16 and 13 colours; more texture noise and stray colours.
- Area stays the preferred method. Neither result is a usable starting point at that proportion.

#### Compromises imposed by 32×32

1. **Expression.** The face is 7 × 5 px: two eye pixels, two brow pixels and a nose shade. "Quietly
   dangerous" rests on the brows, the still, upright stance and the dark outline. No mouth or jaw detail.
2. **Proportions.** About 3.3 heads keeps the face readable, but it is stylised by nature. The adult
   reading comes from the shoulder width (15 px against a 7 px face) and the straight stance. Going to
   about 4 heads would shrink the face to about 5 px and lose the eyes.
3. **No vampire skin shift.** The palette has only five skin starting tones, with no desaturated or
   cooled variants. The skin uses Skin start 2/3 unshifted. Showing the shift needs a palette extension
   (Art Bible §3.2 ramps); it is proposed, not done.
4. **The coat reads as mid navy, not near-black.** That is deliberate, for contrast. A darker coat merges
   with stone floors in greyscale.
5. **Little crimson in the side view** (6 px). In profile the lining shows only at the collar's front
   edge and top.
6. **Simplified clothing.** The waistcoat is two 1 px columns; buttons, cuffs, belt and texture are gone.
   The hem at row 25 leaves 2 rows of trouser above 3 rows of boot, an approximation of "just below the
   knee".
7. **Shading versus mirroring.** The light is baked from the top left. Mirroring the right-facing side
   view to make "left" flips the light. This matters for the four-direction set (later, not E1a).

#### Decisions requiring owner approval

1. **Visual approval** of the front and side candidates, or revision notes.
2. **Method label** for Claude-drawn pixels (D11, open). Proposed: `procedural` (a code-specified pixel
   map by an AI tool), with Steam **Yes (Pre-Generated) if shipped**, because a generative-AI image
   informed the design.
3. **Palette extension** for Adrian's skin: a warm human ramp plus a desaturated, cooled vampire variant
   (Art Bible §3.2). This changes `gravenholm.gpl`, the swatch and Art Bible §3, and the palette tests
   follow.
4. **E1a verdict and the E1b gate.** The section 7 criteria the owner judges are skin, presence,
   readability at 1× and in the room, and clichés. E1b needs explicit approval.
