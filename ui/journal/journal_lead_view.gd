class_name JournalLeadView
extends RefCounted
## The journal's Leads (M14 §4G, F4; owner brief OB-2026-11-11 gameplay fun §5 "Rumours become investigative leads").
## A lead is a quest of kind QuestData.LEAD: an investigation that began with something Adrian heard. The ledger lists
## leads apart from missions, under their own headings, after them; a lead's page is written as Adrian's notes:
## - its title, underlined, and a status word (no progress boxes: a lead isn't a mission with a plan);
## - **Next:** its first open objective, the thing that would move it on (the red-ink margin rule, as a mission's);
## - **Heard:** what he heard and where; **Why:** why it might matter; **Where to look:** a direction;
## - what he has found so far (the objectives done) and, once it is closed, how it ended (its outcome's words).
## The ledger ends with what Adrian knows of the streets' mood (GuardWariness), when it isn't calm. Words only (Q-51):
## nothing before a lead starts, no numbers, nothing he hasn't learned.

## Headings of the ledger's lead sections, by status.
const SECTION_WORDS: Dictionary[StringName, String] = {
	QuestStatus.ACTIVE: "Leads",
	QuestStatus.COMPLETED: "Leads followed",
	QuestStatus.FAILED: "Leads gone cold",
}
const STATUS_WORDS: Dictionary[StringName, String] = {
	QuestStatus.ACTIVE: "Open",
	QuestStatus.COMPLETED: "Followed to the end",
	QuestStatus.FAILED: "Gone cold",
}
const HEARD := "Heard:"
const WHY := "Why it matters:"
const WHERE := "Where to look:"
const FOUND := "Found so far"
const ENDED := "How it ended"
const STREETS := "On the quay"


## The ledger's heading for a lead in `status`.
static func section_word(status: StringName) -> String:
	return SECTION_WORDS.get(status, "Leads")


## Fills `list` with lead `quest`'s page (see the class notes).
static func build_details(list: VBoxContainer, quest: QuestData, quests: Node) -> void:
	JournalView.clear_list(list)
	JournalView.add_line(list, _t(quest.title), PixelUi.Role.PRIMARY, 0, PixelUi.FONT_TITLE)
	JournalView.add_underline(list)
	var status: StringName = StringName(quests.call(&"status", quest.id))
	JournalView.add_line(list, _t(STATUS_WORDS.get(status, "")), JournalView.STATUS_ROLES.get(status,
			PixelUi.Role.SECONDARY), 0, PixelUi.FONT_SMALL)
	if status == QuestStatus.ACTIVE:
		var next: ObjectiveData = GuidanceSteps.next_objective(quest, quests)
		if next != null:
			list.add_child(JournalView.make_gap())
			JournalView._next_step(list, "%s %s" % [_t(JournalView.NEXT), _t(next.description)])
	_part(list, HEARD, quest.lead_heard)
	_part(list, WHY, quest.lead_why)
	if status == QuestStatus.ACTIVE:
		_part(list, WHERE, quest.lead_where)
	var found := PackedStringArray()
	for objective: ObjectiveData in quest.objectives:
		if objective != null and bool(quests.call(&"is_objective_done", quest.id, objective.id)):
			found.append(objective.description)
	if not found.is_empty():
		list.add_child(JournalView.make_gap())
		JournalView.add_header(list, _t(FOUND))
		for text: String in found:
			JournalView.add_line(list, JournalView.DONE + _t(text), PixelUi.Role.COMPLETED)
	var outcome: StringName = StringName(quests.call(&"outcome", quest.id)) if quests.has_method(&"outcome") else &""
	if status != QuestStatus.ACTIVE and quest.outcome_words.has(outcome):
		list.add_child(JournalView.make_gap())
		JournalView.add_header(list, _t(ENDED))
		JournalView.add_line(list, _t(quest.outcome_words[outcome]), PixelUi.Role.STORY)


## The streets' mood at the end of the ledger (`words` from GuardWariness; nothing when it is empty).
static func add_streets(list: VBoxContainer, words: String) -> void:
	if words.strip_edges().is_empty():
		return
	list.add_child(JournalView.make_gap())
	JournalView.add_header(list, _t(STREETS))
	JournalView.add_line(list, _t(words), PixelUi.Role.SECONDARY)


static func _part(list: VBoxContainer, heading: String, text: String) -> void:
	if text.strip_edges().is_empty():
		return
	list.add_child(JournalView.make_gap())
	JournalView.add_header(list, _t(heading))
	JournalView.add_line(list, _t(text), PixelUi.Role.BODY)


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text))
