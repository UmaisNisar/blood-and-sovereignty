extends "res://tests/m12/qa_driver_m12.gd"
## QA M13 (test harness, not game code): the M12 driver (unchanged, with M6–M11 underneath) plus what the vertical
## slice needs in the real game, started from the title (tests/m13/qa_session_m13.gd): the title and the end card
## driven by named-action keys or gamepad buttons; the HQ's desk (the packet, the notebook, the end note), the
## board, the door to the quay; the quay (Hanne, the tally slip, the drag marks under Senses, the bench, the watch
## box, the gate yard's two guards, the doors to the warehouse); the warehouse (the two keepers, the grate, Ida,
## the pay desk by Senses or Ida's tip, the Factor). Every location change goes through a real door; between steps
## the player is placed beside a target (`use`), as QA M5–M12 did. Conversations are driven by real presses and
## responses chosen by their opening words (the box's own text). Every wait is capped in real time.
## `main` is null until the title hands over a Main (the session sets it).

const DOCKS := &"loc_slice_docks"
const WAREHOUSE := &"loc_slice_warehouse"
const QUEST_SLICE := &"quest_slice_factors_books"
const OP_WAREHOUSE := &"op_slice_warehouse"
const OP_SQUEEZE := &"op_slice_factor_squeeze"
const OP_REMOVAL := &"op_slice_factor_removal"
const IDA := &"recruit_slice_ida"
## The HQ: the quay door's spawn; the quay: the HQ door's, the front door's, the bench's and the hatch's spawns.
const HQ_FROM_QUAY := Vector2(328, 76)
const DOCKS_FROM_HQ := Vector2(96, 140)
const DOCKS_FRONT := Vector2(976, 140)
const DOCKS_BENCH := Vector2(480, 164)
## M14 (R16): the hatch is a grate in the quay by the warehouse; its spawn is beside it, to the east.
const DOCKS_HATCH := Vector2(1076, 280)
const WAREHOUSE_FRONT := Vector2(64, 76)
const WAREHOUSE_HATCH := Vector2(520, 316)
## The stealth test's crossing (tests/m13/world_slice_stealth_test.gd): the place to wait outside the fence at the
## gate, then through it, then to the cargo door's point of use.
const GATE_WAIT := Vector2(848, 274)
const GATE_INSIDE := Vector2(848, 232)
const CARGO_DOOR := Vector2(976, 124)
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN]
const DIRECTION_KEYS: Dictionary[Vector2i, Key] = {Vector2i.UP: KEY_W, Vector2i.DOWN: KEY_S,
		Vector2i.LEFT: KEY_A, Vector2i.RIGHT: KEY_D}

## Every guard alert state seen on the quay since `watch_guards` (name → highest GuardAlert.Alert value).
var guard_alerts: Dictionary[String, int] = {}
## [cue id, {guard name: its glyph's text}] per guard cue, every guard's glyph at that moment (M12's guard_cues
## reads one guard only; the quay has two).
var alert_cues: Array[Array] = []
var _watching_guards: bool = false


func _init(main_node: Node) -> void:
	super(main_node)
	tree.physics_frame.connect(_on_physics_frame_m13)
	Audio.sfx_played.connect(_on_sfx_played_m13)


func dispose() -> void:
	if tree.physics_frame.is_connected(_on_physics_frame_m13):
		tree.physics_frame.disconnect(_on_physics_frame_m13)
	if Audio.sfx_played.is_connected(_on_sfx_played_m13):
		Audio.sfx_played.disconnect(_on_sfx_played_m13)
	super.dispose()


# --- Lookups --------------------------------------------------------------------------------------------

## A node of the current location by name, anywhere under it.
func node(node_name: String) -> Node:
	var location: Location = SceneRouter.current_location()
	return location.find_child(node_name, true, false) if location != null else null


## Whether `node_name` is present: shown in the tree (a PresenceCondition hides its parent, so a node under an
## absent parent is hidden too), every PresenceCondition on it or above it says present, and, for an
## Interactable, usable. False when there is no such node.
func present(node_name: String) -> bool:
	var found := node(node_name)
	if found == null:
		return false
	var at: Node = found
	while at != null and not at is Location:
		for child: Node in at.get_children():
			if child is PresenceCondition and not (child as PresenceCondition).is_present():
				return false
		at = at.get_parent()
	if found is CanvasItem and not (found as CanvasItem).is_visible_in_tree():
		return false
	return (found as Interactable).can_interact() if found is Interactable else true


## The gate yard's quay guards standing (`QuayGuard…`). M14 (F5): Sable's warehouse crew are guards too, and are not
## these.
func guards() -> Array[Guard]:
	var found: Array[Guard] = []
	for each: Node in tree.get_nodes_in_group(Enemy.GROUP):
		if each is Guard and String(each.name).begins_with("QuayGuard") and not (each as Guard).is_defeated():
			found.append(each as Guard)
	return found


func quest_status() -> StringName:
	return Quests.status(QUEST_SLICE)


# --- The title and the end card ------------------------------------------------------------------------

func title_to(title: TitleScreen, item: int, pad: bool = false) -> bool:
	for i: int in 4:
		if title.get_selected() == item:
			return true
		if title.get_selected() < item:
			await menu_down(pad)
		else:
			await menu_up(pad)
	return title.get_selected() == item or fail("the title's cursor is on %d, not %d" % [title.get_selected(), item])


## On the title: New Game (confirming when it asks), then waits until Main stands at the HQ.
func new_game(title: TitleScreen, pad: bool = false) -> bool:
	if not await title_to(title, TitleScreen.Item.NEW_GAME, pad):
		return false
	await menu_accept(pad)
	if is_instance_valid(title) and title.get_confirm().is_asking():
		await menu_up(pad)  # the confirmation opens on Cancel
		await menu_accept(pad)
	return await wait_until(func() -> bool: return main != null and main.is_inside_tree(), "Main from New Game") \
			and await wait_settled()


## On the title: Continue, then waits for the load to finish and the location to settle.
func continue_game(title: TitleScreen, pad: bool = false) -> bool:
	if not title.can_continue():
		return fail("Continue is not offered")
	if not await title_to(title, TitleScreen.Item.CONTINUE, pad):
		return false
	var before: int = loads.size()
	await menu_accept(pad)
	if not await wait_until(func() -> bool: return loads.size() > before, "the Continue load", WAIT_MS):
		return false
	if loads.back()[1] != OK:
		return fail("Continue's load ended with %s" % error_string(loads.back()[1]))
	return await wait_settled()


# --- Using things --------------------------------------------------------------------------------------

## Stands beside `node_name` (each side in turn, 20 px off, facing it) and walks toward it until it is the target.
func approach(node_name: String) -> bool:
	var found := node(node_name) as Node2D
	if found == null:
		return fail("no %s here" % node_name)
	for side: Vector2i in SIDES:
		player().place_at(found.global_position - Vector2(side) * 20.0, side)
		await physics_frames(2)
		var code: Key = DIRECTION_KEYS[side]
		key(code, true)
		var reached: bool = false
		for i: int in 30:
			if interactor().target != null and interactor().target.name == node_name:
				reached = true
				break
			await tree.physics_frame
		key(code, false)
		await physics_frames(2)
		if reached or (interactor().target != null and interactor().target.name == node_name):
			return true
	return fail("%s never became the target (target '%s')" % [node_name, target_name()])


## Like `approach`, for an NPC: its hook (a child) is the target.
func approach_npc(who: Npc) -> bool:
	for side: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		player().place_at(who.global_position - Vector2(side) * 20.0, side)
		await physics_frames(2)
		var code: Key = DIRECTION_KEYS[side]
		key(code, true)
		var reached: bool = false
		for i: int in 30:
			if interactor().target != null and interactor().target.get_parent() == who:
				reached = true
				break
			await tree.physics_frame
		key(code, false)
		await physics_frames(2)
		if reached or (interactor().target != null and interactor().target.get_parent() == who):
			return true
	return fail("%s's hook never became the target (target '%s')" % [who.name, target_name()])


## Approaches `node_name` and presses interact.
func use(node_name: String) -> bool:
	if not await approach(node_name):
		return false
	await press(KEY_E)
	return true


## Pages an open inspect notice to its end; the shown pages, in order.
func read_notice() -> PackedStringArray:
	var pages := PackedStringArray()
	for i: int in 12:
		if not notice().is_open():
			return pages
		pages.append(notice().get_text())
		await press(KEY_E)
	fail("the notice did not close")
	return pages


## Uses an Inspectable and reads its notice to the end; a document (M14 addendum 3, G5) opens on the paper document
## page instead, which is read page by page with E until it is put down.
func inspect(node_name: String) -> PackedStringArray:
	if not await use(node_name):
		return PackedStringArray()
	var reader := main.get_node_or_null(^"UI/DocumentReader") as DocumentReader
	if reader != null and reader.is_open():
		var pages := PackedStringArray()
		for i: int in 16:
			if not reader.is_open():
				return pages
			pages.append(reader.get_page().get_page_text(reader.get_page().get_page()))
			await press(KEY_E)
		fail("%s's document was not put down" % node_name)
		return pages
	if not notice().is_open():
		fail("%s's notice did not open" % node_name)
		return PackedStringArray()
	return await read_notice()


## Plays the open conversation to its end, taking at each choice the response starting with the next of `picks`.
## Every line shown ("Speaker: text") and choice ("> response") goes to `said`. False if a pick is missing.
func converse(picks: Array[String], said: PackedStringArray = PackedStringArray()) -> bool:
	if not box().is_open():
		return fail("no conversation is open")
	var queue := picks.duplicate()
	for i: int in 60:
		if not box().is_open():
			return queue.is_empty() or fail("picks left over: %s" % [queue])
		if box().is_line_complete():
			var line := "%s: %s" % [box().get_speaker_name(), box().get_text()]
			if said.is_empty() or said[said.size() - 1] != line:
				said.append(line)
			var texts: PackedStringArray = box().get_response_texts()
			if not texts.is_empty():
				if queue.is_empty():
					return fail("a choice %s with no pick left" % [texts])
				var pick: String = queue.pop_front()
				var index: int = -1
				for t: int in texts.size():
					if texts[t].begins_with(pick):
						index = t
						break
				if index < 0:
					return fail("no response starting '%s' in %s" % [pick, texts])
				said.append("> " + texts[index])
				if not await choose(index):
					return false
				continue
		await press_and_settle(KEY_E)
	return fail("the conversation did not end; the box shows '%s'" % box().get_text())


## Uses `node_name` (an NpcHook or an Npc's hook) and plays the conversation with `picks`.
func talk(node_name: String, picks: Array[String] = [], said: PackedStringArray = PackedStringArray()) -> bool:
	if node(node_name) is Npc:
		if not await approach_npc(node(node_name) as Npc):
			return false
		await press(KEY_E)
	elif not await use(node_name):
		return false
	if not await wait_until(box().is_open, "the conversation at %s" % node_name, 2000):
		return false
	return await converse(picks, said)


# --- Walking: real doors -------------------------------------------------------------------------------

## Like through_door, walking `side` toward the door.
func through_door_facing(feet: Vector2, side: Vector2i, door: StringName, arrive: StringName) -> bool:
	player().place_at(feet, side)
	await hold(DIRECTION_KEYS[side], 20)
	if not await await_target(door):
		return false
	await press(KEY_E)
	return await wait_until(func() -> bool: return here() == arrive and not SceneRouter.is_transitioning(),
			"arriving in %s" % arrive)


func hq_to_docks() -> bool:
	return await through_door(HQ_FROM_QUAY, &"DoorToQuay", DOCKS)


func docks_to_hq() -> bool:
	return await through_door(DOCKS_FROM_HQ, &"DoorToHq", HQ)


## Through the front door from its spawn (the yard side). Only where being in the yard is fine (the guards gone).
func docks_to_front_door() -> bool:
	return await through_door(DOCKS_FRONT, &"DoorToWarehouse", WAREHOUSE)


func docks_to_hatch() -> bool:
	return await through_door_facing(DOCKS_HATCH, Vector2i.LEFT, &"DoorToHatch", WAREHOUSE)


func warehouse_to_front() -> bool:
	return await through_door(WAREHOUSE_FRONT, &"DoorToQuay", DOCKS)


func warehouse_to_hatch() -> bool:
	return await through_door_facing(WAREHOUSE_HATCH, Vector2i.DOWN, &"DoorToHatch", DOCKS)


# --- The HQ ---------------------------------------------------------------------------------------------

func read_packet(said: PackedStringArray = PackedStringArray()) -> bool:
	return await talk("ContactPacket", ["A man with two sets of books"], said) and await hear_hanne()


## M14 (G7): Hanne by the HQ stove, after the letter; the board offers the warehouse only after her scene.
func hear_hanne() -> bool:
	return await talk("HanneHq", ["I'm going tonight"])


func plan_warehouse(pad: bool = false) -> bool:
	return await open_board() and await plan_note(OP_WAREHOUSE, pad) and await close_screen(board(), pad)


# --- The quay -------------------------------------------------------------------------------------------

## Hanne's tip (the hatch). Ends with the found-hatch flag.
func hanne_tip() -> bool:
	return await talk("Hanne", ["I'm going to bring him home"])


## Records the guards' alert states from now on (GuardAlert.Alert, the highest seen per guard).
func watch_guards() -> void:
	guard_alerts.clear()
	_watching_guards = true


func guards_noticed() -> bool:
	for name: String in guard_alerts:
		if guard_alerts[name] > GuardAlert.Alert.UNAWARE:
			return true
	return false


## Waits (at most `limit_ms`) at the gate for a moment both guards walk away from the crossing (the east-walking
## one past the cargo door, the west-walking one past the gate), then walks the crossing with held keys: up
## through the gate, diagonally up-right, right to the cargo door; turns to it and goes in. False if a guard
## noticed him on the way (then he is left where he is).
func sneak_across(limit_ms: int = 40000) -> bool:
	player().place_at(GATE_WAIT, Vector2i.UP)
	await physics_frames(2)
	var both := guards()
	if both.size() != 2:
		return fail("%d quay guards standing, not two" % both.size())
	var safe := func() -> bool:
		var east: Guard = null
		var west: Guard = null
		for g: Guard in both:
			if g.velocity.x > 1.0:
				east = g
			elif g.velocity.x < -1.0:
				west = g
		return east != null and west != null and east.global_position.x >= 990.0 \
				and west.global_position.x <= 836.0
	if not await wait_until(safe, "a moment both guards walk away from the gate", limit_ms):
		return false
	watch_guards()
	if not await hold_key_until(KEY_W, func() -> bool: return player().global_position.y <= GATE_INSIDE.y,
			"through the gate", 3000):
		return false
	key(KEY_D, true)
	var crossed: bool = await hold_key_until(KEY_W, func() -> bool: return player().global_position.y <= CARGO_DOOR.y + 2.0,
			"up the yard", 5000)
	if crossed and player().global_position.x < CARGO_DOOR.x - 2.0:
		crossed = await wait_until(func() -> bool: return player().global_position.x >= CARGO_DOOR.x - 2.0,
				"across to the cargo door", 3000)
	key(KEY_D, false)
	await physics_frames(1)
	if not crossed:
		return false
	await hold(KEY_W, 6)
	if not await await_target(&"DoorToWarehouse"):
		return false
	if guards_noticed():
		return fail("a guard noticed him on the crossing: %s" % [guard_alerts])
	await press(KEY_E)
	return await wait_until(func() -> bool: return here() == WAREHOUSE and not SceneRouter.is_transitioning(),
			"arriving in the warehouse")


## Feeds on `target` from behind while it walks (its back to Adrian): placed 12 px behind it, then holds feed.
func feed_from_behind(target: Enemy, pad: bool = false) -> bool:
	var going: Vector2 = target.velocity.normalized()
	if going == Vector2.ZERO:
		going = Vector2.RIGHT
	var side := Vector2i(roundi(going.x), roundi(going.y))
	player().place_at(target.global_position - going * 12.0, side)
	await physics_frames(1)
	return await feed_on(target, pad)


## Walks into a guard's sight (in front of it, 40 px) and waits for the alarm.
func get_seen() -> bool:
	var g: Guard = guards()[0]
	var looking := Vector2.from_angle(g.get_sight_cone().global_rotation)
	player().place_at(g.global_position + looking * 40.0, Vector2i(roundi(-looking.x), roundi(-looking.y)))
	var ok: bool = await wait_until(func() -> bool: return not engaged().is_empty(), "the guards to engage", 4000)
	if not ok:
		print("QA_M13 get_seen: guard %s at %s looking %s, player %s, sees %s, alert %s, state %s" % [g.name,
				g.global_position, looking, player().global_position, g.sees(player()), g.get_alert(), g.get_state()])
	return ok


# --- Fighting -------------------------------------------------------------------------------------------

## Fights `target` with real attack chains from `side`'s side until it is defeated (QA M12's chain).
func defeat(target: Enemy, limit_chains: int = 12) -> bool:
	for chain: int in limit_chains:
		if target.is_defeated():
			return true
		await chain_attack(target)
	return target.is_defeated() or fail("%s survived %d chains" % [target.name, limit_chains])


func chain_attack(target: Enemy) -> bool:
	await wait_until(func() -> bool: return not melee().combo.is_swinging(), "the last swing to end", 2000)
	await physics_frames(30)
	var open := func() -> bool:
		return target.is_defeated() or target.get_state() in [S.RECOVER, S.STAGGERED, S.IDLE, S.RETURN]
	await wait_until(open, "%s's punish window" % target.name, 6000)
	var side: Vector2i = Vector2i.RIGHT if player().global_position.x <= target.global_position.x else Vector2i.LEFT
	for step: int in 3:
		if target.is_defeated():
			return true
		if gap(target) > (16.0 if step == 0 else 22.0):  # re-placing mid-chain cancels the running swing (place_at)
			player().place_at(target.global_position - Vector2(side) * 14.0, side)
			await physics_frames(1)
		if not await wait_until(func() -> bool: return melee().combo.step == step, "swing %d" % step, 1000):
			return false
		await physics_frames(4)
		await tap(KEY_ATTACK)
	return await wait_until(func() -> bool: return not melee().combo.is_swinging() or target.is_defeated(),
			"the chain to end", 3000)


## Every enemy standing here, defeated one by one (nearest first).
func defeat_all() -> bool:
	for i: int in 6:
		var left: Array[Enemy] = []
		for each: Node in tree.get_nodes_in_group(Enemy.GROUP):
			if each is Enemy and not (each as Enemy).is_defeated():
				left.append(each as Enemy)
		if left.is_empty():
			return true
		left.sort_custom(func(a: Enemy, b: Enemy) -> bool: return gap(a) < gap(b))
		if not await defeat(left[0]):
			return false
	return fail("enemies still standing after six rounds")


## While true, Adrian takes no damage (the Health component's own invulnerability, a test seam): for the branch
## runs, whose subject is the story, not the fight (the fight itself is QA scenario 4's).
func set_invulnerable(on: bool) -> void:
	player().get_health().set_invulnerable(&"qa_m13", on)


# --- The warehouse --------------------------------------------------------------------------------------

func keepers() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for name: String in ["KeeperWest", "KeeperEast"]:
		var keeper := node(name) as Enemy
		if keeper != null:
			found.append(keeper)
	return found


## Bram at the grate (both keepers down). `threaten` takes the intimidating response.
func open_grate(threaten: bool = false) -> bool:
	# M14 (G11): the threat goes through Bram's clarification beat, and Adrian means it.
	if threaten:
		return await talk("Grate", ["Nobody hears about tonight", "It is."])
	return await talk("Grate", ["Go out by the canal hatch"])


## Ida in the hold, `picks` as the content driver names them.
func talk_ida(picks: Array[String], said: PackedStringArray = PackedStringArray()) -> bool:
	return await talk("Ida", picks, said)


## The pay desk by Senses (Q on, the Senses-only drawer) or, when Ida told, the plain drawer.
func search_pay_desk(by_senses: bool = true) -> bool:
	if by_senses:
		player().place_at((node("Drawer") as Node2D).global_position + Vector2(0, 20), Vector2i.UP)
		if not senses().is_active():
			await press(KEY_SENSES)
			if not senses().is_active():
				return fail("Q did not turn Enhanced Senses on")
		await physics_frames(6)
		var ok: bool = await talk("Drawer", ["You found it first"])
		if senses().is_active():
			await press(KEY_SENSES)
		return ok
	return await talk("DrawerTold", ["You found it first"])


## The Factor: "blackmail", "deceive", "eliminate" or "leave" (the content driver's picks).
func meet_factor(decision: String) -> bool:
	if decision == "leave":
		return await talk("Factor", ["Count your losses"])
	# M14 (G11): each irreversible decision goes through his clarification beat, and Adrian commits.
	var picks: Array = {"blackmail": ["Every buyer's name", "Those are my terms"],
			"deceive": ["Draven sent me", "That's the message"], "eliminate": ["No figure, Factor", "I know."]}[decision]
	var all: Array[String] = ["You can't afford me"]
	for pick: Variant in picks:
		all.append(String(pick))
	if not await talk("Factor", all):
		return false
	if decision != "eliminate":
		return true
	# M14 (R10): the kill is staged after the conversation: a fade, the aftermath behind it, then Adrian's lines
	# (slice_warehouse.dialogue `factor_aftermath`), played to the end here.
	if not await wait_until(func() -> bool: return not present("Factor") and box().is_open(),
			"the fade and the aftermath's lines", 5000):
		return false
	return await converse([])


func plant_ledger() -> bool:
	return await talk("WatchBoxHook", ["Slip the ledger under"])


# --- The night's end ------------------------------------------------------------------------------------

func end_card() -> SliceEndCard:
	return main.get_node_or_null(^"SliceEndCard") as SliceEndCard if main != null else null


## Interact closes the dawn report (the end card may open on top: no wait for the player's control here).
func close_report(pad: bool = false) -> bool:
	await menu_accept(pad)
	return await wait_until(func() -> bool: return not dawn_screen().is_open(), "the dawn report to close")


## On the open end card: "Continue playing" (TITLE false) or "Return to title"; true once it closed.
func card_choose(to_title: bool, pad: bool = false) -> bool:
	var card := end_card()
	if card == null or not card.is_open():
		return fail("the end card is not open")
	if to_title:
		await menu_down(pad)
	if card.get_selected() != (SliceEndCard.Item.TITLE if to_title else SliceEndCard.Item.CONTINUE):
		return fail("the end card's cursor is on %d" % card.get_selected())
	var held: WeakRef = weakref(card)  # "Return to title" frees the card with its Main
	await menu_accept(pad)
	return await wait_until(func() -> bool:
		var still := held.get_ref() as SliceEndCard
		return still == null or not still.is_open(), "the end card to close")


## From dusk at the HQ to the quay and the gate, as far as the warehouse: the packet, the board, the door; then
## `fight` (seen by a guard, both quay guards fought down, the front door) or the hatch (Hanne's tip).
func night_to_warehouse(fight: bool) -> bool:
	if not (await read_packet() and await plan_warehouse() and await hq_to_docks()):
		return false
	if fight:
		set_invulnerable(true)
		return await get_seen() and await defeat_all() and await docks_to_front_door()
	return await hanne_tip() and await docks_to_hatch()


## In the warehouse: both keepers fought down, Bram's grate, Ida (joins, promised), the pay desk by Senses.
func free_and_find(threaten: bool = false) -> bool:
	set_invulnerable(true)
	if not await defeat_all():
		return false
	if not await wait_until(func() -> bool: return present("Grate"), "the grate to open", 2000):
		return false
	if not await open_grate(threaten):
		return false
	var ida_picks: Array[String] = ["I keep a room where the lock"]
	if not threaten:
		ida_picks.append("You have my word.")
	return await talk_ida(ida_picks) and await search_pay_desk(true)


func _on_sfx_played_m13(id: StringName) -> void:
	if id != AudioIds.GUARD_SUSPICIOUS and id != AudioIds.GUARD_ALARMED:
		return
	var glyphs: Dictionary[String, String] = {}
	for each: Node in tree.get_nodes_in_group(Enemy.GROUP):
		if each is Guard:
			glyphs[String(each.name)] = (each as Guard).get_glyph().text
	alert_cues.append([id, glyphs])


func _on_physics_frame_m13() -> void:
	if not _watching_guards:
		return
	for each: Node in tree.get_nodes_in_group(Enemy.GROUP):
		if each is Guard:
			var g := each as Guard
			var level: int = int(g.get_alert())
			if level > int(guard_alerts.get(String(g.name), -1)):
				guard_alerts[String(g.name)] = level
