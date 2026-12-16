class_name JournalPageHost
extends Control
## A journal tab that hosts another agent's page (M14 plan E2, E8, E13): the Map tab (agent M's GravenholmMap) and
## the Abilities tab (agent G2's ability page). It loads `scene_path` once, places it at its own fixed size centred
## in this 584×266 area (whole pixels), and opens it (`open_for(&"journal")`, when it has that method) each time the
## tab shows. Until the scene exists it shows `placeholder_text`.
##
## The hosted page's contract (all optional but the Control root): `open_for(context: StringName)` (the map), or
## `show_page(device: InputGlyphs.Device)` (the ability page: called again when the player's device changes);
## `handle_action(action: StringName) -> bool` to take the arrows (and `interact`) while the journal hands them over;
## `move_hint(device: InputGlyphs.Device) -> String` for the journal's key hint while it does.

const MAP_SCENE := "res://ui/map/gravenholm_map.tscn"
const ABILITIES_SCENE := "res://ui/hud/ability_page.tscn"

## The page's scene; tests point it elsewhere.
@export var scene_path: String = MAP_SCENE
@export var placeholder_text: String = "The map of Gravenholm is not drawn yet."

var _page: Control = null

@onready var _placeholder: Label = $Placeholder


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	PixelUi.style_label(_placeholder, PixelUi.BONE_1)


## Loads the page the first time, then opens it for `context` (or shows it for `device`).
func show_page(context: StringName, device: InputGlyphs.Device = InputGlyphs.Device.KEYBOARD) -> void:
	if _page == null and ResourceLoader.exists(scene_path):
		var scene := load(scene_path) as PackedScene
		_page = scene.instantiate() as Control if scene != null else null
		if _page != null:
			add_child(_page)
			_page.position = ((size - _page.size) / 2.0).floor()
	_placeholder.visible = _page == null
	_placeholder.text = tr(placeholder_text) if _page == null else ""
	if _page != null and _page.has_method(&"open_for"):
		_page.call(&"open_for", context)
	elif _page != null and _page.has_method(&"show_page"):
		_page.call(&"show_page", device)


## The hosted page, or null.
func get_page() -> Control:
	return _page


## Whether the page takes input (it has `handle_action`).
func is_interactive() -> bool:
	return _page != null and _page.has_method(&"handle_action")


## Hands `action` to the page. False when it didn't use it (or there is no interactive page).
func handle(action: StringName) -> bool:
	return is_interactive() and bool(_page.call(&"handle_action", action))


## The page's own "Move" hint for `device` (empty without one).
func move_hint(device: InputGlyphs.Device) -> String:
	return String(_page.call(&"move_hint", device)) if _page != null and _page.has_method(&"move_hint") else ""
