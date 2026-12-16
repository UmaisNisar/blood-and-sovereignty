extends RefCounted
## M14 §4G (F4, investigation and exploration): this agent's world content, applied by build_slice.gd's
## `apply_layers` after each location's builder (`apply(location_id, location)`; location is null for the HQ). Only
## adds nodes and sets this agent's exports; the location builders stay unshared. Everything here is `[PROPOSED]`.
##
## - **Patrols:** every Sable guard on the quay and in the warehouse keeps the Lowtown district's wariness
##   (`district`, GuardWariness). From night 2, a Sable lookout replaces each quay guard that went down (lead's
##   decision; `[PROPOSED]`), on the same beat, so wariness always has a patrol to act on.
## - **Leads** (content/quests/quest_lead_*.tres; text in content/dialogue/slice_leads.dialogue):
##   - the grey cart in the Sable yard (a look, and a Senses-only chalk mark on its axle);
##   - the Anchor's lit window (listen) and the roster box at Draven's watch box (Senses-only tag; then the decision);
##   - the boat moored off the Sable gate, nights 2+ (a look, and a Senses-only look into her hold);
##   - the freed dockhands at the Anchor's door (the witnesses of the cart and the boat), once the captives are free.
## - **Night events** (content/dialogue/slice_night_events.dialogue), each under a NightEventPresence for its night:
##   night 2 the cart without lamps by the watch box, night 3 Sable's collector at the fishwife's stall, night 4 the
##   mission's missing coal lad (the warden at the door; the lad in the boarded house's doorway, heard with Senses).

const Builder := preload("res://tools/world/build_demo.gd")
const Slice := preload("res://tools/world/build_slice.gd")
const Docks := preload("res://tools/world/build_slice_docks.gd")
const DIALOGUE_LEADS := "res://content/dialogue/slice_leads.dialogue"
const DIALOGUE_EVENTS := "res://content/dialogue/slice_night_events.dialogue"
const NIGHT_EVENT_SCRIPT := "res://systems/quests/night_event_presence.gd"
const GUARD_SCENE := "res://actors/enemies/guard.tscn"
const DISTRICT := &"dist_lowtown"  # GuardWariness.LOWTOWN, the map's district id
const DOCKS := &"loc_slice_docks"
const WAREHOUSE := &"loc_slice_warehouse"

## The leads (location coordinates; each a hook's point of use).
const CART_LOOK := Vector2(1086, 146)
const ANCHOR_WINDOW := Vector2(352, 118)
const FREED_DOCKHANDS := Vector2(257, 154)
const WATCH_TAGS := Vector2(664, 138)
const WATCH_DECIDE := Vector2(666, 140)
const BOAT_LOOK := Vector2(912, 282)
## The moored boat the boat lead is about (build_slice_docks.gd's `_water`, the one off the Sable gate).
const BOAT_FEET := Vector2(900, 354)
## The night events: [night, ...] positions.
const EVENT_CART_NIGHT := 2
const EVENT_CART := Vector2(560, 214)
const EVENT_CART_USE := Vector2(560, 222)
const EVENT_DEBT_NIGHT := 3
const EVENT_COLLECTOR := Vector2(586, 262)
const EVENT_LAD_NIGHT := 4
const EVENT_WARDEN := Vector2(508, 156)
## The warden's body (the freed older man's frames, the closest fit; he is never on the quay himself), a step in front of
## the mission door, clear of the bench and of F5's door hook (520, 126).
const WARDEN_FEET := Vector2(508, 150)
const EVENT_LAD := Vector2(708, 124)
## Nights 2+ (lead's decision, M14 §4G): Sable replaces each quay guard that went down with a lookout on the same beat
## (`[PROPOSED]`): [its own down flag, the consequence that sets it (fed or killed), the down flag of the guard it
## replaces]. The beats, facings, pair, alarm reach and feeding amount are the docks builder's own.
const LOOKOUTS: Array[Array] = [
	[&"flag_slice_lookout_a_down", &"csq_slice_lookout_a_down", &"flag_slice_quay_guard_a_down"],
	[&"flag_slice_lookout_b_down", &"csq_slice_lookout_b_down", &"flag_slice_quay_guard_b_down"],
]
const LOOKOUT_FROM_NIGHT := 2
## F1's investigation marks (M14 §4G; docs/systems/enhanced-senses.md "For content layers"). Enum values by number
## (a `-s` script can't name the classes): SensesDisturbance.Style SCUFF 0, FORCED 1; SensesDetail.Air COLD 0, WARM 1.
const FOOTPRINTS_SCRIPT := "res://world/components/senses_footprints.gd"
const DISTURBANCE_SCRIPT := "res://world/components/senses_disturbance.gd"
const SUSPICIOUS_SCRIPT := "res://world/components/senses_suspicious.gd"
const THREAT_SCRIPT := "res://world/components/senses_threat.gd"
const DETAIL_SCRIPT := "res://world/components/senses_detail.gd"
const LEAD_SCRIPT := "res://world/components/senses_lead.gd"
## Boots between the Sable doorway and the grey cart (location coordinates, walking order).
const CART_BOOTS: Array[Vector2] = [Vector2(976, 142), Vector2(1002, 140), Vector2(1028, 142), Vector2(1054, 140),
		Vector2(1072, 138)]
const YARD_THREAT := Vector2(848, 236)
const ANCHOR_WARMTH := Vector2(312, 128)
const CANAL_COLD := Vector2(420, 290)
## The warehouse: the loading bay's tally board (the cart's runs) and the counting room's cabinet (the wages).
const TALLY_BOARD_FEET := Vector2(184, 52)
const TALLY_USE := Vector2(184, 64)
const CABINET_FEET := Vector2(800, 216)
const CABINET_USE := Vector2(800, 226)
const HOLD_THREAT := Vector2(352, 200)
const WAY_OUT_SCUFF := Vector2(520, 318)
## Verbs (player-facing).
const VERB_LOOK := "Look"
const VERB_READ := "Read"
const VERB_LISTEN := "Listen"
const VERB_SEARCH := "Search"
const VERB_TALK := "Talk"
const LAD_HEARTBEAT := "A small heart behind these boards, racing."

var _b: Builder
var _s: Slice
var _leads: Resource
var _events: Resource


func _init(builder: Builder, slice: Slice) -> void:
	_b = builder
	_s = slice


func apply(location_id: StringName, location: Location) -> void:
	if location == null:
		return  # the HQ: nothing of this agent's
	_mark_patrols(location)
	if location_id == WAREHOUSE:
		_leads = load(DIALOGUE_LEADS)
		_warehouse_steps(location)
	if location_id != DOCKS:
		return
	_leads = load(DIALOGUE_LEADS)
	_events = load(DIALOGUE_EVENTS)
	if _leads == null or _events == null:
		_b._fail("investigation layer: missing %s or %s" % [DIALOGUE_LEADS, DIALOGUE_EVENTS])
		return
	_lookouts()
	_lead_grey_cart()
	_lead_watch_coin()
	_lead_nameless_boat(location)
	_freed_dockhands()
	_quay_marks(location)
	_event_cart()
	_event_debt()
	_event_lad()


## Every Sable guard (the guard scene) in the location keeps Lowtown's wariness.
func _mark_patrols(location: Location) -> void:
	for node: Node in location.find_children("*", "", true, false):
		if node.scene_file_path == GUARD_SCENE:
			_s.set_checked(node, &"district", DISTRICT)


## Nights 2+: a Sable lookout on each beat whose quay guard is down (Guard `replaces_flag`, `from_night`).
func _lookouts() -> void:
	for i: int in LOOKOUTS.size():
		var entry: Array = LOOKOUTS[i]
		var patrol := PackedVector2Array(Docks.GUARD_PATROLS[i])
		var lookout := _s.enemy(Slice.GUARD_SCENE, patrol[0], "QuayLookout", entry[1] as StringName,
				entry[1] as StringName, &"sable_lookout")
		if lookout == null:
			continue
		_s.set_checked(lookout, &"absent_when_flag", entry[0] as StringName)
		_s.set_checked(lookout, &"replaces_flag", entry[2] as StringName)
		_s.set_checked(lookout, &"from_night", LOOKOUT_FROM_NIGHT)
		_s.set_checked(lookout, &"feed_health_gain", Docks.GUARD_FEED_HEALTH)
		_s.set_checked(lookout, &"patrol_points", patrol)
		_s.set_checked(lookout, &"start_facing", Docks.GUARD_FACING[i])
		_s.set_checked(lookout, &"alarm_radius", Docks.GUARD_ALARM_RADIUS)
		_s.set_checked(lookout, &"patrol_pair", Docks.GUARD_PAIR)
		_s.set_checked(lookout, &"district", DISTRICT)


# --- Leads -------------------------------------------------------------------------------------------------

func _lead_grey_cart() -> void:
	var look := _hook(CART_LOOK, &"char_adrian", _leads, "cart", VERB_LOOK, "LeadCart")
	_s.presence(look, [_flag(&"flag_slice_active")])


func _lead_watch_coin() -> void:
	var window := _hook(ANCHOR_WINDOW, &"char_adrian", _leads, "anchor_window", VERB_LISTEN, "LeadAnchorWindow")
	_s.presence(window, [_flag(&"flag_slice_active")])
	_senses_hook(WATCH_TAGS, _leads, "watch_tags", VERB_SEARCH, "LeadWatchTags",
			[_flag(&"flag_slice_active"), _held(&"item_lead_watch_tag", true),
			_status(&"quest_lead_watch_coin", [QuestStatus.INACTIVE, QuestStatus.ACTIVE])])
	var decide := _hook(WATCH_DECIDE, &"char_adrian", _leads, "watch_decide", VERB_LOOK, "LeadWatchDecide")
	_s.presence(decide, [_held(&"item_lead_watch_tag"),
			_status(&"quest_lead_watch_coin", [QuestStatus.ACTIVE])])


## Nights 2+ (after the slice's dawn): the boat off the Sable gate. Cut loose, she is gone (the boat prop too).
func _lead_nameless_boat(location: Location) -> void:
	var gone := _flag(&"flag_lead_nameless_boat_cut", true)
	var look := _hook(BOAT_LOOK, &"char_adrian", _leads, "boat", VERB_LOOK, "LeadBoat")
	_s.presence(look, [_flag(&"flag_slice_active"), _flag(&"flag_slice_dawn_passed"), gone])
	_mark(LEAD_SCRIPT, look, [], "", {&"lead_quest": &"quest_lead_nameless_boat"})
	var boat: Node = null
	for node: Node in location.find_children("MooredBoat*", "", true, false):
		if node is Node2D and (node as Node2D).position.is_equal_approx(BOAT_FEET):
			boat = node
	if boat == null:
		_b._fail("investigation layer: no moored boat at %s for the boat lead" % BOAT_FEET)
		return
	# Cut loose in her own conversation, she drifts off once it closes (review S3): never mid-line.
	var held := Node.new()
	held.set_script(load(NIGHT_EVENT_SCRIPT))
	var conditions: Array[ConditionData] = [gone]
	held.set(&"conditions", conditions)
	_b._add(boat, held, "NightEventPresence")
	# Her hold, sensed from the quay edge: the rings never used (the boat lead's Senses step).
	_mark(SUSPICIOUS_SCRIPT, boat, [_flag(&"flag_slice_active"), _flag(&"flag_slice_dawn_passed")],
			"Rings in her hold, bright. Never used.", {&"radius": 120.0, &"line_radius": 80.0, &"sense_radius": 80.0,
			&"sensed_flag": &"flag_lead_nameless_boat_rings", &"sensed_consequence": &"csq_lead_boat_rings"})


## Two of the freed people at the Anchor's door (the docks builder's TavernFolk figures): the leads' witnesses.
func _freed_dockhands() -> void:
	var hook := _hook(FREED_DOCKHANDS, &"char_slice_dockhand", _leads, "freed_dockhands", VERB_TALK, "LeadFreedDockhands")
	_s.presence(hook, [_flag(&"flag_slice_active"), _flag(&"flag_slice_captives_freed")])


## F1's Senses marks on the quay: the chalk on the cart, boots to it, the tag in the roster box, the forced hatch, the
## yard's threat and two details. Each gated so nothing undiscovered shows (Q-51).
func _quay_marks(location: Location) -> void:
	var cart := _named(location, "GreyCart", Vector2(1084, 136))
	if cart != null:
		_mark(SUSPICIOUS_SCRIPT, cart, [_flag(&"flag_slice_active")], "Chalk on the axle: crosses, and a bell.",
				{&"sensed_flag": &"flag_lead_grey_cart_chalk", &"sensed_consequence": &"csq_lead_cart_chalk"})
	var boots := _mark(FOOTPRINTS_SCRIPT, _b._floor_props, [_status(&"quest_lead_grey_cart", [QuestStatus.ACTIVE])],
			"Heavy boots, back and forth to the cart.", {})
	boots.position = CART_BOOTS[0]
	var walk := PackedVector2Array()
	for point: Vector2 in CART_BOOTS:
		walk.append(point - CART_BOOTS[0])
	boots.set(&"points", walk)
	var tags := location.find_child("LeadWatchTags", true, false)
	if tags != null:
		_mark(SUSPICIOUS_SCRIPT, tags, [_flag(&"flag_lead_watch_coin_heard"), _held(&"item_lead_watch_tag", true)],
				"Something hangs in the roster box.", {})
	var hatch := _named(location, "CanalHatchOpen", Vector2(1048, 288))
	if hatch != null:
		_mark(DISTURBANCE_SCRIPT, hatch, [_flag(&"flag_slice_found_hatch")], "The lid's been levered, and often.",
				{&"style": 1})
	_spot(THREAT_SCRIPT, YARD_THREAT, [_flag(&"flag_slice_active"), _flag(&"flag_slice_lookout_a_down", true)],
			"Sable's men pace this yard.", {})
	_spot(DETAIL_SCRIPT, ANCHOR_WARMTH, [_flag(&"flag_slice_active")], "Ale, smoke and a fire to sleep by.", {&"air": 1})
	_spot(DETAIL_SCRIPT, CANAL_COLD, [_flag(&"flag_slice_active")], "Cold off the canal, and tar.", {&"air": 0})


## The warehouse: the two leads' steps there (each a hook and a lead mark while its lead is open), the hold's threat
## and the way the captives left.
func _warehouse_steps(location: Location) -> void:
	var board := _named(location, "TallyBoard", TALLY_BOARD_FEET)
	var slate := _hook(TALLY_USE, &"char_adrian", _leads, "cart_slate", VERB_READ, "LeadCartSlate")
	_s.presence(slate, [_status(&"quest_lead_grey_cart", [QuestStatus.ACTIVE])])
	if board != null:
		_mark(LEAD_SCRIPT, board, [_flag(&"flag_lead_grey_cart_slate", true)], "",
				{&"lead_quest": &"quest_lead_grey_cart"})
	var cabinet := _named(location, "Cabinet", CABINET_FEET)
	var roll := _hook(CABINET_USE, &"char_adrian", _leads, "pay_roll", VERB_SEARCH, "LeadPayRoll")
	_s.presence(roll, [_status(&"quest_lead_watch_coin", [QuestStatus.ACTIVE])])
	if cabinet != null:
		_mark(LEAD_SCRIPT, cabinet, [_flag(&"flag_lead_watch_coin_roll", true)], "",
				{&"lead_quest": &"quest_lead_watch_coin"})
	_spot(THREAT_SCRIPT, HOLD_THREAT, [_flag(&"flag_slice_keeper_west_down", true),
			_flag(&"flag_slice_keeper_east_down", true)], "Two of them by the pen, waiting.", {})
	_spot(DISTURBANCE_SCRIPT, WAY_OUT_SCUFF, [_flag(&"flag_slice_captives_freed")], "Many feet went this way at once.",
			{&"style": 0, &"along": Vector2.DOWN})


## A mark (`script`) as a child of `parent`, gated by `conditions`, with its line and other exports.
func _mark(script: String, parent: Node, conditions: Array[ConditionData], line: String, extra: Dictionary) -> Node2D:
	var made := Node2D.new()
	made.set_script(load(script))
	made.set(&"conditions", conditions)
	if not line.is_empty():
		made.set(&"senses_line", line)
	for key: StringName in extra:
		made.set(key, extra[key])
	_b._add(parent, made, "SensesMark")
	return made


## A mark on its own at `at` (location coordinates), under Sorted.
func _spot(script: String, at: Vector2, conditions: Array[ConditionData], line: String, extra: Dictionary) -> Node2D:
	var made := _mark(script, _b._sorted, conditions, line, extra)
	made.position = at
	return made


## The builder's node called `node_name` (or with a number after it) standing at `feet`, or null (the build fails).
func _named(location: Location, node_name: String, feet: Vector2) -> Node:
	for node: Node in location.find_children(node_name + "*", "", true, false):
		if node is Node2D and (node as Node2D).position.is_equal_approx(feet):
			return node
	_b._fail("investigation layer: no %s at %s" % [node_name, feet])
	return null


# --- Night events --------------------------------------------------------------------------------------------

## Night 2: the cart stays the whole night; its hook goes once the choice is made.
func _event_cart() -> void:
	var event := _event_root("EventCartWithoutLamps", EVENT_CART_NIGHT, [_flag(&"flag_slice_active")])
	_s.prop(&"quay_large", Slice.QL.DRAY_CART, EVENT_CART, "DarkCart", Rect2i(-26, -10, 56, 10), event)
	var hook := _hook(EVENT_CART_USE, &"char_adrian", _events, "cart_without_lamps", VERB_LOOK, "CartHook", event)
	_s.presence(hook, [_flag(&"flag_event_cart_read", true), _flag(&"flag_event_cart_pinned", true)])


## Night 3: the collector stands by the fishwife's stall until the choice is made. Not if F5's operation has already
## settled the quay's debts (`flag_contact_quay_debts_paid`, F5's flag: then there is nothing to collect).
func _event_debt() -> void:
	var event := _event_root("EventDebtCollector", EVENT_DEBT_NIGHT, [_flag(&"flag_slice_active"),
			_flag(&"flag_event_debt_struck", true), _flag(&"flag_event_debt_read", true),
			_flag(&"flag_contact_quay_debts_paid", true)])
	var collector := _s.figure(EVENT_COLLECTOR, &"sable_crew", "Collector", event) as AnimatedSprite2D
	collector.animation = &"idle_right"  # facing the stall (west): the right-facing frames, mirrored
	collector.autoplay = "idle_right"
	collector.flip_h = true
	_hook(EVENT_COLLECTOR + Vector2(0, 6), &"char_slice_collector", _events, "debt_collector", VERB_TALK,
			"CollectorHook", event)


## Night 4: the warden at the mission door all night; the lad in the boarded house's doorway once Adrian has
## promised to look, until he is home. Senses hear his heart. The lad has no body yet: no child frames exist (listed in
## the F4 report as missing art); he stays behind the boards, a voice and a heartbeat.
func _event_lad() -> void:
	var event := _event_root("EventCoalLad", EVENT_LAD_NIGHT, [_flag(&"flag_slice_active")])
	var warden := _s.figure(WARDEN_FEET, &"captive_older_man", "Warden", event) as AnimatedSprite2D
	warden.animation = &"idle_down"  # facing his hook and the quay
	_hook(EVENT_WARDEN, &"char_slice_warden", _events, "warden", VERB_TALK, "WardenHook", event)
	_b._light("window_glow", Vector2(520, 118), "WardenDoorGlow")  # the mission door, open
	var lad := _hook(EVENT_LAD, &"char_slice_coal_lad", _events, "coal_lad", VERB_LOOK, "CoalLadHook", event)
	_s.presence(lad, [_flag(&"flag_event_lad_asked"), _flag(&"flag_event_lad_home", true)])
	var note := Node.new()
	note.set_script(load("res://world/components/senses_note.gd"))
	note.set(&"senses_note", LAD_HEARTBEAT)
	var conditions: Array[ConditionData] = [_flag(&"flag_event_lad_asked"), _flag(&"flag_event_lad_home", true)]
	note.set(&"conditions", conditions)
	_b._add(lad, note, "SensesNote")


# --- Helpers ---------------------------------------------------------------------------------------------------

## An NpcHook at `pos` (under Sorted, or `parent`) opening `title` in `dialogue`. Object conversations and the
## townsfolk's: not counted as talks (NpcTalkMemory belongs to the townsfolk's own hooks).
func _hook(pos: Vector2, character_id: StringName, dialogue: Resource, title: String, verb: String, node_name: String,
		parent: Node = null) -> Area2D:
	var cues: Variant = dialogue.get(&"cues")
	if not cues is Dictionary or not (cues as Dictionary).has(title):
		_b._fail("investigation layer: no title '%s' in %s" % [title, dialogue.resource_path])
	var made: Area2D = _b._component(Slice.NPC_HOOK_SCRIPT)
	made.set(&"verb", verb)
	made.set(&"character_id", character_id)
	made.set(&"dialogue", dialogue)
	made.set(&"dialogue_start", title)
	made.position = pos
	made.collision_layer = Builder.INTERACT_LAYER
	made.collision_mask = 0
	_b._add(parent if parent != null else _b._sorted, made, node_name)
	_b._shape(made, Rect2(-8.0, -5.0, 16.0, 10.0))
	return made


## A hook that exists only under Enhanced Senses (SensesReveal on a holder at `pos`), present while `conditions` hold.
func _senses_hook(pos: Vector2, dialogue: Resource, title: String, verb: String, node_name: String,
		conditions: Array[ConditionData]) -> void:
	var holder := Node2D.new()
	holder.position = pos
	_b._add(_b._sorted, holder, node_name)
	_hook(Vector2.ZERO, &"char_adrian", dialogue, title, verb, "Hook", holder)
	_s.presence(holder, conditions)
	_b._senses_component(Builder.SENSES_REVEAL_SCRIPT, holder, "SensesReveal")


## A night event's root (under Sorted, y-sorted like it): present only on `night`, while `conditions` hold.
func _event_root(node_name: String, night: int, conditions: Array[ConditionData]) -> Node2D:
	var root := Node2D.new()
	root.y_sort_enabled = true
	_b._add(_b._sorted, root, node_name)
	var gate := Node.new()
	gate.set_script(load(NIGHT_EVENT_SCRIPT))
	gate.set(&"night", night)
	gate.set(&"conditions", conditions)
	_b._add(root, gate, "NightEventPresence")
	return root


func _flag(id: StringName, negate: bool = false) -> ConditionData:
	return _s.flag(id, negate)


func _held(item: StringName, negate: bool = false) -> ConditionData:
	return _s.held(item, negate)


func _status(quest: StringName, statuses: Array[StringName]) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.QUEST_STATUS_IN
	condition.subject = quest
	condition.values = statuses
	return condition
