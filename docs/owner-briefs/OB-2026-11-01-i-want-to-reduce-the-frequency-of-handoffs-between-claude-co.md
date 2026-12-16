<!-- Owner brief, archived verbatim by the lead on 2026-11-11 from the Claude Code session transcript.
     Id: OB-2026-11-01-i-want-to-reduce-the-frequency-of-handoffs-between-claude-co. Received: 2026-11-01T22:44:43.955Z (UTC). Provenance: owner instructed. Do not edit the text below. -->

I want to reduce the frequency of handoffs between Claude Code and ChatGPT.

From now on, operate with greater autonomy.

### 1. Batch related work
Do not request ChatGPT reviews after every small task or implementation step.

Complete all logically related tasks within the current approved milestone or phase before preparing a handoff.

### 2. Make routine decisions independently
You may make reasonable implementation, technical and minor design decisions when they:
- Stay within the approved project architecture and design.
- Do not contradict established decisions.
- Do not materially change scope.
- Are reversible without significant cost.

Document these decisions.

### 3. Only escalate important decisions
Pause and request approval when:
- A decision changes established game design or story canon.
- An architectural decision has significant long-term consequences.
- A task requires spending money or introducing external dependencies.
- There is a meaningful risk of losing work or damaging existing functionality.
- A visual asset requires my explicit approval.
- You encounter an ambiguity that cannot reasonably be resolved from existing documentation.

Do not escalate routine implementation questions.

### 4. Consolidate reviews
When external review is needed, prepare ONE comprehensive handoff containing:
- What was completed.
- Important decisions made.
- Files changed.
- Tests and validation results.
- Screenshots or visual comparison sheets where relevant.
- Outstanding issues.
- Specific decisions requiring approval.

Avoid asking multiple questions across separate messages when they can be consolidated.

### 5. Preserve checkpoints
Do not silently proceed past explicit approval gates. Continue all work that does not depend on those approvals.

Do not commit unless explicitly authorized.

### 6. Communication
Keep progress updates concise. Do not interrupt implementation with unnecessary status messages.

The goal is to maximize uninterrupted development while preserving quality and human control over consequential decisions.

Apply this as the default collaboration workflow for the entire project, not just the current milestone.
