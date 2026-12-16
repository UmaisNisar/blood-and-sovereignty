extends RefCounted
## The vertical slice's part of the content build (M13 plan H5, H10; agent C), called by
## tools/content/build_m11_content.gd so one run writes all political content: Sable's economic operator (the
## key figure `kf_slice_factor`), its three approach operations, the four Sable events and the calm fallback that
## marks a dawn, the four rumours, and every `csq_slice_*` bundle (story-only ones too, so the slice's
## consequences live in one place). Design: docs/quests/quest_slice_factors_books.md, "Content contract (ids)",
## with the lead's decisions in the M13 plan (H10). Everything here is `[PROPOSED]` for the owner's M14 review;
## titles carry no "(greybox)" (H5). No player-facing text holds a digit (Q-51).
##
## D7: the slice's events (priority 10) and rumours (priority 60) outrank every M11 demo one, and the demo ones are
## also gated off in the slice (`demo_gate()`, applied by the M11 builder): the demo never sets `flag_slice_active`,
## so without it the demo behaves exactly as before.

const QUEST := &"quest_slice_factors_books"
const FACTOR := &"kf_slice_factor"
const SLICE_ACTIVE := &"flag_slice_active"
## Set by New Game; cleared once the captives are out or a dawn has passed. The HQ bed reads it (M13 plan H3).
const WORK_PENDING := &"flag_slice_work_pending"
## M14 (G7, the warehouse motive): set by New Game, cleared by Hanne's scene at the HQ (`csq_slice_briefed`) or by
## freeing the captives. While it is set the board doesn't offer the warehouse and Hanne waits at the HQ (a dawn
## doesn't clear it: she is still there the next dusk), so the motive comes before the plan. A pending flag rather than
## a "briefed" one, so a save from before M14 (which never set it) plans as before.
const BRIEFING_PENDING := &"flag_slice_briefing_pending"
## Set by Hanne's scene at the HQ: the quay Hanne then greets Adrian as someone she has already spoken to.
## M14 (G7, guidance): the quest's first step, so the objective notice and the journal point to Hanne from New Game.
## Done by her scene or by freeing the captives; also by the ledger and every method bundle, so a save from before
## the objective existed (quest already active, step never done) still completes.
const HEAR_HANNE := &"obj_slice_hear_hanne"
const HEARD_HANNE := &"flag_slice_heard_hanne"
const DAWN_PASSED := &"flag_slice_dawn_passed"
const CAPTIVES_FREED := &"flag_slice_captives_freed"
const LEDGER := &"item_slice_ledger"
const DAWN_MARKER := &"csq_slice_dawn_marker"
const OUTCOMES: Array[StringName] = [&"blackmail", &"frame", &"eliminate"]
## Events above every M11 demo event (at most 4); rumours above every demo rumour (at most 50).
const EVENT_PRIORITY := 10
const RUMOUR_PRIORITY := 60

const PE := PoliticalEffectData.Type
const PC := PoliticalConditionData.Type
const SE := StoryEffectData.Type
const CD := ConditionData.Type


## D7: what the M11 builder adds to every demo operation's requirements and every demo event's and rumour's
## story conditions: "not in the slice". A new resource each call (a resource is saved once per owner).
static func demo_gate() -> ConditionData:
	return _flag(SLICE_ACTIVE, true)


# --- Politics -------------------------------------------------------------------------------------------

static func figures() -> Array[KeyFigureData]:
	var figure := KeyFigureData.new()
	figure.id = FACTOR
	figure.family = Politics.SABLE
	figure.title = "the Factor of House Sable"
	figure.supports = {Politics.RESOURCES: 2}
	figure.replacement_delay_nights = 4
	figure.vulnerability_text = "He can't bring himself to burn a record. He would rather be bought than ruined."
	figure.approaches = [&"op_slice_warehouse", &"op_slice_factor_squeeze", &"op_slice_factor_removal"]
	return [figure]


## One Sable event per method (field 12), each once only, each marking the dawn; and a shared fallback that marks
## a slice dawn nothing else marked (no operation planned, no method used), so the end of the slice needs only a
## dawn (field 14).
static func events() -> Array[FamilyEventData]:
	var squeeze := _event(&"fe_slice_sable_squeezes_quay", Politics.SABLE, Politics.RECOVER,
			"Sable's counting-house called in every small debt on the quay before breakfast. The Factor's losses come out of someone.")
	squeeze.conditions = [_outcome_is([&"blackmail"])]
	squeeze.political_conditions = [_figure_in([Politics.FIGURE_COMPROMISED])]
	var strike := _event(&"fe_slice_sable_strikes_draven", Politics.SABLE, Politics.RETALIATE,
			"Sable's men burned Draven's watch box on the quay before first light. Nobody was inside. This time.")
	strike.conditions = [_outcome_is([&"frame"]), _flag(&"flag_slice_frame_seen", true)]
	strike.effects = [_effect(PE.DISRUPT_ATTRIBUTE, Politics.DRAVEN, &"", Politics.MILITARY, &"", 1, 2)]
	var doubts := _event(&"fe_slice_sable_doubts_frame", Politics.SABLE, Politics.INVESTIGATE,
			"Sable has its ledger back from a Draven box. Its watchers are asking why Draven would leave it lying about.")
	doubts.conditions = [_outcome_is([&"frame"]), _flag(&"flag_slice_frame_seen")]
	var prices := _event(&"fe_slice_sable_prices_killer", Politics.SABLE, Politics.REACT,
			"House Sable has put a price on its Factor's killer. Every informant in Lowtown is counting strangers.")
	prices.conditions = [_outcome_is([&"eliminate"])]
	prices.political_conditions = [_figure_in([Politics.FIGURE_VACANT])]
	var morning := _event(&"fe_slice_quiet_morning", &"", Politics.RECOVER,
			"A grey morning over Lowtown. The quay goes back to its ropes and nets.")
	morning.priority = 1
	morning.conditions = [_flag(SLICE_ACTIVE), _flag(DAWN_PASSED, true)]
	return [squeeze, strike, doubts, prices, morning]


## Field 12: each rumour needs its method's outcome and its reputation at whispered or above.
static func rumours() -> Array[RumourData]:
	return [
		_rumour(&"rm_slice_new_master", &"blackmail", Politics.ARCHITECT,
				"They say on the quay that the Factor answers to someone new. Nobody can say who."),
		_rumour(&"rm_slice_handed_knives", &"frame", Politics.ARCHITECT,
				"Draven and Sable are at each other's throats again. A few people wonder who handed out the knives."),
		_rumour(&"rm_slice_locked_door", &"eliminate", Politics.GHOST,
				"The dockhands swear nobody got past Sable's guards. The Factor's door was bolted from inside."),
		_rumour(&"rm_slice_through_the_guards", &"eliminate", Politics.BUTCHER,
				"People talk of a stranger who went straight through Sable's guards to the Factor's door."),
		_nameless_boat(),
	]


## M14 §4G (F4, F5): the free-play dawn rumour that starts the boat lead. Its consequence applies the first time it
## is shown, never again (RumourData.consequence); from night 2, once the slice's dawn has passed, while the lead is
## not yet started.
static func _nameless_boat() -> RumourData:
	var rumour := RumourData.new()
	rumour.id = &"rm_slice_nameless_boat"
	rumour.priority = 65
	rumour.text = "The boat meant for Sable's next lot is still moored off their gate, and they say she sails any night."
	rumour.consequence = &"csq_lead_boat_tip"
	rumour.min_night = 2
	var not_started := ConditionData.new()
	not_started.type = CD.QUEST_STATUS_IN
	not_started.subject = &"quest_lead_nameless_boat"
	not_started.values = [QuestStatus.ACTIVE, QuestStatus.COMPLETED, QuestStatus.FAILED]
	not_started.negate = true
	rumour.conditions = [_flag(SLICE_ACTIVE), _flag(&"flag_slice_dawn_passed"), not_started]
	return rumour


static func _event(id: StringName, family: StringName, category: StringName, text: String) -> FamilyEventData:
	var event := FamilyEventData.new()
	event.id = id
	event.family = family
	event.category = category
	event.priority = EVENT_PRIORITY
	event.cooldown_nights = 0
	event.consequence = DAWN_MARKER
	event.report_text = text
	return event


static func _rumour(id: StringName, outcome: StringName, reputation: StringName, text: String) -> RumourData:
	var rumour := RumourData.new()
	rumour.id = id
	rumour.priority = RUMOUR_PRIORITY
	rumour.cooldown_nights = 3
	rumour.text = text
	rumour.conditions = [_outcome_is([outcome])]
	var level := PoliticalConditionData.new()
	level.type = PC.REPUTATION_LEVEL_IN
	level.subject = reputation
	level.values = [Politics.WHISPERED, Politics.KNOWN]
	rumour.political_conditions = [level]
	return rumour


static func _figure_in(states: Array[StringName]) -> PoliticalConditionData:
	var condition := PoliticalConditionData.new()
	condition.type = PC.FIGURE_STATE_IN
	condition.subject = FACTOR
	condition.values = states
	return condition


# --- Consequences ---------------------------------------------------------------------------------------

## Every `csq_slice_*` bundle. Political parts are queued when the bundle applies and applied at dawn. Bundles
## that record quest progress start the quest first (a no-op once it is active), so skipping both the packet and
## the board can't lose progress. No bundle targets innocents or uses them as leverage (GDD §12.2, Q-42);
## Bram's threat is the `threatened_innocent` tag only (Q-57).
static func consequences() -> Array[ConsequenceData]:
	var start := _story(SE.START_QUEST, QUEST)
	return [
		# Start and quay.
		_bundle(&"csq_slice_new_game", [_story(SE.SET_FLAG, SLICE_ACTIVE), _story(SE.SET_FLAG, WORK_PENDING),
				_story(SE.SET_FLAG, BRIEFING_PENDING), _story(SE.START_QUEST, QUEST)]),
		# M14 review (G5): the letter is read in full in the conversation at the desk, so it is already read in Notes.
		_bundle(&"csq_slice_intel_read", [start, _story(SE.GIVE_ITEM, &"item_slice_contact_note"),
				_story(SE.SET_FLAG, &"flag_read_item_slice_contact_note"), _objective(&"obj_slice_read_intel")]),
		# M14 (G7): Hanne's scene at the HQ, after the letter: the motive is known, so the board may offer the warehouse.
		_bundle(&"csq_slice_briefed", [start, _story(SE.CLEAR_FLAG, BRIEFING_PENDING), _story(SE.SET_FLAG, HEARD_HANNE),
				_objective(HEAR_HANNE)]),
		_bundle(&"csq_slice_op_start", [_story(SE.START_QUEST, QUEST)]),
		# M14 addendum 4 (H3, H7): conversation memory that outlives a load. The Factor's entrance plays once; the quay
		# reunion is told once; Ida's account of the night at dusk is given once.
		_bundle(&"csq_slice_factor_met", [_story(SE.SET_FLAG, &"flag_slice_factor_met")]),
		_bundle(&"csq_slice_reunion_seen", [_story(SE.SET_FLAG, &"flag_slice_reunion_seen")]),
		_bundle(&"csq_slice_ida_dusk_heard", [_story(SE.SET_FLAG, &"flag_slice_ida_dusk_heard")]),
		_bundle(&"csq_slice_found_hatch", [_story(SE.SET_FLAG, &"flag_slice_found_hatch")]),
		_bundle(&"csq_slice_tally_slip", [_story(SE.GIVE_ITEM, &"item_slice_tally_slip")]),
		# M14 (plan E3): reading Adrian's notebook on the HQ desk keeps it in the journal's Notes (Inspectable-safe).
		_bundle(&"csq_slice_notebook_read", [_story(SE.GIVE_ITEM, &"item_slice_notebook")]),
		_bundle(&"csq_slice_quay_guard_fought", [_story(SE.SET_FLAG, &"flag_slice_quay_fight")]),
		# M14 (anti-farming, Enemy.absent_when_flag): each quay guard stays down once fed on or killed. Feeding records
		# no moral tag (Q-59) and never the fight; only a combat death is the fight (D4).
		_bundle(&"csq_slice_quay_guard_a_fed", [_story(SE.SET_FLAG, &"flag_slice_quay_guard_a_down")]),
		_bundle(&"csq_slice_quay_guard_a_fought", [_story(SE.SET_FLAG, &"flag_slice_quay_fight"),
				_story(SE.SET_FLAG, &"flag_slice_quay_guard_a_down")]),
		_bundle(&"csq_slice_quay_guard_b_fed", [_story(SE.SET_FLAG, &"flag_slice_quay_guard_b_down")]),
		_bundle(&"csq_slice_quay_guard_b_fought", [_story(SE.SET_FLAG, &"flag_slice_quay_fight"),
				_story(SE.SET_FLAG, &"flag_slice_quay_guard_b_down")]),
		# The hold.
		_bundle(&"csq_slice_keeper_west_down", [_story(SE.SET_FLAG, &"flag_slice_keeper_west_down")]),
		_bundle(&"csq_slice_keeper_east_down", [_story(SE.SET_FLAG, &"flag_slice_keeper_east_down")]),
		_bundle(&"csq_slice_captives_freed", [_story(SE.START_QUEST, QUEST), _story(SE.SET_FLAG, CAPTIVES_FREED),
				_story(SE.CLEAR_FLAG, WORK_PENDING), _story(SE.CLEAR_FLAG, BRIEFING_PENDING), _objective(HEAR_HANNE),
				_objective(&"obj_slice_free_captives")]),
		_bundle(&"csq_slice_record_sneak", [_story(SE.START_QUEST, QUEST), _quest(SE.RECORD_APPROACH, &"sneak")]),
		_bundle(&"csq_slice_record_fight", [_story(SE.START_QUEST, QUEST), _quest(SE.RECORD_APPROACH, &"fight")]),
		_bundle(&"csq_slice_threatened_captives", [_story(SE.RECORD_CHOICE, &"threatened_innocent")]),
		# Ida. Nothing here recruits her: recruiting and consent are the roster desk's (RecruitmentFlow).
		_bundle(&"csq_slice_ida_met", [_recruit(RecruitState.MET), _attitude(&"char_slice_ida", Attitude.SUSPICIOUS)]),
		_bundle(&"csq_slice_ida_told", [_story(SE.SET_FLAG, &"flag_slice_ida_told")]),
		_bundle(&"csq_slice_ida_candidate", [_story(SE.START_QUEST, QUEST), _recruit(RecruitState.CANDIDATE),
				_attitude(&"char_slice_ida", Attitude.COOPERATIVE), _objective(&"obj_slice_hear_ida")]),
		_bundle(&"csq_slice_ida_refused", [_story(SE.START_QUEST, QUEST), _recruit(RecruitState.REFUSED),
				_objective(&"obj_slice_hear_ida")]),
		_bundle(&"csq_slice_ida_left", [_story(SE.START_QUEST, QUEST), _story(SE.SET_FLAG, &"flag_slice_ida_left"),
				_objective(&"obj_slice_hear_ida")]),
		_bundle(&"csq_slice_promised", [_story(SE.SET_FLAG, &"flag_slice_promised_ledger")]),
		# The ledger and Clara's page, found together; M14: with Adrian's copy of the page that matters (a DOCUMENT that
		# stays in Notes after the frame takes the book).
		_bundle(&"csq_slice_ledger_found", [_story(SE.START_QUEST, QUEST), _objective(HEAR_HANNE), _story(SE.GIVE_ITEM, LEDGER),
				_story(SE.GIVE_ITEM, &"item_slice_casebook_page"), _story(SE.GIVE_ITEM, &"item_slice_ledger_entry"),
				# M14 review (G5): both pages are read out where they are found, so Notes shows them as read.
				_story(SE.SET_FLAG, &"flag_read_item_slice_casebook_page"),
				_story(SE.SET_FLAG, &"flag_read_item_slice_ledger_entry"), _objective(&"obj_slice_find_ledger")]),
		# The methods (Level 3). The approach is recorded at the grate; the outcome here.
		_bundle(&"csq_slice_blackmail", [_story(SE.START_QUEST, QUEST), _quest(SE.RECORD_OUTCOME, &"blackmail"),
				_objective(HEAR_HANNE), _objective(&"obj_slice_deal_with_factor"),
				_attitude(&"char_slice_factor", Attitude.FEARFUL)], [
				_effect(PE.COMPROMISE_FIGURE, &"", &"", FACTOR),
				_effect(PE.SET_INFORMANT, Politics.SABLE, &"", &"", &"", 1),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.ARCHITECT, &"", 3)]),
		_bundle(&"csq_slice_factor_deceived", [_story(SE.SET_FLAG, &"flag_slice_factor_deceived"),
				_attitude(&"char_slice_factor", Attitude.TRUSTING)]),
		_bundle(&"csq_slice_frame_planted", [_story(SE.START_QUEST, QUEST), _story(SE.TAKE_ITEM, LEDGER),
				_quest(SE.RECORD_OUTCOME, &"frame"), _objective(HEAR_HANNE), _objective(&"obj_slice_deal_with_factor")], [
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.ARCHITECT, &"", 3)]),
		# Sable's Intelligence is 5: exposure 0 stays hidden; 3 is traced at the next dawn (Q-61, 5 + 3 >= 6).
		_bundle(&"csq_slice_frame_clean", [], [
				_effect(PE.RECORD_ATTACK, Politics.SABLE, Politics.DRAVEN, &"", Politics.BY_FRAMED, 0)]),
		_bundle(&"csq_slice_frame_seen", [_story(SE.SET_FLAG, &"flag_slice_frame_seen")], [
				_effect(PE.RECORD_ATTACK, Politics.SABLE, Politics.DRAVEN, &"", Politics.BY_FRAMED, 3)]),
		_bundle(&"csq_slice_eliminate", _eliminated(), [_effect(PE.REMOVE_FIGURE, &"", &"", FACTOR)]),
		_bundle(&"csq_slice_eliminate_quiet", [], _quiet_attack()),
		_bundle(&"csq_slice_eliminate_loud", [], [
				_effect(PE.RECORD_ATTACK, Politics.SABLE, &"", &"", Politics.BY_ADRIAN, 4),
				_effect(PE.ADD_REPUTATION, &"", &"", Politics.BUTCHER, &"", 2)]),
		_bundle(&"csq_slice_promise_kept", [_story(SE.RECORD_CHOICE, &"kept_word")]),
		_bundle(&"csq_slice_promise_broken", [_story(SE.RECORD_CHOICE, &"broke_deal")]),
		# The approaches' consequences, applied once when the quest completes.
		_bundle(&"csq_slice_approach_sneak", [], [_effect(PE.ADD_REPUTATION, &"", &"", Politics.GHOST, &"", 1)]),
		_bundle(&"csq_slice_approach_fight", [], [_effect(PE.ADD_REPUTATION, &"", &"", Politics.BUTCHER, &"", 1)]),
		# Dawn. Every slice dawn marks itself; a partial night also empties Sable's hold for two nights.
		_bundle(DAWN_MARKER, _dawn_flags()),
		_bundle(&"csq_slice_night_partial", _dawn_flags(), [
				_effect(PE.DISRUPT_ATTRIBUTE, Politics.SABLE, &"", Politics.RESOURCES, &"", 1, 2)]),
		# The fail-forward removal: eliminate and its quiet attack in one bundle (an outcome holds one consequence).
		_bundle(&"csq_slice_removal_by_contacts", _eliminated(), _removed_quietly()),
	]


static func _eliminated() -> Array[StoryEffectData]:
	return [_story(SE.START_QUEST, QUEST), _quest(SE.RECORD_OUTCOME, &"eliminate"),
			_objective(HEAR_HANNE), _objective(&"obj_slice_deal_with_factor"),
			_story(SE.SET_FLAG, &"flag_slice_factor_dead")]


## Unknown, exposure 1: Sable (Intelligence 5) traces it at the next dawn (Q-61).
static func _quiet_attack() -> Array[PoliticalEffectData]:
	return [_effect(PE.RECORD_ATTACK, Politics.SABLE, &"", &"", Politics.BY_UNKNOWN, 1),
			_effect(PE.ADD_REPUTATION, &"", &"", Politics.GHOST, &"", 2)]


static func _removed_quietly() -> Array[PoliticalEffectData]:
	var effects: Array[PoliticalEffectData] = [_effect(PE.REMOVE_FIGURE, &"", &"", FACTOR)]
	effects.append_array(_quiet_attack())
	return effects


static func _dawn_flags() -> Array[StoryEffectData]:
	return [_story(SE.SET_FLAG, DAWN_PASSED), _story(SE.CLEAR_FLAG, WORK_PENDING)]


# --- Operations -----------------------------------------------------------------------------------------

## The night operation (T2) and the two fail-forward assignments (T5, D5). Notoriety is the same for every method
## (D3): the difference is carried by attribution, standing, events and rumours.
static func operations() -> Array[OperationData]:
	var warehouse := OperationData.new()
	warehouse.id = &"op_slice_warehouse"
	warehouse.title = "The Sable warehouse"
	# M14 (G7): the briefing says why, as Hanne's scene and the letter told it.
	# M14 §4C G6/G7 (lead): the board's dossier reads tagged lines (operations_board_dossier.gd).
	warehouse.briefing = "Get the people Sable holds in its east-end warehouse out before a boat takes them.\n" \
			+ "Why: Hanne's brother Bram is among them, and the Factor's true book names every buyer.\n" \
			+ "Known: The quay watch is Draven's, and it drinks with Sable's men.\n" \
			+ "Risk: Nobody knows how many are held, when the boat comes, or where the canal way in is. The letter could be bait."
	warehouse.template = OperationData.Template.INFILTRATION
	warehouse.objective = &"rescue"
	warehouse.location_id = &"loc_slice_docks"
	warehouse.requirements = [_flag(SLICE_ACTIVE), _flag(BRIEFING_PENDING, true)]  # M14 (G7): the motive first
	warehouse.start_consequence = &"csq_slice_op_start"
	var completed := ConditionData.new()
	completed.type = CD.QUEST_STATUS_IN
	completed.subject = QUEST
	completed.values = [QuestStatus.COMPLETED]
	warehouse.success_conditions = [completed]
	warehouse.progress_conditions = [_flag(CAPTIVES_FREED)]
	warehouse.outcomes = [
		_outcome(OperationResult.SUCCESS,
				"The Sable warehouse stands open, and the people it held are home.", DAWN_MARKER, 5),
		_outcome(OperationResult.PARTIAL,
				"The people from the Sable hold are home. The Factor is still at his books.", &"csq_slice_night_partial", 5),
		_outcome(OperationResult.FAILURE, "The Sable warehouse still holds its people.", DAWN_MARKER),
	]
	var squeeze := _assignment(&"op_slice_factor_squeeze", "Squeeze the Factor", &"blackmail", 3,
			"Send someone to the Factor's counting-house to make it plain who holds his true ledger.", [
		_outcome(OperationResult.SUCCESS, "{who} made it plain to the Factor who holds his ledger. He keeps his post now "
				+ "at someone else's pleasure.", &"csq_slice_blackmail", 5),
		_outcome(OperationResult.PARTIAL, "{who} got as far as the Factor's door and no further. He knows someone has his book."),
		_outcome(OperationResult.FAILURE, "The Factor's men turned {who} away at the counting-house door. Then they started "
				+ "asking questions.", &"", 5),
	], _left_open(true))
	var removal := _assignment(&"op_slice_factor_removal", "Remove the Factor", &"eliminate", 4,
			"Send someone to wait for the Factor on the canal path. Done quietly, nobody will know who struck.", [
		_outcome(OperationResult.SUCCESS, "The Factor went down to the canal and didn't come back. Nobody on the quay saw who "
				+ "was waiting.", &"csq_slice_removal_by_contacts", 5),
		_outcome(OperationResult.PARTIAL, "{who} couldn't get near the Factor. He has twice the men at his door now."),
		_outcome(OperationResult.FAILURE, "The Factor's men spotted {who} on the canal path. The whole quay is talking "
				+ "about it.", &"", 10),
	], _left_open(false))
	return [warehouse, squeeze, removal]


## Field 14: offered once a dawn has passed with the captives free and no method used (squeeze: with the ledger).
## Fresh conditions per operation: each operation file saves its own.
static func _left_open(with_ledger: bool) -> Array[ConditionData]:
	var conditions: Array[ConditionData] = [_flag(SLICE_ACTIVE), _flag(CAPTIVES_FREED), _outcome_is(OUTCOMES, true)]
	if with_ledger:
		conditions.append(_item_held(LEDGER))
	return conditions


static func _assignment(id: StringName, title: String, objective: StringName, difficulty: int, briefing: String,
		outcomes: Array[OutcomeData], requirements: Array[ConditionData]) -> OperationData:
	var operation := OperationData.new()
	operation.id = id
	operation.title = title
	operation.briefing = briefing
	operation.template = OperationData.Template.ASSIGNMENT
	operation.objective = objective
	operation.difficulty = difficulty
	operation.requirements = requirements
	operation.outcomes = outcomes
	return operation


static func _outcome(result: StringName, text: String, consequence: StringName = &"", notoriety: int = 0) -> OutcomeData:
	var outcome := OutcomeData.new()
	outcome.result = result
	outcome.report_text = text
	outcome.consequence = consequence
	outcome.notoriety = notoriety
	return outcome


# --- Small builders -------------------------------------------------------------------------------------

static func _bundle(id: StringName, story: Array[StoryEffectData], political: Array[PoliticalEffectData] = []) -> ConsequenceData:
	var bundle := ConsequenceData.new()
	bundle.id = id
	bundle.story_effects = story
	bundle.political_effects = political
	return bundle


static func _story(type: StoryEffectData.Type, subject: StringName, value: StringName = &"") -> StoryEffectData:
	var effect := StoryEffectData.new()
	effect.type = type
	effect.subject = subject
	effect.value = value
	return effect


static func _quest(type: StoryEffectData.Type, value: StringName) -> StoryEffectData:
	return _story(type, QUEST, value)


static func _objective(objective: StringName) -> StoryEffectData:
	return _story(SE.COMPLETE_OBJECTIVE, QUEST, objective)


static func _recruit(state: StringName) -> StoryEffectData:
	return _story(SE.SET_RECRUIT_STATE, &"recruit_slice_ida", state)


static func _attitude(character: StringName, attitude: StringName) -> StoryEffectData:
	return _story(SE.SET_ATTITUDE, character, attitude)


static func _effect(type: PoliticalEffectData.Type, family: StringName, other: StringName = &"", subject: StringName = &"",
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


static func _flag(flag: StringName, negate: bool = false) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = CD.FLAG_SET
	condition.subject = flag
	condition.negate = negate
	return condition


static func _item_held(item: StringName) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = CD.ITEM_HELD
	condition.subject = item
	return condition


static func _outcome_is(outcomes: Array[StringName], negate: bool = false) -> ConditionData:
	var condition := ConditionData.new()
	condition.type = CD.QUEST_OUTCOME_IN
	condition.subject = QUEST
	condition.values = outcomes
	condition.negate = negate
	return condition
