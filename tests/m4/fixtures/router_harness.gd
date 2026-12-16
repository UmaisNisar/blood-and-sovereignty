extends Node
## A stand-in for Main in SceneRouter's tests: World/WorldRoot, a recording camera, a ScreenFade on its
## own layer and the real player scene. `attach()` hands them to a router with the fixture registry and
## instant fades (which still take a frame each). Freeing the harness frees everything it built.

const RouterScript := preload("res://core/autoload/scene_router.gd")
const FakeCamera := preload("res://tests/m4/fixtures/router_fake_camera.gd")
const REGISTRY_PATH := "res://tests/m4/fixtures/router_registry.tres"
const PLAYER_SCENE: PackedScene = preload("res://actors/player/player.tscn")

var world_root: Node2D = Node2D.new()
var camera: FakeCamera = FakeCamera.new()
var fade: ScreenFade = ScreenFade.new()
var player: Player = PLAYER_SCENE.instantiate() as Player


func _init() -> void:
	var world := Node2D.new()
	world.name = "World"
	world_root.name = "WorldRoot"
	world.add_child(world_root)
	world.add_child(camera)
	add_child(world)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(fade)
	add_child(layer)


## Sets `router` up with this harness. Works for a router instance and for the SceneRouter autoload.
func attach(router: RouterScript) -> void:
	router.setup(world_root, player, camera, fade)
	router.registry = load(REGISTRY_PATH) as LocationRegistry
	router.fade_out_seconds = 0.0
	router.fade_in_seconds = 0.0
	router.first_fade_in_seconds = 0.0


func _notification(what: int) -> void:
	# The player is freed with its location; free it here if no location ever took it.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(player) and player.get_parent() == null:
		player.free()
