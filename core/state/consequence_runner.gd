class_name ConsequenceRunner
extends RefCounted
## The order GameState applies a change in (M7 plan D1). Pure: plain state in, plain state changed, no
## signals (GameState compares revisions and sends them).
##
## 1. The effects, in order, through ConsequenceApplier: story effects to the StoryState, quest effects to
##    the QuestBook.
## 2. The follow-ups the book queued (a completed quest's approach consequence then its `on_complete`; a
##    failed quest's `on_fail`), oldest first, each with the source the book gave it. What they queue in
##    turn is the next round.
## 3. When nothing is queued, a fail pass: the book's fail conditions, checked against a fresh WorldView
##    of the state as it is now. A quest that fails there queues its `on_fail`, which runs as in step 2.
##    Whenever a pass failed anything, with or without an `on_fail`, another pass follows with a new view,
##    so a quest whose fail condition reads another quest's failure sees it. It stops when a pass changes
##    nothing.
##
## Every chain ends, because completed and failed are final: each quest makes at most one final
## transition, which queues at most its own follow-ups. Each follow-up round needs a transition since the
## last one, and each fail pass that changes anything is one, so no change can take more than
## 2 × (quests in the registry) rounds. round_limit() allows two more. Reaching it is a bug in the quest
## rules, not a content cycle: it is reported, and whatever is still queued is dropped. With no book, quest
## effects are reported and skipped by ConsequenceApplier, and there is nothing to follow up. Debug builds
## print every follow-up with its source, as GameState prints the consequence that started it.
##
## M10 (plan E11) and M11 (plan F5): the managers beyond the state and the book come in one StoryContext
## (GameState builds it from the autoloads; tests pass their own). Recruit-state effects go to its roster, and
## every view the runner builds (the fail passes, quest starts) reads the same roster and factions. Nothing here
## looks a manager up.
##
## M11 (TDD §8.4.3): every consequence bundle run here, the one that started the change and each follow-up, is
## queued with the context's factions (StoryContext.queue_political) just before its story effects apply, so
## the queue keeps the order they were applied in. Factions keeps only bundles with political effects or harm
## and applies them at dawn; nothing political is applied here. A raw effect list (run_effects) is not a bundle
## and queues nothing.


## Applies `consequence` and everything it sets off, queueing each bundle's political parts for dawn.
static func run_consequence(consequence: ConsequenceData, source: StringName, state: StoryState,
		book: QuestBook, registry: ConsequenceRegistry, context: StoryContext = null) -> void:
	if consequence == null:
		push_error("ConsequenceRunner: no consequence to run (from '%s')." % source)
		return
	if context != null:
		context.queue_political(consequence.id, source)
	run_effects(consequence.story_effects, consequence.id, source, state, book, registry, context)


## Applies `effects` (named `label` in error messages) and everything they set off.
static func run_effects(effects: Array[StoryEffectData], label: StringName, source: StringName,
		state: StoryState, book: QuestBook, registry: ConsequenceRegistry, context: StoryContext = null) -> void:
	ConsequenceApplier.apply_effects(effects, label, state, source, book, context)
	if book != null:
		_settle(state, book, registry, context)


## The most rounds one change can need with `book`'s registry: 2 per quest, plus 2 (see above).
static func round_limit(book: QuestBook) -> int:
	var quests: int = book.registry.quests.size() if book != null and book.registry != null else 0
	return 2 * quests + 2


static func _settle(state: StoryState, book: QuestBook, registry: ConsequenceRegistry, context: StoryContext) -> void:
	var limit := round_limit(book)
	var rounds := 0
	while true:
		var pending := book.take_pending_consequences()
		if pending.is_empty():
			var revision := book.get_revision()
			book.check_fail_conditions(WorldView.from_state(state, book, context))
			if book.get_revision() == revision:
				return
			pending = book.take_pending_consequences()
		rounds += 1
		if rounds > limit:
			push_error("ConsequenceRunner: still settling after %d rounds, more than any change can need "
					% limit + "(2 per quest + 2); this is a bug in the quest rules. Stopped; dropped: %s."
					% _describe(pending))
			return
		for entry: Dictionary in pending:
			_apply_follow_up(entry, state, book, registry, context)


static func _apply_follow_up(entry: Dictionary, state: StoryState, book: QuestBook,
		registry: ConsequenceRegistry, context: StoryContext) -> void:
	var id := StringName(str(entry.get("id", "")))
	var source := StringName(str(entry.get("source", "")))
	var consequence: ConsequenceData = registry.find(id) if registry != null else null
	if consequence == null:
		push_error("ConsequenceRunner: unknown follow-up consequence '%s' (from '%s'); skipped." % [id, source])
		return
	if OS.is_debug_build():
		print("[consequence] %s from %s" % [id, source])
	if context != null:
		context.queue_political(consequence.id, source)
	ConsequenceApplier.apply(consequence, state, source, book, context)


## "SET_FLAG flag_a, GIVE_ITEM item_b" for the debug log.
static func describe_effects(effects: Array[StoryEffectData]) -> String:
	var parts := PackedStringArray()
	for effect: StoryEffectData in effects:
		if effect == null:
			parts.append("<empty>")
			continue
		var text := "%s %s" % [StoryEffectData.Type.find_key(effect.type), effect.subject]
		if not effect.value.is_empty():
			text += " " + String(effect.value)
		parts.append(text)
	return ", ".join(parts)


## "csq_a (from quest_x), csq_b (from quest_y)".
static func _describe(pending: Array[Dictionary]) -> String:
	var parts := PackedStringArray()
	for entry: Dictionary in pending:
		parts.append("%s (from %s)" % [entry.get("id", ""), entry.get("source", "")])
	return ", ".join(parts) if not parts.is_empty() else "nothing"
