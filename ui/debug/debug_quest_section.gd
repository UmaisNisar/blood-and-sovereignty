class_name DebugQuestSection
extends Control
## The debug menu's quest page (M7 plan D9; quest template field 17: every outcome reachable from the debug
## menu). For each registered quest, in registry order: a line with its id, status, recorded approach and
## outcome, then buttons that apply one story effect each through `GameState.apply_effects([...], &"debug")`,
## so they obey the quest rules exactly as content does:
## - Start (START_QUEST) and Fail (FAIL_QUEST);
## - one per objective (COMPLETE_OBJECTIVE), "[x]" once done;
## - one per approach (RECORD_APPROACH) and per declared outcome (RECORD_OUTCOME), "[x]" on the recorded one.
## Debug builds only, like the menu (the menu frees itself, and this with it, in a release build).

const SOURCE := &"debug"
const CHECKED := "[x] "
const UNCHECKED := "[-] "

## Injected by tests. Unset: the `Quests` autoload. Needs `status`, `approach`, `outcome`,
## `is_objective_done`, a `registry` property and a `changed` signal.
var quests: Node = null
## Injected by tests. Unset: `quests.registry`, else loaded from QuestRegistry.PATH.
var registry: QuestRegistry = null
## Injected by tests. Unset: the `GameState` autoload. Needs `apply_effects(effects, source)`.
var effects_target: Object = null
## Where a line about the last press goes (the menu's status line); optional.
var status_label: Label = null

var _list: VBoxContainer
var _built: bool = false
## Per quest: its line and its buttons, in order.
var _lines: Dictionary[StringName, Label] = {}
var _buttons: Dictionary[StringName, Array] = {}
## The buttons that show a mark: [button, quest_id, type, value, text].
var _marks: Array[Array] = []
## The quest source whose `changed` this follows.
var _listened: Node = null


func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "QuestScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "List"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)


func _exit_tree() -> void:
	_listen_to(null)


## Builds the quest list the first time, then re-reads every quest's state. Follows the quest source's
## `changed` from here on.
func build() -> void:
	_listen_to(_quests())
	if not _built:
		_built = true
		var quest_registry := _registry()
		if quest_registry == null or quest_registry.quests.is_empty():
			DebugLists.add_note(_list, "No quest registry." if quest_registry == null else "No quests.")
		else:
			for quest: QuestData in quest_registry.quests:
				if quest != null:
					_add_quest(quest)
	refresh()


## Applies one effect of `type` to `quest_id` (with `value` for objectives, approaches and outcomes).
func apply(type: StoryEffectData.Type, quest_id: StringName, value: StringName = &"") -> void:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = quest_id
	effect.value = value
	var effects: Array[StoryEffectData] = [effect]
	(effects_target if effects_target != null else GameState).call(&"apply_effects", effects, SOURCE)
	if status_label != null:
		var what: String = StoryEffectData.Type.keys()[type]
		status_label.text = "%s %s %s" % [what, quest_id, value] if value != &"" else "%s %s" % [what, quest_id]


## Every quest's line and marks, from the quest state now.
func refresh() -> void:
	var source := _quests()
	if source == null:
		return
	for quest_id: StringName in _lines:
		var approach_id: StringName = StringName(source.call(&"approach", quest_id))
		var outcome_id: StringName = StringName(source.call(&"outcome", quest_id))
		_lines[quest_id].text = "%s: %s   approach: %s   outcome: %s" % [quest_id,
				source.call(&"status", quest_id), approach_id if approach_id != &"" else "-",
				outcome_id if outcome_id != &"" else "-"]
	for mark: Array in _marks:
		var button := mark[0] as Button
		var quest_id: StringName = mark[1]
		var type: StoryEffectData.Type = mark[2]
		var value: StringName = mark[3]
		var done: bool = false
		match type:
			StoryEffectData.Type.COMPLETE_OBJECTIVE:
				done = bool(source.call(&"is_objective_done", quest_id, value))
			StoryEffectData.Type.RECORD_APPROACH:
				done = StringName(source.call(&"approach", quest_id)) == value
			StoryEffectData.Type.RECORD_OUTCOME:
				done = StringName(source.call(&"outcome", quest_id)) == value
		button.text = (CHECKED if done else UNCHECKED) + String(mark[4])


## The buttons of `quest_id`, in order (tests).
func get_buttons(quest_id: StringName) -> Array[Button]:
	var found: Array[Button] = []
	if _buttons.has(quest_id):
		found.assign(_buttons[quest_id])
	return found


func get_line(quest_id: StringName) -> String:
	return _lines[quest_id].text if _lines.has(quest_id) else ""


func _add_quest(quest: QuestData) -> void:
	var line := Label.new()
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	PixelUi.style_label(line, PixelUi.BONE_2)
	_list.add_child(line)
	_lines[quest.id] = line
	_buttons[quest.id] = []
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 2)
	row.add_theme_constant_override(&"v_separation", 1)
	_list.add_child(row)
	_button(row, quest.id, "Start", apply.bind(StoryEffectData.Type.START_QUEST, quest.id, &""))
	for objective: ObjectiveData in quest.objectives:
		if objective != null:
			_marked_button(row, quest.id, StoryEffectData.Type.COMPLETE_OBJECTIVE, objective.id, String(objective.id))
	for approach: ApproachData in quest.approaches:
		if approach != null:
			_marked_button(row, quest.id, StoryEffectData.Type.RECORD_APPROACH, approach.id, "approach %s" % approach.id)
	for outcome: StringName in quest.outcomes:
		_marked_button(row, quest.id, StoryEffectData.Type.RECORD_OUTCOME, outcome, "outcome %s" % outcome)
	_button(row, quest.id, "Fail", apply.bind(StoryEffectData.Type.FAIL_QUEST, quest.id, &""))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	_list.add_child(gap)


func _button(row: HFlowContainer, quest_id: StringName, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_pressed)
	row.add_child(button)
	_buttons[quest_id].append(button)
	return button


func _marked_button(row: HFlowContainer, quest_id: StringName, type: StoryEffectData.Type, value: StringName,
		text: String) -> void:
	_marks.append([_button(row, quest_id, text, apply.bind(type, quest_id, value)), quest_id, type, value, text])


## Refreshes on `source.changed` (and stops following the previous source).
func _listen_to(source: Node) -> void:
	if is_instance_valid(_listened) and _listened != source and _listened.is_connected(&"changed", refresh):
		_listened.disconnect(&"changed", refresh)
	_listened = source
	if source != null and source.has_signal(&"changed") and not source.is_connected(&"changed", refresh):
		source.connect(&"changed", refresh)


func _quests() -> Node:
	return quests if quests != null else get_node_or_null(^"/root/Quests")


func _registry() -> QuestRegistry:
	if registry != null:
		return registry
	var source := _quests()
	var from_source: QuestRegistry = source.get(&"registry") as QuestRegistry if source != null else null
	if from_source != null:
		return from_source
	if ResourceLoader.exists(QuestRegistry.PATH):
		registry = load(QuestRegistry.PATH) as QuestRegistry
	return registry
