extends CharacterBody2D 


const SPEED = 50.0

@export var inv: Inv

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: Vector2 = Vector2.RIGHT
var _is_chopping: bool = false
var _chop_layer: Node = null

func _ready() -> void:
	# Supaya SaveManager, HUD, shop, dan area aktivitas menemukan player ini.
	add_to_group("Player")
	SaveManager.apply_world1_state(self)
	pass

func _physics_process(_delta: float) -> void:
	process_movement()
	if _is_chopping:
		_update_chop_state()
	# Saat nebang, animasi interact tidak boleh ditimpa idle/run.
	if not _is_chopping:
		process_animation()
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	# Tekan E sekali untuk mulai nebang pohon terdekat.
	if event.is_action_pressed("interact"):
		# Jangan ganggu saat minigame fishing aktif.
		var scene: Node = get_tree().current_scene
		if scene != null and scene.find_child("FishingSystem", true, false) != null:
			return
		# Sedang nebang: abaikan E berikutnya.
		if _is_chopping:
			return
		_try_chop_tree()
	pass




#Movement and Animation
func process_movement() -> void:
	
	var direction := Input.get_vector("left", "right", "up", "down")

	if direction != Vector2.ZERO:
		velocity = direction * SPEED
		last_direction = direction
	else:
		velocity = Vector2.ZERO


func process_animation() -> void:
	if velocity != Vector2.ZERO:
		play_animation("run", last_direction)
	else:
		play_animation("idle", last_direction)


func play_animation(prefix: String,dir: Vector2) -> void:
	if dir.x != 0:
		animated_sprite_2d.flip_h = dir.x < 0
		animated_sprite_2d.play(prefix + "_right")
	elif dir.y < 0:
		animated_sprite_2d.play(prefix + "_up")
	elif dir.y > 0:
		animated_sprite_2d.play(prefix + "_down")

func collect(item):
	inv.insert(item)
	# Setiap item yang diambil langsung di-save (autosave + manual).
	SaveManager.on_inventory_changed(self)


func _try_chop_tree() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var tree_layer: Node = scene.find_child("Tree", true, false)
	if tree_layer == null or not tree_layer.has_method("chop_near"):
		return

	# Cek pohon di depan player.
	var target_pos: Vector2 = global_position + (last_direction.normalized() * 18.0)
	var started: bool = bool(tree_layer.call("chop_near", target_pos, 28.0))
	if not started:
		# Coba posisi player juga (kalau berdiri sangat dekat).
		started = bool(tree_layer.call("chop_near", global_position, 24.0))
	if started:
		_chop_layer = tree_layer
		_play_chop_anim()
	pass


func _play_chop_anim() -> void:
	# Pakai animasi interact_right / interact_up / interact_down sesuai arah
	# hadap player (sama seperti pemilihan arah idle: x diprioritaskan, flip_h untuk kiri).
	_is_chopping = true
	play_animation("interact", last_direction)


func _update_chop_state() -> void:
	# Nebang selesai kalau layer pohon sudah tidak menebang (selesai/dibatalkan),
	# atau player mulai bergerak (layer pohon otomatis membatalkan nebang).
	var still_chopping: bool = _chop_layer != null \
			and is_instance_valid(_chop_layer) \
			and bool(_chop_layer.call("is_chopping"))
	if velocity != Vector2.ZERO or not still_chopping:
		_is_chopping = false
		_chop_layer = null
