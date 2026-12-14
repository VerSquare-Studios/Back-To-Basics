@icon("res://02_world/player/states/state.svg")
class_name PlayerStateAttack extends PlayerState

const SWORD_SLASH = preload("uid://bd8yw07en0ln")

@export var combo_time_window: float = 0.2
@export var speed: float = 150

var timer: float = 0
var combo: int = 0

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	print("Enter: ", name)
	do_attack()
	player.animated_player.animation_finished.connect(_on_animation_finished)
	pass

# Apa yang terjadi jika keluar dari state ini
func exit() -> void:
	timer = 0
	combo = 0
	player.animated_player.animation_finished.disconnect(_on_animation_finished)
	next_state = null
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	if _event.is_action_pressed("attack"):
		timer = combo_time_window
	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(delta: float) -> PlayerState:
	timer -= delta
	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = player.direction.x * speed

	return null
	
func do_attack() -> void:
	var anim_name: String = "attack_01"
	if combo > 0:
		anim_name = "attack_02"
	player.animated_player.play(anim_name)
	
	player.attack_area.activate()
	Audio.play_spatial_sound(SWORD_SLASH, player.global_position)
	pass

func _end_attack() -> void:
	if  timer > 0:
		combo = wrapi(combo + 1, 0, 2)
		do_attack()
	else:
		if player.is_on_floor():
			next_state = idle
		else:
			next_state = fall
	pass

func _on_animation_finished() -> void:
	_end_attack()
	pass
