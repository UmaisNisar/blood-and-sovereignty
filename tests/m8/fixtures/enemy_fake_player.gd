extends CharacterBody2D
## A stand-in for Adrian in the enemy and guard scene tests (A3), so they don't depend on the player scene that
## Agent 2 is extending: a body on `player` with his 10×6 feet capsule, in group `&"player"`, with a Health
## (100), a Hurtbox hit by `enemy_hit` over a 10×26 body at (0, -13) like the player scene's, and
## `is_targetable()`. It never moves by itself.

## What is_targetable() answers (D14).
var targetable: bool = true
var health: Health
var hurtbox: Hurtbox
## Every hit its Hurtbox took, in order.
var hits: Array[DamageInfo] = []


func _init() -> void:
	name = "FakePlayer"
	collision_layer = CombatLayers.PLAYER
	collision_mask = 0
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(&"player")
	var feet := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 3.0
	capsule.height = 10.0
	feet.shape = capsule
	feet.position = Vector2(0, -3)
	feet.rotation = PI / 2.0
	add_child(feet)
	health = Health.new()
	health.name = "Health"
	add_child(health)
	hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.hit_mask = CombatLayers.ENEMY_HIT
	var body := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 26)
	body.shape = rect
	body.position = Vector2(0, -13)
	hurtbox.add_child(body)
	add_child(hurtbox)
	hurtbox.hit_received.connect(func(info: DamageInfo) -> void: hits.append(info))


func is_targetable() -> bool:
	return targetable
