class_name FlickerLight
extends PointLight2D
## A gas lamp or candle: the energy wavers by a few percent; size, colour and position never change
## (Art Bible §8.1, §11.2: flicker on energy only, 6–8%). The phase comes from the light's position, so
## every run looks the same and neighbouring lamps don't pulse in step.

## The largest change in energy, as a fraction of the energy set in the scene.
@export_range(0.0, 0.1, 0.005) var amount: float = 0.07

var _base_energy: float
var _phase: float
var _time: float = 0.0


func _ready() -> void:
	_base_energy = energy
	_phase = fposmod(global_position.x * 0.137 + global_position.y * 0.291, TAU)


func _process(delta: float) -> void:
	_time += delta
	var wave: float = 0.65 * sin(_time * 7.0 + _phase) + 0.35 * sin(_time * 12.7 + _phase * 2.0)
	energy = _base_energy * (1.0 + amount * wave)
