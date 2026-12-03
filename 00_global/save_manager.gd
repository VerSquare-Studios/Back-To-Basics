extends Node

const SLOT: Array[String] = [
	"save_01", "save_02", "save_03"
]

var current_slot: int = 0
var save_data: Dictionary
var discovered_area: Array = []
var persistent_data: Dictionary = {}


func _ready() -> void:
	pass
	
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_F6 and not event.echo:
			save_game()
		elif event.keycode == KEY_F7 and not event.echo:
			load_game()
	
	pass
	
func create_new_game_save() -> void:
	discovered_area.clear()
	persistent_data.clear()
	
	var new_game_scene: String = "uid://c2y7d0i6wqdnc"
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
	
	var save_file = FileAccess.open(get_file_name(), FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	
	pass
	
func save_game() -> void:
	print("saving game...")
	
	var player: Player = get_tree().get_first_node_in_group("Player")
	
	save_data = {
		"scene_path": SceneManager.current_scene_uid,
		"x": player.global_position.x,
		"y": player.global_position.y,
		"hp": player.hp,
		"max_hp": player.max_hp,
		"dash": player.dash,
		"discovered_area": discovered_area,
		"persistent_data": persistent_data,
	}
	var save_file = FileAccess.open(get_file_name(), FileAccess.WRITE)
	save_file.store_line(JSON.stringify(save_data))
	
	pass
	
func load_game() -> void:
	print("loading save game...")
	
	if not FileAccess.file_exists(get_file_name()):
		return
	
	var save_file = FileAccess.open(get_file_name(), FileAccess.READ)
	save_data = JSON.parse_string(save_file.get_line())
	
	persistent_data = save_data.get("persistent_data", {})
	discovered_area = save_data.get("discovered_areas", [])
	var scene_path: String = save_data.get("scene_path", "uid://c2y7d0i6wqdnc")
	
	if scene_path == SceneManager.current_scene_uid:
		print("[SaveManager] Alredy on that scene.")
		return
	
	SceneManager.transition_scene(scene_path, "", Vector2.ZERO, "up")
	
	await SceneManager.new_scene_ready
	
	setup_player()
	pass

func setup_player() -> void:
	var player: Player = null 
	while not player: 
		get_tree().get_first_node_in_group("Player")
		await get_tree().process_frame
	
	player.max_hp = save_data.get("max_hp", 20)
	player.hp = save_data.get("hp", 20)
	player.dash = save_data.get("dash", false)
	
	player.global_position = Vector2(
		save_data.get("x", 0),
		save_data.get("y", 0)
	)
	pass
	
func get_file_name() -> String:
	return "user://" + SLOT[current_slot] + ".sav"
