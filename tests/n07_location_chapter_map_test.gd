extends Control

var failures: Array[String] = []
var overlay: CommonOverlayLayer


func _ready() -> void:
	_check_location_relations_and_scenes()
	_check_map_controller()
	await _check_map_overlay()
	await _check_placeholder_scene()
	_finish()


func _check_location_relations_and_scenes() -> void:
	var payload := NovelContentLoader.new().load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N07 内容加载失败：%s" % [
			payload.get("errors", []),
		]
	)
	var locations := _locations(payload.get("locations", []))
	var chapters := _chapters(payload.get("chapters", []))
	_expect(locations.size() == 16, "地点数量不是 16")
	_expect(chapters.size() == 19, "章节数量不是 19")
	for chapter: ChapterContentData in chapters:
		_expect(
			not chapter.location_ids.is_empty(),
			"%s 没有关联地点" % chapter.chapter_id
		)
	for location: LocationData in locations:
		_expect(
			not location.chapter_ids.is_empty(),
			"%s 没有关联章节" % location.location_id
		)
		_expect(
			ResourceLoader.exists(
				location.placeholder_scene_path,
				"PackedScene"
			),
			"%s 缺少占位 PackedScene"
			% location.location_id
		)
		var resource := ResourceLoader.load(
			location.placeholder_scene_path,
			"PackedScene"
		)
		_expect(
			resource is PackedScene,
			"%s 占位场景无法加载"
			% location.location_id
		)
		if resource is PackedScene:
			var instance := (
				(resource as PackedScene).instantiate()
			)
			_expect(
				instance is LocationPlaceholderScreen,
				"%s 占位场景根节点类型错误"
				% location.location_id
			)
			if instance is LocationPlaceholderScreen:
				_expect(
					(
						instance
						as LocationPlaceholderScreen
					).location_id == location.location_id,
					"%s 占位场景地点 ID 错误"
					% location.location_id
				)
			instance.free()
	var real_class := _find_location(
		locations,
		&"LOC-REAL-CLASS"
	)
	_expect(
		real_class != null
		and real_class.chapter_ids
		== [&"P00", &"C07", &"C16"],
		"现实教室没有解析 P00/C07/C16 投影入口"
	)
	var library := _find_location(
		locations,
		&"LOC-LIBRARY"
	)
	_expect(
		library != null
		and library.chapter_ids
		== [&"P00", &"C12", &"E00"],
		"旧图书馆没有解析 P00/C12/E00"
	)


func _check_map_controller() -> void:
	var controller := LocationMapController.new(
		{"selected_location_id": &"LOC-LIBRARY"}
	)
	var view_model := controller.current_view_model
	_expect(
		view_model.state == &"NORMAL",
		"地图控制器没有进入 NORMAL"
	)
	_expect(
		view_model.entries.size() == 16,
		"地图控制器没有生成 16 个地点"
	)
	_expect(
		view_model.selected_location_id == &"LOC-LIBRARY"
		and view_model.selected_entry.get("name", "")
		== "旧图书馆",
		"地图默认地点选择错误"
	)
	var requests: Array[Dictionary] = []
	controller.chapter_entry_requested.connect(
		func(payload: Dictionary) -> void:
			requests.append(payload.duplicate(true))
	)
	controller.request_chapter_entry(
		&"LOC-LIBRARY",
		&"E00"
	)
	_expect(
		requests.size() == 1
		and requests[0].get("chapter_id", &"")
		== &"E00"
		and str(requests[0].get("scene_path", ""))
		.ends_with("loc_library.tscn"),
		"合法章节入口没有生成地点导航载荷"
	)
	controller.request_chapter_entry(
		&"LOC-LIBRARY",
		&"C16"
	)
	controller.request_chapter_entry(
		&"LOC-UNKNOWN",
		&"P00"
	)
	_expect(
		requests.size() == 1,
		"控制器接受了地点外章节或未知地点"
	)


func _check_map_overlay() -> void:
	overlay = CommonOverlayLayer.new()
	add_child(overlay)
	await _settle()
	var requests: Array[Dictionary] = []
	overlay.location_entry_requested.connect(
		func(payload: Dictionary) -> void:
			requests.append(payload.duplicate(true))
	)
	overlay.show_modal(
		&"location_map",
		{"selected_location_id": &"LOC-LIBRARY"}
	)
	await _settle()
	_expect(
		overlay.active_modal_kind() == &"location_map",
		"地点地图覆盖层没有打开"
	)
	var view := overlay.location_map_view
	var controller := overlay.location_map_controller
	_expect(view is LocationMapView, "覆盖层缺少地图 View")
	_expect(
		controller is LocationMapController,
		"覆盖层缺少地图 Controller"
	)
	if view == null or controller == null:
		return
	_expect(
		view.location_buttons.size() == 16,
		"地图没有生成 16 个真实地点按钮"
	)
	_expect(
		view.name_label is Label
		and view.name_label.text == "旧图书馆"
		and view.role_label is Label
		and view.role_label.text.contains("双向门")
		and view.chapter_buttons.size() == 3
		and view.chapter_buttons.has(&"E00"),
		"地图没有用真实 Godot 文本和章节按钮渲染地点"
	)
	var real_class_button := view.location_buttons.get(
		&"LOC-REAL-CLASS"
	) as V6Button
	_expect(
		real_class_button != null,
		"地图缺少现实教室按钮"
	)
	if real_class_button != null:
		real_class_button.pressed.emit()
		await get_tree().process_frame
		_expect(
			view.name_label.text == "现实教室"
			and view.chapter_buttons.has(&"C16"),
			"地点选择 Signal 没有刷新多入口"
		)
		var c16_button := view.chapter_buttons.get(
			&"C16"
		) as V6Button
		if c16_button != null:
			c16_button.pressed.emit()
			await get_tree().process_frame
	_expect(
		requests.size() == 1
		and requests[0].get("location_id", &"")
		== &"LOC-REAL-CLASS"
		and requests[0].get("chapter_id", &"")
		== &"C16",
		"多入口地图没有发出已验证导航载荷"
	)
	_expect(
		not overlay.is_modal_open(),
		"选择章节入口后地图没有关闭"
	)


func _check_placeholder_scene() -> void:
	var scene := load(
		"res://features/map/scenes/locations/loc_library.tscn"
	) as PackedScene
	var screen := scene.instantiate() as LocationPlaceholderScreen
	screen.set_meta(
		"route_payload",
		{
			"location_id": &"LOC-LIBRARY",
			"chapter_id": &"E00",
		}
	)
	add_child(screen)
	await _settle()
	_expect(
		screen.controller.current_view_model.state
		== &"NORMAL",
		"地点占位场景没有进入 NORMAL"
	)
	_expect(
		screen.view.location_name_label is Label
		and screen.view.location_name_label.text
		== "旧图书馆"
		and screen.view.chapter_label.text.contains("E00")
		and screen.view.placeholder_label.text.contains(
			"正式章节演出"
		)
		and screen.view.chapter_buttons.size() == 3,
		"地点占位场景没有渲染名称、入口和占位说明"
	)
	screen.queue_free()
	await get_tree().process_frame


func _locations(value: Variant) -> Array[LocationData]:
	var result: Array[LocationData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is LocationData:
				result.append(entry as LocationData)
	return result


func _chapters(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result


func _find_location(
	locations: Array[LocationData],
	location_id: StringName
) -> LocationData:
	for location: LocationData in locations:
		if location.location_id == location_id:
			return location
	return null


func _settle() -> void:
	for _frame: int in range(5):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N07_LOCATION_CHAPTER_MAP_OK: "
			+ "16 locations, 19 chapters, 16 scenes"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
