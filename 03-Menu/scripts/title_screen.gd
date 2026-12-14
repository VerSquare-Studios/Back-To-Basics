extends CanvasLayer

@onready var main_menu: VBoxContainer = %MainMenu
@onready var start: TextureButton = %start

func _ready() -> void:
	start.pressed.connect(_start_the_game)
	show_main_menu()
	pass
	
func show_main_menu() -> void:
	main_menu.visible = true
	pass

func _start_the_game() -> void:
	SaveManager.create_new_game_save()
	SceneManager.transition_scene(
		"res://01_world/scenes/main.tscn",
		"", Vector2.ZERO, "up"
	)
	pass
