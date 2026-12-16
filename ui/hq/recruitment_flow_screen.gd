class_name RecruitmentFlowScreen
extends HqScreen
## The recruitment flow screen (GDD §10.5; M10 plan E5, E6): opened by the roster panel, menu id
## `recruitment_flow`. A fixed 400×300 box: the title, the text (scrolling inside its area with up and down),
## one row of choices (left and right; it opens on the safe one), a message line and the hint.
##
## Every step goes through one RecruitmentFlow (systems/roster/recruitment_flow.gd), made fresh at each open;
## this screen never changes the Roster itself.
## - **Recruiting a candidate:** a short confirm, "Recruit" / "Not now"; "Recruit" calls the flow's recruit.
## - **Turning a recruited human** (the fixed point, CLAUDE.md, Q-10): the steps can only go in this order.
##   1. The full disclosure from `RecruitmentFlow.disclosure()` (the hunger, the sunlight, the risk, the war
##      they are joining, the failed-turning outcome and the recruit's risk), with "Ask them" / "Not now".
##   2. "Ask them" calls `ask_consent` and shows the answer. Declined: they say no, nothing is recorded, and
##      only "Close" is offered.
##   3. Only after they agree: the cost (the Blood reserve, as numbers: it is a resource) and the risk text,
##      with "Turn" / "Not now".
##   4. The result: turned (recovering for a few nights), or the turning did not take (they live, stay human,
##      and it can never be tried again).
##   No other path reaches "Turn" (lead, M10: consent must be current): `turn_now()` does nothing unless the
##   disclosure was shown and the answer was yes on this opening, in this flow (`has_current_consent`). A
##   consent recorded on an earlier opening counts for nothing here: every opening starts at the disclosure
##   and asks again, and a decline then withdraws it (the flow does that).
## No loyalty number, no random result (Q-17, Q-21).

const MENU_ID := &"recruitment_flow"
const RosterScript := preload("res://systems/roster/roster_manager.gd")
enum Step { NONE, RECRUIT_CONFIRM, DISCLOSURE, DECLINED, CONSENTED, RESULT }
const RECRUIT := &"recruit"
const ASK := &"ask"
const TURN := &"turn"
const NOT_NOW := &"not_now"
const CLOSE := &"close"
const CHOICE_WORDS: Dictionary[StringName, String] = {RECRUIT: "Recruit", ASK: "Ask them", TURN: "Turn",
		NOT_NOW: "Not now", CLOSE: "Close"}
const CHOICE_WIDTH := 192
## RecruitmentFlow's `last_problem` when the candidate declines (their consent_conditions don't hold).
const DECLINE_PROBLEM := "They decline."

## Injected by tests: returns the flow object to use for one opening. Unset: `RecruitmentFlow.new(roster)`.
var flow_factory: Callable = Callable()
## Injected by tests. Unset: the `Roster` autoload.
var roster: Node = null

var _id: StringName = &""
var _step: Step = Step.NONE
var _flow: Object = null
var _disclosed: bool = false
var _agreed: bool = false
var _choices: Array[StringName] = []
var _selected: int = 0
var _cursors: Array[Label] = []
var _choice_labels: Array[Label] = []

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _scroll: ScrollContainer = $Box/Scroll
@onready var _text: Label = $Box/Scroll/Text
@onready var _message: Label = $Box/Message
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	theme = JournalView.scroll_theme()
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_text, PixelUi.Role.BODY)
	PixelUi.style_role(_message, PixelUi.Role.BODY)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override(&"line_spacing", JournalView.LINE_SPACING)
	_text.custom_minimum_size = Vector2(_scroll.size.x - JournalView.SCROLL_WIDTH - 2, 0)
	var top: float = _message.position.y - MenuStyle.ROW_PITCH - 2
	for i: int in 2:
		var left: float = 8 + i * (CHOICE_WIDTH + 8)
		_cursors.append(MenuStyle.label(_box, "Cursor%d" % i,
				Rect2(left, top, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		_choice_labels.append(MenuStyle.label(_box, "Choice%d" % i,
				Rect2(left + MenuStyle.CURSOR_WIDTH, top, CHOICE_WIDTH - MenuStyle.CURSOR_WIDTH,
				MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1))


## Opens the short confirm for recruiting the candidate `id`. Ignored while open.
func open_for_recruit(id: StringName) -> void:
	if not _begin(id):
		return
	_title.text = tr("Recruit %s") % _name()
	_set_step(Step.RECRUIT_CONFIRM, tr("Ask %s to join you?") % _name(), [RECRUIT, NOT_NOW])
	_show_screen()


## Opens on the full disclosure for turning `id`, the first step that can lead to turning. Ignored while open.
func open_for_turn(id: StringName) -> void:
	if not _begin(id):
		return
	_title.text = tr("Turning %s") % _name()
	var text: String = _disclosure_text()
	_disclosed = not text.is_empty()
	if _disclosed:
		_set_step(Step.DISCLOSURE, text, [ASK, NOT_NOW])
	else:
		_set_step(Step.RESULT, _problem(tr("Nothing can be said about this now.")), [CLOSE])
	_show_screen()


func get_step() -> Step:
	return _step


func get_recruit_id() -> StringName:
	return _id


## The text shown now, whole (it scrolls inside its area).
func get_text() -> String:
	return _text.text


## The choices offered, left to right, as ids (RECRUIT, ASK, TURN, NOT_NOW, CLOSE).
func get_choices() -> Array[StringName]:
	return _choices.duplicate()


func get_selected_choice() -> StringName:
	return _choices[_selected] if _selected < _choices.size() else &""


func select_choice(choice: StringName) -> void:
	if choice in _choices:
		_selected = _choices.find(choice)
		_mark()


func get_message() -> String:
	return _message.text


func get_hint() -> String:
	return _hint.text


## Takes the selected choice, as `interact` does.
func choose() -> void:
	match get_selected_choice():
		RECRUIT:
			recruit_now()
		ASK:
			ask()
		TURN:
			turn_now()
		NOT_NOW, CLOSE:
			close()


## Recruits the candidate through the flow. Only from the recruit confirm.
func recruit_now() -> void:
	if _step != Step.RECRUIT_CONFIRM or _flow == null:
		return
	if int(_flow.call(&"recruit", _id)) == OK:
		_set_step(Step.RESULT, tr("%s joins you.") % _name(), [CLOSE])
	else:
		_set_step(Step.RESULT, _problem(tr("%s won't join you yet.") % _name()), [CLOSE])


## Asks for consent through the flow, and shows the answer. Only right after the disclosure.
func ask() -> void:
	if _step != Step.DISCLOSURE or not _disclosed or _flow == null:
		return
	_agreed = int(_flow.call(&"ask_consent", _id)) == OK and bool(_flow.call(&"has_current_consent", _id))
	if not _agreed:
		var problem: String = _problem("")
		var answer: String = tr("%s says no.") % _name() if problem.is_empty() or problem == tr(DECLINE_PROBLEM) \
				else problem
		_set_step(Step.DECLINED, "%s\n\n%s" % [answer,
				tr("Without their agreement there is no turning. Nothing has changed.")], [CLOSE])
		return
	var lines: PackedStringArray = [tr("%s agrees.") % _name()]
	lines.append_array(_cost_lines())
	_set_step(Step.CONSENTED, "\n\n".join(lines), [TURN, NOT_NOW])


## Turns the recruit through the flow. Does nothing unless the disclosure was shown and they agreed.
func turn_now() -> void:
	if _step != Step.CONSENTED or not _disclosed or not _agreed or _flow == null \
			or not bool(_flow.call(&"has_current_consent", _id)):
		return
	match int(_flow.call(&"turn", _id)):
		OK:
			_set_step(Step.RESULT, tr("%s is turned. They are recovering, and will need a few nights.") % _name(),
					[CLOSE])
		ERR_CANT_CREATE:
			_set_step(Step.RESULT, tr("The turning did not take. %s lives and stays human. It can never be tried again.")
					% _name(), [CLOSE])
		_:
			_set_step(Step.RESULT, _problem(tr("It can't be done now.")), [CLOSE])


func _menu_id() -> StringName:
	return MENU_ID


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_scroll.scroll_vertical += (-1 if action == MenuInput.UP else 1) * MenuStyle.ROW_PITCH
		LEFT, RIGHT:
			_selected = clampi(_selected + (-1 if action == LEFT else 1), 0, maxi(0, _choices.size() - 1))
			_mark()
		MenuInput.ACCEPT:
			choose()
		MenuInput.BACK:
			close()


func _ui_cursor() -> Variant:
	return _selected


func _on_closing() -> void:
	_step = Step.NONE
	_flow = null
	_disclosed = false
	_agreed = false
	_id = &""


func _refresh_hint() -> void:
	if _hint != null:
		_hint.text = _keys.hint(tr(CHOICE_WORDS.get(get_selected_choice(), "")), tr("Back"))


func _begin(id: StringName) -> bool:
	if _open:
		return false
	_id = id
	_disclosed = false
	_agreed = false
	_message.text = ""
	_flow = _make_flow()
	return true


func _set_step(step: Step, text: String, choices: Array[StringName]) -> void:
	_step = step
	_text.text = text
	_scroll.scroll_vertical = 0
	_choices = choices
	_selected = choices.size() - 1  # the safe choice: "Not now" or "Close"
	_mark()


func _mark() -> void:
	for i: int in _choice_labels.size():
		_choice_labels[i].text = tr(CHOICE_WORDS[_choices[i]]) if i < _choices.size() else ""
		MenuStyle.mark(_cursors[i], _choice_labels[i], i == _selected and i < _choices.size())
	_refresh_hint()


func _make_flow() -> Object:
	if flow_factory.is_valid():
		return flow_factory.call() as Object
	return RecruitmentFlow.new(roster)


func _disclosure_text() -> String:
	if _flow == null:
		return ""
	var lines: PackedStringArray = []
	for line: String in _flow.call(&"disclosure", _id) as PackedStringArray:
		lines.append(tr(line))
	return "\n\n".join(lines)


## The cost (the Blood reserve is a resource: numbers) and the recruit's risk, after they agreed.
func _cost_lines() -> PackedStringArray:
	var hq: Node = _hq()
	var reserve: int = int(hq.call(&"get_blood_reserve")) if hq != null else 0
	var lines: PackedStringArray = [
			tr("Turning costs %d of the Blood reserve. You have %d. It is paid whether or not the turning takes.")
			% [RosterScript.TURNING_COST, reserve]]
	var source: Node = _roster()
	var recruit: RecruitData = source.call(&"find_recruit", _id) as RecruitData if source != null else null
	if recruit != null and not recruit.turning_risk_text.strip_edges().is_empty():
		lines.append("%s %s" % [tr("The risk:"), tr(recruit.turning_risk_text.strip_edges())])
	return lines


## The flow's `last_problem` in words, or `fallback` when it gave none.
func _problem(fallback: String) -> String:
	var problem: Variant = _flow.get(&"last_problem") if _flow != null else null
	return tr(problem as String) if problem is String and not (problem as String).is_empty() else fallback


func _roster() -> Node:
	return roster if roster != null else get_node_or_null(^"/root/Roster")


func _name() -> String:
	var source: Node = _roster()
	return String(source.call(&"display_name", _id)) if source != null else String(_id)
