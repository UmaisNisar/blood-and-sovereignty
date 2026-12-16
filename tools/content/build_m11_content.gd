extends SceneTree
## Builds the M11 family-simulation content (M11 plan F1, agent C): the politics content (the four families,
## their starting relations, the greybox test key figure, the six test family events, the rumours and the
## assessment phrases), the M11 greybox operations and their consequence bundles. Everything here is
## greybox and non-canon except the families' names (Narrative Bible §3); the starting values are GDD
## §12.4.1–12.4.2's proposed profiles. No player-facing text holds a digit (Q-51).
##
## Run: godot --headless --path . -s res://tools/content/build_m11_content.gd, then --import.
## It OVERWRITES the files it writes (PoliticsContent.PATH, OPERATIONS_DIR/op_demo_*.tres for OPERATIONS,
## CONSEQUENCES_DIR/csq_demo_*.tres for its bundles); once one is edited by hand, that file is the source of
## truth. It does not touch the registries: the operation and consequence registries, the flag and choice
## tag registries and the loyalty rules are edited by hand (they hold accepted M5–M10 content).
## An output whose text is unchanged keeps its old bytes.
##
## M13 (plan H5, H10; agent C): the vertical slice's part is built by tools/content/build_m13_slice.gd and written
## here too (its key figure, events, rumours, its `csq_slice_*` bundles and `op_slice_*` operations), so a rerun
## keeps it. D7: every M11 demo event, rumour and operation also gets the slice gate (`Slice.demo_gate()`, "not
## flag_slice_active"), so none is offered or fires in the slice; the demo never sets the flag, so the demo is
## unchanged. The M9 demo operations carry the same gate by hand (they are not built here).

const OPERATIONS_DIR := "res://content/operations/"
const CONSEQUENCES_DIR := "res://content/consequences/"
## Set by the clean and the loud killing; hides the lieutenant's approaches (operation requirements read
## story state only, so the figure's political state can't hide them).
const LIEUTENANT_DEAD := &"flag_demo_lieutenant_dead"
const LIEUTENANT := &"kf_demo_lieutenant"
## Applied by fe_demo_draven_names_lieutenant: clears LIEUTENANT_DEAD once the post is filled again.
const REPLACED := &"csq_demo_lieutenant_replaced"

const Slice := preload("res://tools/content/build_m13_slice.gd")
const PE := PoliticalEffectData.Type
const PC := PoliticalConditionData.Type
const PHRASE := AssessmentPhraseData.Kind

var _failed: bool = false


func _init() -> void:
	_save(_politics_content(), PoliticsContent.PATH)
	var bundles := _consequences()
	bundles.append_array(Slice.consequences())
	for bundle: ConsequenceData in bundles:
		_save(bundle, CONSEQUENCES_DIR + String(bundle.id) + ".tres")
	var operations := _operations()
	for operation: OperationData in operations:
		operation.requirements.append(Slice.demo_gate())
	operations.append_array(Slice.operations())
	for operation: OperationData in operations:
		_save(operation, OPERATIONS_DIR + String(operation.id) + ".tres")
	quit(1 if _failed else 0)


# --- Politics content -----------------------------------------------------------------------------------

func _politics_content() -> PoliticsContent:
	var content := PoliticsContent.new()
	content.families = [
		_family(Politics.VEYR, "House Veyr", [2, 5, 3, 4, 3]),
		_family(Politics.DRAVEN, "House Draven", [5, 2, 2, 3, 3]),
		_family(Politics.MORVANE, "House Morvane", [3, 3, 3, 3, 2]),
		_family(Politics.SABLE, "House Sable", [3, 2, 5, 4, 2]),
	]
	content.start_relations = {
		Politics.pair_key(Politics.VEYR, Politics.DRAVEN): Politics.DISTRUSTFUL,
		Politics.pair_key(Politics.VEYR, Politics.MORVANE): Politics.COOPERATIVE,
		Politics.pair_key(Politics.VEYR, Politics.SABLE): Politics.NEUTRAL,
		Politics.pair_key(Politics.DRAVEN, Politics.MORVANE): Politics.DISTRUSTFUL,
		Politics.pair_key(Politics.DRAVEN, Politics.SABLE): Politics.HOSTILE,
		Politics.pair_key(Politics.MORVANE, Politics.SABLE): Politics.COOPERATIVE,
	}
	var figure := KeyFigureData.new()
	figure.id = LIEUTENANT
	figure.family = Politics.DRAVEN
	figure.title = "the test lieutenant (greybox)"
	figure.supports = {Politics.MILITARY: 1, Politics.STABILITY: 1}
	figure.replacement_delay_nights = 3
	figure.vulnerability_text = "Rules the soldiers below by fear and has grown careless. Few of them would mourn the loss, " \
			+ "and some would say so if asked. (greybox)"
	figure.approaches = [&"op_demo_lieutenant_blackmail", &"op_demo_lieutenant_ambush",
			&"op_demo_lieutenant_turn_soldiers"]
	var figures: Array[KeyFigureData] = [figure]
	figures.append_array(Slice.figures())
	content.figures = figures
	var events := _events()
	for event: FamilyEventData in events:
		event.conditions.append(Slice.demo_gate())
	events.append_array(Slice.events())
	content.events = events
	var rumours := _rumours()
	for rumour: RumourData in rumours:
		rumour.conditions.append(Slice.demo_gate())
	rumours.append_array(Slice.rumours())
	content.rumours = rumours
	content.phrases = _phrases()
	return content


func _family(id: StringName, display_name: String, values: Array[int]) -> FamilyData:
	var family := FamilyData.new()
	family.id = id
	family.display_name = display_name
	var attributes: Dictionary[StringName, int] = {}
	for i: int in Politics.ATTRIBUTES.size():
		attributes[Politics.ATTRIBUTES[i]] = values[i]
	family.start_attributes = attributes
	return family


## One per category (Politics.CATEGORIES), small effects, cooldowns so none fires every dawn.
func _events() -> Array[FamilyEventData]:
	var investigate := _event(&"fe_demo_draven_investigates", Politics.DRAVEN, Politics.INVESTIGATE, 2, 3,
			"House Draven pulls soldiers off their posts to hunt for whoever attacked it.")
	investigate.political_conditions = [_cond(PC.UNSOLVED_ATTACK_ON, Politics.DRAVEN)]
	investigate.effects = [_effect(PE.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", Politics.MILITARY, &"", 1, 1)]
	# The framing proof: framing Morvane for an attack on Draven worsens the pair to hostile, and Draven strikes.
	var retaliate := _event(&"fe_demo_draven_retaliates", Politics.DRAVEN, Politics.RETALIATE, 3, 3,
			"House Draven's soldiers strike at House Morvane in the night. The two houses are close to open war.")
	retaliate.political_conditions = [_cond(PC.RELATION_IN, Politics.DRAVEN, Politics.MORVANE, &"", [Politics.HOSTILE])]
	retaliate.effects = [_effect(PE.DISRUPT_ATTRIBUTE, Politics.MORVANE, &"", Politics.MILITARY, &"", 1, 2)]
	# Shared: violence unites the families (GDD §12.4.2, §12.6 the Butcher).
	var negotiate := _event(&"fe_demo_veyr_sable_close_ranks", &"", Politics.NEGOTIATE, 1, 5,
			"With talk of a killer loose in the city, House Veyr and House Sable quietly agree to look out for each other.")
	negotiate.political_conditions = [
		_cond(PC.REPUTATION_LEVEL_IN, &"", &"", Politics.BUTCHER, [Politics.WHISPERED, Politics.KNOWN]),
		_cond(PC.RELATION_IN, Politics.VEYR, Politics.SABLE, &"", [Politics.NEUTRAL, Politics.DISTRUSTFUL, Politics.HOSTILE]),
	]
	negotiate.effects = [_effect(PE.SHIFT_RELATION, Politics.VEYR, Politics.SABLE, &"", &"", 1)]
	# Fires only in Morvane's succession crisis (its normal events are suspended then).
	var dispute := _event(&"fe_demo_morvane_contenders", Politics.MORVANE, Politics.INTERNAL_DISPUTE, 3, 2,
			"Contenders for the head of House Morvane quarrel openly, and the house's watchers take sides instead of keeping watch.")
	dispute.during_succession = true
	dispute.political_conditions = [
		_cond(PC.HEAD_STATE_IN, Politics.MORVANE, &"", &"", [Politics.HEAD_SUCCESSION]),
		_negated(_cond(PC.ATTRIBUTE_AT_LEAST, Politics.MORVANE, &"", Politics.STABILITY, [], 2)),  # Stability at most 1.
	]
	dispute.effects = [_effect(PE.DISRUPT_ATTRIBUTE, Politics.MORVANE, &"", Politics.INTELLIGENCE, &"", 1, 2)]
	# Stability at most two below its start, so a pending disruption can't carry it past the start once it ends.
	var recover := _event(&"fe_demo_draven_recovers", Politics.DRAVEN, Politics.RECOVER, 1, 4,
			"House Draven spends freely to buy back its soldiers' loyalty.")
	recover.political_conditions = [
		_cond(PC.ATTRIBUTE_AT_LEAST, Politics.DRAVEN, &"", Politics.RESOURCES, [], 3),
		_negated(_cond(PC.ATTRIBUTE_AT_LEAST, Politics.DRAVEN, &"", Politics.STABILITY, [], 2)),  # Stability at most 1.
	]
	recover.effects = [_effect(PE.CHANGE_ATTRIBUTE, Politics.DRAVEN, &"", Politics.STABILITY, &"", 1)]
	var react := _event(&"fe_demo_sable_takes_notice", Politics.SABLE, Politics.REACT, 2, 5,
			"House Sable's informants start asking around the docks about whoever keeps the houses awake at night.")
	react.political_conditions = [
		_cond(PC.NOTORIETY_AT_LEAST, &"", &"", &"", [], 20),
		_cond(PC.STANDING_IN, Politics.SABLE, &"", &"", [Politics.UNAWARE]),
	]
	react.effects = [_effect(PE.SET_STANDING, Politics.SABLE, &"", &"", Politics.WATCHFUL)]
	# Once the killed lieutenant's post is filled again, the replacement can be approached: its consequence
	# clears the flag that hid the approaches (story effects only). It can't repeat until the next killing.
	var refilled := _event(&"fe_demo_draven_names_lieutenant", Politics.DRAVEN, Politics.RECOVER, 4, 1,
			"House Draven names a new lieutenant to the post left empty, and the soldiers have someone to fear again.")
	refilled.conditions = [_flag(LIEUTENANT_DEAD)]
	refilled.political_conditions = [_cond(PC.FIGURE_STATE_IN, &"", &"", LIEUTENANT, [Politics.FIGURE_PRESENT])]
	refilled.consequence = REPLACED
	return [investigate, retaliate, negotiate, dispute, recover, react, refilled]


func _event(id: StringName, family: StringName, category: StringName, priority: int, cooldown: int,
		text: String) -> FamilyEventData:
	var event := FamilyEventData.new()
	event.id = id
	event.family = family
	event.category = category
	event.priority = priority
	event.cooldown_nights = cooldown
	event.report_text = text
	return event


## One per reputation at whispered and at known, one per Civilian Harm band above none. Stronger news wins.
func _rumours() -> Array[RumourData]:
	var rumours: Array[RumourData] = []
	var lines: Dictionary[StringName, Array] = {
		Politics.GHOST: ["Some on the quay say a stranger comes and goes and no one ever sees a face.",
				"In the docks they say no one sees him come or go."],
		Politics.DIPLOMAT: ["A few say there is someone in the city who keeps their word, even to the houses.",
				"Everyone has heard of the stranger who makes deals with the houses, and keeps them."],
		Politics.BUTCHER: ["There is talk of a killer the houses cannot catch, and of blood left in the street.",
				"People bolt their doors at dusk and speak of the Butcher in whispers."],
		Politics.ARCHITECT: ["Some wonder whether the houses' quarrels are entirely their own.",
				"They say every feud between the houses has the same hand behind it."],
	}
	for reputation: StringName in Politics.REPUTATIONS:
		rumours.append(_rumour(StringName("rm_demo_%s_whispered" % reputation), 10, lines[reputation][0],
				_cond(PC.REPUTATION_LEVEL_IN, &"", &"", reputation, [Politics.WHISPERED])))
		rumours.append(_rumour(StringName("rm_demo_%s_known" % reputation), 30, lines[reputation][1],
				_cond(PC.REPUTATION_LEVEL_IN, &"", &"", reputation, [Politics.KNOWN])))
	rumours.append(_rumour(&"rm_demo_harm_noticed", 25,
			"People on the street talk about a bystander who was hurt, and about who was to blame.",
			_cond(PC.HARM_BAND_IN, &"", &"", &"", [Politics.HARM_NOTICED])))
	rumours.append(_rumour(&"rm_demo_harm_feared", 40,
			"Families keep their children in after dark, and strangers are watched with fear.",
			_cond(PC.HARM_BAND_IN, &"", &"", &"", [Politics.HARM_FEARED])))
	rumours.append(_rumour(&"rm_demo_harm_infamous", 50,
			"The city counts the stranger's victims aloud, and the houses make sure it never stops.",
			_cond(PC.HARM_BAND_IN, &"", &"", &"", [Politics.HARM_INFAMOUS])))
	return rumours


func _rumour(id: StringName, priority: int, text: String, condition: PoliticalConditionData) -> RumourData:
	var rumour := RumourData.new()
	rumour.id = id
	rumour.priority = priority
	rumour.cooldown_nights = 3
	rumour.text = text
	rumour.political_conditions = [condition]
	return rumour


## GDD §12.4.8: specific at reliable and excellent, vague at limited (empty: that fact is simply unknown).
## Vague is never wrong. Military follows the GDD's table.
func _phrases() -> Array[AssessmentPhraseData]:
	var phrases: Array[AssessmentPhraseData] = []
	var attributes: Dictionary[StringName, Array] = {
		Politics.MILITARY: [
			["{family} has almost no fighters left.", "{family} seems weakened."],
			["{family}'s garrison is severely weakened.", "{family} seems weakened."],
			["{family}'s forces are stretched thin.", "No clear word on {family}'s strength."],
			["{family}'s garrison is holding steady.", "No clear word on {family}'s strength."],
			["{family}'s forces are strong.", "{family} seems strong."],
			["{family}'s army is at full strength and spoiling for a fight.", "{family} seems strong."]],
		Politics.INFLUENCE: [
			["{family} has lost its hold on the city's institutions.", "{family}'s word seems to count for little."],
			["Few in the council or the watch still answer to {family}.", "{family}'s word seems to count for little."],
			["{family} has a few friends among the city's officials.", "No clear word on {family}'s reach."],
			["{family} holds a fair share of the city's officials.", "No clear word on {family}'s reach."],
			["{family}'s word carries weight in the council and the watch.", "{family} seems well connected."],
			["{family} still dominates the city council.", "{family} seems well connected."]],
		Politics.INTELLIGENCE: [
			["{family} has no eyes left in the city.", "{family} seems to know little of what happens."],
			["{family}'s informants are few and poorly placed.", "{family} seems to know little of what happens."],
			["{family} hears some of what is said in the city.", ""],
			["{family} has a steady net of informants.", ""],
			["{family} has several informants across the city.", "{family} seems to hear a great deal."],
			["Little happens in the city that {family} does not hear of.", "{family} seems to hear a great deal."]],
		Politics.RESOURCES: [
			["{family}'s coffers and stores are empty.", "{family} seems short of everything."],
			["{family} is struggling to pay its people.", "{family} seems short of everything."],
			["{family}'s money and stores are running low.", ""],
			["{family} has enough to get by.", ""],
			["{family} is wealthy and well stocked.", "{family} seems to want for nothing."],
			["{family} has money and supplies to spare.", "{family} seems to want for nothing."]],
		Politics.STABILITY: [
			["{family}'s leadership is on the verge of fracture.", "{family} seems divided."],
			["{family}'s people quarrel openly over who to follow.", "{family} seems divided."],
			["{family} is uneasy, and loyalties are being questioned.", ""],
			["{family} holds together.", ""],
			["{family} stands firmly behind its head.", "{family} seems united."],
			["{family} is wholly loyal to its head.", "{family} seems united."]],
	}
	for attribute: StringName in Politics.ATTRIBUTES:
		for value: int in Politics.ATTRIBUTE_MAX + 1:
			var pair: Array = attributes[attribute][value]
			phrases.append(_phrase(PHRASE.ATTRIBUTE, attribute, pair[0], pair[1], value))
	var bad_blood := "There is talk of bad blood between {family} and {other}."
	for entry: Array in [
		[PHRASE.RELATION, Politics.ALLIED, "{family} and {other} stand together as allies.", "{family} and {other} are said to be close."],
		[PHRASE.RELATION, Politics.COOPERATIVE, "{family} and {other} work together.", "{family} and {other} are said to be on good terms."],
		[PHRASE.RELATION, Politics.NEUTRAL, "{family} and {other} keep out of each other's way.", ""],
		[PHRASE.RELATION, Politics.DISTRUSTFUL, "{family} and {other} distrust each other.", bad_blood],
		[PHRASE.RELATION, Politics.HOSTILE, "{family} and {other} are close to open conflict.", bad_blood],
		[PHRASE.CRISIS, Politics.SUCCESSION, "{family} has lost its head, and contenders fight over the seat.", "{family} seems to be without a leader."],
		[PHRASE.CRISIS, Politics.LEADERSHIP_OVERTHROWN, "{family}'s old leadership has been overthrown.", "Something has changed at the top of {family}."],
		[PHRASE.CRISIS, Politics.CIVIL_WAR, "{family} is at war with itself.", "{family} seems torn."],
		[PHRASE.CRISIS, Politics.LOST_TERRITORY, "{family} has lost ground in its own district.", "{family}'s district seems less its own."],
		[PHRASE.CRISIS, Politics.FRAGMENTED_MILITARY, "{family}'s fighters are scattered and cannot hold a full front.", "{family} seems weakened."],
		[PHRASE.CRISIS, Politics.ISOLATED, "{family} has no friends left among the other houses.", "{family} seems alone."],
		[PHRASE.CRISIS, Politics.PARALYSED, "{family} is reeling and cannot act for now.", "{family} seems quiet."],
		[PHRASE.STANDING, Politics.UNAWARE, "{family} does not know you exist.", ""],
		[PHRASE.STANDING, Politics.WATCHFUL, "{family} is watching for whoever is working against the houses.", "{family} seems to have taken notice."],
		[PHRASE.STANDING, Politics.STANDING_HOSTILE, "{family} wants you found and stopped.", "{family} seems to be looking for you."],
		[PHRASE.STANDING, Politics.AT_WAR, "{family} is at war with you.", "{family} seems to be hunting you."],
		[PHRASE.STANDING, Politics.COURTED, "{family} is open to an understanding with you.", "{family} seems willing to talk."],
		[PHRASE.STANDING, Politics.STANDING_ALLIED, "{family} stands with you, in secret.", "{family} seems to be on your side."],
		[PHRASE.STANDING, Politics.COERCED, "{family} does what you ask, for now, because of what you hold.", "{family} seems wary of crossing you."],
		[PHRASE.REACTION, Politics.INVESTIGATE, "{family} is likely to look into what has been done to it.", ""],
		[PHRASE.REACTION, Politics.RETALIATE, "{family} is likely to strike back at whoever it blames.", ""],
		[PHRASE.REACTION, Politics.NEGOTIATE, "{family} is likely to seek an understanding with another house.", ""],
		[PHRASE.REACTION, Politics.INTERNAL_DISPUTE, "{family} is likely to turn on its own.", ""],
		[PHRASE.REACTION, Politics.RECOVER, "{family} is likely to spend on rebuilding what it has lost.", ""],
		[PHRASE.REACTION, Politics.REACT, "{family} is likely to move against you.", ""],
		[PHRASE.HEAD, Politics.HEAD_PRESENT, "{family}'s head holds the house.", ""],
		[PHRASE.HEAD, Politics.HEAD_SUCCESSION, "{family} has no head, and the seat is contested.", "{family} seems leaderless."],
	]:
		phrases.append(_phrase(entry[0], entry[1], entry[2], entry[3]))
	return phrases


func _phrase(kind: AssessmentPhraseData.Kind, key: StringName, specific: String, vague: String,
		value: int = 0) -> AssessmentPhraseData:
	var phrase := AssessmentPhraseData.new()
	phrase.kind = kind
	phrase.key = key
	phrase.value = value
	phrase.specific = specific
	phrase.vague = vague
	return phrase


# --- Consequences ---------------------------------------------------------------------------------------

## Political parts are queued when the outcome applies and applied at dawn (M11 plan F3, F4). No bundle
## targets ordinary innocents or uses them as leverage (GDD §12.2, Q-42); the loud killing's harm is reckless.
func _consequences() -> Array[ConsequenceData]:
	var loud_harm := HarmEventData.new()
	loud_harm.severity = HarmEventData.Severity.MINOR
	loud_harm.intent = HarmEventData.Intent.RECKLESS
	loud_harm.note = "A passer-by hurt when the ambush on the test lieutenant turned loud (greybox)."
	return [
		_bundle(&"csq_demo_draven_watched", [_effect(PE.RECORD_INTEL, Politics.DRAVEN),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.GHOST, &"", 1)]),
		_bundle(&"csq_demo_draven_glimpsed", [_effect(PE.RECORD_INTEL, Politics.DRAVEN)]),
		_bundle(&"csq_demo_lieutenant_soldiers_turned", [
				_effect(PE.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", Politics.STABILITY, &"", 1, 3),
				_effect(PE.SHIFT_RELATION, Politics.DRAVEN, Politics.SABLE, &"", &"", 1),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.DIPLOMAT, &"", 2)]),
		_bundle(&"csq_demo_lieutenant_soldiers_wavered", [
				_effect(PE.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", Politics.STABILITY, &"", 1, 1),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.DIPLOMAT, &"", 1)]),
		_bundle(&"csq_demo_lieutenant_compromised", [_effect(PE.COMPROMISE_FIGURE, &"", &"", LIEUTENANT),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.ARCHITECT, &"", 2)]),
		# Q-61: traced at a later dawn when the victim's Intelligence + exposure >= 6. Draven 2 + 3: it stays unsolved.
		_bundle(&"csq_demo_lieutenant_killed_clean", [_effect(PE.REMOVE_FIGURE, &"", &"", LIEUTENANT),
				_effect(PE.RECORD_ATTACK, Politics.DRAVEN, &"", &"", Politics.BY_UNKNOWN, 3),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.GHOST, &"", 2)], [_story_flag(LIEUTENANT_DEAD)]),
		_bundle(&"csq_demo_lieutenant_killed_loud", [_effect(PE.REMOVE_FIGURE, &"", &"", LIEUTENANT),
				_effect(PE.RECORD_ATTACK, Politics.DRAVEN, &"", &"", Politics.BY_ADRIAN, 0),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.BUTCHER, &"", 2)], [_story_flag(LIEUTENANT_DEAD)], [loud_harm]),
		_bundle(&"csq_demo_lieutenant_ambush_failed", [
				_effect(PE.RECORD_ATTACK, Politics.DRAVEN, &"", &"", Politics.BY_ADRIAN, 0),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.BUTCHER, &"", 1)]),
		# Draven 2 + exposure 3 is short of 6: Morvane keeps the blame.
		_bundle(&"csq_demo_frame_morvane", [
				_effect(PE.RECORD_ATTACK, Politics.DRAVEN, Politics.MORVANE, &"", Politics.BY_FRAMED, 3),
				_effect(PE.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", Politics.RESOURCES, &"", 1, 2),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.ARCHITECT, &"", 2)]),
		# Draven 2 + exposure 4 reaches 6: the sloppy frame is traced to Adrian at a later dawn.
		_bundle(&"csq_demo_frame_morvane_sloppy", [
				_effect(PE.RECORD_ATTACK, Politics.DRAVEN, Politics.MORVANE, &"", Politics.BY_FRAMED, 4),
				_effect(PE.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", Politics.RESOURCES, &"", 1, 2),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.ARCHITECT, &"", 1)]),
		# Morvane 3 + exposure 3 reaches 6: the truth comes out at a later dawn.
		_bundle(&"csq_demo_morvane_head_struck", [_effect(PE.REMOVE_HEAD, Politics.MORVANE),
				_effect(PE.RECORD_ATTACK, Politics.MORVANE, &"", &"", Politics.BY_UNKNOWN, 3),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.GHOST, &"", 2)]),
		_bundle(REPLACED, [], [_story_effect(StoryEffectData.Type.CLEAR_FLAG, LIEUTENANT_DEAD)]),
		_bundle(&"csq_demo_morvane_head_wounded", [
				_effect(PE.DISRUPT_ATTRIBUTE, Politics.MORVANE, &"", Politics.STABILITY, &"", 1, 2),
				_effect(PE.RECORD_ATTACK, Politics.MORVANE, &"", &"", Politics.BY_ADRIAN, 0),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.BUTCHER, &"", 1)]),
	]


func _bundle(id: StringName, effects: Array[PoliticalEffectData], story: Array[StoryEffectData] = [],
		harm: Array[HarmEventData] = []) -> ConsequenceData:
	var bundle := ConsequenceData.new()
	bundle.id = id
	bundle.political_effects = effects
	bundle.story_effects = story
	bundle.harm = harm
	return bundle


func _story_flag(flag: StringName) -> StoryEffectData:
	return _story_effect(StoryEffectData.Type.SET_FLAG, flag)


func _story_effect(type: StoryEffectData.Type, flag: StringName) -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = flag
	return effect


func _flag(flag: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = flag
	return condition


func _effect(type: PoliticalEffectData.Type, family: StringName, other: StringName = &"", subject: StringName = &"",
		value: StringName = &"", amount: int = 0, nights: int = 0) -> PoliticalEffectData:
	var effect := PoliticalEffectData.new()
	effect.type = type
	effect.family = family
	effect.other = other
	effect.subject = subject
	effect.value = value
	effect.amount = amount
	effect.nights = nights
	return effect


func _cond(type: PoliticalConditionData.Type, family: StringName, other: StringName = &"", subject: StringName = &"",
		values: Array[StringName] = [], amount: int = 0) -> PoliticalConditionData:
	var condition := PoliticalConditionData.new()
	condition.type = type
	condition.family = family
	condition.other = other
	condition.subject = subject
	condition.values = values
	condition.amount = amount
	return condition


## `condition` inverted: "at most n" is a negated ATTRIBUTE_AT_LEAST n + 1.
func _negated(condition: PoliticalConditionData) -> PoliticalConditionData:
	condition.negate = true
	return condition


# --- Operations -----------------------------------------------------------------------------------------

## All T5 assignments (GDD §12.3: political operations are mostly assignments). Titles end "(greybox)".
func _operations() -> Array[OperationData]:
	var alive: Array[ConditionData] = [_not_flag(LIEUTENANT_DEAD)]
	var watch := _assignment(&"op_demo_watch_draven", "Watch House Draven (greybox)", &"watch", 2, true,
			"Whoever goes watches the barracks through the night and learns how House Draven really stands.", [
		_outcome(OperationResult.SUCCESS, "{who} watched House Draven's barracks all night. For a few nights you will know the house well.",
				&"csq_demo_draven_watched"),
		_outcome(OperationResult.PARTIAL, "{who} saw enough of House Draven's barracks to be sure of a few things.",
				&"csq_demo_draven_glimpsed"),
		_outcome(OperationResult.FAILURE, "{who} was seen near the barracks and had to leave before learning anything.",
				&"", 5),
	])
	var turn := _assignment(&"op_demo_lieutenant_turn_soldiers", "Turn the lieutenant's soldiers (greybox)", &"negotiate", 2,
			false, "Whoever goes talks with the soldiers who serve the test lieutenant of House Draven, and gives them "
			+ "reasons to stop obeying.", [
		_outcome(OperationResult.SUCCESS, "{who} talked long with the lieutenant's soldiers. They no longer trust their "
				+ "commander, and some have made peace with the dock crews they were sent to bully.",
				&"csq_demo_lieutenant_soldiers_turned"),
		_outcome(OperationResult.PARTIAL, "{who} found a few soldiers willing to listen. The lieutenant's grip loosens for a night.",
				&"csq_demo_lieutenant_soldiers_wavered"),
		_outcome(OperationResult.FAILURE, "The lieutenant's soldiers would not listen, and one of them reported {who} for asking.",
				&"", 5),
	], alive)
	var blackmail := _assignment(&"op_demo_lieutenant_blackmail", "Blackmail the lieutenant (greybox)", &"blackmail", 3,
			false, "Whoever goes gathers proof of what the test lieutenant of House Draven would rather keep hidden, and "
			+ "lets the lieutenant know who holds it.", [
		_outcome(OperationResult.SUCCESS, "{who} came back with proof the lieutenant cannot afford to have shown. "
				+ "From now on the lieutenant will do as asked.", &"csq_demo_lieutenant_compromised"),
		_outcome(OperationResult.PARTIAL, "{who} found the shape of a secret, but not yet the proof."),
		_outcome(OperationResult.FAILURE, "{who} asked the wrong person about the lieutenant, and the barracks heard of it.",
				&"", 5),
	], alive)
	var ambush := _assignment(&"op_demo_lieutenant_ambush", "Ambush the lieutenant (greybox)", &"ambush", 3, false,
			"Whoever goes waits for the test lieutenant of House Draven on the road back to the barracks. Done quietly, "
			+ "no one will know who did it.", [
		_outcome(OperationResult.SUCCESS, "The lieutenant did not come back to the barracks, and no one saw who waited on the road.",
				&"csq_demo_lieutenant_killed_clean"),
		_outcome(OperationResult.PARTIAL, "{who} brought the lieutenant down, but loudly. A passer-by was hurt in the "
				+ "struggle, and the street knows whose people did it.", &"csq_demo_lieutenant_killed_loud", 10),
		_outcome(OperationResult.FAILURE, "The lieutenant's guards drove {who} off the road and saw enough to know who sent them.",
				&"csq_demo_lieutenant_ambush_failed", 10),
	], alive)
	var frame := _assignment(&"op_demo_frame_morvane", "Frame House Morvane (greybox)", &"plant", 3, false,
			"Whoever goes spoils a House Draven supply cellar and leaves House Morvane's marks behind, so that Draven "
			+ "blames Morvane.", [
		_outcome(OperationResult.SUCCESS, "A House Draven supply cellar was spoiled in the night, and everything left "
				+ "behind points to House Morvane.", &"csq_demo_frame_morvane"),
		_outcome(OperationResult.PARTIAL, "{who} spoiled the cellar but left the false marks in a hurry. House Draven "
				+ "may not believe them for long.", &"csq_demo_frame_morvane_sloppy"),
		_outcome(OperationResult.FAILURE, "{who} was disturbed in the cellar and left with nothing done.", &"", 5),
	])
	var strike := _assignment(&"op_demo_strike_morvane_head", "Strike at the head of House Morvane (greybox)",
			&"eliminate", 4, false, "Whoever goes tries to reach the head of House Morvane and end their rule. The house "
			+ "will not fall, but it will fight over who leads it.", [
		_outcome(OperationResult.SUCCESS, "The head of House Morvane is dead. No one saw who did it, and the house is "
				+ "already quarrelling over who leads it next.", &"csq_demo_morvane_head_struck"),
		_outcome(OperationResult.PARTIAL, "{who} reached the head of House Morvane but could not finish it, and was "
				+ "seen getting away.", &"csq_demo_morvane_head_wounded", 10),
		_outcome(OperationResult.FAILURE, "{who} never got close to the head of House Morvane, and the house has "
				+ "doubled its watch.", &"", 10),
	])
	return [watch, turn, blackmail, ambush, frame, strike]


func _assignment(id: StringName, title: String, objective: StringName, difficulty: int, repeatable: bool,
		briefing: String, outcomes: Array[OutcomeData], requirements: Array[ConditionData] = []) -> OperationData:
	var operation := OperationData.new()
	operation.id = id
	operation.title = title
	operation.briefing = briefing
	operation.template = OperationData.Template.ASSIGNMENT
	operation.objective = objective
	operation.difficulty = difficulty
	operation.repeatable = repeatable
	operation.requirements = requirements.duplicate()  # Its own list: the slice gate is appended per operation.
	operation.outcomes = outcomes
	return operation


func _outcome(result: StringName, text: String, consequence: StringName = &"", notoriety: int = 0) -> OutcomeData:
	var outcome := OutcomeData.new()
	outcome.result = result
	outcome.report_text = text
	outcome.consequence = consequence
	outcome.notoriety = notoriety
	return outcome


func _not_flag(flag: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = ConditionData.Type.FLAG_SET
	condition.subject = flag
	condition.negate = true
	return condition


# --- Saving ---------------------------------------------------------------------------------------------

func _save(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var old: PackedByteArray = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		printerr("BUILD_M11_CONTENT: save %s: %s" % [path, error_string(err)])
		_failed = true
	elif not old.is_empty() and _without_ids(old) == _without_ids(FileAccess.get_file_as_bytes(path)):
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(old)
		file.close()
		print("unchanged ", path)
	else:
		print("saved ", path)


## Sub-resource ids and the file's uid are generated per save; the content is everything else.
func _without_ids(bytes: PackedByteArray) -> String:
	var ids := RegEx.create_from_string("(uid=\"uid://[a-z0-9]+\"|\"Resource_[A-Za-z0-9]+\"|\"[0-9]+_[a-z0-9]+\")")
	return ids.sub(bytes.get_string_from_utf8(), "", true)
