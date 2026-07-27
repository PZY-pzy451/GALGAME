extends Node

var failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	_check_engine()
	_check_project_settings()
	_check_project_structure()
	_check_plugins()

	if failures.is_empty():
		print("C00_PROJECT_SETUP_OK")
		get_tree().quit(0)
		return

	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)


func _check_engine() -> void:
	var version: Dictionary = Engine.get_version_info()
	_expect(int(version.get("major", 0)) == 4, "Godot 主版本必须为 4")
	_expect(int(version.get("minor", 0)) == 7, "Godot 次版本必须为 7")
	_expect(int(version.get("patch", 0)) == 1, "Godot 补丁版本必须为 1")
	_expect(str(version.get("status", "")) == "stable", "Godot 必须使用 stable 版本")


func _check_project_settings() -> void:
	_expect_setting("application/run/main_scene", "res://app/bootstrap/bootstrap.tscn")
	_expect_setting("display/window/size/viewport_width", 1920)
	_expect_setting("display/window/size/viewport_height", 1080)
	_expect_setting("display/window/stretch/mode", "canvas_items")
	_expect_setting("display/window/stretch/aspect", "expand")
	_expect_setting("rendering/renderer/rendering_method", "gl_compatibility")
	_expect_setting("rendering/renderer/rendering_method.mobile", "gl_compatibility")
	_expect_setting("gui/theme/custom", "res://assets/themes/main_theme.tres")

	var features: PackedStringArray = ProjectSettings.get_setting(
		"application/config/features",
		PackedStringArray()
	)
	_expect(features.has("GL Compatibility"), "项目特性必须声明 GL Compatibility")
	_expect(not features.has("Forward Plus"), "Compatibility 项目不得声明 Forward Plus")


func _check_project_structure() -> void:
	var required_directories: Array[String] = [
		"res://app",
		"res://assets",
		"res://docs",
		"res://features",
		"res://specs",
		"res://tests",
		"res://ui",
	]
	for directory_path: String in required_directories:
		var absolute_path: String = ProjectSettings.globalize_path(directory_path)
		_expect(
			DirAccess.dir_exists_absolute(absolute_path),
			"缺少工程目录：%s" % directory_path
		)

	var theme_resource: Resource = load("res://assets/themes/main_theme.tres")
	_expect(theme_resource is Theme, "主 Theme 必须存在且可加载")
	_expect(ResourceLoader.exists("res://tests/ui_smoke.tscn"), "缺少 UI 测试入口")
	_expect(ResourceLoader.exists("res://tests/app_full_flow_test.tscn"), "缺少端到端测试入口")


func _check_plugins() -> void:
	var addons_path: String = ProjectSettings.globalize_path("res://addons")
	_expect(not DirAccess.dir_exists_absolute(addons_path), "C00 不允许第三方 addons 目录")

	var plugin_setting: Variant = ProjectSettings.get_setting(
		"editor_plugins/enabled",
		PackedStringArray()
	)
	if plugin_setting is PackedStringArray:
		var enabled_plugins: PackedStringArray = plugin_setting
		_expect(enabled_plugins.is_empty(), "C00 不允许启用第三方编辑器插件")


func _expect_setting(setting_path: String, expected: Variant) -> void:
	var actual: Variant = ProjectSettings.get_setting(setting_path)
	_expect(
		actual == expected,
		"项目设置 %s 应为 %s，实际为 %s" % [setting_path, expected, actual]
	)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
