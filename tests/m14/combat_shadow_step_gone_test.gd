extends GdUnitTestSuite
## Shadow Step is fully gone (M14 plan E1: Blood Veil replaced it and the dash): no input action, no node on the
## player, no class, and no mention in the game's code, scenes, resources, text or project settings. Its history
## stays in documents and plans (docs/, .claude/) and in script comments; tests may name it only to check it is
## gone.

const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")
const GONE_CLASSES: Array[StringName] = [&"ShadowStepAbility", &"ShadowStepRules", &"ShadowFlicker", &"PlayerDash",
		&"DashRules"]
const SCANNED: Array[String] = ["gd", "tscn", "tres", "gdshader", "dialogue", "cfg", "godot"]
const SKIPPED: Array[String] = ["res://.godot", "res://addons", "res://tests", "res://docs", "res://reports",
		"res://builds", "res://art_source"]
const MENTION := "(?i)shadow[ _]?step"


func test_no_action_and_no_node() -> void:
	assert_bool(InputMap.has_action(&"shadow_step")).is_false()
	assert_bool(ProjectSettings.has_setting("input/shadow_step")).is_false()
	var adrian: Player = PLAYER_SCENE.instantiate()
	assert_object(adrian.get_node_or_null(^"ShadowStep")).is_null()
	assert_object(adrian.get_node_or_null(^"Dash")).is_null()
	assert_object(adrian.get_node_or_null(^"BloodVeil")).is_not_null()
	assert_bool(adrian.get_node(^"BloodVeil") is BloodVeil).is_true()
	adrian.free()


func test_no_class_of_the_old_abilities_is_left() -> void:
	var names: Array[StringName] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		names.append(StringName(entry["class"]))
	for gone: StringName in GONE_CLASSES:
		assert_bool(names.has(gone)).override_failure_message("%s is still a class" % gone).is_false()


func test_no_game_file_mentions_it() -> void:
	var found: PackedStringArray = []
	_scan("res://", RegEx.create_from_string(MENTION), found)
	assert_array(Array(found)).override_failure_message("Shadow Step is still named in:\n" + "\n".join(found)) \
			.is_empty()


func _scan(dir_path: String, mention: RegEx, found: PackedStringArray) -> void:
	for skipped: String in SKIPPED:
		if dir_path.trim_suffix("/") == skipped:
			return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		if not sub.begins_with("."):
			_scan(dir_path.path_join(sub), mention, found)
	for file: String in dir.get_files():
		var path := dir_path.path_join(file)
		if file.get_extension() in SCANNED and mention.search(_without_comments(path)) != null:
			found.append(path)


## The file's text, minus whole-line comments in scripts and shaders (history notes).
func _without_comments(path: String) -> String:
	var text := FileAccess.get_file_as_string(path)
	if path.get_extension() not in ["gd", "gdshader"]:
		return text
	var kept: PackedStringArray = []
	for line: String in text.split("\n"):
		var stripped := line.strip_edges()
		if not stripped.begins_with("#") and not stripped.begins_with("//"):
			kept.append(line)
	return "\n".join(kept)
