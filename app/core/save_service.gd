extends Node

signal save_state_changed(has_save: bool, summary: Dictionary)
signal save_status_changed(status: StringName)
signal save_recovered(source: StringName)

const SAVE_PATH := "user://shion_save.json"
const SCHEMA_VERSION: int = 1

const STATUS_IDLE: StringName = &"IDLE"
const STATUS_LOADING: StringName = &"LOADING"
const STATUS_SAVING: StringName = &"SAVING"
const STATUS_SUCCESS: StringName = &"SUCCESS"
const STATUS_ERROR: StringName = &"ERROR"
const STATUS_RECOVERED: StringName = &"RECOVERED"

var storage_path: String = SAVE_PATH
var data: Dictionary = {}
var current_status: StringName = STATUS_IDLE
var last_error_message: String = ""
var last_load_source: StringName = &"none"

var _operation_running: bool = false
var _pending_snapshot: Dictionary = {}
var _pending_operation: StringName = &""


func _ready() -> void:
	load_save()


func has_save() -> bool:
	return not data.is_empty()


func is_busy() -> bool:
	return _operation_running


func has_pending_retry() -> bool:
	return not _pending_snapshot.is_empty()


func backup_path() -> String:
	return storage_path + ".bak"


func temporary_path() -> String:
	return storage_path + ".tmp"


func corrupt_path() -> String:
	return storage_path + ".corrupt"


func configure_storage_path(path: String) -> bool:
	if _operation_running:
		return false
	var normalized := path.strip_edges().replace("\\", "/")
	var relative_path := normalized.trim_prefix("user://")
	if (
		not normalized.begins_with("user://")
		or normalized.get_extension().to_lower() != "json"
		or relative_path.is_empty()
		or relative_path.begins_with("../")
		or relative_path.contains("/../")
	):
		return false
	storage_path = normalized
	_reset_runtime_state()
	return true


func reset_storage_path() -> void:
	if _operation_running:
		return
	storage_path = SAVE_PATH
	_reset_runtime_state()


func summary() -> Dictionary:
	if data.is_empty():
		return {}
	return {
		"chapter": data.get("chapter", "序章 · 失落的声音"),
		"progress": data.get("progress", 0),
		"learned": data.get("learned", 0),
		"updated_at": data.get("updated_at", "刚刚"),
		"safe_node": data.get("safe_node", "home"),
	}


func new_game() -> bool:
	var snapshot := {
		"_schema_version": SCHEMA_VERSION,
		"chapter": "序章 · 失落的声音",
		"progress": 8,
		"learned": 3,
		"updated_at": "刚刚",
		"narrative_index": 0,
		"safe_node": "home",
	}
	return await _save_snapshot(snapshot, &"new_game")


func update_progress(
	chapter: String,
	progress: int,
	learned: int = 0,
	safe_node: StringName = &"home"
) -> bool:
	var snapshot := (
		data.duplicate(true)
		if not data.is_empty()
		else {
			"_schema_version": SCHEMA_VERSION,
			"narrative_index": 0,
		}
	)
	snapshot["chapter"] = chapter.strip_edges()
	snapshot["progress"] = clampi(progress, 0, 100)
	snapshot["learned"] = maxi(
		learned,
		int(snapshot.get("learned", 0))
	)
	snapshot["updated_at"] = "刚刚"
	snapshot["safe_node"] = str(safe_node)
	return await _save_snapshot(snapshot, &"update_progress")


func write_save() -> bool:
	if data.is_empty():
		_set_error("没有可写入的存档数据。")
		return false
	return await _save_snapshot(data, &"write_save")


func retry_last_operation() -> bool:
	if _pending_snapshot.is_empty() or _operation_running:
		return false
	return await _save_snapshot(
		_pending_snapshot.duplicate(true),
		_pending_operation
	)


func load_save() -> bool:
	if _operation_running:
		return false
	last_error_message = ""
	last_load_source = &"none"
	_set_status(STATUS_LOADING)

	var primary := _read_snapshot(storage_path)
	if bool(primary.get("ok", false)):
		data = primary.get("data", {}).duplicate(true)
		last_load_source = &"primary"
		_pending_snapshot.clear()
		_pending_operation = &""
		_set_status(STATUS_SUCCESS)
		save_state_changed.emit(true, summary())
		return true

	var backup := _read_snapshot(backup_path())
	if bool(backup.get("ok", false)):
		data = backup.get("data", {}).duplicate(true)
		last_load_source = &"backup"
		var restored := _restore_primary_from_backup(
			str(backup.get("raw", ""))
		)
		if not restored:
			last_error_message = (
				"已读取备份存档，但主存档恢复失败；备份仍然可用。"
			)
		_set_status(STATUS_RECOVERED)
		save_recovered.emit(&"backup")
		save_state_changed.emit(true, summary())
		return true

	data = {}
	var primary_exists := bool(primary.get("exists", false))
	var backup_exists := bool(backup.get("exists", false))
	if primary_exists or backup_exists:
		last_error_message = (
			"主存档和备份均无法读取，请重新创建存档。"
		)
		_set_status(STATUS_ERROR)
	else:
		_set_status(STATUS_IDLE)
	save_state_changed.emit(false, {})
	return false


func _save_snapshot(
	snapshot: Dictionary,
	operation: StringName
) -> bool:
	if _operation_running:
		return false

	var normalized := _normalize_snapshot(snapshot)
	if normalized.is_empty():
		_set_error("存档数据校验失败，未写入磁盘。")
		return false

	_pending_snapshot = normalized.duplicate(true)
	_pending_operation = operation
	_operation_running = true
	last_error_message = ""
	_set_status(STATUS_SAVING)

	# Give views one frame to display their local/global input lock.
	await get_tree().process_frame

	var result := _atomic_write_snapshot(normalized)
	_operation_running = false
	if not bool(result.get("ok", false)):
		_set_error(
			str(result.get("error", "无法完成存档写入，请重新尝试。"))
		)
		return false

	data = normalized.duplicate(true)
	_pending_snapshot.clear()
	_pending_operation = &""
	last_load_source = &"primary"
	_set_status(STATUS_SUCCESS)
	save_state_changed.emit(true, summary())
	return true


func _atomic_write_snapshot(snapshot: Dictionary) -> Dictionary:
	var serialized := JSON.stringify(snapshot, "\t")
	var write_error := _write_text(temporary_path(), serialized)
	if write_error != OK:
		_remove_file_if_present(temporary_path())
		return {
			"ok": false,
			"error": "无法创建临时存档文件，请检查可写空间后重试。",
		}

	var temporary_check := _read_snapshot(temporary_path())
	if not bool(temporary_check.get("ok", false)):
		_remove_file_if_present(temporary_path())
		return {
			"ok": false,
			"error": "临时存档校验失败，原存档未被修改。",
		}

	var primary_global := _globalize(storage_path)
	var backup_global := _globalize(backup_path())
	var temporary_global := _globalize(temporary_path())
	var moved_primary := false

	if FileAccess.file_exists(storage_path):
		var remove_backup_error := _remove_file_if_present(backup_path())
		if remove_backup_error != OK:
			_remove_file_if_present(temporary_path())
			return {
				"ok": false,
				"error": "旧备份无法轮换，原存档未被修改。",
			}
		var backup_error := DirAccess.rename_absolute(
			primary_global,
			backup_global
		)
		if backup_error != OK:
			_remove_file_if_present(temporary_path())
			return {
				"ok": false,
				"error": "主存档无法建立备份，原存档未被修改。",
			}
		moved_primary = true

	var replace_error := DirAccess.rename_absolute(
		temporary_global,
		primary_global
	)
	if replace_error != OK:
		if moved_primary:
			DirAccess.rename_absolute(backup_global, primary_global)
		_remove_file_if_present(temporary_path())
		return {
			"ok": false,
			"error": "临时存档无法替换主存档，已尝试恢复原文件。",
		}

	return {"ok": true, "error": ""}


func _restore_primary_from_backup(raw_backup: String) -> bool:
	if raw_backup.is_empty():
		return false
	if _write_text(temporary_path(), raw_backup) != OK:
		return false
	var temporary_check := _read_snapshot(temporary_path())
	if not bool(temporary_check.get("ok", false)):
		_remove_file_if_present(temporary_path())
		return false

	_remove_file_if_present(corrupt_path())
	var moved_corrupt := false
	if FileAccess.file_exists(storage_path):
		var move_error := DirAccess.rename_absolute(
			_globalize(storage_path),
			_globalize(corrupt_path())
		)
		if move_error != OK:
			_remove_file_if_present(temporary_path())
			return false
		moved_corrupt = true

	var restore_error := DirAccess.rename_absolute(
		_globalize(temporary_path()),
		_globalize(storage_path)
	)
	if restore_error != OK:
		if moved_corrupt:
			DirAccess.rename_absolute(
				_globalize(corrupt_path()),
				_globalize(storage_path)
			)
		_remove_file_if_present(temporary_path())
		return false

	_remove_file_if_present(corrupt_path())
	return true


func _read_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {
			"exists": false,
			"ok": false,
			"data": {},
			"raw": "",
			"error": "文件不存在",
		}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {
			"exists": true,
			"ok": false,
			"data": {},
			"raw": "",
			"error": "文件无法打开",
		}

	var raw := file.get_as_text()
	file.close()
	var parser := JSON.new()
	var parse_error := parser.parse(raw)
	var parsed: Variant = parser.data
	if parse_error != OK or not parsed is Dictionary:
		return {
			"exists": true,
			"ok": false,
			"data": {},
			"raw": raw,
			"error": "JSON 格式无效",
		}

	var normalized := _normalize_snapshot(parsed)
	if normalized.is_empty():
		return {
			"exists": true,
			"ok": false,
			"data": {},
			"raw": raw,
			"error": "存档字段校验失败",
		}
	return {
		"exists": true,
		"ok": true,
		"data": normalized,
		"raw": raw,
		"error": "",
	}


func _normalize_snapshot(snapshot: Dictionary) -> Dictionary:
	if snapshot.is_empty():
		return {}
	var chapter_value: Variant = snapshot.get("chapter", null)
	var progress_value: Variant = snapshot.get("progress", null)
	var learned_value: Variant = snapshot.get("learned", null)
	var updated_value: Variant = snapshot.get("updated_at", null)
	if (
		not chapter_value is String
		or str(chapter_value).strip_edges().is_empty()
		or not (progress_value is int or progress_value is float)
		or not (learned_value is int or learned_value is float)
		or not updated_value is String
	):
		return {}

	var progress := int(progress_value)
	var learned := int(learned_value)
	if progress < 0 or progress > 100 or learned < 0:
		return {}

	var normalized := snapshot.duplicate(true)
	normalized["_schema_version"] = SCHEMA_VERSION
	normalized["chapter"] = str(chapter_value).strip_edges()
	normalized["progress"] = progress
	normalized["learned"] = learned
	normalized["updated_at"] = str(updated_value)
	normalized["safe_node"] = str(
		snapshot.get("safe_node", "home")
	)
	if str(normalized["safe_node"]).strip_edges().is_empty():
		normalized["safe_node"] = "home"
	normalized["narrative_index"] = maxi(
		int(snapshot.get("narrative_index", 0)),
		0
	)
	return normalized


func _write_text(path: String, text: String) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	file.close()
	return OK


func _remove_file_if_present(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(_globalize(path))


func _globalize(path: String) -> String:
	return ProjectSettings.globalize_path(path)


func _set_status(status: StringName) -> void:
	current_status = status
	save_status_changed.emit(status)


func _set_error(message: String) -> void:
	_operation_running = false
	last_error_message = message
	_set_status(STATUS_ERROR)


func _reset_runtime_state() -> void:
	data = {}
	current_status = STATUS_IDLE
	last_error_message = ""
	last_load_source = &"none"
	_pending_snapshot.clear()
	_pending_operation = &""
