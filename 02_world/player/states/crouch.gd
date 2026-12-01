@icon("res://02_world/player/states/state.svg")
class_name PlayerStateCrouch extends PlayerState

@export var deceleration_rate: float = 10.0

# Apa yang terjadi jika state di initialisasi
func init() -> void:
	print("Init: ", name)
	pass

# Apa yang terjadi jika memasuki state ini
func enter() -> void:
	print("Enter: ", name)
	
	player.collision_stand.disabled = true
	player.collision_crouch.disabled = false
	#player.sprite.scale.y = 0.6
	#player.sprite.position.y = -23.0
	player.animated_player.play("crouch_idle")
	pass

# Apa yang terjadi jika keluar dari state ini
func exit() -> void:
	player.collision_stand.disabled = false
	player.collision_crouch.disabled = true
	#player.sprite.scale.y = 1.0
	#player.sprite.position.y = -39.0
	pass
	
# Apa yang terjadi ketika sebuah tombol di tekan?
func handle_input( _event: InputEvent ) -> PlayerState:
	if _event.is_action_pressed("jump"):
		if player.one_way_platform_raycast.is_colliding() == true:
			player.position.y += 4
			return fall
		return jump
	return next_state
	
# Apa yang terjadi setiap proses tick di state ini
func process(_delta: float) -> PlayerState:
	if player.direction.y <= 0.5:
		return idle
	
	return next_state

# Apa yang terjadi setiap proses fisika di stata ini
func physics_process(_delta: float) -> PlayerState:
	player.velocity.x -= player.velocity.x * deceleration_rate * _delta
	
	if not player.is_on_floor():
		return fall
	
	return next_state
	
