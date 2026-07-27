extends Node

signal save_state_changed(has_save: bool, summary: Dictionary)
signal save_status_changed(status: StringName)

const SAVE_PATH := "user://shion_save.json"

var data: Dictionary = {}


func _ready() -> void:
	load_save()


func has_save() -> bool:
	return not data.is_empty()


func summary() -> Dictionary:
	if data.is_empty():
		return {}
	return {
		"chapter": data.get("chapter", "序章 · 失落的声音"),
		"progress": data.get("progress", 0),
		"learned": data.get("learned", 0),
		"updated_at": data.get("updated_at", "刚刚"),
	}


func new_game() -> void:
	data = {
		"chapter": "序章 · 失落的声音",
		"progress": 8,
		"learned": 3,
		"updated_at": "刚刚",
		"narrative_index": 0,
	}
	write_save()


func update_progress(chapter: String, progress: int, learned: int = 0) -> void:
	if data.is_empty():
		new_game()
	data.chapter = chapter
	data.progress = progress
	data.learned = max(learned, int(data.get("learned", 0)))
	data.updated_at = "刚刚"
	write_save()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_state_changed.emit(false, {})
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		save_state_changed.emit(false, {})
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		data = parsed
	save_state_changed.emit(has_save(), summary())


func write_save() -> void:
	save_status_changed.emit(&"SAVING")
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		save_status_changed.emit(&"ERROR")
		return
	file.store_string(JSON.stringify(data, "\t"))
	save_status_changed.emit(&"SUCCESS")
	save_state_changed.emit(true, summary())
