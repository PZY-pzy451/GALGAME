extends Control

var failures: Array[String] = []


func _ready() -> void:
	_check_loader_and_scenes()
	_check_controller_validation()
	_check_chapter_catalog()
	await _check_rendered_screen()
	_finish()


func _check_loader_and_scenes() -> void:
	var loader := ChapterFrameworkLoader.new()
	var payload := loader.load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N08 框架加载失败：%s" % [
			payload.get("errors", []),
		]
	)
	var frameworks := _frameworks(
		payload.get("frameworks", [])
	)
	_expect(frameworks.size() == 11, "清音篇框架数量不是 11")
	var ids: Array[StringName] = []
	for index: int in range(frameworks.size()):
		var framework := frameworks[index]
		ids.append(framework.chapter_id)
		var expected_previous: StringName = (
			ChapterFrameworkLoader.EXPECTED_IDS[index - 1]
			if index > 0
			else &""
		)
		var expected_next: StringName = (
			ChapterFrameworkLoader.EXPECTED_IDS[index + 1]
			if index + 1
			< ChapterFrameworkLoader.EXPECTED_IDS.size()
			else ChapterFrameworkLoader.NEXT_ARC_ID
		)
		_expect(
			framework.previous_chapter_id
			== expected_previous
			and framework.next_chapter_id == expected_next,
			"%s 前后导航不连续" % framework.chapter_id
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
			instance is ChapterFrameworkScreen,
			"%s 场景根节点类型错误" % framework.chapter_id
		)
		if instance is ChapterFrameworkScreen:
			_expect(
				(instance as ChapterFrameworkScreen).chapter_id
				== framework.chapter_id,
				"%s 场景导出 ID 不一致"
				% framework.chapter_id
			)
		instance.free()
	_expect(
		ids == ChapterFrameworkLoader.EXPECTED_IDS,
		"清音篇框架顺序错误：%s" % [ids]
	)
	_expect(
		ids.size() == 11
		and ids[7] == &"C09"
		and ids[8] == &"C10A"
		and ids[9] == &"C10B"
		and ids[10] == &"C11"
		and frameworks[10].next_chapter_id == &"C12",
		"C09→C10A→C10B→C11→C12 链路错误"
	)


func _check_controller_validation() -> void:
	var controller := ChapterFrameworkController.new(
		{"chapter_id": &"C10A"},
		&"C10A"
	)
	_expect(
		controller.current_view_model.state == &"NORMAL"
		and controller.current_view_model.chapter.get(
			"id",
			&""
		) == &"C10A"
		and controller.current_view_model.chapter.get(
			"next_id",
			&""
		) == &"C10B",
		"C10A Controller 没有加载真实章节与下一章"
	)
	var routes: Array[Dictionary] = []
	controller.navigation_requested.connect(
		func(
			route: StringName,
			payload: Dictionary
		) -> void:
			routes.append(
				{
					"route": route,
					"payload": payload.duplicate(true),
				}
			)
	)
	controller.request_next()
	controller.request_next()
	_expect(
		routes.size() == 1
		and routes[0].get("route", &"")
		== &"seion_chapter"
		and (
			routes[0].get("payload", {})
			as Dictionary
		).get("chapter_id", &"") == &"C10B"
		and controller.is_locked(),
		"相邻导航没有唯一发出 C10B 载荷并锁定输入"
	)
	var mismatch := ChapterFrameworkController.new(
		{"chapter_id": &"C03"},
		&"C02"
	)
	_expect(
		mismatch.current_view_model.state == &"ERROR"
		and mismatch.current_view_model.status_message.contains(
			"不一致"
		),
		"Controller 没有拒绝场景与请求章节不匹配"
	)
	var unknown := ChapterFrameworkController.new(
		{"chapter_id": &"C99"},
		&"C99"
	)
	_expect(
		unknown.current_view_model.state == &"ERROR"
		and unknown.current_view_model.status_message.contains(
			"未知章节框架"
		),
		"Controller 没有拒绝未知章节"
	)


func _check_chapter_catalog() -> void:
	var controller := ChapterSelectController.new({}, 2)
	var view_model := controller.current_view_model
	_expect(
		view_model.chapters.size() == 19,
		"V7 章节目录没有生成 P00、C01 与 17 个框架"
	)
	_expect(
		view_model.selected_chapter.get("id", &"") == &"C02"
		and view_model.selected_chapter.get("status", &"")
		== &"framework"
		and str(
			view_model.selected_chapter.get(
				"description",
				""
			)
		).contains("巨人"),
		"章节目录没有用真实 C02 内容构建框架入口"
	)
	var routes: Array[Dictionary] = []
	controller.navigation_requested.connect(
		func(
			route: StringName,
			payload: Dictionary
		) -> void:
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
		and routes[0].get("route", &"")
		== &"seion_chapter"
		and (
			routes[0].get("payload", {})
			as Dictionary
		).get("chapter_id", &"") == &"C02",
		"章节目录没有发出 C02 框架导航"
	)


func _check_rendered_screen() -> void:
	var scene := load(
		"res://features/story/scenes/seion/c02.tscn"
	) as PackedScene
	var screen := scene.instantiate() as ChapterFrameworkScreen
	add_child(screen)
	await _settle()
	_expect(
		screen.controller.current_view_model.state == &"NORMAL",
		"C02 场景没有进入 NORMAL"
	)
	_expect(
		screen.view.title_label is Label
		and screen.view.title_label.text
		== "第二章 没有嘴的巨人"
		and screen.view.location_label is Label
		and screen.view.location_label.text.contains("起音村河谷")
		and screen.view.core_label.text.contains("山崩")
		and screen.view.goal_label.text.contains("错误时机")
		and screen.view.learning_label.text.contains(
			"い・う・え・お"
		)
		and screen.view.encounter_label.text.contains(
			"无口巨人"
		)
		and screen.view.mock_state_label.text.contains(
			"C02_FRAMEWORK_START"
		),
		"C02 页面没有用真实 Godot 文本节点渲染章节与 Mock"
	)
	_expect(
		screen.view.previous_button.disabled
		and not screen.view.next_button.disabled
		and screen.view.next_button.text.contains("C03"),
		"C02 起点导航状态错误"
	)
	var routes: Array[Dictionary] = []
	screen.navigate_requested.connect(
		func(
			route: StringName,
			payload: Dictionary
		) -> void:
			routes.append(
				{
					"route": route,
					"payload": payload.duplicate(true),
				}
			)
	)
	screen.view.next_button.pressed.emit()
	await get_tree().process_frame
	_expect(
		routes.size() == 1
		and routes[0].get("route", &"")
		== &"seion_chapter"
		and screen.view.input_lock.visible,
		"真实下一章 Signal 没有发出导航或锁定输入"
	)
	screen.queue_free()
	await get_tree().process_frame


func _frameworks(
	value: Variant
) -> Array[ChapterFrameworkData]:
	var result: Array[ChapterFrameworkData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterFrameworkData:
				result.append(entry as ChapterFrameworkData)
	return result


func _settle() -> void:
	for _frame: int in range(5):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N08_SEION_CHAPTER_FRAMEWORK_OK: "
			+ "11 scenes, 19 catalog entries"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
