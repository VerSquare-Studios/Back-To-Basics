extends Panel

# Slot item di daftar toko. Klik kiri untuk membeli.
signal slot_clicked(item: InvItem)

@onready var icon: TextureRect = $Icon
@onready var name_label: Label = $Name
@onready var price_label: Label = $Price

@export var item: InvItem:
	set(value):
		item = value
		if is_node_ready():
			_refresh()


func _ready() -> void:
	_refresh()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	pass


func _refresh() -> void:
	if item == null:
		icon.texture = null
		name_label.text = "-"
		price_label.text = "$ 0"
		return

	icon.texture = _make_icon_texture(item.texture, item.name)
	name_label.text = item.name
	price_label.text = "$ " + str(item.price)
	pass


func _make_icon_texture(tex: Texture2D, item_name: String) -> Texture2D:
	if tex == null:
		return null
	if tex is AtlasTexture:
		return tex

	var path: String = tex.resource_path.to_lower()
	var frame: Vector2 = Vector2.ZERO

	# Pakai 1 frame untuk sheet yang memang multi-frame.
	if item_name == "Bebek" or path.ends_with("bebek-sheet.png"):
		frame = Vector2(32, 32)
	elif item_name == "Hiu" or path.ends_with("hiu-sheet.png"):
		frame = Vector2(64, 64)

	if frame == Vector2.ZERO or frame == tex.get_size():
		return tex

	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(Vector2.ZERO, frame)
	return at


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			# Kirim sinyal; shop_system yang terhubung akan memproses pembelian.
			slot_clicked.emit(item)
	pass


func _on_mouse_entered() -> void:
	modulate = Color(1.1, 1.1, 1.1, 1.0)
	pass


func _on_mouse_exited() -> void:
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	pass
