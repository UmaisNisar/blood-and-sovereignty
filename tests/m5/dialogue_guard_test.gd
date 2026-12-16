extends GdUnitTestSuite
## DialogueSession's run-time guard (TDD §8.4.4 criterion 1): a dialogue file that calls GameState
## directly, run through the real runner. The lint catches this statically; this proves that if such a
## file ever ships, the call is refused, reported, and the conversation goes on safely.

const FIXTURE := "res://tests/m5/fixtures/dialogue_guard.dialogue"
const REFUSED := "Dialogue may only call the StoryBridge"


## Collects every error Godot reports while it is attached.
class ErrorLog extends Logger:
	var messages: PackedStringArray = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		messages.append("%s %s" % [code, rationale])
		_mutex.unlock()

	func count_containing(text: String) -> int:
		_mutex.lock()
		var count := 0
		for message: String in messages:
			if text in message:
				count += 1
		_mutex.unlock()
		return count


var _log: ErrorLog


func before_test() -> void:
	GameState.reset()
	# Undo any guard an earlier test installed, so only DialogueSession.start() can install it here.
	DialogueManager.validate_member_access = func(_thing: Variant, _member: StringName, _kind: StringName) -> String:
		return ""
	DialogueManager.ignore_missing_state_values = false
	_log = ErrorLog.new()


func after_test() -> void:
	OS.remove_logger(_log)
	GameState.reset()


func test_a_direct_game_state_call_is_refused_reported_and_survived() -> void:
	GameState.set_flag(&"flag_demo_ferryman_called")  # Makes the fixture's condition true if it gets through.
	var session := DialogueSession.new()
	OS.add_logger(_log)
	var step := await session.start(load(FIXTURE), "start", &"char_demo_lamplighter")
	var after := await session.advance()
	OS.remove_logger(_log)

	assert_bool(GameState.has_flag(&"flag_demo_read_letter")) \
			.override_failure_message("the mutation reached GameState").is_false()
	assert_str(step.text).override_failure_message("the condition got through").is_equal("After the guard.")
	assert_int(_log.count_containing(REFUSED)) \
			.override_failure_message("refusals reported: %s" % [_log.messages]).is_equal(2)
	assert_bool(after.is_end).is_true()
	assert_bool(session.is_finished()).is_true()
