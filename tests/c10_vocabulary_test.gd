extends Control

const VOCABULARY_SCENE := preload(
	"res://features/vocabulary/vocabulary_screen.tscn"
)

const EXPECTED_RECTS: Dictionary = {
	"TopNavigationBar": Rect2(0.0, 0.0, 1920.0, 96.0),
	"FilterPanel": Rect2(34.0, 122.0, 282.0, 842.0),
	"VocabularyList": Rect2(336.0, 122.0, 660.0, 842.0),
	"VocabularyDetail": Rect2(1018.0, 122.0, 854.0, 640.0),
	"PlayNormalButton": Rect2(1064.0, 222.0, 176.0, 66.0),
	"PlaySlowButton": Rect2(1260.0, 222.0, 176.0, 66.0),
	"TodayReviewSummary": Rect2(1018.0, 790.0, 854.0, 174.0),
}

var failures: Array[String] = []
var routes: Array[Dictionary] = []
var toasts: Array[Dictionary] = []
var screen: Control


func _ready() -> void:
	AudioService.stop_voice()
	screen = VOCABULARY_SCENE.instantiate()
	screen.set_meta(
		"route_payload",
		{
			"filter_id": &"due",
			"search_query": "",
		}
	)
	screen.navigate_requested.connect(_on_navigation_requested)
	screen.toast_requested.connect(_on_toast_requested)
	add_child(screen)
	await _settle()

	_check_layout_and_restore()
	await _check_filter_search_and_detail()
	await _check_voice_exclusion()
	_check_loading_and_empty()
	_check_filter_payload_restore()
	await _check_review_navigation()
	AudioService.stop_voice()
	_finish()


func _check_layout_and_restore() -> void:
	for node_name: String in EXPECTED_RECTS:
		var control := screen.find_child(
			node_name,
			true,
			false
		) as Control
		_expect(control != null, "缺少单词书节点：%s" % node_name)
		if control == null:
			continue
		var expected: Rect2 = EXPECTED_RECTS[node_name]
		var actual := control.get_global_rect()
		var error := maxf(
			actual.position.distance_to(expected.position),
			actual.size.distance_to(expected.size)
		)
		_expect(
			error <= 8.0,
			"%s 坐标误差 %.2fpx，期望 %s，实际 %s"
			% [node_name, error, expected, actual]
		)
	_expect(screen.view is VocabularyView, "单词书缺少 View")
	_expect(
		screen.controller is VocabularyController,
		"单词书缺少 Controller"
	)
	var view_model: VocabularyViewModel = (
		screen.controller.current_view_model
	)
	_expect(
		view_model.active_filter == &"due"
		and not view_model.words.is_empty(),
		"路由 Payload 没有恢复到期筛选"
	)
	for word: Dictionary in view_model.words:
		_expect(
			bool(word.get("due", false)),
			"到期筛选混入非到期词条"
		)


func _check_filter_search_and_detail() -> void:
	var view: VocabularyView = screen.view
	await _click_control(
		view.filter_buttons[&"all"] as V6Button,
		"Filter_all"
	)
	await get_tree().process_frame
	_expect(
		screen.controller.current_view_model.words.size()
		== VocabularyController.DEFAULT_WORDS.size(),
		"全部词汇筛选没有恢复完整 Mock"
	)
	var bar := view.vocabulary_list.get_v_scroll_bar()
	_expect(
		bar.max_value > bar.page,
		"完整词表没有形成可滚动内容"
	)
	view.search_input.text = "风"
	view.search_input.text_changed.emit("风")
	await get_tree().process_frame
	var searched: VocabularyViewModel = (
		screen.controller.current_view_model
	)
	_expect(
		searched.words.size() == 1
		and StringName(searched.selected_word.get("id", &""))
		== &"kaze"
		and view.detail_word.text == "風",
		"搜索没有同源刷新列表与详情"
	)
	view.search_input.text = ""
	view.search_input.text_changed.emit("")
	await get_tree().process_frame
	var sound_button := view.vocabulary_buttons[
		&"oto"
	] as V6Button
	await _click_control(sound_button, "VocabularyItem_oto")
	_expect(
		StringName(
			screen.controller.current_view_model.selected_word.get(
				"id",
				&""
			)
		) == &"oto"
		and view.detail_kana.text == "おと"
		and view.detail_meaning.text.contains("声音"),
		"词条选择没有同源刷新详情"
	)


func _check_voice_exclusion() -> void:
	var view: VocabularyView = screen.view
	await _click_control(
		view.normal_audio_button,
		"PlayNormalButton"
	)
	_expect(
		not AudioService._timer.is_stopped()
		and AudioService._active_key == &"oto",
		"标准音没有进入单实例 AudioService"
	)
	_expect(
		view.slow_audio_button.disabled
		and view.voice_status_label.text.contains("标准音"),
		"播放期间没有禁用第二路语音或显示状态"
	)
	var toast_count := toasts.size()
	screen.controller.request_audio(true)
	_expect(
		AudioService._active_key == &"oto"
		and toasts.size() == toast_count + 1
		and str(toasts.back().get("message", "")).contains("正在播放"),
		"慢速请求没有被互斥语音状态拒绝"
	)
	AudioService.stop_voice()
	await get_tree().process_frame
	_expect(
		not view.normal_audio_button.disabled
		and not view.slow_audio_button.disabled
		and view.voice_status_label.text.contains("待命"),
		"语音结束后按钮状态没有恢复"
	)


func _check_loading_and_empty() -> void:
	var view: VocabularyView = screen.view
	screen.controller.set_loading(true)
	_expect(
		view.list_state_panel.visible
		and view.list_state_panel.view_state
		== V6StatePanel.ViewState.LOADING,
		"加载态没有使用统一状态组件"
	)
	screen.controller.set_loading(false)
	screen.controller.set_search_query("不存在的回声")
	_expect(
		screen.controller.current_view_model.state == &"EMPTY"
		and view.list_state_panel.visible
		and view.list_state_panel.view_state
		== V6StatePanel.ViewState.EMPTY
		and not view.detail_panel.visible,
		"无结果时没有呈现可恢复空态"
	)
	screen.controller.set_search_query("")
	_expect(
		screen.controller.current_view_model.state == &"NORMAL"
		and view.vocabulary_list.visible,
		"清除搜索后没有恢复正常词表"
	)


func _check_filter_payload_restore() -> void:
	screen.controller.select_filter(&"mistake")
	screen.controller.set_search_query("音")
	screen.controller.request_back()
	_expect(
		routes.size() == 1
		and StringName(routes[0].get("route", &"")) == &"back",
		"返回没有发出唯一导航"
	)
	if routes.is_empty():
		return
	var payload: Dictionary = routes[0].get("payload", {})
	var restored := VocabularyController.new(payload)
	_expect(
		restored.current_view_model.active_filter == &"mistake"
		and restored.current_view_model.search_query == "音"
		and not restored.current_view_model.words.is_empty(),
		"筛选与搜索 Payload 不能恢复"
	)
	restored.dispose()
	screen.controller.set_search_query("")


func _check_review_navigation() -> void:
	var view: VocabularyView = screen.view
	await _click_control(
		view.start_review_button,
		"StartReviewButton"
	)
	_expect(
		routes.size() == 2
		and StringName(routes[1].get("route", &"")) == &"battle"
		and bool(
			(routes[1].get("payload", {}) as Dictionary).get(
				"review",
				false
			)
		),
		"开始复习没有进入 Mock 战斗"
	)
	_expect(
		screen.controller.current_view_model.input_locked
		and view.input_lock.visible,
		"复习导航后没有立即锁定输入"
	)
	screen.controller.request_start_review()
	_expect(routes.size() == 2, "输入锁没有阻止重复复习导航")


func _click_control(control: Control, label: String) -> void:
	if control == null:
		failures.append("找不到可点击控件：%s" % label)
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
				label,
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


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _on_navigation_requested(
	route: StringName,
	payload: Dictionary
) -> void:
	routes.append({
		"route": route,
		"payload": payload.duplicate(true),
	})


func _on_toast_requested(
	message: String,
	tone: StringName
) -> void:
	toasts.append({
		"message": message,
		"tone": tone,
	})


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print("C10_VOCABULARY_OK")
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
