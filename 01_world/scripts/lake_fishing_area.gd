extends Area2D

# Area interaksi danau: saat dekat danau, player bisa memancing.
@export var fishing_scene: PackedScene = preload("res://01_world/scenes/fishing_system.tscn")

@onready var prompt_label: Label = get_node_or_null("PromptLabel") as Label

var _player_in_area: bool = false
var _active_fishing: Node = null

# Pool hasil mancing (termasuk kayu). Rarity: Paus/Bebek = legend, Hiu/Ikan Pedang = epic, sisanya common.
var _catch_pool: Array[Dictionary] = [
	{"fish": preload("res://01_world/assets/fish/Paus.tres"), "item": preload("res://01_world/assets/inventory/items/paus.tres"), "rarity": "legend", "weight": 2},
	{"fish": preload("res://01_world/assets/fish/Bebek.tres"), "item": preload("res://01_world/assets/inventory/items/bebek.tres"), "rarity": "legend", "weight": 2},
	{"fish": preload("res://01_world/assets/fish/Hiu.tres"), "item": preload("res://01_world/assets/inventory/items/hiu.tres"), "rarity": "epic", "weight": 6},
	{"fish": preload("res://01_world/assets/fish/IkanPedang.tres"), "item": preload("res://01_world/assets/inventory/items/ikan_pedang.tres"), "rarity": "epic", "weight": 6},
	{"fish": preload("res://01_world/assets/fish/IkanBuntal.tres"), "item": preload("res://01_world/assets/inventory/items/ikan_buntal.tres"), "rarity": "epic", "weight": 10},
	{"fish": preload("res://01_world/assets/fish/Nemo.tres"), "item": preload("res://01_world/assets/inventory/items/nemo.tres"), "rarity": "common", "weight": 18},
	{"fish": preload("res://01_world/assets/fish/IwakRandom.tres"), "item": preload("res://01_world/assets/inventory/items/iwak_random.tres"), "rarity": "common", "weight": 20},
	{"fish": preload("res://01_world/assets/fish/Kayu.tres"), "item": preload("res://01_world/assets/inventory/items/kayu.tres"), "rarity": "common", "weight": 16},
]

var _pending_reward_item: InvItem = null


func _ready() -> void:
	# Dipakai batu portal agar tidak menarik player saat di area danau.
	add_to_group("FishingArea")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	pass


func _input(event: InputEvent) -> void:
	if not _player_in_area or _active_fishing != null:
		return
	# Jangan mulai mancing saat shop sedang terbuka.
	var shop: Node = get_tree().get_first_node_in_group("Shop")
	if shop != null and shop.has_method("is_shop_open") and bool(shop.call("is_shop_open")):
		return
	# Mulai mancing dengan tombol E (interact).
	if event.is_action_pressed("interact"):
		_start_fishing()
		get_viewport().set_input_as_handled()
	pass


func _start_fishing() -> void:
	if fishing_scene == null:
		return
	# Sembunyikan prompt saat minigame aktif.
	if prompt_label != null:
		prompt_label.visible = false

	var fishing: Node = fishing_scene.instantiate()
	_active_fishing = fishing

	# Pilih hasil tangkapan (ikan/kayu) sebelum minigame mulai.
	var catch_data: Dictionary = _roll_catch()
	var selected_fish: FishType = catch_data.get("fish", null) as FishType
	_pending_reward_item = catch_data.get("item", null) as InvItem
	if selected_fish != null:
		fishing.set("fish", selected_fish)

	get_tree().current_scene.add_child(fishing)

	# Tangkap hasil fishing lalu bersihkan UI.
	if fishing.has_signal("fishing_finished"):
		fishing.connect("fishing_finished", Callable(self, "_on_fishing_finished"))
	pass


@export var fish_reward_item: InvItem = preload("res://01_world/assets/inventory/items/fish.tres")


func _on_fishing_finished(success: bool, _fish: Variant, _value: int) -> void:
	if success:
		_give_fish_to_player()

	if _active_fishing != null and is_instance_valid(_active_fishing):
		_active_fishing.queue_free()
	_active_fishing = null
	_pending_reward_item = null

	# Tampilkan prompt lagi jika masih di area danau.
	if prompt_label != null:
		prompt_label.visible = _player_in_area
	pass


func _on_body_entered(body: Node2D) -> void:
	if not _is_player(body):
		return
	_player_in_area = true
	if prompt_label != null and _active_fishing == null:
		prompt_label.visible = true
	pass


func _on_body_exited(body: Node2D) -> void:
	if not _is_player(body):
		return
	_player_in_area = false
	if prompt_label != null:
		prompt_label.visible = false
	pass


func _is_player(body: Node2D) -> bool:
	return body != null and (body.is_in_group("Player") or body.name == "Player")


func _give_fish_to_player() -> void:
	var reward: InvItem = _pending_reward_item if _pending_reward_item != null else fish_reward_item
	if reward == null:
		return
	var player: Node = get_tree().get_first_node_in_group("Player")
	if player == null:
		var scene: Node = get_tree().current_scene
		if scene != null:
			player = scene.find_child("Player", true, false)
	if player == null:
		return
	if player.has_method("collect"):
		player.call("collect", reward)
		_refresh_inventory_ui()
	pass


func _roll_catch() -> Dictionary:
	var total: int = 0
	for entry: Dictionary in _catch_pool:
		total += int(entry.get("weight", 0))
	if total <= 0:
		return {}

	var roll: int = randi_range(1, total)
	var acc: int = 0
	for entry: Dictionary in _catch_pool:
		acc += int(entry.get("weight", 0))
		if roll <= acc:
			return entry
	return _catch_pool[_catch_pool.size() - 1]


func _refresh_inventory_ui() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var inv_ui: Node = scene.find_child("Inv_UI", true, false)
	if inv_ui != null and inv_ui.has_method("update_slots"):
		inv_ui.call("update_slots")
	pass
