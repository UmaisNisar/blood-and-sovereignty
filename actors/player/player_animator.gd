class_name PlayerAnimator
extends RefCounted
## Chooses Adrian's animation from whether he walks and where he faces (M4 plan D6; Art Bible §5.2, §7,
## §11.2), and gives him the defeated look (M8 plan D15). Split out of Player (M8) to keep it focused.

## Sprite x offset per facing, so the body's centre column sits on the origin (and the feet shape) in
## every direction. The sheets' down and up bodies are centred on frame x 15.5, the right body on 15.0;
## left is the right row mirrored inside the 32 px cell, which moves its centre to 17 - offset.
const SPRITE_OFFSET_X: Dictionary[Vector2i, float] = {
	Vector2i.DOWN: -16.0, Vector2i.UP: -16.0, Vector2i.RIGHT: -15.0, Vector2i.LEFT: -17.0,
}
## Feet on frame row 31: the cell's bottom edge sits on the origin.
const SPRITE_OFFSET_Y: float = -32.0
## The defeated look: the sprite multiplied by Night 6 (Art Bible §3). On `self_modulate`, so a hit flash
## on `modulate` doesn't undo it.
const DEFEATED_TINT := Color("#5A7096")


## Walk or idle in the row for `facing`; left is the right row mirrored. Turning while walking keeps the
## walk's frame and progress, so the stride doesn't restart.
static func update(sprite: AnimatedSprite2D, walking: bool, facing: Vector2i, defeated: bool) -> void:
	sprite.self_modulate = DEFEATED_TINT if defeated else Color.WHITE
	var prefix: String = "walk_" if walking else "idle_"
	var row: String = "down"
	if facing == Vector2i.UP:
		row = "up"
	elif facing == Vector2i.LEFT or facing == Vector2i.RIGHT:
		row = "right"
	var animation_name: StringName = StringName(prefix + row)
	sprite.flip_h = facing == Vector2i.LEFT
	var offset_x: float = SPRITE_OFFSET_X.get(facing, -16.0)
	sprite.offset = Vector2(offset_x, SPRITE_OFFSET_Y)
	if sprite.animation == animation_name and sprite.is_playing():
		return
	var keep_stride: bool = prefix == "walk_" and String(sprite.animation).begins_with("walk_")
	var frame: int = sprite.frame
	var progress: float = sprite.frame_progress
	sprite.play(animation_name)
	if keep_stride:
		sprite.set_frame_and_progress(frame, progress)
