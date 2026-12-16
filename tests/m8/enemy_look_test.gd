extends GdUnitTestSuite
## The enemies' greybox figures (M8 plan D15; EnemyLook): 32×32 frames drawn at run time in master-palette
## colours only, feet on the bottom row, every pose a different silhouette (the wind-up is readable by shape,
## Art Bible §7, §9), and the brawler's and guard's colours unlike the greybox NPCs'.

const PALETTE := "res://art_source/palette/gravenholm.gpl"
const BRAWLER_SCENE := "res://actors/enemies/brawler.tscn"
const GUARD_SCENE := "res://actors/enemies/guard.tscn"
## The greybox NPCs' colours (actors/npcs/npc.gd defaults, and the Ferryman's Night 6 body).
const NPC_COLOURS: Array[String] = ["3f424c", "858a94", "5a7096"]


static func _palette() -> Dictionary:
	var colours: Dictionary = {}
	var file := FileAccess.open(PALETTE, FileAccess.READ)
	while not file.eof_reached():
		var line := file.get_line()
		var hash_at := line.find("#")
		if hash_at > 0 and line.length() >= hash_at + 7:
			colours[line.substr(hash_at + 1, 6).to_lower()] = true
	return colours


static func _silhouette(img: Image) -> PackedByteArray:
	var bits := PackedByteArray()
	for y: int in img.get_height():
		for x: int in img.get_width():
			bits.append(1 if img.get_pixel(x, y).a > 0.0 else 0)
	return bits


func _images(scene_path: String) -> Dictionary:
	var enemy := (load(scene_path) as PackedScene).instantiate() as Enemy
	var images: Dictionary = {}
	for pose: StringName in EnemyLook.POSES:
		images[pose] = EnemyLook.image(pose, enemy.head_colour, enemy.body_colour, enemy.hand_colour)
	enemy.free()
	return images


func test_every_pose_is_a_32px_frame_in_palette_colours_with_feet_on_the_bottom_row() -> void:
	var palette := _palette()
	assert_int(palette.size()).is_equal(51)
	for scene_path: String in [BRAWLER_SCENE, GUARD_SCENE]:
		var images := _images(scene_path)
		for pose: StringName in EnemyLook.POSES:
			var img: Image = images[pose]
			assert_object(img.get_size()).is_equal(Vector2i(32, 32))
			var used := img.get_used_rect()
			assert_int(used.end.y).override_failure_message("%s %s feet" % [scene_path, pose]).is_equal(32)
			for y: int in 32:
				for x: int in 32:
					var pixel := img.get_pixel(x, y)
					if pixel.a == 0.0:
						continue
					assert_float(pixel.a).is_equal(1.0)
					assert_bool(palette.has(pixel.to_html(false))).override_failure_message("%s %s (%d,%d) %s" % [
							scene_path, pose, x, y, pixel.to_html(false)]).is_true()


func test_each_pose_has_its_own_silhouette() -> void:
	var images := _images(BRAWLER_SCENE)
	var seen: Dictionary = {}
	for pose: StringName in EnemyLook.POSES:
		var bits := _silhouette(images[pose]).hex_encode()
		assert_bool(seen.has(bits)).override_failure_message("%s repeats %s" % [pose, seen.get(bits, "")]).is_false()
		seen[bits] = pose
	var idle: Rect2i = (images[EnemyLook.IDLE] as Image).get_used_rect()
	assert_int(idle.size.x).is_equal(12)
	assert_int(idle.size.y).is_equal(32)
	var lying: Rect2i = (images[EnemyLook.DEFEATED] as Image).get_used_rect()
	assert_bool(lying.size.x > lying.size.y).override_failure_message("lying is wider than tall").is_true()
	var wind_up: Rect2i = (images[EnemyLook.WIND_UP] as Image).get_used_rect()
	assert_int(wind_up.end.x).override_failure_message("the raised arm reaches past the body").is_greater(idle.end.x)


func test_enemy_colours_differ_from_the_npcs_and_from_each_other() -> void:
	var brawler := (load(BRAWLER_SCENE) as PackedScene).instantiate() as Enemy
	var guard := (load(GUARD_SCENE) as PackedScene).instantiate() as Enemy
	for enemy: Enemy in [brawler, guard]:
		for colour: Color in [enemy.head_colour, enemy.body_colour]:
			assert_bool(colour.to_html(false) in NPC_COLOURS).override_failure_message(colour.to_html()).is_false()
	assert_bool(brawler.body_colour == guard.body_colour).is_false()
	brawler.free()
	guard.free()


func test_textures_are_made_once_per_colour_set() -> void:
	var a := EnemyLook.textures(Color("#A06A4A"), Color("#6B4636"), Color("#A06A4A"))
	var b := EnemyLook.textures(Color("#A06A4A"), Color("#6B4636"), Color("#A06A4A"))
	assert_object(a[EnemyLook.IDLE]).is_same(b[EnemyLook.IDLE])
	assert_int(a.size()).is_equal(EnemyLook.POSES.size())
