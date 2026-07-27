extends Control

const MANIFEST_PATH := "res://tests/test_manifest.json"
const BATTLE_SCENE := preload(
	"res://features/battle/scenes/battle_screen.tscn"
)
const APP_SCENE := preload("res://app/bootstrap/bootstrap.tscn")
const SNAPSHOT_SIZE := Vector2i(1920, 1080)

var failures: Array[String] = []


func _ready() -> void:
	var manifest := _load_manifest()
	if manifest.is_empty():
		return _finish()
	_check_test_manifest(manifest)
	_check_major_scene_coverage(manifest)
	_check_snapshots(manifest)
	await _check_signal_connections()
	await _check_app_signal_lifecycle()
	_finish()


func _load_manifest() -> Dictionary:
	if not FileAccess.file_exists(MANIFEST_PATH):
		failures.append("缺少测试清单：%s" % MANIFEST_PATH)
		return {}
	var raw := FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if not parsed is Dictionary:
		failures.append("测试清单不是有效 JSON 对象")
		return {}
	return parsed as Dictionary


func _check_test_manifest(manifest: Dictionary) -> void:
	var ids: Dictionary = {}
	var test_entries: Array = manifest.get("headless_tests", [])
	_expect(test_entries.size() >= 21, "headless 测试清单不完整")
	for entry_value: Variant in test_entries:
		var entry := entry_value as Dictionary
		var test_id := StringName(entry.get("id", ""))
		var scene_path := str(entry.get("scene", ""))
		_expect(test_id != &"", "测试项缺少 ID")
		_expect(not ids.has(test_id), "测试 ID 重复：%s" % test_id)
		ids[test_id] = true
		_expect(
			ResourceLoader.exists(scene_path, "PackedScene"),
			"测试场景不存在：%s" % scene_path
		)


func _check_major_scene_coverage(manifest: Dictionary) -> void:
	var test_ids: Dictionary = {}
	for entry_value: Variant in manifest.get("headless_tests", []):
		var entry := entry_value as Dictionary
		test_ids[StringName(entry.get("id", ""))] = true
	var major_scenes: Array = manifest.get("major_scenes", [])
	_expect(major_scenes.size() == 7, "主要场景覆盖清单不是 7 个")
	for case_value: Variant in major_scenes:
		var test_case := case_value as Dictionary
		var scene_path := str(test_case.get("scene", ""))
		var mapped_tests: Array = test_case.get("tests", [])
		_expect(
			ResourceLoader.exists(scene_path, "PackedScene"),
			"主要场景不存在：%s" % scene_path
		)
		_expect(
			mapped_tests.size() >= 2,
			"主要场景缺少专项与集成测试：%s" % scene_path
		)
		for test_id_value: Variant in mapped_tests:
			var test_id := StringName(test_id_value)
			_expect(
				test_ids.has(test_id),
				"%s 映射到未知测试 %s" % [scene_path, test_id]
			)


func _check_snapshots(manifest: Dictionary) -> void:
	var snapshots: Array = manifest.get("snapshots", [])
	_expect(snapshots.size() == 12, "UI 状态快照不是 12 张")
	for file_name_value: Variant in snapshots:
		var file_name := str(file_name_value)
		var path := "res://tests/snapshots/%s" % file_name
		_expect(FileAccess.file_exists(path), "快照不存在：%s" % path)
		if not FileAccess.file_exists(path):
			continue
		var image := Image.load_from_file(path)
		_expect(not image.is_empty(), "快照无法读取：%s" % path)
		_expect(
			image.get_size() == SNAPSHOT_SIZE,
			"快照尺寸错误：%s，实际 %s" % [path, image.get_size()]
		)
		_expect(
			FileAccess.get_file_as_bytes(path).size() >= 4096,
			"快照内容异常为空：%s" % path
		)


func _check_signal_connections() -> void:
	var battle := BATTLE_SCENE.instantiate()
	add_child(battle)
	await _settle()
	_expect_connection_count(
		battle.question_overlay,
		&"answer_submitted",
		1
	)
	_expect_connection_count(
		battle.question_overlay,
		&"play_audio_requested",
		1
	)
	_expect_connection_count(
		battle.feedback_overlay,
		&"feedback_completed",
		1
	)
	_expect_connection_count(
		battle.feedback_overlay,
		&"replay_requested",
		1
	)
	_expect_connection_count(
		battle.pause_overlay,
		&"pause_action_requested",
		1
	)
	_expect_connection_count(battle.confirm_button, &"pressed", 1)
	_expect_connection_count(battle.end_turn_button, &"pressed", 1)
	battle.queue_free()
	await get_tree().process_frame


func _check_app_signal_lifecycle() -> void:
	for cycle: int in range(2):
		var app := APP_SCENE.instantiate()
		app.set_meta("bootstrap_mock_step_delay", 10.0)
		add_child(app)
		await get_tree().process_frame
		_expect_connection_count(
			SceneRouter,
			&"navigation_requested",
			1,
			"AppRoot 生命周期 %d" % (cycle + 1)
		)
		_expect_connection_count(
			SceneRouter,
			&"back_requested",
			1,
			"AppRoot 生命周期 %d" % (cycle + 1)
		)
		app.queue_free()
		await get_tree().process_frame
		_expect_connection_count(
			SceneRouter,
			&"navigation_requested",
			0,
			"AppRoot 释放后"
		)
		_expect_connection_count(
			SceneRouter,
			&"back_requested",
			0,
			"AppRoot 释放后"
		)


func _expect_connection_count(
	emitter: Object,
	signal_name: StringName,
	expected: int,
	context: String = ""
) -> void:
	var actual := emitter.get_signal_connection_list(signal_name).size()
	_expect(
		actual == expected,
		"%s Signal %s 连接数应为 %d，实际 %d%s"
		% [
			emitter.get_class(),
			signal_name,
			expected,
			actual,
			("（%s）" % context) if not context.is_empty() else "",
		]
	)


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C17_TEST_COVERAGE_OK: 21 tests, 7 scenes, 12 snapshots")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
