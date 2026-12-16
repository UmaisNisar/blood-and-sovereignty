class_name FacilityPrompt
extends HqScreen
## The HQ's build prompt (M9 plan D10, D16; GDD §11.1): opened by `EventBus.facility_slot_used(facility_id)`,
## menu id `facility_prompt`. A fixed 288×160 box: the facility's name, its description (three lines), its
## cost and the money held, a message line, then two choices, "Build" above "Not now". It opens on "Not
## now", so a quick second press of `interact` never spends money (as the M6 confirm box).
## - "Build" calls `Headquarters.build_facility`. Built: the prompt closes (the slot shows the facility).
##   Not affordable: "Not enough money." (shown from the start too, and nothing is spent).
## - Facilities are built at dusk only (plan D10; the prompt is the caller that checks the phase): at another
##   phase, or when it is already built or unknown, only "Not now" is offered, with the reason.
## Money is a resource and is shown as a number; no political value is shown.

const MENU_ID := &"facility_prompt"
enum Choice { BUILD, NOT_NOW }
const CHOICES_TOP := 107

var _facility_id: StringName = &""
var _selected: int = Choice.NOT_NOW
var _can_build: bool = false
var _cursors: Array[Label] = []
var _choices: Array[Label] = []

@onready var _box: Panel = $Box
@onready var _title: Label = $Box/Title
@onready var _description: Label = $Box/Description
@onready var _cost: Label = $Box/Cost
@onready var _message: Label = $Box/Message
@onready var _hint: Label = $Box/Hint


func _ready() -> void:
	super()
	PixelUi.style_role(_title, PixelUi.Role.PRIMARY, PixelUi.FONT_HEADING)
	for label: Label in [_description, _cost, _message, _hint]:
		PixelUi.style_label(label, PixelUi.BONE_1)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.max_lines_visible = 3
	_description.add_theme_constant_override(&"line_spacing", ConfirmBox.LINE_SPACING)
	PixelUi.style_role(_message, PixelUi.Role.BODY)
	for i: int in Choice.size():
		var y: float = CHOICES_TOP + i * MenuStyle.ROW_PITCH
		_cursors.append(MenuStyle.label(_box, "Cursor%d" % i,
				Rect2(8, y, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		_choices.append(MenuStyle.label(_box, "Choice%d" % i,
				Rect2(8 + MenuStyle.CURSOR_WIDTH, y, _box.size.x - 16 - MenuStyle.CURSOR_WIDTH,
				MenuStyle.LABEL_HEIGHT), PixelUi.BONE_1))
	EventBus.facility_slot_used.connect(open_for)


## Opens for `facility_id`, on "Not now". Ignored while already open.
func open_for(facility_id: StringName) -> void:
	if _open:
		return
	_facility_id = facility_id
	_selected = Choice.NOT_NOW
	_fill()
	_show_screen()


func get_facility_id() -> StringName:
	return _facility_id


func get_selected() -> int:
	return _selected


func get_message() -> String:
	return _message.text


func get_hint() -> String:
	return _hint.text


## The choices offered, top to bottom.
func get_choices() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Label in _choices:
		if not label.text.is_empty():
			texts.append(label.text)
	return texts


## Builds the facility (as choosing "Build"). Closes when built; otherwise says why not.
func build() -> void:
	var hq: Node = _hq()
	if not _can_build or hq == null:
		return
	var error: int = hq.call(&"build_facility", _facility_id)
	if error == OK:
		close()
		return
	_fill()
	_message.text = tr("Not enough money.") if error == ERR_UNAVAILABLE else tr("It can't be built now.")


func _menu_id() -> StringName:
	return MENU_ID


func _on_action(action: StringName) -> void:
	match action:
		MenuInput.UP, MenuInput.DOWN:
			if _can_build:
				_selected = Choice.BUILD if action == MenuInput.UP else Choice.NOT_NOW
				_mark()
		MenuInput.ACCEPT:
			if _selected == Choice.BUILD:
				build()
			else:
				close()
		MenuInput.BACK:
			close()


func _ui_cursor() -> Variant:
	return _selected


func _on_closing() -> void:
	_facility_id = &""


func _refresh_hint() -> void:
	if _hint != null:
		_hint.text = _keys.hint(tr("Choose"), tr("Back"))


## Fills every line from the facility, the money held and the phase.
func _fill() -> void:
	var hq: Node = _hq()
	var facility: FacilityData = hq.call(&"find_facility", _facility_id) as FacilityData if hq != null else null
	var money: int = int(hq.call(&"get_money")) if hq != null else 0
	var cycle: Node = _cycle()
	var at_dusk: bool = cycle != null and StringName(cycle.call(&"get_phase")) == NightPhase.DUSK
	var built: bool = hq != null and bool(hq.call(&"has_facility", _facility_id))
	_title.text = tr(facility.display_name) if facility != null else tr("Nothing to build")
	_description.text = tr(facility.description) if facility != null else ""
	_cost.text = "%s %d   %s %d" % [tr("Cost"), facility.cost, tr("You have"), money] if facility != null \
			else "%s %d" % [tr("You have"), money]
	_can_build = facility != null and at_dusk and not built
	if built:
		_message.text = tr("Already built.")
	elif facility != null and not at_dusk:
		_message.text = tr("Build at dusk, before the night begins.")
	elif facility != null and money < facility.cost:
		_message.text = tr("Not enough money.")
	else:
		_message.text = ""
	if not _can_build:
		_selected = Choice.NOT_NOW
	_choices[Choice.BUILD].text = tr("Build") if _can_build else ""
	_choices[Choice.NOT_NOW].text = tr("Not now")
	_mark()


func _mark() -> void:
	for i: int in Choice.size():
		MenuStyle.mark(_cursors[i], _choices[i], i == _selected)
