extends Area2D

# Batu portal world 01 -> world 02.
# Saat player mendekat, batu menarik player masuk dengan sendirinya.

@export var influence_radius: float = 72.0
@export var lock_radius: float = 40.0
@export var enter_radius: float = 14.0
@export var outer_pull_speed: float = 38.0
@export var inner_pull_speed: float = 230.0
@export var pull_acceleration: float = 260.0

@onready var sprite: Sprite2D = $Sprite2D

var _player: Node2D = null
var _pull_speed: float = 0.0
var _locked: bool = false
var _entered: bool = false
var _pulse_time: float = 0.0


func _ready() -> void:
	_pulse_time = randf() * TAU
	pass


func _process(delta: float) -> void:
	# Denyut kecil supaya batu terlihat hidup.
	_pulse_time += delta
	if sprite != null:
		var pulse: float = 1.0 + sin(_pulse_time * 3.0) * 0.06
		sprite.scale = Vector2.ONE * pulse


func _physics_process(delta: float) -> void:
	if _entered:
		return
	if _player == null or not is_instance_valid(_player):
		_player = _find_player()
		if _player == null:
			return
	if _should_wait():
		return

	var distance: float = global_position.distance_to(_player.global_position)
	if distance > influence_radius:
		_pull_speed = 0.0
		return

	# Makin dekat, tarikan makin kuat.
	var closeness: float = clampf(1.0 - distance / influence_radius, 0.0, 1.0)
	var target_speed: float = lerpf(outer_pull_speed, inner_pull_speed, closeness)
	_pull_speed = move_toward(_pull_speed, target_speed, pull_acceleration * delta)

	_player.global_position = _player.global_position.move_toward(
		global_position, _pull_speed * delta
	)

	# Di dalam radius lock player tidak bisa kabur lagi.
	if distance <= lock_radius and not _locked:
		_locked = true
		_lock_player()

	if distance <= enter_radius:
		_enter_stone()


func _find_player() -> Node2D:
	var node: Node = get_tree().get_first_node_in_group("Player")
	if node is Node2D:
		return node as Node2D
	var scene: Node = get_tree().current_scene
	if scene != null:
		node = scene.find_child("Player", true, false)
		if node is Node2D:
			return node as Node2D
	return null


func _should_wait() -> bool:
	# Jangan tarik player saat sedang sibuk dengan aktivitas world 01.
	var scene: Node = get_tree().current_scene
	if scene == null:
		return false
	if scene.find_child("FishingSystem", true, false) != null:
		return true
	for area: Node in get_tree().get_nodes_in_group("FishingArea"):
		if area is Area2D and _player != null and (area as Area2D).overlaps_body(_player):
			return true
	var shop: Node = get_tree().get_first_node_in_group("Shop")
	if shop != null and bool(shop.call("is_shop_open")):
		return true
	return false


func _lock_player() -> void:
	if _player is CharacterBody2D:
		(_player as CharacterBody2D).velocity = Vector2.ZERO
	_player.set_physics_process(false)


func _enter_stone() -> void:
	if _entered:
		return
	_entered = true
	SaveManager.enter_world2()
