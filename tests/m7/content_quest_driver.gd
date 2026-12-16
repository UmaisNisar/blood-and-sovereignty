extends RefCounted
## Plays the greybox quest quest_demo_broken_seal (docs/quests/quest_demo_broken_seal.md) with the real
## content: the real registries, the real location scenes the generator wrote (their Inspectables and their
## consequences), and real DialogueSessions over the real dialogue file, choosing responses by index. Story
## state changes only through Inspectable.interact() and the dialogue's own `do story.apply(…)`, both of
## which go through GameState.apply_consequence.
##
## Used by the content_quest_* suites. `install()` before each test and `restore()` after it: they point
## GameState and Quests at the real registries and reset both (GameState.reset() alone keeps quest state).

const DIALOGUE := "res://content/dialogue/demo_yard.dialogue"
const STREET := "res://world/locations/demo/street.tscn"
const STUDY := "res://world/locations/demo/study.tscn"
const QUEST := &"quest_demo_broken_seal"
const LAMPLIGHTER := &"char_demo_lamplighter"
const FERRYMAN := &"char_demo_ferryman"
const LETTER := &"item_demo_letter"
const NOTEBOOK := &"item_demo_notebook"
const PAGE := &"item_demo_torn_page"
const DEFLECTED := &"flag_demo_ferryman_deflected"
const TOLD := &"flag_demo_lamplighter_told"
const THREAT := &"threatened_innocent"
const OBJ_WITNESS := &"obj_demo_witness"
const OBJ_EVIDENCE := &"obj_demo_evidence"
const OBJ_SETTLE := &"obj_demo_settle"

## The responses the quest adds, by their text (the dialogue note's field 4).
const ASK := "Someone opened a letter in the study tonight. Were you near the house?"
const TESTIMONY := "The lamplighter saw you take a letter to the study door. Try again."
const EVIDENCE := "This page was by the study desk. It came out of your notebook."
const WORD := "Keep your secret. Just bring the next one sealed."
const WARN := "Open another letter of mine and you'll swim the crossing."
## M5's first responses, by approach.
const EMPATHETIC := "You've been at this since dusk. Finish the lamp; I'll hold the ladder."
const INVESTIGATIVE := "The letter's seal was broken before I got there. Who else comes by at night?"
const M5_FERRYMAN: Array[String] = ["Then we'll get along. I'll find you at the gate.",
		"You don't ask why. How many fares does that buy you?"]

## The later lines (ferryman_after): the first reads the approach, the second the outcome.
const AFTER_TALK := "Next time you want to know something about me, ask me. Not the lamplighter."
const AFTER_INVESTIGATE := "You found a page I didn't know I'd lost. I'll keep the book closer."
const AFTER_WARNED := "The gate, when you're ready. I haven't touched anything of yours."
const AFTER_WORD := "The gate, when you're ready. Anything of yours crosses sealed."

var session: DialogueSession = null
var _host: Node
var _saved_consequences: ConsequenceRegistry
var _saved_quests: QuestRegistry
var _saved_quests_path: String


func _init(host: Node) -> void:
	_host = host


func install() -> void:
	_saved_consequences = GameState.consequence_registry
	_saved_quests = Quests.registry
	_saved_quests_path = Quests.registry_path
	GameState.consequence_registry = null  # reloaded from ConsequenceRegistry.PATH
	Quests.registry = null
	Quests.registry_path = QuestRegistry.PATH
	GameState.reset()
	Quests.reset()


func restore() -> void:
	EventBus.senses_changed.emit(false)
	GameState.reset()
	Quests.reset()
	GameState.consequence_registry = _saved_consequences
	Quests.registry = _saved_quests
	Quests.registry_path = _saved_quests_path


# --- The world ------------------------------------------------------------------------------------------

## Puts the location at `scene_path` in the tree, uses its Inspectable at `node_path` as the player's
## Interactor would (`interact()`, which does nothing while the Inspectable is disabled), and frees the
## location. `senses` turns Enhanced Senses on first (EventBus.senses_changed, which SensesReveal follows).
## Returns false when the Inspectable was not usable.
func inspect(scene_path: String, node_path: NodePath, senses: bool = false) -> bool:
	var location := (load(scene_path) as PackedScene).instantiate() as Location
	_host.add_child(location)
	await _host.get_tree().process_frame
	if senses:
		EventBus.senses_changed.emit(true)
	var inspectable := location.get_node(node_path) as Inspectable
	var usable: bool = inspectable.can_interact()
	inspectable.interact(null)
	EventBus.senses_changed.emit(false)
	_host.remove_child(location)
	location.free()
	return usable


func read_letter() -> void:
	await inspect(STUDY, ^"Sorted/InspectLetter")


func find_notebook() -> void:
	await inspect(STREET, ^"Sorted/InspectNotebook")


## The torn page, which only Enhanced Senses reveals.
func find_page() -> bool:
	return await inspect(STUDY, ^"FloorProps/SensesPage/InspectPage", true)


# --- Conversations --------------------------------------------------------------------------------------

## Opens a fresh session at `title`, speaking to `character`, and advances to the first choice or the end.
func open(title: String, character: StringName) -> DialogueStep:
	session = DialogueSession.new()
	return await to_choice(await session.start(load(DIALOGUE), title, character))


func to_choice(step: DialogueStep) -> DialogueStep:
	while not step.is_end and step.responses.is_empty():
		step = await session.advance()
	return step


## The texts of the step's responses, in order.
static func texts(step: DialogueStep) -> Array[String]:
	var found: Array[String] = []
	for response: DialogueResponseView in step.responses:
		found.append(response.text)
	return found


## Chooses the response with `text` by its index, then advances to the next choice or the end. A missing
## response returns an end step with `text` naming the problem, so the caller's assertions fail visibly.
func choose(step: DialogueStep, text: String) -> DialogueStep:
	var index: int = texts(step).find(text)
	if index < 0:
		var missing := DialogueStep.new()
		missing.is_end = true
		missing.text = "MISSING RESPONSE: %s (offered: %s)" % [text, texts(step)]
		return missing
	return await to_choice(await session.choose(index))


## Opens `title` and returns every line spoken, up to the end or to the first choice (whose line is
## included). For conversations with no choice, such as the later line.
func listen(title: String, character: StringName) -> Array[String]:
	session = DialogueSession.new()
	var step := await session.start(load(DIALOGUE), title, character)
	var lines: Array[String] = []
	while not step.is_end:
		lines.append(step.text)
		if not step.responses.is_empty():
			break
		step = await session.advance()
	return lines


## The Lamplighter's first conversation, choosing `text`: it calls the Ferryman on every branch (M5).
func first_talk_with_lamplighter(text: String = EMPATHETIC) -> void:
	var step := await choose(await open("lamplighter", LAMPLIGHTER), text)
	while not step.is_end:
		step = await session.advance()
