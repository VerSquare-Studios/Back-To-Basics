class_name Player extends CharacterBody2D

const DEBUG_JUMP_INDICATOR = preload("uid://ce4lauxsqsqbi")

#region // Signals
signal damage_taken
#endregion

#region ///
@onready var sprite: Sprite2D = $Sprite2D
@onready var animated_player: AnimatedSprite2D = $Node2D/AnimatedSprite2D
@onready var collision_stand: CollisionShape2D = $CollisionStand
@onready var collision_crouch: CollisionShape2D = $CollisionCrouch
@onready var one_way_platform_raycast: RayCast2D = $OneWayPlatformRaycast
@onready var attack_area: AttackArea = %AttackArea
@onready var Player_Node2D: Node2D = $Node2D
@onready var damage_area: DamageArea = %DamageArea
@onready var DA_stand: CollisionShape2D = %CollisionStand
#endregion

#region /// Ekspor Variabel
@export var move_speed: float = 150.0
@export var jump_velocity: float = 450.0

@export var gravity_multiplier: float = 1.0
#endregion

#region /// Player Stats
var max_hp: float = 20.0:
	set (val):
		max_hp = val
		Messages.player_health_changed.emit(hp, max_hp)
var hp: float = 20:
	set (val):
		hp = clampf(val, 0, max_hp)
		Messages.player_health_changed.emit(hp, max_hp)
var dash: bool = false
#endregion


#region /// Variabel State Machine
var states: Array[ PlayerState ]
var current_state: PlayerState: 
	get: return states.front()
var previous_state: PlayerState:
	get: return states[ 1 ]
#endregion

#region /// Variabel Standar
var direction: Vector2 = Vector2.ZERO
#endregion

func _ready() -> void:
	if get_tree().get_first_node_in_group("Player") != self:
		self.queue_free()
	
	# initialisasi state
	initialize_state()
	self.call_deferred("reparent", get_tree().root)
	
	damage_area.damage_taken.connect(_on_damage_taken)
	
	hp = max_hp
	
	PlayerHud.visible = true
	pass
	
func _process(_delta: float) -> void:
	update_direction()
	
	change_state( current_state.process(_delta) )
	pass
	
func _physics_process(_delta: float) -> void:
	velocity.y += get_gravity().y * _delta * gravity_multiplier
	change_state( current_state.physics_process(_delta) )
	move_and_slide()
	pass

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("jump") and velocity.y < 0:
		velocity.y += 0.5
	# DEBUG
	if OS.is_debug_build():
		if event is InputEventKey and event.pressed:
			if event.keycode == KEY_MINUS:
				if Input.is_key_pressed(KEY_SHIFT):
					max_hp -= 10
				else:
					hp -= 2
			elif event.keycode == KEY_EQUAL:
				if Input.is_key_pressed(KEY_SHIFT):
					max_hp += 10
				else:
					hp += 2
	# END DEBUG
	
	change_state( current_state.handle_input(event) )
	pass

func initialize_state() -> void:
	states = []
	
	# Ambil semua state
	for child in $States.get_children():
		if child is PlayerState:
			states.append( child )
			child.player = self
	
	# Stop kode ketika isi dari states tidak ada / 0
	if states.size() == 0:
		return
	
	# Initialisasi semua state
	for state in states:
		state.init()
		
	# Set state awal (Node teratas akan dimulai terlebih dahulu)
	change_state(current_state)
	current_state.enter()
	
	$Label.text = current_state.name
	pass


func change_state( new_state: PlayerState ) -> void:
	if new_state == null:
		return
	elif new_state == current_state:
		return
		
	if current_state:
		current_state.exit()
		
	states.push_front( new_state )
	current_state.enter()
	states.resize(3)
	
	$Label.text = current_state.name
	pass

func update_direction() -> void:
	if current_state == current_state.death:
		return
	
	var prev_direction: Vector2 = direction
	#direction = Input.get_vector("left", "right", "up", "down")
	
	var x_axis:= Input.get_axis("left", "right")
	var y_axis:= Input.get_axis("up", "down")
	
	direction = Vector2(x_axis, y_axis)
	
	if direction.x != 0:
		attack_area.flip(direction.x)
		Player_Node2D.scale.x = direction.x
	pass

func add_debug_indicator(color: Color = Color.RED) -> void:
	var debug: Node2D = DEBUG_JUMP_INDICATOR.instantiate()
	
	get_tree().root.add_child(debug)
	debug.global_position = global_position
	debug.modulate = color
	
	await get_tree().create_timer(3.0).timeout
	
	debug.queue_free()
	pass
	
func _on_player_healed(amount: float) -> void:
	hp += amount
	pass
	
func _on_damage_taken(attack_area: AttackArea) -> void:
	if current_state == current_state.death:
		return

	hp -= attack_area.damage
	damage_taken.emit()
	pass
