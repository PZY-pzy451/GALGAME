extends Control

const NARRATIVE_SCENE := preload(
	"res://features/narrative/narrative_screen.tscn"
)

var failures: Array[String] = []


func _ready() -> void:
	var content_payload := NovelContentLoader.new().load_all()
	var chapters := _chapters(content_payload.get("chapters", []))
	var loader := SourceTraceabilityLoader.new()
	var payload := loader.load_all(chapters)
	var traces := _traces(payload.get("traces", []))
	_expect(
		bool(payload.get("ok", false)),
		"源内容追踪加载失败：%s" % [payload.get("errors", [])]
	)
	_expect(traces.size() == 19, "源追踪映射数量不是 19")
	_check_complete_mapping(chapters, traces)
	_check_rejected_tables(loader)
	await _check_developer_display()
	_finish(traces.size())


func _check_complete_mapping(
	chapters: Array[ChapterContentData],
	traces: Array[SourceTraceData]
) -> void:
	var trace_by_id: Dictionary = {}
	for trace: SourceTraceData in traces:
		_expect(
			not trace_by_id.has(trace.game_id),
			"源追踪游戏章节 ID 重复：%s" % trace.game_id
		)
		trace_by_id[trace.game_id] = trace
	for chapter: ChapterContentData in chapters:
		_expect(
			trace_by_id.has(chapter.chapter_id),
			"%s 缺少源章节映射" % chapter.chapter_id
		)
		if not trace_by_id.has(chapter.chapter_id):
			continue
		var trace := (
			trace_by_id[chapter.chapter_id] as SourceTraceData
		)
		_expect(
			trace.source_chapter == chapter.source_chapter
			and trace.pages == chapter.source_pages
			and trace.arc == chapter.release_arc,
			"%s 的追踪信息与章节数据不一致" % chapter.chapter_id
		)
	_expect(
		trace_by_id.has(&"C10A") and trace_by_id.has(&"C10B"),
		"第十章祠堂段和龙宫段没有独立来源映射"
	)


func _check_rejected_tables(
	loader: SourceTraceabilityLoader
) -> void:
	var no_rows: Array[PackedStringArray] = []
	var bad_header := loader.validate_table(
		PackedStringArray(["bad_header"]),
		no_rows
	)
	_expect(
		not bool(bad_header.get("ok", true)),
		"错误 CSV 表头未被拒绝"
	)
	var duplicate_rows: Array[PackedStringArray] = [
		PackedStringArray(["序章", "2-6", "P00", "清音篇"]),
		PackedStringArray(["序章", "2-6", "P00", "清音篇"]),
	]
	var duplicate_payload := loader.validate_table(
		PackedStringArray(SourceTraceabilityLoader.EXPECTED_HEADER),
		duplicate_rows
	)
	_expect(
		not bool(duplicate_payload.get("ok", true)),
		"重复游戏章节 ID 未被拒绝"
	)
	var short_rows: Array[PackedStringArray] = [
		PackedStringArray(["序章", "2-6", "P00"]),
	]
	var short_payload := loader.validate_table(
		PackedStringArray(SourceTraceabilityLoader.EXPECTED_HEADER),
		short_rows
	)
	_expect(
		not bool(short_payload.get("ok", true)),
		"字段不足的源追踪行未被拒绝"
	)


func _check_developer_display() -> void:
	var screen := NARRATIVE_SCENE.instantiate()
	screen.set_meta(
		"route_payload",
		{
			"chapter_id": &"C10A",
			"developer_mode": true,
		}
	)
	add_child(screen)
	await _settle()
	var label := screen.find_child(
		"SourceTraceLabel",
		true,
		false
	) as Label
	_expect(label != null, "剧情页缺少开发源追踪文本节点")
	if label != null:
		_expect(label.visible, "开发模式没有显示源追踪")
		_expect(
			"C10A" in label.text
			and "祠堂段" in label.text
			and "42-43" in label.text,
			"开发源追踪没有显示正确章节、标题和页码"
		)
	screen.queue_free()
	await get_tree().process_frame
	var release_controller := NarrativeController.new(
		{
			"chapter_id": &"C01",
			"developer_mode": false,
		}
	)
	_expect(
		not release_controller.current_view_model.source_trace_visible
		and release_controller.current_view_model.source_trace_text.is_empty(),
		"发行模式没有隐藏源追踪"
	)
	var legacy_controller := NarrativeController.new(
		{
			"chapter_id": &"prologue",
			"developer_mode": true,
		}
	)
	_expect(
		legacy_controller.chapter_id == &"P00"
		and "P00" in (
			legacy_controller.current_view_model.source_trace_text
		),
		"V6 序章路由没有兼容到 P00 源映射"
	)


func _chapters(value: Variant) -> Array[ChapterContentData]:
	var result: Array[ChapterContentData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is ChapterContentData:
				result.append(entry as ChapterContentData)
	return result


func _traces(value: Variant) -> Array[SourceTraceData]:
	var result: Array[SourceTraceData] = []
	if value is Array:
		for entry: Variant in value:
			if entry is SourceTraceData:
				result.append(entry as SourceTraceData)
	return result


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _finish(trace_count: int) -> void:
	if failures.is_empty():
		print(
			"N01_SOURCE_TRACEABILITY_OK: "
			+ "%d unique chapter mappings" % trace_count
		)
		get_tree().quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	get_tree().quit(1)
