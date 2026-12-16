<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-04-m13-reviewed-i-accept-the-m13-implementation-and-its-reporte. Received: 2026-11-04T21:44:26.990Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

M13 reviewed. I accept the M13 implementation and its reported verification results. The milestone's creative content, art and Factor character remain subject to M14 review; acceptance does not constitute final artistic or narrative approval.

However, **do not consider the owner-review build ready to launch yet.**

There is a conflict with our established save-data protection policy: the current Windows export uses the real user saves directory, and New Game can overwrite the existing autosave.

Before M14 evaluation, autonomously prepare and verify a safe, isolated owner-review build.

Requirements:

1. The review build must use a completely separate Godot user-data directory for all saves, settings and other persistent data.
2. It must never read, list, inspect, modify, overwrite, restore, rename or delete anything in my real save directory or settings files. Do not inspect their metadata either.
3. Do not use my real save directory as a source for testing or migration.
4. The review build must start with a clean profile and support New Game, Continue, autosave, process restart and the end-card continuation flow.
5. Verify that all of these operations remain inside the isolated directory. Use safe, independently created test data and inspect only the isolated directory.
6. Provide a simple launcher or clearly documented launch instructions that reliably select the isolated directory. Do not assume a command-line option works without verifying it against the exported build.
7. Preserve the existing production export and project behaviour. Do not weaken the actual save system or remove normal save functionality to work around this.
8. Do not commit anything.

Use the established multi-agent workflow where appropriate, with explicit ownership and independent review. Run focused tests and a real exported-build verification of the isolation boundary.

Also verify the night-duration wording in the M13 documentation: the night is described as 960 seconds with first light at 120. Make sure the actual timing and intended meaning are clearly documented, without changing the approved duration unless a genuine implementation discrepancy is found.

Once complete, provide one consolidated handoff with:
- The isolated review build location and exact launch instructions.
- Evidence that the real save/settings paths were never accessed.
- The verification performed.
- Any remaining limitations.

Do not begin M14 redesign or make additional creative changes. I will personally evaluate the slice first, including its art, audio, characters, combat, stealth, pacing and first-time-player experience. We will use that evaluation to decide what to improve before Act I production.
