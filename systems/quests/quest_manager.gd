extends Node
## Quest state (TDD §7, §8.2, §8.4.2; M7 plan): the autoload `Quests`. Owns one QuestBook. Quest state
## changes only through story effects, which GameState.apply_consequence applies to `book()`; this node
## reads, saves and loads it. No class_name: an autoload's script must not declare its autoload name.
##
## The registry is content, not state: reset() keeps it. With no registry file (or one that isn't a
## QuestRegistry) the problem is reported once and every quest is unknown; nothing crashes. Debug builds
## log each status change as `[quest] …`.

## Any quest state changed. The journal and PresenceCondition re-check on it.
signal changed

## Injected by tests; loaded from `registry_path` on first use otherwise.
var registry: QuestRegistry = null
## Where `registry` is loaded from when nothing was injected. Tests point it elsewhere.
var registry_path: String = QuestRegistry.PATH:
	set(value):
		registry_path = value
		_reported_missing = false

var _book := QuestBook.new()
## Stands in, empty, while no registry can be loaded.
var _empty_registry := QuestRegistry.new()
var _reported_missing: bool = false


func _init() -> void:
	_book.status_changed.connect(_on_book_status_changed)


## The live plain state. For GameState (applying consequences) and WorldView only.
func book() -> QuestBook:
	_book.registry = _get_registry()
	return _book


func status(quest_id: StringName) -> StringName:
	return book().status(quest_id)


func approach(quest_id: StringName) -> StringName:
	return book().approach(quest_id)


func outcome(quest_id: StringName) -> StringName:
	return book().outcome(quest_id)


func is_objective_done(quest_id: StringName, objective_id: StringName) -> bool:
	return book().is_objective_done(quest_id, objective_id)


## True when the quest is inactive and its start conditions hold now.
func can_start(quest_id: StringName) -> bool:
	var quest := _find_quest(quest_id, "can_start")
	if quest == null or _book.status(quest_id) != QuestStatus.INACTIVE:
		return false
	return ConditionEvaluator.all_met(quest.start_conditions, GameState.world_view())


## The approaches of an active quest whose `available_if` holds now, in authored order.
func available_approaches(quest_id: StringName) -> Array[ApproachData]:
	var quest := _find_quest(quest_id, "available_approaches")
	if quest == null or _book.status(quest_id) != QuestStatus.ACTIVE:
		return []
	return QuestRules.available_approaches(quest, GameState.world_view())


## Called by GameState after it applied effects that changed the book: sends `changed` once.
func notify_changed() -> void:
	changed.emit()


## Back to a new game's state.
func reset() -> void:
	var revision := _book.get_revision()
	_book.clear()
	if _book.get_revision() != revision:
		_log("reset")
		changed.emit()


## "" when `data` is a valid `quests` save section for the current registry, or why it isn't. SaveManager
## calls it before anything is applied, so a bad section refuses the whole load.
func validate_save_data(data: Dictionary) -> String:
	return QuestBook.validate_dict(data, book().registry)


## TDD §6.3. The `quests` save section.
func to_save_data() -> Dictionary:
	return book().to_dict()


## Resets, then loads `data`. Data validate_save_data() refuses is reported and changes nothing. Sends
## `changed` once if the state differs afterwards.
func load_save_data(data: Dictionary) -> void:
	var problem := validate_save_data(data)
	if not problem.is_empty():
		push_error("Quests.load_save_data(): %s; nothing changed." % problem)
		return
	var revision := _book.get_revision()
	_book.load_dict(data)
	if _book.get_revision() != revision:
		_log("loaded %d quests" % _book.quest_ids().size())
		changed.emit()


func _find_quest(quest_id: StringName, method: String) -> QuestData:
	var quest := book().registry.find(quest_id)
	if quest == null:
		push_error("Quests.%s(): unknown quest '%s'." % [method, quest_id])
	return quest


## The injected or loaded registry; the empty stand-in, reported once, when there is none.
func _get_registry() -> QuestRegistry:
	if registry != null:
		return registry
	if ResourceLoader.exists(registry_path):
		registry = load(registry_path) as QuestRegistry
		if registry != null:
			return registry
		_report_missing("Quests: '%s' is not a QuestRegistry; no quests are known." % registry_path)
	else:
		_report_missing("Quests: no quest registry at '%s'; no quests are known." % registry_path)
	return _empty_registry


func _report_missing(message: String) -> void:
	if not _reported_missing:
		_reported_missing = true
		push_error(message)


func _log(message: String) -> void:
	if OS.is_debug_build():
		print("[quest] %s" % message)


func _on_book_status_changed(quest_id: StringName, new_status: StringName) -> void:
	_log("%s %s" % [quest_id, new_status])
