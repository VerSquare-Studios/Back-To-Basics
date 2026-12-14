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

		# Taking damage as the player uses the DAMAGE effect.
		# Hitting a boss uses the HIT effect instead.
		if _belongs_to_group(body, &"Boss"):
			VisualEffects.hit(position)
		else:
			VisualEffects.damage(position)
	pass

func _belongs_to_group(node: Node, group: StringName) -> bool:
	var current: Node = node
	while current:
		if current.is_in_group(group):
			return true
		current = current.get_parent()
	return false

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
