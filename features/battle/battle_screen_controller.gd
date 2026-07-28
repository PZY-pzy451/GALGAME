extends RefCounted
class_name BattleScreenController

signal view_model_changed(view_model: BattleViewModel)
signal action_queue_changed(
	queue: Array[StringName],
	used_resource: int,
	available_resource: int
)
signal action_rejected(reason: String)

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
var _initial_mock: Dictionary
var _phase: StringName = &"PLANNING"
var _phase_label: String = "规划阶段"
var _turn: int = 1
var _input_locked: bool = false
var _action_items: Dictionary = {}
var _action_queue: Array[StringName] = [&"", &"", &""]
var _maximum_action_resource: int = 3


func _init(mock: Dictionary = {}) -> void:
	_mock = DEFAULT_MOCK.duplicate(true)
	for key: Variant in mock:
		_mock[key] = mock[key]
	_initial_mock = _mock.duplicate(true)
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


func configure_action_items(
	items: Array[Dictionary],
	slot_count: int = 3,
	maximum_resource: int = 3
) -> void:
	_action_items.clear()
	for item: Dictionary in items:
		var model := ActionItemViewModel.from_dictionary(item)
		if model.item_id != &"":
			_action_items[model.item_id] = model
	_action_queue.clear()
	_action_queue.resize(clampi(slot_count, 1, 3))
	_action_queue.fill(&"")
	_maximum_action_resource = maxi(maximum_resource, 0)
	var resource: Dictionary = _mock.get("action_resource", {})
	resource["maximum"] = _maximum_action_resource
	resource["current"] = _maximum_action_resource
	_mock["action_resource"] = resource
	_publish_queue()


func toggle_action(item_id: StringName) -> bool:
	if not _can_edit_queue():
		return _reject_action("当前阶段不能调整行动")
	var existing := _action_queue.find(item_id)
	if existing >= 0:
		_action_queue[existing] = &""
		_publish_queue()
		return true
	var empty_slot := _action_queue.find(&"")
	if empty_slot < 0:
		return _reject_action("三个行动槽已经排满")
	return drop_action(item_id, empty_slot)


func drop_action(item_id: StringName, slot_index: int) -> bool:
	if not _can_edit_queue():
		return _reject_action("当前阶段不能调整行动")
	if not _action_items.has(item_id):
		return _reject_action("未知行动项")
	if slot_index < 0 or slot_index >= _action_queue.size():
		return _reject_action("行动槽无效")
	var model := _action_items[item_id] as ActionItemViewModel
	if not model.is_enabled:
		return _reject_action(
			model.disabled_reason
			if not model.disabled_reason.is_empty()
			else "该行动项当前不可用"
		)
	var candidate := _action_queue.duplicate()
	var existing := candidate.find(item_id)
	if existing >= 0:
		candidate[existing] = &""
	candidate[slot_index] = item_id
	if _queue_cost(candidate) > _maximum_action_resource:
		return _reject_action("声能不足，无法放入该槽")
	_action_queue = candidate
	_publish_queue()
	return true


func remove_action_at(slot_index: int) -> bool:
	if not _can_edit_queue():
		return _reject_action("当前阶段不能调整行动")
	if slot_index < 0 or slot_index >= _action_queue.size():
		return _reject_action("行动槽无效")
	if _action_queue[slot_index] == &"":
		return false
	_action_queue[slot_index] = &""
	_publish_queue()
	return true


func recall_last_action() -> bool:
	if not _can_edit_queue():
		return _reject_action("当前阶段不能调整行动")
	for index: int in range(_action_queue.size() - 1, -1, -1):
		if _action_queue[index] != &"":
			_action_queue[index] = &""
			_publish_queue()
			return true
	return false


func action_queue() -> Array[StringName]:
	return _action_queue.duplicate()


func queued_action_cost() -> int:
	return _queue_cost(_action_queue)


func set_enemy_hp(value: int) -> void:
	var enemy: Dictionary = _mock.get("enemy", {})
	var maximum := maxi(int(enemy.get("max_hp", 100)), 1)
	enemy["hp"] = clampi(value, 0, maximum)
	_mock["enemy"] = enemy
	_publish()


func complete_turn() -> StringName:
	if _phase != &"TURN_END" or _input_locked:
		_reject_action("当前阶段不能结束回合")
		return _phase
	if is_enemy_defeated():
		_phase = &"RESULT"
		_phase_label = "正在结算"
		_input_locked = true
		_publish()
		return _phase
	_turn += 1
	_phase = &"PLANNING"
	_phase_label = "规划阶段"
	_input_locked = false
	_action_queue.fill(&"")
	_publish_queue()
	return _phase


func is_enemy_defeated() -> bool:
	var enemy: Dictionary = _mock.get("enemy", {})
	return int(enemy.get("hp", 0)) <= 0


func set_action_resource(current: int) -> void:
	var resource: Dictionary = _mock.get("action_resource", {})
	var maximum := maxi(int(resource.get("maximum", 3)), 0)
	resource["current"] = clampi(current, 0, maximum)
	_mock["action_resource"] = resource
	_publish()


func restart() -> void:
	_mock = _initial_mock.duplicate(true)
	_phase = &"PLANNING"
	_phase_label = "规划阶段"
	_turn = 1
	_input_locked = false
	_action_queue.fill(&"")
	_publish_queue()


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


func _can_edit_queue() -> bool:
	return _phase == &"PLANNING" and not _input_locked


func _queue_cost(queue: Array[StringName]) -> int:
	var total := 0
	for item_id: StringName in queue:
		if item_id == &"" or not _action_items.has(item_id):
			continue
		var model := _action_items[item_id] as ActionItemViewModel
		total += maxi(model.cost, 0)
	return total


func _publish_queue() -> void:
	var used := _queue_cost(_action_queue)
	var resource: Dictionary = _mock.get("action_resource", {})
	resource["maximum"] = _maximum_action_resource
	resource["current"] = maxi(
		_maximum_action_resource - used,
		0
	)
	_mock["action_resource"] = resource
	_publish()
	action_queue_changed.emit(
		_action_queue.duplicate(),
		used,
		int(resource.get("current", 0))
	)


func _reject_action(reason: String) -> bool:
	action_rejected.emit(reason)
	return false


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
