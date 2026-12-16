class_name SensesFigures
extends RefCounted
## The figures Enhanced Senses outlines (M14 plan E12), drawn by SensesSilhouette on the rim layer:
## - **Nearby enemies:** every enemy (group `enemies`; a defeated one has left it) whose feet are within `radius`
##   of Adrian's, through walls and props, coloured by its stance (EnemyStance.COLOURS: calm Night 7, suspicious
##   Candle 4, alert Crimson 4, the colours its cone or ring already uses), so its awareness reads at a glance.
##   It fades out over the last `fade_band` px of the radius, so a patrol crossing the edge doesn't pop. Nothing
##   beyond the radius: Senses is a sense, not a map (decision B3-1).
## - **Important characters:** a SensesHighlight of kind KEY on a character registers its sprite here (a
##   character's own body would hide a SensesRim, and its frames change).
## Off (strength about 0) every enemy silhouette is freed; registered ones are kept but hidden.

const ENEMY_GROUP := &"enemies"
const PLAYER_GROUP := &"player"

var radius: float = 128.0
var fade_band: float = 16.0

var _layer: CanvasLayer
## Enemy -> its silhouette.
var _enemies: Dictionary[Node, SensesSilhouette] = {}
## A registered component -> its silhouettes.
var _registered: Dictionary[Node, Array] = {}


func _init(layer: CanvasLayer) -> void:
	_layer = layer


## Outlines `figure` (a character's Sprite2D or AnimatedSprite2D) in `tint` while Senses is on, under `component`.
func add(component: Node, figure: CanvasItem, tint: Color) -> void:
	remove(component)
	var made := SensesSilhouette.create(figure, _layer, tint)
	_registered[component] = [made] if made != null else []


func remove(component: Node) -> void:
	if not _registered.has(component):
		return
	for silhouette: SensesSilhouette in _registered[component]:
		silhouette.free_nodes()
	_registered.erase(component)


## One frame at Senses `strength`.
func update(tree: SceneTree, strength: float) -> void:
	for component: Node in _registered.keys():
		if not is_instance_valid(component):
			remove(component)
			continue
		for silhouette: SensesSilhouette in _registered[component]:
			silhouette.update(strength)
	_update_enemies(tree, strength)


## The enemies outlined now and their silhouettes (tests, captures).
func enemy_silhouettes() -> Dictionary[Node, SensesSilhouette]:
	return _enemies


func registered(component: Node) -> Array[SensesSilhouette]:
	var found: Array[SensesSilhouette] = []
	if _registered.has(component):
		found.assign(_registered[component])
	return found


## How strongly an enemy `distance` px from Adrian shows: 1 inside, falling to 0 over the last `fade_band` px.
static func reach(distance: float, within: float, band: float) -> float:
	if distance > within:
		return 0.0
	if band <= 0.0:
		return 1.0
	return clampf((within - distance) / band, 0.0, 1.0)


func _update_enemies(tree: SceneTree, strength: float) -> void:
	var player := tree.get_first_node_in_group(PLAYER_GROUP) as Node2D if tree != null else null
	var seen: Dictionary[Node, bool] = {}
	if strength > SensesRim.VISIBLE_STRENGTH and player != null:
		for node: Node in tree.get_nodes_in_group(ENEMY_GROUP):
			var enemy := node as Node2D
			if enemy == null:
				continue
			var fade: float = reach(enemy.global_position.distance_to(player.global_position), radius, fade_band)
			if fade <= 0.0:
				continue
			var silhouette: SensesSilhouette = _enemies.get(enemy, null)
			if silhouette == null:
				silhouette = SensesSilhouette.create(enemy.get_node_or_null(^"Sprite") as CanvasItem, _layer, Color.WHITE)
				if silhouette == null:
					continue
				_enemies[enemy] = silhouette
			silhouette.colour = _stance_colour(enemy)
			silhouette.update(strength * fade)
			seen[enemy] = true
	for enemy: Node in _enemies.keys():
		if not seen.has(enemy):
			_enemies[enemy].free_nodes()
			_enemies.erase(enemy)


static func _stance_colour(enemy: Node) -> Color:
	if enemy.has_method(&"get_stance"):
		return EnemyStance.COLOURS.get(enemy.call(&"get_stance"), EnemyStance.COLOURS[EnemyStance.Stance.CALM])
	return EnemyStance.COLOURS[EnemyStance.Stance.CALM]
