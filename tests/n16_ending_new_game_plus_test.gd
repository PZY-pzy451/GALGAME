extends Control

const TEST_SAVE_PATH := "user://n16_ending_new_game_plus.json"
const C16_SCENE := preload(
	"res://features/story/scenes/voiced/c16.tscn"
)
const E00_SCENE := preload(
	"res://features/story/scenes/voiced/e00.tscn"
)

var failures: Array[String] = []


func _ready() -> void:
	_cleanup_storage()
	_check_loader_and_rejected_documents()
	_check_state_machine_and_schema()
	await _check_ending_flow_and_new_game_plus()
	await _finish()


func _check_loader_and_rejected_documents() -> void:
	var loader := EndingFlowLoader.new()
	var payload := loader.load_flow()
	_expect(
		bool(payload.get("ok", false)),
		"N16 结局配置加载失败：%s"
		% [payload.get("errors", [])]
	)
	var flow := payload.get("flow") as EndingFlowData
	_expect(flow != null, "N16 结局配置没有生成类型模型")
	if flow == null:
		return
	_expect(
		flow.c16_chapter_id == &"C16"
		and flow.epilogue_chapter_id == &"E00"
		and flow.required_failure_record_ids
		== FailureRecordState.RECORD_IDS,
		"结局没有严格映射 C16、E00 与五件失败记录"
	)
	_expect(
		flow.codex_item_id == &"ITM-BOOK"
		and flow.blank_label_item_id == &"ITM-LABEL"
		and flow.next_visit_item_id == &"ITM-CANDY-NEXT"
		and flow.close_book_label == "暂时合上书",
		"众声录、空白标签、下次糖或最终按钮映射错误"
	)
	_expect(
		flow.replay_chapter_ids
		== EndingFlowLoader.EXPECTED_CHAPTER_IDS
		and flow.reset_state_keys
		== EndingFlowLoader.EXPECTED_RESET_KEYS
		and flow.preserve_state_keys
		== EndingFlowLoader.EXPECTED_PRESERVE_KEYS,
		"章节回看或二周目状态策略不完整"
	)

	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(
			EndingFlowLoader.DATA_PATH
		)
	)
	_expect(
		parse_error == OK and parser.data is Dictionary,
		"无法读取 N16 异常数据测试基线"
	)
	if parse_error != OK or not parser.data is Dictionary:
		return
	var source := parser.data as Dictionary
	var wrong_final := source.duplicate(true)
	wrong_final["close_book_label"] = "结束"
	_expect(
		_errors_contain(
			loader.validate_document(wrong_final),
			"暂时合上书"
		),
		"错误的尾声最终按钮没有被拒绝"
	)
	var countdown := source.duplicate(true)
	countdown["countdown_seconds"] = 5
	_expect(
		_errors_contain(
			loader.validate_document(countdown),
			"未知字段"
		),
		"尾声倒计时字段没有被拒绝"
	)
	var reset_learning := source.duplicate(true)
	reset_learning["reset_state_keys"] = [
		"story_progress",
		"choice_flags",
		"learning_progress",
		"safe_checkpoint",
		"display_summary",
	]
	_expect(
		_errors_contain(
			loader.validate_document(reset_learning),
			"只能重置剧情"
		),
		"重置学习掌握的二周目策略没有被拒绝"
	)
	var unknown_item := source.duplicate(true)
	unknown_item["blank_label_item_id"] = "ITM-UNKNOWN"
	_expect(
		_errors_contain(
			loader.validate_document(unknown_item),
			"不存在"
		),
		"未知空白标签物品没有被拒绝"
	)


func _check_state_machine_and_schema() -> void:
	var empty := EndingState.empty_state()
	_expect(
		EndingState.run_number(empty) == 1
		and not EndingState.c16_complete(empty)
		and not EndingState.epilogue_complete(empty),
		"结局初始状态错误"
	)
	var early_epilogue := EndingState.merge(
		empty,
		{
			"epilogue_completed": true,
			"chapter_replay_unlocked": true,
			"free_review_unlocked": true,
			"new_game_plus_unlocked": true,
		}
	)
	_expect(
		early_epilogue.is_empty(),
		"E00 在 C16 完成前提前解锁"
	)
	var c16_complete := EndingState.merge(
		empty,
		{
			"c16_completed": true,
			"codex_renamed": true,
			"blank_label_unlocked": true,
		}
	)
	_expect(
		EndingState.c16_complete(c16_complete),
		"C16 没有形成众声录与空白标签完整状态"
	)
	_expect(
		EndingState.merge(
			c16_complete,
			{"c16_completed": false}
		).is_empty(),
		"C16 永久完成状态可以被撤销"
	)
	_expect(
		EndingState.merge(
			c16_complete,
			{"blank_label_text": "提前命名"}
		).is_empty(),
		"一周目提前写入了二周目自定义标签"
	)
	var epilogue_complete := EndingState.merge(
		c16_complete,
		{
			"waited_at_final_light": true,
			"epilogue_completed": true,
			"chapter_replay_unlocked": true,
			"free_review_unlocked": true,
			"new_game_plus_unlocked": true,
		}
	)
	_expect(
		EndingState.epilogue_complete(epilogue_complete),
		"尾声没有形成三个完整解锁"
	)
	var second_run := EndingState.merge(
		epilogue_complete,
		{"run_number": 2}
	)
	var labeled := EndingState.merge(
		second_run,
		{"blank_label_text": "我的停顿"}
	)
	_expect(
		EndingState.run_number(labeled) == 2
		and labeled.get("blank_label_text", "") == "我的停顿",
		"二周目空白标签没有通过状态校验"
	)
	_expect(
		EndingState.merge(
			second_run,
			{"run_number": 3}
		).is_empty(),
		"结局状态越界创建了第三周目"
	)

	var schema_v3 := ChapterSaveState.new_game_snapshot()
	schema_v3["_schema_version"] = 3
	schema_v3.erase("ending_state")
	schema_v3["learning_progress"] = {
		"learned_count": 27,
		"units": {
			"C16_LEARN": {
				"completed_steps": 6,
				"total_steps": 6,
			},
		},
	}
	var migrated := ChapterSaveState.normalize_snapshot(schema_v3)
	_expect(
		int(migrated.get("_schema_version", 0)) == 4
		and EndingState.run_number(
			migrated.get("ending_state", {})
		) == 1
		and int(
			migrated.get(
				"learning_progress",
				{}
			).get("learned_count", 0)
		) == 27,
		"schema v3 没有迁移为空结局状态的 schema v4"
	)
	var invalid_v4 := migrated.duplicate(true)
	invalid_v4.erase("ending_state")
	_expect(
		ChapterSaveState.normalize_snapshot(
			invalid_v4
		).is_empty(),
		"schema v4 缺少 ending_state 仍被接受"
	)


func _check_ending_flow_and_new_game_plus() -> void:
	_expect(
		SaveService.configure_storage_path(TEST_SAVE_PATH),
		"N16 无法配置隔离存档"
	)
	SaveService.load_save()
	_expect(await SaveService.new_game(), "N16 新存档创建失败")
	var early_controller := ChapterFrameworkController.new(
		{"chapter_id": &"C16"},
		&"C16"
	)
	_expect(
		not await early_controller.request_complete_c16_ending(),
		"未读取五件失败记录便完成了 C16"
	)
	_expect(
		await SaveService.update_chapter_state(
			{
				"learning_progress": {
					"learned_count": 42,
					"units": {
						"C16_LEARN": {
							"completed_steps": 6,
							"total_steps": 6,
						},
					},
				},
				"relationship_events": [
					{
						"event_id": "N16_KEEP_RELATIONSHIP",
						"character_id": "CHR-AME",
						"event_type": "support",
						"permanent_delta": 3,
						"source_chapter_id": "C16",
						"description": "二周目继续保留彼此的关系。",
					},
				],
				"failure_record_state": {
					"saved_record_ids": (
						FailureRecordState.RECORD_IDS.duplicate()
					),
					"c16_read_record_ids": (
						FailureRecordState.RECORD_IDS.duplicate()
					),
				},
			}
		),
		"无法准备 N16 永久状态基线"
	)
	var learning_before := SaveService.learning_progress()
	var relationship_before := SaveService.relationship_state()
	var failure_before := SaveService.failure_record_state()

	var c16 := C16_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(c16)
	await _settle()
	_expect(
		c16.controller.current_view_model.state == &"NORMAL"
		and c16.view.ending_panel.visible
		and not c16.view.ending_complete_c16_button.disabled
		and c16.view.next_button.disabled
		and c16.view.ending_status_label.text.contains("白书"),
		"C16 没有渲染读取失败记录后的结局入口"
	)
	var lock_history: Array[bool] = []
	c16.controller.view_model_changed.connect(
		func(view_model: ChapterFrameworkViewModel) -> void:
			lock_history.append(view_model.input_locked)
	)
	_prepare_backup_conflict()
	c16.view.ending_complete_c16_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return (
					c16.controller.current_view_model.chapter.get(
						"ending_status",
						&""
					) == &"ERROR"
				),
			"C16 结局保存故障"
		),
		"C16 结局保存故障没有进入 ERROR"
	)
	_expect(
		c16.view.ending_retry_button.visible
		and SaveService.has_pending_retry(),
		"C16 结局错误没有提供待重试状态"
	)
	_remove_backup_conflict()
	c16.view.ending_retry_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return EndingState.c16_complete(
					SaveService.ending_state()
				),
			"C16 结局保存重试"
		),
		"C16 结局保存重试超时"
	)
	await _settle()
	_expect(
		true in lock_history
		and not c16.view.next_button.disabled
		and c16.view.ending_status_label.text.contains("众声录")
		and bool(
			SaveService.ending_state().get(
				"blank_label_unlocked",
				false
			)
		),
		"C16 保存没有锁输入、改名众声录或交还空白标签"
	)
	_expect(
		SaveService.learning_progress() == learning_before
		and SaveService.relationship_state()
		== relationship_before
		and SaveService.failure_record_state() == failure_before,
		"C16 结局保存覆盖了永久状态"
	)
	var c16_routes: Array[Dictionary] = []
	c16.navigate_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			c16_routes.append(
				{"route": route, "payload": payload.duplicate(true)}
			)
	)
	c16.view.next_button.pressed.emit()
	await get_tree().process_frame
	_expect(
		c16_routes.size() == 1
		and c16_routes[0].get("route", &"")
		== &"seion_chapter"
		and (
			c16_routes[0].get("payload", {}) as Dictionary
		).get("chapter_id", &"") == &"E00",
		"C16 完成后没有开放唯一 E00 导航"
	)
	c16.queue_free()
	await get_tree().process_frame

	var e00 := E00_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(e00)
	await _settle()
	_expect(
		e00.view.ending_panel.visible
		and e00.view.ending_close_book_button.text
		== "暂时合上书"
		and not e00.view.ending_wait_button.disabled
		and not e00.view.ending_close_book_button.disabled
		and e00.find_child(
			"EndingCountdown",
			true,
			false
		) == null,
		"E00 没有真实渲染无倒计时等待与最终合书按钮"
	)
	e00.view.ending_wait_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return bool(
					SaveService.ending_state().get(
						"waited_at_final_light",
						false
					)
				),
			"E00 最终微光等待"
		),
		"E00 等待状态没有持久化"
	)
	await _settle()
	var close_routes: Array[Dictionary] = []
	e00.navigate_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			close_routes.append(
				{"route": route, "payload": payload.duplicate(true)}
			)
	)
	e00.view.ending_close_book_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return (
					EndingState.epilogue_complete(
						SaveService.ending_state()
					)
					and not close_routes.is_empty()
				),
			"E00 暂时合上书"
		),
		"E00 暂时合上书没有完成尾声"
	)
	_expect(
		close_routes.size() == 1
		and close_routes[0].get("route", &"")
		== &"main_menu",
		"暂时合上书没有发出唯一主菜单导航"
	)
	e00.queue_free()
	await get_tree().process_frame

	var unlocked := E00_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(unlocked)
	await _settle()
	_expect(
		unlocked.view.ending_replay_button.visible
		and not unlocked.view.ending_replay_button.disabled
		and unlocked.view.ending_review_button.visible
		and not unlocked.view.ending_review_button.disabled
		and unlocked.view.ending_new_game_plus_button.visible
		and not unlocked.view.ending_new_game_plus_button.disabled
		and not _has_button_text(unlocked, "结束"),
		"尾声完成后没有真实开放三个入口或出现了“结束”按钮"
	)
	unlocked.queue_free()
	await get_tree().process_frame

	var replay_controller := ChapterFrameworkController.new(
		{"chapter_id": &"E00"},
		&"E00"
	)
	var replay_routes: Array[Dictionary] = []
	replay_controller.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			replay_routes.append(
				{"route": route, "payload": payload.duplicate(true)}
			)
	)
	replay_controller.request_chapter_replay()
	_expect(
		replay_routes.size() == 1
		and replay_routes[0].get("route", &"") == &"chapter"
		and bool(
			(
				replay_routes[0].get("payload", {}) as Dictionary
			).get("replay_mode", false)
		),
		"章节回看没有发出 replay_mode 导航"
	)
	var review_controller := ChapterFrameworkController.new(
		{"chapter_id": &"E00"},
		&"E00"
	)
	var review_routes: Array[Dictionary] = []
	review_controller.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			review_routes.append(
				{"route": route, "payload": payload.duplicate(true)}
			)
	)
	review_controller.request_free_review()
	_expect(
		review_routes.size() == 1
		and review_routes[0].get("route", &"")
		== &"vocabulary"
		and bool(
			(
				review_routes[0].get("payload", {}) as Dictionary
			).get("free_review", false)
		),
		"自由复习没有发出真实单词书入口"
	)

	learning_before = SaveService.learning_progress()
	relationship_before = SaveService.relationship_state()
	failure_before = SaveService.failure_record_state()
	var plus := E00_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(plus)
	await _settle()
	var plus_routes: Array[Dictionary] = []
	plus.navigate_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			plus_routes.append(
				{"route": route, "payload": payload.duplicate(true)}
			)
	)
	plus.view.ending_new_game_plus_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return (
					EndingState.run_number(
						SaveService.ending_state()
					) == 2
					and not plus_routes.is_empty()
				),
			"二周目保存与导航"
		),
		"二周目没有完成保存与导航"
	)
	_expect(
		plus_routes.size() == 1
		and plus_routes[0].get("route", &"") == &"home"
		and (
			plus_routes[0].get("payload", {}) as Dictionary
		).get("run_number", 0) == 2,
		"二周目没有发出唯一首页导航"
	)
	_expect(
		SaveService.story_progress().get("chapter_id", "")
		== "P00"
		and SaveService.story_progress().get("node_id", "")
		== "P00_MIRROR_BREATHING"
		and SaveService.choice_flags().is_empty()
		and SaveService.safe_checkpoint().get("route", "")
		== "home",
		"二周目没有重置到 P00 安全起点"
	)
	_expect(
		SaveService.learning_progress() == learning_before
		and SaveService.relationship_state()
		== relationship_before
		and SaveService.failure_record_state() == failure_before
		and EndingState.epilogue_complete(
			SaveService.ending_state()
		),
		"二周目重置了学习掌握、永久关系、失败记录或结局解锁"
	)
	plus.queue_free()
	await get_tree().process_frame

	var label_screen := C16_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(label_screen)
	await _settle()
	_expect(
		label_screen.view.ending_blank_label_row.visible
		and label_screen.view.ending_blank_label_input.editable,
		"二周目 C16 没有开放空白标签自定义"
	)
	var learning_before_label := SaveService.learning_progress()
	label_screen.view.ending_blank_label_input.text = "我的停顿"
	label_screen.view.ending_blank_label_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return (
					SaveService.ending_state().get(
						"blank_label_text",
						""
					) == "我的停顿"
				),
			"二周目空白标签保存"
		),
		"二周目空白标签没有保存"
	)
	_expect(
		SaveService.learning_progress() == learning_before_label,
		"空白标签修改了学习答案或掌握状态"
	)
	label_screen.queue_free()
	await get_tree().process_frame

	var catalog := ChapterSelectController.new(
		SaveService.summary(),
		18,
		true,
		SaveService.ending_state()
	)
	_expect(
		catalog.current_view_model.replay_mode
		and catalog.current_view_model.chapters.size() == 19
		and catalog.current_view_model.selected_chapter.get(
			"id",
			&""
		) == &"E00"
		and catalog.current_view_model.selected_chapter.get(
			"status",
			&""
		) == &"replay",
		"章节回看没有复用 19 章真实目录"
	)
	var catalog_routes: Array[Dictionary] = []
	catalog.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			catalog_routes.append(
				{"route": route, "payload": payload.duplicate(true)}
			)
	)
	catalog.request_enter_selected()
	_expect(
		catalog_routes.size() == 1
		and bool(
			(
				catalog_routes[0].get("payload", {}) as Dictionary
			).get("chapter_replay", false)
		),
		"章节回看目录没有把回看语义传给章节"
	)
	SaveService.data = {}
	_expect(SaveService.load_save(), "N16 存档无法重新加载")
	_expect(
		EndingState.run_number(SaveService.ending_state()) == 2
		and SaveService.ending_state().get(
			"blank_label_text",
			""
		) == "我的停顿"
		and SaveService.learning_progress() == learning_before_label,
		"重新加载后周目、空白标签或学习掌握丢失"
	)


func _prepare_backup_conflict() -> void:
	var backup_path := SaveService.backup_path()
	var backup_global := ProjectSettings.globalize_path(
		backup_path
	)
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(backup_global)
	elif DirAccess.dir_exists_absolute(backup_global):
		DirAccess.remove_absolute(backup_global)
	var error := DirAccess.make_dir_recursive_absolute(
		backup_global
	)
	_expect(error == OK, "无法构造 N16 备份冲突")


func _remove_backup_conflict() -> void:
	var backup_global := ProjectSettings.globalize_path(
		SaveService.backup_path()
	)
	if DirAccess.dir_exists_absolute(backup_global):
		var error := DirAccess.remove_absolute(backup_global)
		_expect(error == OK, "无法清除 N16 备份冲突")


func _has_button_text(root: Node, text_value: String) -> bool:
	for child: Node in root.find_children(
		"*",
		"Button",
		true,
		false
	):
		if child is Button and (child as Button).text == text_value:
			return true
	return false


func _errors_contain(
	errors: Array[String],
	fragment: String
) -> bool:
	for error: String in errors:
		if error.contains(fragment):
			return true
	return false


func _settle() -> void:
	for _frame: int in range(5):
		await get_tree().process_frame


func _wait_for(
	predicate: Callable,
	label: String,
	timeout_ms: int = 5000
) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	failures.append("等待超时：%s" % label)
	return false


func _cleanup_storage() -> void:
	for suffix: String in ["", ".bak", ".tmp", ".corrupt"]:
		var path := TEST_SAVE_PATH + suffix
		var global_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(global_path)
		elif DirAccess.dir_exists_absolute(global_path):
			DirAccess.remove_absolute(global_path)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	_cleanup_storage()
	SaveService.reset_storage_path()
	SaveService.load_save()
	if failures.is_empty():
		print(
			"N16_ENDING_NEW_GAME_PLUS_OK: "
			+ "codex, blank label, replay, mastery preserved"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
