class_name OperationsBoardSeal
extends Panel
## The operations board's confirm control (M14 addendum 3, G6): a crimson wax seal, unlike the paper cards and the
## writing on the board, so the one control that commits the plan never reads as a choice or as information.
## - **available:** Crimson 3 wax, Bone 3 words;
## - **selected:** a 2 px Candle 4 edge and a `>` before the words;
## - **unavailable** (nothing planned yet): Stone 2 wax, Stone 4 words, no edge.
## Fixed size; only colours, the edge and the cursor change.

const SIZE := Vector2(132, 20)
const WAX := Color("#8C1A2B")
const WAX_DULL := Color("#3F424C")
const EDGE := Color("#5E0F1C")
const EDGE_SELECTED := Color("#F0A033")

var _style := StyleBoxFlat.new()
var _label: Label
var _text: String = ""
var _selected: bool = false
var _available: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE
	_style.anti_aliasing = false
	add_theme_stylebox_override(&"panel", _style)
	_label = Label.new()
	_label.name = "Text"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PixelUi.style_role(_label, PixelUi.Role.PRIMARY)
	add_child(_label)


func _ready() -> void:
	_label.position = Vector2(2, 1)
	_label.size = Vector2(SIZE.x - 4, SIZE.y - 2)
	_refresh()


func set_text(text: String) -> void:
	_text = text
	_refresh()


## Selected (the cursor is on it) and available (there is a plan to seal).
func set_state(selected: bool, available: bool) -> void:
	_selected = selected
	_available = available
	_refresh()


func is_selected() -> bool:
	return _selected


func is_available() -> bool:
	return _available


func get_text() -> String:
	return _label.text


func _refresh() -> void:
	_style.bg_color = WAX if _available else WAX_DULL
	_style.set_border_width_all(2 if _selected else 1)
	_style.border_color = EDGE_SELECTED if _selected else (EDGE if _available else WAX_DULL)
	_label.text = ("%s %s" % [MenuStyle.CURSOR, _text]) if _selected else _text
	_label.add_theme_color_override(&"font_color",
			PixelUi.role_color(PixelUi.Role.PRIMARY if _available else PixelUi.Role.OPTIONAL))
