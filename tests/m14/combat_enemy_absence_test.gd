extends GdUnitTestSuite
## Enemies stay down (M14, anti-farming; agent B2's balance pass): an enemy whose `absent_when_flag` GameState holds
## is freed as its location loads, before it is ever in the `enemies` or feedable groups; without the flag it is
## there as before; a flag set mid-scene changes nothing. And `feed_health_gain` reaches its Feedable (-1 keeps the
## default); §4C G3 removed `feed_blood_gain` with Adrian's Blood.

const BRAWLER: PackedScene = preload("res://actors/enemies/brawler.tscn")
const GUARD: PackedScene = preload("res://actors/enemies/guard.tscn")
const FLAG := &"flag_slice_keeper_west_down"

var _made: Array[Node] = []


func before_test() -> void:
	GameState.reset()


func after_test() -> void:
	for node: Node in _made:
		if is_instance_valid(node):
			node.free()
	_made.clear()
	GameState.reset()


## A packed "location" holding one enemy of `scene` with `settings`, as a location scene stores it.
func _location(scene: PackedScene, settings: Dictionary) -> PackedScene:
	var root := Node2D.new()
	var enemy := scene.instantiate() as Enemy
	enemy.name = "Keeper"
	for key: String in settings:
		enemy.set(key, settings[key])
	root.add_child(enemy)
	enemy.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed


## Loads `packed` into the tree; the enemy in it right after, or null.
func _load(packed: PackedScene) -> Enemy:
	var root := packed.instantiate()
	_made.append(root)
	get_tree().root.add_child(root)
	return root.get_node_or_null(^"Keeper") as Enemy


func _feedables() -> Array[Node]:
	return get_tree().get_nodes_in_group(Feedable.GROUP)


func test_the_keeper_is_there_without_its_flag_and_gone_on_a_reload_with_it() -> void:
	for scene: PackedScene in [BRAWLER, GUARD]:
		var location := _location(scene, {"absent_when_flag": FLAG})
		var present := _load(location)
		assert_bool(present.is_absent()).is_false()
		assert_bool(present.is_in_group(Enemy.GROUP)).is_true()
		await get_tree().physics_frame
		assert_bool(is_instance_valid(present)).is_true()
		# Set mid-scene: nothing changes for the enemy already there.
		GameState.set_flag(FLAG)
		await get_tree().physics_frame
		assert_bool(is_instance_valid(present) and present.is_in_group(Enemy.GROUP)).is_true()
		# Reloaded with the flag held: freed before it can be seen, fought or fed on.
		var reloaded := _load(location)
		assert_bool(reloaded.is_absent()).is_true()
		assert_bool(reloaded.is_in_group(Enemy.GROUP)).is_false()
		assert_bool(_feedables().has(reloaded.get_feedable())).override_failure_message("still feedable").is_false()
		assert_bool(reloaded.get_feedable().can_feed()).is_false()
		await get_tree().process_frame
		await get_tree().physics_frame
		assert_bool(is_instance_valid(reloaded)).override_failure_message("not freed").is_false()
		GameState.clear_flag(FLAG)


func test_an_enemy_with_no_flag_is_always_there() -> void:
	GameState.set_flag(FLAG)
	var enemy := _load(_location(BRAWLER, {}))
	await get_tree().physics_frame
	assert_bool(is_instance_valid(enemy) and not enemy.is_absent()).is_true()


func test_the_feeding_amount_passes_to_the_feedable_and_minus_one_keeps_the_default() -> void:
	var defaults := Feedable.new()
	var tuned := _load(_location(BRAWLER, {"feed_health_gain": 10}))
	assert_int(tuned.get_feedable().health_gain).is_equal(10)
	var plain := _load(_location(BRAWLER, {"feed_health_gain": -1}))
	assert_int(plain.get_feedable().health_gain).is_equal(defaults.health_gain)
	assert_bool(&"feed_blood_gain" in plain).override_failure_message("G3: feed_blood_gain is gone").is_false()
	defaults.free()
