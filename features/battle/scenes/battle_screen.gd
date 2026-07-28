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
var controller: BattleScreenController
var battle_view_model: BattleViewModel
var queued_items: Array[StringName] = [&"", &"", &""]
var action_slots: Array[ActionSlot] = []
var card_views: Dictionary = {}
var item_data: Dictionary = {}
var confirm_button: Button
var end_turn_button: Button
var recall_button: Button
var energy_label: Label
var phase_label: Label
var player_hp_bar: ProgressBar
var player_hp_label: Label
var player_name_label: Label
var player_status_list: VBoxContainer
var resonance_orbs: Array[Label] = []
var companion_label: Label
var enemy_intent_title: Label
var enemy_intent_detail: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var enemy_name_label: Label
var question_overlay: QuestionOverlay
var feedback_overlay: FeedbackOverlay
var detail_overlay: ActionItemDetailOverlay
var pause_overlay: BattlePauseOverlay
var route_payload: Dictionary = {}
var story_flags: Dictionary = {}
var is_c01_battle: bool = false
var c01_battle_config: Dictionary = {}
var c01_questions: Array[Dictionary] = []
var current_question: Dictionary = {}
var current_answer_correct: bool = false
var current_answer_text: String = ""

const HAND_ITEMS: Array[Dictionary] = [
	{"item_id": &"echo_step", "display_name": "回声步", "cost": 1, "short_description": "让脚步与声音同步，准备回应。"},
	{"item_id": &"wind_guard", "display_name": "风音屏障", "cost": 1, "short_description": "聚拢风中的声音，形成短暂保护。"},
	{"item_id": &"clear_tone", "display_name": "澄澈音", "cost": 1, "short_description": "把失真的音节还原为清晰轮廓。"},
	{"item_id": &"resonance", "display_name": "心之共鸣", "cost": 2, "short_description": "让旅者与希音的声音短暂重合。"},
	{"item_id": &"listen", "display_name": "凝神聆听", "cost": 0, "short_description": "停下来听见细微差别。"},
]


func _background_variant() -> int:
	return 0


func _load_route_configuration() -> void:
	route_payload = _dictionary_value(
		get_meta("route_payload", {})
	)
	story_flags = _dictionary_value(
		route_payload.get("story_flags", {})
	)
	is_c01_battle = (
		StringName(route_payload.get("chapter_id", &""))
		== &"C01"
		and StringName(route_payload.get("encounter_id", &""))
		== &"ENC-01"
	)
	if not is_c01_battle:
		return
	var loaded := ChapterOneBattleLoader.new().load_config()
	if not bool(loaded.get("ok", false)):
		var errors: Array[String] = _string_array(
			loaded.get("errors", [])
		)
		push_error(
			"C01 战斗配置加载失败：%s"
			% (errors[0] if not errors.is_empty() else "未知错误")
		)
		is_c01_battle = false
		return
	c01_battle_config = _dictionary_value(
		loaded.get("data", {})
	)
	c01_questions = _typed_dictionaries(
		c01_battle_config.get("questions", [])
	)


func _battle_mock() -> Dictionary:
	if is_c01_battle:
		return _dictionary_value(
			c01_battle_config.get("mock", {})
		)
	return {}


func _battle_action_items() -> Array[Dictionary]:
	if is_c01_battle:
		return _typed_dictionaries(
			c01_battle_config.get("action_items", [])
		)
	return HAND_ITEMS.duplicate(true)


func _question_for_turn(turn_number: int) -> Dictionary:
	if is_c01_battle:
		var index := clampi(
			turn_number - 1,
			0,
			c01_questions.size() - 1
		)
		if index >= 0 and index < c01_questions.size():
			return c01_questions[index].duplicate(true)
	return QuestionController.DEFAULT_QUESTION.duplicate(true)


func _c01_result_data() -> Dictionary:
	return _dictionary_value(
		c01_battle_config.get("result", {})
	)


func _typed_dictionaries(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for entry: Variant in value:
			if entry is Dictionary:
				result.append(
					(entry as Dictionary).duplicate(true)
				)
	return result


func _dictionary_value(value: Variant) -> Dictionary:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	return {}


func _string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for entry: Variant in value:
			result.append(str(entry))
	return result


func _build(root: Control) -> void:
	_load_route_configuration()
	controller = BattleScreenController.new(
		_battle_mock()
	)
	controller.view_model_changed.connect(_apply_battle_view_model)
	controller.action_queue_changed.connect(
		_on_action_queue_changed
	)
	controller.action_rejected.connect(
		func(reason: String) -> void:
			emit_toast(reason, &"warning")
	)
	_build_top_hud(root)
	_build_world(root)
	var action_items := _battle_action_items()
	_build_action_area(root, action_items)
	controller.configure_action_items(action_items, 3, energy)
	_build_overlays()
	_apply_battle_view_model(controller.current_view_model)
	call_deferred("_refresh_queue")


func _build_top_hud(root: Control) -> void:
	var player_hud := Control.new()
	player_hud.name = "PlayerHUD"
	UIFactory.place(player_hud, Vector2(-24, -14), Vector2(500, 88))
	root.add_child(player_hud)
	var player_surface := UIFactory.panel(
		Color("#17213DF2"),
		20,
		Color("#56D7C455")
	)
	player_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_hud.add_child(player_surface)
	UIFactory.full_rect(player_surface)
	player_name_label = UIFactory.label(
		"旅者 · 心音",
		22,
		UIFactory.MINT,
		&"bold"
	)
	player_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_hud.add_child(player_name_label)
	UIFactory.place(
		player_name_label,
		Vector2(24, 10),
		Vector2(250, 38)
	)
	player_hp_label = UIFactory.label("100 / 100　盾 0", 20, UIFactory.INK)
	player_hp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	player_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_hud.add_child(player_hp_label)
	UIFactory.place(
		player_hp_label,
		Vector2(280, 10),
		Vector2(196, 38)
	)
	player_hp_bar = UIFactory.progress(100, UIFactory.MINT)
	player_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_hud.add_child(player_hp_bar)
	UIFactory.place(
		player_hp_bar,
		Vector2(24, 56),
		Vector2(452, 18)
	)

	var statuses := UIFactory.panel(
		Color("#121C34E8"),
		18,
		Color("#56D7C433")
	)
	statuses.name = "PlayerStatusPanel"
	UIFactory.place(statuses, Vector2(-24, 94), Vector2(280, 230))
	root.add_child(statuses)
	player_status_list = UIFactory.vbox(8)
	statuses.add_child(player_status_list)

	var resonance := UIFactory.panel(Color("#241E43F2"), 18, Color("#8276E866"))
	resonance.name = "ResonanceMeter"
	resonance.set_anchors_preset(Control.PRESET_CENTER_TOP)
	resonance.position = Vector2(-200, -16)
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
		resonance_orbs.append(orb)

	var functions := Control.new()
	functions.name = "BattleTopFunctions"
	UIFactory.place(functions, Vector2(1560, -14), Vector2(264, 64))
	root.add_child(functions)
	var help := UIFactory.icon_button("?", "战斗帮助")
	help.name = "BattleHelpButton"
	help.pressed.connect(func() -> void: emit_overlay(&"help"))
	functions.add_child(help)
	UIFactory.place(help, Vector2(0, -5), Vector2(80, 74))
	var terms := UIFactory.icon_button("あ", "词条说明")
	terms.name = "BattleVocabularyButton"
	terms.pressed.connect(func() -> void: emit_navigation(&"vocabulary"))
	functions.add_child(terms)
	UIFactory.place(terms, Vector2(92, -5), Vector2(80, 74))
	var pause := UIFactory.icon_button("Ⅱ", "暂停")
	pause.name = "PauseButton"
	pause.pressed.connect(_open_pause)
	functions.add_child(pause)
	UIFactory.place(pause, Vector2(184, -5), Vector2(80, 74))

	var enemy_hud := Control.new()
	enemy_hud.name = "EnemyHUD"
	UIFactory.place(enemy_hud, Vector2(1192, 80), Vector2(610, 96))
	root.add_child(enemy_hud)
	var enemy_surface := UIFactory.panel(
		Color("#301B32F2"),
		20,
		Color("#FF8E8766")
	)
	enemy_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_hud.add_child(enemy_surface)
	UIFactory.full_rect(enemy_surface)
	enemy_name_label = UIFactory.label(
		"失真回声 · 漂游体",
		22,
		UIFactory.CORAL,
		&"bold"
	)
	enemy_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_hud.add_child(enemy_name_label)
	UIFactory.place(
		enemy_name_label,
		Vector2(24, 12),
		Vector2(330, 38)
	)
	enemy_hp_label = UIFactory.label("100 / 100", 20, UIFactory.INK)
	enemy_hp_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	enemy_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	enemy_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_hud.add_child(enemy_hp_label)
	UIFactory.place(
		enemy_hp_label,
		Vector2(360, 12),
		Vector2(226, 38)
	)
	enemy_hp_bar = UIFactory.progress(100, UIFactory.CORAL)
	enemy_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_hud.add_child(enemy_hp_bar)
	UIFactory.place(
		enemy_hp_bar,
		Vector2(24, 60),
		Vector2(562, 18)
	)


func _build_world(root: Control) -> void:
	var player := _battle_character("PlayerVisualRoot", "旅\n者", UIFactory.MINT)
	UIFactory.place(player, Vector2(44, 244), Vector2(520, 430))
	root.add_child(player)
	var companion := UIFactory.panel(
		Color(UIFactory.CORAL, 0.12),
		24,
		Color(UIFactory.CORAL, 0.42)
	)
	companion.name = "CompanionVisualRoot"
	UIFactory.place(companion, Vector2(-16, 572), Vector2(230, 132))
	root.add_child(companion)
	companion_label = UIFactory.label(
		"希音\n聆听它的开端！",
		20,
		UIFactory.CORAL,
		&"bold"
	)
	companion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	companion.add_child(companion_label)
	var enemy := _battle_character("EnemyVisualRoot", "歪\n音", UIFactory.CORAL)
	UIFactory.place(enemy, Vector2(1242, 214), Vector2(520, 370))
	root.add_child(enemy)
	var intent := UIFactory.panel(Color("#301B32E8"), 18, Color("#FF8E8755"))
	intent.name = "EnemyIntentPanel"
	UIFactory.place(intent, Vector2(1342, 544), Vector2(420, 126))
	root.add_child(intent)
	var intent_stack := UIFactory.vbox(2)
	intent.add_child(intent_stack)
	enemy_intent_title = UIFactory.label(
		"下一行动 · 噪声冲击",
		20,
		UIFactory.CORAL,
		&"bold"
	)
	enemy_intent_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intent_stack.add_child(enemy_intent_title)
	enemy_intent_detail = UIFactory.label(
		"心音 -8",
		18,
		UIFactory.INK
	)
	enemy_intent_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intent_stack.add_child(enemy_intent_detail)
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


func _build_action_area(
	root: Control,
	action_items: Array[Dictionary]
) -> void:
	var queue_panel := Control.new()
	queue_panel.name = "ActionQueuePanel"
	UIFactory.place(queue_panel, Vector2(584, 588), Vector2(656, 92))
	root.add_child(queue_panel)
	var queue_surface := UIFactory.panel(
		Color("#11182EF2"),
		18,
		Color("#8276E866")
	)
	queue_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_panel.add_child(queue_surface)
	UIFactory.full_rect(queue_surface)
	for i in range(3):
		var slot := ActionSlot.new()
		slot.name = "ActionSlot%s" % ["A", "B", "C"][i]
		slot.slot_index = i
		slot.item_dropped.connect(_queue_item)
		slot.slot_pressed.connect(_on_slot_pressed)
		queue_panel.add_child(slot)
		UIFactory.place(
			slot,
			Vector2(19.0 + float(i) * 206.0, 10.0),
			Vector2(190.0, 72.0)
		)
		action_slots.append(slot)

	var energy_panel := UIFactory.panel(Color("#173C43EC"), 70, Color("#56D7C477"))
	energy_panel.name = "EnergyWidget"
	UIFactory.place(energy_panel, Vector2(-16, 788), Vector2(152, 152))
	root.add_child(energy_panel)
	energy_label = UIFactory.label("3 / 3\n声能", 30, UIFactory.MINT, &"bold")
	energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	energy_panel.add_child(energy_label)
	var draw_button := UIFactory.button(
		"行动\n%d" % action_items.size(),
		UIFactory.VIOLET,
		true
	)
	draw_button.name = "DrawPileButton"
	UIFactory.place(draw_button, Vector2(154, 868), Vector2(94, 132))
	draw_button.pressed.connect(
		func() -> void:
			emit_toast("本场使用固定的通用行动项")
	)
	root.add_child(draw_button)
	var discard_button := UIFactory.button("记录\n0", UIFactory.VIOLET, true)
	discard_button.name = "DiscardPileButton"
	UIFactory.place(discard_button, Vector2(1524, 868), Vector2(94, 132))
	discard_button.pressed.connect(func() -> void: emit_toast("尚无行动历史"))
	root.add_child(discard_button)

	var hand := HandLayout.new()
	hand.name = "HandPanel"
	UIFactory.place(hand, Vector2(256, 710), Vector2(1250, 320))
	root.add_child(hand)
	for data: Dictionary in action_items:
		var card := ACTION_ITEM_SCENE.instantiate() as ActionItemView
		card.name = "ActionItem_%s" % str(data.item_id)
		card.setup(data)
		card.hand_item_selected.connect(_on_hand_item_selected)
		card.detail_requested.connect(_show_item_detail)
		hand.add_child(card)
		card_views[data.item_id] = card
		item_data[data.item_id] = data

	var action_buttons := Control.new()
	action_buttons.name = "ActionButtonGroup"
	UIFactory.place(action_buttons, Vector2(1640, 714), Vector2(184, 252))
	root.add_child(action_buttons)
	confirm_button = V6Button.new()
	confirm_button.name = "ConfirmActionsButton"
	confirm_button.text = "确认行动"
	confirm_button.disabled = true
	confirm_button.pressed.connect(_confirm_actions)
	action_buttons.add_child(confirm_button)
	UIFactory.place(
		confirm_button,
		Vector2.ZERO,
		Vector2(184, 82)
	)
	end_turn_button = V6Button.new()
	end_turn_button.name = "EndTurnButton"
	end_turn_button.text = "结束回合"
	end_turn_button.visual_style = V6Button.VisualStyle.DANGER
	end_turn_button.disabled = true
	end_turn_button.pressed.connect(_finish_turn)
	action_buttons.add_child(end_turn_button)
	UIFactory.place(
		end_turn_button,
		Vector2(0, 96),
		Vector2(184, 82)
	)
	recall_button = V6Button.new()
	recall_button.name = "RecallButton"
	recall_button.text = "撤回"
	recall_button.visual_style = V6Button.VisualStyle.SECONDARY
	recall_button.disabled = true
	recall_button.pressed.connect(_recall_last)
	action_buttons.add_child(recall_button)
	UIFactory.place(
		recall_button,
		Vector2(0, 192),
		Vector2(184, 60)
	)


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
	controller.toggle_action(item_id)


func _queue_item(item_id: StringName, slot_index: int) -> void:
	controller.drop_action(item_id, slot_index)


func _on_slot_pressed(slot_index: int) -> void:
	controller.remove_action_at(slot_index)


func _recall_last() -> void:
	controller.recall_last_action()


func _on_action_queue_changed(
	queue: Array[StringName],
	_used_resource: int,
	_available_resource: int
) -> void:
	queued_items = queue.duplicate()
	_refresh_queue()


func _refresh_queue() -> void:
	for i in range(queued_items.size()):
		var item_id := queued_items[i]
		if i < action_slots.size() and is_instance_valid(action_slots[i]):
			action_slots[i].set_item(item_id, item_data[item_id].display_name if item_id != &"" else "")
	for key in card_views:
		var queue_index := queued_items.find(key)
		var card: ActionItemView = card_views[key]
		card.set_selected(queue_index >= 0, queue_index)
	var queue_is_empty := queued_items.all(func(value: StringName) -> bool: return value == &"")
	confirm_button.disabled = queue_is_empty
	recall_button.disabled = queue_is_empty


func _queued_cost() -> int:
	return controller.queued_action_cost()


func _confirm_actions() -> void:
	if phase != "PLANNING" or queued_items.all(func(value: StringName) -> bool: return value == &""):
		return
	current_question = _question_for_turn(turn)
	if current_question.is_empty():
		emit_toast("当前回合缺少题目数据", &"error")
		return
	phase = "QUESTION"
	controller.set_phase(
		&"QUESTION",
		str(current_question.get("phase_label", "回应声音"))
	)
	confirm_button.disabled = true
	recall_button.disabled = true
	question_overlay.reset_question(current_question)
	question_overlay.visible = true


func _play_question_audio(audio_key: StringName, slow: bool) -> void:
	if not AudioService.play_voice(audio_key, slow):
		emit_toast("语音正在播放，请稍候")


func _on_answer_submitted(option_id: StringName) -> void:
	phase = "FEEDBACK"
	controller.set_phase(&"FEEDBACK", "声音反馈")
	current_answer_text = str(option_id)
	current_answer_correct = (
		current_answer_text
		== str(current_question.get("correct_answer", "a"))
	)
	var tween := create_tween()
	tween.tween_property(question_overlay, "modulate:a", 0.0, 0.18)
	await tween.finished
	question_overlay.visible = false
	question_overlay.modulate.a = 1.0
	feedback_overlay.visible = true
	var feedback_hint := str(
		current_question.get(
			"correct_hint" if current_answer_correct else "incorrect_hint",
			"继续辨认「あ」的声音与字形。"
		)
	)
	feedback_overlay.present(
		current_answer_correct,
		current_answer_text,
		str(current_question.get("correct_display", "あ")),
		feedback_hint,
		[
			{
				"symbol": "−",
				"label": "敌方生命",
				"value": int(current_question.get("damage", 40)),
			},
		],
		"声音回应了你",
		"无害的错位魔法"
	)


func _on_feedback_completed() -> void:
	feedback_overlay.visible = false
	enemy_hp = max(
		enemy_hp - int(current_question.get("damage", 40)),
		0
	)
	controller.set_enemy_hp(enemy_hp)
	phase = "TURN_END"
	controller.set_phase(&"TURN_END", "回声稳定")
	end_turn_button.disabled = false
	emit_toast("回声已稳定，可以结束回合")


func _finish_turn() -> void:
	if phase != "TURN_END":
		return
	var next_phase := controller.complete_turn()
	phase = str(next_phase)
	if next_phase == &"RESULT":
		end_turn_button.disabled = true
		var result_payload := {
			"save_result": true,
			"replace": true,
		}
		if is_c01_battle:
			result_payload.merge(
				{
					"chapter_id": &"C01",
					"encounter_id": &"ENC-01",
					"story_node_id": &"C01_AFTER_BATTLE",
					"story_flags": story_flags.duplicate(true),
					"battle_result": _c01_result_data(),
				},
				true
			)
		emit_navigation(&"result", result_payload)
	elif next_phase == &"PLANNING":
		end_turn_button.disabled = true
		emit_toast("敌人仍在战斗，已进入下一回合")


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
	enemy_hp = int(
		_battle_mock().get("enemy", {}).get("max_hp", 100)
	)
	controller.restart()
	end_turn_button.disabled = true
	emit_toast("战斗已从安全检查点重新开始")


func _apply_battle_view_model(
	view_model: BattleViewModel
) -> void:
	battle_view_model = view_model
	var player: Dictionary = view_model.player
	player_name_label.text = "%s · %s" % [
		str(player.get("name", "旅者")),
		str(player.get("resource_name", "心音")),
	]
	var player_max := maxi(int(player.get("max_hp", 100)), 1)
	var player_hp := clampi(
		int(player.get("hp", player_max)),
		0,
		player_max
	)
	player_hp_bar.max_value = player_max
	player_hp_bar.value = player_hp
	player_hp_label.text = "%d / %d　盾 %d" % [
		player_hp,
		player_max,
		int(player.get("shield", 0)),
	]
	for child: Node in player_status_list.get_children():
		child.queue_free()
	for status: Dictionary in view_model.player_statuses.slice(
		0,
		mini(view_model.player_statuses.size(), 5)
	):
		var row := UIFactory.label(
			"%s  %s　%d回合" % [
				str(status.get("symbol", "◇")),
				str(status.get("name", "状态")),
				int(status.get("turns", 0)),
			],
			18,
			UIFactory.MINT
		)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player_status_list.add_child(row)
	var resonance: Dictionary = view_model.resonance
	var resonance_value := clampi(
		int(resonance.get("value", 0)),
		0,
		int(resonance.get("maximum", 5))
	)
	for index: int in range(resonance_orbs.size()):
		resonance_orbs[index].add_theme_color_override(
			&"font_color",
			UIFactory.MINT if index < resonance_value else Color("#4B5270")
		)
	var enemy: Dictionary = view_model.enemy
	enemy_name_label.text = str(
		enemy.get("name", "失真回声 · 漂游体")
	)
	var enemy_max := maxi(int(enemy.get("max_hp", 100)), 1)
	enemy_hp = clampi(int(enemy.get("hp", enemy_max)), 0, enemy_max)
	enemy_hp_bar.max_value = enemy_max
	enemy_hp_bar.value = enemy_hp
	enemy_hp_label.text = "%d / %d　障 %d" % [
		enemy_hp,
		enemy_max,
		int(enemy.get("barrier", 0)),
	]
	var intent: Dictionary = view_model.enemy_intent
	enemy_intent_title.text = "%s · %s %s" % [
		str(intent.get("timing", "下一行动")),
		str(intent.get("symbol", "!")),
		str(intent.get("title", "未知意图")),
	]
	enemy_intent_detail.text = str(intent.get("detail", ""))
	var companion: Dictionary = view_model.companion
	companion_label.text = "%s\n%s" % [
		str(companion.get("name", "伙伴")),
		str(companion.get("line", "")),
	]
	phase_label.text = "%s · %s" % [
		str(view_model.phase),
		view_model.phase_label,
	]
	turn = view_model.turn
	var resource: Dictionary = view_model.action_resource
	energy_label.text = "%d / %d\n%s" % [
		int(resource.get("current", 0)),
		int(resource.get("maximum", 0)),
		str(resource.get("label", "行动资源")),
	]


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
