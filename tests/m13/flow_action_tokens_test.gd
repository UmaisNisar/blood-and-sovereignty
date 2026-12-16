extends GdUnitTestSuite
## Action tokens in inspect lines (M13 plan H10, D9; agent E): `{action}` (an input action's name in braces) shows
## the key or button for the last-used device, through InputGlyphs.fill_action_tokens; a token naming no action
## stays as written. The inspect notice fills its page with it and refills it when the device changes. Uses the
## M6 menu bindings (E / A for interact) plus a test binding for feed, and puts the real map back.

const Keys := preload("res://tests/m6/fixtures/ui_menu_input.gd")
const NOTICE_SCENE := "res://ui/notice/inspect_notice.tscn"

var _keys := Keys.new()
var _saved_feed: Array[InputEvent] = []
var _notice: InspectNotice = null


func before() -> void:
	_keys.install()
	_saved_feed.assign(InputMap.action_get_events(&"feed"))
	InputMap.action_erase_events(&"feed")
	InputMap.action_add_event(&"feed", Keys.key(KEY_F))
	InputMap.action_add_event(&"feed", Keys.button(JOY_BUTTON_X))


func after() -> void:
	InputMap.action_erase_events(&"feed")
	for event: InputEvent in _saved_feed:
		InputMap.action_add_event(&"feed", event)
	_keys.restore()


func after_test() -> void:
	if is_instance_valid(_notice):
		if _notice.is_open():
			while _notice.is_open():
				_notice.advance()
		_notice.free()
	_notice = null


func test_tokens_become_the_binding_for_the_device() -> void:
	var line := "Press {feed} to feed, {interact} to read."
	assert_str(InputGlyphs.fill_action_tokens(line, InputGlyphs.Device.KEYBOARD)) \
			.is_equal("Press [F] to feed, [E] to read.")
	assert_str(InputGlyphs.fill_action_tokens(line, InputGlyphs.Device.JOYPAD)) \
			.is_equal("Press (X) to feed, (A) to read.")


func test_unknown_tokens_and_plain_braces_stay_as_written() -> void:
	assert_str(InputGlyphs.fill_action_tokens("{no_such_action} and {feed}", InputGlyphs.Device.KEYBOARD)) \
			.is_equal("{no_such_action} and [F]")
	assert_str(InputGlyphs.fill_action_tokens("{Feed} {} { feed }", InputGlyphs.Device.KEYBOARD)) \
			.is_equal("{Feed} {} { feed }")
	assert_str(InputGlyphs.fill_action_tokens("No tokens.", InputGlyphs.Device.KEYBOARD)).is_equal("No tokens.")


func test_the_inspect_notice_fills_tokens_and_follows_the_device() -> void:
	_notice = (load(NOTICE_SCENE) as PackedScene).instantiate() as InspectNotice
	add_child(_notice)
	_notice.open(PackedStringArray(["Press {feed} when close."]))
	assert_str(_notice.get_text()).is_equal("Press [F] when close.")
	await _keys.send_later(Keys.button(JOY_BUTTON_Y, true))
	assert_str(_notice.get_text()).is_equal("Press (X) when close.")
