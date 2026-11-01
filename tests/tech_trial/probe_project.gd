extends SceneTree
## Disposable M2 probe: prints the project settings Godot actually loaded, then quits.
## Run: godot --headless --path . -s res://tests/tech_trial/probe_project.gd

const KEYS: Array[String] = [
	"application/config/name",
	"application/config/features",
	"application/config/version",
	"application/run/main_scene",
	"display/window/size/viewport_width",
	"display/window/size/viewport_height",
	"display/window/size/window_width_override",
	"display/window/size/window_height_override",
	"display/window/stretch/mode",
	"display/window/stretch/scale_mode",
	"rendering/textures/canvas_textures/default_texture_filter",
	"debug/gdscript/warnings/untyped_declaration",
	"rendering/renderer/rendering_method",
	"rendering/renderer/rendering_method.mobile",
	"rendering/rendering_device/driver.windows",
	"rendering/gl_compatibility/driver.windows",
	"layer_names/2d_physics/layer_1",
	"layer_names/2d_physics/layer_5",
	"layer_names/2d_physics/layer_9",
]


func _initialize() -> void:
	print("ENGINE ", Engine.get_version_info().string)
	for key: String in KEYS:
		print("SETTING ", key, " = ", ProjectSettings.get_setting(key, "<unset>"))
	quit()
