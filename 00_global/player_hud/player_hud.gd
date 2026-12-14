extends CanvasLayer

@onready var hp_margin_container: MarginContainer = %HPMarginContainer
@onready var hp_bar: TextureProgressBar = %HPBar

@onready var dead: Control = %Dead
@onready var button: Button = $Control/Dead/HBoxContainer/Button
@onready var button_2: Button = $Control/Dead/HBoxContainer/Button2

@onready var boss_hp: Control = %BossHP
@onready var boss_hp_bar: ProgressBar = %ProgressBar
@onready var boss_name: Label = %BossName

@onready var gold_container: Control = %GoldContainer
@onready var gold_label: Label = %GoldLabel
@onready var hint_label: Label = %HintLabel

var _gold_visible: bool = false
var _hint_text: String = ""


func _ready() -> void:
	Messages.player_health_changed.connect(update_health_bar)
	SaveManager.gold_changed.connect(_on_gold_changed)

	hp_margin_container.visible = false
	boss_hp.visible = false
	dead.visible = false
	gold_container.visible = false
	button.pressed.connect(_on_load_pressed)
	button_2.pressed.connect(_on_quit_pressed)
	_on_gold_changed(SaveManager.gold)
	pass


func _process(_delta: float) -> void:
	# Uang player hanya tampil saat bermain di world 01.
	var show_gold: bool = SaveManager.is_world1()
	if show_gold != _gold_visible:
		_gold_visible = show_gold
		gold_container.visible = show_gold
	_update_hint()


## Petunjuk kontrol di bagian bawah HUD.
func _update_hint() -> void:
	if hint_label == null:
		return

	var text: String = ""
	if dead.visible:
		text = ""
	elif SaveManager.is_world1():
		text = "WASD: gerak\nE: interaksi\nTab: inventory"
	elif SaveManager.is_world2():
		text = "A/D: gerak\nSpasi: lompat\nKlik: serang"

	if text == _hint_text:
		return
	_hint_text = text
	hint_label.text = text
	hint_label.visible = text != ""


func _on_gold_changed(new_gold: int) -> void:
	if gold_label != null:
		gold_label.text = str(new_gold)
	
func update_health_bar(hp: float, max_hp: float) -> void:
	var value: float = (hp / max_hp) * 100
	hp_bar.value = value
	hp_margin_container.size.x = max_hp + 22
	pass
 
func show_game_over() -> void:
	button.visible = false
	button_2.visible = false
	
	dead.modulate.a = 0
	dead.visible = true
	
	var tween: Tween = create_tween()
	tween.tween_property(dead, "modulate", Color.WHITE, 3.0)
	await tween.finished
	
	var has_save: bool = SaveManager.save_file_exists(SaveManager.current_slot)
	button.visible = has_save
	button_2.visible = true
	
	if has_save:
		button.grab_focus()
	else:
		button_2.grab_focus()
	pass

func clear_game_over() -> void:
	button.visible = false
	button_2.visible = false
	dead.visible = false
	pass

func show_boss_hp(name: String) -> void:
	hp_margin_container.visible = true
	boss_hp_bar.value = 1.0
	boss_name.text = name
	boss_hp.visible = true
	pass

func update_boss_hp(hp: float, max_hp: float) -> void:
	if max_hp <= 0.0:
		boss_hp_bar.value = 0.0
		return

	boss_hp_bar.value = clampf(hp / max_hp, 0.0, 1.0)
	pass

func hide_boss_hp() -> void:
	hp_margin_container.visible = false
	boss_hp.visible = false
	pass

func _on_load_pressed() -> void:
	clear_game_over()
	SaveManager.load_game()
	pass
	
func _on_quit_pressed() -> void:
	clear_game_over()
	hide_boss_hp()
	
	var player: Node = get_tree().get_first_node_in_group("Player")
	if player:
		player.queue_free()
	
	SceneManager.transition_scene("res://03-Menu/title_screen/title_screen.tscn", "", Vector2.ZERO, "up")
	pass
