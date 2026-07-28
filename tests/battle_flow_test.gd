extends Control

var failures: Array[String] = []
var routed_to: StringName = &""


func _ready() -> void:
	var packed := load("res://features/battle/scenes/battle_screen.tscn") as PackedScene
	var battle := packed.instantiate()
	battle.navigate_requested.connect(func(route: StringName, _payload: Dictionary) -> void: routed_to = route)
	add_child(battle)
	await get_tree().process_frame
	await get_tree().process_frame

	battle._on_hand_item_selected(&"echo_step")
	_check(battle.queued_items[0] == &"echo_step", "选择行动项后未进入第一个行动槽")
	_check(not battle.confirm_button.disabled, "有效队列未启用确认按钮")
	_check(battle.energy_label.text.begins_with("2 / 3"), "行动项消耗未反映到声能显示")

	battle._confirm_actions()
	_check(battle.phase == "QUESTION", "确认行动后未进入 QUESTION")
	_check(battle.question_overlay.visible, "QUESTION 阶段未显示题目覆盖层")

	battle.question_overlay._submit(&"a")
	await get_tree().create_timer(0.25).timeout
	_check(battle.phase == "FEEDBACK", "提交答案后未进入 FEEDBACK")
	_check(battle.feedback_overlay.visible, "FEEDBACK 阶段未显示反馈覆盖层")

	battle._on_feedback_completed()
	_check(battle.phase == "TURN_END", "反馈结束后未进入 TURN_END")
	_check(battle.enemy_hp == 60, "反馈结果未更新敌人 ViewState")
	_check(not battle.end_turn_button.disabled, "回合完成后结束按钮仍不可用")

	battle._finish_turn()
	_check(routed_to == &"", "敌人仍有生命时错误请求了结算页面")
	_check(
		battle.phase == "PLANNING"
		and battle.turn == 2
		and battle.enemy_hp == 60,
		"首回合结束后没有保持战斗并进入第二回合"
	)
	_check(
		battle.queued_items.all(
			func(value: StringName) -> bool: return value == &""
		)
		and battle.energy_label.text.begins_with("3 / 3")
		and battle.confirm_button.disabled,
		"新回合没有清空行动队列并恢复行动资源"
	)

	for expected_hp: int in [20, 0]:
		battle._on_hand_item_selected(&"echo_step")
		battle._confirm_actions()
		battle.question_overlay._submit(&"a")
		await get_tree().create_timer(0.25).timeout
		battle._on_feedback_completed()
		_check(
			battle.enemy_hp == expected_hp,
			"后续回合伤害没有正确更新敌人生命"
		)
		battle._finish_turn()
		if expected_hp > 0:
			_check(
				routed_to == &""
				and battle.phase == "PLANNING"
				and battle.turn == 3,
				"敌人未被击败时提前结束了战斗"
			)

	_check(routed_to == &"result", "敌人生命归零后未请求结算页面")
	_check(
		battle.phase == "RESULT"
		and battle.controller.is_enemy_defeated(),
		"结算导航没有建立在敌人已被击败的状态上"
	)

	var first_audio := AudioService.play_voice(&"test_audio")
	var overlapping_audio := AudioService.play_voice(&"test_audio_again")
	_check(first_audio, "首次语音播放请求被错误拒绝")
	_check(not overlapping_audio, "语音服务未拦截叠音")
	AudioService.stop_voice()

	if failures.is_empty():
		print("BATTLE_FLOW_OK")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
