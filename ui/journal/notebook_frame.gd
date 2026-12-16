class_name NotebookFrame
extends Control
## The notebook itself, drawn under the journal's words (M14 addendum 3, G5): Adrian's leather-bound notebook lying
## open. All code-drawn palette art (PaperArt), whole pixels, fixed to JournalLayout's rects:
## - the leather cover (Wood 1, stitched), the two pages of aged paper with a subtle grain, shaded toward the binding,
##   and a dark gutter between them;
## - a Crimson 3 ribbon marker hanging from the binding out over the cover's lower edge;
## - the five index tabs along the top: the current one is the page's paper and joins it, the others a darker
##   Bone 1 paper with an ink edge, sitting back;
## - when the section changes, a subtle page turn: a shaded leaf edge sweeps once across the right page (TURN_TIME,
##   under 0.2 s), drawn under the words so it never hides them, while the words fade in. `animate` off: neither.

const TURN_TIME := 0.18
const FADE_TIME := 0.15
const FADE_FROM := 0.35
const RIBBON := Rect2(296, 286, 6, 30)
const GUTTER := Rect2(298, 20, 4, 278)
const LEAF_WIDTH := 10

## Whether a section change sweeps a page (off in tests and captures that need a still frame).
@export var animate: bool = true

var _tab_count: int = 5
var _current: int = 0
## 1 while no turn runs; 0 → 1 across a turn.
var _turn: float = 1.0
var _tween: Tween = null
var _fade: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	position = Vector2.ZERO
	size = JournalLayout.BOX.size


## Shows tab `index` of `count` as the current one, still.
func set_tab(index: int, count: int) -> void:
	_tab_count = count
	_current = index
	queue_redraw()


## A section change to tab `index`: a page sweeps across (when `animate`) and `panes` fade in from faint over
## FADE_TIME, never moving.
func turn(index: int, count: int, panes: Array[CanvasItem]) -> void:
	set_tab(index, count)
	for tween: Tween in [_tween, _fade]:
		if tween != null:
			tween.kill()
	_turn = 1.0
	for pane: CanvasItem in panes:
		pane.modulate.a = 1.0
	if not animate or not is_inside_tree():
		return
	_turn = 0.0
	_tween = create_tween()
	_tween.tween_method(_set_turn, 0.0, 1.0, TURN_TIME)
	if panes.is_empty():
		return
	_fade = create_tween().set_parallel(true)
	for pane: CanvasItem in panes:
		pane.modulate.a = FADE_FROM
		_fade.tween_property(pane, ^"modulate:a", 1.0, FADE_TIME)


## Whether a page turn is running (tests).
func is_turning() -> bool:
	return _turn < 1.0


func _set_turn(value: float) -> void:
	_turn = value
	queue_redraw()


func _draw() -> void:
	var cover: Rect2 = JournalLayout.COVER
	draw_texture(PaperArt.leather(Vector2i(cover.size)), cover.position)
	for i: int in _tab_count:  # the tabs behind the pages first; the current one is drawn after the pages
		if i != _current:
			_tab(JournalLayout.tab_rect(i), false)
	_page(JournalLayout.LEFT_PAGE, 11, PaperArt.Binding.RIGHT)
	_page(JournalLayout.RIGHT_PAGE, 23, PaperArt.Binding.LEFT)
	draw_rect(GUTTER, PaperArt.WOOD_2)
	draw_rect(Rect2(GUTTER.position + Vector2(1, 0), Vector2(2, GUTTER.size.y)), PaperArt.WOOD_1)
	draw_rect(RIBBON, PaperInk.RED_INK)
	draw_rect(Rect2(RIBBON.position, Vector2(1, RIBBON.size.y)), Color("#5E0F1C"))
	for x: int in int(RIBBON.size.x):  # the ribbon's cut end, notched
		var depth: int = absi(x - floori(RIBBON.size.x / 2.0))
		draw_rect(Rect2(RIBBON.position + Vector2(x, RIBBON.size.y - 1 - depth), Vector2(1, depth + 1)),
				PaperArt.WOOD_1)
	_tab(JournalLayout.tab_rect(_current), true)
	if _turn < 1.0:
		_leaf()


func _page(rect: Rect2, grain_seed: int, binding: PaperArt.Binding) -> void:
	draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size), PaperArt.NIGHT_1)  # the page edges' shadow
	draw_texture(PaperArt.paper(Vector2i(rect.size), grain_seed, binding), rect.position)


## A tab: the current one in the page's paper with no edge at its foot (it joins the page), the others darker,
## shorter and edged in ink.
func _tab(rect: Rect2, current: bool) -> void:
	var top: float = rect.position.y if current else rect.position.y + 3
	var body := Rect2(rect.position.x, top, rect.size.x, rect.end.y - top + (1 if current else 0))
	var fill: Color = PaperInk.PAPER if current else PaperInk.PAPER_SHADE
	draw_rect(body, fill)
	var edge: Color = PaperArt.WOOD_2
	draw_rect(Rect2(body.position + Vector2(1, 0), Vector2(body.size.x - 2, 1)), edge)
	draw_rect(Rect2(body.position + Vector2(0, 1), Vector2(1, body.size.y - 1)), edge)
	draw_rect(Rect2(Vector2(body.end.x - 1, body.position.y + 1), Vector2(1, body.size.y - 1)), edge)
	if current:
		draw_rect(Rect2(body.position + Vector2(1, 1), Vector2(body.size.x - 2, 1)), PaperInk.PAPER_LIGHT)


## The page turn: a leaf's edge, a 1 px Wood 3 line with a dithered Bone 1 shade behind it, sweeping from the right
## page's outer edge to the binding.
func _leaf() -> void:
	var page: Rect2 = JournalLayout.RIGHT_PAGE
	var x: float = floorf(lerpf(page.end.x - 2, page.position.x + 2, _turn))
	for i: int in LEAF_WIDTH:
		var column: float = x + 1 + i
		if column >= page.end.x - 1:
			break
		for y: int in range(int(page.position.y) + 1, int(page.end.y) - 1):
			if (int(column) + y) % (floori(i / 3.0) + 2) == 0:
				draw_rect(Rect2(column, y, 1, 1), PaperInk.PAPER_SHADE)
	draw_rect(Rect2(x, page.position.y + 1, 1, page.size.y - 2), PaperArt.WOOD_3)
