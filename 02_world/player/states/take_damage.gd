@icon("res://02_world/player/states/state.svg")
class_name PlayerStateTakeDamage extends PlayerState

@onready var damage_area: DamageArea = %DamageArea
@onready var hurt_audio: AudioStreamPlayer2D = $"../../HurtAudio"

@export var move_speed: float = 100.0
@export var invulnerable_duration: float = 0.5
@export var shake_strength: float = 1.0

var time: float = 0.0
var dir: float = 1.0

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	damage_area.damage_taken.connect(_on_damage_taken)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	print("Enter: ", name)
	player.animated_player.play("take_damage")
	time = 0.3
	damage_area.make_invulnerable(invulnerable_duration)
	hurt_audio.play()
	VisualEffects.camera_shake(shake_strength)
	pass

# Apa yang terjadi jika keluar dari state ini
func exit() -> void:
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(delta: float) -> PlayerState:
	time -= delta
	
	if time <= 0:
		if player.hp <= 0:
			return death
		return idle
	return null

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x = move_speed * dir
	return null

func _on_damage_taken(attack_area: AttackArea) -> void:
	if player.current_state == death:
		return
	
	player.change_state(self)
	
	if attack_area.global_position.x < player.global_position.x:
		dir = 1.0
	else:
		dir = -1.0
	pass
