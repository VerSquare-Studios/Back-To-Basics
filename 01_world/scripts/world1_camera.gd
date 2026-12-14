class_name World1Camera extends Camera2D

## Kamera world 01: mengikuti player dan dibatasi ke area map.

## Hitung batas kamera otomatis dari semua TileMapLayer di scene.
@export var auto_bounds: bool = true
## Batas cadangan (piksel world) kalau tidak ada TileMapLayer.
@export var fallback_bounds: Rect2 = Rect2(-160.0, -16.0, 768.0, 400.0)
## Ruang ekstra di luar batas map.
@export var bounds_margin: Vector2 = Vector2.ZERO
## Layer yang dipakai untuk menghitung batas. Kosong = semua TileMapLayer.
@export var bounds_layers: Array[String] = ["rumput"]

@export_category("Follow")
@export var smoothing_enabled: bool = true
@export var smoothing_speed: float = 8.0


func _ready() -> void:
	position_smoothing_enabled = smoothing_enabled
	position_smoothing_speed = smoothing_speed
	_apply_bounds()
	# Player bisa dipindah ke posisi save saat _ready; jangan biarkan kamera
	# meluncur dari posisi lama ke posisi baru.
	call_deferred("reset_smoothing")


func _apply_bounds() -> void:
	var bounds: Rect2 = _get_scene_bounds() if auto_bounds else fallback_bounds
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		bounds = fallback_bounds
	apply_bounds(bounds)


## Pasang batas kamera secara manual.
func apply_bounds(bounds: Rect2) -> void:
	var rect: Rect2 = bounds.grow_individual(
		bounds_margin.x, bounds_margin.y, bounds_margin.x, bounds_margin.y
	)
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


func _get_scene_bounds() -> Rect2:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return Rect2()

	var result: Rect2 = Rect2()
	var first: bool = true
	for child: Node in scene.get_children():
		if not (child is TileMapLayer):
			continue
		var layer: TileMapLayer = child as TileMapLayer
		if not bounds_layers.is_empty() and not bounds_layers.has(String(layer.name)):
			continue
		if layer.tile_set == null:
			continue
		var used: Rect2i = layer.get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var tile: Vector2 = Vector2(layer.tile_set.tile_size)
		var rect: Rect2 = Rect2(
			layer.global_position + Vector2(used.position) * tile,
			Vector2(used.size) * tile
		)
		if first:
			result = rect
			first = false
		else:
			result = result.merge(rect)
	return result
