@icon("res://00_global/icons/attack_area.svg")
class_name AttackArea extends Area2D

@export var damage: float = 1

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_body_entered)
	visible = false
	monitorable = false
	monitoring = false
	pass

func _on_body_entered(body: Node2D) -> void:
	print("Body: ", body.name)
	
	if body is DamageArea:
		body.take_damage(self)
		var position: Vector2 = global_position
		position.x = body.global_position.x
		VisualEffects.hit(position)
	pass

func activate(duration: float = 0.1) -> void:
	set_activate()
	await get_tree().create_timer(duration).timeout
	set_activate(false)
	pass
	
func set_activate(val: bool = true) -> void:
	monitoring = val
	visible = val
	pass
	
func flip(direction_x: float) -> void:
	if direction_x > 0:
		scale.x = 1
	else:
		scale.x = -1
	pass
