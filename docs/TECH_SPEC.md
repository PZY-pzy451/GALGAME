# Technical Specification

## Requirements

| ID | 类别 | 要求 |
| --- | --- | --- |
| TDD-001 | 引擎 | Godot 4.7.1 Standard；静态类型GDScript；Compatibility。 |
| TDD-002 | 分层 | View渲染并发Signal；Controller验证；Service/Mock维护状态。 |
| TDD-003 | 场景 | 主要页面和覆盖层均为独立PackedScene。 |
| TDD-004 | 响应式 | 1920×1080，canvas_items+expand，锚点和SafeAreaRoot。 |
| TDD-005 | 输入 | 鼠标、触摸、键盘/手柄；返回键按覆盖层栈。 |
| TDD-006 | 锁定 | 答案、切场景、保存和反馈期间有输入锁。 |
| TDD-007 | 音频 | Voice单实例；正常与慢速不叠加。 |
| TDD-008 | 存档 | user://；原子写；.bak回退；安全节点。 |
| TDD-009 | 测试 | headless、UI状态、集成和快照测试。 |
| TDD-010 | 范围 | 禁止CardType、EffectResolver、构筑、付费和排行。 |

## Screen Contracts

### SCR-MENU main_menu

- Scene: `res://app/main_menu/main_menu.tscn`
- Controller: `res://app/main_menu/main_menu_controller.gd`
- ViewModel: `MainMenuViewModel`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| MM-01 | Control | MainMenuScreen | 0,0,1920,1080 | - | theme_changed | MainMenuViewModel.theme | MM-02, MM-03, MM-08 |
| MM-02 | PanelContainer | MainMenuScreen/SafeAreaRoot | 118,105,780,63 | - | locale_changed | Localization.menu_brand | MM-03 |
| MM-03 | VBoxContainer | MainMenuScreen/SafeAreaRoot | 118,185,720,180 | - | locale_changed | MainMenuViewModel.branding | MM-04 |
| MM-04 | Button | MainMenuScreen/SafeAreaRoot/MainActions | 118,441,400,72 | new_journey_requested | global_lock_changed | new_game_available | OV-01, NAV-NARRATIVE |
| MM-05 | Button | MainMenuScreen/SafeAreaRoot/MainActions | 118,528,400,72 | continue_requested | save_summary_changed | SaveSummaryViewModel | MM-11, NAV-HOME, NAV-NARRATIVE |
| MM-06 | Button | MainMenuScreen/SafeAreaRoot/MainActions | 118,615,400,72 | settings_requested | overlay_closed | SettingsSummary | OV-01 |
| MM-07 | Button | MainMenuScreen/SafeAreaRoot/MainActions | 118,702,400,72 | guide_requested | overlay_closed | GuideContent | OV-01 |
| MM-08 | PanelContainer | MainMenuScreen/SafeAreaRoot | 1112,285,690,540 | - | theme_preview_changed | ThemePreview | MM-09, MM-10, MM-11 |
| MM-09 | HBoxContainer | MM-08 | 1185,304,545,112 | kana_preview_selected | theme_preview_changed | ThemePreview.kana_rows | MM-10 |
| MM-10 | VBoxContainer | MM-08 | 1230,434,540,225 | - | theme_preview_changed | ThemePreview.content | MM-09 |
| MM-11 | PanelContainer | MainMenuScreen/SafeAreaRoot | 1272,800,550,210 | save_summary_opened | save_summary_changed | SaveSummaryViewModel | MM-05, OV-01 |
| MM-12 | HBoxContainer | MainMenuScreen/SafeAreaRoot | 1704,36,156,75 | announcement_requested, help_requested | announcement_changed | MainMenuActionState | OV-01 |
| MM-13 | Label | MainMenuScreen/SafeAreaRoot | 48,1018,720,28 | - | version_changed | AppVersion | - |
| MM-14 | Control | MainMenuScreen | 0,0,1920,1080 | - | local_lock_changed | MainMenuLockState | MM-04, MM-05 |

### SCR-HOME home

- Scene: `res://features/home/home_screen.tscn`
- Controller: `res://features/home/home_controller.gd`
- ViewModel: `HomeViewModel`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| HM-01 | TextureRect | HomeScreen | 0,0,1920,1080 | - | chapter_theme_changed | HomeViewModel.background | HM-04, HM-07 |
| HM-02 | PanelContainer | HomeScreen/SafeAreaRoot | 32,24,520,96 | profile_requested | profile_changed | PlayerSummary | OV-01 |
| HM-03 | HBoxContainer | HomeScreen/SafeAreaRoot | 1452,24,420,72 | overlay_requested, return_title_requested | overlay_closed | HomeActionState | OV-01, NAV-MENU |
| HM-04 | PanelContainer | HomeScreen/SafeAreaRoot | 106,178,680,590 | continue_story_requested | story_summary_changed | StorySummary | NAV-CHAPTER, NAV-NARRATIVE |
| HM-05 | PanelContainer | HomeScreen/SafeAreaRoot | 838,178,440,276 | start_review_requested | review_summary_changed | ReviewSummary | NAV-BATTLE, NAV-VOCAB |
| HM-06 | PanelContainer | HomeScreen/SafeAreaRoot | 1324,178,440,276 | vocabulary_requested | vocab_summary_changed | VocabularySummary | NAV-VOCAB |
| HM-07 | PanelContainer | HomeScreen/SafeAreaRoot | 838,498,926,330 | character_interaction_requested | character_state_changed | CharacterHomeState | OV-01 |
| HM-08 | HBoxContainer | HomeScreen/SafeAreaRoot | 838,850,926,76 | status_detail_requested | system_state_changed | SystemStatus | OV-01 |
| HM-09 | PanelContainer | HomeScreen | 0,968,1920,112 | home_tab_requested | home_tab_changed | HomeNavigationState | HM-04, HM-05, HM-06, OV-01 |
| HM-10 | Label | HomeScreen/SafeAreaRoot | 1510,114,320,42 | save_retry_requested | save_status_changed | SaveStatus | HM-08 |

### SCR-CHAPTER chapter

- Scene: `res://features/story/chapter_select_screen.tscn`
- Controller: `res://features/story/chapter_select_controller.gd`
- ViewModel: `ChapterSelectViewModel`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CS-01 | PanelContainer | ChapterSelectScreen | 0,0,1920,96 | back_requested, help_requested | overlay_closed | NavigationState | NAV-HOME, OV-01 |
| CS-02 | ScrollContainer | ChapterSelectScreen/SafeAreaRoot | 48,126,520,858 | chapter_selected | chapter_list_changed | ChapterList | CS-03, CS-04 |
| CS-03 | TextureRect | ChapterSelectScreen/SafeAreaRoot | 606,126,1266,548 | - | chapter_selected | ChapterSummary.preview | CS-04 |
| CS-04 | PanelContainer | ChapterSelectScreen/SafeAreaRoot | 606,696,1266,288 | - | chapter_selected | ChapterSummary | CS-05 |
| CS-05 | Button | CS-04 | 1450,858,356,78 | enter_chapter_requested | chapter_access_changed | ChapterAccess | NAV-NARRATIVE |

### SCR-NARRATIVE narrative

- Scene: `res://features/narrative/narrative_screen.tscn`
- Controller: `res://features/narrative/narrative_controller.gd`
- ViewModel: `NarrativeViewModel`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NV-01 | TextureRect | NarrativeScreen | 0,0,1920,1080 | - | background_changed | NarrativeViewModel.background | NV-02, NV-03, NV-04 |
| NV-02 | Control | NarrativeScreen/CharacterLayer | 72,118,540,742 | - | portrait_changed | PortraitState.left | NV-06 |
| NV-03 | Control | NarrativeScreen/CharacterLayer | 690,82,540,778 | - | portrait_changed | PortraitState.center | NV-06 |
| NV-04 | Control | NarrativeScreen/CharacterLayer | 1308,118,540,742 | - | portrait_changed | PortraitState.right | NV-06 |
| NV-05 | HBoxContainer | NarrativeScreen/SafeAreaRoot | 1470,24,402,60 | narrative_action_requested | narrative_state_changed | NarrativeControlState | OV-01 |
| NV-06 | PanelContainer | NarrativeScreen/SafeAreaRoot | 90,790,1740,240 | advance_requested, text_fast_forward_requested | dialogue_changed | DialogueLine | NV-08 |
| NV-07 | VBoxContainer | NarrativeScreen/SafeAreaRoot | 530,352,860,378 | choice_submitted | choice_state_changed | NarrativeChoiceList | NV-09 |
| NV-08 | TextureRect | NV-06 | 1740,954,50,50 | - | typing_state_changed | NarrativeTypingState | NV-06 |
| NV-09 | Control | NarrativeScreen | 0,0,1920,1080 | - | input_lock_changed | NarrativeLockState | NV-05, NV-06, NV-07 |

### SCR-VOCAB vocabulary

- Scene: `res://features/vocabulary/vocabulary_screen.tscn`
- Controller: `res://features/vocabulary/vocabulary_controller.gd`
- ViewModel: `VocabularyViewModel`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| VB-01 | PanelContainer | VocabularyScreen | 0,0,1920,96 | back_requested, search_changed | filter_state_changed | VocabularyFilterState | VB-02, VB-03 |
| VB-02 | PanelContainer | VocabularyScreen/SafeAreaRoot | 34,122,282,842 | filter_changed | filter_state_changed | VocabularyFilterState | VB-03 |
| VB-03 | ScrollContainer | VocabularyScreen/SafeAreaRoot | 336,122,660,842 | vocab_selected | vocab_list_changed | VocabularyList | VB-04 |
| VB-04 | PanelContainer | VocabularyScreen/SafeAreaRoot | 1018,122,854,640 | - | vocab_selected | VocabularyDetail | VB-05, VB-06, VB-07 |
| VB-05 | Button | VB-04 | 1064,222,176,66 | play_audio_requested | voice_state_changed | VocabularyAudio.normal | AudioService |
| VB-06 | Button | VB-04 | 1260,222,176,66 | play_slow_audio_requested | voice_state_changed | VocabularyAudio.slow | AudioService |
| VB-07 | PanelContainer | VocabularyScreen/SafeAreaRoot | 1018,790,854,174 | start_review_requested | review_queue_changed | ReviewSummary | NAV-BATTLE |

### SCR-BATTLE battle

- Scene: `res://features/battle/scenes/battle_screen.tscn`
- Controller: `res://features/battle/battle_screen_controller.gd`
- ViewModel: `BattleViewState`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| BT-01 | TextureRect | BattleScreen/WorldLayer | 0,0,1920,1080 | - | battle_theme_changed | BattleViewState.background | BT-06, BT-09 |
| BT-02 | PanelContainer | BattleScreen/SafeAreaRoot | 24,18,500,88 | player_status_requested | player_state_changed | BattleViewState.player | BT-03 |
| BT-03 | VBoxContainer | BattleScreen/SafeAreaRoot | 24,126,280,230 | status_effect_requested | player_state_changed | BattleViewState.player_statuses | OV-01 |
| BT-04 | Control | BattleScreen/SafeAreaRoot | 760,16,400,72 | resonance_detail_requested | resonance_changed | BattleViewState.resonance | OV-01 |
| BT-05 | HBoxContainer | BattleScreen/SafeAreaRoot | 1608,18,264,64 | battle_overlay_requested, pause_requested | overlay_closed | BattleActionState | BP-01, OV-01 |
| BT-06 | Control | BattleScreen/WorldLayer | 92,276,520,430 | visual_event_completed | player_visual_requested | BattleVisualState.player | FB-01 |
| BT-07 | Control | BattleScreen/WorldLayer | 32,604,230,132 | companion_requested | companion_state_changed | BattleViewState.companion | OV-01 |
| BT-08 | PanelContainer | BattleScreen/SafeAreaRoot | 1240,112,610,96 | enemy_status_requested | enemy_state_changed | BattleViewState.enemy | BT-09, BT-10 |
| BT-09 | Control | BattleScreen/WorldLayer | 1290,246,520,370 | visual_event_completed | enemy_visual_requested | BattleVisualState.enemy | FB-01 |
| BT-10 | PanelContainer | BattleScreen/SafeAreaRoot | 1390,576,420,126 | enemy_intent_requested | enemy_intent_changed | BattleViewState.enemy_intent | OV-01 |
| BT-11 | PanelContainer | BattleScreen/SafeAreaRoot | 632,620,656,92 | action_item_queued, action_item_recalled | queue_changed, phase_changed | BattleViewState.queued_actions | BT-14, BT-16, BT-18 |
| BT-12 | Control | BattleScreen/SafeAreaRoot | 32,820,152,152 | energy_detail_requested | energy_changed | BattleViewState.energy | BT-14 |
| BT-13 | Button | BattleScreen/SafeAreaRoot | 202,900,94,132 | draw_pile_requested | hand_changed | BattleViewState.draw_count | BT-14, BT-21 |
| BT-14 | Control | BattleScreen/SafeAreaRoot | 304,742,1250,320 | hand_item_selected, hand_item_dragged, action_detail_requested | hand_changed, phase_changed | BattleViewState.hand_items | BT-11, BT-16, BT-21 |
| BT-15 | Button | BattleScreen/SafeAreaRoot | 1572,900,94,132 | discard_pile_requested | hand_changed | BattleViewState.discard_count | BT-14, BT-21 |
| BT-16 | Button | BattleScreen/SafeAreaRoot | 1688,746,184,82 | confirm_actions_requested | queue_changed, phase_changed | can_confirm | QS-01 |
| BT-17 | Button | BattleScreen/SafeAreaRoot | 1688,842,184,82 | end_turn_requested | phase_changed | can_end_turn | - |
| BT-18 | Button | BattleScreen/SafeAreaRoot | 1688,938,184,60 | recall_last_action_requested | queue_changed | can_recall | BT-11, BT-14 |
| BT-19 | Control | BattleScreen | 0,0,1920,1080 | answer_submitted | question_state_changed | QuestionViewState | QS-01 |
| BT-20 | Control | BattleScreen | 0,0,1920,1080 | feedback_completed | feedback_state_changed | FeedbackViewState | FB-01 |
| BT-21 | Control | BattleScreen | 0,0,1920,1080 | detail_closed | detail_state_changed | DetailViewState | OV-01 |
| BT-22 | Control | BattleScreen | 0,0,1920,1080 | - | battle_input_lock_changed | BattleLockState | BT-02, BT-18 |

### SCR-QUESTION question

- Scene: `res://features/battle/ui/question_overlay.tscn`
- Controller: `res://features/battle/question_controller.gd`
- ViewModel: `QuestionViewState`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| QS-01 | ColorRect | QuestionOverlay | 0,0,1920,1080 | - | question_state_changed | QuestionViewState | QS-02 |
| QS-02 | PanelContainer | QuestionOverlay/SafeAreaRoot | 536,144,848,458 | - | question_state_changed | QuestionViewState | QS-03, QS-04, QS-05, QS-06 |
| QS-03 | Button | QS-02 | 1218,166,72,72 | play_normal_requested | voice_state_changed | QuestionAudio.normal | AudioService |
| QS-04 | Button | QS-02 | 1302,166,54,72 | play_slow_requested | voice_state_changed, assist_state_changed | QuestionAudio.slow | AudioService, QS-07 |
| QS-05 | Control | QS-02 | 642,238,636,110 | - | question_state_changed | QuestionTargetView | QS-06 |
| QS-06 | Control | QS-02 | 592,378,736,170 | answer_selected, input_changed, answer_submitted | question_state_changed | QuestionInputViewState | QS-08 |
| QS-07 | Label | QS-02 | 584,554,520,32 | - | assist_state_changed | QuestionAssistState | QS-04 |
| QS-08 | Control | QuestionOverlay | 536,144,848,458 | - | answer_submission_state_changed | QuestionLockState | QS-06 |

### SCR-FEEDBACK feedback

- Scene: `res://features/battle/ui/feedback_overlay.tscn`
- Controller: `res://features/battle/feedback_controller.gd`
- ViewModel: `FeedbackViewState`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FB-01 | Control | FeedbackOverlay | 0,0,1920,1080 | vfx_completed | feedback_state_changed | FeedbackVfxState | BT-06, BT-09 |
| FB-02 | PanelContainer | FeedbackOverlay/SafeAreaRoot | 596,610,728,76 | - | feedback_state_changed | FeedbackCorrectView | FB-05 |
| FB-03 | PanelContainer | FeedbackOverlay/SafeAreaRoot | 540,594,840,148 | - | feedback_state_changed | FeedbackErrorView | FB-04, FB-05 |
| FB-04 | Button | FB-03 | 1160,674,180,54 | feedback_replay_requested | voice_state_changed | FeedbackAudio | AudioService |
| FB-05 | Button | FeedbackOverlay/SafeAreaRoot | 900,674,240,54 | feedback_completed | feedback_state_changed | can_continue | BT-20 |
| FB-06 | Control | FeedbackOverlay | 0,0,1920,1080 | counter_animation_completed | resource_delta_received | ResourceDeltaQueue | BT-02, BT-08, BT-12 |
| FB-07 | Control | FeedbackOverlay | 0,0,1920,1080 | - | feedback_lock_changed | FeedbackLockState | FB-04, FB-05 |

### SCR-PAUSE pause

- Scene: `res://features/battle/ui/battle_pause_overlay.tscn`
- Controller: `res://features/battle/battle_pause_controller.gd`
- ViewModel: `PauseViewState`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| BP-01 | ColorRect | BattlePauseOverlay | 0,0,1920,1080 | - | pause_state_changed | PauseViewState | BP-02 |
| BP-02 | PanelContainer | BattlePauseOverlay/SafeAreaRoot | 600,170,720,740 | resume_requested, settings_requested, restart_requested, abandon_requested | pause_state_changed | PauseViewState | OV-01, NAV-NARRATIVE |

### SCR-RESULT result

- Scene: `res://features/battle/ui/battle_result_screen.tscn`
- Controller: `res://features/battle/battle_result_controller.gd`
- ViewModel: `BattleResultViewState`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| BR-01 | TextureRect | BattleResultScreen | 0,0,1920,1080 | - | result_state_changed | BattleResultViewState.background | BR-02, BR-03, BR-04 |
| BR-02 | Label | BattleResultScreen/SafeAreaRoot | 620,72,680,86 | - | result_state_changed | BattleResultViewState.title | - |
| BR-03 | PanelContainer | BattleResultScreen/SafeAreaRoot | 240,218,640,492 | vocab_detail_requested | result_state_changed | LearningSummary | BR-05 |
| BR-04 | PanelContainer | BattleResultScreen/SafeAreaRoot | 1040,218,640,492 | battle_detail_requested | result_state_changed | BattleSummary | - |
| BR-05 | PanelContainer | BattleResultScreen/SafeAreaRoot | 240,748,1440,126 | result_vocab_action | result_state_changed | LearningSummary.focus_words | AudioService |
| BR-06 | Button | BattleResultScreen/SafeAreaRoot | 760,916,400,76 | review_mistakes_requested | save_completed | LearningSummary | NAV-BATTLE |
| BR-07 | Button | BattleResultScreen/SafeAreaRoot | 1240,916,440,76 | continue_story_requested | save_status_changed | StoryResumePayload | NAV-NARRATIVE |
| BR-08 | Label | BattleResultScreen/SafeAreaRoot | 1450,174,230,36 | save_retry_requested | save_status_changed | SaveStatus | BR-07 |

### SCR-OVERLAY overlay

- Scene: `res://app/shared/common_overlay_layer.tscn`
- Controller: `res://app/shared/overlay_controller.gd`
- ViewModel: `OverlayViewModel`

| ID | Node | Parent | Rect | Emit | Listen | Data | Links |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OV-01 | ColorRect | CommonOverlayLayer | 0,0,1920,1080 | modal_outside_pressed | modal_state_changed | modal_stack | OV-02 |
| OV-02 | PanelContainer | CommonOverlayLayer | 560,220,800,640 | modal_action, modal_close_requested | modal_state_changed | OverlayPayload | OV-01 |
| OV-03 | VBoxContainer | CommonOverlayLayer | 1410,118,414,360 | toast_dismissed | toast_pushed | ToastQueue | - |
| OV-04 | ColorRect | CommonOverlayLayer | 0,0,1920,1080 | transition_finished | transition_requested | SceneTransitionState | SceneRouter |
| OV-05 | Control | CommonOverlayLayer | 0,0,1920,1080 | - | global_lock_changed | GlobalLockState | 所有界面 |
