extends GdUnitTestSuite
## The combat HUD (M8 plan D15; Art Bible §9; M14 addendum 3, G3: Health only, Adrian's Blood is gone): Health
## follows EventBus.player_health_changed; a bar, no numbers, led by an icon (since M14 addendum 2, F1: a heart, no
## panel and no words); hidden while any menu is open; the rows, tracks and icons never move or resize, whatever the
## values. The last test runs the real main scene.

const HUD_SCENE := "res://ui/hud/hud.tscn"
const MAIN_SCENE := "res://core/main/main.tscn"
const TIMEOUT_MS := 4000


var _hud: Hud
var _main: Node = null
var _saved_fades: Array[float] = []


func before_test() -> void:
	_hud = (load(HUD_SCENE) as PackedScene).instantiate() as Hud
	add_child(_hud)


func after_test() -> void:
	if is_instance_valid(_hud):
		_hud.free()
	if _main != null:
		_main.free()
		_main = null
		SceneRouter.setup(null, null, null, null)
		SceneRouter.fade_out_seconds = _saved_fades[0]
		SceneRouter.fade_in_seconds = _saved_fades[1]
		SceneRouter.first_fade_in_seconds = _saved_fades[2]


## Every Control's rect in the HUD except the two fills, which are what changes.
func _layout(hud: Hud) -> Dictionary[String, Rect2]:
	var rects: Dictionary[String, Rect2] = {}
	for node: Node in hud.find_children("*", "Control", true, false):
		if node.name != "Fill":
			rects[String(hud.get_path_to(node))] = (node as Control).get_global_rect()
	return rects


func test_it_shows_icons_and_bars_at_the_top_left_with_no_numbers() -> void:
	var box := _hud.get_node(^"Box") as Control
	assert_vector(box.position).is_equal(Vector2(8, 8))
	assert_vector(box.size).is_equal(Hud.BOX_SIZE)
	for icon: NodePath in [^"Box/HealthIcon"]:
		assert_object((_hud.get_node(icon) as TextureRect).texture).is_not_null()
	for label: Node in _hud.find_children("*", "Label", true, false):
		assert_bool((label as Label).text.is_valid_int()).is_false()
		assert_bool(RegEx.create_from_string("[0-9]").search((label as Label).text) == null).is_true()
	assert_object(_hud.get_node_or_null(^"Box/BloodTrack")).is_null()
	for path: NodePath in [^"Box/HealthTrack"]:
		assert_vector((_hud.get_node(path) as Control).size).is_equal(Vector2(Hud.BAR_SIZE + Vector2i(2, 2)))


func test_health_follows_player_health_changed() -> void:
	assert_int(_hud.get_health_fill_width()).is_equal(Hud.BAR_SIZE.x)  # no player yet: full
	EventBus.player_health_changed.emit(50, 100)
	assert_int(_hud.get_health_fill_width()).is_equal(Hud.BAR_SIZE.x / 2)
	EventBus.player_health_changed.emit(1, 100)
	assert_int(_hud.get_health_fill_width()).is_equal(1)  # a sliver still shows
	EventBus.player_health_changed.emit(0, 100)
	assert_int(_hud.get_health_fill_width()).is_equal(0)
	EventBus.player_health_changed.emit(100, 100)
	assert_int(_hud.get_health_fill_width()).is_equal(Hud.BAR_SIZE.x)


func test_fill_width_is_empty_only_at_zero_and_full_only_at_the_maximum() -> void:
	assert_int(Hud.fill_width(0, 100, 64)).is_equal(0)
	assert_int(Hud.fill_width(1, 100, 64)).is_equal(1)
	assert_int(Hud.fill_width(99, 100, 64)).is_equal(63)
	assert_int(Hud.fill_width(100, 100, 64)).is_equal(64)
	assert_int(Hud.fill_width(150, 100, 64)).is_equal(64)
	assert_int(Hud.fill_width(-5, 100, 64)).is_equal(0)
	assert_int(Hud.fill_width(5, 0, 64)).is_equal(0)
	var last: int = 0
	for value: int in 101:
		var width := Hud.fill_width(value, 100, 64)
		assert_int(width).is_greater_equal(last)
		last = width


func test_nothing_moves_or_resizes_whatever_the_values() -> void:
	var before := _layout(_hud)
	for value: int in [0, 1, 100, 37]:
		EventBus.player_health_changed.emit(value, 100)
		await get_tree().process_frame
		assert_dict(_layout(_hud)).is_equal(before)
		for fill: NodePath in [^"Box/HealthTrack/Fill"]:
			assert_vector((_hud.get_node(fill) as Control).position).is_equal(Vector2.ONE)
			assert_float((_hud.get_node(fill) as Control).size.y).is_equal(float(Hud.BAR_SIZE.y))


func test_it_hides_while_any_menu_is_open() -> void:
	assert_bool(_hud.visible).is_true()
	EventBus.menu_opened.emit(&"pause")
	assert_bool(_hud.visible).is_false()
	EventBus.menu_opened.emit(&"load")
	EventBus.menu_closed.emit(&"load")
	assert_bool(_hud.visible).is_false()  # the pause menu is still open
	EventBus.player_health_changed.emit(20, 100)  # a value change doesn't show it
	assert_bool(_hud.visible).is_false()
	EventBus.menu_closed.emit(&"pause")
	assert_bool(_hud.visible).is_true()
	EventBus.menu_closed.emit(&"journal")  # a menu that was never open changes nothing
	assert_bool(_hud.visible).is_true()


func test_the_bars_use_palette_colours() -> void:
	var fills := _hud.find_children("Fill", "ColorRect", true, false)
	assert_that((fills[0] as ColorRect).color).is_equal(Hud.HEALTH_FILL)
	assert_that((fills[1] as ColorRect).color).is_equal(Hud.NIGHT_FILL)  # the night bar; no Blood bar
	assert_that((_hud.get_node(^"Box/HealthTrack") as ColorRect).color).is_equal(Color("#0B0E1A"))


func test_in_the_main_scene_it_is_under_ui_and_follows_health() -> void:
	_saved_fades = [SceneRouter.fade_out_seconds, SceneRouter.fade_in_seconds, SceneRouter.first_fade_in_seconds]
	SceneRouter.fade_out_seconds = 0.0
	SceneRouter.fade_in_seconds = 0.0
	SceneRouter.first_fade_in_seconds = 0.0
	_main = (load(MAIN_SCENE) as PackedScene).instantiate()
	add_child(_main)
	await await_signal_on(SceneRouter, "transition_finished", [], TIMEOUT_MS)
	var hud := _main.get_node(^"UI/Hud") as Hud
	assert_object(hud).is_not_null()
	assert_int(hud.get_index()).is_equal(0)  # drawn first: every menu and box covers it
	EventBus.player_health_changed.emit(50, 100)
	assert_int(hud.get_health_fill_width()).is_equal(Hud.BAR_SIZE.x / 2)
	assert_bool(hud.visible).is_true()
