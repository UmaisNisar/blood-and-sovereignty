class_name GuidanceDirector
extends Node
## What tells the player what to do (M14 plan E2–E4; R1, R4, R5, R13): one node in Main, like the AudioDirector. It
## listens to signals the game already sends, so no gameplay script calls it.
##
## - **The objective tracker:** on any quest, story or night change it sets the tracker's line
##   (GuidanceSteps.tracker_line).
## - **The pick-up toast:** each item that becomes held (GameState's items, compared with the last snapshot; not
##   while a save loads) is pushed to the toast: "Picked up: <name>", its `purpose`, and where to see it again
##   ("Journal › Pocket", or "› Notes" for a document). Then the `item_gained` or `document_gained` event.
## - **Hints** (HintData, `content/hints/`): an event from EVENTS, or a HintZone's `entered`, offers the matching
##   hints. One shows when the gate flag is held (`gate_flag`, the slice's: guidance never changes the demo's
##   state), it hasn't been seen in this save (its `flag_hint_…`), it isn't already waiting, the Hints setting is
##   on (per machine: `[guide] hints` in the settings file, MachineSettings) and its conditions hold. It is recorded as seen, through GameState's flag API,
##   when the card really shows it.
## - **Only hints that still fit the moment (addendum 2, QA B2):** the hint card keeps at most two waiting (the
##   oldest goes first) and drops one that waited too long (its `max_wait_seconds`); just before a hint shows, the
##   card asks `_may_still_show` (the gate, the Hints setting, not seen yet, its conditions still hold); each hint is
##   pushed with the location it was offered in, and arriving somewhere else drops it. A dropped hint was never
##   seen, so it can be offered again when its moment comes back.
## - **Notices (addendum 3, G9, G10):** the tracker draws nothing; a real change of its line sends one "New
##   objective" notice to the toast (the notice card), never on the first read or a load (QA B2). First light is a
##   critical notice on the same card (dropped when the night ends). Both cards defer ordinary notices while a
##   fight is on (`in_combat`: an enemy engaged or alerted). **Fight hints are moments (QA B1):** a hint with
##   `moment_seconds`, or any hint of COMBAT_MOMENT_EVENTS, shows at once or is dropped after that many seconds
##   (DEFAULT_MOMENT_SECONDS), and one of FIGHT_EVENTS is dropped once the fight is over.
## - **After the slice's story ends (QA B4):** when nothing is left to do (the tracker line is empty) and the
##   slice's end flag is held, the tracker reads FREE_ROAM instead of hiding, so "Continue playing" never leaves
##   the player with no line at all.
## - **Visited places:** on each arrival (`location_changed`), `flag_visited_<location_id>` is set when the gate
##   flag is held and that flag is registered (the map reads them).
##
## Events (EVENTS): `item_gained` (evidence or a key), `document_gained` (a document kept), `guard_seen` (a guard on
## screen), `engaged` (an enemy fighting Adrian), `enemy_staggered`,
## `takedown_opportunity` (EventBus.takedown_available, agent B: Adrian behind an unaware enemy within reach), `quest_started` (a quest became active) and
## `first_light` (NightCycle's); for the abilities (plan §4A, E13): `enemy_wind_up` (an enemy winds up a strike:
## Veil), `enemy_staggered` (also: feeding in combat). Not while a save loads. (M14 §4C, G2 and G3: Adrian's Blood
## and Bolt, Grasp and Frenzy are gone, and with them `blood_spent`, `blood_below_cost`, `enemy_grasped` and
## `frenzy_started`.) Dependencies are explicit for tests (unset: the autoloads and real content).

const EVENTS: Array[StringName] = [&"item_gained", &"document_gained", &"guard_seen", &"engaged",
		&"enemy_staggered", &"takedown_opportunity", &"quest_started", &"first_light", &"enemy_wind_up"]
## EventBus's signal for "Adrian is behind an unaware enemy within reach" (agent B, M14 plan E10).
const TAKEDOWN_SIGNAL := &"takedown_available"
const VISITED_PREFIX := "flag_visited_"
## The Hints setting (M14 plan E4): `[guide] hints` in the per-machine settings file (`Audio.settings_path`), true
## by default. The settings screen writes it with MachineSettings.write (agent U).
const SETTINGS_SECTION := "guide"
const HINTS_KEY := "hints"
## The settings screen's menu id (the audio settings screen holds the per-machine settings): closing it may have
## changed the Hints setting.
const SETTINGS_MENU_ID := &"audio"
## Seconds between the on-screen checks (guards seen, an enemy engaged).
const POLL_SECONDS := 0.25
## The events whose hints teach the moment they happen: shown at once (never deferred for a fight) or dropped after
## DEFAULT_MOMENT_SECONDS unless the hint sets its own `moment_seconds` (QA B1).
const COMBAT_MOMENT_EVENTS: Array[StringName] = [&"engaged", &"enemy_wind_up", &"enemy_staggered",
		&"takedown_opportunity", &"guard_seen"]
## Of those, the ones whose moment is a fight: their hints are dropped once no fight is on.
const FIGHT_EVENTS: Array[StringName] = [&"engaged", &"enemy_wind_up", &"enemy_staggered"]
const DEFAULT_MOMENT_SECONDS := 3.5
## The first-light notice (critical: shown even in a fight, never dismissed) on the toast card. `[PROPOSED]` wording.
const FIRST_LIGHT_KEY := &"first_light"
const FIRST_LIGHT_TITLE := "First light"
const FIRST_LIGHT_TEXT := "Get back to the HQ before the sun is up."
## The tracker's line once the slice's story is over and nothing else is asked (QA B4). `[PROPOSED]` wording.
const FREE_ROAM := "The night is yours. Walk Gravenholm as you please."

## Guidance changes story state (hint and visited flags) only while this flag is held. Empty: always.
@export var gate_flag: StringName = &"flag_slice_active"
@export var tracker_path: NodePath
@export var toast_path: NodePath
@export var hint_card_path: NodePath

var tracker: ObjectiveTracker = null
var toast: GuidanceCard = null
var hint_card: GuidanceCard = null
## Injected by tests; unset: the autoloads.
var quests: Node = null
var night_cycle: Node = null
var router: Node = null
var item_registry: ItemRegistry = null
var hint_registry: HintRegistry = null
var flag_registry: IdRegistry = null
## `func() -> bool`, true while a save loads. Unset: SaveManager.is_busy.
var loading_check: Callable = Callable()
## `func() -> bool`, a fight is on (notices wait). Unset: `in_combat()`.
var combat_check: Callable = Callable()
## `func() -> bool`, the Hints setting. Unset: the settings file at `Audio.settings_path` (on when there is none).
var hints_enabled_check: Callable = Callable()

var _held: Dictionary[StringName, bool] = {}
var _active_quests: Dictionary[StringName, bool] = {}
var _waiting: Dictionary[StringName, bool] = {}
var _poll_left: float = 0.0
## The location last arrived at (location_changed), for the hints' context.
var _location: StringName = &""
## `NewGameData.end_flag` (read once): the flag that marks the slice's story as over. Unset: read on first use.
var end_flag: StringName = &""
var _end_flag_read: bool = false
## The Hints setting as last read (cached), and the settings path it was read from.
var _hints_cached: bool = true
var _hints_read_from: String = ""
var _hints_read: bool = false
## False until the first read of the tracker's line: that read is never announced (QA B2).
var _tracker_settled: bool = false


## Set by GameStart.begin_new_game: the next director's first read announces its objective (one-shot).
static var announce_new_game: bool = false

func _ready() -> void:
	tracker = tracker if tracker != null else get_node_or_null(tracker_path) as ObjectiveTracker
	toast = toast if toast != null else get_node_or_null(toast_path) as GuidanceCard
	hint_card = hint_card if hint_card != null else get_node_or_null(hint_card_path) as GuidanceCard
	if hint_card != null:
		hint_card.displayed.connect(_on_hint_displayed)
		hint_card.dropped.connect(_on_hint_dropped)
		hint_card.gate = _may_still_show
	for card: GuidanceCard in [toast, hint_card]:
		if card != null:
			card.combat_check = _fight_on
	if tracker != null and tracker.notice == null:
		tracker.notice = toast
	GameState.changed.connect(_on_state_changed)
	for pair: Array in [[_quests(), &"changed", _on_quests_changed], [_cycle(), &"plan_changed", refresh_tracker],
			[_cycle(), &"phase_changed", _on_phase_changed],
			[_cycle(), &"clock_changed", refresh_tracker.unbind(3)],
			[_router(), &"location_changed", _on_location_changed],
			[_cycle(), &"first_light", _on_first_light],
			[EventBus, TAKEDOWN_SIGNAL, fire_event.bind(&"takedown_opportunity")]]:
		var source := pair[0] as Object
		if source != null and source.has_signal(pair[1]):
			var callable := pair[2] as Callable
			var arguments: int = _signal_arguments(source, pair[1])
			source.connect(pair[1], callable if source != EventBus else callable.unbind(arguments))
	var save_manager := get_node_or_null(^"/root/SaveManager")
	if save_manager != null:
		save_manager.connect(&"load_finished", _on_load_finished)
	EventBus.menu_closed.connect(_on_menu_closed)
	get_tree().node_added.connect(_attach)
	for node: Node in get_tree().root.find_children("*", "", true, false):
		_attach(node)
	_held = _snapshot()
	_active_quests = _snapshot_active()
	# The UI nodes after this one in Main are ready by then. A New Game announces its first objective (M14 review:
	# otherwise nothing on screen names the first step); a load or a restart doesn't.
	var first_is_new_game: bool = announce_new_game
	announce_new_game = false
	(func() -> void:
		if first_is_new_game:
			_tracker_settled = true
		refresh_tracker(first_is_new_game)).call_deferred()


func _process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left > 0.0:
		return
	_poll_left = POLL_SECONDS
	poll_world()


## The on-screen checks (every POLL_SECONDS from _process; tests call it directly).
func poll_world() -> void:
	if not get_tree().get_nodes_in_group(Enemy.ENGAGED_GROUP).is_empty():
		fire_event(&"engaged")
	if _guard_on_screen():
		fire_event(&"guard_seen")


## The story flag set on the first arrival at `location_id`.
static func visited_flag(location_id: StringName) -> StringName:
	return StringName(VISITED_PREFIX + String(location_id))


## Reads the tracker's line again. A change is announced unless `announce` is false, a save is loading, or this
## is the first read.
func refresh_tracker(announce: bool = true) -> void:
	if tracker == null:
		return
	var cycle := _cycle()
	var line := GuidanceSteps.tracker_line(_quest_registry(), _quests(), cycle, GuidanceSteps.operations_of(cycle),
			GuidanceSteps.place_name, GameState.world_view())
	if line.is_empty() and _slice_over():
		line = tr(FREE_ROAM)
	tracker.set_line(line, announce and _tracker_settled and not _is_loading())
	_tracker_settled = true


## Offers every EVENT hint for `event` (one of EVENTS).
func fire_event(event: StringName) -> void:
	var registry := _hints()
	if registry != null and not _is_loading():
		for hint: HintData in registry.for_event(event):
			offer_hint(hint)


## Shows `hint` if it may show now (see the class notes). Returns whether it was queued on the card.
func offer_hint(hint: HintData) -> bool:
	if hint == null or hint_card == null or not _gate_open() or _waiting.has(hint.id):
		return false
	if GameState.has_flag(hint.seen_flag()) or not _hints_enabled():
		return false
	if not ConditionEvaluator.all_met(hint.conditions, GameState.world_view()):
		return false
	_waiting[hint.id] = true
	hint_card.push(hint.id, "", hint.text, "", _current_location(), false, moment_seconds(hint))
	return true


func _on_hint_displayed(key: StringName) -> void:
	_waiting.erase(key)
	GameState.set_flag(HintData.seen_flag_for(key))


func _on_hint_dropped(key: StringName) -> void:
	_waiting.erase(key)


## The card's gate: whether hint `key` still fits the moment, just before it shows.
func _may_still_show(key: StringName) -> bool:
	var registry := _hints()
	var hint: HintData = registry.find(key) if registry != null else null
	if hint == null:
		return true  # not one of ours (a test or a tool pushed it)
	if hint.trigger == HintData.Trigger.EVENT and hint.event in FIGHT_EVENTS and not _fight_on():
		return false  # its fight is over (QA B1)
	return _gate_open() and _hints_enabled() and not GameState.has_flag(hint.seen_flag()) \
			and ConditionEvaluator.all_met(hint.conditions, GameState.world_view())


## How long `hint` may wait to show before its moment is over, or -1 for an ordinary hint (QA B1).
static func moment_seconds(hint: HintData) -> float:
	if hint.moment_seconds > 0.0:
		return hint.moment_seconds
	if hint.trigger == HintData.Trigger.EVENT and hint.event in COMBAT_MOMENT_EVENTS:
		return DEFAULT_MOMENT_SECONDS
	return -1.0


## True while a fight is on: an enemy engaged with Adrian, or one alerted (G10: notices wait).
func in_combat() -> bool:
	if not is_inside_tree():
		return false
	if not get_tree().get_nodes_in_group(Enemy.ENGAGED_GROUP).is_empty():
		return true
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy != null and not enemy.is_defeated() and not enemy.is_absent() \
				and enemy.get_stance() == EnemyStance.Stance.ALERT:
			return true
	return false


func _fight_on() -> bool:
	return bool(combat_check.call()) if combat_check.is_valid() else in_combat()


func _on_phase_changed(phase: StringName) -> void:
	if phase != NightPhase.NIGHT and toast != null:
		toast.drop(FIRST_LIGHT_KEY)
	refresh_tracker()


func _on_first_light() -> void:
	fire_event(&"first_light")
	if toast != null and not _is_loading():
		toast.drop(FIRST_LIGHT_KEY)
		toast.push(FIRST_LIGHT_KEY, tr(FIRST_LIGHT_TITLE), tr(FIRST_LIGHT_TEXT), "", &"", true)


func _on_zone_entered(hint_id: StringName) -> void:
	var registry := _hints()
	var hint: HintData = registry.find(hint_id) if registry != null else null
	if hint != null and hint.trigger == HintData.Trigger.ZONE:
		offer_hint(hint)


func _on_quests_changed() -> void:
	refresh_tracker()
	var now := _snapshot_active()
	var started: bool = false
	for id: StringName in now:
		started = started or not _active_quests.has(id)
	_active_quests = now
	if started and not _is_loading():
		fire_event(&"quest_started")


func _on_state_changed() -> void:
	refresh_tracker()
	var now := _snapshot()
	if not _is_loading():
		var items := _items()
		for id: StringName in now:
			if not _held.has(id):
				_picked_up(items.find(id) if items != null else null)
	_held = now


func _picked_up(item: ItemData) -> void:
	if item == null:
		return
	var document: bool = item.kind == ItemData.Kind.DOCUMENT
	if toast != null:
		toast.push(item.id, "%s %s" % [tr("Picked up:"), tr(item.display_name)], tr(item.purpose),
				"{journal} %s › %s" % [tr("Journal"), tr("Notes" if document else "Pocket")])
	fire_event(&"document_gained" if document else &"item_gained")


func _on_location_changed(location_id: StringName) -> void:
	_location = location_id
	if hint_card != null:
		hint_card.drop_context_except(location_id)
	refresh_tracker()
	var flag := visited_flag(location_id)
	var flags := _flags()
	if _gate_open() and flags != null and flags.ids.has(flag) and not GameState.has_flag(flag):
		GameState.set_flag(flag)


## A load replaces the state: what was waiting belongs to the old one.
func _on_load_finished(_slot: int, _error: Error) -> void:
	forget_hints_setting()
	_waiting.clear()
	for card: GuidanceCard in [toast, hint_card]:
		if card != null:
			card.clear()
	_held = _snapshot()
	_active_quests = _snapshot_active()
	if tracker != null:
		tracker.forget_announced()
	refresh_tracker(false)


## Connects a HintZone or an Enemy once, however often it re-enters the tree.
func _attach(node: Node) -> void:
	if node is HintZone and not (node as HintZone).entered.is_connected(_on_zone_entered):
		(node as HintZone).entered.connect(_on_zone_entered)
	elif node is Enemy and not (node as Enemy).state_changed.is_connected(_on_enemy_state_changed):
		(node as Enemy).state_changed.connect(_on_enemy_state_changed)


func _on_enemy_state_changed(state: EnemyBrain.State) -> void:
	if state == EnemyBrain.State.STAGGERED:
		fire_event(&"enemy_staggered")
	elif state == EnemyBrain.State.WIND_UP:
		fire_event(&"enemy_wind_up")


func _guard_on_screen() -> bool:
	var camera := get_viewport().get_camera_2d() if is_inside_tree() else null
	if camera == null:
		return false
	var size: Vector2 = get_viewport().get_visible_rect().size / camera.zoom
	var view := Rect2(camera.get_screen_center_position() - size / 2.0, size)
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Guard and view.has_point((node as Node2D).global_position):
			return true
	return false


func _snapshot() -> Dictionary[StringName, bool]:
	var held: Dictionary[StringName, bool] = {}
	var items := _items()
	if items != null:
		for item: ItemData in items.items:
			if item != null and GameState.has_item(item.id):
				held[item.id] = true
	return held


func _snapshot_active() -> Dictionary[StringName, bool]:
	var active: Dictionary[StringName, bool] = {}
	var source := _quests()
	var registry := _quest_registry()
	if source != null and registry != null:
		for quest: QuestData in registry.quests:
			if quest != null and StringName(source.call(&"status", quest.id)) == QuestStatus.ACTIVE:
				active[quest.id] = true
	return active


## Where the player is now: the router's loaded location, else the last arrival.
func _current_location() -> StringName:
	var source := _router()
	var here: Node = source.call(&"current_location") as Node \
			if source != null and source.has_method(&"current_location") else null
	return StringName(here.get(&"location_id")) if here != null and is_instance_valid(here) else _location


## True once the slice's story is over (its end flag is held).
func _slice_over() -> bool:
	if not _end_flag_read and end_flag.is_empty():
		_end_flag_read = true
		var data := NewGameData.load_default()
		end_flag = data.end_flag if data != null else &""
	return not end_flag.is_empty() and GameState.has_flag(end_flag)


func _gate_open() -> bool:
	return gate_flag.is_empty() or GameState.has_flag(gate_flag)


## The Hints setting. Read from the file once and cached (hints are offered every POLL_SECONDS in a fight); read
## again after the settings screen closes, after a load, or when `Audio.settings_path` changes.
func _hints_enabled() -> bool:
	if hints_enabled_check.is_valid():
		return bool(hints_enabled_check.call())
	if not _hints_read or _hints_read_from != Audio.settings_path:
		_hints_read_from = Audio.settings_path
		_hints_cached = bool(MachineSettings.read(_hints_read_from, SETTINGS_SECTION, HINTS_KEY, true))
		_hints_read = true
	return _hints_cached


## Drops the cached Hints setting; the next hint offered reads the file again.
func forget_hints_setting() -> void:
	_hints_read = false


func _on_menu_closed(menu_id: StringName) -> void:
	if menu_id == SETTINGS_MENU_ID:
		forget_hints_setting()


func _is_loading() -> bool:
	if loading_check.is_valid():
		return bool(loading_check.call())
	var save_manager := get_node_or_null(^"/root/SaveManager")
	return save_manager != null and bool(save_manager.call(&"is_busy"))


static func _signal_arguments(source: Object, signal_name: StringName) -> int:
	for info: Dictionary in source.get_signal_list():
		if info["name"] == signal_name:
			return (info["args"] as Array).size()
	return 0


func _quests() -> Node:
	return quests if quests != null else get_node_or_null(^"/root/Quests")


func _cycle() -> Node:
	return night_cycle if night_cycle != null else get_node_or_null(^"/root/NightCycle")


func _router() -> Node:
	return router if router != null else get_node_or_null(^"/root/SceneRouter")


## The quests' registry: Quests' own (its `book()` loads it), else the one at QuestRegistry.PATH.
func _quest_registry() -> QuestRegistry:
	var source := _quests()
	if source != null and source.has_method(&"book"):
		source.call(&"book")
	var registry: QuestRegistry = source.get(&"registry") as QuestRegistry if source != null else null
	if registry == null and ResourceLoader.exists(QuestRegistry.PATH):
		registry = load(QuestRegistry.PATH) as QuestRegistry
	return registry


func _items() -> ItemRegistry:
	if item_registry == null and ResourceLoader.exists(ItemRegistry.PATH):
		item_registry = load(ItemRegistry.PATH) as ItemRegistry
	return item_registry


func _hints() -> HintRegistry:
	if hint_registry == null and ResourceLoader.exists(HintRegistry.PATH):
		hint_registry = load(HintRegistry.PATH) as HintRegistry
	return hint_registry


func _flags() -> IdRegistry:
	if flag_registry == null and ResourceLoader.exists(IdRegistry.FLAGS_PATH):
		flag_registry = load(IdRegistry.FLAGS_PATH) as IdRegistry
	return flag_registry
