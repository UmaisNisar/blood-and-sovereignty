extends GdUnitTestSuite
## The hitbox overlay (TDD §11; M8 plan D15): debug builds only (a release build frees it), off by default,
## and when shown it draws active hitboxes (not inactive ones) and monitoring hurtboxes found under its scan
## root; the main scene has one, hidden.

const MAIN_SCENE := "res://core/main/main.tscn"


var _root: Node2D


func before_test() -> void:
	_root = Node2D.new()
	add_child(_root)


func after_test() -> void:
	_root.free()


func _overlay(debug: bool) -> HitboxOverlay:
	var overlay := HitboxOverlay.new()
	overlay.debug_build_check = func() -> bool: return debug
	_root.add_child(overlay)
	return overlay


func _area(area: Area2D, at: Vector2) -> Area2D:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 8)
	shape.shape = rect
	area.add_child(shape)
	area.position = at
	var holder := Node2D.new()
	var health := Health.new()
	health.name = "Health"
	holder.add_child(health)
	holder.add_child(area)
	_root.add_child(holder)
	return area


func test_it_is_off_by_default_and_draws_nothing() -> void:
	var overlay := _overlay(true)
	_area(Hitbox.new(), Vector2(10, 10))
	assert_bool(overlay.shown).is_false()
	assert_bool(overlay.is_processing()).is_false()
	assert_array(overlay.drawn_areas()).is_empty()
	assert_bool(overlay.is_in_group(HitboxOverlay.GROUP)).is_true()


func test_shown_it_draws_active_hitboxes_and_hurtboxes_but_not_inactive_hitboxes() -> void:
	var overlay := _overlay(true)
	var active := _area(Hitbox.new(), Vector2(10, 10)) as Hitbox
	var idle := _area(Hitbox.new(), Vector2(40, 10)) as Hitbox
	var hurtbox := _area(Hurtbox.new(), Vector2(70, 10)) as Hurtbox
	active.activate(Vector2.RIGHT)
	overlay.shown = true
	assert_bool(overlay.is_processing()).is_true()
	var drawn := overlay.drawn_areas()
	assert_bool(drawn.has(active)).is_true()
	assert_bool(drawn.has(hurtbox)).is_true()
	assert_bool(drawn.has(idle)).is_false()
	overlay.show_hurtboxes = false
	assert_array(overlay.drawn_areas()).is_equal([active])
	active.deactivate()
	assert_array(overlay.drawn_areas()).is_empty()
	await get_tree().process_frame  # draws without errors
	overlay.shown = false
	assert_bool(overlay.is_processing()).is_false()


func test_a_release_build_frees_it_so_it_can_never_be_shown() -> void:
	var overlay := _overlay(false)
	assert_bool(overlay.is_queued_for_deletion()).is_true()
	assert_bool(overlay.is_in_group(HitboxOverlay.GROUP)).is_false()
	await get_tree().process_frame
	assert_bool(is_instance_valid(overlay)).is_false()


func test_the_main_scene_has_one_hidden() -> void:
	var main := (load(MAIN_SCENE) as PackedScene).instantiate()
	var overlay := main.get_node(^"HitboxOverlay") as HitboxOverlay
	assert_object(overlay).is_not_null()
	assert_bool(overlay.shown).is_false()
	assert_object(main.get_node(^"CombatFeedback") as CombatFeedback).is_not_null()
	assert_object(main.get_node(^"CombatClock") as CombatClockCounter).is_not_null()
	main.free()
