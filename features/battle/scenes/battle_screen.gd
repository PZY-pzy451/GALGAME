extends ScreenBase

const ACTION_ITEM_SCENE := preload("res://features/battle/ui/action_item_view.tscn")
const QUESTION_SCENE := preload("res://features/battle/ui/question_overlay.tscn")
const FEEDBACK_SCENE := preload("res://features/battle/ui/feedback_overlay.tscn")
const DETAIL_SCENE := preload("res://features/battle/ui/action_item_detail_overlay.tscn")
const PAUSE_SCENE := preload("res://features/battle/ui/battle_pause_overlay.tscn")

var phase := "PLANNING"
var turn := 1
var energy := 3
var enemy_hp := 100
var queued_items: Array[StringName] = [&"", &"", &""]
var action_slots: Array[ActionSlot] = []
var card_views: Dictionary = {}
var item_data: Dictionary = {}
var confirm_button: Button
var end_turn_button: Button
var recall_button: Button
var energy_label: Label
var phase_label: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var question_overlay: QuestionOverlay
var feedback_overlay: FeedbackOverlay
var detail_overlay: ActionItemDetailOverlay
var pause_overlay: BattlePauseOverlay

const HAND_ITEMS := [
	{"item_id": &"echo_step", "display_name": "回声步", "cost": 1, "short_description": "让脚步与声音同步，准备回应。"},
	{"item_id": &"wind_guard", "display_name": "风音屏障", "cost": 1, "short_description": "聚拢风中的声音，形成短暂保护。"},
	{"item_id": &"clear_tone", "display_name": "澄澈音", "cost": 1, "short_description": "把失真的音节还原为清晰轮廓。"},
	{"item_id": &"resonance", "display_name": "心之共鸣", "cost": 2, "short_description": "让旅者与希音的声音短暂重合。"},
	{"item_id": &"listen", "display_name": "凝神聆听", "cost": 0, "short_description": "停下来听见细微差别。"},
]


func _background_variant() -> int:
	return 0


func _build(root: Control) -> void:
	_build_top_hud(root)
	_build_world(root)
	_build_action_area(root)
	_build_overlays()
	call_deferred("_refresh_queue")


func _build_top_hud(root: Control) -> void:
	var player_hud := UIFactory.panel(Color("#17213DF2"), 20, Color("#56D7C455"))
	player_hud.name = "PlayerHUD"
	UIFactory.place(player_hud, Vector2(0, 0), Vector2(500, 90))
	root.add_child(player_hud)
	var player_stack := UIFactory.vbox(4)
	player_hud.add_child(player_stack)
	var player_row := UIFactory.hbox(12)
	player_stack.add_child(player_row)
	var player_name := UIFactory.label("旅者 · 心音", 22, UIFactory.MINT, &"bold")
	player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_row.add_child(player_name)
	var player_value := UIFactory.label("100 / 100　盾 0", 20, UIFactory.INK)
	player_value.custom_minimum_size.x = 175
	player_value.autowrap_mode = TextServer.AUTOWRAP_OFF
	player_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player_row.add_child(player_value)
	player_stack.add_child(UIFactory.progress(100, UIFactory.MINT))

	var resonance := UIFactory.panel(Color("#241E43F2"), 18, Color("#8276E866"))
	resonance.name = "ResonanceMeter"
	resonance.set_anchors_preset(Control.PRESET_CENTER_TOP)
	resonance.position = Vector2(-200, 0)
	resonance.size = Vector2(400, 72)
	root.add_child(resonance)
	var resonance_row := UIFactory.hbox(8)
	resonance.add_child(resonance_row)
	var resonance_title := UIFactory.label("共鸣", 20, UIFactory.VIOLET, &"bold")
	resonance_title.custom_minimum_size.x = 60
	resonance_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	resonance_row.add_child(resonance_title)
	for i in range(5):
		var orb := UIFactory.label("◆", 26, UIFactory.MINT if i < 2 else Color("#4B5270"))
		orb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		orb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resonance_row.add_child(orb)

	var functions := UIFactory.hbox(10)
	functions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	functions.position = Vector2(-250, 0)
	functions.size = Vector2(250, 64)
	root.add_child(functions)
	var help := UIFactory.icon_button("?", "战斗帮助")
	help.pressed.connect(func() -> void: emit_overlay(&"help"))
	functions.add_child(help)
	var terms := UIFactory.icon_button("あ", "词条说明")
	terms.pressed.connect(func() -> void: emit_navigation(&"vocabulary"))
	functions.add_child(terms)
	var pause := UIFactory.icon_button("Ⅱ", "暂停")
	pause.name = "PauseButton"
	pause.pressed.connect(_open_pause)
	functions.add_child(pause)

	var enemy_hud := UIFactory.panel(Color("#301B32F2"), 20, Color("#FF8E8766"))
	enemy_hud.name = "EnemyHUD"
	enemy_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	enemy_hud.position = Vector2(-610, 92)
	enemy_hud.size = Vector2(610, 96)
	root.add_child(enemy_hud)
	var enemy_stack := UIFactory.vbox(4)
	enemy_hud.add_child(enemy_stack)
	var enemy_row := UIFactory.hbox(12)
	enemy_stack.add_child(enemy_row)
	var enemy_name := UIFactory.label("失真回声 · 漂游体", 22, UIFactory.CORAL, &"bold")
	enemy_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_row.add_child(enemy_name)
	enemy_hp_label = UIFactory.label("100 / 100", 20, UIFactory.INK)
	enemy_hp_label.custom_minimum_size.x = 120
	enemy_hp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	enemy_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_row.add_child(enemy_hp_label)
	enemy_hp_bar = UIFactory.progress(100, UIFactory.CORAL)
	enemy_stack.add_child(enemy_hp_bar)


func _build_world(root: Control) -> void:
	var player := _battle_character("PlayerVisualRoot", "旅\n者", UIFactory.MINT)
	UIFactory.place(player, Vector2(44, 236), Vector2(480, 400))
	root.add_child(player)
	var companion := UIFactory.badge("希音：聆听它的开端！", UIFactory.CORAL)
	companion.name = "CompanionVisualRoot"
	UIFactory.place(companion, Vector2(0, 610), Vector2(360, 54))
	root.add_child(companion)
	var enemy := _battle_character("EnemyVisualRoot", "歪\n音", UIFactory.CORAL)
	UIFactory.place(enemy, Vector2(1250, 204), Vector2(500, 340))
	root.add_child(enemy)
	var intent := UIFactory.panel(Color("#301B32E8"), 18, Color("#FF8E8755"))
	intent.name = "EnemyIntentPanel"
	UIFactory.place(intent, Vector2(1342, 536), Vector2(420, 118))
	root.add_child(intent)
	var intent_text := UIFactory.label("下一行动\n噪声冲击 · 心音 -8", 20, UIFactory.CORAL)
	intent_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intent.add_child(intent_text)
	phase_label = UIFactory.badge("PLANNING · 规划阶段", UIFactory.GOLD).get_child(0) as Label
	var phase_panel := phase_label.get_parent()
	phase_panel.name = "PhaseIndicator"
	phase_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	phase_panel.position = Vector2(-150, 88)
	phase_panel.size = Vector2(300, 44)
	root.add_child(phase_panel)


func _battle_character(node_name: String, glyph: String, color: Color) -> PanelContainer:
	var panel := UIFactory.panel(Color(color, 0.09), 150, Color(color, 0.30))
	panel.name = node_name
	var glyph_label := UIFactory.label(glyph, 68, color, &"bold")
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(glyph_label)
	return panel


func _build_action_area(root: Control) -> void:
	var queue_panel := UIFactory.panel(Color("#11182EF2"), 18, Color("#8276E866"))
	queue_panel.name = "ActionQueuePanel"
	UIFactory.place(queue_panel, Vector2(584, 570), Vector2(656, 104))
	root.add_child(queue_panel)
	var queue_row := UIFactory.hbox(14)
	queue_panel.add_child(queue_row)
	for i in range(3):
		var slot := ActionSlot.new()
		slot.name = "ActionSlot%s" % ["A", "B", "C"][i]
		slot.slot_index = i
		slot.custom_minimum_size = Vector2(190, 72)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.item_dropped.connect(_queue_item)
		slot.slot_pressed.connect(_on_slot_pressed)
		queue_row.add_child(slot)
		action_slots.append(slot)

	var energy_panel := UIFactory.panel(Color("#173C43EC"), 70, Color("#56D7C477"))
	energy_panel.name = "EnergyWidget"
	UIFactory.place(energy_panel, Vector2(0, 760), Vector2(150, 150))
	root.add_child(energy_panel)
	energy_label = UIFactory.label("3 / 3\n声能", 30, UIFactory.MINT, &"bold")
	energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	energy_panel.add_child(energy_label)
	var draw_button := UIFactory.button("抽取\n12", UIFactory.VIOLET, true)
	draw_button.name = "DrawPileButton"
	UIFactory.place(draw_button, Vector2(168, 838), Vector2(100, 132))
	draw_button.pressed.connect(func() -> void: emit_toast("剩余 12 个行动项"))
	root.add_child(draw_button)
	var discard_button := UIFactory.button("历史\n0", UIFactory.VIOLET, true)
	discard_button.name = "DiscardPileButton"
	UIFactory.place(discard_button, Vector2(1518, 838), Vector2(100, 132))
	discard_button.pressed.connect(func() -> void: emit_toast("尚无行动历史"))
	root.add_child(discard_button)

	var hand := HandLayout.new()
	hand.name = "HandPanel"
	UIFactory.place(hand, Vector2(256, 694), Vector2(1250, 300))
	root.add_child(hand)
	for data in HAND_ITEMS:
		var card := ACTION_ITEM_SCENE.instantiate() as ActionItemView
		card.name = "ActionItem_%s" % str(data.item_id)
		card.setup(data)
		card.hand_item_selected.connect(_on_hand_item_selected)
		card.detail_requested.connect(_show_item_detail)
		hand.add_child(card)
		card_views[data.item_id] = card
		item_data[data.item_id] = data

	var action_buttons := UIFactory.vbox(12)
	action_buttons.name = "ActionButtonGroup"
	UIFactory.place(action_buttons, Vector2(1640, 690), Vector2(184, 280))
	root.add_child(action_buttons)
	confirm_button = UIFactory.button("确认行动", UIFactory.MINT)
	confirm_button.name = "ConfirmActionsButton"
	confirm_button.disabled = true
	confirm_button.pressed.connect(_confirm_actions)
	action_buttons.add_child(confirm_button)
	end_turn_button = UIFactory.button("结束回合", UIFactory.CORAL)
	end_turn_button.name = "EndTurnButton"
	end_turn_button.disabled = true
	end_turn_button.pressed.connect(_finish_battle)
	action_buttons.add_child(end_turn_button)
	recall_button = UIFactory.button("撤回", UIFactory.VIOLET, true)
	recall_button.name = "RecallButton"
	recall_button.disabled = true
	recall_button.pressed.connect(_recall_last)
	action_buttons.add_child(recall_button)


func _build_overlays() -> void:
	question_overlay = QUESTION_SCENE.instantiate()
	question_overlay.visible = false
	question_overlay.answer_submitted.connect(_on_answer_submitted)
	question_overlay.play_audio_requested.connect(_play_question_audio)
	add_child(question_overlay)
	feedback_overlay = FEEDBACK_SCENE.instantiate()
	feedback_overlay.visible = false
	feedback_overlay.feedback_completed.connect(_on_feedback_completed)
	feedback_overlay.replay_requested.connect(func() -> void: AudioService.play_voice(&"question_a"))
	add_child(feedback_overlay)
	detail_overlay = DETAIL_SCENE.instantiate()
	add_child(detail_overlay)
	pause_overlay = PAUSE_SCENE.instantiate()
	pause_overlay.pause_action_requested.connect(_on_pause_action)
	add_child(pause_overlay)


func _on_hand_item_selected(item_id: StringName) -> void:
	if phase != "PLANNING":
		return
	var existing := queued_items.find(item_id)
	if existing >= 0:
		queued_items[existing] = &""
	else:
		var empty_slot := queued_items.find(&"")
		if empty_slot < 0:
			emit_toast("三个行动槽已经排满", &"warning")
			return
		var data: Dictionary = item_data[item_id]
		var spent := _queued_cost() + int(data.cost)
		if spent > energy:
			emit_toast("声能不足", &"warning")
			return
		queued_items[empty_slot] = item_id
	_refresh_queue()


func _queue_item(item_id: StringName, slot_index: int) -> void:
	if phase != "PLANNING":
		return
	var existing := queued_items.find(item_id)
	if existing >= 0:
		queued_items[existing] = &""
	var displaced := queued_items[slot_index]
	if displaced != &"":
		queued_items[slot_index] = &""
	var projected_cost := _queued_cost() + int(item_data[item_id].cost)
	if projected_cost > energy:
		emit_toast("声能不足，无法放入该槽", &"warning")
		if displaced != &"":
			queued_items[slot_index] = displaced
		return
	queued_items[slot_index] = item_id
	_refresh_queue()


func _on_slot_pressed(slot_index: int) -> void:
	if queued_items[slot_index] != &"":
		queued_items[slot_index] = &""
		_refresh_queue()


func _recall_last() -> void:
	for index in range(queued_items.size() - 1, -1, -1):
		if queued_items[index] != &"":
			queued_items[index] = &""
			break
	_refresh_queue()


func _refresh_queue() -> void:
	var used := 0
	for i in range(queued_items.size()):
		var item_id := queued_items[i]
		if i < action_slots.size() and is_instance_valid(action_slots[i]):
			action_slots[i].set_item(item_id, item_data[item_id].display_name if item_id != &"" else "")
		if item_id != &"":
			used += int(item_data[item_id].cost)
	for key in card_views:
		var queue_index := queued_items.find(key)
		var card: ActionItemView = card_views[key]
		card.set_selected(queue_index >= 0, queue_index)
	energy_label.text = "%d / %d\n声能" % [energy - used, energy]
	var queue_is_empty := queued_items.all(func(value: StringName) -> bool: return value == &"")
	confirm_button.disabled = queue_is_empty
	recall_button.disabled = queue_is_empty


func _queued_cost() -> int:
	var total := 0
	for item_id in queued_items:
		if item_id != &"":
			total += int(item_data[item_id].cost)
	return total


func _confirm_actions() -> void:
	if phase != "PLANNING" or queued_items.all(func(value: StringName) -> bool: return value == &""):
		return
	phase = "QUESTION"
	phase_label.text = "QUESTION · 回应声音"
	confirm_button.disabled = true
	recall_button.disabled = true
	question_overlay.reset_question()
	question_overlay.visible = true


func _play_question_audio(audio_key: StringName, slow: bool) -> void:
	if not AudioService.play_voice(audio_key, slow):
		emit_toast("语音正在播放，请稍候")


func _on_answer_submitted(option_id: StringName) -> void:
	phase = "FEEDBACK"
	phase_label.text = "FEEDBACK · 声音反馈"
	var correct := option_id == &"a"
	var tween := create_tween()
	tween.tween_property(question_overlay, "modulate:a", 0.0, 0.18)
	await tween.finished
	question_overlay.visible = false
	question_overlay.modulate.a = 1.0
	feedback_overlay.visible = true
	feedback_overlay.present(correct, str(option_id))


func _on_feedback_completed() -> void:
	feedback_overlay.visible = false
	enemy_hp = max(enemy_hp - 40, 0)
	enemy_hp_bar.value = enemy_hp
	enemy_hp_label.text = "%d / 100" % enemy_hp
	phase = "TURN_END"
	phase_label.text = "TURN END · 回声稳定"
	end_turn_button.disabled = false
	emit_toast("回声已稳定，可以结束回合")


func _finish_battle() -> void:
	if phase != "TURN_END":
		return
	phase = "RESULT"
	emit_navigation(&"result", {"save_result": true, "replace": true})


func _show_item_detail(item_id: StringName) -> void:
	if item_data.has(item_id):
		detail_overlay.show_detail(item_data[item_id])


func _open_pause() -> void:
	if phase in ["QUESTION", "FEEDBACK", "RESULT"]:
		emit_toast("请先完成当前声音回应", &"warning")
		return
	pause_overlay.open_pause(turn, phase)


func _on_pause_action(action: StringName) -> void:
	match action:
		&"resume":
			pause_overlay.close_pause()
		&"settings":
			emit_overlay(&"settings")
		&"restart":
			pause_overlay.close_pause()
			_restart_battle()
		&"abandon":
			pause_overlay.close_pause()
			emit_overlay(&"confirm_abandon")


func _restart_battle() -> void:
	phase = "PLANNING"
	turn = 1
	enemy_hp = 100
	enemy_hp_bar.value = 100
	enemy_hp_label.text = "100 / 100"
	phase_label.text = "PLANNING · 规划阶段"
	queued_items = [&"", &"", &""]
	end_turn_button.disabled = true
	_refresh_queue()
	emit_toast("战斗已从安全检查点重新开始")


func handle_back() -> bool:
	if detail_overlay.visible:
		detail_overlay.hide_detail()
		return true
	if pause_overlay.visible:
		pause_overlay.close_pause()
		return true
	if phase in ["QUESTION", "FEEDBACK"]:
		emit_toast("请先完成当前声音回应", &"warning")
		return true
	_open_pause()
	return true
