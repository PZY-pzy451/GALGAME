extends Resource
class_name SourceTraceData

@export var source_chapter: String = ""
@export var pages: String = ""
@export var game_id: StringName = &""
@export var arc: StringName = &""


static func from_csv_row(row: PackedStringArray) -> SourceTraceData:
	var model := SourceTraceData.new()
	if row.size() == 4:
		model.source_chapter = row[0].strip_edges()
		model.pages = row[1].strip_edges()
		model.game_id = StringName(row[2].strip_edges())
		model.arc = StringName(row[3].strip_edges())
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if source_chapter.is_empty():
		errors.append("缺少源章节")
	if pages.is_empty():
		errors.append("%s 缺少源页码" % game_id)
	if game_id == &"":
		errors.append("缺少游戏章节 ID")
	if arc == &"":
		errors.append("%s 缺少篇章" % game_id)
	return errors


func developer_label() -> String:
	return (
		"DEV SOURCE · %s · %s · 页 %s · %s"
		% [game_id, source_chapter, pages, arc]
	)
