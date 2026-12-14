extends Control

# UI inventory milik player world 01.
@onready var inv: Inv = get_parent().inv
@onready var slots: Array = $NinePatchRect/GridContainer.get_children()
@onready var gold_label: Label = $GoldLabel

var is_open: bool = false


func _ready() -> void:
	# Dipakai Shop autoload untuk menemukan inventory UI.
	add_to_group("InventoryUI")

	# Inventory ini anak Player (world-space) dan Player di-reparent ke layer Tree untuk y-sort.
	# Tanpa z_index, tile pohon dengan Y lebih besar tergambar DI DEPAN inventory.
	# z_index absolut yang tinggi memaksa UI selalu di atas semua tile/pohon.
	z_as_relative = false
	z_index = 100

	# Beri index ke tiap slot UI supaya bisa dipakai saat jual.
	for i: int in range(slots.size()):
		if slots[i].has_method("set_slot_index"):
			slots[i].call("set_slot_index", i)

	update_slots()
	_update_gold_label()
	if not SaveManager.gold_changed.is_connected(_on_gold_changed):
		SaveManager.gold_changed.connect(_on_gold_changed)
	close()
	pass


func _on_gold_changed(_new_gold: int) -> void:
	_update_gold_label()


func update_slots() -> void:
	if inv == null:
		_update_gold_label()
		return

	for i: int in range(min(inv.slots.size(), slots.size())):
		slots[i].update(inv.slots[i])
	_update_gold_label()
	pass


func _unhandled_input(event: InputEvent) -> void:
	# Toggle inventory pakai tombol I.
	if not event.is_action_pressed("inventory"):
		return

	if is_open:
		close()
	else:
		open()
	get_viewport().set_input_as_handled()
	pass


func open() -> void:
	_update_gold_label()
	visible = true
	is_open = true
	pass


func close() -> void:
	if not is_inside_tree():
		return
	# Saat shop terbuka, inventory dipaksa tampil; jangan ditutup manual.
	var shop_node: Node = get_tree().get_first_node_in_group("Shop")
	if shop_node != null and bool(shop_node.call("is_shop_open")):
		return

	visible = false
	is_open = false
	pass


func _update_gold_label() -> void:
	if gold_label == null:
		return
	gold_label.text = "Gold : " + str(SaveManager.gold)
