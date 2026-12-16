extends GdUnitTestSuite
## M14 §4C G8 (agent E): the awareness cues. A guard's alert plays on every change except going quiet and calming from
## the alarm (INVESTIGATING is appended to the enum, so the order is no longer a severity): "?" the whistle, setting off
## to investigate the low "hm?", "!" the bell; a guard setting off to a body plays his call instead, once. Both new ids
## have content.

const GUARD_SCENE: PackedScene = preload("res://actors/enemies/guard.tscn")
const A := GuardAlert.Alert

var _calls: Array[StringName] = []


func _cues(guard: Guard) -> AudioActorCues:
	_calls.clear()
	var cues := AudioActorCues.new()
	cues.play = func(id: StringName, _position: Variant) -> void: _calls.append(id)
	cues.attach(guard)
	return cues


func test_each_rise_and_each_new_look_plays_and_calming_is_quiet() -> void:
	var guard := auto_free(GUARD_SCENE.instantiate()) as Guard
	var _keep := _cues(guard)
	for state: GuardAlert.Alert in [A.SUSPICIOUS, A.INVESTIGATING, A.SUSPICIOUS, A.ALARMED, A.SUSPICIOUS, A.UNAWARE,
			A.INVESTIGATING, A.INVESTIGATING, A.UNAWARE]:
		guard.alert_changed.emit(state)
	assert_array(_calls).is_equal([AudioIds.GUARD_SUSPICIOUS, AudioIds.GUARD_INVESTIGATE, AudioIds.GUARD_SUSPICIOUS,
			AudioIds.GUARD_ALARMED, AudioIds.GUARD_INVESTIGATE])


func test_setting_off_to_a_body_plays_the_call_once() -> void:
	var guard := auto_free(GUARD_SCENE.instantiate()) as Guard
	var _keep := _cues(guard)
	guard.get_alert_rules().notice(GuardAlert.Cause.BODY, Vector2(10, 0))
	guard.alert_changed.emit(A.SUSPICIOUS)
	guard.alert_changed.emit(A.INVESTIGATING)
	guard.called_out.emit(Vector2(10, 0), 0)
	assert_array(_calls).is_equal([AudioIds.GUARD_SUSPICIOUS, AudioIds.GUARD_CALL])


func test_the_new_cues_have_content() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	for id: StringName in [AudioIds.GUARD_INVESTIGATE, AudioIds.GUARD_CALL]:
		assert_bool(id in AudioIds.SFX_IDS).is_true()
		var found := false
		for sound: SoundData in content.sounds:
			if sound.id == id:
				found = not sound.streams.is_empty()
		assert_bool(found).override_failure_message("%s has no stream" % id).is_true()
