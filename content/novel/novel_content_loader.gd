extends RefCounted
class_name NovelContentLoader

const DATA_ROOT := "res://content/novel/data"
const CHAPTERS_PATH := DATA_ROOT + "/chapters.json"
const CHARACTERS_PATH := DATA_ROOT + "/characters.json"
const ITEMS_PATH := DATA_ROOT + "/items.json"
const LEARNING_PATH := DATA_ROOT + "/learning_map.json"
const ENCOUNTERS_PATH := DATA_ROOT + "/encounters.json"
const LOCATIONS_PATH := DATA_ROOT + "/locations.json"


func load_all() -> Dictionary:
	var errors: Array[String] = []
	var chapters := _chapter_models(
		_read_json_array(CHAPTERS_PATH, "章节", errors),
		errors
	)
	var characters := _character_models(
		_read_json_array(CHARACTERS_PATH, "角色", errors),
		errors
	)
	var items := _item_models(
		_read_json_array(ITEMS_PATH, "物品", errors),
		errors
	)
	var learning_units := _learning_models(
		_read_json_array(LEARNING_PATH, "学习单元", errors),
		errors
	)
	var locations := _location_models(
		_read_json_array(LOCATIONS_PATH, "地点", errors),
		errors
	)
	var encounters := _encounter_models(
		_read_json_array(ENCOUNTERS_PATH, "遭遇", errors),
		errors
	)
	_validate_unique_ids(
		"章节",
		_chapter_ids(chapters),
		errors
	)
	_validate_unique_ids(
		"角色",
		_character_ids(characters),
		errors
	)
	_validate_unique_ids("物品", _item_ids(items), errors)
	_validate_unique_ids(
		"学习单元",
		_learning_ids(learning_units),
		errors
	)
	_validate_unique_ids(
		"遭遇",
		_encounter_ids(encounters),
		errors
	)
	_validate_unique_ids(
		"地点",
		_location_ids(locations),
		errors
	)
	_attach_relations(
		chapters,
		items,
		learning_units,
		encounters,
		errors
	)
	_attach_locations(chapters, locations, errors)
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"chapters": chapters,
		"characters": characters,
		"items": items,
		"learning_units": learning_units,
		"encounters": encounters,
		"locations": locations,
	}


func validate_json_text(
	document_type: StringName,
	json_text: String
) -> Array[String]:
	var errors: Array[String] = []
	var parser := JSON.new()
	var parse_error := parser.parse(json_text)
	if parse_error != OK:
		errors.append(
			"JSON 解析失败（第 %d 行）：%s"
			% [parser.get_error_line(), parser.get_error_message()]
		)
		return errors
	return validate_document(document_type, parser.data)


func validate_document(
	document_type: StringName,
	value: Variant
) -> Array[String]:
	var errors: Array[String] = []
	if not value is Array:
		errors.append("%s 根节点必须是数组" % document_type)
		return errors
	var rows: Array = value
	match document_type:
		&"chapters":
			var chapters := _chapter_models(rows, errors)
			_validate_unique_ids(
				"章节",
				_chapter_ids(chapters),
				errors
			)
		&"characters":
			var characters := _character_models(rows, errors)
			_validate_unique_ids(
				"角色",
				_character_ids(characters),
				errors
			)
		&"items":
			var items := _item_models(rows, errors)
			_validate_unique_ids("物品", _item_ids(items), errors)
		&"learning":
			var learning := _learning_models(rows, errors)
			_validate_unique_ids(
				"学习单元",
				_learning_ids(learning),
				errors
			)
		&"encounters":
			var encounters := _encounter_models(rows, errors)
			_validate_unique_ids(
				"遭遇",
				_encounter_ids(encounters),
				errors
			)
		&"locations":
			var locations := _location_models(rows, errors)
			_validate_unique_ids(
				"地点",
				_location_ids(locations),
				errors
			)
		_:
			errors.append("未知内容文档类型：%s" % document_type)
	return errors


func _read_json_array(
	path: String,
	label: String,
	errors: Array[String]
) -> Array:
	if not FileAccess.file_exists(path):
		errors.append("%s数据文件不存在：%s" % [label, path])
		return []
	var parser := JSON.new()
	var parse_error := parser.parse(
		FileAccess.get_file_as_string(path)
	)
	if parse_error != OK:
		errors.append(
			"%s JSON 解析失败（第 %d 行）：%s"
			% [
				label,
				parser.get_error_line(),
				parser.get_error_message(),
			]
		)
		return []
	if not parser.data is Array:
		errors.append("%s JSON 根节点必须是数组" % label)
		return []
	return parser.data as Array


func _chapter_models(
	rows: Array,
	errors: Array[String]
) -> Array[ChapterContentData]:
	var models: Array[ChapterContentData] = []
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("章节第 %d 项必须是对象" % index)
			continue
		var model := ChapterContentData.from_dictionary(
			rows[index] as Dictionary
		)
		_append_model_errors(
			"章节第 %d 项" % index,
			model.validation_errors(),
			errors
		)
		models.append(model)
	return models


func _character_models(
	rows: Array,
	errors: Array[String]
) -> Array[CharacterData]:
	var models: Array[CharacterData] = []
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("角色第 %d 项必须是对象" % index)
			continue
		var model := CharacterData.from_dictionary(
			rows[index] as Dictionary
		)
		_append_model_errors(
			"角色第 %d 项" % index,
			model.validation_errors(),
			errors
		)
		models.append(model)
	return models


func _item_models(
	rows: Array,
	errors: Array[String]
) -> Array[ItemData]:
	var models: Array[ItemData] = []
	for index: int in range(rows.size()):
		if not rows[index] is Array:
			errors.append("物品第 %d 项必须是数组" % index)
			continue
		var row := rows[index] as Array
		if row.size() != 7:
			errors.append("物品第 %d 项必须包含 7 个字段" % index)
		var model := ItemData.from_row(row)
		_append_model_errors(
			"物品第 %d 项" % index,
			model.validation_errors(),
			errors
		)
		models.append(model)
	return models


func _learning_models(
	rows: Array,
	errors: Array[String]
) -> Array[LearningUnitData]:
	var models: Array[LearningUnitData] = []
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("学习单元第 %d 项必须是对象" % index)
			continue
		var model := LearningUnitData.from_dictionary(
			rows[index] as Dictionary
		)
		_append_model_errors(
			"学习单元第 %d 项" % index,
			model.validation_errors(),
			errors
		)
		models.append(model)
	return models


func _encounter_models(
	rows: Array,
	errors: Array[String]
) -> Array[EncounterData]:
	var models: Array[EncounterData] = []
	for index: int in range(rows.size()):
		if not rows[index] is Dictionary:
			errors.append("遭遇第 %d 项必须是对象" % index)
			continue
		var row := rows[index] as Dictionary
		var phases_value: Variant = row.get("phases", [])
		if phases_value is Array:
			for phase_index: int in range(phases_value.size()):
				if not phases_value[phase_index] is Dictionary:
					errors.append(
						"遭遇第 %d 项的阶段第 %d 项必须是对象"
						% [index, phase_index]
					)
		else:
			errors.append(
				"遭遇第 %d 项的 phases 必须是数组" % index
			)
		var model := EncounterData.from_dictionary(row)
		_append_model_errors(
			"遭遇第 %d 项" % index,
			model.validation_errors(),
			errors
		)
		models.append(model)
	return models


func _location_models(
	rows: Array,
	errors: Array[String]
) -> Array[LocationData]:
	var models: Array[LocationData] = []
	for index: int in range(rows.size()):
		if not rows[index] is Array:
			errors.append("地点第 %d 项必须是数组" % index)
			continue
		var row := rows[index] as Array
		if row.size() != 4:
			errors.append("地点第 %d 项必须包含 4 个字段" % index)
		var model := LocationData.from_row(row)
		_append_model_errors(
			"地点第 %d 项" % index,
			model.validation_errors(),
			errors
		)
		models.append(model)
	return models


func _attach_locations(
	chapters: Array[ChapterContentData],
	locations: Array[LocationData],
	errors: Array[String]
) -> void:
	var chapter_by_id: Dictionary = {}
	for chapter: ChapterContentData in chapters:
		chapter_by_id[chapter.chapter_id] = chapter
	for location: LocationData in locations:
		location.chapter_ids = _resolve_location_chapter_ids(
			location,
			chapters,
			errors
		)
		if location.chapter_ids.is_empty():
			errors.append(
				"%s 没有关联任何有效章节"
				% location.location_id
			)
		if not ResourceLoader.exists(
			location.placeholder_scene_path,
			"PackedScene"
		):
			errors.append(
				"%s 的占位场景不存在：%s"
				% [
					location.location_id,
					location.placeholder_scene_path,
				]
			)
		for chapter_id: StringName in location.chapter_ids:
			var chapter := (
				chapter_by_id.get(chapter_id)
				as ChapterContentData
			)
			if (
				chapter != null
				and location.location_id not in chapter.location_ids
			):
				chapter.location_ids.append(location.location_id)
	for chapter: ChapterContentData in chapters:
		if chapter.location_ids.is_empty():
			errors.append(
				"%s 没有关联 locations.json 地点"
				% chapter.chapter_id
			)


func _resolve_location_chapter_ids(
	location: LocationData,
	chapters: Array[ChapterContentData],
	errors: Array[String]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for token_value: String in location.chapter_reference.split(
		"/",
		false
	):
		var token := token_value.strip_edges()
		var resolved_id: StringName = &""
		for chapter: ChapterContentData in chapters:
			var chapter_text := str(chapter.chapter_id)
			if token == chapter_text or token.begins_with(
				chapter_text
			):
				resolved_id = chapter.chapter_id
				break
		if resolved_id == &"":
			errors.append(
				"%s 引用了未知章节：%s"
				% [location.location_id, token]
			)
			continue
		_append_unique_id(result, resolved_id)
	return result


func _attach_relations(
	chapters: Array[ChapterContentData],
	items: Array[ItemData],
	learning_units: Array[LearningUnitData],
	encounters: Array[EncounterData],
	errors: Array[String]
) -> void:
	var chapter_by_id: Dictionary = {}
	var chapter_order: Dictionary = {}
	for index: int in range(chapters.size()):
		var chapter := chapters[index]
		chapter_by_id[chapter.chapter_id] = chapter
		chapter_order[chapter.chapter_id] = index
	var item_by_name: Dictionary = {}
	var item_by_id: Dictionary = {}
	for item: ItemData in items:
		item_by_name[item.display_name] = item.item_id
		item_by_id[item.item_id] = item
		item.related_chapter_ids = _resolve_item_source_ids(
			item,
			chapters,
			chapter_by_id,
			errors
		)
	var learning_by_id: Dictionary = {}
	for unit: LearningUnitData in learning_units:
		learning_by_id[unit.unit_id] = unit
		if not chapter_by_id.has(unit.chapter_id):
			errors.append(
				"%s 引用了不存在的章节 %s"
				% [unit.unit_id, unit.chapter_id]
			)
			continue
		var chapter := (
			chapter_by_id[unit.chapter_id] as ChapterContentData
		)
		chapter.learning_units.append(unit)
	_validate_learning_review_relations(
		learning_units,
		learning_by_id,
		chapter_order,
		errors
	)
	for chapter: ChapterContentData in chapters:
		if chapter.learning_units.size() != 1:
			errors.append(
				"%s 必须且只能关联一个学习单元，实际为 %d"
				% [
					chapter.chapter_id,
					chapter.learning_units.size(),
				]
			)
	for encounter: EncounterData in encounters:
		if not chapter_by_id.has(encounter.chapter_id):
			errors.append(
				"%s 引用了不存在的章节 %s"
				% [encounter.encounter_id, encounter.chapter_id]
			)
			continue
		var chapter := (
			chapter_by_id[encounter.chapter_id]
			as ChapterContentData
		)
		chapter.encounters.append(encounter)
	for chapter: ChapterContentData in chapters:
		if chapter.encounters.size() > 1:
			errors.append(
				"%s 最多只能关联一个独立遭遇，实际为 %d"
				% [
					chapter.chapter_id,
					chapter.encounters.size(),
				]
			)
	for chapter: ChapterContentData in chapters:
		for item_name: String in chapter.story_item_names:
			if item_by_name.has(item_name):
				var item_id := StringName(item_by_name[item_name])
				chapter.reward_item_ids.append(item_id)
				var item := item_by_id.get(item_id) as ItemData
				if (
					item != null
					and chapter.chapter_id
					not in item.related_chapter_ids
				):
					item.related_chapter_ids.append(
						chapter.chapter_id
					)
	for item: ItemData in items:
		item.related_chapter_ids.sort_custom(
			func(
				left: StringName,
				right: StringName
			) -> bool:
				return (
					int(chapter_order.get(left, 999))
					< int(chapter_order.get(right, 999))
				)
		)
		if item.related_chapter_ids.is_empty():
			errors.append(
				"%s 没有关联任何章节场景" % item.item_id
			)


func _validate_learning_review_relations(
	learning_units: Array[LearningUnitData],
	learning_by_id: Dictionary,
	chapter_order: Dictionary,
	errors: Array[String]
) -> void:
	for unit: LearningUnitData in learning_units:
		var unit_order := int(
			chapter_order.get(unit.chapter_id, -1)
		)
		for review_unit_id: StringName in unit.review_unit_ids:
			var review_unit := (
				learning_by_id.get(review_unit_id)
				as LearningUnitData
			)
			if review_unit == null:
				errors.append(
					"%s 引用了不存在的复习单元 %s"
					% [unit.unit_id, review_unit_id]
				)
				continue
			var review_order := int(
				chapter_order.get(
					review_unit.chapter_id,
					999
				)
			)
			if review_order >= unit_order:
				errors.append(
					"%s 只能复习更早单元，不能引用 %s"
					% [unit.unit_id, review_unit_id]
				)


func _resolve_item_source_ids(
	item: ItemData,
	chapters: Array[ChapterContentData],
	chapter_by_id: Dictionary,
	errors: Array[String]
) -> Array[StringName]:
	var result: Array[StringName] = []
	var source_tokens := item.source_chapter.split(
		"/",
		false
	)
	for token_value: String in source_tokens:
		var token := token_value.strip_edges()
		if token == "全篇":
			for chapter: ChapterContentData in chapters:
				_append_unique_id(result, chapter.chapter_id)
			continue
		if token == "序章":
			_append_unique_id(result, &"P00")
			continue
		if token == "尾声":
			_append_unique_id(result, &"E00")
			continue
		if token.ends_with("起"):
			var start_id := StringName(
				token.trim_suffix("起")
			)
			var found_start := false
			for chapter: ChapterContentData in chapters:
				if chapter.chapter_id == start_id:
					found_start = true
				if found_start:
					_append_unique_id(
						result,
						chapter.chapter_id
					)
			if not found_start:
				errors.append(
					"%s 的来源起点不存在：%s"
					% [item.item_id, start_id]
				)
			continue
		var chapter_id := StringName(token)
		if chapter_by_id.has(chapter_id):
			_append_unique_id(result, chapter_id)
		else:
			errors.append(
				"%s 的来源章节不存在：%s"
				% [item.item_id, token]
			)
	return result


func _append_unique_id(
	target: Array[StringName],
	value: StringName
) -> void:
	if value not in target:
		target.append(value)


func _append_model_errors(
	prefix: String,
	model_errors: Array[String],
	errors: Array[String]
) -> void:
	for message: String in model_errors:
		errors.append("%s：%s" % [prefix, message])


func _validate_unique_ids(
	label: String,
	ids: Array[StringName],
	errors: Array[String]
) -> void:
	var seen: Dictionary = {}
	for content_id: StringName in ids:
		if content_id == &"":
			continue
		if seen.has(content_id):
			errors.append("%s ID 重复：%s" % [label, content_id])
		seen[content_id] = true


func _chapter_ids(
	models: Array[ChapterContentData]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for model: ChapterContentData in models:
		result.append(model.chapter_id)
	return result


func _character_ids(
	models: Array[CharacterData]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for model: CharacterData in models:
		result.append(model.character_id)
	return result


func _item_ids(models: Array[ItemData]) -> Array[StringName]:
	var result: Array[StringName] = []
	for model: ItemData in models:
		result.append(model.item_id)
	return result


func _learning_ids(
	models: Array[LearningUnitData]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for model: LearningUnitData in models:
		result.append(model.unit_id)
	return result


func _encounter_ids(
	models: Array[EncounterData]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for model: EncounterData in models:
		result.append(model.encounter_id)
	return result


func _location_ids(
	models: Array[LocationData]
) -> Array[StringName]:
	var result: Array[StringName] = []
	for model: LocationData in models:
		result.append(model.location_id)
	return result
