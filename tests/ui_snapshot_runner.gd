extends Control

const SCREEN_CASES := [
	["01-main-menu", preload("res://app/main_menu/main_menu.tscn")],
	["02-home", preload("res://features/home/home_screen.tscn")],
	["03-chapter-select", preload("res://features/story/chapter_select_screen.tscn")],
	["04-narrative", preload("res://features/narrative/narrative_screen.tscn")],
	["05-vocabulary", preload("res://features/vocabulary/vocabulary_screen.tscn")],
	["06-battle", preload("res://features/battle/scenes/battle_screen.tscn")],
	["11-result", preload("res://features/battle/ui/battle_result_screen.tscn")],
]

const SNAPSHOT_DIR := "res://tests/snapshots"

var failures: Array[String] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SNAPSHOT_DIR))
	await get_tree().process_frame
	for test_case in SCREEN_CASES:
		var instance := (test_case[1] as PackedScene).instantiate()
		add_child(instance)
		await _settle()
		await _capture(test_case[0])
		if test_case[0] == "06-battle":
			await _capture_battle_states(instance)
		instance.queue_free()
		await get_tree().process_frame
	await _capture_common_overlay()
	if failures.is_empty():
		print("UI_SNAPSHOTS_OK: 12 images at 1920x1080")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)


func _capture_battle_states(battle: Control) -> void:
	var question := battle.find_child("QuestionOverlay", true, false)
	question.visible = true
	await _settle()
	await _capture("07-battle-question")
	question.visible = false
	var feedback := battle.find_child("FeedbackOverlay", true, false) as FeedbackOverlay
	feedback.visible = true
	feedback.present(false, "い")
	await _settle()
	await _capture("08-battle-feedback")
	feedback.visible = false
	var detail := battle.find_child("ActionItemDetailOverlay", true, false) as ActionItemDetailOverlay
	detail.show_detail({"display_name": "澄澈音", "cost": 1, "short_description": "把失真的音节还原为清晰轮廓。"})
	await _settle()
	await _capture("09-battle-detail")
	detail.hide_detail()
	var pause := battle.find_child("BattlePauseOverlay", true, false) as BattlePauseOverlay
	pause.open_pause(1, "PLANNING")
	await _settle()
	await _capture("10-battle-pause")


func _capture_common_overlay() -> void:
	var home := preload("res://features/home/home_screen.tscn").instantiate()
	add_child(home)
	var overlay := preload("res://app/shared/common_overlay_layer.tscn").instantiate() as CommonOverlayLayer
	add_child(overlay)
	await _settle()
	overlay.show_modal(&"settings")
	await _settle()
	await _capture("12-common-settings")
	overlay.queue_free()
	home.queue_free()
	await get_tree().process_frame


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _capture(file_stem: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [SNAPSHOT_DIR, file_stem]
	if image.is_empty() or image.get_size() != Vector2i(1920, 1080):
		failures.append(
			"快照尺寸错误：%s，实际 %s" % [path, image.get_size()]
		)
		return
	var error := image.save_png(path)
	if error != OK:
		failures.append("快照保存失败：%s (%s)" % [path, error])
