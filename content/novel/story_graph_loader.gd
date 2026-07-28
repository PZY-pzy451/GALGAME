extends RefCounted
class_name StoryGraphLoader

const ALLOWED_NODE_TYPES: PackedStringArray = [
	"narrative",
	"choice",
	"tap",
	"checklist",
	"question",
	"transition",
]

var story_path: String
var expected_chapter_id: StringName
var required_node_ids: PackedStringArray
var document_label: String


func _init(
	story_path_value: String,
	chapter_id_value: StringName,
	required_node_ids_value: PackedStringArray,
	document_label_value: String
) -> void:
	story_path = story_path_value
	expected_chapter_id = chapter_id_value
	required_node_ids = required_node_ids_value.duplicate()
	document_label = document_label_value


func load_story() -> Dictionary:
	if not FileAccess.file_exists(story_path):
		return _payload(
			&"",
			&"",
			[],
			["%s 剧情文件不存在：%s" % [document_label, story_path]]
		)
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(story_path)
	)
	if parse_error != OK:
		return _payload(
			&"",
			&"",
			[],
			[
				"%s JSON 解析失败（第 %d 行）：%s"
				% [
					document_label,
					parser.get_error_line(),
					parser.get_error_message(),
				],
			]
		)
	return validate_document(parser.data)


func validate_document(value: Variant) -> Dictionary:
	var errors: Array[String] = []
	if not value is Dictionary:
		errors.append("%s 剧情根节点必须是对象" % document_label)
		return _payload(&"", &"", [], errors)
	var document := value as Dictionary
	var chapter_id := StringName(document.get("chapter_id", ""))
	var start_node_id := StringName(
		document.get("start_node_id", "")
	)
	if chapter_id != expected_chapter_id:
		errors.append(
			"%s 剧情 chapter_id 必须是 %s"
			% [document_label, expected_chapter_id]
		)
	if start_node_id == &"":
		errors.append("%s 剧情缺少 start_node_id" % document_label)
	var nodes_value: Variant = document.get("nodes", [])
	if not nodes_value is Array:
		errors.append("%s 剧情 nodes 必须是数组" % document_label)
		return _payload(
			chapter_id,
			start_node_id,
			[],
			errors
		)
	var nodes: Array[StoryNodeData] = []
	for index: int in range((nodes_value as Array).size()):
		var node_value: Variant = (nodes_value as Array)[index]
		if not node_value is Dictionary:
			errors.append(
				"%s 第 %d 个节点必须是对象"
				% [document_label, index]
			)
			continue
		var node := StoryNodeData.from_dictionary(
			node_value as Dictionary
		)
		for message: String in node.validation_errors():
			errors.append(
				"%s 第 %d 个节点：%s"
				% [document_label, index, message]
			)
		if str(node.node_type) not in ALLOWED_NODE_TYPES:
			errors.append(
				"%s 的 node_type 无效：%s"
				% [node.node_id, node.node_type]
			)
		nodes.append(node)
	_validate_graph(start_node_id, nodes, errors)
	_validate_required_nodes(nodes, errors)
	return _payload(chapter_id, start_node_id, nodes, errors)


func find_node(
	payload: Dictionary,
	node_id: StringName
) -> StoryNodeData:
	var by_id_value: Variant = payload.get("nodes_by_id", {})
	if not by_id_value is Dictionary:
		return null
	var node_value: Variant = (by_id_value as Dictionary).get(node_id)
	if node_value is StoryNodeData:
		return node_value as StoryNodeData
	return null


func _validate_graph(
	start_node_id: StringName,
	nodes: Array[StoryNodeData],
	errors: Array[String]
) -> void:
	var nodes_by_id: Dictionary = {}
	for node: StoryNodeData in nodes:
		if node.node_id == &"":
			continue
		if nodes_by_id.has(node.node_id):
			errors.append(
				"%s 节点 ID 重复：%s"
				% [document_label, node.node_id]
			)
		nodes_by_id[node.node_id] = node
	if start_node_id != &"" and not nodes_by_id.has(start_node_id):
		errors.append(
			"%s 起始节点不存在：%s"
			% [document_label, start_node_id]
		)
	for node: StoryNodeData in nodes:
		if (
			node.next_node_id != &""
			and not nodes_by_id.has(node.next_node_id)
		):
			errors.append(
				"%s 指向不存在的下一节点 %s"
				% [node.node_id, node.next_node_id]
			)
		for choice: ChoiceData in node.choices:
			if (
				choice.next_node_id != &""
				and not nodes_by_id.has(choice.next_node_id)
			):
				errors.append(
					"%s 的选项 %s 指向不存在的节点 %s"
					% [
						node.node_id,
						choice.choice_id,
						choice.next_node_id,
					]
				)
	var reachable: Dictionary = {}
	_mark_reachable(start_node_id, nodes_by_id, reachable)
	for node: StoryNodeData in nodes:
		if node.node_id != &"" and not reachable.has(node.node_id):
			errors.append(
				"%s 存在不可达节点：%s"
				% [document_label, node.node_id]
			)


func _mark_reachable(
	node_id: StringName,
	nodes_by_id: Dictionary,
	reachable: Dictionary
) -> void:
	if (
		node_id == &""
		or reachable.has(node_id)
		or not nodes_by_id.has(node_id)
	):
		return
	reachable[node_id] = true
	var node := nodes_by_id[node_id] as StoryNodeData
	_mark_reachable(node.next_node_id, nodes_by_id, reachable)
	for choice: ChoiceData in node.choices:
		_mark_reachable(
			choice.next_node_id,
			nodes_by_id,
			reachable
		)


func _validate_required_nodes(
	nodes: Array[StoryNodeData],
	errors: Array[String]
) -> void:
	var ids: Dictionary = {}
	for node: StoryNodeData in nodes:
		ids[node.node_id] = true
	for required_id: String in required_node_ids:
		if not ids.has(StringName(required_id)):
			errors.append(
				"%s 缺少必需节点：%s"
				% [document_label, required_id]
			)


func _payload(
	chapter_id: StringName,
	start_node_id: StringName,
	nodes_value: Array,
	errors: Array[String]
) -> Dictionary:
	var by_id: Dictionary = {}
	for node_value: Variant in nodes_value:
		if node_value is StoryNodeData:
			var node := node_value as StoryNodeData
			by_id[node.node_id] = node
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"chapter_id": chapter_id,
		"start_node_id": start_node_id,
		"nodes": nodes_value,
		"nodes_by_id": by_id,
	}
