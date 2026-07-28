extends ScreenBase

const TITLE_RECT := Rect2(572.0, 40.0, 680.0, 86.0)
const LEARNING_RECT := Rect2(192.0, 186.0, 640.0, 492.0)
const BATTLE_RECT := Rect2(992.0, 186.0, 640.0, 492.0)
const FOCUS_RECT := Rect2(192.0, 716.0, 1440.0, 126.0)
const SAVE_RECT := Rect2(1402.0, 142.0, 230.0, 36.0)

var controller: BattleResultController
var result_view_model: BattleResultViewModel
var title_label: Label
var subtitle_label: Label
var learning_panel: Control
var battle_panel: Control
var focus_panel: Control
var save_status_label: Label
var replay_button: V6Button
var review_button: V6Button
var continue_story_button: V6Button
var input_lock: Control
var _save_attempt_active: bool = false


func _background_variant() -> int:
	return 1


func _focus_default() -> void:
	if continue_story_button != null and not continue_story_button.disabled:
		continue_story_button.grab_focus()
		return
	super._focus_default()


func _build(root: Control) -> void:
	var payload: Dictionary = get_meta("route_payload", {})
	controller = BattleResultController.new(payload)
	controller.view_model_changed.connect(_apply_view_model)
	controller.navigation_requested.connect(_on_navigation_requested)
	controller.replay_requested.connect(
		func(audio_key: StringName) -> void:
			AudioService.play_voice(audio_key)
	)
	controller.toast_requested.connect(
		func(message: String, tone: StringName) -> void:
			emit_toast(message, tone)
	)
	_build_background(root)
	_build_title(root)
	learning_panel = _build_summary_panel(
		root,
		"LearningSummaryPanel",
		LEARNING_RECT,
		"学习摘要",
		DesignTokens.ACCENT_CYAN
	)
	battle_panel = _build_summary_panel(
		root,
		"BattleSummaryPanel",
		BATTLE_RECT,
		"战斗摘要",
		DesignTokens.ACCENT_PURPLE
	)
	_build_focus_words(root)
	_build_actions(root)
	_build_save_status(root)
	_build_input_lock(root)
	_apply_view_model(controller.current_view_model)


func set_save_operation_locked(locked: bool) -> void:
	if locked:
		_save_attempt_active = true
		controller.mark_saving()
	elif _save_attempt_active:
		_save_attempt_active = false
		controller.mark_save_failed(SaveService.last_error_message)


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	if bool(payload.get("save_result", false)):
		_save_attempt_active = true
	emit_navigation(route, payload)


func _build_background(root: Control) -> void:
	var background := ColorRect.new()
	background.name = "ResultBackground"
	background.color = Color(DesignTokens.BACKGROUND_PRIMARY, 0.14)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(background)
	UIFactory.place(
		background,
		Vector2(-48.0, -32.0),
		Vector2(1920.0, 1080.0)
	)


func _build_title(root: Control) -> void:
	title_label = UIFactory.label(
		"",
		54,
		DesignTokens.TEXT_PRIMARY,
		&"bold"
	)
	title_label.name = "ResultTitle"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_label)
	UIFactory.place(
		title_label,
		TITLE_RECT.position,
		TITLE_RECT.size
	)
	subtitle_label = UIFactory.label(
		"",
		24,
		DesignTokens.ACCENT_CYAN
	)
	subtitle_label.name = "ResultSubtitle"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(subtitle_label)
	UIFactory.place(
		subtitle_label,
		Vector2(572.0, 126.0),
		Vector2(680.0, 48.0)
	)


func _build_summary_panel(
	root: Control,
	node_name: String,
	rect: Rect2,
	title: String,
	accent: Color
) -> Control:
	var wrapper := Control.new()
	wrapper.name = node_name
	root.add_child(wrapper)
	UIFactory.place(wrapper, rect.position, rect.size)
	var surface := UIFactory.panel(
		Color(DesignTokens.PANEL_PRIMARY, 0.96),
		DesignTokens.RADIUS_LARGE,
		Color(accent, 0.44)
	)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(surface)
	UIFactory.full_rect(surface)
	var heading := UIFactory.label(
		title,
		32,
		accent,
		&"bold"
	)
	heading.name = "SummaryHeading"
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrapper.add_child(heading)
	UIFactory.place(
		heading,
		Vector2(32.0, 24.0),
		Vector2(576.0, 54.0)
	)
	return wrapper


func _build_focus_words(root: Control) -> void:
	focus_panel = Control.new()
	focus_panel.name = "FocusWordsPanel"
	root.add_child(focus_panel)
	UIFactory.place(
		focus_panel,
		FOCUS_RECT.position,
		FOCUS_RECT.size
	)
	var surface := UIFactory.panel(
		Color("#172B35F0"),
		DesignTokens.RADIUS_LARGE,
		Color(DesignTokens.ACCENT_CYAN, 0.44)
	)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_panel.add_child(surface)
	UIFactory.full_rect(surface)


func _build_actions(root: Control) -> void:
	replay_button = V6Button.new()
	replay_button.name = "ReplayCoreAudioButton"
	replay_button.text = "▶ 重新聆听"
	replay_button.visual_style = V6Button.VisualStyle.SECONDARY
	replay_button.pressed.connect(controller.request_replay)
	root.add_child(replay_button)
	UIFactory.place(
		replay_button,
		Vector2(192.0, 884.0),
		Vector2(400.0, 76.0)
	)
	review_button = V6Button.new()
	review_button.name = "ReviewMistakesButton"
	review_button.text = "立即复习"
	review_button.pressed.connect(controller.request_review)
	root.add_child(review_button)
	UIFactory.place(
		review_button,
		Vector2(712.0, 884.0),
		Vector2(400.0, 76.0)
	)
	continue_story_button = V6Button.new()
	continue_story_button.name = "ContinueStoryButton"
	continue_story_button.text = "继续剧情  →"
	continue_story_button.pressed.connect(controller.request_continue)
	root.add_child(continue_story_button)
	UIFactory.place(
		continue_story_button,
		Vector2(1192.0, 884.0),
		Vector2(440.0, 76.0)
	)


func _build_save_status(root: Control) -> void:
	save_status_label = UIFactory.label(
		"",
		18,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	save_status_label.name = "SaveStatus"
	save_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(save_status_label)
	UIFactory.place(
		save_status_label,
		SAVE_RECT.position,
		SAVE_RECT.size
	)


func _build_input_lock(root: Control) -> void:
	input_lock = Control.new()
	input_lock.name = "ResultInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	root.add_child(input_lock)
	UIFactory.place(
		input_lock,
		Vector2(-48.0, -32.0),
		Vector2(1920.0, 1080.0)
	)


func _apply_view_model(
	view_model: BattleResultViewModel
) -> void:
	result_view_model = view_model
	title_label.text = view_model.title
	subtitle_label.text = view_model.subtitle
	_render_metrics(
		learning_panel,
		view_model.learning_summary,
		DesignTokens.ACCENT_CYAN
	)
	_render_metrics(
		battle_panel,
		view_model.battle_summary,
		DesignTokens.ACCENT_PURPLE
	)
	_render_focus_words(view_model.focus_words)
	save_status_label.text = view_model.save_message
	var save_color := DesignTokens.ACCENT_CYAN
	if view_model.save_state == &"SAVING":
		save_color = DesignTokens.ACCENT_GOLD
	elif view_model.save_state == &"ERROR":
		save_color = DesignTokens.DANGER
	save_status_label.add_theme_color_override(
		&"font_color",
		save_color
	)
	replay_button.disabled = view_model.input_locked
	review_button.disabled = view_model.input_locked
	continue_story_button.disabled = view_model.input_locked
	input_lock.visible = view_model.input_locked


func _render_metrics(
	panel_wrapper: Control,
	metrics: Array[Dictionary],
	accent: Color
) -> void:
	for child: Node in panel_wrapper.get_children():
		if child.name.begins_with("Metric"):
			child.queue_free()
	for index: int in range(metrics.size()):
		var metric: Dictionary = metrics[index]
		var row := Control.new()
		row.name = "Metric%d" % index
		panel_wrapper.add_child(row)
		UIFactory.place(
			row,
			Vector2(32.0, 92.0 + float(index) * 76.0),
			Vector2(576.0, 62.0)
		)
		var key := UIFactory.label(
			str(metric.get("label", "")),
			22,
			DesignTokens.TEXT_SECONDARY
		)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(key)
		UIFactory.place(key, Vector2.ZERO, Vector2(380.0, 62.0))
		var value := UIFactory.label(
			str(metric.get("value", "")),
			28,
			accent,
			&"bold"
		)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(value)
		UIFactory.place(
			value,
			Vector2(396.0, 0.0),
			Vector2(180.0, 62.0)
		)


func _render_focus_words(words: Array[Dictionary]) -> void:
	for child: Node in focus_panel.get_children():
		if child.name.begins_with("FocusWord"):
			child.queue_free()
	for index: int in range(mini(words.size(), 3)):
		var word: Dictionary = words[index]
		var label := UIFactory.label(
			"%s  %s  ·  %s" % [
				str(word.get("kana", "")),
				str(word.get("word", "")),
				str(word.get("meaning", "")),
			],
			22,
			DesignTokens.ACCENT_CYAN,
			&"bold"
		)
		label.name = "FocusWord%d" % index
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_panel.add_child(label)
		UIFactory.place(
			label,
			Vector2(32.0 + float(index) * 458.0, 24.0),
			Vector2(420.0, 78.0)
		)
