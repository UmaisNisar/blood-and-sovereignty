extends RefCounted
## M14 §4G (F5): the city layer of the slice's world (tools/world/build_slice.gd LAYERS): what makes Adrian's growing
## influence visible on the Lowtown quay on nights 2+ (owner brief OB-2026-11-11 gameplay fun §6). Everything here is
## `[PROPOSED]`; the lines are content/dialogue/slice_contacts.dialogue. Made with (builder, slice); apply(location_id,
## location) adds nodes through the slice helpers. Only the quay has city content; the HQ and the warehouse have none.
##
## - **Contacts:** a hook at Hanne's net pile ("Ask a favour": she opens the seamen's mission as Adrian's safehouse, or
##   declines after a threat) and one beside Bram ("Ask Bram": he offers to count Sable's lighters). Each is present
##   from the dusk after the slice's dawn, once the captives are home, until it has been answered.
## - **The safehouse:** the mission's door ("Go in": the back room) while the mission is Adrian's
##   (flag_contact_hanne_mission, the same condition as Headquarters.safehouses()).
## - **Family agents:** after the Factor's death two of Sable's men watch the chandler's door (Adrian's own); after a
##   frame that was seen, two more question Draven's watch box. Figures with a "Watch" hook; no combat, no dialogue of
##   their own. They stand where nothing walks (clear of the townsfolk's routines and the guards' yard).

const Builder := preload("res://tools/world/build_demo.gd")
const Slice := preload("res://tools/world/build_slice.gd")
const Docks := preload("res://tools/world/build_slice_docks.gd")
const DIALOGUE := "res://content/dialogue/slice_contacts.dialogue"
const TITLES: Array[String] = ["hanne_favour", "bram_favour", "mission_room", "sable_watchers", "sable_at_watch_box"]
const QUEST := &"quest_slice_factors_books"

## Points of use (location coordinates): at Hanne's net pile, to Bram's right, before the mission's door.
const HANNE_FAVOUR := Docks.HANNE + Vector2(-20, 10)
const BRAM_FAVOUR := Docks.BRAM + Vector2(18, 4)
const MISSION_ROOM := Docks.MISSION_DOOR + Vector2(0, 14)
## Sable's watchers across from the chandler's door, and at Draven's watch box (feet), each pair with its hook.
const WATCHERS: Array[Vector2] = [Vector2(56, 196), Vector2(74, 199)]
const WATCHERS_USE := Vector2(65, 206)
const BOX_WATCHERS: Array[Vector2] = [Vector2(612, 152), Vector2(668, 154)]
const BOX_WATCHERS_USE := Vector2(684, 160)

const ASK_VERB := "Ask a favour"
const ASK_BRAM_VERB := "Ask Bram"
const GO_IN_VERB := "Go in"
const WATCH_VERB := "Watch"

var _b: Builder
var _s: Slice
var _dialogue: Resource = null


func _init(builder: Builder, slice: Slice) -> void:
	_b = builder
	_s = slice


func apply(location_id: StringName, _location: Location) -> void:
	if location_id != Slice.DOCKS:
		return
	if not _load_dialogue():
		return
	var hanne := _hook(HANNE_FAVOUR, &"char_slice_hanne", "hanne_favour", ASK_VERB, "HanneFavour")
	_s.presence(hanne, _with(_after_dawn(), [_s.flag(&"flag_contact_hanne_mission", true),
			_s.flag(&"flag_contact_hanne_refused", true)]))
	var bram := _hook(BRAM_FAVOUR, &"char_slice_bram", "bram_favour", ASK_BRAM_VERB, "BramFavour")
	_s.presence(bram, _with(_after_dawn(), [_s.flag(&"flag_contact_bram_counts", true),
			_choice(&"threatened_innocent", true)]))
	var room := _hook(MISSION_ROOM, &"char_adrian", "mission_room", GO_IN_VERB, "MissionRoom")
	_s.presence(room, [_s.flag(&"flag_slice_active"), _s.flag(&"flag_contact_hanne_mission")])
	_pair(WATCHERS, WATCHERS_USE, "sable_watchers", "SableWatchers",
			[_s.flag(&"flag_slice_dawn_passed"), _outcome([&"eliminate"])])
	_pair(BOX_WATCHERS, BOX_WATCHERS_USE, "sable_at_watch_box", "SableAtWatchBox",
			[_s.flag(&"flag_slice_dawn_passed"), _outcome([&"frame"]), _s.flag(&"flag_slice_frame_seen")])


func _load_dialogue() -> bool:
	_dialogue = load(DIALOGUE) if ResourceLoader.exists(DIALOGUE) else null
	if _dialogue == null:
		_b._fail("city layer: no dialogue %s" % DIALOGUE)
		return false
	var cues: Variant = _dialogue.get(&"cues")  # the addon's titles (DialogueResource.cues)
	for title: String in TITLES:
		if not cues is Dictionary or not (cues as Dictionary).has(title):
			_b._fail("city layer: no title '%s' in %s" % [title, DIALOGUE])
			return false
	return true


## An NpcHook on this layer's dialogue (Slice.hook reads only the slice's own three files).
func _hook(pos: Vector2, character_id: StringName, start: String, verb: String, node_name: String,
		parent: Node = null) -> Area2D:
	var made := _b._component(Slice.NPC_HOOK_SCRIPT)
	made.set(&"verb", verb)
	made.set(&"character_id", character_id)
	made.set(&"dialogue", _dialogue)
	made.set(&"dialogue_start", start)
	made.position = pos
	made.collision_layer = Builder.INTERACT_LAYER
	made.collision_mask = 0
	_b._add(parent if parent != null else _b._sorted, made, node_name)
	_b._shape(made, Rect2(-8.0, -5.0, 16.0, 10.0))
	return made


## Two of Sable's crew (figures: idle, no collision, no feeding) and a "Watch" hook, all under one presence.
func _pair(feet: Array[Vector2], use: Vector2, start: String, node_name: String,
		conditions: Array[ConditionData]) -> void:
	var group := Node2D.new()
	_b._add(_b._sorted, group, node_name)
	group.y_sort_enabled = true
	for i: int in feet.size():
		_s.figure(feet[i], &"sable_crew", "%s%d" % [node_name, i + 1], group)
	_hook(use, &"char_adrian", start, WATCH_VERB, "%sHook" % node_name, group)
	var all: Array[ConditionData] = [_s.flag(&"flag_slice_active")]
	all.append_array(conditions)
	_s.presence(group, all)


## From the dusk after the slice's dawn, once the captives are home (fresh conditions each call).
func _after_dawn() -> Array[ConditionData]:
	return [_s.flag(&"flag_slice_active"), _s.flag(&"flag_slice_dawn_passed"), _s.flag(&"flag_slice_captives_freed")]


func _outcome(values: Array[StringName]) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.QUEST_OUTCOME_IN
	condition.subject = QUEST
	condition.values = values
	return condition


func _choice(tag: StringName, negate: bool = false) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.CHOICE_RECORDED
	condition.subject = tag
	condition.negate = negate
	return condition


static func _with(base: Array[ConditionData], more: Array[ConditionData]) -> Array[ConditionData]:
	var all: Array[ConditionData] = base.duplicate()
	all.append_array(more)
	return all
