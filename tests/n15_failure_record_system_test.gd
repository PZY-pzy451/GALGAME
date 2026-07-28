extends Control

const TEST_SAVE_PATH := "user://n15_failure_records.json"
const C14_SCENE := preload(
	"res://features/story/scenes/voiced/c14.tscn"
)
const C16_SCENE := preload(
	"res://features/story/scenes/voiced/c16.tscn"
)

var failures: Array[String] = []


func _ready() -> void:
	_cleanup_storage()
	_check_loader_and_sources()
	_check_rejected_documents()
	_check_state_and_schema_migration()
	await _check_persistent_collection_and_retry()
	await _check_rendered_frameworks()
	await _finish()


func _check_loader_and_sources() -> void:
	var payload := FailureRecordLoader.new().load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N15 失败记录加载失败：%s"
		% [payload.get("errors", [])]
	)
	var records := _records(payload.get("records", []))
	_expect(records.size() == 5, "失败记录数量不是 5")
	var expected_names := PackedStringArray(
		["失败计划", "错误歌词", "零分笑话", "画反地图", "失败照片"]
	)
	var expected_sources: Array[StringName] = [
		&"C04",
		&"C10B",
		&"C14",
		&"C08",
		&"C14",
	]
	for index: int in range(records.size()):
		var record := records[index]
		_expect(
			record.record_id
			== FailureRecordState.RECORD_IDS[index]
			and record.display_name == expected_names[index]
			and record.source_chapter_id
			== expected_sources[index]
			and record.c16_order == index,
			"第 %d 条失败记录正史映射错误" % index
		)
		_expect(
			record.permanent
			and not record.sellable
			and not record.dismantlable
			and not record.extractable,
			"%s 未遵守永久不可交易规则" % record.record_id
		)
	_expect(
		records[4].c16_marker == "失败合照"
		and records[4].display_name == "失败照片",
		"失败照片没有保留 C14/C16 的失败合照来源名称"
	)


func _check_rejected_documents() -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(
			FailureRecordLoader.DATA_PATH
		)
	)
	_expect(
		parse_error == OK and parser.data is Array,
		"无法读取 N15 异常数据测试基线"
	)
	if parse_error != OK or not parser.data is Array:
		return
	var loader := FailureRecordLoader.new()
	var source := parser.data as Array
	var wrong_order := source.duplicate(true)
	var first: Variant = wrong_order[0]
	wrong_order[0] = wrong_order[1]
	wrong_order[1] = first
	_expect(
		_errors_contain(
			loader.validate_document(wrong_order),
			"顺序必须"
		),
		"失败记录乱序未被拒绝"
	)
	var tradable := source.duplicate(true)
	(tradable[0] as Dictionary)["sellable"] = true
	_expect(
		_errors_contain(
			loader.validate_document(tradable),
			"不可交易"
		),
		"可出售失败记录未被拒绝"
	)
	var invented_source := source.duplicate(true)
	(invented_source[2] as Dictionary)["source_marker"] = (
		"交付包中不存在的失败笑话"
	)
	_expect(
		_errors_contain(
			loader.validate_document(invented_source),
			"正史数据"
		),
		"不存在的正史来源标记未被拒绝"
	)
	var unknown_item := source.duplicate(true)
	(unknown_item[1] as Dictionary)["source_item_id"] = (
		"ITM-NOT-EXIST"
	)
	_expect(
		not loader.validate_document(unknown_item).is_empty(),
		"未知关联物品未被拒绝"
	)


func _check_state_and_schema_migration() -> void:
	var empty := FailureRecordState.empty_state()
	_expect(
		not empty.is_empty()
		and not FailureRecordState.has_all_saved(empty)
		and not FailureRecordState.c16_read_complete(empty),
		"空失败记录状态错误"
	)
	var first := FailureRecordState.merge(
		empty,
		{"saved_record_ids": [&"REC-FAILURE-PLAN"]}
	)
	_expect(
		FailureRecordState.has_saved(
			first,
			&"REC-FAILURE-PLAN"
		),
		"失败计划没有单调加入状态"
	)
	var all_saved := FailureRecordState.merge(
		first,
		{
			"saved_record_ids": (
				FailureRecordState.RECORD_IDS.duplicate()
			),
		}
	)
	_expect(
		FailureRecordState.has_all_saved(all_saved),
		"五件失败记录没有形成完整保存状态"
	)
	var read_too_early := FailureRecordState.merge(
		first,
		{
			"c16_read_record_ids": (
				FailureRecordState.RECORD_IDS.duplicate()
			),
		}
	)
	_expect(
		read_too_early.is_empty(),
		"C16 在五件记录未齐时提前读取"
	)
	var read_all := FailureRecordState.merge(
		all_saved,
		{
			"c16_read_record_ids": (
				FailureRecordState.RECORD_IDS.duplicate()
			),
		}
	)
	_expect(
		FailureRecordState.c16_read_complete(read_all),
		"C16 没有一次读取完整五件记录"
	)
	for invalid_update: Dictionary in [
		{"saved_record_ids": [&"REC-UNKNOWN"]},
		{"sold_record_ids": [&"REC-FAILURE-PLAN"]},
		{"deleted_record_ids": [&"REC-FAILURE-PLAN"]},
	]:
		_expect(
			FailureRecordState.merge(
				all_saved,
				invalid_update
			).is_empty(),
			"非法删除、出售或未知记录更新未被拒绝"
		)
	var schema_v2 := ChapterSaveState.new_game_snapshot()
	schema_v2["_schema_version"] = 2
	schema_v2.erase("failure_record_state")
	schema_v2["learning_progress"] = {
		"learned_count": 9,
		"units": {},
	}
	var migrated := ChapterSaveState.normalize_snapshot(schema_v2)
	_expect(
		int(migrated.get("_schema_version", 0)) == 4
		and not migrated.get(
			"failure_record_state",
			{}
		).is_empty()
		and not migrated.get(
			"ending_state",
			{}
		).is_empty()
		and int(
			migrated.get(
				"learning_progress",
				{}
			).get("learned_count", 0)
		) == 9,
		"schema v2 没有迁移为空记录的 schema v4 或学习进度丢失"
	)


func _check_persistent_collection_and_retry() -> void:
	_expect(
		SaveService.configure_storage_path(TEST_SAVE_PATH),
		"N15 无法配置隔离存档"
	)
	SaveService.load_save()
	_expect(await SaveService.new_game(), "N15 新存档创建失败")
	var story_before := SaveService.story_progress()
	var learning_before := SaveService.learning_progress()
	var source_records := {
		&"C04": [&"REC-FAILURE-PLAN"],
		&"C10B": [&"REC-WRONG-LYRICS"],
		&"C08": [&"REC-REVERSED-MAP"],
		&"C14": [&"REC-ZERO-JOKE"],
	}
	for chapter_id: StringName in source_records:
		var controller := ChapterFrameworkController.new(
			{"chapter_id": chapter_id},
			chapter_id
		)
		_expect(
			controller.current_view_model.state == &"NORMAL",
			"%s 失败记录来源章节没有进入 NORMAL"
			% chapter_id
		)
		for record_id: StringName in source_records[chapter_id]:
			var lock_history: Array[bool] = []
			controller.view_model_changed.connect(
				func(view_model: ChapterFrameworkViewModel) -> void:
					lock_history.append(view_model.input_locked)
			)
			_expect(
				await controller.request_save_failure_record(
					record_id
				),
				"%s 保存失败" % record_id
			)
			_expect(
				true in lock_history
				and FailureRecordState.has_saved(
					SaveService.failure_record_state(),
					record_id
				),
				"%s 保存期间未锁输入或没有落盘" % record_id
			)
	var c14 := ChapterFrameworkController.new(
		{"chapter_id": &"C14"},
		&"C14"
	)
	_expect(
		not await c14.request_save_failure_record(
			&"REC-REVERSED-MAP"
		),
		"C14 接受了其他章节的失败记录"
	)
	_prepare_backup_conflict()
	var failed_save := await c14.request_save_failure_record(
		&"REC-FAILED-PHOTO"
	)
	_expect(
		not failed_save
		and c14.current_view_model.chapter.get(
			"failure_record_status",
			&""
		) == &"ERROR"
		and SaveService.has_pending_retry(),
		"失败照片写入故障没有进入可重试错误态"
	)
	_remove_backup_conflict()
	_expect(
		await c14.retry_failure_record_save(),
		"失败照片重试保存失败"
	)
	_expect(
		FailureRecordState.has_all_saved(
			SaveService.failure_record_state()
		),
		"重试后五件失败记录没有全部持久化"
	)
	_expect(
		SaveService.story_progress() == story_before
		and SaveService.learning_progress() == learning_before,
		"失败记录保存覆盖了剧情或学习状态"
	)
	SaveService.data = {}
	_expect(SaveService.load_save(), "失败记录存档无法重新加载")
	_expect(
		FailureRecordState.has_all_saved(
			SaveService.failure_record_state()
		),
		"重新加载后五件失败记录丢失"
	)


func _check_rendered_frameworks() -> void:
	var c14 := C14_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(c14)
	await _settle()
	_expect(
		c14.controller.current_view_model.state == &"NORMAL"
		and c14.view.failure_record_panel.visible
		and c14.view.failure_record_buttons.size() == 2
		and c14.view.failure_record_status_label is Label
		and c14.view.failure_record_status_label.text.contains(
			"5 / 5"
		),
		"C14 没有用真实控件渲染两件来源记录"
	)
	for prohibited_name: String in [
		"SellFailureRecordButton",
		"DismantleFailureRecordButton",
		"ExtractFailureRecordButton",
		"DeleteFailureRecordButton",
	]:
		_expect(
			c14.find_child(
				prohibited_name,
				true,
				false
			) == null,
			"失败记录出现越界操作：%s" % prohibited_name
		)
	c14.queue_free()
	await get_tree().process_frame
	var c16 := C16_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(c16)
	await _settle()
	_expect(
		c16.controller.current_view_model.state == &"NORMAL"
		and c16.view.failure_record_panel.visible
		and c16.view.failure_record_buttons.size() == 5
		and not c16.view.failure_record_read_button.disabled,
		"C16 没有读取五件已保存记录的可用入口"
	)
	var rendered_names := PackedStringArray()
	for record_id: StringName in FailureRecordState.RECORD_IDS:
		var button := c16.view.failure_record_buttons.get(
			record_id
		) as V6Button
		if button != null:
			rendered_names.append(button.text)
	_expect(
		rendered_names.size() == 5
		and rendered_names[0].contains("失败计划")
		and rendered_names[1].contains("错误歌词")
		and rendered_names[2].contains("零分笑话")
		and rendered_names[3].contains("画反地图")
		and rendered_names[4].contains("失败照片"),
		"C16 五件失败记录没有按固定顺序真实渲染"
	)
	c16.view.failure_record_read_button.pressed.emit()
	_expect(
		await _wait_for(
			func() -> bool:
				return FailureRecordState.c16_read_complete(
					SaveService.failure_record_state()
				),
			"C16 读取五件失败记录"
		),
		"C16 读取五件失败记录超时"
	)
	await _settle()
	_expect(
		c16.view.failure_record_read_button.disabled
		and c16.view.failure_record_read_button.text.contains(
			"已读取"
		)
		and c16.view.failure_record_status_label.text.contains(
			"按原貌读取"
		),
		"C16 读取完成后没有发布唯一完成状态"
	)
	c16.queue_free()
	await get_tree().process_frame
	SaveService.data = {}
	_expect(SaveService.load_save(), "C16 读取状态无法重新加载")
	_expect(
		FailureRecordState.c16_read_complete(
			SaveService.failure_record_state()
		),
		"C16 读取完成状态没有持久化"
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
	_expect(error == OK, "无法构造 N15 备份冲突")


func _remove_backup_conflict() -> void:
	var backup_global := ProjectSettings.globalize_path(
		SaveService.backup_path()
	)
	if DirAccess.dir_exists_absolute(backup_global):
		var error := DirAccess.remove_absolute(backup_global)
		_expect(error == OK, "无法清除 N15 备份冲突")


func _records(value: Variant) -> Array[FailureRecordData]:
	var result: Array[FailureRecordData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is FailureRecordData:
				result.append(entry as FailureRecordData)
	return result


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
			"N15_FAILURE_RECORD_SYSTEM_OK: "
			+ "5 permanent records, C16 read, schema v4"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
