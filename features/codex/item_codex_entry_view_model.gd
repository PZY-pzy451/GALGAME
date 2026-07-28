extends RefCounted
class_name ItemCodexEntryViewModel

var item_id: StringName
var display_name: String
var category: String
var source_chapter: String
var narrative_function: String
var gameplay_function: String
var persistence: String
var related_scene_ids: Array[StringName]
var related_scene_labels: Array[String]
var sellable: bool
var dismantlable: bool
var extractable: bool


func _init(
	item: ItemData,
	chapter_labels: Dictionary
) -> void:
	item_id = item.item_id
	display_name = item.display_name
	category = item.category
	source_chapter = item.source_chapter
	narrative_function = item.narrative_function
	gameplay_function = item.gameplay_function
	persistence = item.persistence
	related_scene_ids = item.related_chapter_ids.duplicate()
	related_scene_labels = []
	for chapter_id: StringName in related_scene_ids:
		related_scene_labels.append(
			"%s · %s" % [
				chapter_id,
				str(
					chapter_labels.get(
						chapter_id,
						"未知场景"
					)
				),
			]
		)
	sellable = item.sellable
	dismantlable = item.dismantlable
	extractable = item.extractable


func to_dictionary() -> Dictionary:
	return {
		"id": item_id,
		"name": display_name,
		"category": category,
		"source": source_chapter,
		"narrative_function": narrative_function,
		"gameplay_function": gameplay_function,
		"persistence": persistence,
		"related_scene_ids": related_scene_ids.duplicate(),
		"related_scene_labels": related_scene_labels.duplicate(),
		"sellable": sellable,
		"dismantlable": dismantlable,
		"extractable": extractable,
	}
