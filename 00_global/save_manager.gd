extends Node

# Dipancarkan setiap uang berubah (shop, hadiah, penalti, load save).
signal gold_changed(new_gold: int)

const SLOT: Array[String] = [
	"save_01", "save_02", "save_03"
]

const WORLD1_PATH: String = "res://01_world/scenes/main.tscn"
const WORLD2_PATH: String = "res://02_world/levels/battle/platformer.tscn"
const WORLD1_SPAWN: Vector2 = Vector2(238.0, 141.0)
const STARTING_GOLD: int = 500
const DEFEAT_GOLD_PENALTY: int = 100
const AUTOSAVE_INTERVAL: float = 120.0
const BOSS_REWARD_ITEM: InvItem = preload("res://01_world/assets/inventory/items/boss_reward.tres")

var current_slot: int = 0
var save_data: Dictionary
var discovered_area: Array = []
var persistent_data: Dictionary = {}

# Progress yang dipakai bersama oleh world 01 dan world 02.
var gold: int = STARTING_GOLD
var boss_defeated: bool = false
var inventory_data: Array = []

var _save_queued: bool = false
var _entering_world2: bool = false


func _ready() -> void:
	_start_autosave_timer()
	pass

func _start_autosave_timer() -> void:
	var timer: Timer = Timer.new()
	timer.name = "AutosaveTimer"
	timer.wait_time = AUTOSAVE_INTERVAL
	timer.autostart = true
	timer.timeout.connect(save_game)
	add_child(timer)
	pass

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F6 and not event.echo:
			save_game()
		elif event.keycode == KEY_F7 and not event.echo:
			load_game()
	
	pass
	
func create_new_game_save() -> void:
	discovered_area.clear()
	persistent_data.clear()
	inventory_data.clear()
	set_gold(STARTING_GOLD)
	boss_defeated = false
	_entering_world2 = false
	
	var new_game_scene: String = WORLD1_PATH
	discovered_area.append(new_game_scene)
	
	save_data = {
		"scene_path": new_game_scene,
		"x": WORLD1_SPAWN.x,
		"y": WORLD1_SPAWN.y,
		"hp": 20,
		"max_hp": 20,
		"dash": false,
		"double_jump": false,
		"ground_slam": false,
		"gold": gold,
		"inventory": inventory_data,
		"boss_defeated": boss_defeated,
		"discovered_area": discovered_area,
		"persistent_data": persistent_data,
	}
	
	_write_save()
	pass
	
func save_game() -> void:
	print("saving game...")
	
	if save_data.is_empty():
		return
	
	var player: Node = _get_player()
	if player == null:
		return
	
	# Inventory hanya ada di world 01. Snapshot tetap dipakai saat save di world 02.
	_capture_inventory_from_player(player)
	
	save_data["gold"] = gold
	save_data["inventory"] = inventory_data
	save_data["boss_defeated"] = boss_defeated
	save_data["discovered_area"] = discovered_area
	save_data["persistent_data"] = persistent_data
	
	# World 02 tidak menyimpan health dan posisi player.
	if is_world1():
		save_data["scene_path"] = WORLD1_PATH
		save_data["x"] = player.global_position.x
		save_data["y"] = player.global_position.y
		if "hp" in player:
			save_data["hp"] = player.hp
		if "max_hp" in player:
			save_data["max_hp"] = player.max_hp
		if "dash" in player:
			save_data["dash"] = player.dash
	
	_write_save()
	pass
	
func load_game() -> void:
	print("loading save game...")
	
	if not FileAccess.file_exists(get_file_name(current_slot)):
		return
	
	var save_file: FileAccess = FileAccess.open(get_file_name(current_slot), FileAccess.READ)
	save_data = JSON.parse_string(save_file.get_line())
	save_file.close()
	
	persistent_data = save_data.get("persistent_data", {})
	discovered_area = save_data.get("discovered_area", save_data.get("discovered_areas", []))
	set_gold(int(save_data.get("gold", STARTING_GOLD)))
	boss_defeated = bool(save_data.get("boss_defeated", false))
	inventory_data = save_data.get("inventory", [])
	_entering_world2 = false
	
	# Save lama mungkin menyimpan posisi world 02. Kembalikan ke spawn world 01.
	var saved_scene: String = str(save_data.get("scene_path", WORLD1_PATH))
	if not _is_world1_scene(saved_scene):
		save_data["x"] = WORLD1_SPAWN.x
		save_data["y"] = WORLD1_SPAWN.y
	save_data["scene_path"] = WORLD1_PATH
	
	if is_world1():
		print("[SaveManager] Already on that scene.")
		setup_player()
		return
	
	SceneManager.transition_scene(WORLD1_PATH, "", Vector2.ZERO, "up")
	
	await SceneManager.new_scene_ready
	
	setup_player()
	pass

func setup_player() -> void:
	var player: Node = await _wait_for_player()
	if player == null:
		return
	
	if "inv" in player:
		# World 01: posisi, inventory, dan gold.
		apply_world1_state(player)
		return
	
	# World 02: health dan posisi TIDAK diambil dari save.
	# Setiap masuk world 02 selalu mulai penuh dari spawn scene.
	player.hp = player.max_hp
	player.velocity = Vector2.ZERO
	if player.has_method("change_state"):
		player.change_state(player.get_node("States/Idle"))
	pass

# Dipanggil oleh player world 01 saat scene selesai dimuat.
func apply_world1_state(player: Node) -> void:
	if player == null or save_data.is_empty():
		return
	if not "inv" in player:
		return
	
	set_gold(int(save_data.get("gold", gold)))
	boss_defeated = bool(save_data.get("boss_defeated", boss_defeated))
	inventory_data = save_data.get("inventory", inventory_data)
	_entering_world2 = false
	
	_apply_boss_progress()
	_apply_inventory_to_player(player)
	_refresh_world1_ui(player)
	_sync_gold_to_shop()
	
	player.global_position = Vector2(
		save_data.get("x", WORLD1_SPAWN.x),
		save_data.get("y", WORLD1_SPAWN.y)
	)
	player.velocity = Vector2.ZERO
	pass

# Setelah boss world 02 kalah, batu portal world 02 hilang dari world 01.
func _apply_boss_progress() -> void:
	if not boss_defeated:
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var stone: Node = scene.find_child("Stone", true, false)
	if stone != null:
		stone.queue_free()
	pass

# Dipanggil setiap kali player world 01 mengambil item.
func on_inventory_changed(player: Node) -> void:
	_capture_inventory_from_player(player)
	request_save()
	pass

func add_item_to_saved_inventory(item: InvItem) -> void:
	if item == null:
		return
	
	var path: String = item.resource_path
	if path == "":
		return
	
	for entry_v: Variant in inventory_data:
		var entry: Dictionary = entry_v
		if str(entry.get("path", "")) == path:
			entry["amount"] = int(entry.get("amount", 0)) + 1
			return
	
	inventory_data.append({"path": path, "amount": 1})
	pass

func add_gold(amount: int) -> void:
	set_gold(gold + amount)
	request_save()
	pass

# Satu-satunya tempat mengubah uang. Semua UI (HUD, shop, inventory)
# mendengarkan signal gold_changed.
func set_gold(value: int) -> void:
	var clamped: int = maxi(0, value)
	if clamped != gold:
		gold = clamped
		gold_changed.emit(gold)
	_sync_gold_to_shop()
	pass

func enter_world2() -> void:
	# Simpan posisi world 01 dulu supaya bisa kembali ke tempat masuk batu.
	if _entering_world2:
		return
	_entering_world2 = true
	save_game()
	SceneManager.transition_scene(WORLD2_PATH, "", Vector2.ZERO, "down")
	pass

func reveal_world2_result() -> void:
	# Menang: hadiah sudah ditambahkan, kembali ke posisi terakhir di world 01.
	if not save_data.is_empty():
		save_data["boss_defeated"] = true
		save_data["inventory"] = inventory_data
		save_data["gold"] = gold
		save_data["scene_path"] = WORLD1_PATH
		_write_save()
	_free_current_player()
	PlayerHud.hide_boss_hp()
	SceneManager.transition_scene(WORLD1_PATH, "", Vector2.ZERO, "up")
	pass


## Dipanggil saat boss world 02 kalah (died). Hadiah khusus langsung masuk inventory.
func give_boss_reward() -> void:
	var item: InvItem = BOSS_REWARD_ITEM
	if item == null:
		return
	
	# Pastikan ada save walaupun world 02 dibuka langsung dari menu debug.
	if save_data.is_empty():
		create_new_game_save()
	
	add_item_to_saved_inventory(item)
	boss_defeated = true
	
	# World 02 tidak punya inventory; hadiah diberikan saat kembali ke world 01.
	var player: Node = _get_player()
	if player != null and "inv" in player:
		var inv: Inv = player.get("inv")
		if inv is Inv:
			inv.insert(item)
	pass

func defeat_world2() -> void:
	# Kalah: kembali ke spawn awal world 01 dan uang berkurang 100.
	if save_data.is_empty():
		create_new_game_save()
	
	set_gold(gold - DEFEAT_GOLD_PENALTY)
	
	save_data["gold"] = gold
	save_data["inventory"] = inventory_data
	save_data["scene_path"] = WORLD1_PATH
	save_data["x"] = WORLD1_SPAWN.x
	save_data["y"] = WORLD1_SPAWN.y
	_write_save()
	
	_free_current_player()
	PlayerHud.hide_boss_hp()
	SceneManager.transition_scene(WORLD1_PATH, "", Vector2.ZERO, "up")
	pass

func is_world1() -> bool:
	return _current_scene_path() == WORLD1_PATH

func is_world2() -> bool:
	return _current_scene_path() == WORLD2_PATH

func request_save() -> void:
	# Gabungkan beberapa permintaan save dalam frame yang sama.
	if _save_queued:
		return
	_save_queued = true
	call_deferred("_flush_save")
	pass

func _flush_save() -> void:
	_save_queued = false
	save_game()
	pass

func _current_scene_path() -> String:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return ""
	return scene.scene_file_path

func _is_world1_scene(scene_path: String) -> bool:
	if scene_path == WORLD1_PATH:
		return true
	return scene_path == str(ResourceUID.path_to_uid(WORLD1_PATH))

func _get_player() -> Node:
	var player: Node = get_tree().get_first_node_in_group("Player")
	if player != null:
		return player
	var scene: Node = get_tree().current_scene
	if scene != null:
		player = scene.find_child("Player", true, false)
	return player

func _wait_for_player() -> Node:
	var player: Node = _get_player()
	while player == null:
		await get_tree().process_frame
		player = _get_player()
	return player

func _capture_inventory_from_player(player: Node) -> void:
	if player == null or not "inv" in player:
		return
	
	var inv: Inv = player.get("inv")
	if inv == null:
		return
	
	inventory_data.clear()
	for slot: InvSlot in inv.slots:
		if slot == null or slot.item == null or slot.amount <= 0:
			continue
		var path: String = slot.item.resource_path
		if path == "":
			continue
		inventory_data.append({"path": path, "amount": slot.amount})
	pass

func _apply_inventory_to_player(player: Node) -> void:
	var inv: Inv = player.get("inv")
	if inv == null:
		return
	
	for slot: InvSlot in inv.slots:
		slot.item = null
		slot.amount = 0
	
	for entry_v: Variant in inventory_data:
		var entry: Dictionary = entry_v
		var path: String = str(entry.get("path", ""))
		var amount: int = int(entry.get("amount", 0))
		if path == "":
			continue
		var item: InvItem = load(path) as InvItem
		if item == null:
			continue
		for i: int in range(maxi(0, amount)):
			inv.insert(item)
	pass

func _sync_gold_to_shop() -> void:
	# Shop boleh berupa autoload (/root/Shop) atau node di scene world 01.
	var shop: Node = get_node_or_null("/root/Shop")
	if shop == null and is_inside_tree():
		shop = get_tree().get_first_node_in_group("Shop")
	if shop != null:
		shop.set("gold", gold)
	pass

# Inventory UI adalah child player dan siap sebelum player._ready(),
# jadi tampilannya harus di-refresh setelah state save dipasang.
func _refresh_world1_ui(player: Node) -> void:
	if player == null:
		return
	var inv_ui: Node = player.find_child("Inv_UI", true, false)
	if inv_ui != null and inv_ui.has_method("update_slots"):
		inv_ui.call("update_slots")
	if inv_ui != null and inv_ui.has_method("_update_gold_label"):
		inv_ui.call("_update_gold_label")
	pass

func _free_current_player() -> void:
	# Player world 02 me-reparent dirinya ke root, jadi harus dibersihkan
	# saat keluar dari world 02 agar tidak tertinggal di world 01.
	var player: Node = _get_player()
	if player != null and is_instance_valid(player):
		player.queue_free()
	pass

func _write_save() -> void:
	if save_data.is_empty():
		return
	var save_file: FileAccess = FileAccess.open(get_file_name(current_slot), FileAccess.WRITE)
	if save_file == null:
		return
	save_file.store_line(JSON.stringify(save_data))
	save_file.close()
	pass

func get_file_name(slot: int) -> String:
	return "user://" + SLOT[slot] + ".sav"

func save_file_exists(slot: int) -> bool:
	return FileAccess.file_exists(get_file_name(slot))
