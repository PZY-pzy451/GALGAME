extends Control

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


func _ready() -> void:
	UIFactory.full_rect(self)
	SceneRouter.navigation_requested.connect(_on_navigation_requested)
	SceneRouter.back_requested.connect(_on_back_requested)
	overlay.modal_action.connect(_on_modal_action)
	call_deferred("_run_bootstrap")


func _run_bootstrap() -> void:
	var loading := _create_loading_screen()
	current_screen = loading
	active_screen_root.add_child(loading)
	var bar := loading.find_child("LoadingProgressBar", true, false) as ProgressBar
	var status := loading.find_child("LoadingStatusLabel", true, false) as Label
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void:
		bar.value = value
		if value < 35.0:
			status.text = "正在校验声音档案…"
		elif value < 72.0:
			status.text = "正在连接异世界回声…"
		else:
			status.text = "正在准备旅途…"
	, 0.0, 100.0, 1.15)
	await tween.finished
	await get_tree().create_timer(0.18).timeout
	await _replace_screen(&"main_menu", {}, true)


func _create_loading_screen() -> Control:
	var screen := Control.new()
	screen.name = "BootstrapView"
	UIFactory.full_rect(screen)
	var backdrop := AuroraBackdrop.new()
	backdrop.variant = 2
	UIFactory.full_rect(backdrop)
	screen.add_child(backdrop)
	var stack := UIFactory.vbox(18)
	stack.set_anchors_preset(Control.PRESET_CENTER)
	stack.position = Vector2(-350, -175)
	stack.size = Vector2(700, 350)
	screen.add_child(stack)
	var sigil := UIFactory.label("あ", 92, UIFactory.MINT, &"bold")
	sigil.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(sigil)
	var title := UIFactory.label("五十音异世界", 54, UIFactory.INK, &"bold")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	var subtitle := UIFactory.label("失 落 的 声 音", 24, UIFactory.GOLD)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)
	var bar := UIFactory.progress(0, UIFactory.MINT)
	bar.name = "LoadingProgressBar"
	stack.add_child(bar)
	var status := UIFactory.label("正在校验声音档案…", 22, UIFactory.MUTED)
	status.name = "LoadingStatusLabel"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(status)
	var company := UIFactory.label("沧州旅者教育科技有限公司  ·  V5.0.0", 18, Color("#7E89A8"))
	company.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	company.position = Vector2(48, -68)
	company.size = Vector2(720, 36)
	screen.add_child(company)
	return screen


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
