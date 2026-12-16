extends GdUnitTestSuite
## Enhanced Senses, M14 (plan E12, E13; agent B3): nearby enemies are outlined only while Senses is on and only
## within `enemy_radius` of Adrian, in their stance's colour, fading over the last band; a defeated enemy (out
## of the group) isn't; the ability bar's status and refusal; the Blood drain unchanged (1 per second).

const BRAWLER := "res://actors/enemies/brawler.tscn"

var _senses: EnhancedSenses
var _world: Node2D
var _player: Node2D
var _refused: Array[StringName] = []


func before_test() -> void:
	_refused.clear()
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)
	_senses.use_refused.connect(func(reason: StringName) -> void: _refused.append(reason))
	_world = Node2D.new()
	get_tree().root.add_child(_world)
	_player = Node2D.new()
	_player.add_to_group(&"player")
	_world.add_child(_player)


func after_test() -> void:
	_world.free()
	_senses.free()


## A fake enemy: in the group, a Sprite child, a fixed stance.
func _enemy(at: Vector2, stance: EnemyStance.Stance = EnemyStance.Stance.CALM) -> Node2D:
	var enemy := _FakeEnemy.new()
	enemy.stance = stance
	enemy.add_to_group(&"enemies")
	enemy.position = at
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	sprite.texture = ImageTexture.create_from_image(image)
	enemy.add_child(sprite)
	_world.add_child(enemy)
	return enemy


func _on(strength: float = 1.0) -> void:
	_senses.set_active(strength > 0.0, true)
	_senses._process(0.0)


func _revealed(enemy: Node) -> bool:
	var found: Dictionary[Node, SensesSilhouette] = _senses.get_figures().enemy_silhouettes()
	return found.has(enemy) and found[enemy].is_shown()


func test_enemies_are_outlined_only_within_the_radius_and_only_while_on() -> void:
	var near := _enemy(Vector2(100, 0))
	var far := _enemy(Vector2(0, 129))
	_senses._process(0.0)
	assert_bool(_revealed(near)).override_failure_message("never while off").is_false()
	_on()
	assert_bool(_revealed(near)).is_true()
	assert_bool(_revealed(far)).override_failure_message("beyond the radius").is_false()
	far.position = Vector2(0, 120)
	_senses._process(0.0)
	assert_bool(_revealed(far)).is_true()
	near.position = Vector2(300, 0)
	_senses._process(0.0)
	assert_bool(_revealed(near)).override_failure_message("walked out of reach").is_false()
	_senses.set_active(false, true)
	_senses._process(0.0)
	assert_bool(_revealed(far)).override_failure_message("turned off").is_false()
	assert_int(_senses.get_figures().enemy_silhouettes().size()).is_equal(0)


func test_the_outline_is_drawn_above_the_world_through_walls() -> void:
	var enemy := _enemy(Vector2(40, 0))
	_on()
	var silhouette: SensesSilhouette = _senses.get_figures().enemy_silhouettes()[enemy]
	assert_object(silhouette.mirror.get_parent()).is_same(_senses.get_rim_layer())
	assert_vector(silhouette.mirror.global_position).is_equal(Vector2(40, 0))


func test_the_outline_takes_the_stance_colour() -> void:
	var enemy := _enemy(Vector2(50, 0))
	_on()
	var silhouette: SensesSilhouette = _senses.get_figures().enemy_silhouettes()[enemy]
	assert_object(silhouette.colour).is_equal(EnemyStance.COLOURS[EnemyStance.Stance.CALM])
	enemy.set(&"stance", EnemyStance.Stance.ALERT)
	_senses._process(0.0)
	assert_object(silhouette.colour).is_equal(EnemyStance.COLOURS[EnemyStance.Stance.ALERT])


func test_a_real_brawler_is_outlined_in_its_stance() -> void:
	var brawler := (load(BRAWLER) as PackedScene).instantiate() as Enemy
	brawler.position = Vector2(110, 0)  # outside its aggro range (96): calm
	_world.add_child(brawler)
	await get_tree().physics_frame
	_on()
	assert_bool(_revealed(brawler)).is_true()
	assert_object(_senses.get_figures().enemy_silhouettes()[brawler].colour).is_equal(
			EnemyStance.COLOURS[brawler.get_stance()])


func test_a_defeated_enemy_is_not_outlined() -> void:
	var enemy := _enemy(Vector2(30, 0))
	_on()
	assert_bool(_revealed(enemy)).is_true()
	enemy.remove_from_group(&"enemies")  # what a defeat does
	_senses._process(0.0)
	assert_bool(_senses.get_figures().enemy_silhouettes().has(enemy)).is_false()


func test_the_outline_fades_over_the_last_band() -> void:
	assert_float(SensesFigures.reach(10.0, 128.0, 16.0)).is_equal(1.0)
	assert_float(SensesFigures.reach(120.0, 128.0, 16.0)).is_equal_approx(0.5, 0.001)
	assert_float(SensesFigures.reach(128.5, 128.0, 16.0)).is_equal(0.0)
	assert_float(SensesFigures.reach(128.0, 128.0, 0.0)).is_equal(1.0)


func test_no_player_means_no_outlines() -> void:
	_player.free()
	var enemy := _enemy(Vector2(10, 0))
	_on()
	assert_bool(_revealed(enemy)).is_false()


# --- AbilityStatus; free since M14 F2 (no cost, no drain) ------------------------------------------------------------------------

func test_the_status_follows_the_contract() -> void:
	assert_bool(_senses.is_in_group(AbilityStatus.GROUP)).is_true()
	assert_int(_senses.hud_order).is_equal(1)
	var status := _senses.get_status()
	assert_str(String(status.id)).is_equal("enhanced_senses")
	assert_str(String(status.action)).is_equal(String(EnhancedSenses.ACTION))
	assert_bool(status.active).is_false()
	assert_bool(status.is_available()).is_true()
	assert_bool(RegEx.create_from_string("[0-9]").search(status.summary) == null).is_true()
	_senses.set_active(true)
	assert_bool(_senses.get_status().active).is_true()


func test_it_turns_on_and_nothing_is_refused() -> void:
	assert_bool(_senses.get_status().is_available()).is_true()
	assert_bool(_senses.toggle()).is_true()
	assert_bool(_senses.is_active()).is_true()
	assert_array(_refused).is_empty()


func test_a_press_meant_for_a_conversation_says_nothing() -> void:
	EventBus.dialogue_started.emit(&"test")
	assert_str(String(_senses.get_status().unavailable_reason)).is_equal(String(AbilityStatus.REASON_BUSY))
	assert_bool(_senses.toggle()).is_false()
	assert_array(_refused).is_empty()
	EventBus.dialogue_ended.emit(&"test")


func test_there_is_no_limit_it_is_still_on_after_a_minute() -> void:
	_senses.set_active(true)
	for _i: int in 3600:
		_senses._process(1.0 / 60.0)
	assert_bool(_senses.is_active()).is_true()
	assert_float(_senses.get_strength()).is_equal(1.0)


class _FakeEnemy:
	extends Node2D
	var stance: EnemyStance.Stance = EnemyStance.Stance.CALM

	func get_stance() -> EnemyStance.Stance:
		return stance
