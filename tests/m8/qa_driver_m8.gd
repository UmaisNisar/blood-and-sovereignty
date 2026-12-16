extends "res://tests/m7/qa_driver_m7.gd"
## QA M8 (test harness, not game code): the M7 driver (unchanged) plus what combat needs in the real main
## scene: the combat keys (K attack, L dash (Blood Veil since M14; Shadow Step's O and LB were removed with
## it), I Blood Bolt, F feed), the same actions as simulated gamepad events (X button 2, RT axis 5, RB button
## 10, LT axis 4: no physical controller is involved), the yard's doors to the arena and the corridor, enemy lookups, and counters for
## the M8 signals. Combat actions are polled in `_physics_process`, so a tap holds its input for whole physics
## frames. Every wait is capped in real time, as in M6 and M7.

const ARENA := &"loc_demo_arena"
const CORRIDOR := &"loc_demo_corridor"
const FED_FLAG := &"flag_demo_fed_on_enemy"
const ARENA_ENTRY := Vector2(320, 140)
const CORRIDOR_ENTRY := Vector2(48, 140)
const STREET_START := Vector2(360, 156)
## The arena's walkable floor (feet): inside the side blockers, below the back wall's plinth, above the roofs.
const ARENA_FLOOR := Rect2(0, 112, 640, 224)
const KEY_ATTACK := KEY_K
const KEY_DASH := KEY_L
const KEY_FEED := KEY_F
const PAD_ATTACK := JOY_BUTTON_X
const PAD_DASH_AXIS := JOY_AXIS_TRIGGER_RIGHT
const PAD_FEED_AXIS := JOY_AXIS_TRIGGER_LEFT
const S := EnemyBrain.State

## EventBus.hit_landed: [amount, heavy, kind, the hurtbox's owner name].
var hits: Array[Array] = []
var deaths: int = 0
var respawns: int = 0
## The positions every live enemy took, checked against `bounds` each physics frame by watch_bounds().
var out_of_bounds: PackedStringArray = []
var _bounds: Rect2 = Rect2()


func _init(main_node: Node) -> void:
	super(main_node)
	EventBus.hit_landed.connect(_on_hit_landed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_respawned.connect(_on_player_respawned)
	tree.physics_frame.connect(_on_physics_frame)


func dispose() -> void:
	for code: Key in [KEY_ATTACK, KEY_DASH, KEY_FEED]:
		key(code, false)
	for axis: JoyAxis in [PAD_DASH_AXIS, PAD_FEED_AXIS, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		pad_axis(axis, 0.0)
	for button: JoyButton in [PAD_ATTACK]:
		pad_button(button, false)
	super.dispose()
	for pair: Array in [[EventBus.hit_landed, _on_hit_landed], [EventBus.player_died, _on_player_died],
			[EventBus.player_respawned, _on_player_respawned], [tree.physics_frame, _on_physics_frame]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	Engine.time_scale = 1.0


# --- Lookups --------------------------------------------------------------------------------------------

func hud() -> Hud:
	return main.get_node(^"UI/Hud") as Hud


func overlay() -> HitboxOverlay:
	return main.get_node(^"HitboxOverlay") as HitboxOverlay


func clock() -> CombatClockCounter:
	return main.get_node_or_null(^"CombatClock") as CombatClockCounter


func health() -> Health:
	return player().get_health()


func melee() -> PlayerMelee:
	return player().get_node(^"Melee") as PlayerMelee


func enemy(node_name: String) -> Enemy:
	var location: Location = SceneRouter.current_location()
	return location.get_sorted_root().get_node_or_null(node_name) as Enemy if location != null else null


func guard() -> Guard:
	return enemy("Guard") as Guard


func engaged() -> Array[Node]:
	return tree.get_nodes_in_group(Enemy.ENGAGED_GROUP)


## Feet to feet.
func gap(target: Node2D) -> float:
	return player().global_position.distance_to(target.global_position)


## Whether the player's feet overlap anything on `mask` where he stands.
func feet_overlap(mask: int) -> bool:
	return BodyQuery.overlaps(player(), player().get_feet_shape(), Vector2.ZERO, mask)


# --- Input ----------------------------------------------------------------------------------------------

## A combat tap: down for two physics frames, then up for one.
func tap(code: Key) -> void:
	key(code, true)
	await physics_frames(2)
	key(code, false)
	await physics_frames(1)


func pad_button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 0
	event.button_index = button
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)


func pad_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func pad_tap_button(button: JoyButton) -> void:
	pad_button(button, true)
	await physics_frames(2)
	pad_button(button, false)
	await physics_frames(1)


func pad_tap_axis(axis: JoyAxis) -> void:
	pad_axis(axis, 1.0)
	await physics_frames(2)
	pad_axis(axis, 0.0)
	await physics_frames(1)


## Holds `code` until `done` is true or `limit_ms` passes, then releases it. True when done.
func hold_key_until(code: Key, done: Callable, what: String, limit_ms: int = WAIT_MS) -> bool:
	key(code, true)
	var ok: bool = await wait_until(done, what, limit_ms)
	key(code, false)
	await physics_frames(1)
	return ok


## Physics frames until `done` is true, polling after every physics step; -1 after `cap` frames.
func physics_frames_until(done: Callable, cap: int) -> int:
	for i: int in cap + 1:
		if bool(done.call()):
			return i
		await tree.physics_frame
	return -1


# --- Walking --------------------------------------------------------------------------------------------

## From the street (a new game): the yard, then through the yard's arena door.
func street_to_arena() -> bool:
	return await street_to_yard() and await yard_to_arena()


func yard_to_arena() -> bool:
	return await through_door(Vector2(408, 140), &"DoorToArena", ARENA)


func arena_to_yard() -> bool:
	return await through_door(ARENA_ENTRY, &"DoorToYard", YARD)


func yard_to_corridor() -> bool:
	return await through_door(Vector2(312, 140), &"DoorToCorridor", CORRIDOR)


func corridor_to_yard() -> bool:
	return await through_door(CORRIDOR_ENTRY, &"DoorToYard", YARD)


## In the study after a rest: Esc closes the save menu.
func close_save_menu() -> bool:
	await press(KEY_ESCAPE)
	return await wait_until(func() -> bool: return not save_menu().is_open() and player().is_input_enabled(),
			"the save menu to close")


# --- Combat ---------------------------------------------------------------------------------------------

func wait_state(target: Enemy, state: EnemyBrain.State, limit_ms: int = WAIT_MS) -> bool:
	return await wait_until(func() -> bool: return target.get_state() == state,
			"%s in state %s (it is %s)" % [target.name, S.keys()[state], S.keys()[target.get_state()]], limit_ms)


## Holds feed (F, or LT with `pad`) next to `target` until it is defeated. True when it was fed on.
## M14 §4B F4: feeding is one press, taken only while Adrian is free; a press inside a swing is not taken (it was a
## hold until then, which waited out the swing). So the press waits for the swing to end, as a player's would.
func feed_on(target: Enemy, pad: bool = false) -> bool:
	await wait_until(func() -> bool: return not player().get_state() in [Player.State.ATTACK, Player.State.DASH],
			"Adrian free to feed", 2000)
	error = ""
	if pad:
		pad_axis(PAD_FEED_AXIS, 1.0)
	else:
		key(KEY_FEED, true)
	var ok: bool = await wait_until(target.is_defeated, "%s fed on" % target.name, 4000)
	if pad:
		pad_axis(PAD_FEED_AXIS, 0.0)
	else:
		key(KEY_FEED, false)
	await physics_frames(2)
	return ok


## Records enemies leaving `area` (feet) from now on; an empty Rect2 stops watching.
func watch_bounds(area: Rect2) -> void:
	_bounds = area
	out_of_bounds.clear()


# --- Signals --------------------------------------------------------------------------------------------

func _on_hit_landed(info: DamageInfo, hurtbox: Hurtbox) -> void:
	hits.append([info.amount, info.heavy, info.kind, String(hurtbox.owner.name) if hurtbox.owner != null else ""])


func _on_player_died() -> void:
	deaths += 1


func _on_player_respawned() -> void:
	respawns += 1


func _on_physics_frame() -> void:
	if not _bounds.has_area() or SceneRouter.current_location() == null:
		return
	for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
		var who := node as Enemy
		if who != null and not _bounds.has_point(who.global_position) and out_of_bounds.size() < 20:
			out_of_bounds.append("%s at %s" % [who.name, who.global_position])
