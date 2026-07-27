extends Control

const BOOTSTRAP_VIEW_SCENE := preload("res://app/bootstrap/bootstrap_view.tscn")
const SCREEN_SCENES := {
	&"main_menu": preload("res://app/main_menu/main_menu.tscn"),
	&"home": preload("res://features/home/home_screen.tscn"),
	&"chapter": preload("res://features/story/chapter_select_screen.tscn"),
	&"narrative": preload("res://features/narrative/narrative_screen.tscn"),
	&"vocabulary": preload("res://features/vocabulary/vocabulary_screen.tscn"),
	&"battle": preload("res://features/battle/scenes/battle_screen.tscn"),
	&"result": preload("res://features/battle/ui/battle_result_screen.tscn"),
}

@onready var active_screen_root: Control = $ActiveScreenRoot
@onready var overlay: CommonOverlayLayer = $CommonOverlayLayer

var current_screen: Control
var current_route: StringName = &"bootstrap"
var route_stack: Array[StringName] = []
var transition_running := false
var bootstrap_view: BootstrapView
var bootstrap_loader: MockBootstrapLoader
var bootstrap_controller: BootstrapController


func _ready() -> void:
	UIFactory.full_rect(self)
	SceneRouter.navigation_requested.connect(_on_navigation_requested)
	SceneRouter.back_requested.connect(_on_back_requested)
	overlay.modal_action.connect(_on_modal_action)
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
	await _replace_screen(&"main_menu", {}, true)
	bootstrap_view = null


func _on_navigation_requested(route: StringName, payload: Dictionary, replace_current: bool) -> void:
	if transition_running:
		return
	if payload.get("new_game", false):
		SaveService.new_game()
	if payload.get("save_result", false):
		SaveService.update_progress("第一章 · 风铃镇", 34, 18)
	await _replace_screen(route, payload, replace_current)


func _on_screen_navigation(route: StringName, payload: Dictionary) -> void:
	if route == &"back":
		SceneRouter.back()
		return
	var replace_current: bool = route == &"result" or bool(payload.get("replace", false))
	SceneRouter.go(route, payload, replace_current)


func _replace_screen(route: StringName, payload: Dictionary, replace_current: bool = false) -> void:
	if not SCREEN_SCENES.has(route):
		overlay.show_toast("未知页面：" + str(route), &"error")
		return
	transition_running = true
	overlay.set_global_lock(true)
	await overlay.fade_to(1.0)
	if current_screen != null:
		current_screen.queue_free()
	if current_route != &"bootstrap" and current_route != route and not replace_current:
		route_stack.push_back(current_route)
	current_route = route
	current_screen = SCREEN_SCENES[route].instantiate()
	current_screen.set_meta("route_payload", payload)
	_connect_screen(current_screen)
	active_screen_root.add_child(current_screen)
	await get_tree().process_frame
	await overlay.fade_to(0.0)
	overlay.set_global_lock(false)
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


func _on_back_requested() -> void:
	if transition_running:
		return
	if current_route == &"bootstrap":
		return
	if overlay.is_modal_open():
		overlay.close_modal()
		return
	if current_screen != null and current_screen.has_method("handle_back"):
		if current_screen.call("handle_back"):
			return
	if not route_stack.is_empty():
		var previous: StringName = route_stack.pop_back()
		await _replace_screen(previous, {}, true)
	elif current_route != &"main_menu":
		await _replace_screen(&"main_menu", {}, true)
	else:
		overlay.show_modal(&"help", {"title": "旅途仍在继续", "body": "可从菜单继续探索。"})


func _on_modal_action(action: StringName) -> void:
	if action == &"abandon":
		SceneRouter.go(&"narrative", {"after_battle": false}, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_pause"):
		get_viewport().set_input_as_handled()
		SceneRouter.back()
