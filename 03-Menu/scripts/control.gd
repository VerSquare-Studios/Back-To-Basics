extends Control

var _is_transitioning := false


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_openmain_pressed() -> void:
	# Prevent a second click from starting another fade/scene change.
	if _is_transitioning:
		return
	_is_transitioning = true
	$openmain.disabled = true

	$AnimationPlayer.play("fade_out")
	await $AnimationPlayer.animation_finished

	# The node can be removed while the animation is playing.
	if not is_inside_tree():
		return

	get_tree().change_scene_to_file("res://03-Menu/title_screen/title_screen.tscn")
