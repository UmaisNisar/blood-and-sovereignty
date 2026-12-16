extends GdUnitTestSuite
## The debug menu's Combat page (M8 plan D13, D15): a third page beside World and Quests in the same fixed
## 608×328 panel, with the combat clock line, the player's Health restored or drained (never below 1),
## invulnerability under `&"debug"`, and the screen shake and hitbox overlay toggles. Uses a stand-in router,
## player, camera, overlay and clock (inner classes). (Its Blood line and buttons went with Adrian's Blood, M14 §4C.)

const MENU_SCENE := "res://ui/debug/debug_menu.tscn"
const PANEL_SIZE := Vector2(608, 328)


class FakeRouter:
	extends Node
	signal transition_started

	func go_to(_location_id: StringName, _spawn_id: StringName) -> void:
		pass

	func is_transitioning() -> bool:
		return false


## What the page needs from the player: get_health().
class FakePlayer:
	extends Node
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		add_child(health)

	func get_health() -> Health:
		return health


class FakeCamera:
	extends Node
	var shake_enabled: bool = true


class FakeOverlay:
	extends Node
	var shown: bool = false


class FakeClock:
	extends Node
	func describe() -> String:
		return "Combat 42 s of 300 s (14%)"


var _router: FakeRouter
var _player: FakePlayer
var _camera: FakeCamera
var _overlay: FakeOverlay
var _clock: FakeClock
var _menu: DebugMenu
var _section: DebugCombatSection
var _health_events: Array[Vector2i] = []


func before_test() -> void:
	GameState.reset()
	_router = FakeRouter.new()
	_player = FakePlayer.new()
	_camera = FakeCamera.new()
	_overlay = FakeOverlay.new()
	_clock = FakeClock.new()
	for node: Node in [_router, _player, _camera, _overlay, _clock]:
		add_child(node)
	_health_events = []
	_player.health.changed.connect(func(current: int, maximum: int) -> void:
		_health_events.append(Vector2i(current, maximum)))
	_menu = (load(MENU_SCENE) as PackedScene).instantiate() as DebugMenu
	_menu.router = _router
	_menu.flag_registry = IdRegistry.new()
	_menu.item_registry = ItemRegistry.new()
	_menu.debug_build_check = func() -> bool: return true
	add_child(_menu)
	_section = _menu.get_combat_section()
	_section.player = _player
	_section.camera = _camera
	_section.overlay = _overlay
	_section.clock = _clock


func after_test() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	for node: Node in [_router, _player, _camera, _overlay, _clock]:
		node.free()
	GameState.reset()


func _open_combat() -> void:
	_menu.open()
	(_menu.get_node(^"CombatPage") as Button).pressed.emit()


func _press(id: StringName) -> void:
	_section.get_button(id).pressed.emit()


func _status() -> String:
	return (_menu.get_node(^"Status") as Label).text


# --- The page -------------------------------------------------------------------------------------------

func test_the_combat_page_is_a_third_page_in_the_same_panel() -> void:
	_menu.open()
	assert_bool(_section.visible).is_false()
	(_menu.get_node(^"CombatPage") as Button).pressed.emit()
	assert_int(_menu.get_page()).is_equal(DebugMenu.Page.COMBAT)
	assert_bool(_section.visible).is_true()
	assert_bool(_menu.get_quest_section().visible).is_false()
	for path: NodePath in DebugMenu.WORLD_NODES:
		assert_bool((_menu.get_node(path) as Control).visible).override_failure_message(String(path)).is_false()
	assert_str((_menu.get_node(^"CombatPage") as Button).text).is_equal("> Combat")
	assert_str((_menu.get_node(^"QuestPage") as Button).text).is_equal("Quests")
	assert_vector(_menu.size).is_equal(PANEL_SIZE)
	assert_vector(_section.size).is_equal((_menu.get_quest_section() as Control).size)
	(_menu.get_node(^"QuestPage") as Button).pressed.emit()
	assert_bool(_section.visible).is_false()
	assert_vector(_menu.size).is_equal(PANEL_SIZE)


func test_the_title_row_buttons_do_not_overlap() -> void:
	var rects: Array[Rect2] = []
	for path: NodePath in [^"Title", ^"WorldPage", ^"QuestPage", ^"CombatPage", ^"Hint"]:
		rects.append((_menu.get_node(path) as Control).get_rect())
	for i: int in rects.size():
		assert_bool(Rect2(Vector2.ZERO, PANEL_SIZE).encloses(rects[i])).is_true()
		for j: int in range(i + 1, rects.size()):
			assert_bool(rects[i].intersects(rects[j])).override_failure_message("%d overlaps %d" % [i, j]).is_false()


func test_it_shows_the_clock_and_health_lines() -> void:
	_open_combat()
	assert_array(Array(_section.get_lines())).is_equal(["Combat 42 s of 300 s (14%)", "Health 100 / 100"])


func test_focus_lands_on_the_page_when_it_opens_on_it() -> void:
	_open_combat()
	_menu.close()
	_menu.open()
	var focused := get_viewport().gui_get_focus_owner()
	assert_object(focused).is_not_null()
	assert_bool(_section.is_ancestor_of(focused)).is_true()


# --- Blood ----------------------------------------------------------------------------------------------

## M14 §4C (G3): no Blood controls are left on the page.
func test_there_are_no_blood_controls() -> void:
	_open_combat()
	for id: StringName in [&"blood_0", &"blood_half", &"blood_full"]:
		assert_object(_section.get_button(id)).override_failure_message(String(id)).is_null()
	for line: String in _section.get_lines():
		assert_bool(line.begins_with("Blood")).override_failure_message(line).is_false()


# --- Health ---------------------------------------------------------------------------------------------

func test_drain_takes_health_off_but_never_below_one_and_restore_fills_it() -> void:
	_open_combat()
	_press(&"health_drain")
	assert_int(_player.health.current).is_equal(75)
	assert_str(_section.get_lines()[1]).is_equal("Health 75 / 100")
	for i: int in 5:
		_press(&"health_drain")
	assert_int(_player.health.current).is_equal(1)
	assert_bool(_player.health.is_dead()).is_false()
	assert_array(_health_events).is_equal([Vector2i(75, 100), Vector2i(50, 100), Vector2i(25, 100),
			Vector2i(1, 100)])
	_press(&"health_full")
	assert_int(_player.health.current).is_equal(100)
	assert_str(_status()).is_equal("Health restored")


func test_drain_works_while_the_player_is_invulnerable() -> void:
	_player.health.set_invulnerable(&"blocked", true)  # as while a menu holds his input (M8 plan D14)
	_open_combat()
	_press(&"health_drain")
	assert_int(_player.health.current).is_equal(75)


func test_invulnerability_toggles_under_the_debug_reason_only() -> void:
	_player.health.set_invulnerable(&"dash", true)
	_open_combat()
	assert_str(_section.get_button(&"invulnerable").text).is_equal("[-] Invulnerable")
	_press(&"invulnerable")
	assert_array(_player.health.invulnerable_reasons()).contains_exactly_in_any_order([&"dash", &"debug"])
	assert_str(_section.get_button(&"invulnerable").text).is_equal("[x] Invulnerable")
	_press(&"invulnerable")
	assert_array(_player.health.invulnerable_reasons()).is_equal([&"dash"])
	assert_str(_status()).is_equal("Invulnerable off")


func test_without_a_player_the_health_controls_are_disabled() -> void:
	_section.player = null
	_open_combat()
	assert_str(_section.get_lines()[1]).is_equal("Health: no player")
	for id: StringName in [&"health_full", &"health_drain", &"invulnerable"]:
		assert_bool(_section.get_button(id).disabled).is_true()
	_section.drain_health()  # pressing anyway changes nothing and doesn't fail
	_section.toggle_invulnerable()


# --- Feedback -------------------------------------------------------------------------------------------

func test_shake_and_overlay_toggle() -> void:
	_open_combat()
	assert_str(_section.get_button(&"shake").text).is_equal("[x] Screen shake")
	assert_str(_section.get_button(&"overlay").text).is_equal("[-] Hitbox overlay")
	_press(&"shake")
	assert_bool(_camera.shake_enabled).is_false()
	assert_str(_section.get_button(&"shake").text).is_equal("[-] Screen shake")
	_press(&"overlay")
	assert_bool(_overlay.shown).is_true()
	assert_str(_section.get_button(&"overlay").text).is_equal("[x] Hitbox overlay")
	assert_str(_status()).is_equal("Hitbox overlay on")
	_press(&"shake")
	_press(&"overlay")
	assert_bool(_camera.shake_enabled).is_true()
	assert_bool(_overlay.shown).is_false()


func test_with_the_real_classes_the_toggles_reach_the_camera_and_the_overlay() -> void:
	var camera: WorldCamera = auto_free(WorldCamera.new())
	var overlay: HitboxOverlay = auto_free(HitboxOverlay.new())
	overlay.debug_build_check = func() -> bool: return true
	add_child(camera)
	add_child(overlay)
	_section.camera = camera
	_section.overlay = overlay
	_open_combat()
	_press(&"shake")
	assert_bool(camera.shake_enabled).is_false()
	_press(&"overlay")
	assert_bool(overlay.shown).is_true()
