class_name DamageInfo
extends RefCounted
## One hit (TDD §4.3; M8 plan D2): what a `Hitbox` delivers to a `Hurtbox`. Plain data, made fresh per hit.
##
## There is **one kind of damage** (M8 plan D1: Q-09, the vampire rules, stays open, so nothing depends on
## damage types, fire or sunlight). `kind` only says how the hit was delivered, for feedback and tests.

const MELEE := &"melee"
const BOLT := &"bolt"
const ENEMY_MELEE := &"enemy_melee"

## Health taken. Always above 0 for a real hit.
var amount: int = 0
## Unit vector from the attacker toward the target: knockback goes this way. ZERO when unknown.
var direction: Vector2 = Vector2.ZERO
## Knockback speed in px/s given to the target at the moment of the hit; the target decelerates it.
var knockback: float = 0.0
## True for a heavy hit (the combo's third strike): it interrupts an enemy's wind-up.
var heavy: bool = false
## How it was delivered: MELEE, BOLT or ENEMY_MELEE.
var kind: StringName = MELEE
## Where it landed, in global coordinates (the hurtbox's position): for particles.
var position: Vector2 = Vector2.ZERO
## The attacking actor. May be freed by the time a listener reads it: check is_instance_valid().
var source: Node = null
## M14 §4G F1: what the hit did to its target, set by the target before `EventBus.hit_landed` goes out, so the
## feedback (CombatFeedback) and the sound can tell the four apart. Empty: the target doesn't say (Adrian, a test).
var outcome: StringName = &""

## The outcomes (`outcome`): an ordinary hit it shrugs into a flinch, a heavy hit that interrupts it, the hit that
## breaks it into a stagger, and the killing hit.
const OUTCOME_FLINCH := &"flinch"
const OUTCOME_HURT := &"hurt"
const OUTCOME_STAGGER := &"stagger"
const OUTCOME_KILL := &"kill"


static func make(hit_amount: int, hit_direction: Vector2, hit_knockback: float, hit_kind: StringName,
		is_heavy: bool = false, hit_source: Node = null) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = hit_amount
	info.direction = hit_direction.normalized() if hit_direction != Vector2.ZERO else Vector2.ZERO
	info.knockback = hit_knockback
	info.kind = hit_kind
	info.heavy = is_heavy
	info.source = hit_source
	return info
