class_name DustEffect extends AnimatedSprite2D

enum TYPE {LAND, HIT}

func start(type: TYPE) -> void:
	var anim_name: String = "land_jump"
	match type:
		TYPE.LAND:
			position.y -= 4
		TYPE.HIT:
			anim_name = "hit"
			position.y -= 8
			rotation_degrees = randi_range(0, 3) * 90
	
	play(anim_name)
	await animation_finished
	queue_free()
	pass
