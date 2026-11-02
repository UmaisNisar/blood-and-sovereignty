# Asset Provenance Ledger

Every asset **made for this project** gets an entry here **before** it is committed, whether it was
generated, procedural, hand-made or AI-assisted. It also needs a matching row in
[ASSET_LICENSES.md](ASSET_LICENSES.md), where its release status lives. Third-party assets are recorded in
ASSET_LICENSES.md only. Rules: [Art Bible §10 and §11.1](../docs/ART_BIBLE.md#10-asset-licensing-requirements).

This ledger exists for three reasons:
- it records each asset's **actual production method**;
- it is the source for Steam's Content Survey, where shipped Pre-Generated AI content is disclosed;
- it records the **human modifications and creative contributions**, because purely AI-generated
  material may not be protected by copyright, and shows that no copyrighted characters, game sprites or
  other artists' work were used as references.

## Production methods

| Method | Meaning | Steam "Pre-Generated AI content" |
|---|---|---|
| `generative-ai` | Produced by a generative image model (for example ChatGPT image generation). Used after only mechanical processing (conversion, palette quantisation, artefact cleanup) | Yes: disclose |
| `ai-assisted` | A generative-AI image used as the source, then substantially modified by a human. Record what changed and the time spent | Yes (project reading: "created with the help of AI tools") |
| `procedural` | Produced by an algorithm or code (noise, gradients, palette tools). Record who wrote the code, and whether an AI tool wrote it. Pixel maps whose pixels an AI tool chose are `ai-pixel-map`, not this | No if human-written with no AI input; otherwise `uncertain: review` |
| `ai-referenced` | Pixels drawn **by a person** without converting any generated image; a generative-AI image was used only as a **visual design reference**. Record what came from the reference. (Pixels placed by an AI tool are `ai-pixel-map`) | Yes (project reading: the design was "created with the help of AI tools"); the owner confirms per asset |
| `ai-pixel-map` | **AI-authored pixel maps, deterministically rasterized** (owner, D11, 2026-11-01). An AI tool (Claude) wrote the text pixel map, choosing every pixel; `tools/art/render_pixel_map.gd` turned it into the PNG. Record any design reference used and the rendering record below. Not human-authored and not procedural | **Yes: Pre-Generated AI content** if shipped (owner, 2026-11-01) |
| `human-made` | Drawn or edited by a person, with no generative-AI source | No |

Classify by what actually happened. **Never mark a procedural asset as generative AI automatically.**
When Steam's classification is unclear, record `uncertain: review`. The owner confirms both the method
and the Steam classification when approving the asset, and uncertain cases are re-checked against
Valve's wording before release.

Generated originals are archived **unmodified** (ChatGPT images carry C2PA metadata, which conversion
removes). The selected original lives in `art_source/ai/<asset_id>/`; rejected generations are not kept
in the repository.

## Generation tools and terms reviewed

| Tool | Terms source | Checked (date, how) | Output ownership or licence | Commercial use | Training use and opt-out | Other conditions |
|---|---|---|---|---|---|---|
| ChatGPT built-in image generation (OpenAI) | openai.com Terms of Use (rest-of-world version for Canada) and help.openai.com article "C2PA and SynthID in OpenAI-generated images" | 2026-11-01, **partial**: openai.com search results only, because the policy pages returned HTTP 403 to automated fetching. **Owner confirmation:** the owner reviewed the live OpenAI Terms of Use and image-generation policies on 2026-11-01. This was reported to Claude on 2026-11-01, after image #1. The answers on specific clauses were not provided, so the ownership and commercial-use cells still rest on the search results | The user owns output to the extent the law allows; OpenAI assigns its rights "if any". Outputs may not be unique | Not contradicted in the search results; confirm on the live page | The owner turns off "Improve the model for everyone" (Settings → Data Controls) before generating project references (owner decision, 2026-11-01). **The owner confirms the setting is OFF** (reported 2026-11-01) | C2PA metadata and SynthID watermark on generated images; metadata is lost on conversion or screenshots. Usage-policy wording on artist styles and characters not verified |

## Assets

| Asset id and path | Method | Tool or code (and who wrote the code) | Created (date) | Prompt and settings, or code reference | Reference inputs (own approved images only) | Manual modifications (what, by whom, time) | Steam classification | Final approval (owner, date) or "not approved" |
|---|---|---|---|---|---|---|---|---|
| `adrian_e1_front`: `art_source/experiments/e1/adrian_e1_front.png` (source: `adrian_e1_front.txt`, a pixel map) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized"). Earlier label `ai-referenced` ("human-authored / AI-referenced") was replaced at M3 closure: Claude placed the pixels | Claude, 2026-11-01. Text pixel map rendered with a scratch Python and Pillow script (copy in the ignored `reports/e1a/draw.py`); master palette only | 2026-11-01 | Owner's approved brief (E1a plan §1, owner's words); pixel decisions in the E1a plan §10 | `adrian_ref_e1_01` (generative-ai) used **visually as a design reference only**; no pixels taken from it | Human: none (0 min). Claude: the whole sprite, about 20 min across 4 revisions | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | Approved visually by the owner, 2026-11-01 (E1a passed). Experiment record, not a game asset; the game assets are `adrian_idle.png` and `adrian_walk.png` |
| `adrian_e1_side`: `art_source/experiments/e1/adrian_e1_side.png` (source: `adrian_e1_side.txt`) | as above | as above | 2026-11-01 | as above | as above (side view) | Human: none (0 min). Claude: the whole sprite, same session | as above | as above |
| `adrian_idle`: `assets/characters/adrian/adrian_idle.png` (source `art_source/characters/adrian/adrian_idle.txt`) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized") | Claude (AI tool) wrote the pixel map, composing frames from parts it drew (scratch drawing aid, copy in `reports/m3/`); rasterized by `tools/art/render_pixel_map.gd` (written by Claude), which is deterministic | 2026-11-01 | Owner's approved design; frame plan in the M3 plan §6 Phase 5; rendering record below | Owner-approved E1a front and side frames. `adrian_ref_e1_01` (generative-ai) was a visual design reference only; no pixels taken | Human: none. Claude: back view (new), 4 idle frames per direction, vampire skin | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | **Approved by the owner, 2026-11-01** (consolidated M3 review, relayed through ChatGPT) |
| `adrian_walk`: `assets/characters/adrian/adrian_walk.png` (source `art_source/characters/adrian/adrian_walk.txt`) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized") | as above | 2026-11-01 | as above | as above | Human: none. Claude: 6 walk frames per drawn direction (down, up, right) | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | **Approved by the owner, 2026-11-01** (consolidated M3 review, relayed through ChatGPT) |
| `portrait_adrian`: `assets/portraits/portrait_adrian.png` (source `art_source/portraits/portrait_adrian.txt`) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized") | Claude (AI tool): geometric drawing aid writing a text pixel map; rasterized by `tools/art/render_pixel_map.gd` | 2026-11-01 | Owner's approved design (E1a plan §1) | Approved Adrian sprites; the ChatGPT sheet's portrait panel was not converted or traced | Human: none | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | **Approved by the owner, 2026-11-01** (consolidated M3 review, relayed through ChatGPT) |
| `street_tiles`: `assets/environment/street_tiles.png` (source `art_source/environment/street_tiles.txt`) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized") | Claude (AI tool): seeded drawing functions writing a text pixel map (copy in `reports/m3/compose_env.py`); rasterized by `tools/art/render_pixel_map.gd` | 2026-11-01 | Art Bible §1, §3, §6; seeds fixed in the drawing aid | None (no generated image) | Human: none | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | **Approved by the owner, 2026-11-01** (consolidated M3 review, relayed through ChatGPT) |
| `interior_tiles`: `assets/environment/interior_tiles.png` (source `art_source/environment/interior_tiles.txt`) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized") | as above | 2026-11-01 | as above | None | Human: none | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | **Approved by the owner, 2026-11-01** (consolidated M3 review, relayed through ChatGPT) |
| `props`: `assets/props/props.png` (source `art_source/environment/props.txt`) | `ai-pixel-map` (owner, D11, 2026-11-01: "AI-authored pixel maps / deterministically rasterized") | as above | 2026-11-01 | as above. The door's Stone 1 outline was removed after it failed readability (M3 plan §11, Phase 6) | None | Human: none | **Yes: Pre-Generated AI content if shipped** (owner, 2026-11-01) | **Approved by the owner, 2026-11-01** (consolidated M3 review, relayed through ChatGPT) |

## Rendering records

`ai-pixel-map` assets are rasterized deterministically: the same pixel map always renders the same PNG
(`& $env:GODOT_BIN --headless --path . -s res://tools/art/render_pixel_map.gd -- --in=<map> --out=<png>`).
The approved versions, hashed at approval (SHA-256, 2026-11-01). **A changed hash means a changed asset,
which needs a new approval before release.**

| Asset | Pixel map (source) SHA-256 | Rendered PNG SHA-256 |
|---|---|---|
| `adrian_idle` | `017c28e71cd1143b8e300eeb130a78d28582c127b1d72b344f6de5cacb1d19d9` | `330e30f0aa5428e92b95c5dc2d486f433442905bcc6f91599ca488712a712a54` |
| `adrian_walk` | `f0290a3dd4cb91790de29114e1001a37734e735672425dc67a8c4356e9b1b978` | `6c5108cd3f3250bb37572c72386724ecc7049d18615fe37fb9e79c2c84961a2e` |
| `portrait_adrian` | `f8606c8c2bf20d540a18d04f2feabebe25d8f150c93eed2c8f09422ac0a4194b` | `0be08e96b9fa13e65d0469d2ed8a24f4bab36c7edab0d4138017f6fa7c2b6f74` |
| `street_tiles` | `25db022d4ac3a2b04d03c67f2fb0535c2c5150e8d25320a5c016b618f2311184` | `3730750056e967f1e5059a8956427d394b4aaa507873ff3b69d9f36f13c17957` |
| `interior_tiles` | `66eb57b7e1a0f2645698b1e9534d87bc12304f7dae1172199a35bcbd8c237f32` | `e3ef14afb0d9d1a3387aaba1ce1149cfa84cf81d4141cff46d455757435caf6a` |
| `props` | `8f8ae20ce5e972ff54f12b46250d90cc560d116d086ab2a1f46b12ac5503c323` | `17e4fac045bdea00c001b105dd20f01589031862bd6d255380daee65960be035` |

Generation history: each pixel map was written by Claude in the M3 session of 2026-11-01. Its drawing
aids (Python scripts, not project code) are kept in the ignored `reports/m3/` and `reports/e1a/`. The
maps are the source of truth.

## Generation records

### Generation record: adrian_ref_e1 (closed, M3 E1a)
- Experiment: M3 E1a (static character reference). Brief: `.claude/plans/m3-e1a-adrian-reference.md`
  (character design approved by the owner on 2026-11-01). Status: **no image selected.** Owner decision (2026-11-01, Option B): image #1 is an **unselected visual design reference only**. It is not copied to `art_source/ai/adrian_ref_e1/` and is not an approved reference. The 32×32 sprites are built by hand (see the Assets table)
- Tool: ChatGPT built-in image generation (OpenAI). Plan and model: **not reported**.
- **Execution gate:** the owner states that "Improve the model for everyone" is OFF and that the OpenAI
  Terms of Use and image-generation policies were reviewed on 2026-11-01. Both confirmations reached
  Claude after image #1 was generated.
- Images generated: 1 of at most 6.

**Image #1 (`adrian_ref_e1_01.png`):**
- **Date:** 2026-11-01T22:36:40Z (17:36 Toronto time), from the file's C2PA manifest (`c2pa.created`).
- **Prompt:** **not available.** The exact text sent to ChatGPT was not provided. It is not
  reconstructed here; it is unknown whether the final brief (section 3.2) was used verbatim.
- **Original file:** `reports/e1a/generated/adrian_ref_e1_01.png` (git-ignored).
  - Copied unchanged on 2026-11-01 from the owner's download "Adrian Vale Character Reference
    Sheet.png", which was left in place.
  - 1536×1024 px, 2,012,031 bytes, SHA-256
    `09794e780c86fe8b75b594584f7f78bb79bf35937e67f054ed806f7062730a74`. The source and the copy have
    the same hash.
- **C2PA manifest present** (a `caBX` chunk). Its readable fields say:
  - software agent "ChatGPT", version "gpt-image";
  - digital source type `trainedAlgorithmicMedia`;
  - actions: created, converted, watermarked;
  - claim generator "OpenAI Media Service API";
  - signed with OpenAI certificates.

  The fields were read as plain text. **The signature was not cryptographically verified.**
- The copy pasted into the chat (SHA-256 `35827d69…f59c0`, no metadata) is **pixel-identical** to the
  original, so the earlier gate measurements apply to the original unchanged.
- **Reference gate (Claude's measurements, 2026-11-01): fails.** The owner chose Option B the same day:
  image #1 stays an unselected design reference and is not a game asset. Details are in the E1a plan,
  section 10.
- Reference inputs: unknown (prompt not provided).
