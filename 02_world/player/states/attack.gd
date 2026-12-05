@icon("res://02_world/player/states/state.svg")
class_name PlayerStateAttack extends PlayerState

const SWORD_SLASH = preload("uid://dan2h2227ybe0")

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

	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(_delta: float) -> PlayerState:
	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x *= 0.5

	return null
	
func do_attack() -> void:
	player.animated_player.play("attack_01")
	pass

func _end_attack() -> void:
	next_state = idle
	pass

func _on_animation_finished() -> void:
	_end_attack()
	pass
