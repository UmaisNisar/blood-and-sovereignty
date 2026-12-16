class_name RosterPanel
extends HqScreen
## The HQ's roster (GDD §10.2–§10.5; M10 plan E2, E3, E5, E6; redesigned as dossiers in M14 §4G, F3): opened by
## `EventBus.roster_requested`, menu id `roster_panel`. A fixed 592×322 box: the title and (only while something can
## use it) the Blood reserve; on the left the people Adrian knows, one RosterCard each (face, name, kind and role, state
## in words; registry order; unknown recruits left out), scrolling; on the right the RosterDossier on the selected one;
## under them a one-line message and the key hint.
## **The dossier** (words only, never a number, Q-17): their portrait (RosterPortraits); who they are; **Now** (what
## they are doing: listening in a district, out on tonight's assignment, or their state); **Standing** (the loyalty band
## in a sentence and what they care about); **Lately** (the turning, and the Roster's own words on their informant
## work); and their **actions**.
## **Actions:** "Recruit" (a candidate) or "Turn" (a recruited human who can be turned), as in M10, through the
## recruitment flow screen only; and, for someone who has joined (RecruitState.ASSIGNABLE) when the Roster has the
## informant contract (M14 §4G: informant_district, informant_problem, assign_informant, informant_status), "Listen in
## a district". That opens the district chooser in the dossier: every district of the map, closed ones with the
## Roster's reason; choosing one calls `Roster.assign_informant`; "Bring them home" recalls them.
## **Input:** Up and Down choose the person; Left and Right the action (when there are two); `interact` takes it, or
## says why it can't be taken now; `cancel` closes the chooser, else the panel. While the flow screen is up the panel
## stays, dimmed, and ignores input, then reads everything again. Only the flow recruits, asks for consent or turns
## (E5), and only the Roster posts an informant: this panel never changes state itself.
## The reasons are the Roster's own words: `recruit_problem`, the pure `TurningRules.problem` with consent taken as
## given (asking is the flow's next step; the flow and the Roster check everything again), and `informant_problem`.

const MENU_ID := &"roster_panel"
const RosterScript := preload("res://systems/roster/roster_manager.gd")
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")
enum Action { NONE, RECRUIT, TURN, LISTEN }
const ACTION_WORDS: Dictionary[Action, String] = {Action.NONE: "", Action.RECRUIT: "Recruit", Action.TURN: "Turn",
		Action.LISTEN: "Listen in a district"}
const LISTEN_ELSEWHERE := "Where {name} listens"
const CHOOSE_WORD := "Choose"
const CHOOSER_TITLE := "Where should %s listen?"
const RECALLED := "%s comes home."
const POSTED := "%s will listen in %s."
const NO_DISTRICT := RosterInformants.NO_DISTRICT

## The recruitment flow screen the actions open. Set in core/main/main.tscn; tests set it too.
@export var flow_screen: RecruitmentFlowScreen = null
## Portraits for the characters that have none of their own (character id → 64×64): the quay contact's letter.
@export var stand_in_portraits: Dictionary[StringName, Texture2D] = {}
## The portrait for anyone else without one.
@export var no_likeness: Texture2D = null

## Injected by tests. Unset: the `Roster` autoload.
var roster: Node = null
## Injected by tests. Unset: the Roster's, else the one at RecruitRegistry.PATH.
var recruit_registry: RecruitRegistry = null
## Injected by tests. Unset: CharacterRegistry.PATH.
var character_registry: CharacterRegistry = null
## Injected by tests. Unset: the `GameState` autoload (the story flags behind a dossier's "Lately").
var game_state: Node = null
## Injected by tests. Unset: MapData.PATH (the districts an informant can be sent to, and their names).
var map_data: MapData = null:
	set(value):
		map_data = value
		_informants.map_data = value

var _informants := RosterInformants.new(_roster, null, _say)

var _order: Array[StringName] = []
var _notes: Dictionary[StringName, RosterCard] = {}
var _selected: int = 0
var _action: int = 0
var _in_flow: bool = false
## The district chooser: its rows' district ids ("" for "Bring them home"), and the row with the cursor; -1 when shut.
var _choices: Array[StringName] = []
var _choice: int = -1

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _resources: Label = $Box/Resources
@onready var _scroll: ScrollContainer = $Box/Scroll
@onready var _list: VBoxContainer = $Box/Scroll/List
@onready var _dossier: RosterDossier = $Box/Dossier
@onready var _message: Label = $Box/Message
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	theme = JournalView.scroll_theme()
	_list.add_theme_constant_override(&"separation", 4)
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	PixelUi.style_role(_resources, PixelUi.Role.BODY)
	PixelUi.style_role(_message, PixelUi.Role.BODY)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	EventBus.roster_requested.connect(open)


func _unhandled_input(event: InputEvent) -> void:
	if not _in_flow:
		super(event)


## Opens on the first recruit. Ignored while already open.
func open() -> void:
	if _open:
		return
	_selected = 0
	_action = 0
	_choice = -1
	_in_flow = false
	_connect_sources(true)
	refresh()
	_show_screen()


## Reads the recruits, their states and the resources again and redraws, keeping the selected recruit.
func refresh() -> void:
	var keep: StringName = get_selected_id()
	_title.text = tr("Roster")
	var hq: Node = _hq()
	# M14 (H8): the Blood reserve only while something can use or change it (ReserveUse).
	_resources.text = "%s %d" % [tr("Blood reserve"), int(hq.call(&"get_blood_reserve"))] \
			if hq != null and ReserveUse.in_play(hq, _roster(), _cycle()) else ""
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_order.clear()
	_notes.clear()
	for recruit: RecruitData in _known():
		var note := RosterCard.new()
		note.name = String(recruit.id)
		note.id = recruit.id
		_list.add_child(note)
		var lines: PackedStringArray = [describe_state(recruit)]
		var reason: String = action_reason(recruit.id)
		if not reason.is_empty():
			lines.append(tr(reason))
		note.show_text(String(_roster().call(&"display_name", recruit.id)),
				RosterWords.kind_and_role(recruit, StringName(_roster().call(&"get_state", recruit.id))),
				"\n".join(lines))
		note.set_portrait(portrait_of(recruit))
		_order.append(recruit.id)
		_notes[recruit.id] = note
	if _order.is_empty():
		var empty := Label.new()
		empty.text = tr("No one has joined you yet.")
		PixelUi.style_label(empty, PixelUi.BONE_1)
		_list.add_child(empty)
	var at: int = _order.find(keep) if not keep.is_empty() else 0
	if at < 0 or at != _selected:
		_action = 0
	_selected = maxi(0, at)
	_action = clampi(_action, 0, maxi(0, actions_of(get_selected_id()).size() - 1))
	if _choice >= 0 and actions_of(get_selected_id()).find(Action.LISTEN) < 0:
		_choice = -1
	_mark_notes()


func get_note_ids() -> Array[StringName]:
	return _order.duplicate()


func get_note(id: StringName) -> RosterCard:
	return _notes.get(id) as RosterCard


func get_selected_id() -> StringName:
	return _order[_selected] if _selected < _order.size() else &""


func select_note(id: StringName) -> void:
	if id in _order:
		_select(_order.find(id))


func get_message() -> String:
	return _message.text


func get_hint() -> String:
	return _hint.text


func get_dossier() -> RosterDossier:
	return _dossier


func is_in_flow() -> bool:
	return _in_flow


func is_choosing_district() -> bool:
	return _choice >= 0


## The selected action (Action), or NONE.
func get_selected_action() -> Action:
	var actions: Array[Action] = actions_of(get_selected_id())
	return actions[_action] if _action < actions.size() else Action.NONE


## Moves the action cursor to `action` when the selected recruit offers it.
func select_action(action: Action) -> void:
	var at: int = actions_of(get_selected_id()).find(action)
	if at >= 0:
		_action = at
		_message.text = ""
		_mark_notes()


## The state and loyalty band in words: "Recruited. Loyalty: steady." Never a number.
func describe_state(recruit: RecruitData) -> String:
	var source: Node = _roster()
	if source == null:
		return ""
	var state := StringName(source.call(&"get_state", recruit.id))
	var text: String = tr(RosterWords.state_word(state, StringName(source.call(&"lost_reason", recruit.id)))) + "."
	if state == RecruitState.RECRUITED and recruit.kind == RecruitData.Kind.HUMAN and not recruit.can_be_turned:
		text = "%s %s" % [text, tr("A human ally.")]
	if state != RecruitState.LOST and state != RecruitState.REFUSED:
		text = "%s %s %s." % [text, tr("Loyalty:"),
				tr(RosterWords.band_word(StringName(source.call(&"loyalty_band", recruit.id))))]
	return text


## The recruitment action this recruit offers (Recruit or Turn), whether or not it can be taken now.
func action_of(id: StringName) -> Action:
	var source: Node = _roster()
	var recruit: RecruitData = _find(id)
	if source == null or recruit == null:
		return Action.NONE
	var state := StringName(source.call(&"get_state", id))
	if state == RecruitState.CANDIDATE:
		return Action.RECRUIT
	if state == RecruitState.RECRUITED and recruit.kind == RecruitData.Kind.HUMAN and recruit.can_be_turned:
		return Action.TURN
	return Action.NONE


## Every action this recruit offers, left to right: the recruitment action, then "Listen in a district" for someone
## who has joined, while the Roster has the informant contract.
func actions_of(id: StringName) -> Array[Action]:
	var found: Array[Action] = []
	var source: Node = _roster()
	if source == null or _find(id) == null:
		return found
	if action_of(id) != Action.NONE:
		found.append(action_of(id))
	if source.has_method(&"assign_informant") and StringName(source.call(&"get_state", id)) in RecruitState.ASSIGNABLE:
		found.append(Action.LISTEN)
	return found


## Why the recruit's recruitment action can't be taken now, untranslated, or empty when it can (or there is none).
func action_reason(id: StringName) -> String:
	var source: Node = _roster()
	match action_of(id):
		Action.RECRUIT:
			return String(source.call(&"recruit_problem", id))
		Action.TURN:
			var cycle: Node = _cycle()
			var hq: Node = _hq()
			var phase: StringName = StringName(cycle.call(&"get_phase")) if cycle != null else &""
			var location: StringName = StringName(cycle.call(&"get_location")) \
					if cycle != null and cycle.has_method(&"get_location") else &""
			var reserve: int = int(hq.call(&"get_blood_reserve")) if hq != null else 0
			return TurningRules.problem(_find(id), StringName(source.call(&"get_state", id)), true,
					bool(source.call(&"turning_failed", id)), phase, location, NightCycleScript.HQ_LOCATION, reserve,
					RosterScript.TURNING_COST)
	return ""


## Why `id` can't be sent to listen anywhere now, or empty when some district (or a recall) is open (RosterInformants).
func listen_reason(id: StringName) -> String:
	return _informants.listen_reason(id)


## The reason for `action`, or empty when it can be taken now.
func reason_for(id: StringName, action: Action) -> String:
	return listen_reason(id) if action == Action.LISTEN else action_reason(id)


func can_act(id: StringName) -> bool:
	return action_of(id) != Action.NONE and action_reason(id).is_empty()


## Takes the selected action: the flow screen for Recruit or Turn, the district chooser for Listen, or says why not.
func choose() -> void:
	var id: StringName = get_selected_id()
	var action: Action = get_selected_action()
	if id.is_empty() or action == Action.NONE:
		return
	var reason: String = reason_for(id, action)
	if not reason.is_empty():
		_message.text = tr(reason)
		return
	if action == Action.LISTEN:
		_open_chooser()
		return
	if flow_screen == null:
		push_error("RosterPanel: no flow screen set.")
		return
	_in_flow = true
	MenuStyle.dim(_box, true)
	flow_screen.closed.connect(_on_flow_closed, CONNECT_ONE_SHOT)
	if action == Action.RECRUIT:
		flow_screen.open_for_recruit(id)
	else:
		flow_screen.open_for_turn(id)


## The chooser's rows as shown: [district id ("" = bring them home), name, status word, can be chosen].
func get_choices() -> Array[Array]:
	var found: Array[Array] = []
	var id: StringName = get_selected_id()
	for district: StringName in _choices:
		found.append([district, _informants.choice_name(id, district), _informants.choice_status(id, district),
				_informants.is_open(id, district)])
	return found


## The district row with the chooser's cursor ("" for bring them home), or empty while it is shut (tests).
func get_choice() -> StringName:
	return _choices[_choice] if _choice >= 0 and _choice < _choices.size() else &""


## Moves the chooser's cursor to `district` ("" for bring them home).
func select_choice(district: StringName) -> void:
	if _choice >= 0 and district in _choices:
		_choice = _choices.find(district)
		_mark_notes()


## Posts the selected recruit to the chosen district (or brings them home) through the Roster; says the result.
func take_choice() -> void:
	if _choice < 0 or _choice >= _choices.size():
		return
	var id: StringName = get_selected_id()
	var district: StringName = _choices[_choice]
	if not _informants.is_open(id, district):
		_message.text = tr(_informants.why_not(id, district))
		return
	var name: String = String(_roster().call(&"display_name", id))
	var result: Error = _roster().call(&"assign_informant", id, district) as Error
	_choice = -1
	if result != OK:
		_message.text = tr(_informants.problem(id, district))
	else:
		_message.text = tr(RECALLED) % name if district.is_empty() \
				else tr(POSTED) % [name, RosterInformants.in_sentence(_informants.choice_name(id, district))]
	refresh()


## The portrait the roster shows for `recruit`: their character's, else a stand-in (stand_in_portraits), else
## `no_likeness`.
func portrait_of(recruit: RecruitData) -> Texture2D:
	var character: CharacterData = _characters().find(recruit.character) if _characters() != null else null
	if character != null and character.portrait != null:
		return character.portrait
	return stand_in_portraits.get(recruit.character, no_likeness)


func _menu_id() -> StringName:
	return MENU_ID


func _on_action(action: StringName) -> void:
	if _choice >= 0:
		match action:
			MenuInput.UP, MenuInput.DOWN:
				_choice = clampi(_choice + (-1 if action == MenuInput.UP else 1), 0, _choices.size() - 1)
				_message.text = ""
				_mark_notes()
			MenuInput.ACCEPT:
				take_choice()
			MenuInput.BACK:
				_choice = -1
				_message.text = ""
				_mark_notes()
		return
	match action:
		MenuInput.UP, MenuInput.DOWN:
			_select(_selected + (-1 if action == MenuInput.UP else 1))
		LEFT, RIGHT:
			var count: int = actions_of(get_selected_id()).size()
			if count > 1:
				_action = clampi(_action + (-1 if action == LEFT else 1), 0, count - 1)
				_message.text = ""
				_mark_notes()
		MenuInput.ACCEPT:
			choose()
		MenuInput.BACK:
			close()


func _ui_cursor() -> Variant:
	return "%d|%d|%d" % [_selected, _action, _choice]


func _on_closing() -> void:
	_connect_sources(false)
	_message.text = ""
	_choice = -1
	if _in_flow and flow_screen != null:
		if flow_screen.closed.is_connected(_on_flow_closed):
			flow_screen.closed.disconnect(_on_flow_closed)
		flow_screen.close()
	_in_flow = false
	MenuStyle.dim(_box, false)


func _on_flow_closed() -> void:
	_in_flow = false
	MenuStyle.dim(_box, false)
	_keys.reset()
	_opened_frame = Engine.get_process_frames()
	_message.text = ""
	refresh()


func _refresh_hint() -> void:
	if _hint == null:
		return
	var back: String = InputGlyphs.prompt_text(MenuInput.CANCEL, _keys.device, tr("Back"))
	if _choice >= 0:
		_hint.text = "%s  %s" % [InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, tr(CHOOSE_WORD)), back] \
				if _informants.is_open(get_selected_id(), _choices[_choice]) else back
		return
	var id: StringName = get_selected_id()
	var actions: Array[Action] = actions_of(id)
	var parts := PackedStringArray()
	if actions.size() > 1:
		parts.append("%s %s %s" % [InputGlyphs.binding_text(LEFT, _keys.device),
				InputGlyphs.binding_text(RIGHT, _keys.device), tr("Action")])
	var action: Action = get_selected_action()
	if action != Action.NONE and reason_for(id, action).is_empty():
		parts.append(InputGlyphs.prompt_text(MenuInput.ACCEPT, _keys.device, tr(_action_word(id, action))))
	parts.append(back)
	_hint.text = "  ".join(parts)


func _select(index: int) -> void:
	var next: int = clampi(index, 0, maxi(0, _order.size() - 1))
	if next == _selected or _order.is_empty():
		return
	_selected = next
	_action = 0
	_message.text = ""
	_mark_notes()


func _mark_notes() -> void:
	for i: int in _order.size():
		var note: RosterCard = _notes[_order[i]]
		note.set_selected(i == _selected)
		note.set_mark(tr(ACTION_WORDS[action_of(_order[i])]) if can_act(_order[i]) else "")
		if i == _selected:
			_scroll.ensure_control_visible(note)
	_show_dossier()
	_refresh_hint()


## Fills the dossier for the selected recruit, and the chooser while it is open.
func _show_dossier() -> void:
	var id: StringName = get_selected_id()
	var recruit: RecruitData = _find(id)
	var source: Node = _roster()
	if recruit == null or source == null:
		_dossier.hide_choices()
		_dossier.clear()
		return
	var state := StringName(source.call(&"get_state", id))
	var actions: Array[Array] = []
	var offered: Array[Action] = actions_of(id)
	for i: int in offered.size():
		actions.append([tr(_action_word(id, offered[i])), reason_for(id, offered[i]).is_empty(), i == _action])
	var status: String = String(source.call(&"informant_status", id)) if source.has_method(&"informant_status") \
			else ""
	var name: String = String(source.call(&"display_name", id))
	var state_source: Node = game_state if game_state != null else get_node_or_null(^"/root/GameState")
	var has_flag := func(flag: StringName) -> bool:
		return state_source != null and bool(state_source.call(&"has_flag", flag))
	_dossier.show_person(portrait_of(recruit), name, RosterWords.kind_and_role(recruit, state),
			tr(RosterWords.identity(recruit)), _now(id, state),
			RosterWords.standing(recruit, state, StringName(source.call(&"loyalty_band", id)), name),
			"\n".join(RosterWords.lately(recruit, name, state, bool(source.call(&"turning_failed", id)),
					int(source.call(&"nights_left", id)), bool(source.call(&"has_consent", id)), status, has_flag)),
			actions)
	if _choice < 0:
		_dossier.hide_choices()
		return
	var rows: Array[Array] = []
	for choice: Array in get_choices():
		rows.append([choice[1], choice[2], choice[3]])
	var district: StringName = _choices[_choice]
	_dossier.show_choices(tr(CHOOSER_TITLE) % String(source.call(&"display_name", id)), rows, _choice,
			_informants.detail(id, district), _informants.purpose(district))


## What they are doing now: listening in a district, out on tonight's assignment, else their state's line.
func _now(id: StringName, state: StringName) -> String:
	var district: StringName = _informants.district_of(id)
	if not district.is_empty():
		return tr(RosterWords.LISTENING) % RosterInformants.in_sentence(_informants.district_name(district))
	var cycle: Node = _cycle()
	if cycle != null and cycle.has_method(&"planned_assignee") and StringName(cycle.call(&"planned_assignee")) == id:
		return tr(RosterWords.ON_ASSIGNMENT)
	return _say(RosterWords.NOW.get(state, ""), id)


## The word for `action` on `id`'s dossier, translated and named.
func _action_word(id: StringName, action: Action) -> String:
	if action == Action.LISTEN and not _informants.district_of(id).is_empty():
		return _say(LISTEN_ELSEWHERE, id)
	return tr(ACTION_WORDS[action])


## `text` translated, with `id`'s name and pronouns filled (RosterWords.say).
func _say(text: String, id: StringName) -> String:
	var source: Node = _roster()
	var name: String = String(source.call(&"display_name", id)) if source != null else String(id)
	return RosterWords.say(tr(text), _find(id), name)


func _open_chooser() -> void:
	var id: StringName = get_selected_id()
	_choices = _informants.choices_for(id)
	_choice = _informants.first_choice(id, _choices)
	_message.text = ""
	_mark_notes()


func _characters() -> CharacterRegistry:
	if character_registry == null and ResourceLoader.exists(CharacterRegistry.PATH):
		character_registry = load(CharacterRegistry.PATH) as CharacterRegistry
	return character_registry


func _known() -> Array[RecruitData]:
	var known: Array[RecruitData] = []
	var registry: RecruitRegistry = _registry()
	var source: Node = _roster()
	if registry == null or source == null:
		return known
	for recruit: RecruitData in registry.recruits:
		if recruit != null and StringName(source.call(&"get_state", recruit.id)) != RecruitState.UNKNOWN:
			known.append(recruit)
	return known


func _find(id: StringName) -> RecruitData:
	var registry: RecruitRegistry = _registry()
	return registry.find(id) if registry != null else null


func _registry() -> RecruitRegistry:
	if recruit_registry == null:
		var source: Node = _roster()
		if source != null:
			recruit_registry = source.get(&"recruit_registry") as RecruitRegistry
	if recruit_registry == null and ResourceLoader.exists(RecruitRegistry.PATH):
		recruit_registry = load(RecruitRegistry.PATH) as RecruitRegistry
	return recruit_registry


func _roster() -> Node:
	return roster if roster != null else get_node_or_null(^"/root/Roster")


func _connect_sources(on: bool) -> void:
	var sources: Array[Signal] = []
	for source: Node in [_roster(), _hq()]:
		if source != null and source.has_signal(&"changed"):
			sources.append(Signal(source, &"changed"))
	var cycle: Node = _cycle()
	if cycle != null and cycle.has_signal(&"phase_changed"):
		sources.append(Signal(cycle, &"phase_changed"))
	for source: Signal in sources:
		var target: Callable = refresh if source.get_name() == &"changed" else _on_phase_changed
		if on and not source.is_connected(target):
			source.connect(target)
		elif not on and source.is_connected(target):
			source.disconnect(target)


func _on_phase_changed(_phase: StringName) -> void:
	refresh()
