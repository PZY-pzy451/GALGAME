extends RefCounted
class_name SourceTraceabilityLoader

const SOURCE_PATH := (
	"res://content/novel/data/source_traceability.csv"
)
const EXPECTED_HEADER: Array[String] = [
	"source_chapter",
	"pages",
	"game_id",
	"arc",
]


func load_all(
	expected_chapters: Array[ChapterContentData] = []
) -> Dictionary:
	var errors: Array[String] = []
	if not FileAccess.file_exists(SOURCE_PATH):
		errors.append("源内容追踪表不存在：%s" % SOURCE_PATH)
		return _payload([], errors)
	var file := FileAccess.open(SOURCE_PATH, FileAccess.READ)
	if file == null:
		errors.append(
			"源内容追踪表无法读取：%s"
			% error_string(FileAccess.get_open_error())
		)
		return _payload([], errors)
	var header := file.get_csv_line()
	var rows: Array[PackedStringArray] = []
	while file.get_position() < file.get_length():
		var row := file.get_csv_line()
		if row.size() == 1 and row[0].strip_edges().is_empty():
			continue
		rows.append(row)
	return validate_table(header, rows, expected_chapters)


func validate_table(
	header: PackedStringArray,
	rows: Array[PackedStringArray],
	expected_chapters: Array[ChapterContentData] = []
) -> Dictionary:
	var errors: Array[String] = []
	_validate_header(header, errors)
	var traces: Array[SourceTraceData] = []
	for index: int in range(rows.size()):
		var row := rows[index]
		if row.size() != EXPECTED_HEADER.size():
			errors.append(
				"源追踪第 %d 行必须包含 4 个字段" % (index + 2)
			)
			continue
		var trace := SourceTraceData.from_csv_row(row)
		for message: String in trace.validation_errors():
			errors.append(
				"源追踪第 %d 行：%s" % [index + 2, message]
			)
		traces.append(trace)
	_validate_unique_game_ids(traces, errors)
	_validate_chapter_mapping(traces, expected_chapters, errors)
	return _payload(traces, errors)


func find_trace(
	payload: Dictionary,
	game_id: StringName
) -> SourceTraceData:
	var by_game_id_value: Variant = payload.get("by_game_id", {})
	if not by_game_id_value is Dictionary:
		return null
	var by_game_id := by_game_id_value as Dictionary
	var trace_value: Variant = by_game_id.get(game_id)
	if trace_value is SourceTraceData:
		return trace_value as SourceTraceData
	return null


func _validate_header(
	header: PackedStringArray,
	errors: Array[String]
) -> void:
	if header.size() != EXPECTED_HEADER.size():
		errors.append(
			"源追踪表头必须为 %s" % [EXPECTED_HEADER]
		)
		return
	for index: int in range(EXPECTED_HEADER.size()):
		if header[index].strip_edges() != EXPECTED_HEADER[index]:
			errors.append(
				"源追踪表头第 %d 列应为 %s"
				% [index + 1, EXPECTED_HEADER[index]]
			)


func _validate_unique_game_ids(
	traces: Array[SourceTraceData],
	errors: Array[String]
) -> void:
	var seen: Dictionary = {}
	for trace: SourceTraceData in traces:
		if trace.game_id == &"":
			continue
		if seen.has(trace.game_id):
			errors.append("源追踪游戏章节 ID 重复：%s" % trace.game_id)
		seen[trace.game_id] = true


func _validate_chapter_mapping(
	traces: Array[SourceTraceData],
	expected_chapters: Array[ChapterContentData],
	errors: Array[String]
) -> void:
	if expected_chapters.is_empty():
		return
	var chapter_by_id: Dictionary = {}
	for chapter: ChapterContentData in expected_chapters:
		chapter_by_id[chapter.chapter_id] = chapter
	var mapped_ids: Dictionary = {}
	for trace: SourceTraceData in traces:
		mapped_ids[trace.game_id] = true
		if not chapter_by_id.has(trace.game_id):
			errors.append(
				"源追踪引用了未知游戏章节：%s" % trace.game_id
			)
			continue
		var chapter := (
			chapter_by_id[trace.game_id] as ChapterContentData
		)
		if trace.source_chapter != chapter.source_chapter:
			errors.append(
				"%s 的源章节标题与章节数据不一致" % trace.game_id
			)
		if trace.pages != chapter.source_pages:
			errors.append(
				"%s 的源页码与章节数据不一致" % trace.game_id
			)
		if trace.arc != chapter.release_arc:
			errors.append(
				"%s 的篇章与章节数据不一致" % trace.game_id
			)
	for chapter: ChapterContentData in expected_chapters:
		if not mapped_ids.has(chapter.chapter_id):
			errors.append(
				"游戏章节缺少源追踪映射：%s" % chapter.chapter_id
			)


func _payload(
	traces_value: Array,
	errors: Array[String]
) -> Dictionary:
	var by_game_id: Dictionary = {}
	for trace_value: Variant in traces_value:
		if trace_value is SourceTraceData:
			var trace := trace_value as SourceTraceData
			by_game_id[trace.game_id] = trace
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"traces": traces_value,
		"by_game_id": by_game_id,
	}
