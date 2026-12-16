class_name OperationsBoard
extends HqScreen
## The HQ's operations board (M9 plan D5, D16; GDD §1A.5, §12.2; M14 addendum 3, G6): opened by
## `EventBus.operations_board_requested`, menu id `operations_board`. A physical planning surface in Adrian's HQ:
## a dark cork board in a wood frame (`SURFACE`, M3 method), a fixed 600x340 box. The owner: "the board currently
## presents text in a way that makes everything look selectable", so it keeps two kinds of thing apart:
## - **Information** is written straight on the board, never framed: the title and resources (top), what
##   planning does (under them), the section headings, and on the right the **dossier** of the selected choice
##   (OperationsBoardDossier: what is planned, why Adrian goes, what he knows, the risks, what the choice changes).
## - **Choices** are pinned paper cards (OperationCard), the only selectable things, in the left column: the
##   approaches Adrian plays tonight, then the work for his contacts, then (with an assignment planned) the
##   "Who goes" tag. Under them, bottom right, the **confirm control**, a crimson seal: "Seal the plan" closes the
##   board with the plan kept (unavailable, and saying why, while nothing is planned).
## Each card shows selected (Bone 3 paper, a Candle edge, a `>`), chosen ("Planned", a crimson pin) and unavailable
## (shaded paper, no pin, the reason: a plan NightCycle refused) states.
##
## - **At dusk** it plans the night: `interact` on a card plans it (`NightCycle.plan`), or clears it when it is
##   already planned (`clear_plan`); on the tag it plans the next assignee (`NightCycle.plan_assignee`, M10). Up and
##   down move through the cards, the tag and the seal; left and right jump between the two groups of cards.
## - **At night** (and at dawn) it shows tonight's plan read-only: its cards never take the cursor, the dossier
##   shows every planned operation, and only Back is offered.
## Money and the Blood reserve are numbers (they are resources). Notoriety is never shown here (GDD §1A.5). No
## dates or times (Q-18). Refreshes on `NightCycle.plan_changed`, `Headquarters.changed` and `Roster.changed`.

const MENU_ID := &"operations_board"
const SURFACE: Texture2D = preload("res://assets/ui/hq/board_surface.png")
const EXPECTATION_WORDS: Dictionary[StringName, String] = {
	OperationResult.SUCCESS: "Favourable",
	OperationResult.PARTIAL: "Uncertain",
	OperationResult.FAILURE: "Poor",
}
## The explanation at dusk (planning) and at night or dawn (tonight's plan), M14 plan E5.
const PLANNING_EXPLAINED := "Choose tonight's operation here. It sets the night's objective and where to go, kept in your journal. What you do out there decides how it ends, at dawn."
const PLAN_EXPLAINED := "Tonight's plan. Its objective and where to go are in your journal. What you do out there decides how it ends, at dawn."
const CARD_SIZE := Vector2(220, 30)
const TAG_SIZE := Vector2(220, 18)
## The slots after the cards: the "Who goes" tag and the seal.
const ASSIGNEE := &"__assignee"
const CONFIRM := &"__confirm"

## Injected by tests. Unset: SceneRouter's registry, else the one at SceneRouter.REGISTRY_PATH.
var location_registry: LocationRegistry = null
## Where a planned operation is looked up at night. Injected by tests. Unset: NightCycle's, else the default.
var operation_registry: OperationRegistry = null
## Injected by tests. Unset: the `Roster` autoload.
var roster: Node = null

## The cursor's stops: the cards' ids (left group, then right), then ASSIGNEE and CONFIRM when they apply.
var _slots: Array[StringName] = []
var _left_count: int = 0
var _card_count: int = 0
var _selected: int = 0
var _notes: Dictionary[StringName, OperationCard] = {}
var _operations: Dictionary[StringName, OperationData] = {}
var _refused: Dictionary[StringName, bool] = {}
var _planning: bool = false
var _assignee := OperationsBoardAssignee.new()
var _tag: OperationCard = null
var _seal := OperationsBoardSeal.new()

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _explain: Label = $Box/Explain
@onready var _resources: Label = $Box/Resources
@onready var _scroll: ScrollContainer = $Box/Choices
@onready var _list: VBoxContainer = $Box/Choices/List
@onready var _dossier_scroll: ScrollContainer = $Box/Dossier
@onready var _dossier: VBoxContainer = $Box/Dossier/List
@onready var _message: Label = $Box/Message
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	theme = JournalView.scroll_theme()
	($Box/Surface as TextureRect).texture = SURFACE
	_list.add_theme_constant_override(&"separation", 5)
	_dossier.add_theme_constant_override(&"separation", 2)
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_resources, PixelUi.Role.BODY, PixelUi.FONT_SMALL)
	PixelUi.style_role(_explain, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	PixelUi.style_role(_message, PixelUi.Role.BODY, PixelUi.FONT_SMALL)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	for label: Label in [_title, _resources, _explain, _message, _hint]:
		PixelUi.shade(label)
	_explain.add_theme_constant_override(&"line_spacing", HqText.LINE_SPACING)
	_seal.name = "Seal"
	_box.add_child(_seal)
	_seal.position = Vector2(456, 309)
	EventBus.operations_board_requested.connect(open)


## Opens on the first card. Ignored while already open.
func open() -> void:
	if _open:
		return
	_selected = 0
	_message.text = ""
	_refused.clear()
	_connect_sources(true)
	refresh()
	_show_screen()


## Reads the phase, the operations, the plan and the resources again and redraws, keeping the selection.
func refresh() -> void:
	var cycle: Node = _cycle()
	var keep: StringName = _slots[_selected] if _selected < _slots.size() else &""
	_planning = cycle != null and StringName(cycle.call(&"get_phase")) == NightPhase.DUSK
	var left: Array[OperationData] = []
	var right: Array[OperationData] = []
	if _planning:
		var offered: Array[StringName] = []
		for operation: OperationData in cycle.call(&"available_operations"):
			(left if operation.is_playable() else right).append(operation)
			offered.append(operation.id)
		for id: StringName in _refused:  # refused while the board was open: kept, shown unavailable
			var gone: OperationData = _find_operation(id) if not id in offered else null
			if gone != null:
				(left if gone.is_playable() else right).append(gone)
	elif cycle != null:
		for id: StringName in [StringName(cycle.call(&"planned_operation")),
				StringName(cycle.call(&"planned_assignment"))]:
			var operation: OperationData = _find_operation(id)
			if operation != null:
				(left if operation.is_playable() else right).append(operation)
	_title.text = tr("Operations board") if _planning else tr("Tonight's plan")
	_explain.text = tr(PLANNING_EXPLAINED) if _planning else tr(PLAN_EXPLAINED)
	_refresh_resources()
	_assignee.cycle = cycle
	_assignee.roster = _roster()
	_build(left, right)
	_selected = maxi(0, _slots.find(keep)) if not keep.is_empty() else 0
	_mark()


func is_planning() -> bool:
	return _planning


## The cards' ids: the left group (Adrian's approaches), then the right (the contacts' work).
func get_note_ids() -> Array[StringName]:
	return _slots.slice(0, _card_count)


func get_note(id: StringName) -> OperationCard:
	return _notes.get(id) as OperationCard


## Every selectable control on the board now: the cards (at dusk), the tag and the seal (G6: only choices).
func get_choice_controls() -> Array[Control]:
	var found: Array[Control] = []
	if not _planning:
		return found
	for id: StringName in _slots:
		found.append(_slot_control(id))
	return found


## True while an assignment is planned and has the "Who goes" tag (choosable at dusk, read-only at night).
func has_assignee_row() -> bool:
	var cycle: Node = _cycle()
	return cycle != null and cycle.has_method(&"planned_assignee") \
			and not StringName(cycle.call(&"planned_assignment")).is_empty()


func is_assignee_choosable() -> bool:
	return _planning and has_assignee_row()


func is_assignee_selected() -> bool:
	return _selected < _slots.size() and _slots[_selected] == ASSIGNEE


func is_confirm_selected() -> bool:
	return _selected < _slots.size() and _slots[_selected] == CONFIRM


func get_seal() -> OperationsBoardSeal:
	return _seal


## "Who goes: Your contacts", or empty when no assignment is planned.
func get_assignee_line() -> String:
	return _tag.get_title() if _tag != null else ""


## Plans the next assignee: your contacts, then each assignable recruit. Only at dusk, with an assignment.
func choose_next_assignee() -> void:
	if not is_assignee_choosable():
		return
	_message.text = tr("Who goes has changed.") if _assignee.choose_next() == OK else tr("They can't go tonight.")
	refresh()


func get_selected_id() -> StringName:
	return _slots[_selected] if _selected < _card_count else &""


## Selects the card `id` (as up and down would). Ignored when it isn't listed.
func select_note(id: StringName) -> void:
	if _slots.find(id) in range(_card_count):
		_select(_slots.find(id))


## True for a playable operation's card, false for an assignment's (or an unlisted id).
func is_playable_note(id: StringName) -> bool:
	return _operations.has(id) and _operations[id].is_playable()


func get_message() -> String:
	return _message.text


func get_hint() -> String:
	return _hint.text


## What planning does, in words (M14 plan E5).
func get_explanation() -> String:
	return _explain.text


## The dossier's lines now, top to bottom (headings included).
func get_dossier() -> PackedStringArray:
	return HqText.texts(_dossier)


## Plans the selected card, or clears it when it is planned; on the tag, the next assignee; on the seal, closes
## with the plan kept. Only at dusk.
func choose() -> void:
	if is_assignee_selected():
		choose_next_assignee()
		return
	if is_confirm_selected():
		if _has_plan():
			close()
		else:
			_message.text = tr("Choose an approach first, or go back.")
		return
	var id: StringName = get_selected_id()
	var cycle: Node = _cycle()
	if not _planning or id.is_empty() or cycle == null:
		return
	if _refused.has(id) and not _is_planned(id):
		_message.text = tr("That can't be planned now.")
		return
	if _is_planned(id):
		cycle.call(&"clear_plan", is_playable_note(id))
		_message.text = tr("Cleared.")
	elif int(cycle.call(&"plan", id)) == OK:
		_refused.erase(id)
		_message.text = tr("Planned for tonight.")
	else:
		_refused[id] = true
		_message.text = tr("That can't be planned now.")
	refresh()


static func expectation_word(result: StringName) -> String:
	return EXPECTATION_WORDS.get(result, EXPECTATION_WORDS[OperationResult.FAILURE])


func _menu_id() -> StringName:
	return MENU_ID


func _unhandled_input(event: InputEvent) -> void:
	if _open:
		for pair: Array in [[&"map_info_scroll_up", -1], [&"map_info_scroll_down", 1]]:
			if InputMap.has_action(pair[0]) and event.is_action_pressed(pair[0], true):
				_dossier_scroll.scroll_vertical += int(pair[1]) * MenuStyle.ROW_PITCH
				get_viewport().set_input_as_handled()
				return
	super(event)


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_select(_selected + (-1 if action == MenuInput.UP else 1))
		LEFT, RIGHT:
			var right_count: int = _card_count - _left_count
			if action == RIGHT and _selected < _left_count and right_count > 0:
				_select(_left_count + mini(_selected, right_count - 1))
			elif action == LEFT and _selected >= _left_count and _left_count > 0:
				_select(mini(_selected - _left_count, _left_count - 1))
		MenuInput.ACCEPT:
			choose()
		MenuInput.BACK:
			close()


func _ui_cursor() -> Variant:
	return _selected


func _on_closing() -> void:
	_connect_sources(false)
	_message.text = ""


func _refresh_hint() -> void:
	if _hint == null:
		return
	if not _planning or _slots.is_empty():
		_hint.text = InputGlyphs.prompt_text(MenuInput.CANCEL, _keys.device, tr("Back"))
	elif is_assignee_selected():
		_hint.text = _keys.hint(tr("Change"), tr("Back"))
	elif is_confirm_selected():
		_hint.text = _keys.hint(tr("Seal the plan"), tr("Back"))
	else:
		_hint.text = _keys.hint(tr("Clear") if _is_planned(get_selected_id()) else tr("Plan"), tr("Back"))


func _select(index: int) -> void:
	var next: int = clampi(index, 0, maxi(0, _slots.size() - 1))
	if next == _selected or _slots.is_empty():
		return
	_selected = next
	_message.text = ""
	_mark()


func _build(left: Array[OperationData], right: Array[OperationData]) -> void:
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_slots.clear()
	_notes.clear()
	_operations.clear()
	_tag = null
	_heading(tr("Your approach tonight") if _planning else tr("Tonight"))
	_cards(left, _nothing_ready_text() if _planning else tr("Nothing planned."))
	_left_count = _slots.size()
	_heading(tr("Work for your contacts") if _planning else tr("Your contacts"))
	_cards(right, tr("No work for your contacts yet.") if _planning else tr("No one assigned."))
	_card_count = _slots.size()
	if has_assignee_row():
		_tag = _card(ASSIGNEE, TAG_SIZE, _assignee.line(), "")
		_tag.selectable = _planning
		if _planning:
			_slots.append(ASSIGNEE)
	_seal.visible = _planning and _card_count > 0
	if _seal.visible:
		_slots.append(CONFIRM)
	_seal.set_text(tr("Seal the plan"))


## M14 QA (S3): with nothing to plan, the board says what comes first: the story's next objective (before Hanne's
## scene, hearing her out), so it is never a dead end.
func _nothing_ready_text() -> String:
	var text: String = tr("Nothing is ready to plan yet.")
	var quests: Node = get_node_or_null(^"/root/Quests")
	if quests == null or not quests.has_method(&"book"):
		return text
	quests.call(&"book")
	var registry: QuestRegistry = quests.get(&"registry") as QuestRegistry
	var objective := GuidanceSteps.next_objective(GuidanceSteps.active_quest(registry, quests), quests) 			if registry != null else null
	if objective == null or objective.description.strip_edges().is_empty():
		return text
	return "%s %s" % [text, GuidanceSteps.first_sentence(tr(objective.description))]


func _cards(operations: Array[OperationData], empty_text: String) -> void:
	if operations.is_empty():
		_list.add_child(HqText.label(empty_text, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL, true, true))
		return
	for operation: OperationData in operations:
		var card := _card(operation.id, CARD_SIZE, tr(operation.title), _second_line(operation))
		card.selectable = _planning
		_operations[operation.id] = operation
		_notes[operation.id] = card
		if _planning:
			_slots.append(operation.id)
		elif not _slots.has(operation.id):
			_slots.append(operation.id)  # read only: listed, never selected


func _card(id: StringName, card_size: Vector2, title: String, line: String) -> OperationCard:
	var holder := MarginContainer.new()  # room above the card for its pin
	holder.add_theme_constant_override(&"margin_top", 3)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := OperationCard.new()
	card.name = String(id)
	card.id = id
	card.setup(card_size)
	holder.add_child(card)
	_list.add_child(holder)
	card.show_text(title, line)
	return card


func _heading(text: String) -> void:
	_list.add_child(HqText.heading(text, PixelUi.Role.STORY, true))


func _second_line(operation: OperationData) -> String:
	if operation.is_playable():
		return "%s, %s" % [tr(OperationData.template_name(operation.template)), _place_name(operation.location_id)]
	var cycle: Node = _cycle()
	var expected: StringName = StringName(cycle.call(&"expectation", operation.id)) if cycle != null \
			else OperationResult.FAILURE
	return "%s %s" % [tr("Expected:"), tr(expectation_word(expected))]


func _mark() -> void:
	if not _planning and _selected >= _card_count:
		_selected = 0
	for id: StringName in _notes:
		var card: OperationCard = _notes[id]
		card.set_mark(tr("Planned") if _is_planned(id) else "")
		card.set_unavailable(tr("Not tonight") if _refused.has(id) else "")
		card.set_selected(_planning and _slots[_selected] == id)
	if _tag != null:
		_tag.set_selected(is_assignee_selected())
	_seal.set_state(is_confirm_selected(), _has_plan())
	var control: Control = _slot_control(_slots[_selected]) if _selected < _slots.size() else null
	if control != null and control != _seal:
		_scroll.ensure_control_visible(control)
	_fill_dossier()
	_refresh_hint()


func _fill_dossier() -> void:
	for child: Node in _dossier.get_children():
		_dossier.remove_child(child)
		child.queue_free()
	if not _planning:
		for id: StringName in get_note_ids():
			_write_operation(_operations[id])
	elif is_assignee_selected():
		_write([tr("Who goes"), PackedStringArray([tr(OperationsBoardDossier.ASSIGNEE_TEXT), _assignee.line()]),
				PixelUi.Role.PRIMARY])
	elif is_confirm_selected():
		var lines := PackedStringArray()
		for id: StringName in get_note_ids():
			if _is_planned(id):
				lines.append(tr(_operations[id].title))
		lines.append(tr(OperationsBoardDossier.CONFIRM_TEXT) if _has_plan() else tr("Nothing is planned yet."))
		_write([tr("Tonight's plan"), lines, PixelUi.Role.PRIMARY])
	elif _operations.has(get_selected_id()):
		_write_operation(_operations[get_selected_id()])
	_dossier_scroll.scroll_vertical = 0


func _write_operation(operation: OperationData) -> void:
	_dossier.add_child(HqText.label(tr(operation.title), PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING, true, true))
	_dossier.add_child(HqText.label(_second_line(operation), PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL, true, true))
	for section: Array in OperationsBoardDossier.sections(operation):
		_write(section)


## One section: [heading, lines, heading role]. An empty heading writes only the lines.
func _write(section: Array) -> void:
	if not String(section[0]).is_empty():
		_dossier.add_child(HqText.gap(4))
		_dossier.add_child(HqText.heading(String(section[0]), section[2] as PixelUi.Role, true))
	for line: String in section[1] as PackedStringArray:
		var label := HqText.label(line, PixelUi.Role.BODY, PixelUi.FONT_BODY, true, true)
		label.custom_minimum_size = Vector2(_dossier_scroll.size.x - JournalView.SCROLL_WIDTH - 2, 0)
		_dossier.add_child(label)


func _slot_control(id: StringName) -> Control:
	if id == ASSIGNEE:
		return _tag
	if id == CONFIRM:
		return _seal
	return _notes.get(id) as Control


func _has_plan() -> bool:
	var cycle: Node = _cycle()
	return cycle != null and (not StringName(cycle.call(&"planned_operation")).is_empty()
			or not StringName(cycle.call(&"planned_assignment")).is_empty())


func _is_planned(id: StringName) -> bool:
	var cycle: Node = _cycle()
	if cycle == null or id.is_empty():
		return false
	return id == StringName(cycle.call(&"planned_operation")) or id == StringName(cycle.call(&"planned_assignment"))


func _refresh_resources() -> void:
	var hq: Node = _hq()
	if hq == null:
		_resources.text = ""
		return
	_resources.text = "%s %d" % [tr("Money"), int(hq.call(&"get_money"))]
	# M14 (H8): the Blood reserve only while something can use or change it (ReserveUse).
	if ReserveUse.in_play(hq, _roster(), _cycle()):
		_resources.text += "   %s %d" % [tr("Blood reserve"), int(hq.call(&"get_blood_reserve"))]


func _find_operation(id: StringName) -> OperationData:
	if id.is_empty():
		return null
	var registry: OperationRegistry = operation_registry
	var cycle: Node = _cycle()
	if registry == null and cycle != null:
		registry = cycle.get(&"operation_registry") as OperationRegistry
	if registry == null and ResourceLoader.exists(OperationRegistry.PATH):
		registry = load(OperationRegistry.PATH) as OperationRegistry
	return registry.find(id) if registry != null else null


func _place_name(location_id: StringName) -> String:
	if location_id.is_empty():
		return ""
	var registry: LocationRegistry = location_registry
	if registry == null:
		registry = SceneRouter.registry
	if registry == null and ResourceLoader.exists(SceneRouter.REGISTRY_PATH):
		registry = load(SceneRouter.REGISTRY_PATH) as LocationRegistry
	return tr(registry.display_name(location_id)) if registry != null else String(location_id)


func _connect_sources(on: bool) -> void:
	var sources: Array[Signal] = []
	var cycle: Node = _cycle()
	if cycle != null and cycle.has_signal(&"plan_changed"):
		sources.append(Signal(cycle, &"plan_changed"))
	for source_node: Node in [_hq(), _roster()]:
		if source_node != null and source_node.has_signal(&"changed"):
			sources.append(Signal(source_node, &"changed"))
	for source: Signal in sources:
		if on and not source.is_connected(refresh):
			source.connect(refresh)
		elif not on and source.is_connected(refresh):
			source.disconnect(refresh)


func _roster() -> Node:
	return roster if roster != null else get_node_or_null(^"/root/Roster")
