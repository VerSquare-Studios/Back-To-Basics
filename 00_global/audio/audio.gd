extends Node

enum REVERB_TYPE {
	NONE,
	SMALL,
	MEDIUM,
	LARGE
}

@export var ui_focus_audio: AudioStream
@export var ui_select_audio: AudioStream
@export var ui_cancel_audio: AudioStream
@export var ui_success_audio: AudioStream
@export var ui_error_audio: AudioStream

var current_track: int = 0
var music_tweens: Array[Tween]
var ui_audio_player: AudioStreamPlaybackPolyphonic

@onready var music_1: AudioStreamPlayer = $Music1
@onready var music_2: AudioStreamPlayer = $Music2
@onready var ui: AudioStreamPlayer = $UI

func _ready() -> void:
	ui.play()
	ui_audio_player = ui.get_stream_playback()
	pass

func play_music(audio: AudioStream) -> void:
	var current_player: AudioStreamPlayer = get_music_player(current_track)
	
	if current_player.stream == audio:
		return
	
	var next_track: int = wrapi(current_track + 1, 0, 2)
	var next_player: AudioStreamPlayer = get_music_player(next_track)
	
	next_player.stream = audio
	next_player.volume_linear = 0.0
	next_player.play()
	
	for tween in music_tweens:
		tween.kill()
	music_tweens.clear()
	
	fade_track_out(current_player)
	fade_track_in(next_player)
	
	current_track = next_track
	pass
	
func fade_track_out(player: AudioStreamPlayer) -> void:
	var tween:  Tween = create_tween()
	music_tweens.append(tween)
	tween.tween_property(player, "volume_linear", 0.0, 1.5)
	tween.tween_callback(player.stop)
	pass

func fade_track_in(player: AudioStreamPlayer) -> void:
	var tween:  Tween = create_tween()
	music_tweens.append(tween)
	tween.tween_property(player, "volume_linear", 1.0, 1.0)
	pass

func get_music_player(index: int) -> AudioStreamPlayer:
	if index == 0:
		return music_1
	else:
		return music_2

func set_reverb(type: REVERB_TYPE) -> void:
	pass

func play_spatial_sound(audio: AudioStream, pos: Vector2) -> void:
	var audio_player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
	add_child(audio_player)
	audio_player.bus = "SFX"
	audio_player.global_position = pos
	audio_player.stream = audio
	audio_player.finished.connect(audio_player.queue_free)
	audio_player.play()
	pass

func play_ui_audio(audio: AudioStream) -> void:
	if ui_audio_player:
		ui_audio_player.play_stream(audio)
	pass 

# For title screen
func setup_button_audio(node: Node) -> void:
	for child: Button in node.find_children("*", "Button", true, false):
		child.pressed.connect(ui_select)
		child.focus_entered.connect(ui_focus_change)
	pass

#region /// ui options
func ui_focus_change() -> void:
	play_ui_audio(ui_focus_audio)
	pass

func ui_select() -> void:
	play_ui_audio(ui_select_audio)
	pass

func ui_cancel() -> void:
	play_ui_audio(ui_cancel_audio)
	pass
	
func ui_success() -> void:
	play_ui_audio(ui_success_audio)
	pass
	
func ui_error() -> void:
	play_ui_audio(ui_error_audio)
	pass
#endregion
