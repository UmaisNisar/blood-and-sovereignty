class_name DialogueResponseView
extends RefCounted
## One response the player may choose, as the UI sees it. Only available responses are listed (M5 plan
## D10). `approach` is metadata for writers and tests, never shown (GDD §8A.2).

## The six approach ids (GDD §8A.2; `sarcastic` stands for "sarcastic or confrontational").
const APPROACHES: Array[StringName] = [&"diplomatic", &"intimidating", &"deceptive", &"investigative",
		&"empathetic", &"sarcastic"]

var text: String = ""
## One of diplomatic, intimidating, deceptive, investigative, empathetic, sarcastic; empty when untagged.
var approach: StringName = &""
