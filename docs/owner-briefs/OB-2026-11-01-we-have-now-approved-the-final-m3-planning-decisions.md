<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-we-have-now-approved-the-final-m3-planning-decisions. Received: 2026-11-01T21:14:22.412Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

We have now approved the final M3 planning decisions.

**Confirmed decisions**

1. Q-05: The game is set in the 1890s.
2. Q-26: Gravenholm is a fictional northern European port city, with period-inspired gothic architecture rather than strict historical reconstruction.
3. T1: ChatGPT's built-in image generation is the approved source for our initial visual references. No external image-generation subscriptions or paid services.
4. The developer will turn off "Improve the model for everyone" in ChatGPT Settings → Data Controls before generating project references.
5. Project art budget remains strictly $0.
6. AI-generated artwork may become final game content after individual review and approval, proper provenance documentation, rights checks and applicable Steam disclosure.
7. AI-generated images are references, not automatically finished pixel-art assets.
8. E1 is split into E1a (static character consistency) and E1b (animation feasibility, only if E1a passes).
9. Q-04 is a pre-M12 narrative decision and must not block M3.
10. D11, D12 and Q-52 remain open as documented.

**Your tasks**

### 1. Update all documentation

Make sure the following reflect the approved decisions consistently:
- GDD
- Narrative Bible
- Art Bible
- Technical Design Document
- Roadmap
- CLAUDE.md
- M3 art-direction plan
- Asset licence ledger
- assets/PROVENANCE.md

Check decision IDs, question counts, resolved/open tallies, cross-references and obsolete wording.

### 2. Review M3 readiness

Confirm:
- The M3 plan has a clear scope and measurable completion criteria.
- No paid tools, purchases, subscriptions or commissions are required.
- The approved rendering and camera decisions remain untouched.
- E1a has clear acceptance criteria.
- E1b cannot start unless E1a passes.
- Placeholder and release-approval rules are consistent.
- Asset provenance and Steam disclosure requirements are documented without making unsupported legal claims.

### 3. Commit the planning baseline

Before committing:
- Inspect the complete Git diff.
- Check for secrets, personal information, absolute machine-specific paths and generated junk.
- Confirm no project settings, rendering configuration or tests were unintentionally changed.
- Run the project validator and all five GdUnit4 tests.
- Confirm the working branch is `development`.

Then commit all approved documentation changes using:

`Complete M3 art direction and production planning`

Do not push.

### 4. Stop before implementation

Do not:
- Generate any images.
- Download or import assets.
- Create palette or conversion tooling.
- Modify project settings.
- Start E1.
- Begin M3 implementation.

**Final report:** Provide the commit hash, branch, files changed, validation/test results, documentation question tally, and confirmation that M3 is ready to begin.

Also provide the exact first M3 implementation task for my approval. Do not begin that task.
