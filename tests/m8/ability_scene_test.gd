extends GdUnitTestSuite
## Enhanced Senses staying on until toggled off, with the real player scene and real physics (M8 plan D6). (Shadow
## Step's tests went with it in M14; Blood Bolt's, and Adrian's Blood, with M14 §4C, G2 and G3.)

const Fixtures := preload("res://tests/m8/fixtures/player_fixtures.gd")

var _f: Fixtures
var _senses: EnhancedSenses = null


func before_test() -> void:
	_f = Fixtures.new(self)


func after_test() -> void:
	_f.clear()
	if is_instance_valid(_senses):
		_senses.free()
	get_tree().paused = false


# --- Blood Bolt --------------------------------------------------------------------------------------------

# Shadow Step was removed in M14 (plan E1): Blood Veil took over its destination rule (through enemies, never
# walls, never ending inside anything); tests/m14/combat_veil_scene_test.gd.


# --- Enhanced Senses: free since M14 F2 (it cost 1 Blood a second in M8 plan D6) -------------------------

func test_senses_stay_on_until_toggled_off() -> void:
	_make_senses()
	assert_bool(_senses.toggle()).is_true()
	assert_bool(_senses.is_active()).is_true()
	for _i: int in 10:
		_senses._process(1.0)
	assert_bool(_senses.is_active()).is_true()
	_senses._process(0.5)
	assert_bool(_senses.is_active()).is_true()
	assert_bool(_senses.toggle()).is_true()
	assert_bool(_senses.is_active()).is_false()


## A wait condition for `node` being freed. It captures the id, not the node, so no freed capture is called.
func _freed(node: Node) -> Callable:
	var id := node.get_instance_id()
	return func() -> bool: return not is_instance_id_valid(id)


func _make_senses() -> void:
	_senses = EnhancedSenses.new()
	_senses.transition_check = func() -> bool: return false
	get_tree().root.add_child(_senses)

