extends GdUnitTestSuite
## Feedable (M8 plan D7, §4): in the `feedable` group while in the tree; a feeding begins only while the
## target is available and nobody is feeding on it; cancel() and leaving the tree stop it; finish() applies
## the authored consequence once through GameState (a test consequence registry, as the M5 tests inject it),
## then sends `fed`, and the target can never be fed on again. An empty consequence records nothing.

const FLAG := &"flag_test_fed"
const TAG := &"tag_test_fed"
const CONSEQUENCE := &"csq_test_feed"

var _owner: Node2D
var _feedable: Feedable
var _feeder: Node2D
## Every signal, in order: [name, feeder].
var _seen: Array[Array] = []


func before_test() -> void:
	GameState.reset()
	GameState.consequence_registry = _registry()
	_seen.clear()
	_feeder = auto_free(Node2D.new()) as Node2D
	_owner = Node2D.new()
	_owner.name = "BrawlerTest"
	_feedable = Feedable.new()
	_owner.add_child(_feedable)
	_feedable.owner = _owner
	_feedable.consequence = CONSEQUENCE
	add_child(auto_free(_owner) as Node2D)
	_feedable.feeding_started.connect(func(feeder: Node2D) -> void: _seen.append(["started", feeder]))
	_feedable.feeding_cancelled.connect(func(feeder: Node2D) -> void: _seen.append(["cancelled", feeder]))
	_feedable.fed.connect(func(feeder: Node2D) -> void: _seen.append(["fed", feeder]))


func after_test() -> void:
	GameState.reset()
	GameState.consequence_registry = null


static func _registry() -> ConsequenceRegistry:
	var flag := StoryEffectData.new()
	flag.type = StoryEffectData.Type.SET_FLAG
	flag.subject = FLAG
	var tag := StoryEffectData.new()
	tag.type = StoryEffectData.Type.RECORD_CHOICE
	tag.subject = TAG
	var consequence := ConsequenceData.new()
	consequence.id = CONSEQUENCE
	consequence.story_effects = [flag, tag]
	var registry := ConsequenceRegistry.new()
	registry.consequences = [consequence]
	return registry


func test_it_is_in_the_group_but_not_feedable_until_available() -> void:
	assert_bool(_feedable.is_in_group(Feedable.GROUP)).is_true()
	assert_bool(_feedable.can_feed()).is_false()
	assert_bool(_feedable.begin(_feeder)).is_false()
	assert_array(_seen).is_empty()

	_feedable.available = true

	assert_bool(_feedable.can_feed()).is_true()


func test_begin_starts_one_feeding_at_a_time() -> void:
	_feedable.available = true

	assert_bool(_feedable.begin(_feeder)).is_true()
	assert_bool(_feedable.is_being_fed()).is_true()
	assert_bool(_feedable.can_feed()).is_false()
	assert_bool(_feedable.begin(auto_free(Node2D.new()) as Node2D)).is_false()

	assert_array(_seen).is_equal([["started", _feeder]])


func test_cancel_stops_the_feeding_once_and_it_can_begin_again() -> void:
	_feedable.available = true
	_feedable.cancel()
	assert_array(_seen).is_empty()
	_feedable.begin(_feeder)

	_feedable.cancel()
	_feedable.cancel()

	assert_bool(_feedable.is_being_fed()).is_false()
	assert_bool(_feedable.can_feed()).is_true()
	assert_bool(GameState.has_flag(FLAG)).is_false()
	assert_array(_seen).is_equal([["started", _feeder], ["cancelled", _feeder]])
	assert_bool(_feedable.begin(_feeder)).is_true()


func test_a_cancel_records_whether_the_target_noticed() -> void:
	_feedable.available = true
	_feedable.begin(_feeder)
	_feedable.cancel(false)
	assert_bool(_feedable.last_cancel_noticed()).is_false()
	_feedable.begin(_feeder)
	_feedable.cancel()
	assert_bool(_feedable.last_cancel_noticed()).is_true()


func test_finish_applies_the_consequence_once_and_ends_the_target() -> void:
	_feedable.available = true
	assert_bool(_feedable.finish()).is_false()  # Nothing begun.
	_feedable.begin(_feeder)
	# The consequence is already applied when `fed` arrives.
	var flag_when_fed: Array[bool] = []
	_feedable.fed.connect(func(_feeder_node: Node2D) -> void: flag_when_fed.append(GameState.has_flag(FLAG)))

	assert_bool(_feedable.finish()).is_true()
	assert_bool(_feedable.finish()).is_false()
	_feedable.cancel()

	assert_bool(GameState.has_flag(FLAG)).is_true()
	assert_array(GameState.get_choices()).is_equal([{"tag": TAG, "source": &"BrawlerTest", "night": 0}])
	assert_array(flag_when_fed).is_equal([true])
	assert_array(_seen).is_equal([["started", _feeder], ["fed", _feeder]])
	assert_bool(_feedable.is_in_group(Feedable.GROUP)).is_false()
	assert_bool(_feedable.available).is_false()
	assert_bool(_feedable.can_feed()).is_false()
	assert_bool(_feedable.begin(_feeder)).is_false()


func test_the_source_id_names_the_consequence_s_source_when_set() -> void:
	_feedable.source_id = &"enemy_test_guard"
	_feedable.available = true
	_feedable.begin(_feeder)

	_feedable.finish()

	assert_array(GameState.get_choices()).is_equal([{"tag": TAG, "source": &"enemy_test_guard", "night": 0}])


func test_an_empty_consequence_records_nothing() -> void:
	_feedable.consequence = &""
	_feedable.available = true
	_feedable.begin(_feeder)

	assert_bool(_feedable.finish()).is_true()

	assert_dict(GameState.to_save_data()).is_equal({"flags": [], "counters": {}, "items": [], "attitudes": {},
			"choices": [], "night": 0})
	assert_array(_seen.back()).is_equal(["fed", _feeder])


func test_leaving_the_tree_cancels_a_feeding_and_leaves_the_group() -> void:
	_feedable.available = true
	_feedable.begin(_feeder)

	remove_child(_owner)

	assert_bool(_feedable.is_being_fed()).is_false()
	assert_bool(_feedable.is_in_group(Feedable.GROUP)).is_false()
	assert_bool(_feedable.can_feed()).is_false()
	assert_array(_seen).is_equal([["started", _feeder], ["cancelled", _feeder]])
	add_child(_owner)
	assert_bool(_feedable.can_feed()).is_true()
