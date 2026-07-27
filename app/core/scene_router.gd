extends Node

signal navigation_requested(route: StringName, payload: Dictionary, replace_current: bool)
signal back_requested


func go(route: StringName, payload: Dictionary = {}, replace_current: bool = false) -> void:
	navigation_requested.emit(route, payload, replace_current)


func back() -> void:
	back_requested.emit()
