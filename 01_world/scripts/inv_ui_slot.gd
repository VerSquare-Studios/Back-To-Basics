extends Panel

@onready var item_visual: Sprite2D = $CenterContainer/Panel/Item_display
@onready var amount_label: Label = $CenterContainer/Panel/Label

var _slot: InvSlot = null
var _slot_index: int = -1
var _tooltip_name: String = ""
var _tooltip_rarity: String = ""


func _ready() -> void:
	# Pastikan hover tooltip terbaca di slot ini (bukan ditangkap child control).
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cc := get_node_or_null("CenterContainer")
	if cc is Control:
		(cc as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := get_node_or_null("CenterContainer/Panel")
	if panel is Control:
		(panel as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if amount_label != null:
		amount_label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_slot_index(index: int) -> void:
	_slot_index = index


func update(slot: InvSlot) -> void:
	_slot = slot
	if slot == null or slot.item == null or slot.item.texture == null:
		item_visual.visible = false
		amount_label.visible = false
		tooltip_text = ""
		_tooltip_name = ""
		_tooltip_rarity = ""
	else:
		item_visual.visible = true
		item_visual.texture = _make_icon_texture(slot.item.texture)
		_fit_item_visual()
		amount_label.visible = slot.amount > 0
		amount_label.text = str(slot.amount)
		_tooltip_name = slot.item.name
		_tooltip_rarity = "Common"
		var rarity_val: Variant = slot.item.get("rarity")
		if rarity_val != null and str(rarity_val) != "":
			_tooltip_rarity = str(rarity_val)
		# Tooltip text non-kosong agar custom tooltip muncul.
		tooltip_text = _tooltip_name


func _make_custom_tooltip(_for_text: String) -> Object:
	if _tooltip_name == "":
		return null

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.08, 0.92)
	style.border_color = Color(0.35, 0.35, 0.35, 1.0)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", style)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	panel.add_child(vb)

	var name_label := Label.new()
	name_label.text = _tooltip_name
	name_label.add_theme_font_size_override("font_size", 8)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 1.0))
	vb.add_child(name_label)

	var rarity_label := Label.new()
	rarity_label.text = _tooltip_rarity
	rarity_label.add_theme_font_size_override("font_size", 7)
	rarity_label.add_theme_color_override("font_color", _rarity_color(_tooltip_rarity))
	vb.add_child(rarity_label)

	return panel


func _rarity_color(rarity: String) -> Color:
	match rarity:
		"Common":
			return Color(0.35, 1.0, 0.35, 1.0) # hijau
		"Epic":
			return Color(0.75, 0.45, 1.0, 1.0) # ungu
		"Legend":
			return Color(1.0, 0.84, 0.25, 1.0) # emas
		"Rare":
			return Color(0.4, 0.75, 1.0, 1.0)
		_:
			return Color(0.9, 0.9, 0.9, 1.0)


func _fit_item_visual() -> void:
	# Sesuaikan ukuran ikon agar muat di slot inventory.
	if item_visual.texture == null:
		return

	# CenterContainer sudah menengahkan Panel parent; sprite cukup di origin.
	item_visual.centered = true
	item_visual.position = Vector2.ZERO

	var tex_size: Vector2 = item_visual.texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		item_visual.scale = Vector2.ONE
		return

	var max_size: Vector2 = Vector2(12.0, 12.0)
	var scale_factor: float = minf(max_size.x / tex_size.x, max_size.y / tex_size.y)
	item_visual.scale = Vector2.ONE * scale_factor


func _make_icon_texture(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	# Kalau sudah AtlasTexture (sudah 1 frame), pakai langsung.
	if tex is AtlasTexture:
		return tex

	var path: String = tex.resource_path
	var frame_size: Vector2 = _frame_size_for_path(path, tex.get_size())
	if frame_size == tex.get_size():
		return tex

	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(Vector2.ZERO, frame_size)
	return atlas


func _frame_size_for_path(path: String, size: Vector2) -> Vector2:
	var p: String = path.to_lower()
	# Pakai 1 frame saja (frame pertama) HANYA untuk sheet yang memang multi-frame.
	if p.ends_with("bebek-sheet.png"):
		return Vector2(32, 32)
	if p.ends_with("hiu-sheet.png"):
		return Vector2(64, 64)
	# Sisanya (ikan-buntal, ikan-pedang, iwak-random, kayu, nemo, paus) adalah 1 gambar utuh.
	return size


func _gui_input(event: InputEvent) -> void:
	# Saat shop terbuka: klik item di inventory untuk jual 1 item.
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if not mouse_event.pressed:
			return
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT or mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_try_sell()


func _try_sell() -> void:
	# Guard: hanya aktif kalau shop ada dan sedang ON.
	var shop_node: Node = get_tree().get_first_node_in_group("Shop")
	if shop_node == null:
		return
	if not bool(shop_node.call("is_shop_open")):
		return
	if _slot == null or _slot.item == null or _slot.amount <= 0:
		return

	var inv_ui: Node = _find_inv_ui()
	if inv_ui == null:
		return

	var inv: Inv = inv_ui.get("inv") as Inv
	if inv == null:
		return

	# Jual dulu, lalu kurangi amount di inventory.
	shop_node.call("sell_item", _slot.item)
	inv.remove_one_from_slot(_slot_index)
	inv_ui.call("update_slots")


func _find_inv_ui() -> Node:
	var node: Node = self
	while node != null:
		if node.has_method("update_slots") and node.get("inv") != null:
			return node
		node = node.get_parent()
	return null
