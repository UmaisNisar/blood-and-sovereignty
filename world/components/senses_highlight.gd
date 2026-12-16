class_name SensesHighlight
extends Node
## Marks its parent as a clue for Enhanced Senses (M7 plan D6; Art Bible §8.3): while Senses is on, every
## Prop and Sprite2D in the parent (the parent included) gets the approved M3 crimson rim, and the clue sheds
## a few crimson particles. The parent itself is never hidden or changed: use this on ordinary visible clues.
## A clue that exists only under Senses uses SensesReveal, which also does this.
##
## The rims are drawn by the EnhancedSenses node in Main (above the dimmed world, below the UI). Without one
## (tests, a scene run on its own) nothing is drawn and nothing breaks.
##
## The parent's visuals are read once, when the parent is ready; a sprite added later gets no rim.
##
## **Kinds (M14 plan E12, agent B3):** `kind` CLUE (the default: evidence, a crimson rim and particles, as since
## M7) or KEY (an interactable that matters to the story, such as a quest object, a document, the ledger drawer
## or the Factor: a Candle 5 rim and no particles, so it reads apart from evidence). Ordinary props get no
## component and so no rim. **A character** (the parent is a CharacterBody2D, like an Npc) is outlined live
## instead (EnhancedSenses.add_figure): its frames change, and the M7 rule would hide a rim under its own body.
## Its sprite is looked for again until found (an Npc makes its Sprite at run time).

const GROUP := &"senses_highlight"
## Frames a character's sprite is waited for (M14).
const RETRY_FRAMES := 10

## Clues also shed a few 1×1 crimson particles (M3). Off for a highlight that should only be outlined.
@export var particles: bool = true
## What it marks: evidence (CLUE) or an interactable that matters (KEY). M14.
@export var kind: SensesRim.Kind = SensesRim.Kind.CLUE
## M14 §4G F1 (QA S4): px from Adrian's feet within which its rim shows. -1: EnhancedSenses' `clue_reach` (128); 0: no
## limit. Senses is local: a clue never lights up from across the map. Characters (outlined live) ignore it.
@export_range(-1.0, 400.0, 1.0) var reach: float = -1.0

var _senses: EnhancedSenses = null


func _ready() -> void:
	add_to_group(GROUP)
	var parent := get_parent()
	if parent == null:
		return
	if not parent.is_node_ready():
		await parent.ready
	_on_parent_ready()


func _enter_tree() -> void:
	# Re-entering the tree (a reparent) doesn't run `_ready` again.
	if is_node_ready():
		attach_to_senses()


func _exit_tree() -> void:
	if is_instance_valid(_senses):
		_senses.remove_highlight(self)
		_senses.remove_figure(self)
	_senses = null


## Registers the parent's visuals with the EnhancedSenses node, if there is one. EnhancedSenses calls it for
## components that were ready before it.
func attach_to_senses() -> void:
	var parent := get_parent()
	if parent == null or not parent.is_node_ready() or not is_inside_tree():
		return
	_senses = EnhancedSenses.find(get_tree())
	if _senses == null:
		return
	if parent is CharacterBody2D:
		var found: Array[CanvasItem] = visuals()
		if found.is_empty():
			_retry_figure.call_deferred()
		else:
			_senses.add_figure(self, found[0], SensesRim.COLOURS[kind][0] as Color)
		return
	_senses.add_highlight(self, visuals(), particles and kind == SensesRim.Kind.CLUE, true, kind)


## The Props and Sprite2Ds the rim is drawn around: the parent, if it is one, and every one inside it.
func visuals() -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	var parent := get_parent()
	if parent == null:
		return found
	var nodes: Array[Node] = [parent]
	nodes.append_array(parent.find_children("*", "", true, false))
	for node: Node in nodes:
		if node is Prop or node is Sprite2D:
			found.append(node as CanvasItem)
	return found


## A character whose sprite wasn't there yet: looks again over the next RETRY_FRAMES frames (a greybox Npc,
## drawn without a sprite, never gets one: it stays unmarked).
func _retry_figure(tries_left: int = RETRY_FRAMES) -> void:
	if tries_left <= 0 or not is_inside_tree() or not is_instance_valid(_senses):
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if not visuals().is_empty():
		attach_to_senses()
	else:
		_retry_figure(tries_left - 1)


## Runs once the parent is ready (its own `_ready` may still add sprites).
func _on_parent_ready() -> void:
	attach_to_senses()
