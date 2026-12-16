class_name Guard
extends Enemy
## The light-stealth guard (M8 plan D12; GDD §8.4, Q-19 decided by the owner; TDD §9): the brawler's combat
## behaviour (same states and numbers, `Enemy`) with a stealth front-end. Demo, non-canon: no family, no
## name.
##
## - **Patrol:** walks `patrol_points` in order and loops (PatrolRoute), facing its walk direction.
## - **Seeing** needs Adrian's body inside the `SightCone` **and** a clear ray against `world`, and him
##   targetable (D14). The brawler's range aggro is off: only the alert states start a fight.
## - **Alert** (GuardAlert): UNAWARE → SUSPICIOUS (it stops and faces where he was seen) → ALARMED. Shown by
##   the `AlertGlyph` ("?" / "!") and the cone's colour. `alert_changed` is sent on every change.
## - **The alarm** (full suspicion, a hit, a noticed feeding, Adrian seen within `close_alarm_range`)
##   engages the guard and every other enemy within `alarm_radius`, through the `enemies` group. The guard's
##   home for the leash is where the alarm found it; back home, it calms to SUSPICIOUS and then patrols.
## - **The stealth takedown:** an UNAWARE or INVESTIGATING guard can be fed on from behind (Adrian on the far side of
##   its facing); staggered, from anywhere, like the brawler. A suspicious or alarmed one is watching: no takedown.
## - **Awareness (M14 plan §4C G8):** besides Adrian it perceives, never more than it could: a comrade's body in its
##   cone with a clear ray, a patrol partner (`patrol_pair`) it hasn't seen for `partner_overdue_seconds` (checked
##   as it reaches a patrol point), a noise in earshot (EnemyNoise) and a comrade's call. Each makes it SUSPICIOUS
##   (it stops and turns there, "?"), then INVESTIGATING ("??", GuardSearch: it walks there and looks around), then
##   UNAWARE but cautious for a while (slower, a wider cone; a glimpse alarms it sooner). A body it finds makes it
##   call out (`called_out`) as it sets off: guards within `call_radius` (halved through a wall) investigate the
##   body too. They don't call on, and nobody is alarmed by news alone: only seeing Adrian, a hit or a noticed feed
##   alarms. Perception (bodies, partner) is GuardAwareness; the rules are GuardAlert and GuardSearch.
## - **Witnessed violence (M14 §4G, F4):** a comrade it sees fighting or being fed on (cone and clear ray) is a VIOLENCE
##   stimulus at the comrade: a short "?" (it doesn't stand and stare), then it hurries there (`rush_speed`) and
##   looks; seeing Adrian there is a sighting as ever. It knows where the fight is, not where Adrian is.
## - **District wariness (M14 §4G, F4):** a guard with a `district` records each disturbance it perceives (an alarm,
##   a body, violence; GuardWariness) and, on entering, takes its district's level from the nights before: UNEASY fills
##   suspicion faster and looks a little wider; WATCHFUL more so, misses its partner sooner, and every
##   `watchful_glance_every` seconds of walking stops to glance behind it (the cue the player reads, and fewer chances
##   to take it from behind). Words for the level are the journal's; nothing shows a number.
##
## Why inheritance here (and composition below it): the contract puts `patrol_points`, `get_alert()` and
## `alert_changed` on the guard's root, which Agent 5's locations set and read, and in a fight the guard *is*
## the brawler. One level only; the stealth parts are components (SightCone, AlertGlyph) and pure rules
## (GuardAlert, PatrolRoute), and Enemy exposes small hooks rather than the guard reaching into its brain.

signal alert_changed(state: GuardAlert.Alert)

## M14 §4G (review S4): the story counter prefix for the night a guard went down (+ its `absent_when_flag`).
const DOWN_NIGHT_PREFIX := "down_night_"
## M14 G8: it took a stimulus (`cause`, a GuardAlert.Cause) at global `point`.
signal discovered(cause: int, point: Vector2)
## M14 G8: it called its comrades about a body at global `point`; `reached` guards took the call.
signal called_out(point: Vector2, reached: int)

## The patrol, in the location's coordinates (the `Location` this guard is under; without one, its parent's).
## Empty: it stands where it was placed.
@export var patrol_points: PackedVector2Array = PackedVector2Array()
@export var patrol_speed: float = 28.0
## Seconds it waits at each patrol point.
@export var patrol_pause: float = 0.6
## Seconds in sight from first glimpse to the alarm.
@export var suspicion_seconds: float = 1.0
## Seconds out of sight before a suspicious guard patrols again.
@export var calm_seconds: float = 3.0
## Seen this close (feet to feet): alarmed at once.
@export var close_alarm_range: float = 24.0
## Enemies this close to the guard (feet to feet) join the fight when it is alarmed.
@export var alarm_radius: float = 160.0
## The way it faces before it first walks.
@export var start_facing: Vector2 = Vector2.DOWN
@export_group("Awareness (M14 G8)")
## Guards that share this id walk a paired beat and expect to see each other. Empty: it patrols alone.
@export var patrol_pair: StringName = &""
## Seconds without seeing its partner before it goes to check (at a patrol point).
@export var partner_overdue_seconds: float = 20.0
## Seconds it stands turned to a stimulus before it goes to look.
@export var react_seconds: float = 0.8
## px/s while investigating (Adrian walks at 56).
@export var investigate_speed: float = 32.0
## Seconds per look of the search pattern (ahead, each side, behind).
@export var search_look_seconds: float = 0.9
## Seconds it stays cautious after a search or a fight.
@export var cautious_seconds: float = 20.0
## The share of patrol_speed it walks while cautious.
@export var cautious_speed_scale: float = 0.75
## Degrees added to each side of its cone while investigating or cautious (the wider look).
@export var cautious_extra_degrees: float = 15.0
## How far its call about a body carries (feet to feet; a wall halves it).
@export var call_radius: float = 160.0
## M14 §4G: px/s while it hurries to violence it witnessed.
@export var rush_speed: float = 48.0
## M14 §4G (QA: paired lookouts stacked into one figure in a fight): while it chases or walks home it keeps this far
## (feet to feet) from any comrade, so two never overlap or fall on one spot. 0: no separation.
@export var keep_apart: float = 18.0
@export_group("Wariness (M14 §4G)")
## The district whose wariness it keeps and feeds (GuardWariness.LOWTOWN for the slice's Sable men). Empty: none (the
## demo); it records nothing and is always calm. Set by the investigation layer.
@export var district: StringName = &""
## suspicion_seconds is multiplied by this when its district is UNEASY / WATCHFUL.
@export var uneasy_suspicion_scale: float = 0.8
@export var watchful_suspicion_scale: float = 0.6
## Degrees added to each side of its cone when UNEASY / WATCHFUL.
@export var uneasy_extra_degrees: float = 5.0
@export var watchful_extra_degrees: float = 10.0
## WATCHFUL: seconds of walking between glances behind it, and how long each glance lasts.
@export var watchful_glance_every: float = 4.5
@export var glance_seconds: float = 0.9
## WATCHFUL: partner_overdue_seconds becomes this (it misses him sooner).
@export var watchful_partner_overdue: float = 14.0
@export_group("Replacement (M14 §4G)")
## A replacement (M14 §4G, F4: Sable posts new lookouts once its quay guards are down): present only while this story
## flag (the down flag of the guard it replaces) is held, the guard went down on an earlier night (review S4: never a
## fresh man the same night), and only from night `from_night`. Empty / 0: always present. Its own down flag stays
## `absent_when_flag`. The night a guard goes down is the story counter DOWN_NIGHT_PREFIX + its `absent_when_flag`.
@export var replaces_flag: StringName = &""
@export var from_night: int = 0
@export_group("")

var _alert: GuardAlert = GuardAlert.new()
var _route: PatrolRoute = PatrolRoute.new()
var _last_seen: Vector2 = Vector2.ZERO
var _search: GuardSearch = GuardSearch.new()
var _senses: GuardAwareness = GuardAwareness.new(self)
var _base_half_angle: float = 35.0
var _patrol_index: int = 0
## M14 §4G: its district's level for this visit (fixed on entering), seconds walked since the last glance behind, the
## glance's seconds left and the way it was walking.
var _wariness: GuardWariness.Level = GuardWariness.Level.CALM
var _walked: float = 0.0
var _glance_left: float = 0.0
var _walk_direction: Vector2 = Vector2.ZERO

@onready var _cone: SightCone = $SightCone
@onready var _glyph: AlertGlyph = $AlertGlyph


## M14 §4G: a replacement not yet due is absent like a downed enemy (freed before it can act).
func _enter_tree() -> void:
	if not is_node_ready() and not replacement_due(replaces_flag, from_night, GameState.has_flag(replaces_flag),
			GameState.get_counter(down_night_counter(replaces_flag)), GameState.get_night()):
		_absent = true
		process_mode = Node.PROCESS_MODE_DISABLED
		visible = false
		queue_free()
		return
	super()


## The story counter holding the night a guard with down flag `flag` went down (0: not recorded).
static func down_night_counter(flag: StringName) -> StringName:
	return StringName(DOWN_NIGHT_PREFIX + String(flag))


## Whether a replacement for the guard whose down flag is `flag` stands tonight (`night`): that flag is set (`held`)
## and it went down on an earlier night (`down_night`; 0, not recorded, counts as earlier), from `first_night`. Pure.
static func replacement_due(flag: StringName, first_night: int, held: bool, down_night: int, night: int) -> bool:
	if night < first_night:
		return false
	return flag.is_empty() or (held and down_night < night)


func _ready() -> void:
	super()
	if is_absent():
		return
	_route.points = _location_to_global(patrol_points)
	_route.pause_seconds = patrol_pause
	_face(start_facing)
	_cone.face(facing)
	_base_half_angle = _cone.half_angle_degrees
	_apply_wariness(GuardWariness.level(district))
	_sync_alert_tuning()
	_show_alert()
	_find_partners.call_deferred()


func get_alert() -> GuardAlert.Alert:
	return _alert.get_alert()


func get_alert_rules() -> GuardAlert:
	return _alert


func get_route() -> PatrolRoute:
	return _route


func get_search() -> GuardSearch:
	return _search


func get_senses() -> GuardAwareness:
	return _senses


## M14 §4G: its district's wariness for this visit.
func get_wariness() -> GuardWariness.Level:
	return _wariness


## True while a WATCHFUL guard stops to glance behind it.
func is_glancing() -> bool:
	return _glance_left > 0.0


## The stance follows the alert too (M14): a suspicious guard leans toward where it saw him.
func get_stance() -> EnemyStance.Stance:
	return EnemyStance.for_state(_state, _alert.get_alert())


func get_sight_cone() -> SightCone:
	return _cone


func get_glyph() -> AlertGlyph:
	return _glyph


## Sees the player now: targetable, inside the cone and with a clear ray.
func sees(player: Node2D) -> bool:
	return is_target(player) and _cone.contains(player) and has_line_of_sight(player)


## The player is behind the guard: on the far side of the line through its feet across its facing.
func is_behind(player: Node2D) -> bool:
	return facing.dot(player.global_position - global_position) < 0.0


## M14 G8: hears a sound of `radius` at global `point` for `cause` (EnemyNoise). True when it took it.
func hear(point: Vector2, radius: float, cause: int) -> bool:
	if not _listening() or not EnemyNoise.reaches(self, point, radius):
		return false
	return _take(cause as GuardAlert.Cause, point)


## M14 G8: a comrade's call about `body` at `point`: it knows of the body and goes to look. True when it took it.
func hear_call(point: Vector2, body: Node) -> bool:
	if not _listening():
		return false
	_senses.know(body)
	return _take(GuardAlert.Cause.CALL, point)


func _sense(player: Node2D, _targetable: bool, distance: float, delta: float) -> void:
	_sync_alert_tuning()
	if not _brain.is_frozen() and not _brain.is_engaged():
		var seen := player != null and sees(player)
		if seen:
			_last_seen = player.global_position
		if _alert.tick(delta, seen, distance, _last_seen):
			_alert_changed()
		_perceive(delta)
		_cone.set_suspicion(_alert.get_suspicion())
		_face_attention()
	_cone.face(facing)
	_widen_cone()


## The cone and the glyph show its awareness: no ring.
func _build_awareness() -> AwarenessRing:
	return null


## Only the alert states start a fight.
func _notices(_player: Node2D, _targetable: bool, _distance: float) -> bool:
	return false


func _can_be_fed(player: Node2D) -> bool:
	if not _brain.is_feedable():
		return false
	if _state == EnemyBrain.State.STAGGERED:
		return true
	var alert := _alert.get_alert()
	var unwatchful := alert == GuardAlert.Alert.UNAWARE or alert == GuardAlert.Alert.INVESTIGATING
	return unwatchful and player != null and is_behind(player)


func _idle_velocity(delta: float) -> Vector2:
	match _alert.get_alert():
		GuardAlert.Alert.UNAWARE:
			if _glance(delta):
				return Vector2.ZERO
			var pace: float = cautious_speed_scale if _alert.is_cautious() else 1.0
			var velocity := _route.step(global_position, delta, patrol_speed * pace)
			if velocity != Vector2.ZERO:
				_walk_direction = velocity.normalized()
				_walked += delta
			if _route.current_index() != _patrol_index:
				_patrol_index = _route.current_index()
				_reached_patrol_point()
			return velocity
		GuardAlert.Alert.INVESTIGATING:
			var hurry: bool = _alert.get_cause() == GuardAlert.Cause.VIOLENCE
			var walk := _search.step(global_position, delta, rush_speed if hurry else investigate_speed)
			if _search.is_done() and _alert.finish_search():
				_alert_changed()
			return walk
	return Vector2.ZERO


func _on_state_changed(old: EnemyBrain.State, new: EnemyBrain.State) -> void:
	if _brain.is_engaged():
		_search.stop()
	if _brain.is_engaged() and _alert.get_alert() != GuardAlert.Alert.ALARMED:
		_alert.alarm()  # hit, or a feeding it noticed
		_alert_changed()
	elif old == EnemyBrain.State.RETURN and new == EnemyBrain.State.IDLE and _alert.calm_down():
		_alert_changed()


func _on_defeated() -> void:
	if not absent_when_flag.is_empty() and GameState.get_counter(down_night_counter(absent_when_flag)) == 0:
		GameState.add_to_counter(down_night_counter(absent_when_flag), GameState.get_night())  # M14 §4G, review S4
	_search.stop()
	_cone.shut()
	_glyph.visible = false


## Seized for a feed: the wedge is hidden (he isn't watching anything; M14 §4B lead review). Only its drawing:
## a cancelled feed shows it again.
func _on_feeding_started() -> void:
	super()
	_cone.visible = false


func _on_feeding_cancelled() -> void:
	super()
	_cone.visible = not is_defeated()


func _alert_changed() -> void:
	var state := _alert.get_alert()
	if state == GuardAlert.Alert.INVESTIGATING:
		_search.look_seconds = search_look_seconds
		_search.begin(_alert.get_interest(), global_position, facing)
		if _alert.get_cause() == GuardAlert.Cause.BODY:
			_call_out(_alert.get_interest())
	else:
		_search.stop()
	_show_alert()
	alert_changed.emit(state)
	if state == GuardAlert.Alert.ALARMED:
		_disturbed(GuardWariness.Kind.ALARM)
		_home = global_position
		if not _brain.is_engaged():
			engage()
		_engage_nearby()


func _show_alert() -> void:
	_cone.set_alert(_alert.get_alert())
	_glyph.show_alert(_alert.get_alert())


## D12: every other enemy within alarm_radius joins the fight (a group call, not the EventBus).
func _engage_nearby() -> void:
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Enemy
		if other != null and other != self and not other.is_defeated() \
				and other.global_position.distance_to(global_position) <= alarm_radius:
			other.engage()


# --- Awareness (M14 G8) ------------------------------------------------------------------------------------

func _sync_alert_tuning() -> void:
	_alert.suspicion_seconds = suspicion_seconds
	_alert.calm_seconds = calm_seconds
	_alert.close_range = close_alarm_range
	_alert.react_seconds = react_seconds
	_alert.cautious_seconds = cautious_seconds
	_route.pause_seconds = patrol_pause


## Not in the fight, not seized, not down: it can take news.
func _listening() -> bool:
	return not is_defeated() and not _brain.is_frozen() and not _brain.is_engaged()


## A stimulus at `point`: a new "?" beat, or (equal news while investigating) a new point for the search.
func _take(cause: GuardAlert.Cause, point: Vector2) -> bool:
	if _alert.notice(cause, point):
		_search.stop()
		_glance_left = 0.0
		_alert_changed()
		discovered.emit(cause, point)
		if cause == GuardAlert.Cause.BODY:
			_disturbed(GuardWariness.Kind.BODY)
		elif cause == GuardAlert.Cause.VIOLENCE:
			_disturbed(GuardWariness.Kind.VIOLENCE)
		return true
	if _alert.get_alert() == GuardAlert.Alert.INVESTIGATING and _alert.get_cause() == cause:
		_search.retarget(point, global_position)
	return false


## Bodies in its cone and its partner, each frame it isn't fighting.
func _perceive(delta: float) -> void:
	_senses.tick_partner(delta)
	var alert := _alert.get_alert()
	if alert == GuardAlert.Alert.ALARMED:
		return
	if alert == GuardAlert.Alert.SUSPICIOUS and _alert.get_cause() == GuardAlert.Cause.SIGHTING:
		return  # watching Adrian: a body can wait until it looks again
	var fighting := _senses.violence_in_view()
	if fighting != null:
		_take(GuardAlert.Cause.VIOLENCE, fighting.global_position)
		return
	var body := _senses.body_in_view()
	if body != null:
		_senses.know(body)
		_take(GuardAlert.Cause.BODY, body.global_position)


## M14 §4G (QA): the walk toward `target` (a chase, the way home) plus a push away from comrades closer than
## keep_apart. Deterministic: two on the very same spot part sideways by instance order.
func _toward(target: Vector2, delta: float) -> Vector2:
	var walk: Vector2 = super(target, delta)
	return walk + _apart() * speed * 0.6


## The direction away from comrades within keep_apart, stronger the closer they are (length at most 1).
func _apart() -> Vector2:
	if keep_apart <= 0.0 or not is_inside_tree():
		return Vector2.ZERO
	var push := Vector2.ZERO
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Enemy
		if other == null or other == self or other.is_defeated():
			continue
		var away: Vector2 = global_position - other.global_position
		var distance: float = away.length()
		if distance >= keep_apart:
			continue
		if distance < 0.01:
			away = Vector2.RIGHT if get_instance_id() > other.get_instance_id() else Vector2.LEFT
		push += away.normalized() * (1.0 - distance / keep_apart)
	return push.limit_length(1.0)


## M14 §4G: the level's tuning, on top of the authored exports (once, on entering: the night doesn't change while the
## place is loaded).
func _apply_wariness(level: GuardWariness.Level) -> void:
	_wariness = level
	match level:
		GuardWariness.Level.UNEASY:
			suspicion_seconds *= uneasy_suspicion_scale
			_base_half_angle += uneasy_extra_degrees
		GuardWariness.Level.WATCHFUL:
			suspicion_seconds *= watchful_suspicion_scale
			_base_half_angle += watchful_extra_degrees
			partner_overdue_seconds = minf(partner_overdue_seconds, watchful_partner_overdue)
	_cone.half_angle_degrees = _base_half_angle


## M14 §4G: a WATCHFUL guard's glance behind it, every watchful_glance_every seconds of walking. True while it stands
## glancing (facing back along its walk).
func _glance(delta: float) -> bool:
	if _wariness != GuardWariness.Level.WATCHFUL or watchful_glance_every <= 0.0:
		return false
	if _glance_left > 0.0:
		_glance_left = maxf(0.0, _glance_left - delta)
		if _glance_left <= 0.0 and _walk_direction != Vector2.ZERO:
			_face(_walk_direction)
		return _glance_left > 0.0
	if _walked >= watchful_glance_every and _walk_direction != Vector2.ZERO:
		_walked = 0.0
		_glance_left = glance_seconds
		_face(-_walk_direction)
		return true
	return false


## M14 §4G: a disturbance it perceived, for its district's wariness on the nights after.
func _disturbed(kind: GuardWariness.Kind) -> void:
	if not district.is_empty():
		GuardWariness.record(district, kind)


## At each patrol point: the rendezvous. A partner overdue sends it to where it last saw him.
func _reached_patrol_point() -> void:
	if _senses.partner_overdue(partner_overdue_seconds):
		_take(GuardAlert.Cause.PARTNER, _senses.partner_last_seen())


## Where it looks: at the stimulus or the sighting while suspicious, along the search while investigating.
func _face_attention() -> void:
	match _alert.get_alert():
		GuardAlert.Alert.SUSPICIOUS:
			var point: Vector2 = _alert.get_interest() if _alert.get_cause() != GuardAlert.Cause.NONE else _last_seen
			if point != global_position:
				_face(point - global_position)
		GuardAlert.Alert.INVESTIGATING:
			var look := _search.look_direction()
			if look != Vector2.ZERO and _search.get_phase() == GuardSearch.Phase.LOOKING:
				_face(look)


## The wider look while investigating or cautious; the authored cone otherwise.
func _widen_cone() -> void:
	var wide := _alert.get_alert() == GuardAlert.Alert.INVESTIGATING or _alert.is_cautious()
	var wanted: float = _base_half_angle + (cautious_extra_degrees if wide else 0.0)
	if not is_equal_approx(_cone.half_angle_degrees, wanted):
		_cone.half_angle_degrees = wanted


## It found a body: every listening guard within call_radius (halved through a wall) learns of it and goes to look.
func _call_out(point: Vector2) -> void:
	var body: Node = null
	for node: Node in get_tree().get_nodes_in_group(Enemy.BODY_GROUP):
		if (node as Node2D).global_position.is_equal_approx(point):
			body = node
	var reached: int = 0
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var other := node as Guard
		if other != null and other != self and EnemyNoise.reaches(other, global_position, call_radius) \
				and other.hear_call(point, body):
			reached += 1
	called_out.emit(point, reached)


func _find_partners() -> void:
	if is_inside_tree() and not is_defeated():
		_senses.find_partners(patrol_pair)


func _location_to_global(points: PackedVector2Array) -> PackedVector2Array:
	var space: Node2D = null
	var node := get_parent()
	while node != null and space == null:
		if node is Location:
			space = node as Node2D
		node = node.get_parent()
	if space == null:
		space = get_parent() as Node2D
	var out := PackedVector2Array()
	for point: Vector2 in points:
		out.append(space.to_global(point) if space != null else point)
	return out
