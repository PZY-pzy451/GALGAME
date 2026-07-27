extends Control
class_name VocabularyView

signal back_requested
signal search_changed(query: String)
signal filter_changed(filter_id: StringName)
signal vocabulary_selected(word_id: StringName)
signal audio_requested(slow: bool)
signal queue_review_requested
signal familiarity_requested
signal start_review_requested

const TOP_RECT := Rect2(-48.0, -32.0, 1920.0, 96.0)
const FILTER_RECT := Rect2(-14.0, 90.0, 282.0, 842.0)
const LIST_RECT := Rect2(288.0, 90.0, 660.0, 842.0)
const DETAIL_RECT := Rect2(970.0, 90.0, 854.0, 640.0)
const REVIEW_RECT := Rect2(970.0, 758.0, 854.0, 174.0)
const NORMAL_AUDIO_RECT := Rect2(46.0, 100.0, 176.0, 66.0)
const SLOW_AUDIO_RECT := Rect2(242.0, 100.0, 176.0, 66.0)

var current_view_model := VocabularyViewModel.new()
var back_button: V6Button
var search_input: LineEdit
var filter_panel: PanelContainer
var filter_buttons: Dictionary = {}
var vocabulary_list: ScrollContainer
var vocabulary_list_stack: VBoxContainer
var vocabulary_buttons: Dictionary = {}
var list_state_panel: V6StatePanel
var detail_panel: PanelContainer
var detail_kana: Label
var detail_word: Label
var detail_meaning: Label
var detail_status: Label
var example_label: Label
var translation_label: Label
var voice_status_label: Label
var normal_audio_button: V6Button
var slow_audio_button: V6Button
var queue_review_button: V6Button
var familiarity_button: V6Button
var review_summary_label: Label
var start_review_button: V6Button
var input_lock: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top_navigation()
	_build_filters()
	_build_list()
	_build_detail()
	_build_review_summary()
	_build_input_lock()
	apply_view_model(current_view_model)


func apply_view_model(view_model: VocabularyViewModel) -> void:
	current_view_model = view_model
	if search_input == null:
		return
	if search_input.text != view_model.search_query:
		search_input.text = view_model.search_query
	for filter_id: Variant in filter_buttons:
		var filter_button := filter_buttons[filter_id] as V6Button
		filter_button.button_pressed = (
			StringName(filter_id) == view_model.active_filter
		)
		filter_button.disabled = (
			view_model.input_locked
			or view_model.state == &"LOADING"
		)
	if _word_ids_changed(view_model.words):
		_rebuild_word_buttons(view_model.words)
	for word_id: Variant in vocabulary_buttons:
		var word_button := vocabulary_buttons[word_id] as V6Button
		word_button.button_pressed = (
			StringName(word_id) == view_model.selected_word_id
		)
		word_button.disabled = (
			view_model.input_locked
			or view_model.state != &"NORMAL"
		)
	_apply_detail(view_model)
	_apply_state(view_model)
	back_button.disabled = view_model.input_locked
	search_input.editable = (
		not view_model.input_locked
		and view_model.state != &"LOADING"
	)
	start_review_button.disabled = (
		view_model.input_locked
		or view_model.state == &"LOADING"
	)
	input_lock.visible = view_model.input_locked
	_configure_focus()


func focus_default() -> void:
	if not search_input.editable:
		back_button.grab_focus()
		return
	search_input.grab_focus()


func _build_top_navigation() -> void:
	var top := _panel(
		"TopNavigationBar",
		TOP_RECT,
		Color(DesignTokens.BACKGROUND_SECONDARY, 0.98),
		Color(DesignTokens.TEXT_PRIMARY, 0.14),
		0,
		0
	)
	add_child(top)
	var content := Control.new()
	content.name = "TopNavigationContent"
	top.add_child(content)
	UIFactory.place(content, Vector2.ZERO, TOP_RECT.size)
	back_button = V6Button.new()
	back_button.name = "BackButton"
	back_button.text = "←  返回"
	back_button.visual_style = V6Button.VisualStyle.SECONDARY
	back_button.pressed.connect(func() -> void: back_requested.emit())
	content.add_child(back_button)
	UIFactory.place(
		back_button,
		Vector2(24.0, 16.0),
		Vector2(176.0, 64.0)
	)
	var heading := _label(
		"单词书",
		DesignTokens.FONT_H2,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	heading.name = "VocabularyHeading"
	content.add_child(heading)
	UIFactory.place(
		heading,
		Vector2(232.0, 16.0),
		Vector2(420.0, 64.0)
	)
	search_input = LineEdit.new()
	search_input.name = "SearchInput"
	search_input.placeholder_text = "搜索假名、汉字或释义"
	search_input.add_theme_font_size_override(
		&"font_size",
		DesignTokens.FONT_SMALL
	)
	search_input.add_theme_stylebox_override(
		&"normal",
		DesignTokens.make_style_box(
			Color(DesignTokens.BACKGROUND_PRIMARY, 0.86),
			DesignTokens.RADIUS_MEDIUM,
			Color(DesignTokens.ACCENT_CYAN, 0.34),
			1,
			DesignTokens.SPACE_S
		)
	)
	search_input.text_changed.connect(
		func(value: String) -> void: search_changed.emit(value)
	)
	content.add_child(search_input)
	UIFactory.place(
		search_input,
		Vector2(944.0, 16.0),
		Vector2(690.0, 64.0)
	)
	var hint := _label(
		"筛选与搜索会自动保留",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content.add_child(hint)
	UIFactory.place(
		hint,
		Vector2(1650.0, 16.0),
		Vector2(238.0, 64.0)
	)


func _build_filters() -> void:
	filter_panel = _panel(
		"FilterPanel",
		FILTER_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.ACCENT_PURPLE, 0.34),
		DesignTokens.RADIUS_LARGE,
		DesignTokens.SPACE_S
	)
	add_child(filter_panel)
	var stack := VBoxContainer.new()
	stack.name = "FilterList"
	stack.add_theme_constant_override(&"separation", 12)
	filter_panel.add_child(stack)
	var title := _label(
		"筛选",
		DesignTokens.FONT_H3,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	title.custom_minimum_size.y = 52.0
	stack.add_child(title)
	for filter: Dictionary in VocabularyController.FILTERS:
		var filter_id := StringName(filter.get("id", &"all"))
		var button := V6Button.new()
		button.name = "Filter_%s" % str(filter_id)
		button.text = "%s  %s" % [
			str(filter.get("symbol", "◇")),
			str(filter.get("label", "筛选")),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(
			_on_filter_pressed.bind(filter_id)
		)
		stack.add_child(button)
		button.custom_minimum_size = Vector2(250.0, 96.0)
		filter_buttons[filter_id] = button


func _build_list() -> void:
	var background := _panel(
		"VocabularyListPanel",
		LIST_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.TEXT_PRIMARY, 0.12),
		DesignTokens.RADIUS_LARGE,
		DesignTokens.SPACE_XS
	)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	vocabulary_list = ScrollContainer.new()
	vocabulary_list.name = "VocabularyList"
	vocabulary_list.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)
	vocabulary_list.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)
	add_child(vocabulary_list)
	UIFactory.place(
		vocabulary_list,
		LIST_RECT.position,
		LIST_RECT.size
	)
	vocabulary_list_stack = VBoxContainer.new()
	vocabulary_list_stack.name = "VocabularyListContent"
	vocabulary_list_stack.custom_minimum_size.x = 636.0
	vocabulary_list_stack.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	vocabulary_list_stack.add_theme_constant_override(
		&"separation",
		12
	)
	vocabulary_list.add_child(vocabulary_list_stack)
	list_state_panel = V6StatePanel.new()
	list_state_panel.name = "VocabularyListState"
	list_state_panel.z_index = 15
	list_state_panel.visible = false
	add_child(list_state_panel)
	UIFactory.place(
		list_state_panel,
		LIST_RECT.position,
		LIST_RECT.size
	)


func _build_detail() -> void:
	detail_panel = _panel(
		"VocabularyDetail",
		DETAIL_RECT,
		Color(DesignTokens.PANEL_SECONDARY, 0.96),
		Color(DesignTokens.ACCENT_CYAN, 0.40),
		DesignTokens.RADIUS_LARGE,
		0
	)
	add_child(detail_panel)
	var content := Control.new()
	content.name = "VocabularyDetailContent"
	detail_panel.add_child(content)
	UIFactory.place(content, Vector2.ZERO, DETAIL_RECT.size)
	detail_kana = _label(
		"",
		54,
		DesignTokens.ACCENT_CYAN,
		true
	)
	detail_kana.name = "DetailKana"
	content.add_child(detail_kana)
	UIFactory.place(
		detail_kana,
		Vector2(46.0, 18.0),
		Vector2(360.0, 72.0)
	)
	detail_word = _label(
		"",
		36,
		DesignTokens.TEXT_PRIMARY,
		true
	)
	detail_word.name = "DetailWord"
	content.add_child(detail_word)
	UIFactory.place(
		detail_word,
		Vector2(450.0, 20.0),
		Vector2(352.0, 64.0)
	)
	normal_audio_button = V6Button.new()
	normal_audio_button.name = "PlayNormalButton"
	normal_audio_button.text = "▶  标准音"
	normal_audio_button.pressed.connect(
		func() -> void: audio_requested.emit(false)
	)
	content.add_child(normal_audio_button)
	UIFactory.place(
		normal_audio_button,
		NORMAL_AUDIO_RECT.position,
		NORMAL_AUDIO_RECT.size
	)
	slow_audio_button = V6Button.new()
	slow_audio_button.name = "PlaySlowButton"
	slow_audio_button.text = "◷  慢速音"
	slow_audio_button.visual_style = V6Button.VisualStyle.SECONDARY
	slow_audio_button.pressed.connect(
		func() -> void: audio_requested.emit(true)
	)
	content.add_child(slow_audio_button)
	UIFactory.place(
		slow_audio_button,
		SLOW_AUDIO_RECT.position,
		SLOW_AUDIO_RECT.size
	)
	voice_status_label = _label(
		"◇  语音待命",
		DesignTokens.FONT_CAPTION,
		DesignTokens.TEXT_SECONDARY
	)
	voice_status_label.name = "VoiceStatusLabel"
	content.add_child(voice_status_label)
	UIFactory.place(
		voice_status_label,
		Vector2(438.0, 100.0),
		Vector2(360.0, 66.0)
	)
	detail_meaning = _label(
		"",
		DesignTokens.FONT_BODY,
		DesignTokens.TEXT_PRIMARY
	)
	detail_meaning.name = "DetailMeaning"
	content.add_child(detail_meaning)
	UIFactory.place(
		detail_meaning,
		Vector2(46.0, 190.0),
		Vector2(752.0, 56.0)
	)
	detail_status = _label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD,
		true
	)
	detail_status.name = "DetailStatus"
	content.add_child(detail_status)
	UIFactory.place(
		detail_status,
		Vector2(46.0, 246.0),
		Vector2(752.0, 46.0)
	)
	var example_title := _label(
		"例句",
		DesignTokens.FONT_SMALL,
		DesignTokens.ACCENT_GOLD,
		true
	)
	content.add_child(example_title)
	UIFactory.place(
		example_title,
		Vector2(46.0, 308.0),
		Vector2(752.0, 40.0)
	)
	example_label = _label(
		"",
		DesignTokens.FONT_BODY,
		DesignTokens.TEXT_PRIMARY
	)
	example_label.name = "DetailExample"
	content.add_child(example_label)
	UIFactory.place(
		example_label,
		Vector2(46.0, 348.0),
		Vector2(752.0, 68.0)
	)
	translation_label = _label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	translation_label.name = "DetailTranslation"
	content.add_child(translation_label)
	UIFactory.place(
		translation_label,
		Vector2(46.0, 416.0),
		Vector2(752.0, 60.0)
	)
	queue_review_button = V6Button.new()
	queue_review_button.name = "QueueReviewButton"
	queue_review_button.text = "加入今日复习"
	queue_review_button.pressed.connect(
		func() -> void: queue_review_requested.emit()
	)
	content.add_child(queue_review_button)
	UIFactory.place(
		queue_review_button,
		Vector2(46.0, 520.0),
		Vector2(356.0, 76.0)
	)
	familiarity_button = V6Button.new()
	familiarity_button.name = "FamiliarityButton"
	familiarity_button.text = "标记熟悉"
	familiarity_button.visual_style = V6Button.VisualStyle.SECONDARY
	familiarity_button.pressed.connect(
		func() -> void: familiarity_requested.emit()
	)
	content.add_child(familiarity_button)
	UIFactory.place(
		familiarity_button,
		Vector2(442.0, 520.0),
		Vector2(356.0, 76.0)
	)


func _build_review_summary() -> void:
	var summary := _panel(
		"TodayReviewSummary",
		REVIEW_RECT,
		Color(DesignTokens.PANEL_PRIMARY, 0.94),
		Color(DesignTokens.ACCENT_GOLD, 0.40),
		DesignTokens.RADIUS_LARGE,
		0
	)
	add_child(summary)
	var content := Control.new()
	summary.add_child(content)
	UIFactory.place(content, Vector2.ZERO, REVIEW_RECT.size)
	var title := _label(
		"今日复习",
		DesignTokens.FONT_H3,
		DesignTokens.ACCENT_GOLD,
		true
	)
	content.add_child(title)
	UIFactory.place(
		title,
		Vector2(32.0, 24.0),
		Vector2(420.0, 50.0)
	)
	review_summary_label = _label(
		"",
		DesignTokens.FONT_SMALL,
		DesignTokens.TEXT_SECONDARY
	)
	review_summary_label.name = "ReviewSummaryLabel"
	content.add_child(review_summary_label)
	UIFactory.place(
		review_summary_label,
		Vector2(32.0, 82.0),
		Vector2(430.0, 54.0)
	)
	start_review_button = V6Button.new()
	start_review_button.name = "StartReviewButton"
	start_review_button.text = "开始复习  →"
	start_review_button.pressed.connect(
		func() -> void: start_review_requested.emit()
	)
	content.add_child(start_review_button)
	UIFactory.place(
		start_review_button,
		Vector2(506.0, 49.0),
		Vector2(316.0, 76.0)
	)


func _build_input_lock() -> void:
	input_lock = Control.new()
	input_lock.name = "VocabularyInputLock"
	input_lock.z_index = 100
	input_lock.mouse_filter = Control.MOUSE_FILTER_STOP
	input_lock.visible = false
	add_child(input_lock)
	UIFactory.place(
		input_lock,
		Vector2(-48.0, -32.0),
		Vector2(1920.0, 1080.0)
	)


func _rebuild_word_buttons(words: Array[Dictionary]) -> void:
	for child: Node in vocabulary_list_stack.get_children():
		child.queue_free()
	vocabulary_buttons.clear()
	for word: Dictionary in words:
		var word_id := StringName(word.get("id", &""))
		var button := V6Button.new()
		button.name = "VocabularyItem_%s" % str(word_id)
		button.text = "%s　%s　%s\n%s　·　掌握 %d%%" % [
			str(word.get("kana", "")),
			str(word.get("word", "")),
			str(word.get("meaning", "")),
			str(word.get("status", "")),
			int(word.get("mastery", 0)),
		]
		button.visual_style = V6Button.VisualStyle.SECONDARY
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(
			_on_word_pressed.bind(word_id)
		)
		vocabulary_list_stack.add_child(button)
		button.custom_minimum_size = Vector2(636.0, 112.0)
		vocabulary_buttons[word_id] = button


func _apply_detail(view_model: VocabularyViewModel) -> void:
	var word := view_model.selected_word
	var has_word := not word.is_empty()
	detail_panel.visible = has_word
	if not has_word:
		return
	detail_kana.text = str(word.get("kana", ""))
	detail_word.text = str(word.get("word", ""))
	detail_meaning.text = "释义 · %s" % str(
		word.get("meaning", "")
	)
	detail_status.text = "%s　·　掌握 %d%%" % [
		str(word.get("status", "")),
		int(word.get("mastery", 0)),
	]
	example_label.text = str(word.get("example", ""))
	translation_label.text = str(word.get("translation", ""))
	familiarity_button.text = (
		"已标记熟悉"
		if bool(word.get("familiar", false))
		else "标记熟悉"
	)
	var audio_disabled := (
		view_model.input_locked
		or view_model.voice_playing
	)
	normal_audio_button.disabled = audio_disabled
	slow_audio_button.disabled = audio_disabled
	queue_review_button.disabled = view_model.input_locked
	familiarity_button.disabled = view_model.input_locked
	if view_model.voice_playing:
		voice_status_label.text = (
			"●  正在播放慢速音"
			if view_model.voice_slow
			else "●  正在播放标准音"
		)
		voice_status_label.add_theme_color_override(
			&"font_color",
			DesignTokens.ACCENT_CYAN
		)
	else:
		voice_status_label.text = "◇  语音待命"
		voice_status_label.add_theme_color_override(
			&"font_color",
			DesignTokens.TEXT_SECONDARY
		)
	var summary := view_model.review_summary
	review_summary_label.text = "到期 %d　·　新词 %d　·　易错 %d" % [
		int(summary.get("due", 0)),
		int(summary.get("new", 0)),
		int(summary.get("mistake", 0)),
	]


func _apply_state(view_model: VocabularyViewModel) -> void:
	list_state_panel.visible = view_model.state in [
		&"LOADING",
		&"EMPTY",
	]
	vocabulary_list.visible = view_model.state == &"NORMAL"
	if view_model.state == &"LOADING":
		list_state_panel.set_state(
			V6StatePanel.ViewState.LOADING,
			view_model.status_message
		)
	elif view_model.state == &"EMPTY":
		list_state_panel.set_state(
			V6StatePanel.ViewState.EMPTY,
			view_model.status_message
		)


func _word_ids_changed(words: Array[Dictionary]) -> bool:
	if words.size() != vocabulary_buttons.size():
		return true
	for word: Dictionary in words:
		if not vocabulary_buttons.has(
			StringName(word.get("id", &""))
		):
			return true
	return false


func _configure_focus() -> void:
	back_button.focus_neighbor_right = back_button.get_path_to(
		search_input
	)
	if not vocabulary_buttons.is_empty():
		var buttons: Array = vocabulary_buttons.values()
		for index: int in range(buttons.size()):
			var button := buttons[index] as V6Button
			var previous := buttons[maxi(index - 1, 0)] as V6Button
			var next := buttons[
				mini(index + 1, buttons.size() - 1)
			] as V6Button
			button.focus_neighbor_top = button.get_path_to(previous)
			button.focus_neighbor_bottom = button.get_path_to(next)
			button.focus_neighbor_left = button.get_path_to(
				filter_buttons[current_view_model.active_filter]
				as V6Button
			)
			button.focus_neighbor_right = button.get_path_to(
				normal_audio_button
			)
	normal_audio_button.focus_neighbor_right = (
		normal_audio_button.get_path_to(slow_audio_button)
	)
	slow_audio_button.focus_neighbor_left = (
		slow_audio_button.get_path_to(normal_audio_button)
	)


func _panel(
	node_name: String,
	rect: Rect2,
	fill: Color,
	border: Color,
	radius: int,
	padding: int
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.add_theme_stylebox_override(
		&"panel",
		DesignTokens.make_style_box(
			fill,
			radius,
			border,
			1,
			padding
		)
	)
	UIFactory.place(panel, rect.position, rect.size)
	return panel


func _label(
	text_value: String,
	font_size: int,
	color: Color,
	bold: bool = false
) -> Label:
	var label := UIFactory.label(
		text_value,
		font_size,
		color,
		&"bold" if bold else &"normal"
	)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _on_filter_pressed(filter_id: StringName) -> void:
	filter_changed.emit(filter_id)


func _on_word_pressed(word_id: StringName) -> void:
	vocabulary_selected.emit(word_id)
