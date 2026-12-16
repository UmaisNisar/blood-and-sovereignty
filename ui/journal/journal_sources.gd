class_name JournalSources
extends RefCounted
## Where the journal reads from (split out of journal.gd, M14 addendum 3): the injected sources or their autoloads
## and registries, and the signals that redraw it while open (`Quests.changed`, `GameState.changed`, the night's
## plan and phase). Static: the journal keeps its injected fields (tests set them), this only resolves them.


static func quests(journal: Journal) -> Node:
	return journal.quests if journal.quests != null else journal.get_node_or_null(^"/root/Quests")


static func cycle(journal: Journal) -> Node:
	return journal.night_cycle if journal.night_cycle != null else journal.get_node_or_null(^"/root/NightCycle")


## The injected quest registry, else the Quests source's, else loaded from QuestRegistry.PATH (kept).
static func quest_registry(journal: Journal) -> QuestRegistry:
	if journal.quest_registry != null:
		return journal.quest_registry
	var source: Node = quests(journal)
	var from_source: QuestRegistry = source.get(&"registry") as QuestRegistry if source != null else null
	if from_source != null:
		return from_source
	if ResourceLoader.exists(QuestRegistry.PATH):
		journal.quest_registry = load(QuestRegistry.PATH) as QuestRegistry
	return journal.quest_registry


static func item_registry(journal: Journal) -> ItemRegistry:
	if journal.item_registry == null and ResourceLoader.exists(ItemRegistry.PATH):
		journal.item_registry = load(ItemRegistry.PATH) as ItemRegistry
	return journal.item_registry


static func flags(journal: Journal) -> IdRegistry:
	if journal.flag_registry == null and ResourceLoader.exists(IdRegistry.FLAGS_PATH):
		journal.flag_registry = load(IdRegistry.FLAGS_PATH) as IdRegistry
	return journal.flag_registry


## Connects (`on`) or disconnects every source that changes what the open journal shows: to the journal's
## `_on_source_changed`, and the night's `phase_changed` to its `_on_phase_changed`.
static func connect_sources(journal: Journal, on: bool) -> void:
	var changed := Callable(journal, &"_on_source_changed")
	var signals: Array[Signal] = [GameState.changed]
	for source: Node in [quests(journal), cycle(journal)]:
		for signal_name: StringName in [&"changed", &"plan_changed"]:
			if source != null and source.has_signal(signal_name):
				signals.append(Signal(source, signal_name))
	var night: Node = cycle(journal)
	if night != null and night.has_signal(&"phase_changed"):
		_connect(Signal(night, &"phase_changed"), Callable(journal, &"_on_phase_changed"), on)
	for sent: Signal in signals:
		_connect(sent, changed, on)


static func _connect(sent: Signal, callable: Callable, on: bool) -> void:
	if on and not sent.is_connected(callable):
		sent.connect(callable)
	elif not on and sent.is_connected(callable):
		sent.disconnect(callable)
