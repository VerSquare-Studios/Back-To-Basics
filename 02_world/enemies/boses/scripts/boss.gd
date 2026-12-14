@icon("res://00_global/icons/boss_orchestrator.svg")
class_name Boss extends CharacterBody2D

signal health_changed(hp: float, max_hp: float)
signal died
signal state_changed(state: BossState)

#region /// Stats
@export_category("Stats")
@export var max_hp: float = 100.0
@export var move_speed: float = 55.0
@export var gravity_multiplier: float = 1.0

@export_category("Detection")
@export var detection_range: float = 260.0

@export_category("Dash Attack")
@export var dash_speed: float = 270.0
@export var dash_range: float = 230.0
@export var dash_cooldown: float = 3.5

@export_category("Roar")
@export var roar_range: float = 120.0
@export var roar_cooldown: float = 7.0

@export_category("Sprite")
## Set to true if the source art is drawn facing left.
@export var sprite_faces_left: bool = false
#endregion

#region /// Nodes
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var damage_area: DamageArea = %DamageArea
@onready var dash_hitbox: AttackArea = %DashHitbox
@onready var roar_hitbox: AttackArea = %RoarHitbox
@onready var roar_audio: AudioStreamPlayer2D = %RoarAudio
@onready var death_audio: AudioStreamPlayer2D = %DeathAudio
@onready var hurt_state: BossState = %Hurt
@onready var death_state: BossState = %Death
#endregion

#region /// Runtime
var player: Player = null
var hp: float = 0.0
var facing: int = 1
var is_dead: bool = false

var states: Array[BossState] = []
var current_state: BossState

var _dash_cooldown_left: float = 0.0
var _roar_cooldown_left: float = 0.0
#endregion

func _ready() -> void:
	hp = max_hp
	player = get_tree().get_first_node_in_group("Player")

	damage_area.damage_taken.connect(_on_damage_taken)
	health_changed.emit(hp, max_hp)

	initialize_states()

func initialize_states() -> void:
	states.clear()

	for child in $States.get_children():
		if child is BossState:
			states.append(child)
			child.boss = self

	if states.is_empty():
		return

	for state in states:
		state.init()

	# The first child in States/ is the default state.
	change_state(states.front())

func change_state(new_state: BossState) -> void:
	if new_state == null or new_state == current_state:
		return

	if current_state:
		current_state.exit()

	current_state = new_state
	current_state.enter()
	state_changed.emit(current_state)

func _process(delta: float) -> void:
	if current_state:
		var next: BossState = current_state.process(delta)
		if next:
			change_state(next)

func _physics_process(delta: float) -> void:
	velocity.y += get_gravity().y * delta * gravity_multiplier

	if current_state:
		var next: BossState = current_state.physics_process(delta)
		if next:
			change_state(next)

	move_and_slide()

	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	_roar_cooldown_left = maxf(_roar_cooldown_left - delta, 0.0)

#region /// Helpers for states
func get_player() -> Player:
	if is_instance_valid(player):
		return player
	return null

func distance_to_player() -> float:
	var target: Player = get_player()
	if target:
		return global_position.distance_to(target.global_position)
	return INF

func is_player_in_range(max_distance: float) -> bool:
	return distance_to_player() <= max_distance

func set_facing(direction_x: int) -> void:
	if direction_x == 0:
		return

	facing = signi(direction_x)
	animated_sprite.flip_h = (facing < 0) != sprite_faces_left

func face_player() -> void:
	var target: Player = get_player()
	if target:
		set_facing(int(signf(target.global_position.x - global_position.x)))

func can_dash() -> bool:
	return _dash_cooldown_left <= 0.0

func can_roar() -> bool:
	return _roar_cooldown_left <= 0.0

func start_dash_cooldown() -> void:
	_dash_cooldown_left = dash_cooldown

func start_roar_cooldown() -> void:
	_roar_cooldown_left = roar_cooldown

func play_animation(anim_name: StringName, restart: bool = true) -> void:
	if restart or animated_sprite.animation != anim_name:
		animated_sprite.play(anim_name)
#endregion

func _on_damage_taken(attack_area: AttackArea) -> void:
	if is_dead:
		return

	hp = clampf(hp - attack_area.damage, 0.0, max_hp)
	health_changed.emit(hp, max_hp)
	PlayerHud.update_boss_hp(hp, max_hp)

	if hp <= 0.0:
		change_state(death_state)
	else:
		change_state(hurt_state)
