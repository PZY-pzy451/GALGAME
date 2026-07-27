extends RefCounted
class_name BattleViewModel

var player: Dictionary
var player_statuses: Array[Dictionary]
var resonance: Dictionary
var enemy: Dictionary
var enemy_intent: Dictionary
var companion: Dictionary
var phase: StringName
var phase_label: String
var turn: int
var action_resource: Dictionary
var input_locked: bool


func _init(
	player_value: Dictionary = {},
	player_statuses_value: Array[Dictionary] = [],
	resonance_value: Dictionary = {},
	enemy_value: Dictionary = {},
	enemy_intent_value: Dictionary = {},
	companion_value: Dictionary = {},
	phase_value: StringName = &"PLANNING",
	phase_label_value: String = "规划阶段",
	turn_value: int = 1,
	action_resource_value: Dictionary = {},
	input_locked_value: bool = false
) -> void:
	player = player_value.duplicate(true)
	player_statuses = player_statuses_value.duplicate(true)
	resonance = resonance_value.duplicate(true)
	enemy = enemy_value.duplicate(true)
	enemy_intent = enemy_intent_value.duplicate(true)
	companion = companion_value.duplicate(true)
	phase = phase_value
	phase_label = phase_label_value
	turn = turn_value
	action_resource = action_resource_value.duplicate(true)
	input_locked = input_locked_value
