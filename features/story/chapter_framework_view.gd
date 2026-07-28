extends Control
class_name ChapterFrameworkView

signal back_requested
signal catalog_requested
signal previous_requested
signal next_requested
signal wait_interaction_requested
signal silent_mode_requested
signal failure_record_save_requested(record_id: StringName)
signal failure_records_read_requested
signal failure_record_retry_requested
signal ending_complete_c16_requested
signal ending_wait_requested
signal ending_close_book_requested
signal ending_chapter_replay_requested
signal ending_free_review_requested
signal ending_new_game_plus_requested
signal ending_blank_label_submitted(label: String)
signal ending_retry_requested

var current_view_model := ChapterFrameworkViewModel.new()
var back_button: V6Button
var catalog_button: V6Button
var previous_button: V6Button
var next_button: V6Button
var chapter_id_label: Label
var title_label: Label
var location_label: Label
var core_label: Label
var goal_label: Label
var learning_label: Label
var encounter_label: Label
var wait_interaction_panel: PanelContainer
var wait_interaction_label: Label
var wait_interaction_button: V6Button
var silent_mode_panel: PanelContainer
var silent_mode_label: Label
var silent_mode_button: V6Button
var voiced_status_panel: PanelContainer
var voiced_status_label: Label
var failure_record_panel: PanelContainer
var failure_record_status_label: Label
var failure_record_list: VBoxContainer
var failure_record_buttons: Dictionary = {}
var failure_record_read_button: V6Button
var failure_record_retry_button: V6Button
var ending_panel: PanelContainer
var ending_status_label: Label
var ending_complete_c16_button: V6Button
var ending_wait_button: V6Button
var ending_close_book_button: V6Button
var ending_replay_button: V6Button
var ending_review_button: V6Button
var ending_new_game_plus_button: V6Button
var ending_blank_label_row: HBoxContainer
var ending_blank_label_input: LineEdit
var ending_blank_label_button: V6Button
var ending_retry_button: V6Button
var mock_state_label: Label
var acceptance_label: Label
var input_lock: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_view()
	apply_view_model(current_view_model)


func apply_view_model(view_model: ChapterFrameworkViewModel) -> void:
	current_view_model = view_model
	if title_label == null:
		return
	var normal := view_model.state == &"NORMAL"
	visible = normal
	if not normal:
		return
	var chapter := view_model.chapter
	var chapter_id := StringName(chapter.get("id", &""))
	var index := int(chapter.get("navigation_index", 0))
	var total := int(chapter.get("navigation_total", 11))
	chapter_id_label.text = (
		"%s · %s · %02d / %02d"
		% [
			chapter.get("release_arc", &"清音篇"),
			chapter_id,
			index + 1,
			total,
		]
	)
	title_label.text = str(chapter.get("title", "未命名章节"))
	location_label.text = "地点 · %s    预计时长 · %s" % [
		chapter.get("location", ""),
		chapter.get("duration", ""),
	]
	core_label.text = "情节核心\n%s" % str(
		chapter.get("core", "")
	)
	goal_label.text = "玩家目标\n%s" % str(
		chapter.get("goal", "")
	)
	var learning_kana := PackedStringArray(
		chapter.get("learning_kana", PackedStringArray())
	)
	var learning_vocabulary := PackedStringArray(
		chapter.get(
			"learning_vocabulary",
			PackedStringArray()
		)
	)
	var question_labels := PackedStringArray(
		chapter.get(
			"learning_question_labels",
			PackedStringArray()
		)
	)
	var review_ids_value: Variant = chapter.get(
		"learning_review_ids",
		[]
	)
	var review_ids: Array = (
		review_ids_value as Array
		if review_ids_value is Array
		else []
	)
	var review_source_text := "起始单元"
	if not review_ids.is_empty():
		review_source_text = " / ".join(
			PackedStringArray(review_ids)
		)
	learning_label.text = (
		"学习单元 · %s · 情绪安全 %s\n"
		+ "目标假名 · %s    场景词汇 · %s\n"
		+ "允许题型 · %s    复习来源 · %s\n"
		+ "复习方向 · %s"
	) % [
		chapter.get("learning_unit_id", &""),
		(
			"高关注"
			if chapter.get("learning_safety", &"normal")
			== &"high"
			else "常规"
		),
		"・".join(learning_kana),
		"、".join(learning_vocabulary),
		" / ".join(question_labels),
		review_source_text,
		chapter.get("learning_review_direction", ""),
	]
	if bool(chapter.get("encounter_configured", false)):
		var phase_labels := PackedStringArray(
			chapter.get(
				"encounter_phase_labels",
				PackedStringArray()
			)
		)
		var presentation_requests := PackedStringArray(
			chapter.get(
				"encounter_presentation_requests",
				PackedStringArray()
			)
		)
		var settlement_requests := PackedStringArray(
			chapter.get(
				"encounter_settlement_requests",
				PackedStringArray()
			)
		)
		encounter_label.text = (
			"遭遇 · %s · %s · %d 阶段\n"
			+ "目标 · %s\n"
			+ "阶段 · %s\n"
			+ "演出请求 · %s\n"
			+ "结算 · %s\n"
			+ "结算呈现 · %s"
		) % [
			chapter.get("encounter_id", &""),
			chapter.get("encounter_name", ""),
			phase_labels.size(),
			chapter.get("encounter_goal", ""),
			" → ".join(phase_labels),
			" / ".join(presentation_requests),
			chapter.get("encounter_resolution", ""),
			" / ".join(settlement_requests),
		]
	else:
		encounter_label.text = (
			"遭遇 · 无独立 encounters.json 配置\n"
			+ "章节语义 · %s"
		) % str(chapter.get("encounter", ""))
	var wait_configured := bool(
		chapter.get("wait_interaction_configured", false)
	)
	var wait_value: Variant = chapter.get(
		"wait_interaction",
		{}
	)
	var wait_interaction: Dictionary = (
		wait_value as Dictionary
		if wait_value is Dictionary
		else {}
	)
	wait_interaction_panel.visible = wait_configured
	if wait_configured:
		wait_interaction_label.text = (
			"等待与同意交互 · %s · 无倒计时\n%s"
			% [
				wait_interaction.get("interaction_id", &""),
				wait_interaction.get("prompt", ""),
			]
		)
	wait_interaction_button.disabled = (
		view_model.input_locked or not wait_configured
	)
	var silent_configured := bool(
		chapter.get("silent_mode_configured", false)
	)
	var silent_value: Variant = chapter.get("silent_mode", {})
	var silent_mode: Dictionary = (
		silent_value as Dictionary
		if silent_value is Dictionary
		else {}
	)
	silent_mode_panel.visible = silent_configured
	if silent_configured:
		silent_mode_label.text = (
			"完全静音体验 · %s · 无文字 / 无标准音"
			% silent_mode.get("mode_id", &"")
		)
	silent_mode_button.disabled = (
		view_model.input_locked or not silent_configured
	)
	var voiced_configured := bool(
		chapter.get("voiced_framework_configured", false)
	)
	var deletion_value: Variant = chapter.get(
		"white_bell_deletion",
		{}
	)
	var deletion: Dictionary = (
		deletion_value as Dictionary
		if deletion_value is Dictionary
		else {}
	)
	var target_states_value: Variant = deletion.get(
		"target_states",
		{}
	)
	var target_states: Dictionary = (
		target_states_value as Dictionary
		if target_states_value is Dictionary
		else {}
	)
	var target_parts := PackedStringArray()
	for target_id: StringName in GlobalDeletionState.TARGET_IDS:
		target_parts.append(
			"%s:%s"
			% [
				target_id,
				target_states.get(target_id, &"PRESERVED"),
			]
		)
	voiced_status_panel.visible = voiced_configured
	if voiced_configured:
		voiced_status_label.text = (
			"众声篇浊音框架 · %s · %s\n"
			+ "白钟删除状态 · %s · %s"
		) % [
			chapter.get("voicing_stage", &""),
			"・".join(
				PackedStringArray(
					chapter.get(
						"voiced_kana",
						PackedStringArray()
					)
				)
			),
			deletion.get("system_state", &""),
			" / ".join(target_parts),
		]
	_apply_failure_record_state(chapter, view_model.input_locked)
	_apply_ending_state(chapter, view_model.input_locked)
	mock_state_label.text = (
		"FRAMEWORK MOCK · %s\n"
		+ "检查点 %s · 剧情 %d%% · 遭遇 %s · 学习 %s · 等待 %s · 静音 %s · 众声 %s"
	) % [
		chapter.get("mock_status", &""),
		chapter.get("mock_checkpoint_id", &""),
		int(chapter.get("mock_story_progress", 0)),
		chapter.get("mock_encounter_state", &""),
		chapter.get("mock_learning_state", &""),
		&"CONFIGURED" if wait_configured else &"NOT_APPLICABLE",
		&"CONFIGURED" if silent_configured else &"NOT_APPLICABLE",
		&"CONFIGURED" if voiced_configured else &"NOT_APPLICABLE",
	]
	acceptance_label.text = "章节验收语义 · %s" % str(
		chapter.get("acceptance", "")
	)
	var previous_id := StringName(
		chapter.get("previous_id", &"")
	)
	var next_id := StringName(chapter.get("next_id", &""))
	previous_button.text = (
		"← %s\n%s"
		% [
			previous_id,
			chapter.get("previous_title", ""),
		]
		if previous_id != &""
		else "已到清音篇框架起点"
	)
	next_button.text = (
		"%s →\n%s"
		% [
			next_id,
			chapter.get("next_title", ""),
		]
		if next_id != &""
		else "已到清音篇框架终点"
	)
	previous_button.disabled = (
		view_model.input_locked or previous_id == &""
	)
	next_button.disabled = (
		view_model.input_locked
		or next_id == &""
		or (
			chapter_id == &"C16"
			and bool(chapter.get("ending_configured", false))
			and not bool(
				chapter.get(
					"ending_c16_complete",
					false
				)
			)
		)
	)
	back_button.disabled = view_model.input_locked
	catalog_button.disabled = view_model.input_locked
	wait_interaction_button.disabled = (
		view_model.input_locked or not wait_configured
	)
	silent_mode_button.disabled = (
		view_model.input_locked or not silent_configured
	)
	for button_value: Variant in failure_record_buttons.values():
		var failure_button := button_value as V6Button
		if failure_button != null:
			var can_save := bool(
				failure_button.get_meta(&"can_save", false)
			)
			failure_button.disabled = (
				view_model.input_locked or not can_save
			)
	failure_record_read_button.disabled = (
		view_model.input_locked
		or not bool(
			chapter.get(
				"failure_records_c16_can_read",
				false
			)
		)
	)
	failure_record_retry_button.disabled = (
		view_model.input_locked
		or chapter.get("failure_record_status", &"READY")
		!= &"ERROR"
	)
	_apply_ending_input_lock(chapter, view_model.input_locked)
	input_lock.visible = view_model.input_locked


func focus_default() -> void:
	if (
		ending_complete_c16_button != null
		and ending_complete_c16_button.visible
		and not ending_complete_c16_button.disabled
	):
		ending_complete_c16_button.grab_focus()
	elif (
		ending_close_book_button != null
		and ending_close_book_button.visible
		and not ending_close_book_button.disabled
	):
		ending_close_book_button.grab_focus()
	elif next_button != null and not next_button.disabled:
		next_button.grab_focus()
	elif catalog_button != null and not catalog_button.disabled:
		catalog_button.grab_focus()


func _build_view() -> void:
	var header := UIFactory.hbox(DesignTokens.SPACE_S)
	header.name = "ChapterFrameworkHeader"
	UIFactory.place(
		header,
		Vector2.ZERO,
		Vector2(1824.0, 76.0)
	)
	add_child(header)
	back_button = V6Button.new()
	back_button.name = "FrameworkBackButton"
	back_button.text = "← 返回"
	back_button.visual_style = V6Button.VisualStyle.SECONDARY
	back_button.custom_minimum_size.x = 180.0
	back_button.pressed.connect(
		func() -> void: back_requested.emit()
	)
	header.add_child(back_button)
	chapter_id_label = UIFactory.label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_CYAN,
		&"bold"
	)
	chapter_id_label.name = "FrameworkChapterIdLabel"
	chapter_id_label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	chapter_id_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	header.add_child(chapter_id_label)
	catalog_button = V6Button.new()
	catalog_button.name = "FrameworkCatalogButton"
	catalog_button.text = "章节目录"
	catalog_button.visual_style = V6Button.VisualStyle.SECONDARY
	catalog_button.custom_minimum_size.x = 220.0
	catalog_button.pressed.connect(
		func() -> void: catalog_requested.emit()
	)
	header.add_child(catalog_button)

	var panel := V6Panel.new()
	panel.name = "ChapterFrameworkPanel"
	panel.surface = V6Panel.Surface.RAISED
	panel.emphasized = true
	UIFactory.place(
		panel,
		Vector2(120.0, 106.0),
		Vector2(1584.0, 960.0)
	)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.name = "ChapterFrameworkScroll"
	scroll.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	panel.add_child(scroll)
	var content := UIFactory.vbox(DesignTokens.SPACE_S)
	content.name = "ChapterFrameworkContent"
	content.custom_minimum_size.x = 1500.0
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	title_label = _content_label(
		"FrameworkTitleLabel",
		DesignTokens.FONT_H1,
		DesignTokens.TEXT_PRIMARY,
		64.0,
		true
	)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title_label)
	location_label = _content_label(
		"FrameworkLocationLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD,
		42.0,
		true
	)
	location_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_CENTER
	)
	content.add_child(location_label)
	content.add_child(UIFactory.separator())

	var summary_row := UIFactory.hbox(DesignTokens.SPACE_M)
	summary_row.name = "FrameworkSummaryRow"
	content.add_child(summary_row)
	core_label = _content_label(
		"FrameworkCoreLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_PRIMARY,
		96.0
	)
	core_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_row.add_child(_section_panel(core_label))
	goal_label = _content_label(
		"FrameworkGoalLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_PRIMARY,
		96.0
	)
	goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_row.add_child(_section_panel(goal_label))

	learning_label = _content_label(
		"FrameworkLearningLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		98.0
	)
	content.add_child(learning_label)
	encounter_label = _content_label(
		"FrameworkEncounterLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		158.0
	)
	content.add_child(encounter_label)
	var wait_row := UIFactory.hbox(DesignTokens.SPACE_M)
	wait_row.name = "FrameworkWaitInteractionRow"
	wait_interaction_label = _content_label(
		"FrameworkWaitInteractionLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		72.0
	)
	wait_interaction_label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	wait_row.add_child(wait_interaction_label)
	wait_interaction_button = V6Button.new()
	wait_interaction_button.name = "FrameworkWaitInteractionButton"
	wait_interaction_button.text = "体验十次呼吸"
	wait_interaction_button.visual_style = V6Button.VisualStyle.PRIMARY
	wait_interaction_button.custom_minimum_size = Vector2(280.0, 72.0)
	wait_interaction_button.pressed.connect(
		func() -> void: wait_interaction_requested.emit()
	)
	wait_row.add_child(wait_interaction_button)
	wait_interaction_panel = _section_panel(wait_row)
	wait_interaction_panel.name = "FrameworkWaitInteractionPanel"
	content.add_child(wait_interaction_panel)
	var silent_row := UIFactory.hbox(DesignTokens.SPACE_M)
	silent_row.name = "FrameworkSilentModeRow"
	silent_mode_label = _content_label(
		"FrameworkSilentModeLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		72.0
	)
	silent_mode_label.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	silent_row.add_child(silent_mode_label)
	silent_mode_button = V6Button.new()
	silent_mode_button.name = "FrameworkSilentModeButton"
	silent_mode_button.text = "体验完全静音"
	silent_mode_button.visual_style = V6Button.VisualStyle.PRIMARY
	silent_mode_button.custom_minimum_size = Vector2(280.0, 72.0)
	silent_mode_button.pressed.connect(
		func() -> void: silent_mode_requested.emit()
	)
	silent_row.add_child(silent_mode_button)
	silent_mode_panel = _section_panel(silent_row)
	silent_mode_panel.name = "FrameworkSilentModePanel"
	content.add_child(silent_mode_panel)
	voiced_status_label = _content_label(
		"FrameworkVoicedStatusLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		92.0
	)
	voiced_status_panel = _section_panel(voiced_status_label)
	voiced_status_panel.name = "FrameworkVoicedStatusPanel"
	content.add_child(voiced_status_panel)
	var failure_record_content := UIFactory.vbox(
		DesignTokens.SPACE_XS
	)
	failure_record_content.name = "FrameworkFailureRecordContent"
	failure_record_status_label = _content_label(
		"FrameworkFailureRecordStatusLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		64.0
	)
	failure_record_content.add_child(
		failure_record_status_label
	)
	failure_record_list = UIFactory.vbox(
		DesignTokens.SPACE_XS
	)
	failure_record_list.name = "FrameworkFailureRecordList"
	failure_record_content.add_child(failure_record_list)
	var failure_actions := UIFactory.hbox(
		DesignTokens.SPACE_S
	)
	failure_actions.name = "FrameworkFailureRecordActions"
	failure_record_read_button = V6Button.new()
	failure_record_read_button.name = (
		"FrameworkReadFailureRecordsButton"
	)
	failure_record_read_button.text = "由 C16 读取五件失败记录"
	failure_record_read_button.visual_style = (
		V6Button.VisualStyle.PRIMARY
	)
	failure_record_read_button.custom_minimum_size = Vector2(
		420.0,
		64.0
	)
	failure_record_read_button.pressed.connect(
		func() -> void: failure_records_read_requested.emit()
	)
	failure_actions.add_child(failure_record_read_button)
	failure_record_retry_button = V6Button.new()
	failure_record_retry_button.name = (
		"FrameworkRetryFailureRecordButton"
	)
	failure_record_retry_button.text = "重试保存失败记录"
	failure_record_retry_button.visual_style = (
		V6Button.VisualStyle.SECONDARY
	)
	failure_record_retry_button.custom_minimum_size = Vector2(
		320.0,
		64.0
	)
	failure_record_retry_button.pressed.connect(
		func() -> void: failure_record_retry_requested.emit()
	)
	failure_actions.add_child(failure_record_retry_button)
	failure_record_content.add_child(failure_actions)
	failure_record_panel = _section_panel(
		failure_record_content
	)
	failure_record_panel.name = "FrameworkFailureRecordPanel"
	content.add_child(failure_record_panel)
	var ending_content := UIFactory.vbox(DesignTokens.SPACE_XS)
	ending_content.name = "FrameworkEndingContent"
	ending_status_label = _content_label(
		"FrameworkEndingStatusLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY,
		76.0
	)
	ending_content.add_child(ending_status_label)
	ending_complete_c16_button = V6Button.new()
	ending_complete_c16_button.name = (
		"FrameworkCompleteC16EndingButton"
	)
	ending_complete_c16_button.visual_style = (
		V6Button.VisualStyle.PRIMARY
	)
	ending_complete_c16_button.custom_minimum_size.y = 64.0
	ending_complete_c16_button.pressed.connect(
		func() -> void: ending_complete_c16_requested.emit()
	)
	ending_content.add_child(ending_complete_c16_button)
	ending_blank_label_row = UIFactory.hbox(
		DesignTokens.SPACE_S
	)
	ending_blank_label_row.name = "FrameworkBlankLabelRow"
	ending_blank_label_input = LineEdit.new()
	ending_blank_label_input.name = "FrameworkBlankLabelInput"
	ending_blank_label_input.placeholder_text = "空白标签"
	ending_blank_label_input.max_length = EndingState.MAX_LABEL_LENGTH
	ending_blank_label_input.custom_minimum_size = Vector2(
		780.0,
		64.0
	)
	ending_blank_label_input.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	ending_blank_label_input.text_changed.connect(
		_on_blank_label_text_changed
	)
	ending_blank_label_row.add_child(
		ending_blank_label_input
	)
	ending_blank_label_button = V6Button.new()
	ending_blank_label_button.name = (
		"FrameworkSaveBlankLabelButton"
	)
	ending_blank_label_button.visual_style = (
		V6Button.VisualStyle.SECONDARY
	)
	ending_blank_label_button.custom_minimum_size = Vector2(
		320.0,
		64.0
	)
	ending_blank_label_button.pressed.connect(
		func() -> void:
			ending_blank_label_submitted.emit(
				ending_blank_label_input.text
			)
	)
	ending_blank_label_row.add_child(
		ending_blank_label_button
	)
	ending_content.add_child(ending_blank_label_row)
	var epilogue_actions := UIFactory.hbox(
		DesignTokens.SPACE_S
	)
	epilogue_actions.name = "FrameworkEpilogueActions"
	ending_wait_button = V6Button.new()
	ending_wait_button.name = "FrameworkEndingWaitButton"
	ending_wait_button.visual_style = (
		V6Button.VisualStyle.SECONDARY
	)
	ending_wait_button.custom_minimum_size = Vector2(
		520.0,
		64.0
	)
	ending_wait_button.pressed.connect(
		func() -> void: ending_wait_requested.emit()
	)
	epilogue_actions.add_child(ending_wait_button)
	ending_close_book_button = V6Button.new()
	ending_close_book_button.name = (
		"FrameworkCloseBookButton"
	)
	ending_close_book_button.visual_style = (
		V6Button.VisualStyle.PRIMARY
	)
	ending_close_book_button.custom_minimum_size = Vector2(
		520.0,
		64.0
	)
	ending_close_book_button.pressed.connect(
		func() -> void: ending_close_book_requested.emit()
	)
	epilogue_actions.add_child(ending_close_book_button)
	ending_content.add_child(epilogue_actions)
	var unlocked_actions := UIFactory.hbox(
		DesignTokens.SPACE_S
	)
	unlocked_actions.name = "FrameworkEndingUnlockedActions"
	ending_replay_button = _ending_action_button(
		"FrameworkChapterReplayButton",
		ending_chapter_replay_requested
	)
	unlocked_actions.add_child(ending_replay_button)
	ending_review_button = _ending_action_button(
		"FrameworkFreeReviewButton",
		ending_free_review_requested
	)
	unlocked_actions.add_child(ending_review_button)
	ending_new_game_plus_button = _ending_action_button(
		"FrameworkNewGamePlusButton",
		ending_new_game_plus_requested
	)
	ending_new_game_plus_button.visual_style = (
		V6Button.VisualStyle.PRIMARY
	)
	unlocked_actions.add_child(
		ending_new_game_plus_button
	)
	ending_content.add_child(unlocked_actions)
	ending_retry_button = V6Button.new()
	ending_retry_button.name = "FrameworkRetryEndingButton"
	ending_retry_button.text = "重试保存结局状态"
	ending_retry_button.visual_style = (
		V6Button.VisualStyle.SECONDARY
	)
	ending_retry_button.custom_minimum_size.y = 64.0
	ending_retry_button.pressed.connect(
		func() -> void: ending_retry_requested.emit()
	)
	ending_content.add_child(ending_retry_button)
	ending_panel = _section_panel(ending_content)
	ending_panel.name = "FrameworkEndingPanel"
	content.add_child(ending_panel)
	mock_state_label = _content_label(
		"FrameworkMockStateLabel",
		DesignTokens.FONT_CAPTION,
		DesignTokens.ACCENT_CYAN,
		54.0,
		true
	)
	content.add_child(_section_panel(mock_state_label))
	acceptance_label = _content_label(
		"FrameworkAcceptanceLabel",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD,
		52.0,
		true
	)
	content.add_child(acceptance_label)
	var navigation_row := UIFactory.hbox(
		DesignTokens.SPACE_M
	)
	navigation_row.name = "FrameworkNavigationRow"
	navigation_row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(navigation_row)
	previous_button = V6Button.new()
	previous_button.name = "FrameworkPreviousButton"
	previous_button.visual_style = V6Button.VisualStyle.SECONDARY
	previous_button.custom_minimum_size = Vector2(600.0, 72.0)
	previous_button.pressed.connect(
		func() -> void: previous_requested.emit()
	)
	navigation_row.add_child(previous_button)
	next_button = V6Button.new()
	next_button.name = "FrameworkNextButton"
	next_button.visual_style = V6Button.VisualStyle.PRIMARY
	next_button.custom_minimum_size = Vector2(600.0, 72.0)
	next_button.pressed.connect(
		func() -> void: next_requested.emit()
	)
	navigation_row.add_child(next_button)

	input_lock = Control.new()
	input_lock.name = "FrameworkInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	UIFactory.full_rect(input_lock)
	add_child(input_lock)


func _apply_failure_record_state(
	chapter: Dictionary,
	input_locked_value: bool
) -> void:
	var configured := bool(
		chapter.get("failure_records_configured", false)
	)
	failure_record_panel.visible = configured
	if not configured:
		return
	var entries_value: Variant = chapter.get(
		"failure_records",
		[]
	)
	var entries: Array[Dictionary] = []
	if entries_value is Array:
		for entry_value: Variant in entries_value:
			if entry_value is Dictionary:
				entries.append(
					(entry_value as Dictionary).duplicate(true)
				)
	if _failure_record_ids_changed(entries):
		_rebuild_failure_record_buttons(entries)
	for entry: Dictionary in entries:
		var record_id := StringName(
			entry.get("record_id", &"")
		)
		var button := failure_record_buttons.get(
			record_id
		) as V6Button
		if button == null:
			continue
		var saved := bool(entry.get("saved", false))
		var read_at_c16 := bool(
			entry.get("read_at_c16", false)
		)
		var can_save := bool(entry.get("can_save", false))
		button.text = "%s · %s\n%s\n%s" % [
			entry.get("display_name", ""),
			(
				"C16 已读取"
				if read_at_c16
				else "已永久保存"
				if saved
				else "等待保存"
			),
			entry.get("source_marker", ""),
			entry.get("preserved_meaning", ""),
		]
		button.set_meta(&"can_save", can_save)
		button.disabled = input_locked_value or not can_save
	var saved_count := int(
		chapter.get("failure_record_saved_count", 0)
	)
	var total := int(
		chapter.get(
			"failure_record_total",
			FailureRecordState.RECORD_IDS.size()
		)
	)
	failure_record_status_label.text = (
		"失败记录 · %d / %d · 永久保留\n%s"
		% [
			saved_count,
			total,
			chapter.get("failure_record_message", ""),
		]
	)
	var c16_mode := bool(
		chapter.get("failure_records_c16_mode", false)
	)
	var read_complete := bool(
		chapter.get(
			"failure_records_c16_read_complete",
			false
		)
	)
	failure_record_read_button.visible = c16_mode
	failure_record_read_button.text = (
		"C16 已读取五件失败记录"
		if read_complete
		else "由 C16 读取五件失败记录"
	)
	failure_record_read_button.disabled = (
		input_locked_value
		or not bool(
			chapter.get(
				"failure_records_c16_can_read",
				false
			)
		)
	)
	var failure_status := StringName(
		chapter.get("failure_record_status", &"READY")
	)
	failure_record_retry_button.visible = (
		failure_status == &"ERROR"
	)
	failure_record_retry_button.disabled = (
		input_locked_value or failure_status != &"ERROR"
	)


func _apply_ending_state(
	chapter: Dictionary,
	input_locked_value: bool
) -> void:
	var configured := bool(
		chapter.get("ending_configured", false)
	)
	ending_panel.visible = configured
	if not configured:
		return
	var flow_value: Variant = chapter.get("ending_flow", {})
	var flow: Dictionary = (
		flow_value as Dictionary
		if flow_value is Dictionary
		else {}
	)
	var chapter_id := StringName(chapter.get("id", &""))
	var c16_mode := chapter_id == &"C16"
	var epilogue_mode := chapter_id == &"E00"
	var c16_complete := bool(
		chapter.get("ending_c16_complete", false)
	)
	var epilogue_complete := bool(
		chapter.get("ending_epilogue_complete", false)
	)
	var run_number := int(
		chapter.get("ending_run_number", 1)
	)
	ending_status_label.text = (
		"结局与二周目 · 第 %d 周目 · %s\n%s"
		% [
			run_number,
			"众声录" if c16_complete else "白书",
			chapter.get("ending_message", ""),
		]
	)
	ending_complete_c16_button.visible = c16_mode
	ending_complete_c16_button.text = str(
		flow.get(
			"c16_action_label",
			"交还空白标签并将白书改名"
		)
	)
	ending_complete_c16_button.disabled = (
		input_locked_value
		or not bool(
			chapter.get(
				"ending_can_complete_c16",
				false
			)
		)
	)
	var blank_label_visible := (
		c16_mode and c16_complete and run_number >= 2
	)
	ending_blank_label_row.visible = blank_label_visible
	ending_blank_label_input.max_length = int(
		flow.get(
			"custom_label_max_length",
			EndingState.MAX_LABEL_LENGTH
		)
	)
	ending_blank_label_input.placeholder_text = str(
		flow.get(
			"custom_label_prompt",
			"为空白标签写下名字"
		)
	)
	ending_blank_label_button.text = str(
		flow.get(
			"custom_label_submit_label",
			"保存我的标签"
		)
	)
	if (
		not ending_blank_label_input.has_focus()
		and StringName(
			chapter.get("ending_status", &"READY")
		) == &"READY"
	):
		ending_blank_label_input.text = str(
			chapter.get("ending_blank_label_text", "")
		)
	ending_wait_button.visible = (
		epilogue_mode and not epilogue_complete
	)
	ending_wait_button.text = str(
		flow.get(
			"wait_action_label",
			"在双向门微光旁等待"
		)
	)
	ending_close_book_button.visible = (
		epilogue_mode and not epilogue_complete
	)
	ending_close_book_button.text = str(
		flow.get("close_book_label", "暂时合上书")
	)
	var unlocked_actions_visible := (
		epilogue_mode and epilogue_complete
	)
	ending_replay_button.visible = unlocked_actions_visible
	ending_review_button.visible = unlocked_actions_visible
	ending_new_game_plus_button.visible = (
		unlocked_actions_visible
	)
	ending_replay_button.text = str(
		flow.get("chapter_replay_label", "章节回看")
	)
	ending_review_button.text = str(
		flow.get("free_review_label", "自由复习")
	)
	ending_new_game_plus_button.text = str(
		flow.get("new_game_plus_label", "开始二周目")
	)
	var status := StringName(
		chapter.get("ending_status", &"READY")
	)
	ending_retry_button.visible = status == &"ERROR"
	_apply_ending_input_lock(chapter, input_locked_value)


func _apply_ending_input_lock(
	chapter: Dictionary,
	input_locked_value: bool
) -> void:
	if not bool(chapter.get("ending_configured", false)):
		return
	var editable := bool(
		chapter.get("ending_blank_label_editable", false)
	)
	ending_wait_button.disabled = (
		input_locked_value
		or not bool(chapter.get("ending_can_wait", false))
	)
	ending_close_book_button.disabled = (
		input_locked_value
		or not bool(
			chapter.get("ending_can_close_book", false)
		)
	)
	ending_replay_button.disabled = (
		input_locked_value
		or not bool(
			chapter.get(
				"ending_chapter_replay_unlocked",
				false
			)
		)
	)
	ending_review_button.disabled = (
		input_locked_value
		or not bool(
			chapter.get(
				"ending_free_review_unlocked",
				false
			)
		)
	)
	ending_new_game_plus_button.disabled = (
		input_locked_value
		or not bool(
			chapter.get(
				"ending_new_game_plus_unlocked",
				false
			)
		)
	)
	ending_blank_label_input.editable = (
		not input_locked_value and editable
	)
	ending_blank_label_button.disabled = (
		input_locked_value
		or not editable
		or not _blank_label_text_valid(
			ending_blank_label_input.text
		)
	)
	ending_retry_button.disabled = (
		input_locked_value
		or StringName(
			chapter.get("ending_status", &"READY")
		) != &"ERROR"
	)


func _on_blank_label_text_changed(_value: String) -> void:
	if current_view_model.chapter.is_empty():
		return
	_apply_ending_input_lock(
		current_view_model.chapter,
		current_view_model.input_locked
	)


func _blank_label_text_valid(value: String) -> bool:
	var flow_value: Variant = current_view_model.chapter.get(
		"ending_flow",
		{}
	)
	var flow: Dictionary = (
		flow_value as Dictionary
		if flow_value is Dictionary
		else {}
	)
	return EndingState.valid_custom_label(
		value,
		int(flow.get("custom_label_min_length", 1)),
		int(
			flow.get(
				"custom_label_max_length",
				EndingState.MAX_LABEL_LENGTH
			)
		)
	)


func _rebuild_failure_record_buttons(
	entries: Array[Dictionary]
) -> void:
	for child: Node in failure_record_list.get_children():
		failure_record_list.remove_child(child)
		child.queue_free()
	failure_record_buttons.clear()
	for entry: Dictionary in entries:
		var record_id := StringName(
			entry.get("record_id", &"")
		)
		var button := V6Button.new()
		button.name = "FailureRecordButton_%s" % (
			str(record_id).replace("-", "_")
		)
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(0.0, 108.0)
		button.pressed.connect(
			_on_failure_record_pressed.bind(record_id)
		)
		failure_record_list.add_child(button)
		failure_record_buttons[record_id] = button


func _failure_record_ids_changed(
	entries: Array[Dictionary]
) -> bool:
	if entries.size() != failure_record_buttons.size():
		return true
	for entry: Dictionary in entries:
		if not failure_record_buttons.has(
			StringName(entry.get("record_id", &""))
		):
			return true
	return false


func _on_failure_record_pressed(
	record_id: StringName
) -> void:
	failure_record_save_requested.emit(record_id)


func _ending_action_button(
	node_name: String,
	requested_signal: Signal
) -> V6Button:
	var button := V6Button.new()
	button.name = node_name
	button.visual_style = V6Button.VisualStyle.SECONDARY
	button.custom_minimum_size = Vector2(380.0, 64.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(
		func() -> void: requested_signal.emit()
	)
	return button


func _content_label(
	node_name: String,
	font_size: int,
	color: Color,
	minimum_height: float,
	bold: bool = false
) -> Label:
	var label := UIFactory.label(
		"",
		font_size,
		color,
		&"bold" if bold else &"normal"
	)
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = minimum_height
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _section_panel(content: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			Color(DesignTokens.PANEL_SECONDARY, 0.72),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.25),
			1,
			DesignTokens.SPACE_S
		)
	)
	panel.add_child(content)
	return panel
