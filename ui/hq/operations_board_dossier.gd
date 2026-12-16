class_name OperationsBoardDossier
extends RefCounted
## What the operations board says about the selected choice (M14 addendum 3, G6): the information half of the
## board, written straight on it with no frame (never a card). Built from the operation's existing fields only:
## its title, template, place, NightCycle's expectation and its `briefing`.
##
## **Briefing convention** (for the writers; no new data field): the briefing's plain lines say what is being
## planned. A line that starts with one of the TAGS goes to that section instead, in order, and a tag may repeat:
##
##     Sable's warehouse at the east end of the Lowtown quay.
##     Why: Ida says the people taken from the quay are held there tonight.
##     Known: Two guards on the gate; a grate at the back.
##     Risk: If the alarm goes up, the captives may be moved.
##     Changes: Freeing them tonight may turn the quay against Sable.
##
## Each section is a heading and its lines. "What this changes" always ends with what planning itself does, so it
## is never empty. No numbers in any of it (the expectation is a word).

const TAGS: Dictionary[String, String] = {
	"Why:": "Why Adrian goes",
	"Known:": "What Adrian knows",
	"Risk:": "Risks",
	"Changes:": "What this changes",
}
## The sections' order after the plain lines.
const ORDER: PackedStringArray = ["Why:", "Known:", "Risk:", "Changes:"]
const PLAYABLE_CHANGES := "Planning it makes it tonight's objective. What Adrian does there decides how it ends, at dawn."
const ASSIGNMENT_CHANGES := "Whoever goes acts tonight while Adrian is out. The result comes at dawn."
const ASSIGNEE_TEXT := "Who carries out tonight's assignment: your contacts, or a recruit you trust. Press again to send someone else."
const CONFIRM_TEXT := "Seal tonight's plan and leave the board. You can still change it here until you set out."


## The briefing split by tag: "" for the plain lines, then each tag that has lines. Untranslated.
static func parse(briefing: String) -> Dictionary[String, PackedStringArray]:
	var parts: Dictionary[String, PackedStringArray] = {"": PackedStringArray()}
	for raw: String in briefing.split("\n", false):
		var line: String = raw.strip_edges()
		if line.is_empty():
			continue
		var tag: String = ""
		for candidate: String in ORDER:
			if line.begins_with(candidate):
				tag = candidate
				line = line.substr(candidate.length()).strip_edges()
				break
		if not parts.has(tag):
			parts[tag] = PackedStringArray()
		parts[tag].append(line)
	return parts


## The dossier for `operation`: [[heading, lines, heading role], ...], translated. The first entry has no heading
## (the plain lines, under the title).
static func sections(operation: OperationData) -> Array[Array]:
	var found: Array[Array] = []
	var parts := parse(operation.briefing)
	found.append(["", _translated(parts[""]), PixelUi.Role.SECONDARY])
	for tag: String in ORDER:
		var lines := _translated(parts.get(tag, PackedStringArray()) as PackedStringArray)
		if tag == "Changes:":
			lines.append(TranslationServer.translate(PLAYABLE_CHANGES if operation.is_playable() else ASSIGNMENT_CHANGES))
		if lines.is_empty():
			continue
		var role: PixelUi.Role = PixelUi.Role.WARNING if tag == "Risk:" else PixelUi.Role.STORY
		found.append([TranslationServer.translate(TAGS[tag]), lines, role])
	return found


static func _translated(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for line: String in lines:
		out.append(TranslationServer.translate(line))
	return out
