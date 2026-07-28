extends RefCounted
class_name CharacterProfileViewModel

var character_id: StringName
var display_name: String
var tier: String
var source_role: String
var gameplay_role: String
var character_arc: String
var visual_motif: String
var guardrail: String
var godot_interfaces: String
var relationships: String
var permanent_bond: int
var relationship_event_count: int
var boundary_event_count: int


func _init(
	character: CharacterData,
	relationship_state: Dictionary = {}
) -> void:
	character_id = character.character_id
	display_name = character.display_name
	tier = character.tier
	source_role = character.source_role
	gameplay_role = character.gameplay_role
	character_arc = character.character_arc
	visual_motif = character.visual_motif
	guardrail = character.guardrail
	godot_interfaces = character.godot_interfaces
	relationships = character.relationships
	var state := RelationshipState.character_state(
		relationship_state,
		character_id
	)
	permanent_bond = int(state.get("permanent_bond", 0))
	var events_value: Variant = state.get("events", [])
	relationship_event_count = (
		(events_value as Array).size()
		if events_value is Array
		else 0
	)
	boundary_event_count = int(
		state.get("boundary_event_count", 0)
	)


func to_dictionary() -> Dictionary:
	return {
		"id": character_id,
		"name": display_name,
		"tier": tier,
		"source": source_role,
		"game": gameplay_role,
		"arc": character_arc,
		"visual": visual_motif,
		"guardrail": guardrail,
		"godot": godot_interfaces,
		"relations": relationships,
		"permanent_bond": permanent_bond,
		"relationship_event_count": relationship_event_count,
		"boundary_event_count": boundary_event_count,
	}
