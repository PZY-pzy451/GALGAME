extends Control

const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")
const STATE_SAVE_PATH := "user://n04_chapter_state.json"
const LEGACY_SAVE_PATH := "user://n04_legacy_state.json"

var failures: Array[String] = []
var app: Control


func _ready() -> void:
	_cleanup_all()
	await _check_schema_v4_state_separation()
	await _check_safe_resume_navigation()
	await _check_schema_v1_migration()
	await _finish()


func _check_schema_v4_state_separation() -> void:
	_expect(
		SaveService.configure_storage_path(STATE_SAVE_PATH),
		"N04 无法配置隔离存档路径"
	)
	SaveService.load_save()
	_expect(await SaveService.new_game(), "N04 新旅途存档失败")
	var initial := SaveService.data.duplicate(true)
	_expect(
		int(initial.get("_schema_version", 0)) == 4,
		"新旅途没有写入 schema v4"
	)
	for required_key: String in [
		"story_progress",
		"choice_flags",
		"learning_progress",
		"failure_record_state",
		"ending_state",
		"safe_checkpoint",
		"display_summary",
	]:
		_expect(
			initial.has(required_key),
			"schema v4 缺少独立区块：%s" % required_key
		)
	for removed_key: String in [
		"chapter",
		"progress",
		"learned",
		"safe_node",
		"narrative_index",
	]:
		_expect(
			not initial.has(removed_key),
			"schema v4 仍保存旧扁平字段：%s" % removed_key
		)

	var p00_update := {
		"story_progress": {
			"chapter_id": "P00",
			"node_id": "P00_ENTER_WORD_WORLD",
		},
		"choice_flags": {
			"reading_mode": "phone",
			"prologue_completed": true,
		},
		"learning_progress": {
			"learned_count": 3,
			"units": {
				"P00_LEARN": {
					"completed_steps": 1,
					"total_steps": 1,
				},
			},
		},
		"safe_checkpoint": {
			"route": "c01_story",
			"chapter_id": "C01",
			"story_node_id": "C01_FOREST_LANDING",
			"after_battle": false,
			"narrative_index": 0,
		},
		"display_summary": {
			"chapter": "第一章 · 第一声",
			"progress": 0,
			"updated_at": "刚刚",
		},
	}
	_expect(
		await SaveService.update_chapter_state(p00_update),
		"P00 四区块状态保存失败"
	)
	_expect(
		SaveService.story_progress().get("node_id", "")
		== "P00_ENTER_WORD_WORLD",
		"剧情位置没有独立保存 P00 最终节点"
	)
	_expect(
		SaveService.choice_flags().get("reading_mode", "")
		== "phone",
		"选择旗标没有独立保存"
	)
	_expect(
		SaveService.learning_progress().get(
			"units",
			{}
		).has("P00_LEARN"),
		"学习进度没有独立保存 P00 学习单元"
	)
	_expect(
		SaveService.safe_checkpoint().get(
			"story_node_id",
			""
		) == "C01_FOREST_LANDING",
		"安全检查点没有独立指向 C01 起点"
	)

	var story_before := SaveService.story_progress()
	var flags_before := SaveService.choice_flags()
	var checkpoint_before := SaveService.safe_checkpoint()
	_expect(
		await SaveService.update_chapter_state(
			{
				"learning_progress": {
					"learned_count": 4,
					"units": {
						"C01_LEARN": {
							"completed_steps": 2,
							"total_steps": 3,
						},
					},
				},
			}
		),
		"独立学习进度更新失败"
	)
	_expect(
		SaveService.story_progress() == story_before,
		"学习进度更新覆盖了剧情位置"
	)
	_expect(
		SaveService.choice_flags() == flags_before,
		"学习进度更新覆盖了选择旗标"
	)
	_expect(
		SaveService.safe_checkpoint() == checkpoint_before,
		"学习进度更新覆盖了安全检查点"
	)
	var units: Dictionary = SaveService.learning_progress().get(
		"units",
		{}
	)
	_expect(
		units.has("P00_LEARN")
		and units.has("C01_LEARN")
		and int(
			units.get("C01_LEARN", {}).get(
				"completed_steps",
				0
			)
		) == 2,
		"学习单元更新没有合并已有进度"
	)

	var disk_before := FileAccess.get_file_as_string(
		STATE_SAVE_PATH
	)
	var invalid_saved := await SaveService.update_chapter_state(
		{
			"safe_checkpoint": {
				"route": "battle",
				"chapter_id": "C01",
				"story_node_id": "C01_BATTLE_READY",
				"after_battle": false,
				"narrative_index": 0,
			},
		}
	)
	_expect(
		not invalid_saved,
		"非法战斗中间态被接受为安全检查点"
	)
	_expect(
		FileAccess.get_file_as_string(STATE_SAVE_PATH)
		== disk_before,
		"非法检查点修改了磁盘快照"
	)
	SaveService.load_save()


func _check_safe_resume_navigation() -> void:
	var target := SaveService.resume_target()
	_expect(
		StringName(target.get("route", &"")) == &"c01_story",
		"恢复目标没有使用独立安全路由"
	)
	var target_payload: Dictionary = target.get("payload", {})
	_expect(
		StringName(target_payload.get("chapter_id", &""))
		== &"C01"
		and StringName(
			target_payload.get("story_node_id", &"")
		) == &"C01_FOREST_LANDING"
		and target_payload.get(
			"story_flags",
			{}
		).get("prologue_completed", false),
		"恢复目标没有组合安全节点与独立选择旗标"
	)

	app = APP_SCENE.instantiate()
	add_child(app)
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"main_menu"
				and not app.transition_running
			),
		"N04 启动进入主菜单",
		5000
	):
		return
	await _click_named(app.current_screen, "ContinueGameButton")
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"c01_story"
				and not app.transition_running
				and app.current_screen.controller
				is ChapterOneController
			),
		"继续聆听恢复 C01 安全节点",
		5000
	):
		return
	_expect(
		app.current_screen.controller.current_node_id
		== &"C01_FOREST_LANDING",
		"继续聆听没有恢复准确剧情节点"
	)
	_expect(
		app.current_screen.controller.story_flags.get(
			"reading_mode",
			""
		) == "phone",
		"继续聆听没有恢复独立选择旗标"
	)
	app.queue_free()
	await get_tree().process_frame
	app = null


func _check_schema_v1_migration() -> void:
	_expect(
		SaveService.configure_storage_path(LEGACY_SAVE_PATH),
		"N04 无法切换旧存档迁移路径"
	)
	var legacy := {
		"_schema_version": 1,
		"chapter": "第一章 · 第一声",
		"progress": 34,
		"learned": 3,
		"updated_at": "旧存档",
		"narrative_index": 4,
		"safe_node": "narrative",
		"story_flags": {
			"signal_before_help": true,
		},
	}
	_write_json(LEGACY_SAVE_PATH, legacy)
	_expect(SaveService.load_save(), "schema v1 存档迁移读取失败")
	_expect(
		int(SaveService.data.get("_schema_version", 0)) == 4,
		"schema v1 没有迁移为运行时 schema v4"
	)
	_expect(
		SaveService.story_progress().get("node_id", "")
		== "C01_AFTER_BATTLE",
		"旧第一章进度没有迁移到战后剧情节点"
	)
	_expect(
		SaveService.choice_flags().get(
			"signal_before_help",
			false
		),
		"旧选择旗标在迁移时丢失"
	)
	var target := SaveService.resume_target()
	var payload: Dictionary = target.get("payload", {})
	_expect(
		StringName(target.get("route", &"")) == &"narrative"
		and bool(payload.get("after_battle", false))
		and StringName(payload.get("story_node_id", &""))
		== &"C01_AFTER_BATTLE",
		"旧存档没有迁移为可恢复的 C01 战后安全点"
	)
	_expect(
		await SaveService.write_save(),
		"迁移后的 schema v4 回写失败"
	)
	var rewritten := _read_json(LEGACY_SAVE_PATH)
	_expect(
		int(rewritten.get("_schema_version", 0)) == 4
		and rewritten.has("story_progress")
		and not rewritten.has("safe_node"),
		"迁移回写仍包含旧扁平 schema"
	)


func _click_named(scope: Node, node_name: String) -> void:
	var control := scope.find_child(
		node_name,
		true,
		false
	) as Control
	if control == null:
		failures.append("找不到可点击控件：%s" % node_name)
		return
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var pressed := InputEventMouseButton.new()
	pressed.button_index = MOUSE_BUTTON_LEFT
	pressed.pressed = true
	pressed.position = center
	pressed.global_position = center
	get_viewport().push_input(pressed, true)
	await get_tree().process_frame
	var released := InputEventMouseButton.new()
	released.button_index = MOUSE_BUTTON_LEFT
	released.pressed = false
	released.position = center
	released.global_position = center
	get_viewport().push_input(released, true)
	await get_tree().process_frame


func _wait_for(
	predicate: Callable,
	label: String,
	timeout_ms: int = 2500
) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await get_tree().process_frame
	failures.append("等待超时：%s" % label)
	return false


func _write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_expect(file != null, "无法写入迁移测试存档")
	if file == null:
		return
	file.store_string(JSON.stringify(value, "\t"))
	file.close()


func _read_json(path: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(
		FileAccess.get_file_as_string(path)
	) != OK:
		return {}
	return (
		parser.data as Dictionary
		if parser.data is Dictionary
		else {}
	)


func _cleanup_all() -> void:
	for path: String in [STATE_SAVE_PATH, LEGACY_SAVE_PATH]:
		for suffix: String in ["", ".bak", ".tmp", ".corrupt"]:
			var target := path + suffix
			if FileAccess.file_exists(target):
				DirAccess.remove_absolute(
					ProjectSettings.globalize_path(target)
				)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if app != null:
		app.queue_free()
		await get_tree().process_frame
	_cleanup_all()
	SaveService.reset_storage_path()
	SaveService.load_save()
	if failures.is_empty():
		print(
			"N04_CHAPTER_STATE_SAVE_OK: "
			+ "schema v4, separated state, safe resume, migration"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
