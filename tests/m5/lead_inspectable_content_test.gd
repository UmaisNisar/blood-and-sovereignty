extends GdUnitTestSuite
## Content rule for Inspectable.consequence (M5 plan D14, as built; M7): an Inspectable applies its
## consequence on every use, so the bundle may hold only effects that are safe to repeat: flags, attitudes,
## items and starting a quest (a started quest ignores a second start). A RECORD_CHOICE would add the tag
## again on each re-read; quest progress (objectives, approach, outcome, fail) would fire out of state on a
## re-read and belongs in dialogue or a guarded trigger. Checked over every location in the real registry.

## The effect types an inspectable's consequence may use.
const REPEATABLE: Array[StoryEffectData.Type] = [
	StoryEffectData.Type.SET_FLAG, StoryEffectData.Type.CLEAR_FLAG, StoryEffectData.Type.SET_ATTITUDE,
	StoryEffectData.Type.GIVE_ITEM, StoryEffectData.Type.TAKE_ITEM, StoryEffectData.Type.START_QUEST,
]

const LOCATION_REGISTRY := "res://content/locations/location_registry.tres"


func test_inspectable_consequences_exist_and_are_safe_to_repeat() -> void:
	var consequences := load(ConsequenceRegistry.PATH) as ConsequenceRegistry
	var locations := load(LOCATION_REGISTRY) as LocationRegistry
	assert_object(consequences).is_not_null()
	assert_object(locations).is_not_null()
	var problems: PackedStringArray = []
	var checked: int = 0
	for location_id: StringName in locations.scenes:
		var scene := load(locations.scene_path(location_id)) as PackedScene
		var root: Node = auto_free(scene.instantiate())
		for node: Node in root.find_children("*", "Inspectable", true, false):
			var inspectable := node as Inspectable
			if inspectable.consequence == &"":
				continue
			checked += 1
			problems.append_array(check(inspectable.consequence, consequences, "%s/%s" % [location_id, root.get_path_to(node)]))
	assert_array(Array(problems)).is_empty()
	# M7: the study letter, the street notebook and the Senses-only torn page carry consequences; fewer means
	# the scan missed one (code review M7).
	assert_int(checked).is_greater_equal(3)


func test_the_rule_reports_a_missing_or_repeating_consequence() -> void:
	var registry := ConsequenceRegistry.new()
	var bundle := ConsequenceData.new()
	bundle.id = &"csq_test_records"
	var effect := StoryEffectData.new()
	effect.type = StoryEffectData.Type.RECORD_CHOICE
	effect.subject = &"threatened_innocent"
	bundle.story_effects = [effect]
	registry.consequences = [bundle]
	assert_int(check(&"csq_test_records", registry, "x").size()).is_equal(1)
	assert_int(check(&"csq_test_missing", registry, "x").size()).is_equal(1)
	# M7: quest progress isn't repeatable either; giving an item and starting a quest are.
	for type: StoryEffectData.Type in [StoryEffectData.Type.COMPLETE_OBJECTIVE, StoryEffectData.Type.FAIL_QUEST,
			StoryEffectData.Type.RECORD_APPROACH, StoryEffectData.Type.RECORD_OUTCOME]:
		effect.type = type
		assert_int(check(&"csq_test_records", registry, "x").size()).is_equal(1)
	for type: StoryEffectData.Type in [StoryEffectData.Type.GIVE_ITEM, StoryEffectData.Type.START_QUEST]:
		effect.type = type
		assert_int(check(&"csq_test_records", registry, "x").size()).is_equal(0)
	# M11: political effects and harm stack on every use.
	bundle.political_effects = [PoliticalEffectData.new()]
	assert_str("".join(check(&"csq_test_records", registry, "x"))).contains("political effects or harm")
	bundle.political_effects = []
	bundle.harm = [HarmEventData.new()]
	assert_int(check(&"csq_test_records", registry, "x").size()).is_equal(1)


## The problems with `id` as an inspectable's consequence at `where`; empty when it is fine.
static func check(id: StringName, registry: ConsequenceRegistry, where: String) -> PackedStringArray:
	var bundle: ConsequenceData = registry.find(id)
	if bundle == null:
		return PackedStringArray(["%s: unknown consequence '%s'" % [where, id]])
	var problems: PackedStringArray = []
	for effect: StoryEffectData in bundle.story_effects:
		if effect != null and not effect.type in REPEATABLE:
			problems.append("%s: '%s' has a %s effect, which isn't safe to repeat on every use"
					% [where, id, StoryEffectData.Type.find_key(effect.type)])
	# M11 (review W1): political effects and harm are queued for dawn on every use, so repeating them stacks.
	if not bundle.political_effects.is_empty() or not bundle.harm.is_empty():
		problems.append("%s: '%s' has political effects or harm, which aren't safe to repeat on every use"
				% [where, id])
	return problems
