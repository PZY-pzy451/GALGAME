extends Resource
class_name ItemData

@export var item_id: StringName = &""
@export var display_name: String = ""
@export var category: String = ""
@export var source_chapter: String = ""
@export_multiline var narrative_function: String = ""
@export_multiline var gameplay_function: String = ""
@export var persistence: String = ""
@export var related_chapter_ids: Array[StringName] = []
@export var sellable: bool = false
@export var dismantlable: bool = false
@export var extractable: bool = false


static func from_row(row: Array) -> ItemData:
	var model := ItemData.new()
	if row.size() >= 7:
		model.item_id = StringName(row[0])
		model.display_name = str(row[1]).strip_edges()
		model.category = str(row[2]).strip_edges()
		model.source_chapter = str(row[3]).strip_edges()
		model.narrative_function = str(row[4]).strip_edges()
		model.gameplay_function = str(row[5]).strip_edges()
		model.persistence = str(row[6]).strip_edges()
	return model


func validation_errors() -> Array[String]:
	var errors: Array[String] = []
	if item_id == &"":
		errors.append("item_id 不能为空")
	if display_name.is_empty():
		errors.append("%s 缺少物品名称" % item_id)
	if category.is_empty() or source_chapter.is_empty():
		errors.append("%s 缺少类别或来源" % item_id)
	if narrative_function.is_empty() or gameplay_function.is_empty():
		errors.append("%s 缺少叙事或玩法功能" % item_id)
	if persistence.is_empty():
		errors.append("%s 缺少持久性规则" % item_id)
	if sellable or dismantlable or extractable:
		errors.append("%s 违反不可交易内容规则" % item_id)
	return errors
