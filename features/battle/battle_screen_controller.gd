extends RefCounted
class_name BattleScreenController

signal view_model_changed(view_model: BattleViewModel)

const DEFAULT_MOCK: Dictionary = {
	"player": {
		"name": "旅者",
		"resource_name": "心音",
		"hp": 100,
		"max_hp": 100,
		"shield": 0,
	},
	"player_statuses": [
		{"symbol": "◇", "name": "风之指引", "turns": 2},
		{"symbol": "耳", "name": "专注聆听", "turns": 1},
	],
	"resonance": {
		"value": 2,
		"maximum": 5,
	},
	"enemy": {
		"name": "失真回声 · 漂游体",
		"hp": 100,
		"max_hp": 100,
		"barrier": 0,
		"stage": "初始失真",
	},
	"enemy_intent": {
		"symbol": "!",
		"title": "噪声冲击",
		"detail": "心音 -8",
		"timing": "下一行动",
	},
	"companion": {
		"name": "希音",
		"line": "聆听它的开端！",
	},
	"action_resource": {
		"current": 3,
		"maximum": 3,
		"label": "声能",
	},
}

var current_view_model: BattleViewModel
var _mock: Dictionary
var _phase: StringName = &"PLANNING"
var _phase_label: String = "规划阶段"
var _turn: int = 1
var _input_locked: bool = false


func _init(mock: Dictionary = {}) -> void:
	_mock = DEFAULT_MOCK.duplicate(true)
	for key: Variant in mock:
		_mock[key] = mock[key]
	current_view_model = _build_view_model()


func set_phase(
	phase: StringName,
	label: String,
	locked: bool = false
) -> void:
	_phase = phase
	_phase_label = label
	_input_locked = locked
	_publish()


func set_enemy_hp(value: int) -> void:
	var enemy: Dictionary = _mock.get("enemy", {})
	var maximum := maxi(int(enemy.get("max_hp", 100)), 1)
	enemy["hp"] = clampi(value, 0, maximum)
	_mock["enemy"] = enemy
	_publish()


func set_action_resource(current: int) -> void:
	var resource: Dictionary = _mock.get("action_resource", {})
	var maximum := maxi(int(resource.get("maximum", 3)), 0)
	resource["current"] = clampi(current, 0, maximum)
	_mock["action_resource"] = resource
	_publish()


func restart() -> void:
	_mock = DEFAULT_MOCK.duplicate(true)
	_phase = &"PLANNING"
	_phase_label = "规划阶段"
	_turn = 1
	_input_locked = false
	_publish()


func set_turn(value: int) -> void:
	_turn = maxi(value, 1)
	_publish()


func _build_view_model() -> BattleViewModel:
	return BattleViewModel.new(
		_mock.get("player", {}),
		_typed_dictionaries(_mock.get("player_statuses", [])),
		_mock.get("resonance", {}),
		_mock.get("enemy", {}),
		_mock.get("enemy_intent", {}),
		_mock.get("companion", {}),
		_phase,
		_phase_label,
		_turn,
		_mock.get("action_resource", {}),
		_input_locked
	)


func _typed_dictionaries(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result


func _publish() -> void:
	current_view_model = _build_view_model()
	view_model_changed.emit(current_view_model)
