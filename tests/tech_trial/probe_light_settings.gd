extends SceneTree
## Disposable M2 probe: lists every project setting whose name mentions lights, shadows or 2D limits.
## Run: godot --headless --path . -s res://tests/tech_trial/probe_light_settings.gd


func _initialize() -> void:
	for prop: Dictionary in ProjectSettings.get_property_list():
		var key: String = prop["name"]
		var lower: String = key.to_lower()
		if lower.begins_with("rendering/") and ("light" in lower or "shadow" in lower or "2d" in lower or "canvas" in lower):
			print("SETTING ", key, " = ", ProjectSettings.get_setting(key))
	quit()
