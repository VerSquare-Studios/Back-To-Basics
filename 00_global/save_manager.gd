extends Node

var current_slot: int = 0
var save_data: Dictionary
var discovered_area: Array = []
var persistent_data: Dictionary = {}


func _ready() -> void:
	pass
	
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F8 and not event.echo:
			save_game()
		elif event.keycode == KEY_F7 and not event.echo:
			load_game()
	
	pass
	
func create_new_game_save() -> void:
	var new_game_scene: String = "uid://cgc5diq6jjt7c"
	
	discovered_area.append(new_game_scene)
	
	save_data = {
		"scene_path": get_tree().root.scene_file_path,
		"x": 95.0,
		"y": 97.0,
		"hp": 20,
		"max_hp": 20,
		"dash": false,
		"double_jump": false,
		"ground_slam": false,
		"discovered_area": discovered_area,
		"persistent_data": persistent_data,
	}
	
	var save_file = FileAccess.open("user://save.sav", FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	
	pass
	
func save_game() -> void:
	print("saving game...")
	
	#save_data = {
		#"scene_path": get_tree().root.scene_file_path,
		#"x": 95.0,
		#"y": 97.0,
		#"hp": 20,
		#"max_hp": 20,
		#"dash": false,
		#"double_jump": false,
		#"ground_slam": false,
		#"discovered_area": discovered_area,
		#"persistent_data": persistent_data,
	#}
	
	pass
	
func load_game() -> void:
	print("loading save game...")
	pass
