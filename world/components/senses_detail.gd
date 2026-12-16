class_name SensesDetail
extends SensesMark
## An environmental detail only a vampire's senses catch (M14 §4G F1; owner brief §4 "environmental details"): a cold
## draught under a door, warmth left on a bench, the smell of lamp oil or fear. A SensesMark: shown only with Senses
## on, near enough and with every condition met. The detail itself is its `senses_line` (required: a detail without
## words says nothing); the mark is a few wisps rising from the spot in its `air` colour, so the eye finds where the
## line comes from:
## - COLD: Night 7 (a draught, a cellar breath);
## - WARM: Candle 4 (body heat, a recent fire);
## - SCENT: Bone 1 (oil, smoke, perfume, fear).
## WISPS motes rise WISP_RISE px over WISP_SECONDS each, staggered and drifting a pixel side to side; deterministic.

enum Air { COLD, WARM, SCENT }

const COLOURS: Dictionary[Air, Color] = {
	Air.COLD: Color("#8397B8"),
	Air.WARM: Color("#F0A033"),
	Air.SCENT: Color("#B9AE98"),
}
const WISPS := 3
const WISP_RISE := 10.0
const WISP_SECONDS := 1.4
## Each wisp's start, px across from this node.
const WISP_X: Array[float] = [-3.0, 1.0, 4.0]

@export var air: Air = Air.SCENT


func _marks(time_now: float) -> Array[Array]:
	var made: Array[Array] = []
	for w: int in WISPS:
		var t: float = fmod(time_now + WISP_SECONDS * float(w) / float(WISPS), WISP_SECONDS) / WISP_SECONDS
		var sway: float = 1.0 if fmod(t * 3.0, 2.0) >= 1.0 else 0.0
		var at := Vector2(WISP_X[w % WISP_X.size()] + sway, -WISP_RISE * t)
		made.append([Rect2(SensesMark.px(at), Vector2.ONE), COLOURS[air]])
		if t < 0.6:  # a two-pixel wisp low down, thinning as it rises
			made.append([Rect2(SensesMark.px(at + Vector2(0.0, 1.0)), Vector2.ONE), COLOURS[air]])
	return made
