extends Control

# Shop system: beli/jual item. Didaftarkan sebagai autoload "Shop".
# Membuka shop juga memaksa inventory UI tampil.

@export var shop_slot_node: PackedScene = preload("res://01_world/scenes/shop_slot.tscn")
@export var shop_items: Array[InvItem] = []
@export var shop_container: VBoxContainer

@export var sell_multiplier: float = 1.0

@onready var currency_label: Label = $UI/Currency
@onready var sfx_player: AudioStreamPlayer = $SFX
@onready var scroll_container: ScrollContainer = $UI/Panel/ScrollContainer

var gold: int = 0:
	set(value):
		gold = max(0, value)
		if is_node_ready() and currency_label != null:
			currency_label.text = "Gold : " + str(gold)

enum MODE { ON, OFF }
var mode: MODE = MODE.OFF:
	set(value):
		mode = value
		if is_node_ready():
			_apply_mode()

# Player hanya bisa interact shop saat berada di area/layer shop.
var player_in_shop_area: bool = false


func _ready() -> void:
	# Dipakai SaveManager / inventory UI untuk menemukan shop di scene mana pun.
	add_to_group("Shop")

	# SFX placeholder bawaan proyek.
	if sfx_player.stream == null:
		sfx_player.stream = load("res://00_global/audio/ui_audio/ui_select_audio.wav")

	# Sembunyikan scrollbar tapi tetap bisa scroll dengan mouse wheel.
	var v_scroll: ScrollBar = scroll_container.get_v_scroll_bar()
	v_scroll.modulate.a = 0.0
	v_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Uang shop = uang player (satu sumber: SaveManager).
	gold = SaveManager.gold
	load_shop_inventory()
	mode = MODE.OFF
	pass


func _input(event: InputEvent) -> void:
	# Shop hanya bisa dibuka lewat interaksi saat player ada di area shop.
	if not player_in_shop_area:
		return
	if event.is_action_pressed("interact"):
		if mode == MODE.OFF:
			mode = MODE.ON
		else:
			mode = MODE.OFF
		get_viewport().set_input_as_handled()
	pass


func enter_shop_area() -> void:
	player_in_shop_area = true
	pass


func exit_shop_area() -> void:
	player_in_shop_area = false
	# Tutup shop saat keluar area agar tidak bisa dipakai dari luar layer shop.
	if mode == MODE.ON:
		mode = MODE.OFF
	pass


func is_shop_open() -> bool:
	return mode == MODE.ON


func is_player_in_shop_area() -> bool:
	return player_in_shop_area


func _apply_mode() -> void:
	var ui: CanvasLayer = $UI
	var inv_ui: Control = _get_inventory_ui()

	if mode == MODE.OFF:
		ui.visible = false
		if inv_ui != null and inv_ui.has_method("close"):
			# close() akan menutup karena mode sudah OFF.
			inv_ui.call("close")
	else:
		ui.visible = true
		if inv_ui != null and inv_ui.has_method("open"):
			inv_ui.call("open")
			# Pastikan refresh tampilan slot.
			if inv_ui.has_method("update_slots"):
				inv_ui.call("update_slots")

	_play_ui_sfx("res://00_global/audio/ui_audio/ui_woosh.wav")
	pass


func load_shop_inventory() -> void:
	if shop_container == null:
		return

	# Hapus slot lama.
	for child: Node in shop_container.get_children():
		child.queue_free()

	# Buat slot baru dari daftar item.
	for shop_item: InvItem in shop_items:
		if shop_slot_node == null:
			continue
		var slot_instance: Node = shop_slot_node.instantiate()
		slot_instance.set("item", shop_item)
		if slot_instance.has_signal("slot_clicked"):
			# Klik slot shop = beli item.
			slot_instance.connect("slot_clicked", Callable(self, "buy_item"))
		shop_container.add_child(slot_instance)
	pass


func buy_item(item: InvItem) -> void:
	if item == null:
		return

	# Cek gold cukup.
	if gold < item.price:
		_play_ui_sfx("res://00_global/audio/ui_audio/ui_error_audio.wav")
		return

	var inv: Inv = _get_player_inventory()
	if inv == null:
		_play_ui_sfx("res://00_global/audio/ui_audio/ui_error_audio.wav")
		return

	# Coba tambah dulu; kalau inventory penuh, jangan potong gold.
	var added: bool = inv.insert(item)
	if not added:
		_play_ui_sfx("res://00_global/audio/ui_audio/ui_error_audio.wav")
		return
	
	# Gold yang berubah langsung di-save (dan disinkronkan ke label shop).
	SaveManager.add_gold(-item.price)
	SaveManager.on_inventory_changed(_get_player())
	_refresh_inventory_ui()
	_play_ui_sfx("res://00_global/audio/ui_audio/ui_success_audio.wav")
	pass


func sell_item(item: InvItem) -> void:
	if item == null:
		return

	var sell_price: int = int(round(float(item.price) * sell_multiplier))
	# Uang dari jual item langsung di-save (dan disinkronkan ke label shop).
	SaveManager.add_gold(sell_price)
	_play_ui_sfx("res://00_global/audio/ui_audio/ui_bloop_audio.wav")
	pass


func sell_matching_item(item: InvItem) -> void:
	if item == null:
		return

	var inv: Inv = _get_player_inventory()
	if inv == null:
		_play_ui_sfx("res://00_global/audio/ui_audio/ui_error_audio.wav")
		return

	var slot_index: int = _find_item_slot_index(inv, item)
	if slot_index == -1:
		_play_ui_sfx("res://00_global/audio/ui_audio/ui_error_audio.wav")
		return

	# Kurangi 1 item dari inventory lalu tambah gold.
	if inv.remove_one_from_slot(slot_index):
		sell_item(item)
		_refresh_inventory_ui()
	else:
		_play_ui_sfx("res://00_global/audio/ui_audio/ui_error_audio.wav")
	pass


func _find_item_slot_index(inv: Inv, item: InvItem) -> int:
	for i: int in range(inv.slots.size()):
		var slot: InvSlot = inv.slots[i]
		if slot == null or slot.item == null or slot.amount <= 0:
			continue
		if slot.item == item:
			return i
		if item.name != "" and slot.item.name == item.name:
			return i
	return -1


func _get_inventory_ui() -> Control:
	var node: Node = get_tree().get_first_node_in_group("InventoryUI")
	if node is Control:
		return node as Control

	# Fallback: cari Inv_UI di scene aktif.
	var current: Node = get_tree().current_scene
	if current == null:
		return null
	return _find_node_by_name(current, "Inv_UI") as Control


func _get_player() -> Node:
	return get_tree().get_first_node_in_group("Player")


func _get_player_inventory() -> Inv:
	var inv_ui: Control = _get_inventory_ui()
	if inv_ui == null:
		return null
	var inv_value: Variant = inv_ui.get("inv")
	if inv_value is Inv:
		return inv_value as Inv
	return null


func _refresh_inventory_ui() -> void:
	var inv_ui: Control = _get_inventory_ui()
	if inv_ui != null and inv_ui.has_method("update_slots"):
		inv_ui.call("update_slots")
	pass


func _find_node_by_name(root: Node, node_name: String) -> Node:
	if root.name == node_name:
		return root
	for child: Node in root.get_children():
		var found: Node = _find_node_by_name(child, node_name)
		if found != null:
			return found
	return null


func _play_ui_sfx(path: String) -> void:
	if sfx_player == null:
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	sfx_player.stream = stream
	sfx_player.play()
	pass
