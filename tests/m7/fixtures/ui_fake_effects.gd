extends RefCounted
## Records `apply_effects` calls (M7 debug-menu tests): each call as [type, subject, value, source] per effect.

var calls: Array[Array] = []


func apply_effects(effects: Array[StoryEffectData], source: StringName) -> void:
	for effect: StoryEffectData in effects:
		calls.append([effect.type, effect.subject, effect.value, source])
