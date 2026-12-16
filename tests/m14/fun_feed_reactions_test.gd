extends GdUnitTestSuite
## M14 §4G F1 (owner brief §4, Blood Feeding: "vulnerability and interruption", "victim reactions and contextual
## presentation"), with the real player scene and physics:
## - a blow that tears a feed off after the bite visibly snaps the stream (ImpactBurst BREAK at the neck, `broken`
##   once) and he gains nothing; a cancel nobody notices (a menu, a conversation) ends quietly; a blow before the bite
##   has nothing to snap;
## - a staggered fighter struggles in the grip (its gulp jolts alternate sides); a target taken unaware jolts one way;
## - the finished victim (a real enemy) lies drained, not dead (EnemyFallLook DRAIN; Enemy.DOWN_DRAINED).
## The feed's timing and gains are unchanged (ability3_feed_test pins them).

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")
const BRAWLER: PackedScene = preload("res://actors/enemies/brawler.tscn")

var _f: Fixtures


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()
	for child: Node in get_children():
		if child is FeedMotes or child is ImpactBurst or child is Enemy:
			child.free()


func _prey(at: Vector2) -> Feedable:
	var prey := _f.feedable(at)
	var figure := Sprite2D.new()
	figure.name = "Sprite"
	prey.get_parent().add_child(figure)
	return prey


func _breaks() -> Array[Node]:
	return get_children().filter(func(n: Node) -> bool:
			return n is ImpactBurst and (n as ImpactBurst).kind == ImpactBurst.Kind.BREAK)


static func _embrace(adrian: Player) -> FeedingEmbrace:
	return adrian.get_node(^"FeedingEmbrace") as FeedingEmbrace


func test_a_blow_after_the_bite_snaps_the_stream_once() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var prey := _prey(Vector2(112, 100))
	var snapped: Array[Vector2] = []
	_embrace(adrian).broken.connect(func(at: Vector2) -> void: snapped.append(at))
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return _embrace(adrian).is_flashing(), 20)  # the bite
	var hit := _f.enemy_hit(Rect2(90, 80, 12, 24), 10, Vector2.LEFT)
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.HURT, 10)
	assert_bool(prey.was_fed()).is_false()
	assert_array(snapped).is_equal([prey.global_position + FeedMotes.NECK])
	assert_int(_breaks().size()).override_failure_message("the stream visibly snaps").is_equal(1)
	hit.free()


func test_a_cancel_nobody_notices_or_a_blow_before_the_bite_snaps_nothing() -> void:
	var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
	var prey := _prey(Vector2(112, 100))
	var snapped: Array[Vector2] = []
	_embrace(adrian).broken.connect(func(at: Vector2) -> void: snapped.append(at))
	await _f.frames(2)
	await _f.tap(&"feed")
	await _f.until(func() -> bool: return _embrace(adrian).is_flashing(), 20)
	(adrian.get_node(^"Feeding") as FeedingAbility).cancel(false)  # what a menu or a conversation does
	await _f.frames(2)
	assert_bool(prey.was_fed()).is_false()
	assert_array(snapped).override_failure_message("an unnoticed cancel is quiet").is_empty()
	await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE and prey.can_feed(), 60)
	await _f.tap(&"feed")
	assert_bool(_embrace(adrian).is_embracing()).is_true()
	prey.cancel(true)  # noticed, but before the bite: nothing was drawn in yet
	await _f.frames(2)
	assert_array(snapped).is_empty()
	assert_array(_breaks()).is_empty()


func test_a_staggered_fighter_struggles_and_an_unaware_one_does_not_and_both_end_drained() -> void:
	for staggered: bool in [true, false]:
		var adrian := _f.player(Vector2(100, 100), Vector2i.RIGHT)
		var enemy := BRAWLER.instantiate() as Enemy
		enemy.position = Vector2(114, 100)
		enemy.aggro_range = 0.0  # stays unaware unless struck
		add_child(enemy)
		await _f.frames(2)
		if staggered:
			var blow := DamageInfo.make(40, Vector2.RIGHT, 0.0, DamageInfo.MELEE)
			enemy.get_hurtbox().health.take_damage(blow)
			enemy.get_hurtbox().hit_received.emit(blow)
			assert_int(enemy.get_state()).is_equal(EnemyBrain.State.STAGGERED)
		await _f.until(func() -> bool: return enemy.get_feedable().available, 10)
		await _f.tap(&"feed")
		var embrace := _embrace(adrian)
		assert_bool(embrace.is_struggling()).override_failure_message("staggered %s" % staggered).is_equal(staggered)
		var sides: Dictionary[float, bool] = {}
		var figure := enemy.get_sprite()
		while enemy.get_feedable().is_being_fed():
			if figure.position.x != 0.0:
				sides[signf(figure.position.x)] = true
			await _f.frames(1)
		assert_int(sides.size()).override_failure_message("staggered %s: jolts to %s" % [staggered, sides.keys()]) \
				.is_equal(2 if staggered else 1)
		assert_str(String(enemy.get_down_kind())).is_equal(String(Enemy.DOWN_DRAINED))
		assert_bool(enemy.get_visuals().is_drained_look()).is_true()
		await _f.until(func() -> bool: return adrian.get_state() == Player.State.IDLE, 60)
		adrian.free()
		enemy.free()
		_f.release_all()
