extends GdUnitTestSuite
## M14 §4G F1: the five new combat cues come from AudioActorCues on signals that already exist (gameplay makes no
## audio calls), each with its visual: the heavy impact for heavy, staggering and killing hits (a light hit and a hit on
## Adrian keep the ordinary one); an enemy's strike on ATTACK; a death's landing (never a drained body's); a dodged
## blow (BloodVeil.evaded); a torn-off feed (FeedingEmbrace.broken). Every id has content.

const World := preload("res://tests/m8/fixtures/enemy_test_world.gd")
const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const HOME := Vector2(200, 200)
const BODY := Vector2(0, -14)
const NEW_IDS: Array[StringName] = [AudioIds.HIT_HEAVY, AudioIds.ENEMY_FALL, AudioIds.ENEMY_STRIKE,
		AudioIds.FEED_BREAK, AudioIds.VEIL_EVADE]

var _world: World
var _cues: AudioActorCues
var _played: Array[StringName] = []


func before_test() -> void:
	_world = World.new()
	get_tree().root.add_child(_world)
	_played.clear()
	_cues = AudioActorCues.new()
	_cues.play = func(id: StringName, _position: Variant) -> void: _played.append(id)


func after_test() -> void:
	if is_instance_valid(_world):
		_world.free()


func _info(heavy: bool, outcome: StringName) -> DamageInfo:
	var info := DamageInfo.make(10, Vector2.RIGHT, 0.0, DamageInfo.MELEE, heavy)
	info.outcome = outcome
	return info


func test_the_heavy_impact_is_for_heavy_staggering_and_killing_hits_only() -> void:
	_cues.on_hit_landed(_info(false, DamageInfo.OUTCOME_FLINCH), null)
	_cues.on_hit_landed(_info(true, DamageInfo.OUTCOME_HURT), null)
	_cues.on_hit_landed(_info(false, DamageInfo.OUTCOME_STAGGER), null)
	_cues.on_hit_landed(_info(false, DamageInfo.OUTCOME_KILL), null)
	_cues.on_hit_landed(DamageInfo.make(15, Vector2.LEFT, 0.0, DamageInfo.ENEMY_MELEE), null)  # on Adrian
	assert_array(_played).is_equal([AudioIds.HIT, AudioIds.HIT_HEAVY, AudioIds.HIT_HEAVY, AudioIds.HIT_HEAVY,
			AudioIds.HIT])


func test_a_strike_and_a_deaths_landing_sound_and_a_drained_body_does_not() -> void:
	var player := _world.add_player(HOME + Vector2(16, 0))
	player.health.set_invulnerable(&"test", true)
	var striker := _world.add_brawler(HOME)
	_cues.attach(striker)
	await _world.frames_until(func() -> bool: return striker.get_state() == EnemyBrain.State.ATTACK, 90)
	assert_array(_played).contains([AudioIds.ENEMY_WINDUP, AudioIds.ENEMY_STRIKE])
	striker.free()
	player.targetable = false
	var dead := _world.add_brawler(HOME + Vector2(0, 80))
	var drained := _world.add_brawler(HOME + Vector2(80, 80))
	_cues.attach(dead)
	_cues.attach(drained)
	await _world.frames(2)
	_played.clear()
	dead.get_health().take_damage(DamageInfo.make(999, Vector2.RIGHT, 0.0, DamageInfo.MELEE))
	assert_bool(drained.get_feedable().begin(player)).is_true()
	assert_bool(drained.get_feedable().finish()).is_true()
	await _world.frames_until(func() -> bool:
			return not dead.get_visuals().is_falling() and not drained.get_visuals().is_falling(), 60)
	assert_int(_played.count(AudioIds.ENEMY_FALL)).override_failure_message("one thud, for the death: %s" % [_played]) \
			.is_equal(1)


func test_a_dodged_blow_and_a_torn_off_feed_have_their_cues() -> void:
	var adrian: Player = PLAYER_SCENE.instantiate()
	_world.add_child(adrian)
	for node: Node in [adrian.get_node(^"BloodVeil"), adrian.get_node(^"FeedingEmbrace")]:
		_cues.attach(node)
	(adrian.get_node(^"BloodVeil") as BloodVeil).evaded.emit(Vector2(10, 10))
	(adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace).broken.emit(Vector2(10, 10))
	assert_array(_played).is_equal([AudioIds.VEIL_EVADE, AudioIds.FEED_BREAK])


func test_every_new_id_is_registered_and_has_content() -> void:
	var content := load(AudioContent.PATH) as AudioContent
	for id: StringName in NEW_IDS:
		assert_bool(id in AudioIds.SFX_IDS).override_failure_message("%s not in SFX_IDS" % id).is_true()
		var sound: SoundData = content.find_sound(id)
		assert_object(sound).override_failure_message("no content for %s" % id).is_not_null()
		assert_bool(sound.streams.is_empty()).is_false()
