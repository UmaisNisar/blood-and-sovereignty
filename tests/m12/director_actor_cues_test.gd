extends GdUnitTestSuite
## The AudioDirector's actor cues (AudioActorCues, M12 plan G1) on the real player, brawler and guard scenes and
## the real world components, with a recording Audio (tests/m12/fixtures/director_fake_audio.gd). The actors
## sit under a disabled node, so they don't think or move; their own signals are sent as the game sends them
## (a hit through Health.take_damage, the rest by emitting the signal the gameplay script emits). Each node is
## connected once, however often it re-enters the tree.

const FakeAudio := preload("res://tests/m12/fixtures/director_fake_audio.gd")
const FakeWorld := preload("res://tests/m12/fixtures/director_fake_world.gd")
const PLAYER_SCENE := preload("res://actors/player/player.tscn")
const BRAWLER_SCENE := preload("res://actors/enemies/brawler.tscn")
const GUARD_SCENE := preload("res://actors/enemies/guard.tscn")

var _audio: FakeAudio
var _router: FakeWorld
var _director: AudioDirector
var _world: Node2D
var _player: Player


func before_test() -> void:
	_audio = auto_free(FakeAudio.new()) as FakeAudio
	_router = auto_free(FakeWorld.new()) as FakeWorld
	_director = AudioDirector.new()
	_director.audio = _audio
	_director.router = _router
	_director.night_cycle = auto_free(FakeWorld.new()) as FakeWorld
	_director.game_state = auto_free(FakeWorld.new()) as FakeWorld
	_director.headquarters = auto_free(FakeWorld.new()) as FakeWorld
	_director.loading_check = func() -> bool: return false
	add_child(auto_free(_director) as AudioDirector)
	_director.set_process(false)
	_director.set_physics_process(false)
	_world = auto_free(Node2D.new()) as Node2D
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_world)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector2(40, 40)
	_world.add_child(_player)
	_audio.clear()


func after_test() -> void:
	# A death leaves NightCycle holding the clock until a respawn.
	EventBus.player_respawned.emit()


func _add(scene: PackedScene, at: Vector2) -> Node2D:
	var node := scene.instantiate() as Node2D
	node.position = at
	_world.add_child(node)
	return node


static func _hit(amount: int, at: Vector2, kind: StringName = DamageInfo.MELEE) -> DamageInfo:
	var info := DamageInfo.make(amount, Vector2.RIGHT, 0.0, kind)
	info.position = at
	return info


# --- Adrian ------------------------------------------------------------------------------------------------

func test_light_swings_and_the_heavy_third_with_an_effort() -> void:
	var melee := _player.get_node(^"Melee") as PlayerMelee
	melee.swing_started.emit(1, Vector2.RIGHT)
	melee.swing_started.emit(2, Vector2.RIGHT)
	melee.swing_started.emit(MeleeCombo.STEPS, Vector2.RIGHT)
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.SWING_LIGHT, Vector2(40, 40)],
			["sfx", AudioIds.SWING_LIGHT, Vector2(40, 40)], ["sfx", AudioIds.SWING_HEAVY, Vector2(40, 40)],
			["sfx", AudioIds.VOX_EFFORT, Vector2(40, 40)]])


func test_adrian_hurt_with_a_vocalisation_and_the_killing_hit_plays_only_the_death() -> void:
	var health := _player.get_health()
	health.take_damage(_hit(10, Vector2(41, 30)))
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.PLAYER_HURT, Vector2(41, 30)],
			["sfx", AudioIds.VOX_HURT, Vector2(41, 30)]])
	_audio.clear()
	health.take_damage(_hit(health.current, Vector2(41, 30)))  # Player sends EventBus.player_died
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.PLAYER_DEATH, Vector2(40, 40)]])


## (M14 §4C, G2: the Blood Bolt and its cast and impact cues are gone; the Veil and the melee hits stay.)
func test_blood_veil_and_a_melee_hit() -> void:
	(_player.get_node(^"BloodVeil") as BloodVeil).veiled.emit(Vector2(40, 40), Vector2(80, 40))  # M14 E1
	EventBus.hit_landed.emit(_hit(10, Vector2(55, 37)), null)
	EventBus.hit_landed.emit(_hit(15, Vector2(42, 37), DamageInfo.ENEMY_MELEE), null)
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.BLOOD_VEIL, Vector2(80, 40)],
			["sfx", AudioIds.HIT, Vector2(55, 37)], ["sfx", AudioIds.HIT, Vector2(42, 37)]])


# --- Enemies -----------------------------------------------------------------------------------------------

func test_an_enemy_winds_up_is_hurt_and_dies_where_it_stands() -> void:
	var brawler := _add(BRAWLER_SCENE, Vector2(120, 60)) as Enemy
	brawler.state_changed.emit(EnemyBrain.State.CHASE)
	assert_array(_audio.calls).is_empty()
	brawler.state_changed.emit(EnemyBrain.State.WIND_UP)
	# The cue belongs to the wind-up itself (the visible telegraph), not to the strike (M12 mutation W1).
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.ENEMY_WINDUP, Vector2(120, 60)]])
	brawler.state_changed.emit(EnemyBrain.State.ATTACK)
	# M14 §4G F1: the strike has its own cue (with the telegraph's slash); still never a second wind-up cue (W1).
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.ENEMY_WINDUP, Vector2(120, 60)],
			["sfx", AudioIds.ENEMY_STRIKE, Vector2(120, 60)]])
	_audio.clear()
	var health := brawler.get_health()
	health.take_damage(_hit(10, Vector2(120, 50)))
	health.take_damage(_hit(health.current, Vector2(120, 50)))
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.ENEMY_HURT, Vector2(120, 50)],
			["sfx", AudioIds.ENEMY_DEATH, Vector2(120, 50)]])


func test_feeding_plays_as_it_begins_and_a_fed_enemy_makes_no_death_cry() -> void:
	var brawler := _add(BRAWLER_SCENE, Vector2(120, 60)) as Enemy
	var feedable := brawler.get_feedable()
	feedable.available = true
	assert_bool(feedable.begin(_player)).is_true()
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.FEED, Vector2(120, 60)]])
	assert_bool(feedable.finish()).is_true()  # the brawler is defeated by the feeding
	assert_bool(brawler.is_defeated()).is_true()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.FEED])


func test_a_guard_cues_suspicion_and_alarm_only_as_they_rise() -> void:
	var guard := _add(GUARD_SCENE, Vector2(200, 80)) as Guard
	guard.alert_changed.emit(GuardAlert.Alert.SUSPICIOUS)
	guard.alert_changed.emit(GuardAlert.Alert.ALARMED)
	guard.alert_changed.emit(GuardAlert.Alert.SUSPICIOUS)  # calming down after going home
	guard.alert_changed.emit(GuardAlert.Alert.UNAWARE)
	guard.alert_changed.emit(GuardAlert.Alert.SUSPICIOUS)
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.GUARD_SUSPICIOUS, Vector2(200, 80)],
			["sfx", AudioIds.GUARD_ALARMED, Vector2(200, 80)], ["sfx", AudioIds.GUARD_SUSPICIOUS, Vector2(200, 80)]])
	_audio.clear()
	guard.state_changed.emit(EnemyBrain.State.WIND_UP)  # a guard winds up like a brawler
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.ENEMY_WINDUP])


# --- The world ---------------------------------------------------------------------------------------------

func test_interacting_clicks_except_doors_inspectables_and_save_points() -> void:
	var thing := Interactable.new()
	thing.position = Vector2(10, 12)
	_world.add_child(thing)
	var page := Inspectable.new()
	_world.add_child(page)
	var save := SavePoint.new()
	_world.add_child(save)
	thing.interacted.emit(_player)
	page.interacted.emit(_player)
	save.interacted.emit(_player)
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.INTERACT, Vector2(10, 12)]])


func test_an_inspect_notice_after_a_click_in_the_same_frame_adds_no_second_cue() -> void:
	var slot := Interactable.new()
	_world.add_child(slot)
	slot.interacted.emit(_player)
	EventBus.inspect_requested.emit(PackedStringArray(["Building here has to wait for dusk."]))
	EventBus.inspect_closed.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.INTERACT])
	await get_tree().process_frame
	EventBus.inspect_requested.emit(PackedStringArray(["A page."]))
	EventBus.inspect_closed.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.INTERACT, AudioIds.INSPECT])


func test_a_door_sounds_when_its_transition_starts_and_no_other_transition_does() -> void:
	var door := Door.new()
	_world.add_child(door)
	_router.transition_started.emit()  # a respawn, a load, the forced retreat, an edge exit
	assert_array(_audio.calls).is_empty()
	door.interacted.emit(_player)
	assert_array(_audio.calls).is_empty()
	_router.transition_started.emit()
	assert_array(_audio.calls).is_equal([["sfx", AudioIds.DOOR, null]])
	door.interacted.emit(_player)  # used, but the router refused the trip
	await get_tree().process_frame
	_router.transition_started.emit()
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.DOOR])


func test_each_node_is_connected_once_across_re_entering_the_tree() -> void:
	var brawler := _add(BRAWLER_SCENE, Vector2(120, 60)) as Enemy
	assert_bool(_director.actor_cues.is_attached(brawler)).is_true()
	assert_bool(_director.actor_cues.is_attached(_player.get_health())).is_true()
	for _i: int in 3:
		_world.remove_child(_player)
		_world.add_child(_player)  # a location change re-parents Adrian
		_world.remove_child(brawler)
		_world.add_child(brawler)
	(_player.get_node(^"Melee") as PlayerMelee).swing_started.emit(1, Vector2.RIGHT)
	brawler.state_changed.emit(EnemyBrain.State.WIND_UP)
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.SWING_LIGHT, AudioIds.ENEMY_WINDUP])


func test_actors_already_in_the_tree_are_connected_when_the_director_arrives() -> void:
	var brawler := _add(BRAWLER_SCENE, Vector2(120, 60)) as Enemy
	remove_child(_director)  # out of the tree, the first director is silent
	var late := AudioDirector.new()
	late.audio = _audio
	late.router = _router
	add_child(auto_free(late) as AudioDirector)
	late.set_process(false)
	late.set_physics_process(false)
	assert_bool(late.actor_cues.is_attached(brawler)).is_true()
	brawler.state_changed.emit(EnemyBrain.State.WIND_UP)
	assert_array(_audio.sfx_ids()).is_equal([AudioIds.ENEMY_WINDUP])
	remove_child(late)
	add_child(_director)
