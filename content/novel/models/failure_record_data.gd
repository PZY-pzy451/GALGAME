extends Resource
class_name FailureRecordData

@export var record_id: StringName = &""
@export var display_name: String = ""
@export var source_chapter_id: StringName = &""
@export var source_item_id: StringName = &""
@export var source_marker: String = ""
@export var c16_marker: String = ""
@export_multiline var preserved_meaning: String = ""
@export var c16_order: int = -1
@export var permanent: bool = true
@export var sellable: bool = false
@export var dismantlable: bool = false
@export var extractable: bool = false


static func from_dictionary(data: Dictionary) -> FailureRecordData:
	var model := FailureRecordData.new()
	model.record_id = StringName(data.get("record_id", ""))
	model.display_name = str(
		data.get("display_name", "")
	).strip_edges()
	model.source_chapter_id = StringName(
		data.get("source_chapter_id", "")
	)
	model.source_item_id = StringName(
		data.get("source_item_id", "")
	)
	model.source_marker = str(
		data.get("source_marker", "")
	).strip_edges()
	model.c16_marker = str(
		data.get("c16_marker", "")
	).strip_edges()
	model.preserved_meaning = str(
		data.get("preserved_meaning", "")
	).strip_edges()
	model.c16_order = int(data.get("c16_order", -1))
	model.permanent = bool(data.get("permanent", false))
	model.sellable = bool(data.get("sellable", false))
	model.dismantlable = bool(
		data.get("dismantlable", false)
	)
	model.extractable = bool(
		data.get("extractable", false)
	)
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if record_id == &"":
		errors.append("failure record_id 不能为空")
	if display_name.is_empty():
		errors.append("%s 缺少失败记录名称" % record_id)
	if source_chapter_id == &"":
		errors.append("%s 缺少来源章节" % record_id)
	if source_marker.is_empty():
		errors.append("%s 缺少正史来源标记" % record_id)
	if c16_marker.is_empty():
		errors.append("%s 缺少 C16 正史名称" % record_id)
	if preserved_meaning.is_empty():
		errors.append("%s 缺少保留意义" % record_id)
	if c16_order < 0:
		errors.append("%s 缺少 C16 读取顺序" % record_id)
	if not permanent:
		errors.append("%s 必须永久保留" % record_id)
	if sellable or dismantlable or extractable:
		errors.append("%s 违反失败记录不可交易规则" % record_id)
	return errors


func to_view_dictionary(
	saved: bool,
	read_at_c16: bool,
	can_save: bool
) -> Dictionary:
	return {
		"record_id": record_id,
		"display_name": display_name,
		"source_chapter_id": source_chapter_id,
		"source_item_id": source_item_id,
		"source_marker": source_marker,
		"c16_marker": c16_marker,
		"preserved_meaning": preserved_meaning,
		"c16_order": c16_order,
		"saved": saved,
		"read_at_c16": read_at_c16,
		"can_save": can_save,
		"permanent": permanent,
		"sellable": sellable,
		"dismantlable": dismantlable,
		"extractable": extractable,
	}
