extends Control

const C11_SCENE := preload(
	"res://features/story/scenes/seion/c11.tscn"
)
const C12_SCENE := preload(
	"res://features/story/scenes/voiced/c12.tscn"
)
const E00_SCENE := preload(
	"res://features/story/scenes/voiced/e00.tscn"
)

var failures: Array[String] = []
var frameworks: Array[VoicedChapterFrameworkData] = []


func _ready() -> void:
	_check_loader_and_scenes()
	_check_deletion_state()
	_check_rejected_documents()
	_check_combined_controllers()
	_check_catalog()
	await _check_rendered_screens()
	_finish()


func _check_loader_and_scenes() -> void:
	var payload := VoicedChapterFrameworkLoader.new().load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N14 众声篇框架加载失败：%s"
		% [payload.get("errors", [])]
	)
	frameworks = _frameworks(payload.get("frameworks", []))
	_expect(frameworks.size() == 6, "众声篇框架数量不是 6")
	var ids: Array[StringName] = []
	for index: int in range(frameworks.size()):
		var framework := frameworks[index]
		ids.append(framework.chapter_id)
		var expected_previous: StringName = (
			&"C11"
			if index == 0
			else VoicedChapterFrameworkLoader.EXPECTED_IDS[
				index - 1
			]
		)
		var expected_next: StringName = (
			VoicedChapterFrameworkLoader.EXPECTED_IDS[
				index + 1
			]
			if index + 1
			< VoicedChapterFrameworkLoader.EXPECTED_IDS.size()
			else &""
		)
		_expect(
			framework.previous_chapter_id == expected_previous
			and framework.next_chapter_id == expected_next,
			"%s 前后导航不连续" % framework.chapter_id
		)
		_expect(
			framework.validation_errors().is_empty(),
			"%s 未通过众声篇模型校验" % framework.chapter_id
		)
		var scene := load(framework.scene_path) as PackedScene
		_expect(
			scene != null,
			"%s PackedScene 无法加载" % framework.chapter_id
		)
		if scene == null:
			continue
		var instance := scene.instantiate()
		_expect(
			instance is ChapterFrameworkScreen
			and (instance as ChapterFrameworkScreen).chapter_id
			== framework.chapter_id,
			"%s 场景类型或导出 ID 错误" % framework.chapter_id
		)
		instance.free()
	_expect(
		ids == VoicedChapterFrameworkLoader.EXPECTED_IDS,
		"众声篇框架顺序错误：%s" % [ids]
	)
	_expect(
		frameworks[0].voiced_kana
		== PackedStringArray(["が", "ぎ", "ぐ", "げ", "ご"])
		and frameworks[1].voiced_kana
		== PackedStringArray(["ざ", "じ", "ず", "ぜ", "ぞ"])
		and frameworks[2].voiced_kana
		== PackedStringArray(["だ", "ぢ", "づ", "で", "ど"])
		and frameworks[3].voiced_kana.has("ば")
		and frameworks[3].voiced_kana.has("ぱ")
		and frameworks[4].voicing_stage == &"COMPREHENSIVE"
		and frameworks[5].voicing_stage == &"SENTENCE_REVIEW",
		"が/ざ/だ/ばぱ/综合/尾声浊音顺序错误"
	)


func _check_deletion_state() -> void:
	if frameworks.size() != 6:
		return
	var expected_system_states: Array[StringName] = [
		&"THREATENED",
		&"THREATENED",
		&"DELETING",
		&"DELETING",
		&"DELETING",
		&"RESTORED",
	]
	for index: int in range(frameworks.size()):
		var state := frameworks[index].deletion_state
		_expect(
			state != null
			and state.system_state == expected_system_states[index],
			"%s 白钟系统状态错误"
			% frameworks[index].chapter_id
		)
		if state == null:
			continue
		var dictionary := state.to_dictionary()
		for field: StringName in (
			GlobalDeletionState.FORBIDDEN_RECORD_FIELDS
		):
			_expect(
				not dictionary.has(field),
				"N14 提前包含 N15 具体失败记录字段 %s"
				% field
			)
	var c16 := frameworks[4].deletion_state
	for target_id: StringName in GlobalDeletionState.TARGET_IDS:
		_expect(
			c16.is_deleted(target_id),
			"C16 起点没有删除类别 %s" % target_id
		)
	var epilogue := frameworks[5].deletion_state
	for target_id: StringName in GlobalDeletionState.TARGET_IDS:
		_expect(
			epilogue.status(target_id) == &"RESTORED",
			"E00 没有恢复类别 %s" % target_id
		)


func _check_rejected_documents() -> void:
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(
			VoicedChapterFrameworkLoader.DATA_PATH
		)
	)
	_expect(
		parse_error == OK and parser.data is Array,
		"无法读取 N14 异常数据测试基线"
	)
	if parse_error != OK or not parser.data is Array:
		return
	var loader := VoicedChapterFrameworkLoader.new()
	var source := parser.data as Array
	var record_leak := source.duplicate(true)
	var deletion := (
		(record_leak[2] as Dictionary)[
			"white_bell_deletion"
		] as Dictionary
	)
	deletion["failure_record_ids"] = ["NOT_ALLOWED_IN_N14"]
	_expect(
		_errors_contain(
			loader.validate_document(record_leak),
			"不得提前配置 N15"
		),
		"N14 没有拒绝具体失败记录字段"
	)
	var wrong_order := source.duplicate(true)
	var first: Variant = wrong_order[0]
	wrong_order[0] = wrong_order[1]
	wrong_order[1] = first
	_expect(
		_errors_contain(
			loader.validate_document(wrong_order),
			"顺序必须"
		),
		"众声篇乱序未被 Loader 拒绝"
	)
	var invalid_target := source.duplicate(true)
	var c12_deletion := (
		(invalid_target[0] as Dictionary)[
			"white_bell_deletion"
		] as Dictionary
	)
	var targets := c12_deletion["target_states"] as Dictionary
	targets["UNKNOWN"] = "DELETED"
	_expect(
		_errors_contain(
			loader.validate_document(invalid_target),
			"未知白钟删除目标"
		),
		"未知白钟删除类别未被 Loader 拒绝"
	)
	var early_restore := source.duplicate(true)
	var c15_deletion := (
		(early_restore[3] as Dictionary)[
			"white_bell_deletion"
		] as Dictionary
	)
	var c15_targets := (
		c15_deletion["target_states"] as Dictionary
	)
	c15_targets["FAILURE_RECORDS"] = "RESTORED"
	_expect(
		_errors_contain(
			loader.validate_document(early_restore),
			"不得无来源恢复"
		),
		"终局前恢复删除类别未被 Loader 拒绝"
	)


func _check_combined_controllers() -> void:
	var c11 := ChapterFrameworkController.new(
		{"chapter_id": &"C11"},
		&"C11"
	)
	_expect(
		c11.current_view_model.state == &"NORMAL"
		and c11.current_view_model.chapter.get("next_id", &"")
		== &"C12",
		"C11 没有连接到众声篇 C12"
	)
	var routes: Array[Dictionary] = []
	c11.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			routes.append(
				{
					"route": route,
					"payload": payload.duplicate(true),
				}
			)
	)
	c11.request_next()
	_expect(
		routes.size() == 1
		and (
			routes[0].get("payload", {}) as Dictionary
		).get("chapter_id", &"") == &"C12"
		and str(
			(
				routes[0].get("payload", {}) as Dictionary
			).get("scene_path", "")
		).contains("/voiced/c12.tscn"),
		"C11→C12 没有发出众声篇场景载荷"
	)
	var c12 := ChapterFrameworkController.new(
		{"chapter_id": &"C12"},
		&"C12"
	)
	var chapter := c12.current_view_model.chapter
	_expect(
		c12.current_view_model.state == &"NORMAL"
		and chapter.get("release_arc", &"") == &"众声篇"
		and bool(chapter.get("voiced_framework_configured", false))
		and chapter.get("previous_id", &"") == &"C11"
		and chapter.get("next_id", &"") == &"C13",
		"C12 Controller 没有发布众声篇、浊音与跨篇导航"
	)
	var e00 := ChapterFrameworkController.new(
		{"chapter_id": &"E00"},
		&"E00"
	)
	_expect(
		e00.current_view_model.state == &"NORMAL"
		and not bool(
			e00.current_view_model.chapter.get(
				"encounter_configured",
				true
			)
		)
		and e00.current_view_model.chapter.get("next_id", &"X")
		== &"",
		"E00 没有保持无遭遇终点状态"
	)


func _check_catalog() -> void:
	var c12_index := 13
	var controller := ChapterSelectController.new({}, c12_index)
	var view_model := controller.current_view_model
	_expect(
		view_model.chapters.size() == 19
		and view_model.selected_chapter.get("id", &"") == &"C12"
		and str(
			view_model.selected_chapter.get("region", "")
		).begins_with("众声篇"),
		"章节目录没有生成 19 条入口或正确选中 C12"
	)
	var routes: Array[Dictionary] = []
	controller.navigation_requested.connect(
		func(route: StringName, payload: Dictionary) -> void:
			routes.append(
				{
					"route": route,
					"payload": payload.duplicate(true),
				}
			)
	)
	controller.request_enter_selected()
	_expect(
		routes.size() == 1
		and routes[0].get("route", &"") == &"seion_chapter"
		and (
			routes[0].get("payload", {}) as Dictionary
		).get("chapter_id", &"") == &"C12",
		"章节目录没有发出 C12 框架导航"
	)
	var epilogue := ChapterSelectController.new({}, 18)
	_expect(
		epilogue.current_view_model.selected_chapter.get(
			"id",
			&""
		) == &"E00",
		"章节目录尾项不是 E00"
	)


func _check_rendered_screens() -> void:
	var c12 := C12_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(c12)
	await _settle()
	_expect(
		c12.controller.current_view_model.state == &"NORMAL"
		and c12.view.title_label.text == "第十二章 影子也有声音"
		and c12.view.chapter_id_label.text.contains("众声篇")
		and c12.view.learning_label.text.contains(
			"が・ぎ・ぐ・げ・ご"
		)
		and c12.view.voiced_status_panel.visible
		and c12.view.voiced_status_label.text.contains(
			"VOICED_SOUND:THREATENED"
		)
		and c12.view.voiced_status_label is Label,
		"C12 没有用真实文本节点渲染浊音与白钟状态"
	)
	_expect(
		not c12.view.previous_button.disabled
		and c12.view.previous_button.text.contains("C11")
		and not c12.view.next_button.disabled
		and c12.view.next_button.text.contains("C13"),
		"C12 跨篇相邻导航状态错误"
	)
	c12.queue_free()
	await get_tree().process_frame
	var e00 := E00_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(e00)
	await _settle()
	_expect(
		e00.controller.current_view_model.state == &"NORMAL"
		and e00.view.title_label.text == "尾声 还会再见"
		and e00.view.voiced_status_label.text.contains("RESTORED")
		and e00.view.next_button.disabled
		and not e00.view.previous_button.disabled,
		"E00 没有渲染恢复状态或终点导航"
	)
	e00.queue_free()
	await get_tree().process_frame
	var c11 := C11_SCENE.instantiate() as ChapterFrameworkScreen
	add_child(c11)
	await _settle()
	_expect(
		not c11.view.next_button.disabled
		and c11.view.next_button.text.contains("C12"),
		"C11 实际页面没有开放 C12 下一章"
	)
	c11.queue_free()
	await get_tree().process_frame


func _frameworks(
	value: Variant
) -> Array[VoicedChapterFrameworkData]:
	var result: Array[VoicedChapterFrameworkData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is VoicedChapterFrameworkData:
				result.append(
					entry as VoicedChapterFrameworkData
				)
	return result


func _errors_contain(
	errors: Array[String],
	fragment: String
) -> bool:
	for error: String in errors:
		if error.contains(fragment):
			return true
	return false


func _settle() -> void:
	for _frame: int in range(5):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N14_VOICED_CHAPTER_FRAMEWORK_OK: "
			+ "6 scenes, voiced data, deletion state"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
