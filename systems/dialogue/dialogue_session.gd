class_name DialogueSession
extends RefCounted
## One conversation, driven step by step (TDD §8.4.4). Hides whichever runner is used, so the UI and tests
## see only DialogueStep. Every method may be a coroutine: call it with `await`. Headless-safe.
##
## The runner is Dialogue Manager (M5 spike, .claude/plans/m5-dialogue-spike.md). Dialogue files reach
## game state only through `story`, a StoryBridge passed per conversation in the runner's extra game
## states. The dialogue lint enforces that statically; a member-access filter on the runner enforces it at
## run time too, so a call to anything else fails loudly and does nothing.

## The name dialogue files use for the bridge.
const BRIDGE_STATE := "story"
## The tag that carries a response's approach: `[#approach=empathetic]`.
const APPROACH_TAG := "approach"
## The tag that picks a line's portrait expression: `[#face=grim]` (CharacterData.EXPRESSIONS; M14 plan §4D).
const FACE_TAG := "face"

var _resource: DialogueResource = null
var _states: Array = []
var _line: DialogueLine = null
## The current line's available responses, in the order of DialogueStep.responses.
var _available: Array[DialogueResponse] = []
var _step: DialogueStep = null
var _characters: CharacterRegistry = null


## Opens `dialogue` at `start` (empty: the file's first title). `character_id` is the NPC talked to, the
## source recorded with consequences.
func start(dialogue: Resource, start: String, character_id: StringName) -> DialogueStep:
	_close()
	var resource := dialogue as DialogueResource
	if resource == null:
		push_error("DialogueSession.start(%s): %s is not a dialogue file." % [character_id, dialogue])
		return _end_step()
	if not start.is_empty() and not resource.cues.has(start):
		push_error("DialogueSession.start(%s): '%s' has no title '%s'." % [character_id, resource.resource_path, start])
		return _end_step()
	_resource = resource
	_states = [{BRIDGE_STATE: StoryBridge.new(character_id)}]
	_guard_runner()
	return _show(await DialogueManager.get_next_dialogue_line(_resource, start, _states))


## Continues past a step with no responses.
func advance() -> DialogueStep:
	if is_finished():
		return _end_step()
	if not _available.is_empty():
		push_error("DialogueSession.advance(): the current step needs a response; use choose().")
		return _step
	return _show(await DialogueManager.get_next_dialogue_line(_resource, _line.next_id, _states))


## Chooses the current step's response `index` (into DialogueStep.responses).
func choose(index: int) -> DialogueStep:
	if is_finished():
		return _end_step()
	if index < 0 or index >= _available.size():
		push_error("DialogueSession.choose(%d): there are %d responses." % [index, _available.size()])
		return _step
	var next_id := _available[index].next_id
	return _show(await DialogueManager.get_next_dialogue_line(_resource, next_id, _states))


func is_finished() -> bool:
	return _resource == null


## Turns a runner line into a step; null (the runner's end) closes the conversation.
func _show(line: DialogueLine) -> DialogueStep:
	if line == null or _resource == null:
		_close()
		return _end_step()
	_line = line
	_available.clear()
	var step := DialogueStep.new()
	step.speaker_id = StringName(line.character)
	step.text = line.text
	if not line.character.is_empty():
		var characters := _get_characters()
		var character: CharacterData = characters.find(step.speaker_id) if characters != null else null
		if character == null:
			push_error("DialogueSession: unknown speaker '%s' in '%s'." % [line.character, _resource.resource_path])
		else:
			step.speaker_name = tr(character.display_name)
			step.portrait = character.portrait_for(StringName(line.get_tag_value(FACE_TAG)))
	for response: DialogueResponse in line.responses:
		if not response.is_allowed:
			continue  # Hidden, not greyed out (M5 plan D10).
		_available.append(response)
		var view := DialogueResponseView.new()
		view.text = response.text
		view.approach = StringName(response.get_tag_value(APPROACH_TAG))
		step.responses.append(view)
	if not line.responses.is_empty() and _available.is_empty():
		# The lint requires one unconditional response per choice, so this is an authoring error.
		push_error("DialogueSession: every response is hidden at '%s' in '%s'." % [line.id, _resource.resource_path])
		_close()
		return _end_step()
	_step = step
	return step


func _end_step() -> DialogueStep:
	var step := DialogueStep.new()
	step.is_end = true
	_step = step
	return step


func _close() -> void:
	if _resource != null:
		_unlink(_resource)
	_resource = null
	_states = []
	_line = null
	_available.clear()


func _get_characters() -> CharacterRegistry:
	if _characters == null:
		_characters = load(CharacterRegistry.PATH) as CharacterRegistry
		if _characters == null:
			push_error("DialogueSession: no character registry at '%s'." % CharacterRegistry.PATH)
	return _characters


## Dialogue may call the bridge's methods (StoryBridge.METHODS) and nothing else (TDD §8.4.4). The runner
## checks every property, method and index access against this filter. A denied call is reported with
## push_error and evaluates to null (a condition fails, a mutation does nothing), and the conversation goes
## on. The runner's default is `assert`, which release builds strip and which halts in the editor's
## debugger; push_error reports it the same way in every build.
static func _guard_runner() -> void:
	DialogueManager.validate_member_access = _check_member_access
	DialogueManager.ignore_missing_state_values = true


static func _check_member_access(thing: Variant, member: StringName, _kind: StringName) -> String:
	if thing is StoryBridge and member in StoryBridge.METHODS:
		return ""
	return "Dialogue may only call the StoryBridge's %s, not %s.%s." % [", ".join(StoryBridge.METHODS), thing, member]


## Dialogue Manager 4.1.0 stores each visited line's resource inside the resource's own line data
## (`data.resource = resource` in get_line), a cycle that keeps the file loaded and logs "resources still
## in use at exit". Fixed upstream in 4.2.0 (nathanhoad/godot_dialogue_manager#1303); remove this then.
static func _unlink(resource: DialogueResource) -> void:
	for key: Variant in resource.lines:
		var data: Variant = resource.lines[key]
		if data is Dictionary:
			(data as Dictionary).erase("resource")
