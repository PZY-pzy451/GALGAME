extends RefCounted
class_name CharacterArchiveController

signal view_model_changed(view_model: CharacterArchiveViewModel)

var current_view_model := CharacterArchiveViewModel.new()

var _profiles: Array[Dictionary] = []
var _selected_character_id: StringName = &""
var _requested_character_id: StringName = &"CHR-AME"
var _relationship_state: Dictionary = RelationshipState.empty_state()
var _state: StringName = &"LOADING"
var _status_message: String = "正在读取角色档案…"
var _locked: bool = false


func _init(payload: Dictionary = {}) -> void:
	_requested_character_id = StringName(
		payload.get("selected_character_id", &"CHR-AME")
	)
	var relationship_value: Variant = payload.get(
		"relationship_state",
		RelationshipState.empty_state()
	)
	var normalized_relationships := RelationshipState.normalize(
		relationship_value
	)
	if not normalized_relationships.is_empty():
		_relationship_state = normalized_relationships
	_load_profiles()


func retry_load() -> void:
	if _locked or _state != &"ERROR":
		return
	_state = &"LOADING"
	_status_message = "正在重新读取角色档案…"
	_publish()
	_load_profiles()


func select_profile(character_id: StringName) -> void:
	if _locked or _state != &"NORMAL":
		return
	for profile: Dictionary in _profiles:
		if StringName(profile.get("id", &"")) == character_id:
			if _selected_character_id == character_id:
				return
			_selected_character_id = character_id
			_publish()
			return


func _load_profiles() -> void:
	var payload := NovelContentLoader.new().load_all()
	if not bool(payload.get("ok", false)):
		_profiles.clear()
		_selected_character_id = &""
		_state = &"ERROR"
		var errors_value: Variant = payload.get("errors", [])
		var first_error := "未知内容错误"
		if errors_value is Array and not errors_value.is_empty():
			first_error = str(errors_value[0])
		_status_message = "角色档案读取失败：%s" % first_error
		_publish()
		return
	_profiles.clear()
	var characters_value: Variant = payload.get("characters", [])
	if characters_value is Array:
		for character_value: Variant in characters_value:
			if not character_value is CharacterData:
				continue
			var profile := CharacterProfileViewModel.new(
				character_value as CharacterData,
				_relationship_state
			)
			_profiles.append(profile.to_dictionary())
	if _profiles.is_empty():
		_state = &"ERROR"
		_status_message = "角色档案为空，请重试。"
		_publish()
		return
	_selected_character_id = (
		_requested_character_id
		if _has_profile(_requested_character_id)
		else StringName(_profiles[0].get("id", &""))
	)
	_state = &"NORMAL"
	_status_message = "共 %d 份角色档案" % _profiles.size()
	_publish()


func _has_profile(character_id: StringName) -> bool:
	for profile: Dictionary in _profiles:
		if StringName(profile.get("id", &"")) == character_id:
			return true
	return false


func _selected_profile() -> Dictionary:
	for profile: Dictionary in _profiles:
		if (
			StringName(profile.get("id", &""))
			== _selected_character_id
		):
			return profile.duplicate(true)
	return {}


func _publish() -> void:
	current_view_model = CharacterArchiveViewModel.new(
		_state,
		_status_message,
		_profiles,
		_selected_character_id,
		_selected_profile(),
		_locked
	)
	view_model_changed.emit(current_view_model)
