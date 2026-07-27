extends Control

const CASES := [
	{"path": "res://app/main_menu/main_menu.tscn", "root": "MainMenuScreen", "required": ["TitleArea", "NewGameButton", "WorldPreviewPanel"]},
	{"path": "res://features/home/home_screen.tscn", "root": "HomeScreen", "required": ["PlayerSummaryPanel", "MainStoryCard", "BottomNavigation"]},
	{"path": "res://features/story/chapter_select_screen.tscn", "root": "ChapterSelectScreen", "required": ["TopNavigationBar", "ChapterListPanel", "ChapterPreview"]},
	{"path": "res://features/narrative/narrative_screen.tscn", "root": "NarrativeScreen", "required": ["CharacterLayer", "DialoguePanel", "ChoiceContainer"]},
	{"path": "res://features/vocabulary/vocabulary_screen.tscn", "root": "VocabularyScreen", "required": ["FilterPanel", "VocabularyListPanel", "VocabularyDetail"]},
	{"path": "res://features/battle/scenes/battle_screen.tscn", "root": "BattleScreen", "required": ["PlayerHUD", "EnemyHUD", "ActionQueuePanel", "HandPanel", "QuestionOverlay", "FeedbackOverlay", "BattlePauseOverlay"]},
	{"path": "res://features/battle/ui/battle_result_screen.tscn", "root": "BattleResultScreen", "required": ["ResultTitle", "LearningSummaryPanel", "BattleSummaryPanel", "FocusWordsPanel"]},
]

var failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	for test_case in CASES:
		await _run_case(test_case)
	if failures.is_empty():
		print("UI_SMOKE_OK: %d scenes" % CASES.size())
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)


func _run_case(test_case: Dictionary) -> void:
	var packed := load(test_case.path) as PackedScene
	if packed == null:
		failures.append("无法加载场景：" + test_case.path)
		return
	var instance := packed.instantiate()
	add_child(instance)
	await get_tree().process_frame
	await get_tree().process_frame
	if instance.name != test_case.root:
		failures.append("%s 根节点名错误：%s" % [test_case.path, instance.name])
	for required_name in test_case.required:
		if instance.find_child(required_name, true, false) == null:
			failures.append("%s 缺少节点：%s" % [test_case.path, required_name])
	instance.queue_free()
	await get_tree().process_frame
