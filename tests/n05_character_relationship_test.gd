extends Control

const RELATIONSHIP_SAVE_PATH := "user://n05_relationship_state.json"

var failures: Array[String] = []
var overlay: CommonOverlayLayer


func _ready() -> void:
	_cleanup_save_files()
	_check_character_catalog()
	_check_relationship_protection()
	await _check_relationship_persistence()
	_check_c01_relationship_events()
	await _check_character_archive_overlay()
	await _finish()


func _check_character_catalog() -> void:
	var controller := CharacterArchiveController.new()
	var view_model := controller.current_view_model
	_expect(
		view_model.state == &"NORMAL",
		"角色档案控制器没有进入 NORMAL"
	)
	_expect(
		view_model.profiles.size() == 13,
		"角色档案没有从 characters.json 生成 13 人目录"
	)
	_expect(
		view_model.selected_character_id == &"CHR-AME"
		and view_model.selected_profile.get("name", "")
		== "阿芽 / あめ",
		"角色档案默认选择不是阿芽"
	)
	var required_fields: Array[String] = [
		"arc",
		"visual",
		"game",
		"godot",
		"relations",
		"guardrail",
	]
	for profile: Dictionary in view_model.profiles:
		for field: String in required_fields:
			_expect(
				not str(profile.get(field, "")).is_empty(),
				"%s 缺少角色档案字段：%s"
				% [profile.get("id", ""), field]
			)
	controller.select_profile(&"CHR-TOKINO")
	_expect(
		controller.current_view_model.selected_profile.get(
			"name",
			""
		) == "时乃"
		and controller.current_view_model.selected_profile.get(
			"guardrail",
			""
		).contains("未原谅"),
		"角色档案选择没有切换到时乃的源数据"
	)


func _check_relationship_protection() -> void:
	var state := RelationshipState.apply_events(
		RelationshipState.empty_state(),
		[
			_event(
				"N05_SUPPORT_BASE",
				&"support",
				3,
				"建立可验证的关系基线。"
			),
		],
		[&"CHR-AME"]
	)
	_expect(not state.is_empty(), "支持事件未能建立关系状态")
	state = RelationshipState.apply_events(
		state,
		[
			_event(
				"N05_REFUSAL",
				&"refusal",
				-9,
				"拒绝不会扣除永久关系。"
			),
			_event(
				"N05_REST",
				&"rest",
				-9,
				"休息不会扣除永久关系。"
			),
			_event(
				"N05_NOT_FORGIVEN",
				&"not_forgiven",
				-9,
				"暂不原谅不会扣除永久关系。"
			),
			_event(
				"N05_WRONG_ANSWER",
				&"wrong_answer",
				-9,
				"答错不会扣除永久关系。"
			),
		],
		[&"CHR-AME"]
	)
	_expect(
		RelationshipState.permanent_bond(state, &"CHR-AME") == 3,
		"受保护事件扣除了永久关系"
	)
	var ame_state := RelationshipState.character_state(
		state,
		&"CHR-AME"
	)
	_expect(
		int(ame_state.get("boundary_event_count", 0)) == 4
		and RelationshipState.event_count(state, &"CHR-AME") == 5,
		"边界事件没有被完整记录"
	)
	var repeated := RelationshipState.apply_events(
		state,
		[
			_event(
				"N05_SUPPORT_BASE",
				&"support",
				99,
				"重复事件不应再次累计。"
			),
		],
		[&"CHR-AME"]
	)
	_expect(
		RelationshipState.permanent_bond(
			repeated,
			&"CHR-AME"
		) == 3
		and RelationshipState.event_count(
			repeated,
			&"CHR-AME"
		) == 5,
		"关系事件 event_id 没有保持幂等"
	)
	var unknown := RelationshipState.apply_events(
		RelationshipState.empty_state(),
		[
			{
				"event_id": "N05_UNKNOWN_CHARACTER",
				"character_id": "CHR-UNKNOWN",
				"event_type": "support",
				"permanent_delta": 1,
				"source_chapter_id": "C01",
				"description": "未知角色不得进入目录状态。",
			},
		],
		[&"CHR-AME"]
	)
	_expect(unknown.is_empty(), "未知角色关系事件未被拒绝")


func _check_relationship_persistence() -> void:
	_expect(
		SaveService.configure_storage_path(
			RELATIONSHIP_SAVE_PATH
		),
		"N05 无法配置隔离存档"
	)
	SaveService.load_save()
	_expect(await SaveService.new_game(), "N05 新存档写入失败")
	var story_before := SaveService.story_progress()
	var saved := await SaveService.update_chapter_state(
		{
			"relationship_events": [
				_event(
					"N05_SAVE_SUPPORT",
					&"support",
					1,
					"保存支持事件。"
				),
				_event(
					"N05_SAVE_REFUSAL",
					&"refusal",
					-100,
					"保存拒绝事件。"
				),
			],
		}
	)
	_expect(saved, "关系事件没有写入真实存档")
	var persisted := SaveService.relationship_state()
	_expect(
		RelationshipState.permanent_bond(
			persisted,
			&"CHR-AME"
		) == 1
		and RelationshipState.event_count(
			persisted,
			&"CHR-AME"
		) == 2,
		"真实存档没有钳制拒绝事件的负向变化"
	)
	_expect(
		SaveService.story_progress() == story_before,
		"关系事件更新覆盖了剧情位置"
	)
	_expect(
		await SaveService.update_chapter_state(
			{
				"relationship_events": [
					_event(
						"N05_SAVE_SUPPORT",
						&"support",
						1,
						"重复保存支持事件。"
					),
				],
			}
		),
		"重复关系事件保存失败"
	)
	_expect(
		RelationshipState.permanent_bond(
			SaveService.relationship_state(),
			&"CHR-AME"
		) == 1,
		"重复保存让关系事件被累计两次"
	)
	var disk_before := FileAccess.get_file_as_string(
		RELATIONSHIP_SAVE_PATH
	)
	_expect(
		not await SaveService.update_chapter_state(
			{
				"relationship_events": [
					{
						"event_id": "N05_SAVE_UNKNOWN",
						"character_id": "CHR-UNKNOWN",
						"event_type": "support",
						"permanent_delta": 1,
						"source_chapter_id": "C01",
						"description": "未知角色不能写入存档。",
					},
				],
			}
		),
		"未知角色关系事件被真实存档接受"
	)
	_expect(
		FileAccess.get_file_as_string(RELATIONSHIP_SAVE_PATH)
		== disk_before,
		"未知角色关系事件修改了磁盘快照"
	)
	SaveService.load_save()


func _check_c01_relationship_events() -> void:
	var controller := ChapterOneController.new(
		{"story_node_id": &"C01_CAMPFIRE"}
	)
	var cases: Array[Dictionary] = [
		{
			"response": "shared",
			"type": &"support",
			"delta": 1,
		},
		{
			"response": "liked",
			"type": &"support",
			"delta": 1,
		},
		{
			"response": "declined",
			"type": &"refusal",
			"delta": 0,
		},
	]
	for case: Dictionary in cases:
		controller.story_flags["round_candy_response"] = (
			case.get("response", "")
		)
		var events_value: Variant = controller.call(
			"_relationship_events_for_completion"
		)
		_expect(
			events_value is Array
			and (events_value as Array).size() == 1,
			"C01 圆糖回应没有生成唯一关系事件：%s"
			% case.get("response", "")
		)
		if not events_value is Array or events_value.is_empty():
			continue
		var event: Dictionary = events_value[0]
		_expect(
			StringName(event.get("character_id", &""))
			== &"CHR-AME"
			and StringName(event.get("event_type", &""))
			== StringName(case.get("type", &""))
			and int(event.get("permanent_delta", -1))
			== int(case.get("delta", -1)),
			"C01 圆糖关系事件类型或变化量错误：%s"
			% case.get("response", "")
		)


func _check_character_archive_overlay() -> void:
	overlay = CommonOverlayLayer.new()
	add_child(overlay)
	await _settle()
	overlay.show_modal(
		&"character_archive",
		{
			"selected_character_id": &"CHR-AME",
			"relationship_state": (
				SaveService.relationship_state()
			),
		}
	)
	await _settle()
	_expect(
		overlay.active_modal_kind() == &"character_archive",
		"首页角色档案覆盖层没有打开"
	)
	var view := overlay.character_archive_view
	var controller := overlay.character_archive_controller
	_expect(view is CharacterArchiveView, "覆盖层缺少角色档案 View")
	_expect(
		controller is CharacterArchiveController,
		"覆盖层缺少角色档案 Controller"
	)
	if view == null or controller == null:
		return
	_expect(
		view.profile_buttons.size() == 13,
		"覆盖层没有生成 13 个真实角色按钮"
	)
	_expect(
		view.name_label is Label
		and view.name_label.text == "阿芽 / あめ"
		and view.arc_label is Label
		and view.arc_label.text.contains("建立边境地图梦想")
		and view.interfaces_label is Label
		and view.interfaces_label.text.contains(
			"RelationshipEvent"
		),
		"阿芽档案没有用真实 Godot 文本节点完整渲染"
	)
	var tokino_button := view.profile_buttons.get(
		&"CHR-TOKINO"
	) as V6Button
	_expect(tokino_button != null, "角色目录缺少时乃按钮")
	if tokino_button != null:
		tokino_button.pressed.emit()
		await get_tree().process_frame
		_expect(
			view.name_label.text == "时乃"
			and view.relationships_label.text.contains(
				"边界冲突后合作"
			)
			and view.guardrail_label.text.contains("未原谅"),
			"角色选择 Signal 没有刷新时乃完整档案"
		)
	overlay.close_modal()
	await get_tree().process_frame
	_expect(not overlay.is_modal_open(), "角色档案覆盖层无法关闭")


func _event(
	event_id: String,
	event_type: StringName,
	permanent_delta: int,
	description: String
) -> Dictionary:
	return {
		"event_id": event_id,
		"character_id": "CHR-AME",
		"event_type": str(event_type),
		"permanent_delta": permanent_delta,
		"source_chapter_id": "C01",
		"description": description,
	}


func _settle() -> void:
	for _frame: int in range(4):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _cleanup_save_files() -> void:
	for path: String in [
		RELATIONSHIP_SAVE_PATH,
		RELATIONSHIP_SAVE_PATH + ".bak",
		RELATIONSHIP_SAVE_PATH + ".tmp",
		RELATIONSHIP_SAVE_PATH + ".corrupt",
	]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(
				ProjectSettings.globalize_path(path)
			)


func _finish() -> void:
	_cleanup_save_files()
	SaveService.reset_storage_path()
	if failures.is_empty():
		print(
			"N05_CHARACTER_RELATIONSHIP_OK: "
			+ "13 profiles, protected boundaries, persisted events"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
