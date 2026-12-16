class_name DebugLists
extends RefCounted
## Shared pieces of the debug menu's lists (M6 plan D8, M7 plan D9): a row button, a note, and the spawn
## points of every registered location.


## A list row button, as every column uses: left-aligned, cut with an ellipsis.
static func add_button(list: Container, text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.clip_text = true
	button.pressed.connect(on_pressed)
	list.add_child(button)
	return button


static func add_note(list: Container, text: String) -> void:
	var label := Label.new()
	label.text = text
	PixelUi.style_label(label, PixelUi.BONE_1)
	list.add_child(label)


## [location_id, spawn_id, label] for every spawn point of every location in `registry`, read by instancing
## each scene and freeing it. A location that can't be read gives [location_id, &"", "<id>: unreadable"].
static func read_jumps(registry: LocationRegistry) -> Array[Array]:
	var jumps: Array[Array] = []
	for location_id: StringName in registry.scenes:
		var path := registry.scene_path(location_id)
		var scene: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
		var node: Node = scene.instantiate() if scene != null else null
		var spawns: Node = node.get_node_or_null(^"SpawnPoints") if node is Location else null
		if spawns == null:
			jumps.append([location_id, &"", "%s: unreadable" % location_id])
		else:
			for spawn: Node in spawns.get_children():
				if spawn is SpawnPoint:
					jumps.append([location_id, StringName(spawn.name),
							"%s: %s" % [registry.display_name(location_id), spawn.name]])
		if node != null:
			node.free()
	return jumps
