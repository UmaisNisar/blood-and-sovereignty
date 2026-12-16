class_name HitFlash
extends RefCounted
## The hit flash (Art Bible §8.3; M8 plan D15): a hurt sprite turns one flat colour for a moment, then gets
## back exactly the material it had. Timed in real microseconds given by the caller, like HitStop.
##
## - It swaps the CanvasItem's `material` for a shared flash material (`hit_flash.gdshader`) and nothing
##   else: modulate, visibility and the texture are never touched.
## - A visual hit again mid-flash keeps flashing until the later end, and still gets back its **original**
##   material, never the flash one.
## - A visual freed mid-flash is simply forgotten. `restore_all()` (the owner leaving the tree) puts every
##   flashing visual back at once.

const SHADER: Shader = preload("res://systems/combat/fx/hit_flash.gdshader")

## Colour → its shared flash material.
var _materials: Dictionary[Color, ShaderMaterial] = {}
## Visual instance id → [WeakRef to the visual, the material it had before, end in microseconds].
var _flashes: Dictionary[int, Array] = {}


## Flashes `visual` in `colour` for `seconds` from `now_usec`. Nothing for a null or freed visual.
func start(visual: CanvasItem, colour: Color, seconds: float, now_usec: int) -> void:
	if visual == null or not is_instance_valid(visual) or seconds <= 0.0:
		return
	var id := visual.get_instance_id()
	var end_usec: int = now_usec + int(seconds * 1000000.0)
	if _flashes.has(id):
		var running: Array = _flashes[id]
		running[2] = maxi(int(running[2]), end_usec)
	else:
		_flashes[id] = [weakref(visual), visual.material, end_usec]
	visual.material = material_for(colour)


## Ends the flashes whose time is up (and forgets freed visuals).
func update(now_usec: int) -> void:
	for id: int in _flashes.keys():
		var entry: Array = _flashes[id]
		var visual := (entry[0] as WeakRef).get_ref() as CanvasItem
		if visual == null:
			_flashes.erase(id)
		elif now_usec >= int(entry[2]):
			visual.material = entry[1]
			_flashes.erase(id)


## Puts every flashing visual back now.
func restore_all() -> void:
	for id: int in _flashes:
		var entry: Array = _flashes[id]
		var visual := (entry[0] as WeakRef).get_ref() as CanvasItem
		if visual != null:
			visual.material = entry[1]
	_flashes.clear()


func is_flashing(visual: CanvasItem) -> bool:
	return visual != null and _flashes.has(visual.get_instance_id())


func flashing_count() -> int:
	return _flashes.size()


## The shared flash material for `colour`.
func material_for(colour: Color) -> ShaderMaterial:
	if not _materials.has(colour):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"flash_color", colour)
		_materials[colour] = made
	return _materials[colour]
