extends Control

var failures: Array[String] = []
var overlay: CommonOverlayLayer


func _ready() -> void:
	_check_item_relations()
	_check_archive_controller()
	await _check_archive_overlay()
	_finish()


func _check_item_relations() -> void:
	var payload := NovelContentLoader.new().load_all()
	_expect(
		bool(payload.get("ok", false)),
		"N06 内容加载失败：%s" % [
			payload.get("errors", []),
		]
	)
	var items := _items(payload.get("items", []))
	_expect(items.size() == 36, "众声录物品数量不是 36")
	for item: ItemData in items:
		_expect(
			not item.related_chapter_ids.is_empty(),
			"%s 没有来源或关联场景" % item.item_id
		)
		_expect(
			not item.sellable
			and not item.dismantlable
			and not item.extractable,
			"%s 开放了出售、分解或抽取" % item.item_id
		)
	var book := _find_item(items, &"ITM-BOOK")
	_expect(
		book != null
		and book.related_chapter_ids.size() == 19
		and book.related_chapter_ids.front() == &"P00"
		and book.related_chapter_ids.back() == &"E00",
		"白书→众声录没有关联全篇 19 个场景"
	)
	var candy := _find_item(items, &"ITM-CANDY")
	_expect(
		candy != null
		and candy.related_chapter_ids
		== [&"C01", &"C05", &"E00"],
		"圆糖没有关联 C01/C05/E00"
	)
	var crystal := _find_item(items, &"ITM-CRYSTAL")
	_expect(
		crystal != null
		and crystal.related_chapter_ids.size() == 17
		and crystal.related_chapter_ids.front() == &"C02"
		and crystal.related_chapter_ids.back() == &"E00",
		"声音结晶没有从 C02 持续关联到尾声"
	)


func _check_archive_controller() -> void:
	var controller := ItemArchiveController.new()
	var view_model := controller.current_view_model
	_expect(
		view_model.state == &"NORMAL",
		"众声录控制器没有进入 NORMAL"
	)
	_expect(
		view_model.entries.size() == 36,
		"众声录没有生成 36 件关键物品档案"
	)
	_expect(
		view_model.selected_item_id == &"ITM-BOOK"
		and view_model.selected_entry.get("name", "")
		== "白书→众声录",
		"众声录默认没有定位系统级物品"
	)
	for entry: Dictionary in view_model.entries:
		_expect(
			not str(entry.get("source", "")).is_empty()
			and not str(
				entry.get("narrative_function", "")
			).is_empty()
			and not str(
				entry.get("gameplay_function", "")
			).is_empty()
			and not str(
				entry.get("persistence", "")
			).is_empty()
			and not (
				entry.get("related_scene_ids", []) as Array
			).is_empty(),
			"%s 档案缺少来源、功能、持久性或关联场景"
			% entry.get("id", "")
		)
		_expect(
			not bool(entry.get("sellable", true))
			and not bool(entry.get("dismantlable", true))
			and not bool(entry.get("extractable", true)),
			"%s ViewModel 违反不可交易规则"
			% entry.get("id", "")
		)
	controller.select_item(&"ITM-LABEL")
	_expect(
		controller.current_view_model.selected_entry.get(
			"gameplay_function",
			""
		).contains("不改学习答案"),
		"众声录选择没有切换到空白标签源数据"
	)
	controller.select_item(&"ITM-UNKNOWN")
	_expect(
		controller.current_view_model.selected_item_id
		== &"ITM-LABEL",
		"众声录控制器接受了未知物品 ID"
	)


func _check_archive_overlay() -> void:
	overlay = CommonOverlayLayer.new()
	add_child(overlay)
	await _settle()
	overlay.show_modal(
		&"item_archive",
		{"selected_item_id": &"ITM-BOOK"}
	)
	await _settle()
	_expect(
		overlay.active_modal_kind() == &"item_archive",
		"众声录覆盖层没有打开"
	)
	var view := overlay.item_archive_view
	var controller := overlay.item_archive_controller
	_expect(view is ItemArchiveView, "覆盖层缺少众声录 View")
	_expect(
		controller is ItemArchiveController,
		"覆盖层缺少众声录 Controller"
	)
	if view == null or controller == null:
		return
	_expect(
		view.item_buttons.size() == 36,
		"覆盖层没有生成 36 个真实物品按钮"
	)
	_expect(
		view.name_label is Label
		and view.name_label.text == "白书→众声录"
		and view.source_label is Label
		and view.source_label.text.contains("全篇")
		and view.scenes_label is Label
		and view.scenes_label.text.contains("P00")
		and view.scenes_label.text.contains("E00")
		and view.trade_rule_label is Label
		and view.trade_rule_label.text
		== "不可出售 · 不可分解 · 不可抽取",
		"众声录没有用真实 Godot 文本节点完整渲染"
	)
	for prohibited_name: String in [
		"SellButton",
		"DismantleButton",
		"ExtractButton",
	]:
		_expect(
			view.find_child(
				prohibited_name,
				true,
				false
			) == null,
			"众声录出现越界交易入口：%s" % prohibited_name
		)
	var label_button := view.item_buttons.get(
		&"ITM-LABEL"
	) as V6Button
	_expect(label_button != null, "众声录缺少空白标签按钮")
	if label_button != null:
		label_button.pressed.emit()
		await get_tree().process_frame
		_expect(
			view.name_label.text == "空白标签"
			and view.gameplay_label.text.contains(
				"不改学习答案"
			)
			and view.persistence_label.text.contains("永久")
			and view.scenes_label.text.contains("C16"),
			"物品选择 Signal 没有刷新空白标签档案"
		)
	overlay.close_modal()
	await get_tree().process_frame
	_expect(not overlay.is_modal_open(), "众声录覆盖层无法关闭")


func _items(value: Variant) -> Array[ItemData]:
	var result: Array[ItemData] = []
	if value is Array:
		for item_value: Variant in value:
			if item_value is ItemData:
				result.append(item_value as ItemData)
	return result


func _find_item(
	items: Array[ItemData],
	item_id: StringName
) -> ItemData:
	for item: ItemData in items:
		if item.item_id == item_id:
			return item
	return null


func _settle() -> void:
	for _frame: int in range(4):
		await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish() -> void:
	if failures.is_empty():
		print(
			"N06_KEY_ITEMS_CODEX_OK: "
			+ "36 non-tradable items with related scenes"
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
