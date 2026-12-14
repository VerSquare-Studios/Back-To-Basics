@icon("res://02_world/player/states/state.svg")
class_name BossState extends Node

var boss: Boss
var next_state: BossState

#region /// state references
# Add new boss states here, then give the state node a unique name in the scene.
@onready var idle: BossStateIdle = %Idle
@onready var chase: BossStateChase = %Chase
@onready var dash_attack: BossStateDashAttack = %DashAttack
@onready var roar: BossStateRoar = %Roar
@onready var hurt: BossStateHurt = %Hurt
@onready var death: BossStateDeath = %Death
#endregion

# Called when the boss initializes its state machine.
func init() -> void:
	pass

# Called when this state is entered.
func enter() -> void:
	pass

# Called when this state is left.
func exit() -> void:
	pass

# Called every idle frame.
func process(_delta: float) -> BossState:
	return next_state

# Called every physics frame.
func physics_process(_delta: float) -> BossState:
	return next_state

# Safe helper for states that need the player.
func get_player() -> Player:
	if is_instance_valid(boss.player):
		return boss.player
	return null
