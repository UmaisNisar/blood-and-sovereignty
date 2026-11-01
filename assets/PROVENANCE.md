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
| `procedural` | Produced by an algorithm or code (noise, gradients, palette tools, code-specified pixel maps). Record who wrote the code, and whether an AI tool wrote it or chose the pixel values | No if human-written with no AI input; otherwise `uncertain: review` |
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
| ChatGPT built-in image generation (OpenAI) | openai.com Terms of Use (rest-of-world version for Canada) and help.openai.com article "C2PA and SynthID in OpenAI-generated images" | 2026-11-01, **partial**: openai.com search results only, because the policy pages returned HTTP 403 to automated fetching. **The owner confirms the live pages before E1a's first image** | The user owns output to the extent the law allows; OpenAI assigns its rights "if any". Outputs may not be unique | Not contradicted in the search results; confirm on the live page | The owner turns off "Improve the model for everyone" (Settings → Data Controls) before generating project references (owner decision, 2026-11-01) | C2PA metadata and SynthID watermark on generated images; metadata is lost on conversion or screenshots. Usage-policy wording on artist styles and characters not verified |

## Assets

| Asset id and path | Method | Tool or code (and who wrote the code) | Created (date) | Prompt and settings, or code reference | Reference inputs (own approved images only) | Manual modifications (what, by whom, time) | Steam classification | Final approval (owner, date) or "not approved" |
|---|---|---|---|---|---|---|---|---|
| _(none yet)_ | | | | | | | | |
