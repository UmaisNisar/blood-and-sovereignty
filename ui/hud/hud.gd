class_name Hud
extends Control
## The HUD (M8 plan D15, M9 plan D16; M14 addendum 2, F1, minimal; addendum 3, G3, Health only): two small
## icon-led rows at the top left of the 640x360 view, drawn straight over the world with no panel and no words
## where an icon reads: a heart and the Health bar (the primary survival indicator, the longest and thickest
## bar), then a crescent with the night's phase word and, under it, the night left as a thin bar. Bars, never
## numbers. Adrian has no Blood meter (G3): the HQ's Blood reserve is an HQ stock, shown on the HQ screens only.
## Nothing in it ever moves or resizes: only a bar's fill length changes, in whole pixels.
##
## - **Health** follows `EventBus.player_health_changed`; until the first one it reads the player (group
##   `&"player"`, `get_health()`) if there is one, else shows full.
## - **A restore pulses** (F4: feeding's recovery reads at a glance): when Health goes up, its fill and icon
##   brighten and settle back over `pulse_seconds`. Only colour changes. Not on the first value. M14 §4D H5 (agent
##   A2, the restore pulse only): the heart icon beats crimson twice (HEART_BEATS, a lub-dub) as it settles, in step
##   with feeding's restore cue, so the Health restored reads as blood taken.
## - **The night** (M9) follows NightCycle (`phase_changed`, `clock_changed`, `first_light`): the phase in
##   words, "Dusk", "Night", "First light" (from first light until dawn, in the warning colour) or "Dawn", and,
##   only while the night clock runs, the night left as a bar. No clock time and no numbers (Q-18). In the opening
##   night (clock stopped) it reads "Night" with no bar. The rows are inside `Box`, so the M4 playthrough's HUD
##   mask covers them.
## - **The first-light notice** (G10) is a critical notice on the notice card (GuidanceDirector), not a HUD line,
##   so notices never stack; `is_notice_shown()` reports it.
## - **Hidden while any menu or a conversation is up** (`EventBus.menu_opened` / `menu_closed`, counted per
##   menu id, and `dialogue_started` / `dialogue_ended`), shown otherwise.

## The rows' area (icons, bars and the night word), at (8, 8).
const BOX_SIZE := Vector2(94, 26)
## The Health fill's full width and height; the track is 1 px bigger on every side.
const BAR_SIZE := Vector2i(80, 4)
const HEALTH_FILL := Color("#E8DCC4")
## What the pulsing fill brightens to (Bone 3).
const HEALTH_PULSE := Color("#F6F0E2")
## The night bar: thinner and shorter (it is the quieter row).
const NIGHT_BAR_SIZE := Vector2i(64, 2)
const NIGHT_FILL := PixelUi.BONE_1
const TRACK := Color("#0B0E1A")
const NightCycleScript := preload("res://systems/operations/night_cycle.gd")

## The heart icon's restore beats: (start as a fraction of the pulse, strength), and the tint it beats to (a multiply
## of the Bone heart toward Crimson 5).
const HEART_BEATS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(0.2, 0.7)]
const HEART_BEAT_TINT := Color(1.2, 0.35, 0.4)
## How long a restore's pulse lasts.
@export var pulse_seconds: float = 0.7

## Injected by tests. Unset: the `NightCycle` autoload. Needs `get_phase()`, `is_clock_running()`,
## `get_seconds_left()`, `is_first_light()` and the `phase_changed`, `clock_changed` and `first_light` signals.
var night_cycle: Node = null

var _health: Vector2i = Vector2i(1, 1)
var _health_known: bool = false
var _open_menus: Dictionary[StringName, bool] = {}
var _night_total: int = NightCycleScript.NIGHT_SECONDS
## Seconds of pulse left.
var _pulse_left: float = 0.0

@onready var _health_icon: TextureRect = $Box/HealthIcon
@onready var _health_fill: ColorRect = $Box/HealthTrack/Fill
@onready var _night_label: Label = $Box/NightLabel
@onready var _night_track: ColorRect = $Box/NightTrack
@onready var _night_fill: ColorRect = $Box/NightTrack/Fill


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health_icon.texture = HudIcons.make(HudIcons.HEART, PixelUi.BONE_2)
	($Box/NightIcon as TextureRect).texture = HudIcons.make(HudIcons.MOON, PixelUi.BONE_1)
	PixelUi.style_role(_night_label, PixelUi.Role.SECONDARY, PixelUi.FONT_SMALL)
	PixelUi.shade(_night_label)
	_health_fill.color = HEALTH_FILL
	_night_fill.color = NIGHT_FILL
	EventBus.player_health_changed.connect(set_health)
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.dialogue_started.connect(_on_menu_opened.bind(&"dialogue").unbind(1))
	EventBus.dialogue_ended.connect(_on_menu_closed.bind(&"dialogue").unbind(1))
	var cycle := _cycle()
	if cycle != null:
		cycle.connect(&"phase_changed", _refresh_night.unbind(1))
		cycle.connect(&"clock_changed", _on_clock_changed)
		cycle.connect(&"first_light", _refresh_night)
	_read_player_health()
	_refresh()


func set_health(current: int, maximum: int) -> void:
	if _health_known and current > _health.x:
		_pulse_left = pulse_seconds
	_health = Vector2i(current, maximum)
	_health_known = true
	_refresh()


func _process(delta: float) -> void:
	advance(delta)


## Runs the pulse by `delta` seconds (from _process; tests call it directly).
func advance(delta: float) -> void:
	if _pulse_left > 0.0:
		_pulse_left = maxf(_pulse_left - delta, 0.0)
		_refresh_pulse()


## The Health fill's width now, in pixels.
func get_health_fill_width() -> int:
	return int(_health_fill.size.x)


## Whether the Health bar is pulsing after a restore.
func is_pulsing() -> bool:
	return _pulse_left > 0.0


## The night row now: its word, whether the bar shows, and the bar's fill width in pixels.
func get_night_word() -> String:
	return _night_label.text


func is_night_bar_shown() -> bool:
	return _night_track.visible


func get_night_fill_width() -> int:
	return int(_night_fill.size.x)


## Whether the first-light notice is on screen (on the notice card, G10).
func is_notice_shown() -> bool:
	if not is_inside_tree():
		return false
	for node: Node in get_tree().get_nodes_in_group(GuidanceCard.GROUP):
		var card := node as GuidanceCard
		if card != null and card.is_showing() and card.get_current_key() == GuidanceDirector.FIRST_LIGHT_KEY:
			return true
	return false


## "Dusk", "Night", "First light" or "Dawn".
static func phase_word(phase: StringName, first_light: bool) -> String:
	match phase:
		NightPhase.DUSK:
			return "Dusk"
		NightPhase.DAWN:
			return "Dawn"
	return "First light" if first_light else "Night"


## The fill of `width` pixels for `current` of `maximum`: 0 only at 0, `width` only at the maximum, and at
## least 1 px for anything above 0, so a sliver of Health always shows.
static func fill_width(current: int, maximum: int, width: int) -> int:
	if maximum <= 0 or current <= 0:
		return 0
	if current >= maximum:
		return width
	return clampi(width * current / maximum, 1, width - 1)


func _refresh() -> void:
	visible = _open_menus.is_empty()
	_set_fill(_health_fill, _health)
	_refresh_pulse()
	_refresh_night()


func _refresh_pulse() -> void:
	var strength: float = clampf(_pulse_left / maxf(pulse_seconds, 0.001), 0.0, 1.0)
	_health_fill.color = HEALTH_FILL.lerp(HEALTH_PULSE, strength)
	_health_icon.modulate = Color.WHITE.lerp(HEART_BEAT_TINT, heart_beat(1.0 - strength) * strength)


## The heart's beat `progress` (0 to 1) through a restore pulse: two quick beats (a lub-dub), 0 between them.
static func heart_beat(progress: float) -> float:
	for beat: Vector2 in HEART_BEATS:
		var t: float = (progress - beat.x) / 0.12
		if t >= 0.0 and t < 1.0:
			return beat.y * sin(t * PI)
	return 0.0


func _set_fill(fill: ColorRect, value: Vector2i, bar: Vector2i = BAR_SIZE) -> void:
	fill.position = Vector2.ONE
	fill.size = Vector2(fill_width(value.x, value.y, bar.x), bar.y)


func _refresh_night() -> void:
	var cycle := _cycle()
	var phase: StringName = NightPhase.NIGHT
	var running: bool = false
	var left: int = _night_total
	var first_light: bool = false
	if cycle != null:
		phase = StringName(cycle.call(&"get_phase"))
		running = bool(cycle.call(&"is_clock_running"))
		left = int(cycle.call(&"get_seconds_left"))
		first_light = bool(cycle.call(&"is_first_light"))
	_night_label.text = tr(phase_word(phase, first_light))
	var role: PixelUi.Role = PixelUi.Role.WARNING if first_light and phase == NightPhase.NIGHT \
			else PixelUi.Role.SECONDARY
	_night_label.add_theme_color_override(&"font_color", PixelUi.role_color(role))
	_night_track.visible = running and phase == NightPhase.NIGHT
	_set_fill(_night_fill, Vector2i(left, _night_total), NIGHT_BAR_SIZE)


func _read_player_health() -> void:
	var player := get_tree().get_first_node_in_group(&"player") if is_inside_tree() else null
	if player == null or not player.has_method(&"get_health"):
		return
	var health := player.call(&"get_health") as Health
	if health != null:
		_health = Vector2i(health.current, health.maximum)
		_health_known = true


func _on_menu_opened(menu_id: StringName) -> void:
	_open_menus[menu_id] = true
	_refresh()


func _on_menu_closed(menu_id: StringName) -> void:
	_open_menus.erase(menu_id)
	_refresh()


func _on_clock_changed(_seconds_left: int, total: int, _running: bool) -> void:
	if total > 0:
		_night_total = total
	_refresh_night()


func _cycle() -> Node:
	return night_cycle if night_cycle != null else get_node_or_null(^"/root/NightCycle")

