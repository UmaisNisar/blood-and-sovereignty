<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-we-are-reconsidering-the-project-s-ai-art-policy. Received: 2026-11-01T20:54:43.090Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

We are reconsidering the project's AI-art policy.

The developer is comfortable using AI-generated artwork as a potential source of final game assets, not merely placeholders. The project's art budget remains $0.

Please revise the M3 plan and relevant documentation around an AI-assisted art pipeline.

Proposed approach:

1. Use image generation to explore and develop the visual identity of Gravenholm.
2. Generate character concepts, environment concepts, props, portraits and supernatural effects.
3. Develop a repeatable process for converting approved generated artwork into usable pixel-art game assets.
4. Use Pixelorama or LibreSprite for editing, cleanup, pixel alignment, palette control and animation assembly.
5. Use automated checks for sprite dimensions, palette consistency, transparency, pixel alignment and animation-frame consistency.
6. Maintain a provenance ledger recording generation tool, creation date, prompt/reference inputs, manual modifications and final approval.
7. Never use copyrighted game characters, existing game sprites or another artist's artwork as direct generation references without permission.
8. Keep AI-generated assets out of the release until individually reviewed and approved.

**Steam and rights requirements:**

- Review the current official Steamworks AI content disclosure policy.
- Record that pre-generated AI content shipped with the game requires disclosure.
- Do not confuse AI-assisted programming with AI-generated player-facing content.
- Review the terms of each image-generation service used.
- Do not claim that AI-generated artwork automatically has enforceable copyright protection.
- Maintain a record of human modifications and original creative contributions.

**Important technical concern:**

Do not assume image generation can produce production-ready sprite sheets reliably. Design a workflow that converts generated references into consistent low-resolution sprites and animation frames.

Keep the $0 constraint. Do not purchase services, subscribe to tools, download assets, or contact anyone.

Do not start M3 implementation yet. First present the revised strategy, identify practical limitations and recommend the first small art-generation experiment.
