extends Node

const DUST_EFFECT = preload("uid://p5tlvg8bkloo")

signal camera_shook(strength)

func _create_dust_effects(pos: Vector2) -> DustEffect:
	var dust: DustEffect = DUST_EFFECT.instantiate()
	add_child(dust)
	dust.global_position = pos
	return dust
	
func land_dust(pos: Vector2) -> void:
	var dust: DustEffect = _create_dust_effects(pos)
	dust.start(DustEffect.TYPE.LAND)
	pass

func hit(pos: Vector2) -> void:
	var dust: DustEffect = _create_dust_effects(pos)
	dust.start(DustEffect.TYPE.HIT)
	pass

func damage(pos: Vector2) -> void:
	var dust: DustEffect = _create_dust_effects(pos)
	dust.start(DustEffect.TYPE.DAMAGE)
	pass
	
func camera_shake(strength: float = 1.0) -> void:
	camera_shook.emit(strength)
	pass
