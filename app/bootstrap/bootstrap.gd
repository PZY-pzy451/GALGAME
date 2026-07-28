extends Control

const BOOTSTRAP_VIEW_SCENE := preload("res://app/bootstrap/bootstrap_view.tscn")
const SCREEN_SCENES := {
	&"main_menu": preload("res://app/main_menu/main_menu.tscn"),
	&"home": preload("res://features/home/home_screen.tscn"),
	&"chapter": preload("res://features/story/chapter_select_screen.tscn"),
	&"narrative": preload("res://features/narrative/narrative_screen.tscn"),
	&"c01_story": preload("res://features/narrative/narrative_screen.tscn"),
	&"vocabulary": preload("res://features/vocabulary/vocabulary_screen.tscn"),
	&"battle": preload("res://features/battle/scenes/battle_screen.tscn"),
	&"result": preload("res://features/battle/ui/battle_result_screen.tscn"),
	&"location": preload(
		"res://features/map/scenes/location_placeholder_screen.tscn"
	),
	&"seion_chapter": preload(
		"res://features/story/scenes/seion/seion_chapter_placeholder.tscn"
	),
}

@onready var active_screen_root: Control = $ActiveScreenRoot
@onready var overlay: CommonOverlayLayer = $CommonOverlayLayer

var current_screen: Control
var current_route: StringName = &"bootstrap"
var current_payload: Dictionary = {}
var route_stack: Array[StringName] = []
var transition_running := false
var bootstrap_view: BootstrapView
var bootstrap_loader: MockBootstrapLoader
var bootstrap_controller: BootstrapController
var save_navigation_running: bool = false
var pending_save_navigation: Dictionary = {}


func _ready() -> void:
	UIFactory.full_rect(self)
	SceneRouter.configure_routes(
		SCREEN_SCENES.keys(),
		current_route,
		current_payload
	)
	SceneRouter.navigation_requested.connect(_on_navigation_requested)
	SceneRouter.back_requested.connect(_on_back_requested)
	overlay.modal_action.connect(_on_modal_action)
	overlay.location_entry_requested.connect(
		_on_location_entry_requested
	)
	call_deferred("_run_bootstrap")


func _run_bootstrap() -> void:
	bootstrap_view = BOOTSTRAP_VIEW_SCENE.instantiate() as BootstrapView
	current_screen = bootstrap_view
	active_screen_root.add_child(bootstrap_view)

	var step_delay := float(get_meta("bootstrap_mock_step_delay", 0.06))
	bootstrap_loader = MockBootstrapLoader.new(get_tree(), step_delay)
	bootstrap_loader.fail_next_attempts(
		int(get_meta("bootstrap_mock_failures", 0))
	)
	bootstrap_controller = BootstrapController.new(bootstrap_loader)
	bootstrap_controller.view_model_changed.connect(
		bootstrap_view.apply_view_model
	)
	bootstrap_controller.bootstrap_completed.connect(
		_on_bootstrap_completed
	)
	bootstrap_view.retry_requested.connect(bootstrap_controller.retry)
	bootstrap_controller.start()


func _on_bootstrap_completed() -> void:
	await _replace_screen(
		&"main_menu",
		{},
		true,
		false,
		true
	)
	bootstrap_view = null


func _on_navigation_requested(route: StringName, payload: Dictionary, replace_current: bool) -> void:
	if transition_running or save_navigation_running:
		SceneRouter.cancel_pending_request(&"app_busy")
		return
	if payload.get("save_chapter_state", false):
		await _save_before_navigation(
			route,
			payload,
			replace_current,
			&"chapter_state"
		)
		return
	if payload.get("new_game", false):
		await _save_before_navigation(
			route,
			payload,
			replace_current,
			&"new_game"
		)
		return
	if payload.get("save_result", false):
		await _save_before_navigation(
			route,
			payload,
			replace_current,
			&"save_result"
		)
		return
	if payload.get("save_prologue", false):
		await _save_before_navigation(
			route,
			payload,
			replace_current,
			&"save_prologue"
		)
		return
	await _replace_screen(route, payload, replace_current)


func _save_before_navigation(
	route: StringName,
	payload: Dictionary,
	replace_current: bool,
	operation: StringName
) -> void:
	pending_save_navigation = {
		"route": route,
		"payload": payload.duplicate(true),
		"replace_current": replace_current,
	}
	save_navigation_running = true
	_set_current_save_lock(true)
	var lock_token := overlay.acquire_global_lock(&"save")
	var saved := false
	if operation == &"new_game":
		saved = await SaveService.new_game()
	elif operation == &"chapter_state":
		var update_value: Variant = payload.get(
			"chapter_state_update",
			{}
		)
		if update_value is Dictionary:
			saved = await SaveService.update_chapter_state(
				update_value as Dictionary
			)
	elif operation == &"save_prologue":
		saved = await SaveService.update_progress(
			"第一章 · 第一声",
			0,
			3,
			&"narrative"
		)
	elif (
		operation == &"save_result"
		and StringName(payload.get("chapter_id", &""))
		== &"C01"
	):
		saved = await SaveService.update_progress(
			"第一章 · 第一声",
			34,
			3,
			&"narrative"
		)
	else:
		saved = await SaveService.update_progress(
			"第一章 · 风铃镇",
			34,
			18,
			&"narrative"
		)
	save_navigation_running = false

	if not saved:
		_set_current_save_lock(false)
		SceneRouter.cancel_pending_request(&"save_failed")
		_show_save_error()
		overlay.release_global_lock(lock_token)
		return

	pending_save_navigation.clear()
	overlay.release_global_lock(lock_token)
	await _replace_screen(route, payload, replace_current)


func _on_screen_navigation(route: StringName, payload: Dictionary) -> void:
	if route == &"back":
		SceneRouter.back()
		return
	var replace_current: bool = route == &"result" or bool(payload.get("replace", false))
	SceneRouter.go(route, payload, replace_current)


func _replace_screen(
	route: StringName,
	payload: Dictionary,
	replace_current: bool = false,
	back_navigation: bool = false,
	allow_unrequested: bool = false
) -> void:
	if not SCREEN_SCENES.has(route):
		SceneRouter.cancel_pending_request(
			SceneRouter.REASON_UNKNOWN_ROUTE
		)
		overlay.show_toast("未知页面：" + str(route), &"error")
		return
	if not SceneRouter.begin_transition(
		route,
		payload,
		replace_current,
		back_navigation,
		allow_unrequested
	):
		return
	transition_running = true
	var lock_token := overlay.acquire_global_lock(
		&"scene_transition"
	)
	await overlay.fade_to(1.0)
	if current_screen != null:
		current_screen.queue_free()
	current_route = route
	current_payload = payload.duplicate(true)
	var screen_scene := _screen_scene(route, payload)
	if screen_scene == null:
		SceneRouter.cancel_transition(&"invalid_scene")
		overlay.release_global_lock(lock_token)
		transition_running = false
		overlay.show_toast("目标场景无法读取。", &"error")
		return
	current_screen = screen_scene.instantiate()
	current_screen.set_meta(
		"route_payload",
		current_payload.duplicate(true)
	)
	_connect_screen(current_screen)
	active_screen_root.add_child(current_screen)
	await get_tree().process_frame
	await overlay.fade_to(0.0)
	SceneRouter.complete_transition()
	current_route = SceneRouter.current_route()
	current_payload = SceneRouter.current_payload()
	route_stack = SceneRouter.history_routes()
	overlay.release_global_lock(lock_token)
	transition_running = false


func _connect_screen(screen: Control) -> void:
	if screen.has_signal("navigate_requested"):
		screen.navigate_requested.connect(_on_screen_navigation)
	if screen.has_signal("overlay_requested"):
		screen.overlay_requested.connect(_on_overlay_requested)
	if screen.has_signal("toast_requested"):
		screen.toast_requested.connect(overlay.show_toast)
	if screen.has_signal("retry_requested"):
		screen.retry_requested.connect(func() -> void: overlay.show_toast("正在重新尝试…"))


func _on_overlay_requested(kind: StringName, payload: Dictionary) -> void:
	overlay.show_modal(kind, payload)


func _on_location_entry_requested(payload: Dictionary) -> void:
	SceneRouter.go(&"location", payload)


func _screen_scene(
	route: StringName,
	payload: Dictionary
) -> PackedScene:
	var fallback := SCREEN_SCENES.get(route) as PackedScene
	if route not in [&"location", &"seion_chapter"]:
		return fallback
	var path := str(payload.get("scene_path", ""))
	if path.is_empty() or not ResourceLoader.exists(
		path,
		"PackedScene"
	):
		return fallback
	var resource := ResourceLoader.load(path, "PackedScene")
	if resource is PackedScene:
		return resource as PackedScene
	return fallback


func _on_back_requested() -> void:
	if transition_running:
		SceneRouter.cancel_pending_request(&"app_busy")
		return
	if current_route == &"bootstrap":
		SceneRouter.cancel_pending_request(&"bootstrap_locked")
		return
	if overlay.is_modal_open():
		overlay.close_modal()
		SceneRouter.cancel_pending_request(&"modal_closed")
		return
	if current_screen != null and current_screen.has_method("handle_back"):
		if current_screen.call("handle_back"):
			SceneRouter.cancel_pending_request(
				&"screen_handled"
			)
			return
	var previous := SceneRouter.peek_back_entry()
	if not previous.is_empty():
		await _replace_screen(
			StringName(previous.get("route", &"main_menu")),
			_extract_route_payload(previous),
			true,
			true
		)
	elif current_route != &"main_menu":
		await _replace_screen(&"main_menu", {}, true, true)
	else:
		SceneRouter.cancel_pending_request(&"root_reached")
		overlay.show_modal(&"help", {"title": "旅途仍在继续", "body": "可从菜单继续探索。"})


func _on_modal_action(action: StringName) -> void:
	if action == &"abandon":
		SceneRouter.go(&"narrative", {"after_battle": false}, true)
	elif action == &"retry_save":
		_retry_pending_save_navigation()


func _retry_pending_save_navigation() -> void:
	if pending_save_navigation.is_empty() or save_navigation_running:
		return
	save_navigation_running = true
	_set_current_save_lock(true)
	overlay.close_modal()
	var lock_token := overlay.acquire_global_lock(&"save_retry")
	var saved: bool = await SaveService.retry_last_operation()
	save_navigation_running = false

	if not saved:
		_set_current_save_lock(false)
		_show_save_error()
		overlay.release_global_lock(lock_token)
		return

	var route := StringName(
		pending_save_navigation.get("route", &"main_menu")
	)
	var payload: Dictionary = pending_save_navigation.get(
		"payload",
		{}
	)
	var replace_current := bool(
		pending_save_navigation.get("replace_current", false)
	)
	pending_save_navigation.clear()
	overlay.release_global_lock(lock_token)
	await _replace_screen(
		route,
		payload,
		replace_current,
		false,
		true
	)


func _show_save_error() -> void:
	overlay.show_modal(
		&"error",
		{
			"title": "回声尚未保存",
			"body": SaveService.last_error_message,
			"action": &"retry_save",
		}
	)


func _set_current_save_lock(locked: bool) -> void:
	if (
		current_screen != null
		and current_screen.has_method("set_save_operation_locked")
	):
		current_screen.call("set_save_operation_locked", locked)


func _extract_route_payload(entry: Dictionary) -> Dictionary:
	var payload: Variant = entry.get("payload", {})
	if payload is Dictionary:
		return (payload as Dictionary).duplicate(true)
	return {}


func _unhandled_input(event: InputEvent) -> void:
	if InputFocusPolicy.is_back_event(event):
		get_viewport().set_input_as_handled()
		SceneRouter.back()
