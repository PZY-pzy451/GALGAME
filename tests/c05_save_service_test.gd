extends Control

const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")
const ATOMIC_SAVE_PATH := "user://c05_atomic_save.json"
const FAILURE_SAVE_PATH := "user://c05_failure/save.json"

var failures: Array[String] = []
var status_history: Array[StringName] = []
var app: Control
var observed_local_lock: bool = false
var observed_global_lock: bool = false


func _ready() -> void:
	_cleanup_all_test_artifacts()
	SaveService.save_status_changed.connect(_on_save_status_changed)

	await _check_atomic_write_and_retry()
	_check_backup_fallback()
	await _check_creation_input_lock_and_recovery()
	_check_status_history()
	await _finish()


func _check_atomic_write_and_retry() -> void:
	_expect(
		not SaveService.configure_storage_path(
			"user://../outside.json"
		),
		"SaveService 接受了越出 user:// 的路径"
	)
	_expect(
		SaveService.configure_storage_path(ATOMIC_SAVE_PATH),
		"SaveService 拒绝安全的 user:// 测试路径"
	)
	SaveService.load_save()
	_expect(not SaveService.has_save(), "空测试路径错误地加载了存档")

	var created: bool = await SaveService.new_game()
	_expect(created, "创建初始存档失败")
	_expect(
		FileAccess.file_exists(ATOMIC_SAVE_PATH),
		"创建成功后主存档不存在"
	)
	_expect(
		not FileAccess.file_exists(SaveService.temporary_path()),
		"创建成功后残留临时文件"
	)
	var initial_text := _read_text(ATOMIC_SAVE_PATH)
	var initial_data := _read_json(ATOMIC_SAVE_PATH)
	_expect(
		str(
			initial_data.get(
				"safe_checkpoint",
				{}
			).get("route", "")
		) == "home",
		"新存档缺少安全节点"
	)

	var backup_global := _globalize(SaveService.backup_path())
	var backup_dir_error := DirAccess.make_dir_recursive_absolute(
		backup_global
	)
	_expect(backup_dir_error == OK, "无法创建备份冲突目录")

	var failed_update: bool = await SaveService.update_progress(
		"第一章 · 风铃镇",
		34,
		18,
		&"narrative"
	)
	_expect(not failed_update, "备份轮换失败时错误地报告保存成功")
	_expect(
		SaveService.current_status == SaveService.STATUS_ERROR,
		"写入故障没有进入 ERROR 状态"
	)
	_expect(
		SaveService.has_pending_retry(),
		"写入故障后没有保留待重试快照"
	)
	_expect(
		_read_text(ATOMIC_SAVE_PATH) == initial_text,
		"原子写失败后主存档被修改"
	)
	_expect(
		not FileAccess.file_exists(SaveService.temporary_path()),
		"原子写失败后残留临时文件"
	)

	var remove_conflict_error := DirAccess.remove_absolute(backup_global)
	_expect(remove_conflict_error == OK, "无法移除备份冲突目录")
	var retried: bool = await SaveService.retry_last_operation()
	_expect(retried, "清除故障后重试保存失败")
	_expect(
		SaveService.current_status == SaveService.STATUS_SUCCESS,
		"重试成功后状态不是 SUCCESS"
	)
	_expect(
		not SaveService.has_pending_retry(),
		"重试成功后仍保留待重试快照"
	)
	_expect(
		FileAccess.file_exists(SaveService.backup_path()),
		"更新成功后没有生成 .bak"
	)
	var backup_data := _read_json(SaveService.backup_path())
	var current_data := _read_json(ATOMIC_SAVE_PATH)
	var backup_summary: Dictionary = backup_data.get(
		"display_summary",
		{}
	)
	var current_summary: Dictionary = current_data.get(
		"display_summary",
		{}
	)
	var current_checkpoint: Dictionary = current_data.get(
		"safe_checkpoint",
		{}
	)
	_expect(
		str(backup_summary.get("chapter", ""))
		== "序章 · 失落的声音",
		".bak 不是更新前的有效存档"
	)
	_expect(
		str(current_summary.get("chapter", ""))
		== "第一章 · 风铃镇"
		and int(current_summary.get("progress", 0)) == 34
		and str(current_checkpoint.get("route", ""))
		== "narrative",
		"重试后主存档内容不正确"
	)


func _check_backup_fallback() -> void:
	var file := FileAccess.open(ATOMIC_SAVE_PATH, FileAccess.WRITE)
	_expect(file != null, "无法构造损坏主存档")
	if file == null:
		return
	file.store_string("{broken-json")
	file.close()
	SaveService.data = {}

	var loaded := SaveService.load_save()
	_expect(loaded, "主存档损坏后没有从 .bak 回退")
	_expect(
		SaveService.current_status == SaveService.STATUS_RECOVERED,
		".bak 回退后状态不是 RECOVERED"
	)
	_expect(
		SaveService.last_load_source == &"backup",
		".bak 回退后来源标记错误"
	)
	_expect(
		SaveService.has_save()
		and str(SaveService.summary().get("chapter", ""))
		== "序章 · 失落的声音",
		".bak 回退没有恢复旧存档数据"
	)
	_expect(
		bool(_read_snapshot_ok(ATOMIC_SAVE_PATH)),
		".bak 回退后没有修复主存档"
	)
	_expect(
		FileAccess.file_exists(SaveService.backup_path()),
		"恢复主存档时错误地删除了 .bak"
	)


func _check_creation_input_lock_and_recovery() -> void:
	_cleanup_storage_path(FAILURE_SAVE_PATH)
	var failure_dir := FAILURE_SAVE_PATH.get_base_dir()
	_remove_empty_directory(failure_dir)
	_expect(
		SaveService.configure_storage_path(FAILURE_SAVE_PATH),
		"无法切换到创建失败测试路径"
	)

	app = APP_SCENE.instantiate()
	add_child(app)
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"main_menu"
				and not app.transition_running
			),
		"启动进入主菜单",
		4000
	):
		return

	observed_local_lock = false
	observed_global_lock = false
	await _click_named(app.current_screen, "NewGameButton")
	if not await _wait_for(
		func() -> bool:
			return (
				SaveService.current_status == SaveService.STATUS_ERROR
				and app.overlay.is_modal_open()
			),
		"创建失败进入可重试错误态"
	):
		return
	await get_tree().process_frame
	await get_tree().process_frame

	_expect(observed_local_lock, "创建存档期间没有显示主菜单局部输入锁")
	_expect(observed_global_lock, "创建存档期间没有启用全局输入锁")
	_expect(
		app.current_route == &"main_menu",
		"存档创建失败后错误地切换了场景"
	)
	_expect(
		not app.current_screen.controller.is_locked(),
		"存档创建失败后没有解除主菜单局部锁"
	)
	_expect(
		SaveService.has_pending_retry(),
		"创建失败后没有保留可重试快照"
	)
	_expect(
		not FileAccess.file_exists(FAILURE_SAVE_PATH),
		"创建失败后出现了不完整主存档"
	)
	_expect(
		app.overlay.modal_title.text == "回声尚未保存",
		"创建失败没有显示明确错误标题"
	)

	var make_dir_error := DirAccess.make_dir_recursive_absolute(
		_globalize(failure_dir)
	)
	_expect(make_dir_error == OK, "无法创建重试所需存档目录")
	observed_local_lock = false
	observed_global_lock = false
	await _click_named(app.overlay, "RetryButton")
	if not await _wait_for(
		func() -> bool:
			return (
				app.current_route == &"home"
				and not app.transition_running
			),
		"重试保存成功后进入首页",
		5000
	):
		failures.append(
			(
				"重试诊断：route=%s status=%s service_pending=%s "
				+ "navigation_pending=%s modal=%s history=%s"
			)
			% [
				app.current_route,
				SaveService.current_status,
				SaveService.has_pending_retry(),
				not app.pending_save_navigation.is_empty(),
				app.overlay.is_modal_open(),
				status_history,
			]
		)
		return

	_expect(observed_local_lock, "重试保存期间没有恢复局部输入锁")
	_expect(observed_global_lock, "重试保存期间没有恢复全局输入锁")
	_expect(
		SaveService.current_status == SaveService.STATUS_SUCCESS,
		"重试导航成功后保存状态不是 SUCCESS"
	)
	_expect(SaveService.has_save(), "重试成功后运行时没有有效存档")
	_expect(
		FileAccess.file_exists(FAILURE_SAVE_PATH),
		"重试成功后主存档不存在"
	)
	_expect(
		not SaveService.has_pending_retry(),
		"重试成功后待重试状态没有清空"
	)


func _check_status_history() -> void:
	for expected_status: StringName in [
		SaveService.STATUS_LOADING,
		SaveService.STATUS_SAVING,
		SaveService.STATUS_ERROR,
		SaveService.STATUS_SUCCESS,
		SaveService.STATUS_RECOVERED,
	]:
		_expect(
			expected_status in status_history,
			"保存状态流缺少 %s" % expected_status
		)


func _on_save_status_changed(status: StringName) -> void:
	status_history.append(status)
	if (
		status == SaveService.STATUS_SAVING
		and app != null
		and app.current_route == &"main_menu"
	):
		observed_local_lock = (
			app.current_screen.view.input_lock.visible
		)
		observed_global_lock = app.overlay.is_global_locked()


func _click_named(scope: Node, node_name: String) -> void:
	var control := scope.find_child(node_name, true, false) as Control
	if control == null:
		failures.append("找不到可点击控件：%s" % node_name)
		return
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != control and (
		hovered == null or not control.is_ancestor_of(hovered)
	):
		failures.append(
			"鼠标未命中 %s；实际悬停：%s"
			% [
				node_name,
				hovered.name if hovered != null else "<none>",
			]
		)
		return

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


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


func _read_json(path: String) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(_read_text(path)) != OK:
		return {}
	var parsed: Variant = parser.data
	return parsed if parsed is Dictionary else {}


func _read_snapshot_ok(path: String) -> bool:
	return not _read_json(path).is_empty()


func _cleanup_all_test_artifacts() -> void:
	_cleanup_storage_path(ATOMIC_SAVE_PATH)
	_cleanup_storage_path(FAILURE_SAVE_PATH)
	_remove_empty_directory(FAILURE_SAVE_PATH.get_base_dir())


func _cleanup_storage_path(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp", ".corrupt"]:
		var target := path + suffix
		var global_target := _globalize(target)
		if FileAccess.file_exists(target):
			DirAccess.remove_absolute(global_target)
		elif DirAccess.dir_exists_absolute(global_target):
			DirAccess.remove_absolute(global_target)


func _remove_empty_directory(path: String) -> void:
	var global_path := _globalize(path)
	if DirAccess.dir_exists_absolute(global_path):
		DirAccess.remove_absolute(global_path)


func _globalize(path: String) -> String:
	return ProjectSettings.globalize_path(path)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if app != null:
		app.queue_free()
		await get_tree().process_frame
	_cleanup_all_test_artifacts()
	SaveService.reset_storage_path()
	SaveService.load_save()

	if failures.is_empty():
		print("C05_SAVE_SERVICE_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
