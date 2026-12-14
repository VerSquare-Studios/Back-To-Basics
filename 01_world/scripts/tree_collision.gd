extends TileMapLayer

# Membuat collision batang pohon/tunggul dari tile agar player tidak bisa menembus.
# Juga mengaktifkan y-sort supaya player bisa di depan/belakang objek berdasarkan posisi Y.

# Collision batang pohon (kecil, bukan area daun). Ukuran tetap agar saat respawn sama.
@export var trunk_collision_size: Vector2 = Vector2(16, 10)
# Offset ke bawah agar collision berada di kaki batang (bukan daun).
@export var trunk_collision_offset: Vector2 = Vector2(0, 6)
# Jika true, player dipindahkan jadi child layer ini agar y-sort tile vs player bekerja.
@export var reparent_player_for_ysort: bool = false
@export var wood_drop_item: InvItem = preload("res://01_world/assets/inventory/items/kayu.tres")
@export var wood_drop_min: int = 1
@export var wood_drop_max: int = 5
@export var respawn_seconds: float = 30.0
# Tile stump (layer Chop) harus selalu tergambar DI BELAKANG pohon (layer Tree).
@export var stump_atlas_coords: Array[Vector2i] = [Vector2i(4, 13), Vector2i(5, 13)]
# Harus lebih kecil dari y-sort pohon mana pun (pohon: 0 s/d 8 dari titik tengah sel dasar).
@export var stump_y_sort_origin: int = -1

var _cell_to_tree: Dictionary = {}
var _active_chop_key: String = ""

var _prompt_label: Label = null
@export var chop_prompt_text: String = "Tekan E untuk tebang pohon"


func _ready() -> void:
	# Aktifkan y-sort pada layer.
	y_sort_enabled = true
	# Bangun grup dulu supaya collision bisa dibuat per pohon (bukan per tile).
	_build_tree_groups()
	_generate_trunk_collisions()
	_apply_tree_ysort_origins()
	_ensure_prompt_label()
	if reparent_player_for_ysort:
		call_deferred("_reparent_player")
	pass


func _generate_trunk_collisions() -> void:
	var static_body: StaticBody2D = StaticBody2D.new()
	static_body.name = "TrunkCollision"
	static_body.collision_layer = 1
	static_body.collision_mask = 1
	add_child(static_body)

	# Collision KECIL sebesar batang di kaki pohon saja (bukan daun).
	# Pakai tile baris paling bawah tiap grup pohon (base row), lalu buat 1 shape kecil
	# di tengah batang. Ukuran tetap (tidak melebar ke daun) dan tetap sama saat respawn.
	var used_groups: Dictionary = {}
	for cell_v: Variant in _cell_to_tree.keys():
		var key: String = str(_cell_to_tree[cell_v])
		if key == "" or used_groups.has(key):
			continue
		used_groups[key] = true

		var bottom_cells: Array[Vector2i] = _get_group_bottom_cells(key)
		if bottom_cells.is_empty():
			continue

		bottom_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)

		# Titik tengah batang dari baris bawah.
		var min_x: int = 2147483647
		var max_x: int = -2147483648
		var sum_y: float = 0.0
		for c: Vector2i in bottom_cells:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
			sum_y += map_to_local(c).y

		var left_local: Vector2 = map_to_local(Vector2i(min_x, bottom_cells[0].y))
		var right_local: Vector2 = map_to_local(Vector2i(max_x, bottom_cells[0].y))
		var avg_y: float = sum_y / float(bottom_cells.size())
		var center: Vector2 = Vector2((left_local.x + right_local.x) * 0.5, avg_y)

		var col: CollisionShape2D = CollisionShape2D.new()
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = trunk_collision_size
		col.shape = shape
		col.position = center + trunk_collision_offset
		static_body.add_child(col)

	# Fallback aman jika mapping grup kosong.
	if used_groups.is_empty():
		for cell: Vector2i in get_used_cells():
			var atlas: Vector2i = get_cell_atlas_coords(cell)
			if atlas.y != 13 and atlas.y != 15:
				continue
			var col2: CollisionShape2D = CollisionShape2D.new()
			var shape2: RectangleShape2D = RectangleShape2D.new()
			shape2.size = trunk_collision_size
			col2.shape = shape2
			col2.position = map_to_local(cell) + trunk_collision_offset
			static_body.add_child(col2)
	pass


func _reparent_player() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("Player") as Node2D
	var current: Node = get_tree().current_scene
	if player == null and current != null:
		player = current.find_child("Player", true, false) as Node2D
	if player == null:
		var root: Node = get_parent()
		if root != null:
			player = root.find_child("Player", true, false) as Node2D
	if player == null or player.get_parent() == self:
		return
	var gpos: Vector2 = player.global_position
	var old_parent: Node = player.get_parent()
	if old_parent == null:
		return
	old_parent.remove_child(player)
	add_child(player)
	player.global_position = gpos
	pass


func _build_tree_groups() -> void:
	_cell_to_tree.clear()

	var visited: Dictionary = {}
	var cells: Array[Vector2i] = get_used_cells()
	for cell: Vector2i in cells:
		if visited.has(cell):
			continue
		if get_cell_source_id(cell) == -1:
			continue

		# Flood-fill tile yang saling nempel jadi 1 pohon/objek.
		var stack: Array[Vector2i] = [cell]
		var group: Array[Vector2i] = []
		visited[cell] = true
		while not stack.is_empty():
			var cur: Vector2i = stack.pop_back()
			group.append(cur)
			var neighbors: Array[Vector2i] = [
				Vector2i(cur.x + 1, cur.y),
				Vector2i(cur.x - 1, cur.y),
				Vector2i(cur.x, cur.y + 1),
				Vector2i(cur.x, cur.y - 1),
			]
			for n: Vector2i in neighbors:
				if visited.has(n):
					continue
				if get_cell_source_id(n) == -1:
					continue
				visited[n] = true
				stack.append(n)

		if group.is_empty():
			continue

		# Key unik per pohon (pakai cell bawah-kiri grup).
		var key_cell: Vector2i = group[0]
		for g: Vector2i in group:
			if g.y > key_cell.y or (g.y == key_cell.y and g.x < key_cell.x):
				key_cell = g
		var key: String = str(key_cell.x) + ":" + str(key_cell.y) + ":" + str(group.size())
		for g: Vector2i in group:
			_cell_to_tree[g] = key
	pass


@export var chop_duration: float = 2.0

var _active_player: Node2D = null
var _active_start_pos: Vector2 = Vector2.ZERO
var _active_progress: float = 0.0
var _active_bar: ProgressBar = null
var _active_bar_bg: ColorRect = null


func _process(delta: float) -> void:
	_update_prompt()

	if _active_chop_key == "":
		return
	if _active_player == null or not is_instance_valid(_active_player):
		_cancel_chop()
		return

	# Kalau player bergerak (posisi berubah / ada velocity), nebang gagal.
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
	pass


func _find_nearest_tree(world_pos: Vector2, max_distance: float) -> Dictionary:
	var best_key: String = ""
	var best_dist: float = max_distance
	var best_pos: Vector2 = Vector2.ZERO
	for cell: Vector2i in get_used_cells():
		var atlas: Vector2i = get_cell_atlas_coords(cell)
		if atlas.y != 13 and atlas.y != 15:
			continue
		var key_v: Variant = _cell_to_tree.get(cell, null)
		if key_v == null:
			continue
		var key: String = str(key_v)
		var world_cell: Vector2 = to_global(map_to_local(cell))
		var d: float = world_pos.distance_to(world_cell)
		if d < best_dist:
			best_dist = d
			best_key = key
			best_pos = world_cell

	if best_key == "":
		return {}
	return {"key": best_key, "pos": best_pos}


# Dipakai player untuk tahu kapan animasi interact harus berhenti.
func is_chopping() -> bool:
	return _active_chop_key != ""


func chop_near(world_pos: Vector2, max_distance: float = 28.0) -> bool:
	if _active_chop_key != "":
		return true

	var target: Dictionary = _find_nearest_tree(world_pos, max_distance)
	if target.is_empty():
		return false

	return _start_chop(str(target.get("key", "")), target.get("pos", Vector2.ZERO) as Vector2)


func _start_chop(key: String, world_pos: Vector2) -> bool:
	var player: Node2D = _get_player()
	if player == null:
		return false
	# Jangan mulai nebang kalau player sedang bergerak.
	if player is CharacterBody2D and (player as CharacterBody2D).velocity.length() > 1.0:
		return false
	_active_chop_key = key
	_active_player = player
	_active_start_pos = player.global_position
	_active_progress = 0.0
	_show_chop_bar(world_pos)
	return true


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
	add_child(bar)
	_active_bar = bar
	if _prompt_label != null:
		_prompt_label.visible = false
	pass


func _update_chop_bar() -> void:
	if _active_bar == null:
		return
	_active_bar.value = (_active_progress / chop_duration) * 100.0
	pass


func _hide_chop_bar() -> void:
	if _active_bar != null and is_instance_valid(_active_bar):
		_active_bar.queue_free()
	_active_bar = null
	pass


func _cancel_chop() -> void:
	# Gagal nebang: bar hilang, pohon tetap ada.
	_hide_chop_bar()
	_active_chop_key = ""
	_active_player = null
	_active_progress = 0.0
	pass


func _complete_chop() -> void:
	var key: String = _active_chop_key
	_hide_chop_bar()
	_active_chop_key = ""
	_active_player = null
	_active_progress = 0.0
	_destroy_tree(key)
	pass


func _destroy_tree(key: String) -> void:
	# Kumpulkan data cell milik pohon ini agar bisa respawn.
	var cells: Array[Vector2i] = []
	var snapshots: Array[Dictionary] = []
	for cell_v: Variant in _cell_to_tree.keys():
		var cell: Vector2i = cell_v as Vector2i
		if str(_cell_to_tree[cell_v]) != key:
			continue
		cells.append(cell)
		snapshots.append({
			"cell": cell,
			"source": get_cell_source_id(cell),
			"atlas": get_cell_atlas_coords(cell),
			"alt": get_cell_alternative_tile(cell),
		})

	# Animasi hancur sederhana: spawn efek daun lalu hapus tile.
	_spawn_destroy_fx(cells)

	for cell: Vector2i in cells:
		erase_cell(cell)
		_cell_to_tree.erase(cell)

	# Kayu langsung masuk inventory (1-5 random), bukan drop ke ground.
	_give_wood_to_player()

	# Rebuild collision agar area pohon yang sudah hancur bisa dilewati.
	_rebuild_collisions()
	_schedule_respawn(snapshots)
	pass


func _spawn_destroy_fx(cells: Array[Vector2i]) -> void:
	if cells.is_empty():
		return
	# Titik efek di rata-rata posisi pohon.
	var avg: Vector2 = Vector2.ZERO
	for c: Vector2i in cells:
		avg += to_global(map_to_local(c))
	avg /= float(cells.size())

	var fx: Node2D = Node2D.new()
	fx.global_position = avg
	get_tree().current_scene.add_child(fx)

	# Efek visual sederhana (tanpa asset baru): beberapa kotak kecil jatuh/menghilang.
	for i: int in range(6):
		var p: ColorRect = ColorRect.new()
		p.size = Vector2(3, 3)
		p.position = Vector2(randf_range(-8.0, 8.0), randf_range(-12.0, 4.0))
		p.color = Color(0.45, 0.75, 0.3, 0.9)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx.add_child(p)
		var tw: Tween = fx.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", p.position + Vector2(randf_range(-10.0, 10.0), randf_range(10.0, 24.0)), 0.35)
		tw.tween_property(p, "modulate:a", 0.0, 0.35)

	var tw2: Tween = fx.create_tween()
	tw2.tween_interval(0.4)
	tw2.tween_callback(fx.queue_free)
	pass


func _rebuild_collisions() -> void:
	var old: Node = get_node_or_null("TrunkCollision")
	if old != null:
		old.free()
	# Pastikan grup pohon sudah up-to-date sebelum bikin collision.
	_build_tree_groups()
	_generate_trunk_collisions()
	_apply_tree_ysort_origins()
	pass


func _schedule_respawn(snapshots: Array[Dictionary]) -> void:
	if snapshots.is_empty():
		return
	var timer: SceneTreeTimer = get_tree().create_timer(respawn_seconds)
	timer.timeout.connect(func() -> void:
		_respawn_tree(snapshots)
	)
	pass


func _respawn_tree(snapshots: Array[Dictionary]) -> void:
	for snap: Dictionary in snapshots:
		var cell: Vector2i = snap.get("cell", Vector2i.ZERO) as Vector2i
		var source: int = int(snap.get("source", -1))
		if source == -1:
			continue
		var atlas: Vector2i = snap.get("atlas", Vector2i.ZERO) as Vector2i
		var alt: int = int(snap.get("alt", 0))
		set_cell(cell, source, atlas, alt)

	_build_tree_groups()
	_rebuild_collisions()
	pass


func _cells_center(cells: Array[Vector2i]) -> Vector2:
	if cells.is_empty():
		return global_position
	var avg: Vector2 = Vector2.ZERO
	for c: Vector2i in cells:
		avg += to_global(map_to_local(c))
	avg /= float(cells.size())
	return avg


func _cells_center_local(cells: Array[Vector2i]) -> Vector2:
	if cells.is_empty():
		return Vector2.ZERO
	var avg: Vector2 = Vector2.ZERO
	for c: Vector2i in cells:
		avg += map_to_local(c)
	avg /= float(cells.size())
	return avg


func _get_group_cells(key: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell_v: Variant in _cell_to_tree.keys():
		if str(_cell_to_tree[cell_v]) != key:
			continue
		out.append(cell_v as Vector2i)
	return out


func _get_group_trunk_cells(key: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell_v: Variant in _cell_to_tree.keys():
		if str(_cell_to_tree[cell_v]) != key:
			continue
		var cell: Vector2i = cell_v as Vector2i
		var atlas: Vector2i = get_cell_atlas_coords(cell)
		if atlas.y == 13 or atlas.y == 15:
			out.append(cell)
	return out


func _get_group_bottom_cells(key: String) -> Array[Vector2i]:
	var group_cells: Array[Vector2i] = []
	var max_y: int = -999999
	for cell_v: Variant in _cell_to_tree.keys():
		if str(_cell_to_tree[cell_v]) != key:
			continue
		var cell: Vector2i = cell_v as Vector2i
		group_cells.append(cell)
		if cell.y > max_y:
			max_y = cell.y

	var out: Array[Vector2i] = []
	for c: Vector2i in group_cells:
		if c.y == max_y:
			out.append(c)
	return out

func _apply_tree_ysort_origins() -> void:
	# Bikin daun/canopy sort seolah-olah di kaki pohon (bawah), bukan di posisi tile atas.
	# Efek: saat player jalan dari atas ke area daun, player akan tertutup daun (di belakang pohon).
	# Collision tetap hanya di batang (lihat _generate_trunk_collisions).
	if tile_set == null:
		return
	var src_id: int = -1
	# Cari source atlas yang dipakai tile pohon.
	for cell: Vector2i in get_used_cells():
		src_id = get_cell_source_id(cell)
		if src_id != -1:
			break
	if src_id == -1:
		return
	var src := tile_set.get_source(src_id)
	if not (src is TileSetAtlasSource):
		return
	var atlas_src: TileSetAtlasSource = src as TileSetAtlasSource

	# Terapkan ke semua atlas coord pohon yang ada di layer ini.
	var seen: Dictionary = {}
	for cell: Vector2i in get_used_cells():
		var atlas: Vector2i = get_cell_atlas_coords(cell)
		var k: String = str(atlas.x) + ":" + str(atlas.y)
		if seen.has(k):
			continue
		seen[k] = true
		# Hanya tile pohon (baris atlas 12-15 di tileset ini).
		if atlas.y < 12 or atlas.y > 15:
			continue
		var alt: int = get_cell_alternative_tile(cell)
		if not atlas_src.has_alternative_tile(atlas, alt):
			# coba alt 0
			alt = 0
			if not atlas_src.has_alternative_tile(atlas, alt):
				continue
		var td: TileData = atlas_src.get_tile_data(atlas, alt)
		if td == null:
			continue
		# Stump selalu di belakang pohon, jangan ikut aturan per-baris di bawah.
		if stump_atlas_coords.has(atlas):
			td.y_sort_origin = stump_y_sort_origin
			continue
		# Dorong origin sort ke bawah (mendekati kaki pohon) supaya player yang berada
		# di area kanopi/atas pohon digambar di belakang daun.
		match atlas.y:
			12:
				td.y_sort_origin = 24
			13:
				td.y_sort_origin = 8
			14:
				td.y_sort_origin = 16
			15:
				td.y_sort_origin = 0
			_:
				td.y_sort_origin = 0
	pass


func _give_wood_to_player() -> void:
	if wood_drop_item == null:
		return
	var player: Node = _get_player()
	if player == null:
		return
	if not player.has_method("collect"):
		return

	var wood_count: int = randi_range(max(1, wood_drop_min), max(wood_drop_min, wood_drop_max))
	for i: int in range(wood_count):
		player.call("collect", wood_drop_item)
	_refresh_inventory_ui()
	pass


func _refresh_inventory_ui() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var inv_ui: Node = scene.find_child("Inv_UI", true, false)
	if inv_ui != null and inv_ui.has_method("update_slots"):
		inv_ui.call("update_slots")
	pass


func _ensure_prompt_label() -> void:
	# Prompt hanya untuk layer Tree (script ini juga dipakai node lain).
	if name != "Tree":
		return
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
	pass


func _update_prompt() -> void:
	if _prompt_label == null or not is_instance_valid(_prompt_label):
		return
	# Jangan tampilkan prompt saat sedang nebang atau saat fishing UI aktif.
	if _active_chop_key != "":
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

	# Cari pohon terdekat dari posisi di depan player (sama seperti logic chop).
	var target_pos: Vector2 = player.global_position
	if "last_direction" in player:
		var dir_val: Variant = player.get("last_direction")
		if typeof(dir_val) == TYPE_VECTOR2:
			var dir: Vector2 = (dir_val as Vector2)
			if dir.length() > 0.01:
				target_pos += dir.normalized() * 18.0

	var target: Dictionary = _find_nearest_tree(target_pos, 28.0)
	if target.is_empty():
		target = _find_nearest_tree(player.global_position, 24.0)

	if target.is_empty():
		_prompt_label.visible = false
		return

	var world_pos: Vector2 = target.get("pos", Vector2.ZERO) as Vector2
	_prompt_label.position = world_pos - global_position + Vector2(-60, -34)
	_prompt_label.visible = true
	pass


func _get_player() -> Node2D:
	var player: Node2D = get_tree().get_first_node_in_group("Player") as Node2D
	if player != null:
		return player
	var scene: Node = get_tree().current_scene
	if scene != null:
		player = scene.find_child("Player", true, false) as Node2D
	return player
