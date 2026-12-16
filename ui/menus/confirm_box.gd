class_name ConfirmBox
extends Panel
## A yes-or-no question over a menu (M6 plan D7): overwrite a save, or quit. Fixed size (288×96): the
## question on up to two lines, the two choices under it (confirm above cancel), the key hint at the bottom.
## It opens with cancel selected, so a quick second press of `interact` never confirms by accident.
##
## Passive: the menu that owns it routes its input here (`move`, `is_confirm_selected`, `dismiss`), so one
## script decides what each press does and nothing depends on the order nodes receive input in.

const CONFIRM_INDEX := 0
const CANCEL_INDEX := 1
const OPTIONS_TOP := 40
const LINE_SPACING := -2

var _selected: int = CANCEL_INDEX
var _cursors: Array[Label] = []
var _options: Array[Label] = []

@onready var _text: Label = $Text
@onready var _hint: Label = $Hint


func _ready() -> void:
	PixelUi.style_role(_text, PixelUi.Role.BODY)
	# 15 px rows, as the dialogue box: two lines fit the 34 px text area.
	_text.add_theme_constant_override(&"line_spacing", LINE_SPACING)
	PixelUi.style_role(_hint, PixelUi.Role.SECONDARY)
	for i: int in 2:
		var y: float = OPTIONS_TOP + i * MenuStyle.ROW_PITCH
		_cursors.append(MenuStyle.label(self, "Cursor%d" % i,
				Rect2(8, y, MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT), PixelUi.BONE_2))
		_options.append(MenuStyle.label(self, "Option%d" % i,
				Rect2(8 + MenuStyle.CURSOR_WIDTH, y, size.x - 16 - MenuStyle.CURSOR_WIDTH, MenuStyle.LABEL_HEIGHT),
				PixelUi.BONE_1))
	visible = false


## Shows `question` with the two choices, cancel selected.
func ask(question: String, confirm_word: String, cancel_word: String, hint: String) -> void:
	_text.text = question
	_options[CONFIRM_INDEX].text = confirm_word
	_options[CANCEL_INDEX].text = cancel_word
	_hint.text = hint
	_selected = CANCEL_INDEX
	visible = true
	_refresh()


func is_asking() -> bool:
	return visible


## One step up (-1) or down (+1); it does not wrap.
func move(step: int) -> void:
	_selected = clampi(_selected + step, CONFIRM_INDEX, CANCEL_INDEX)
	_refresh()


func is_confirm_selected() -> bool:
	return _selected == CONFIRM_INDEX


func set_hint(text: String) -> void:
	_hint.text = text


func dismiss() -> void:
	visible = false
	_text.text = ""
	_hint.text = ""


func get_text() -> String:
	return _text.text


func get_hint() -> String:
	return _hint.text


## The two choices' texts, confirm first.
func get_options() -> PackedStringArray:
	return PackedStringArray([_options[CONFIRM_INDEX].text, _options[CANCEL_INDEX].text])


func get_selected() -> int:
	return _selected


func _refresh() -> void:
	for i: int in 2:
		MenuStyle.mark(_cursors[i], _options[i], i == _selected)
