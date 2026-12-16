class_name AwarenessRing
extends Node2D
## A brawler's awareness, made visible (M14 plan E10, owner R19: the warehouse's hold keepers had no indicator).
## A brawler has no sight cone: standing watch, it notices Adrian anywhere within its `aggro_range` that it has a
## clear line to (Enemy._notices, M8 plan D11; unchanged). So it shows that reach as the guard shows its cone:
## a dotted ring on the floor in the stance's colour (EnemyStance: Night 7 calm, Candle 4 when it gives up and
## walks home), with a faint fill, and the guard's "?" / "!" glyph above its head as the second cue. In the fight
## the ring goes (the "!" says it) and comes back as it walks home.
##
## The ring fades in as Adrian comes near (fully shown within FADE_NEAR px of its edge, gone FADE_FAR px out),
## so a room of watchers isn't cluttered from across it. It shows the reach, not the walls that block the line
## of sight. Created by Enemy for every brawler; a guard has its cone instead.

const FILL_ALPHA := 0.08
const DOT_ALPHA := 0.6
## One dot per DOT_SPACING px of the circumference.
const DOT_SPACING := 3.0
const FADE_NEAR := 24.0
const FADE_FAR := 96.0

var radius: float = 96.0
var stance: EnemyStance.Stance = EnemyStance.Stance.CALM
## 0 (hidden) to 1, from Adrian's distance.
var strength: float = 0.0

var _glyph: AlertGlyph


func _ready() -> void:
	show_behind_parent = true
	_glyph = AlertGlyph.new()
	_glyph.name = "AlertGlyph"
	_glyph.z_index = 1
	_glyph.position = Vector2(-8, -47)
	_glyph.size = Vector2(16, 14)
	add_child(_glyph)


## This frame's state: the enemy's stance, its reach and Adrian's distance (feet to feet; INF without him).
func show_state(new_stance: EnemyStance.Stance, reach: float, player_distance: float) -> void:
	var fade: float = 1.0 - clampf((player_distance - reach - FADE_NEAR) / (FADE_FAR - FADE_NEAR), 0.0, 1.0)
	var shown: float = 0.0 if new_stance == EnemyStance.Stance.ALERT else fade
	if new_stance != stance and _glyph != null:
		_glyph.show_alert(EnemyStance.GLYPHS[new_stance])
	if new_stance != stance or reach != radius or absf(shown - strength) > 0.01:
		stance = new_stance
		radius = reach
		strength = shown
		queue_redraw()


func get_glyph() -> AlertGlyph:
	return _glyph


## Off for good (a defeated brawler).
func shut() -> void:
	visible = false


func _draw() -> void:
	if strength <= 0.0 or radius <= 0.0:
		return
	var colour: Color = EnemyStance.COLOURS[stance]
	draw_circle(Vector2.ZERO, radius, Color(colour, FILL_ALPHA * strength))
	var dots: int = maxi(8, floori(TAU * radius / DOT_SPACING))
	var dot_colour := Color(colour, DOT_ALPHA * strength)
	for i: int in dots:
		var at: Vector2 = Vector2.RIGHT.rotated(TAU * float(i) / dots) * radius
		draw_rect(Rect2(BloodVeilRules.whole_pixels(at), Vector2.ONE), dot_colour)
