extends GdUnitTestSuite
## Health at dawn (M9 plan D12): dawn is a checkpoint (M8 plan D9), so Respawn restores Adrian's Health when
## the night cycle sends `dawn_reported`, exactly as at a save point: a living Adrian gets full Health, a
## dead one is left to the respawn. It follows the NightCycle autoload unless a stand-in is injected, does
## nothing when there is no `dawn_reported` to follow, and lets go of the signal when it leaves the tree.
## The M8 stand-in player and router (tests/m8/fixtures/respawn_fake_*).

const FakePlayer := preload("res://tests/m8/fixtures/respawn_fake_player.gd")
const FakeRouter := preload("res://tests/m8/fixtures/respawn_fake_router.gd")
const FakeNightCycle := preload("res://tests/m9/fixtures/headquarters_fake_night_cycle.gd")

var _player: FakePlayer
var _router: FakeRouter


func before_test() -> void:
	_player = auto_free(FakePlayer.new()) as FakePlayer
	add_child(_player)
	_router = auto_free(FakeRouter.new()) as FakeRouter
	add_child(_router)


## A Respawn for the stand-in player; `night_cycle` is injected unless it is null.
func _make_respawn(night_cycle: Node) -> Respawn:
	var respawn := Respawn.new()
	respawn.player = _player
	respawn.router = _router
	respawn.night_cycle = night_cycle
	respawn.checkpoint_source = func() -> Dictionary: return {}
	add_child(auto_free(respawn) as Respawn)
	return respawn


func _hurt_to(health: int) -> void:
	_player.hurt(_player.health.current - health)
	assert_int(_player.health.current).is_equal(health)


func test_dawn_restores_a_hurt_adrian_to_full_health() -> void:
	var night := auto_free(FakeNightCycle.new()) as Node
	add_child(night)
	_make_respawn(night)
	_hurt_to(3)

	night.emit_signal(&"dawn_reported", DawnReport.new())

	assert_int(_player.health.current).is_equal(_player.health.maximum)
	assert_int(_player.revives).is_equal(0)


func test_a_dead_adrian_is_left_to_the_respawn_at_dawn() -> void:
	var night := auto_free(FakeNightCycle.new()) as Node
	add_child(night)
	_make_respawn(night)
	_hurt_to(0)

	night.emit_signal(&"dawn_reported", DawnReport.new())

	assert_bool(_player.is_dead()).is_true()
	assert_int(_player.revives).is_equal(0)


## Without an injected stand-in it follows the real NightCycle autoload's signal.
func test_without_a_stand_in_it_follows_the_night_cycle_autoload() -> void:
	var respawn := _make_respawn(null)
	assert_object(respawn.night_cycle).is_same(NightCycle)
	_hurt_to(5)

	NightCycle.dawn_reported.emit(DawnReport.new())

	assert_int(_player.health.current).is_equal(_player.health.maximum)


## A night cycle without the signal (a plain node) is ignored without an error; leaving the tree lets go.
func test_no_signal_to_follow_is_fine_and_leaving_the_tree_disconnects() -> void:
	var plain := auto_free(Node.new()) as Node
	add_child(plain)
	await assert_error(func() -> void: _make_respawn(plain)).is_success()
	var night := auto_free(FakeNightCycle.new()) as Node
	add_child(night)
	var respawn := _make_respawn(night)
	assert_bool(night.is_connected(&"dawn_reported", respawn._on_dawn_reported)).is_true()

	remove_child(respawn)
	_hurt_to(4)
	night.emit_signal(&"dawn_reported", DawnReport.new())

	assert_bool(night.is_connected(&"dawn_reported", respawn._on_dawn_reported)).is_false()
	assert_int(_player.health.current).is_equal(4)
