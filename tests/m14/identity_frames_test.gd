extends GdUnitTestSuite
## M14 plan §4D (agent V): every slice NPC's frames carry a characterful idle and walk plus the one-shot
## `gesture_<row>` and `startle_<row>` that Npc plays (rows as ActorFrames: down, up, right; left mirrors right).

const NAMES: Array[String] = ["factor", "ida", "hanne", "bram", "lamplighter", "fishwife", "shift_dockhand_a",
		"shift_dockhand_b", "captive_seamstress", "captive_dockhand_a", "captive_dockhand_b", "captive_sailor",
		"captive_older_man"]
const ROWS: Array[StringName] = [ActorFrames.ROW_DOWN, ActorFrames.ROW_UP, ActorFrames.ROW_SIDE]
## base: [frames per row, loops]
const KINDS: Dictionary[String, Array] = {"idle": [4, true], "walk": [6, true], "gesture": [5, false],
		"startle": [3, false]}


func test_every_slice_npc_has_its_four_animations_in_every_row() -> void:
	for name: String in NAMES:
		var frames := load("res://actors/npcs/%s_frames.tres" % name) as SpriteFrames
		assert_object(frames).override_failure_message(name).is_not_null()
		for kind: String in KINDS:
			for row: StringName in ROWS:
				var anim := StringName("%s_%s" % [kind, row])
				var where := "%s %s" % [name, anim]
				assert_bool(frames.has_animation(anim)).override_failure_message(where).is_true()
				var count: int = frames.get_frame_count(anim)
				# The Factor's watch takes a sixth frame.
				assert_bool(count == KINDS[kind][0] or (name == "factor" and kind == "gesture" and count == 6)) \
						.override_failure_message("%s: %d frames" % [where, count]).is_true()
				assert_bool(frames.get_animation_loop(anim)).override_failure_message(where).is_equal(KINDS[kind][1])
				for i: int in count:
					assert_object(frames.get_frame_texture(anim, i).get_size()).override_failure_message(where) \
							.is_equal(Vector2(32, 32))


func test_actor_frames_resolves_the_one_shots_by_facing_and_holds_the_last_frame() -> void:
	var player := ActorFrames.new(load("res://actors/npcs/factor_frames.tres") as SpriteFrames)
	player.face(Vector2.LEFT)
	assert_str(String(player.resolve(&"gesture"))).is_equal("gesture_right")
	assert_bool(player.flip_for(player.resolve(&"gesture"))).is_true()
	player.face(Vector2.UP)
	var startle: StringName = player.resolve(&"startle")
	assert_str(String(startle)).is_equal("startle_up")
	player.play(startle)
	player.advance(5.0)
	assert_int(player.frame).is_equal(player.frames.get_frame_count(startle) - 1)
	assert_object(player.texture()).is_not_null()


func test_a_startle_reads_differently_from_the_idle() -> void:
	# The body tells it: the first startle frame's pixels differ from the idle's first frame in every row.
	for name: String in NAMES:
		var frames := load("res://actors/npcs/%s_frames.tres" % name) as SpriteFrames
		for row: StringName in ROWS:
			var idle: Image = frames.get_frame_texture(StringName("idle_%s" % row), 0).get_image()
			var startle: Image = frames.get_frame_texture(StringName("startle_%s" % row), 0).get_image()
			var gesture: Image = frames.get_frame_texture(StringName("gesture_%s" % row), 2).get_image()
			assert_bool(idle.get_data() == startle.get_data()).override_failure_message("%s %s startle" % [name, row]) \
					.is_false()
			assert_bool(idle.get_data() == gesture.get_data()).override_failure_message("%s %s gesture" % [name, row]) \
					.is_false()
