<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-03-m11-consolidated-owner-decisions. Received: 2026-11-03T13:43:25.335Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

# M11 — Consolidated owner decisions

You're right that you did not receive all six lead decisions in the previous copyable prompt. Here are the explicit decisions.

## 1. Q-61 — Exposure

**Approved: Option B.**

Keep the term `exposure`, but invert the rule so higher exposure makes an attack easier to trace.

The GDD describes exposure as alarms, witnesses and evidence. Higher exposure should therefore increase discoverability.

Please:
- Update the detection rule.
- Adjust greybox/demo values.
- Add boundary tests covering low and high exposure.
- Ensure the rule and its documentation are intuitive and consistent.

## 2. Six lead decisions

All six are approved:

1. **Event tie-break:** Fixed deterministic ordering (priority, least recently fired, then ID). No seeded random tie-break.
2. **Notoriety:** Keep it in `Headquarters`. Do not move it into `Factions`.
3. **Crisis and succession reporting:** Require reliable intelligence or better before this information appears in the dawn report.
4. **Draven's starting relations:** Approve starting isolated, following the literal interpretation of the existing GDD relations.
5. **Paralysis:** Approve four heavy blows within two nights.
6. **Civil war:** A rule-triggered civil war ends when that family's succession ends.

Monitor Draven's balance during future development, but do not change its starting position without evidence and a separate design decision.

## 3. New condition and effect types — still awaiting approval

Do not treat the 14 political effects, 13 political conditions or new dialogue condition as permanently approved yet.

Please provide the complete lists from TDD §5.1.

For each type, provide:
- Exact name.
- Purpose.
- Parameters.
- State read or modified.
- A brief example.
- Whether existing functionality could achieve the same result.

Keep the lists within the already implemented scope. Do not introduce additional types or expand the system.

Once I review the lists, I will confirm or trim them.

## 4. Revised roadmap

The updated sequence is owner-approved:

- M12 — Audio & Sound Design Foundation.
- M13 — Vertical Slice.
- M14 — Scope Review, Hands-on Evaluation & Redesign.
- M15 — Main Story: Act I.
- M16 — Main Story: Act II.
- M17 — Main Story: Act III.
- M18 — Integration, Polish & Release Preparation.
- M18A — Optional Content.

Complete the remaining documentation pass for the revised sequence. Preserve historical milestone records and original numbering.

## 5. Restrictions

- Do not start M12 or any other new milestone.
- Do not commit anything.
- Do not touch the user's real saves or backups.
- Preserve M11 test evidence.
- Do not broadly refactor completed M11 systems.

After providing the condition/effect lists, wait for my approval before finalizing those API decisions and formally closing M11.
