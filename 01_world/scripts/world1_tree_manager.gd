extends Node2D

## Logic pohon world 01. Node pohon (Tree_0, Tree_1, ...) sudah di-bake
## sebagai Node2D + Sprite2D di main.tscn, jadi script ini tinggal mengelola
## tebang, collision, respawn, dan prompt.
## Interface ke player tetap sama: chop_near() dan is_chopping().

@export var chop_duration: float = 2.0
@export var respawn_seconds: float = 30.0
## Collision kecil di kaki batang, bukan seluruh daun.
@export var trunk_collision_size: Vector2 = Vector2(16, 10)
@export var trunk_collision_offset: Vector2 = Vector2(0, -4)
@export var wood_drop_item: InvItem = preload("res://01_world/assets/inventory/items/kayu.tres")
@export var wood_drop_min: int = 1
@export var wood_drop_max: int = 5
@export var chop_prompt_text: String = "Tekan E untuk tebang pohon"

var _trees: Array[Dictionary] = []

var _active_tree: Dictionary = {}
var _active_player: Node2D = null
var _active_start_pos: Vector2 = Vector2.ZERO
var _active_progress: float = 0.0
var _active_bar: ProgressBar = null
var _prompt_label: Label = null


func _ready() -> void:
	_collect_trees()
	_ensure_prompt_label()


## Ambil semua node pohon yang sudah ada di Main (Tree_0, Tree_1, ...).
func _collect_trees() -> void:
	_trees.clear()
	var parent: Node = get_parent()
	if parent == null:
		return
	for child: Node in parent.get_children():
		if child == self:
			continue
		if child is Node2D and String(child.name).begins_with("Tree_"):
			var body: StaticBody2D = child.get_node_or_null("TrunkCollision") as StaticBody2D
			_trees.append({"node": child, "body": body, "alive": true})


func _process(delta: float) -> void:
	_update_prompt()

	if _active_tree.is_empty():
		return
	if _active_player == null or not is_instance_valid(_active_player):
		_cancel_chop()
		return

	var moved: bool = _active_player.global_position.distance_to(_active_start_pos) > 2.0
	var moving_now: bool = false
	if _active_player is CharacterBody2D:
		moving_now = (_active_player as CharacterBody2D).velocity.length() > 1.0
	if moved or moving_now:
		_cancel_chop()
		return

	_active_progress += delta
	_update_chop_bar()
	if _active_progress >= chop_duration:
		_complete_chop()


#region /// Interface untuk player
func is_chopping() -> bool:
	return not _active_tree.is_empty()


func chop_near(world_pos: Vector2, max_distance: float = 28.0) -> bool:
	if not _active_tree.is_empty():
		return true

	var target: Dictionary = _find_nearest_tree(world_pos, max_distance)
	if target.is_empty():
		return false
	return _start_chop(target)


func _find_nearest_tree(world_pos: Vector2, max_distance: float) -> Dictionary:
	var best: Dictionary = {}
	var best_dist: float = max_distance
	for tree: Dictionary in _trees:
		if not bool(tree.get("alive", false)):
			continue
		var node: Node2D = tree.get("node", null) as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var d: float = world_pos.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = tree
	return best


func _start_chop(tree: Dictionary) -> bool:
	var player: Node2D = _get_player()
	if player == null:
		return false
	if player is CharacterBody2D and (player as CharacterBody2D).velocity.length() > 1.0:
		return false

	_active_tree = tree
	_active_player = player
	_active_start_pos = player.global_position
	_active_progress = 0.0
	var node: Node2D = tree.get("node", null) as Node2D
	_show_chop_bar(node.global_position if node != null else player.global_position)
	return true
#endregion


#region /// Progress bar & hasil tebang
func _show_chop_bar(world_pos: Vector2) -> void:
	_hide_chop_bar()

	var bar: ProgressBar = ProgressBar.new()
	bar.size = Vector2(28, 5)
	bar.position = world_pos - global_position + Vector2(-14, -26)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.z_index = 20
	add_child(bar)
	_active_bar = bar

	if _prompt_label != null:
		_prompt_label.visible = false


func _update_chop_bar() -> void:
	if _active_bar != null:
		_active_bar.value = (_active_progress / chop_duration) * 100.0


func _hide_chop_bar() -> void:
	if _active_bar != null and is_instance_valid(_active_bar):
		_active_bar.queue_free()
	_active_bar = null


func _cancel_chop() -> void:
	_hide_chop_bar()
	_active_tree = {}
	_active_player = null
	_active_progress = 0.0


func _complete_chop() -> void:
	var tree: Dictionary = _active_tree
	_hide_chop_bar()
	_active_tree = {}
	_active_player = null
	_active_progress = 0.0
	_destroy_tree(tree)


func _destroy_tree(tree: Dictionary) -> void:
	if tree.is_empty():
		return
	tree["alive"] = false

	var node: Node2D = tree.get("node", null) as Node2D
	var body: StaticBody2D = tree.get("body", null) as StaticBody2D
	if body != null and is_instance_valid(body):
		body.process_mode = Node.PROCESS_MODE_DISABLED

	if node != null and is_instance_valid(node):
		var tween: Tween = node.create_tween()
		tween.tween_property(node, "modulate:a", 0.0, 0.25)
		tween.tween_callback(func() -> void: node.visible = false)

	_give_wood_to_player()

	var timer: Timer = Timer.new()
	timer.wait_time = respawn_seconds
	timer.one_shot = true
	add_child(timer)
	timer.timeout.connect(func() -> void:
		_respawn_tree(tree)
		timer.queue_free()
	)
	timer.start()


func _respawn_tree(tree: Dictionary) -> void:
	if tree.is_empty():
		return
	var node: Node2D = tree.get("node", null) as Node2D
	var body: StaticBody2D = tree.get("body", null) as StaticBody2D
	if node == null or not is_instance_valid(node):
		return

	node.visible = true
	node.modulate.a = 1.0
	if body != null and is_instance_valid(body):
		body.process_mode = Node.PROCESS_MODE_INHERIT
	tree["alive"] = true


func _give_wood_to_player() -> void:
	if wood_drop_item == null:
		return
	var player: Node = _get_player()
	if player == null or not player.has_method("collect"):
		return

	var wood_count: int = randi_range(maxi(1, wood_drop_min), maxi(wood_drop_min, wood_drop_max))
	for i: int in range(wood_count):
		player.call("collect", wood_drop_item)
	_refresh_inventory_ui()
#endregion


#region /// Prompt
func _ensure_prompt_label() -> void:
	if _prompt_label != null and is_instance_valid(_prompt_label):
		return
	var label: Label = Label.new()
	label.name = "TreeChopPrompt"
	label.text = chop_prompt_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(120, 14)
	label.add_theme_font_size_override("font_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	label.z_index = 20
	add_child(label)
	_prompt_label = label


func _update_prompt() -> void:
	if _prompt_label == null or not is_instance_valid(_prompt_label):
		return
	if not _active_tree.is_empty():
		_prompt_label.visible = false
		return

	var scene: Node = get_tree().current_scene
	if scene != null and scene.find_child("FishingSystem", true, false) != null:
		_prompt_label.visible = false
		return

	var player: Node2D = _get_player()
	if player == null:
		_prompt_label.visible = false
		return

	var target_pos: Vector2 = player.global_position
	if "last_direction" in player:
		var dir_val: Variant = player.get("last_direction")
		if typeof(dir_val) == TYPE_VECTOR2:
			var dir: Vector2 = dir_val as Vector2
			if dir.length() > 0.01:
				target_pos += dir.normalized() * 18.0

	var target: Dictionary = _find_nearest_tree(target_pos, 28.0)
	if target.is_empty():
		target = _find_nearest_tree(player.global_position, 24.0)

	if target.is_empty():
		_prompt_label.visible = false
		return

	var tree_node: Node2D = target.get("node", null) as Node2D
	if tree_node == null:
		_prompt_label.visible = false
		return
	_prompt_label.position = tree_node.global_position - global_position + Vector2(-60, -52)
	_prompt_label.visible = true
#endregion


func _get_player() -> Node2D:
	var player: Node2D = get_tree().get_first_node_in_group("Player") as Node2D
	if player != null:
		return player
	var scene: Node = get_tree().current_scene
	if scene != null:
		player = scene.find_child("Player", true, false) as Node2D
	return player


func _refresh_inventory_ui() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var inv_ui: Node = scene.find_child("Inv_UI", true, false)
	if inv_ui != null and inv_ui.has_method("update_slots"):
		inv_ui.call("update_slots")
