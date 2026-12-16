<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-02-m9-acceptance-autosave-preservation-and-q-60-handoff. Received: 2026-11-02T21:54:14.810Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M9 Acceptance, Autosave Preservation and Q-60 Handoff

The owner has reviewed the M9 handoff.

## 1. M9 acceptance

M9 is accepted based on the reported:
- 1,208/1,208 automated tests.
- Real-game QA covering every Roadmap Done-when requirement.
- M9 fresh-process restart test.
- Genuine M8 save fixtures and version 4 migration.
- Clean validator and valid release ledger.
- Independent review with no unresolved critical issues.

Mutation testing is still running in an isolated copy.

Check its current status:
- If it is nearly complete, allow it to finish and append a concise results note.
- If substantial work remains, stop it safely and record the coverage already obtained.
- Do not delay M9 closure for exhaustive mutation testing.
- Do not start another mutation run.

Then mark M9 complete in the Roadmap and synchronize the relevant documentation.

Do not commit anything.

## 2. Critical autosave preservation

The owner has not established whether the 15:32 save was created by their own gameplay or an agent's ad-hoc run.

Do not restore, overwrite, delete or modify any of the following:
- Current version-4 autosave.
- Original 08:26 save.
- 12:05 save.
- Existing backup files.

The historical copies are currently in a temporary scratchpad directory. Preserve them in a permanent, clearly named backup directory outside the temporary folder.

For each copy:
- Preserve the original bytes.
- Record its original timestamp, version and SHA-256 hash.
- Verify the copied file against the original hash.
- Do not alter the save format or migrate the backup copies.

Keep the current version-4 autosave intact.

Update CLAUDE.md to reinforce:
- All ad-hoc game runs must use an isolated test save directory.
- Agents must never use the owner's real save directory for testing.
- Automated tests and test copies must not touch personal saves.
- Any uncertainty about ownership of a save must result in preservation, never automatic restoration.

Report the exact permanent backup location and hashes.

Do not delete any test-copy folders.

## 3. Q-60 — prepare a decision brief

Q-60 concerns recruit betrayal, separated from the already-resolved Q-16 recruit-death decision.

Do not resolve Q-60 autonomously.

Read its exact existing wording and surrounding context from the project documentation.

Prepare a concise decision brief covering:
- What betrayal means mechanically and narratively.
- The existing proposed rule: betrayal only by defectors.
- What qualifies someone as a defector.
- Whether betrayal is voluntary, conditional or triggered by authored events.
- Consequences for recruitment, loyalty, HQ operations and the main story.
- Whether a recruit can return after betrayal.
- Any relationship to Q-16's restriction on recruit deaths.
- The available options and a recommendation.

Do not invent additional canon or mechanics just to complete the brief.

The owner will decide Q-60 before M10 implementation depends on it.

## 4. M10 readiness

Do not start M10 yet.

M10 remains blocked on the owner's Q-60 decision.

Once Q-60 is resolved, apply the optimized verification policy starting with M10:
- Focused unit and integration testing during development.
- Targeted real-game QA for new milestone functionality.
- Risk-based mutation testing rather than exhaustive mutation testing.
- One full automated regression run at milestone completion.
- Independent code review focused on meaningful risks.
- No duplicated QA or redundant historical scenario runs.
- Multiple implementation agents where parallel work provides a real benefit.

Do not weaken tests or acceptance criteria to save tokens.

## 5. Final handoff

Return one concise consolidated update containing:
- M9 closure confirmation.
- Mutation testing status and results.
- Permanent autosave backup location and hashes.
- Confirmation that personal saves were not modified.
- Q-60 decision brief.
- M10 blockers and readiness.

Do not commit anything.
