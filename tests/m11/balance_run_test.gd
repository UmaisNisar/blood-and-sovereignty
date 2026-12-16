extends GdUnitTestSuite
## QA M11: the headless balance run (TDD §11; M11 plan stage 5; Roadmap M11 "The balance run finishes without
## runaway values … and no family is eliminated"). Pure (tests/m11/balance_helper.gd): the real politics content,
## the real operations' consequences, PoliticsDawn.run each night, 60 nights each of the all-violent,
## all-political and mixed strategies with results fixed by a deterministic script. No autoload is read or
## changed; nothing is saved to disk (the round trip is FactionsSection → JSON text → back, in memory).
## Prints a compact summary per strategy (BALANCE lines).

const Helper := preload("res://tests/m11/balance_helper.gd")
## A family pinned at 0 in every attribute for this many nights in a row is a runaway.
const RUNAWAY_NIGHTS := 20
## "Not all maxed by night 5": the fifth dawn is night index 4.
const EARLY_NIGHT := 4

var _h: Helper = null
var _runs: Dictionary[StringName, Helper.Run] = {}


func before() -> void:
	_h = Helper.new()
	for strategy: StringName in Helper.STRATEGIES:
		_runs[strategy] = _h.run(strategy)
		for line: String in _h.summary(_runs[strategy]):
			print(line)


func test_the_content_and_operations_are_the_real_ones() -> void:
	assert_object(_h.content).is_not_null()
	assert_object(_h.consequences).is_not_null()
	for strategy: StringName in Helper.STRATEGIES:
		for id: Variant in Helper.PLANS[strategy]:
			assert_object(_h.operations.find(StringName(id))).override_failure_message("no operation %s" % id).is_not_null()
		assert_int(_runs[strategy].nights.size()).is_equal(Helper.NIGHTS)


func test_no_family_is_eliminated_and_every_value_stays_in_range_every_night() -> void:
	for strategy: StringName in Helper.STRATEGIES:
		for n: Helper.Night in _runs[strategy].nights:
			var problems := Crises.invariant_problems(n.after, _h.content)
			assert_array(Array(problems)).override_failure_message("%s night %d: %s" % [strategy, n.night, problems]) \
					.is_empty()


func test_no_report_line_shows_a_digit() -> void:
	var digit := RegEx.create_from_string("\\d")
	for strategy: StringName in Helper.STRATEGIES:
		for n: Helper.Night in _runs[strategy].nights:
			for line: String in n.report.all_lines():
				assert_object(digit.search(line)).override_failure_message("%s night %d: '%s'" % [strategy, n.night,
						line]).is_null()


func test_no_family_is_pinned_at_zero_in_every_attribute() -> void:
	for strategy: StringName in Helper.STRATEGIES:
		for family: StringName in Politics.FAMILIES:
			var streak := 0
			var longest := 0
			for n: Helper.Night in _runs[strategy].nights:
				var all_zero := true
				for name: StringName in Politics.ATTRIBUTES:
					all_zero = all_zero and n.after.attribute(family, name) == Politics.ATTRIBUTE_MIN
				streak = streak + 1 if all_zero else 0
				longest = maxi(longest, streak)
			assert_int(longest).override_failure_message("%s: %s was at 0 everywhere for %d nights" % [strategy, family,
					longest]).is_less(RUNAWAY_NIGHTS)


## Some recovery happens in the all-violent run: attributes that were knocked below their start come back up.
func test_the_violent_run_recovers_some_losses() -> void:
	var rises := 0
	var below_start_then_back := 0
	var played: Helper.Run = _runs[Helper.VIOLENT]
	for family: StringName in Politics.FAMILIES:
		var start := _h.content.find_family(family).start_attributes
		for name: StringName in Politics.ATTRIBUTES:
			var was_below := false
			for n: Helper.Night in played.nights:
				if n.after.attribute(family, name) > n.before.attribute(family, name):
					rises += 1
				if n.after.attribute(family, name) < int(start[name]):
					was_below = true
				elif was_below:
					below_start_then_back += 1
					was_below = false
	print("BALANCE all_violent: %d attribute rises, %d returns to the starting value" % [rises, below_start_then_back])
	assert_int(rises).is_greater(0)
	assert_int(below_start_then_back).is_greater(0)


## Reputation and harm grow, but the levels and bands are reachable, not all maxed at once by night 5.
func test_reputation_and_harm_grow_but_are_not_all_maxed_early() -> void:
	for strategy: StringName in Helper.STRATEGIES:
		var early: PoliticsState = _runs[strategy].nights[EARLY_NIGHT].after
		var known := ReputationRules.at_level(early, Politics.KNOWN)
		assert_bool(known.size() == Politics.REPUTATIONS.size() and early.harm_band == Politics.HARM_INFAMOUS) \
				.override_failure_message("%s: every reputation known and harm infamous by night 5" % strategy).is_false()
		assert_int(known.size()).override_failure_message("%s: %s known by night 5" % [strategy, known]) \
				.is_less(Politics.REPUTATIONS.size())
		var last: PoliticsState = _runs[strategy].last()
		var total := 0
		for id: StringName in Politics.REPUTATIONS:
			total += ReputationRules.value(last, id)
		assert_int(total).override_failure_message("%s: no reputation grew" % strategy).is_greater(0)
	var violent: PoliticsState = _runs[Helper.VIOLENT].last()
	assert_int(violent.civilian_harm).is_greater(0)
	assert_int(ReputationRules.value(violent, Politics.BUTCHER)).is_greater(0)
	var political: PoliticsState = _runs[Helper.POLITICAL].last()
	assert_int(ReputationRules.value(political, Politics.DIPLOMAT) + ReputationRules.value(political, Politics.ARCHITECT)) \
			.is_greater(0)
	assert_int(political.civilian_harm).override_failure_message("the all-political run caused Civilian Harm") \
			.is_equal(0)


## Every succession ends exactly Politics.SUCCESSION_NIGHTS dawns after it began, with a new head (generation
## + 1) and the SUCCESSION crisis lifted; one still running at the end began within that many nights.
func test_successions_always_resolve_within_the_set_nights() -> void:
	var seen := 0
	for strategy: StringName in Helper.STRATEGIES:
		var played: Helper.Run = _runs[strategy]
		for family: StringName in Politics.FAMILIES:
			var began := -1
			for n: Helper.Night in played.nights:
				var was := n.before.head_state(family)
				var now := n.after.head_state(family)
				if was != Politics.HEAD_SUCCESSION and now == Politics.HEAD_SUCCESSION:
					began = n.night
					seen += 1
					assert_bool(n.after.has_crisis(family, Politics.SUCCESSION)).is_true()
				elif was == Politics.HEAD_SUCCESSION and now != Politics.HEAD_SUCCESSION:
					assert_int(n.night - began).override_failure_message("%s: %s's succession from night %d ended at %d"
							% [strategy, family, began, n.night]).is_equal(Politics.SUCCESSION_NIGHTS)
					assert_int(_generation(n.after, family)).is_equal(_generation(n.before, family) + 1)
					assert_bool(n.after.has_crisis(family, Politics.SUCCESSION)).is_false()
					began = -1
			if began >= 0:
				assert_int(played.nights.size() - 1 - began).override_failure_message(
						"%s: %s's succession from night %d never ended" % [strategy, family, began]) \
						.is_less(Politics.SUCCESSION_NIGHTS)
	assert_int(seen).override_failure_message("no succession happened in any run").is_greater(0)


## F8: each vacancy lasts the delay the plan's rule gives (read after the killing's losses) and each refill is
## the type the plan's ordered rule gives (oracle in the helper, written from the plan, not from Recovery).
func test_replacements_follow_f8() -> void:
	var refills := 0
	for strategy: StringName in Helper.STRATEGIES:
		var vacated := -1
		var delay := -1
		for n: Helper.Night in _runs[strategy].nights:
			for problem: String in n.problems:
				assert_bool(problem.contains("F8")).override_failure_message("%s night %d: %s" % [strategy, n.night,
						problem]).is_false()
			var was := n.before.figure_state(Helper.LIEUTENANT)
			var now := n.after.figure_state(Helper.LIEUTENANT)
			if was != Politics.FIGURE_VACANT and now == Politics.FIGURE_VACANT:
				vacated = n.night
				delay = _h.expected_delay(n)
			elif was == Politics.FIGURE_VACANT and now != Politics.FIGURE_VACANT:
				refills += 1
				assert_int(n.night - vacated).override_failure_message("%s: vacant from night %d, filled at %d, delay %d"
						% [strategy, vacated, n.night, delay]).is_equal(delay)
				assert_str(String(n.after.figures[Helper.LIEUTENANT][PoliticsState.KEY_REPLACEMENT])) \
						.is_equal(String(_h.expected_replacement(n)))
	assert_int(refills).override_failure_message("no post was ever refilled").is_greater(0)


## TDD §8.3: the queue, then attribution, then the family turn, then recovery and crises, then harm and rumours.
## Every night PoliticsDawn.run equals that order rebuilt from the pure steps; moving the turn first changes the
## result on some night (so the comparison can fail); and two observable consequences of the order hold.
func test_the_dawn_runs_in_tdd_order() -> void:
	var wrong_differs := 0
	var reacted := 0
	for strategy: StringName in Helper.STRATEGIES:
		for n: Helper.Night in _runs[strategy].nights:
			assert_str(n.snapshot).override_failure_message("%s night %d: the state differs from TDD order rebuilt"
					% [strategy, n.night]).is_equal(n.rebuilt_snapshot)
			assert_str(n.report_key()).is_equal(n.rebuilt_report)
			if n.wrong_order_snapshot != n.snapshot:
				wrong_differs += 1
			# Queue before the turn: a relation made hostile by tonight's queue gets the retaliation tonight, unless
			# the event is cooling down or Draven cannot act.
			var hostile_now := n.mid.relation(Politics.DRAVEN, Politics.MORVANE) == Politics.HOSTILE \
					and n.before.relation(Politics.DRAVEN, Politics.MORVANE) != Politics.HOSTILE
			var retaliation := _h.content.find_event(Helper.RETALIATES)
			var can_fire := FamilyTurn.eligible(n.mid, _h.content, n.input, Politics.DRAVEN).has(retaliation)
			if hostile_now and can_fire:
				reacted += 1
				assert_array(n.report.fired_events).override_failure_message("%s night %d: no retaliation" % [strategy,
						n.night]).contains([Helper.RETALIATES])
			# Attribution before the turn: Draven investigates only an attack recorded tonight (earlier ones were
			# checked and dropped at step 3).
			if n.report.fired_events.has(Helper.INVESTIGATES):
				var tonight := false
				for attack: Dictionary in n.mid.attacks:
					tonight = tonight or (StringName(attack["victim"]) == Politics.DRAVEN and int(attack["night"]) == n.night)
				assert_bool(tonight).override_failure_message("%s night %d: Draven investigated an old attack"
						% [strategy, n.night]).is_true()
	print("BALANCE dawn order: %d nights where the wrong order differs, %d same-dawn retaliations" % [wrong_differs,
			reacted])
	assert_int(wrong_differs).is_greater(0)
	assert_int(reacted).override_failure_message("framing never made Draven retaliate").is_greater(0)


func test_two_runs_are_identical_every_night() -> void:
	for strategy: StringName in Helper.STRATEGIES:
		var again: Helper.Run = _h.run(strategy)
		assert_array(Array(again.snapshots())).is_equal(Array(_runs[strategy].snapshots()))
		assert_array(Array(again.report_keys())).is_equal(Array(_runs[strategy].report_keys()))


## A save mid-run (a vacancy or succession in progress when there is one): state → FactionsSection → JSON text →
## back, then the run continues; every later night equals the uninterrupted run's.
func test_a_save_round_trip_mid_run_matches_the_uninterrupted_run() -> void:
	for strategy: StringName in Helper.STRATEGIES:
		var plain: Helper.Run = _runs[strategy]
		var at := _busy_night(plain)
		var saved: Helper.Run = _h.run(strategy, Helper.NIGHTS, at)
		print("BALANCE %s: round trip after night %d" % [strategy, at])
		assert_str(saved.round_trip_problem).is_empty()
		assert_array(Array(saved.snapshots())).is_equal(Array(plain.snapshots()))
		assert_array(Array(saved.report_keys())).is_equal(Array(plain.report_keys()))


## The first night from 10 on with a vacancy, a succession or a waiting attack in progress; else night 30.
func _busy_night(played: Helper.Run) -> int:
	for n: Helper.Night in played.nights:
		if n.night < 10:
			continue
		var busy := n.after.figure_state(Helper.LIEUTENANT) == Politics.FIGURE_VACANT or not n.after.attacks.is_empty()
		for family: StringName in Politics.FAMILIES:
			busy = busy or n.after.head_state(family) == Politics.HEAD_SUCCESSION
		if busy:
			return n.night
	return 30


static func _generation(state: PoliticsState, family: StringName) -> int:
	return int((state.family(family).get(PoliticsState.KEY_HEAD, {}) as Dictionary).get(PoliticsState.KEY_GENERATION, 0))
