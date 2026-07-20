using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using GojuonIsekai.Audio;
using GojuonIsekai.Battle;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Feedback;
using GojuonIsekai.Learning;
using GojuonIsekai.Save;
using GojuonIsekai.Settings;
using GojuonIsekai.UI;
using UnityEngine;
using UnityEngine.UI;
using System.Text.RegularExpressions;

namespace GojuonIsekai.Core
{
    public enum ApplicationScreen
    {
        MainMenu,
        Story,
        Battle,
        Settings,
        Completion
    }

    /// <summary>Composes domain services and callback-only runtime views for the single-scene prototype.</summary>
    [DisallowMultipleComponent]
    public sealed class PrototypeAppController : MonoBehaviour
    {
        private MainMenuView menuView;
        private StoryView storyView;
        private BattleView battleView;
        private SettingsView settingsView;
        private CompletionView completionView;
        private FeedbackController feedbackController;
        private Image inputBlocker;
        private AudioSource vocabularySource;
        private AudioSource sfxSource;
        private AudioSource bgmSource;
        private ProceduralAudioService audioService;
        private ISaveService saveService;
        private SettingsService settingsService;
        private LocalEventLogger eventLogger;
        private StoryService storyService;
        private LearningService learningService = new LearningService();
        private List<QuestionData> questions;
        private BattleRuntimeSession battleSession;
        private StoryRuntimeSession storySession;
        private PrototypeSaveData saveData;
        private PrototypeSettings settings;
        private Coroutine audioRoutine;
        private int shuffleSeed = 731;
        private bool inputLocked;
        private bool audioCompleted;
        private bool ownsServices;
        private bool audioPlaybackLocksAnswers;
        private bool hasPlayedFirstAudio;
        private bool questionReplayedAudio;
        private bool questionAssistUsed;
        private bool completionPageShown;
        private readonly HashSet<string> assistEventsLogged = new HashSet<string>(StringComparer.Ordinal);
#if UNITY_INCLUDE_TESTS
        private bool testDisableFallbackAudio;
        private bool testDisableEmergencyAudio;
        private float? testAudioDurationOverride;
#endif
        private int completionCount;

        public ApplicationScreen CurrentScreen { get; private set; }

        private void Awake()
        {
            var controllers = FindObjectsOfType<PrototypeAppController>(true);
            if (controllers.Any(controller => controller != this && controller.GetInstanceID() < GetInstanceID()))
            {
                Destroy(gameObject);
                return;
            }

            ownsServices = true;
            Application.targetFrameRate = 60;
            Screen.orientation = ScreenOrientation.LandscapeLeft;
            Screen.autorotateToLandscapeLeft = true;
            Screen.autorotateToLandscapeRight = true;
            Screen.autorotateToPortrait = false;
            Screen.autorotateToPortraitUpsideDown = false;
            InitializeServices();
            BuildViews();
            SubscribeViews();
            ShowMainMenu();
        }

        private void InitializeServices()
        {
            vocabularySource = gameObject.AddComponent<AudioSource>();
            vocabularySource.playOnAwake = false;
            sfxSource = gameObject.AddComponent<AudioSource>();
            sfxSource.playOnAwake = false;
            bgmSource = gameObject.AddComponent<AudioSource>();
            bgmSource.playOnAwake = false;
            audioService = new ProceduralAudioService(vocabularySource, sfxSource, bgmSource);

            string persistenceRoot = null;
#if UNITY_INCLUDE_TESTS
            var isTestRun = Environment.GetCommandLineArgs().Any(argument => string.Equals(argument, "-runTests", StringComparison.OrdinalIgnoreCase));
            if (isTestRun)
            {
                persistenceRoot = Path.Combine(Application.temporaryCachePath, "GojuonIsekaiRuntimeSmoke");
                Directory.CreateDirectory(persistenceRoot);
                if (GetComponent<AudioListener>() == null)
                {
                    gameObject.AddComponent<AudioListener>();
                }
            }
#endif

            saveService = new JsonFileSaveService(persistenceRoot == null ? null : Path.Combine(persistenceRoot, "prototype_save.json"));
            settingsService = new SettingsService(persistenceRoot == null ? null : Path.Combine(persistenceRoot, "prototype_settings.json"));
            eventLogger = new LocalEventLogger(persistenceRoot == null ? null : Path.Combine(persistenceRoot, "prototype_events.jsonl"));
            TryLogEvent("game_started", "MainMenu");
            settings = settingsService.Load();
            ApplySettings();
            storyService = LoadStory();
            storySession = new StoryRuntimeSession(storyService);
            questions = LoadQuestions();
        }

        private void BuildViews()
        {
            RectTransform safeRoot;
            RuntimeUiFactory.CreateCanvas(transform, out safeRoot, out inputBlocker);
            menuView = RuntimeUiFactory.CreateView<MainMenuView>(safeRoot, "MainMenuView");
            storyView = RuntimeUiFactory.CreateView<StoryView>(safeRoot, "StoryView");
            battleView = RuntimeUiFactory.CreateView<BattleView>(safeRoot, "BattleView");
            settingsView = RuntimeUiFactory.CreateView<SettingsView>(safeRoot, "SettingsView");
            completionView = RuntimeUiFactory.CreateView<CompletionView>(safeRoot, "CompletionView");
            menuView.Build();
            storyView.Build();
            battleView.Build();
            settingsView.Build();
            completionView.Build();
            feedbackController = gameObject.AddComponent<FeedbackController>();
            feedbackController.Initialize(battleView, inputBlocker, audioService, new HapticService(this, () => settings != null && settings.hapticEnabled));
            HideAllViews();
        }

        private void SubscribeViews()
        {
            menuView.NewGameRequested += BeginNewGame;
            menuView.ContinueRequested += ContinueGame;
            menuView.SettingsRequested += ShowSettings;
            menuView.ClearSaveRequested += ClearSave;
            storyView.AdvanceRequested += AdvanceStory;
            storyView.ChoiceSelected += SelectStoryChoice;
            storyView.ReturnMenuRequested += ReturnToMenu;
            battleView.PlayAudioRequested += PlayBattleAudio;
            battleView.ConfirmListeningRequested += ConfirmListening;
            battleView.AnswerSelected += SubmitAnswer;
            battleView.ReplayRequested += ReplayBattleAudio;
            battleView.ReturnMenuRequested += ReturnToMenu;
            settingsView.SettingsChanged += ChangeSettings;
            settingsView.BackRequested += ShowMainMenu;
            completionView.ReplayAudioRequested += ReplayCompletionAudio;
            completionView.ContinueStoryRequested += ContinueAfterCompletion;
            completionView.ReturnMenuRequested += ReturnToMenu;
        }

        private void UnsubscribeViews()
        {
            if (menuView == null) return;
            menuView.NewGameRequested -= BeginNewGame;
            menuView.ContinueRequested -= ContinueGame;
            menuView.SettingsRequested -= ShowSettings;
            menuView.ClearSaveRequested -= ClearSave;
            storyView.AdvanceRequested -= AdvanceStory;
            storyView.ChoiceSelected -= SelectStoryChoice;
            storyView.ReturnMenuRequested -= ReturnToMenu;
            battleView.PlayAudioRequested -= PlayBattleAudio;
            battleView.ConfirmListeningRequested -= ConfirmListening;
            battleView.AnswerSelected -= SubmitAnswer;
            battleView.ReplayRequested -= ReplayBattleAudio;
            battleView.ReturnMenuRequested -= ReturnToMenu;
            settingsView.SettingsChanged -= ChangeSettings;
            settingsView.BackRequested -= ShowMainMenu;
            completionView.ReplayAudioRequested -= ReplayCompletionAudio;
            completionView.ContinueStoryRequested -= ContinueAfterCompletion;
            completionView.ReturnMenuRequested -= ReturnToMenu;
        }

        private void ShowMainMenu()
        {
            feedbackController?.CancelFeedback();
            HideAllViews();
            CurrentScreen = ApplicationScreen.MainMenu;
            menuView.Show(saveService.HasValidSave());
        }

        private void BeginNewGame()
        {
            CancelAudioRoutine();
            completionCount = 0;
            completionPageShown = false;
            hasPlayedFirstAudio = false;
            questionReplayedAudio = false;
            questionAssistUsed = false;
            assistEventsLogged.Clear();
            learningService = new LearningService();
            saveData = new PrototypeSaveData
            {
                currentStoryNode = storySession.Start().id,
                currentScene = "Story"
            };
            TryLogEvent("new_game_started", "Story");
            SaveProgress(saveData.currentStoryNode);
            ShowStoryNode(saveData.currentStoryNode);
        }

        private void ContinueGame()
        {
            if (!saveService.HasValidSave())
            {
                ShowMainMenu();
                return;
            }

            saveData = saveService.Load();
            completionPageShown = false;
            learningService = new LearningService(saveData.learningProgressRecords);
            TryLogEvent("continue_game_selected", "MainMenu");
            TryLogEvent("save_loaded", "Story", new PrototypeEventPayload { status = "success" });
            var nodeId = string.IsNullOrWhiteSpace(saveData.currentStoryNode)
                ? storyService.Data.startNodeId
                : saveData.currentStoryNode;
            if (storyService.GetNode(nodeId) == null)
            {
                nodeId = saveData.tutorialBattleCompleted ? "battle_result" : storyService.Data.startNodeId;
            }

            storySession.Start(nodeId, saveData.expressionTendency);
            ShowStoryNode(nodeId);
        }

        private void ClearSave()
        {
            saveService.DeleteSave();
            saveData = null;
            ShowMainMenu();
        }

        private void ShowSettings()
        {
            HideAllViews();
            CurrentScreen = ApplicationScreen.Settings;
            settingsView.Show(settings);
        }

        private void ChangeSettings(PrototypeSettings changed)
        {
            settings = changed;
            ApplySettings();
            settingsService.Save(settings);
        }

        private void ApplySettings()
        {
            if (settings == null || vocabularySource == null) return;
            vocabularySource.volume = settings.masterVolume * settings.voiceVolume;
            sfxSource.volume = settings.masterVolume * settings.sfxVolume;
            bgmSource.volume = settings.masterVolume * settings.musicVolume;
        }

        private void ShowStoryNode(string nodeId)
        {
            var node = storyService.GetNode(nodeId);
            if (node == null)
            {
                Debug.LogError("Story node '" + nodeId + "' is unavailable; returning to the safe menu.");
                ShowMainMenu();
                return;
            }

            if (storySession.CurrentNode == null || storySession.CurrentNode.id != node.id)
            {
                storySession.Start(node.id, saveData == null ? ExpressionTendency.Neutral : saveData.expressionTendency);
            }
            if (string.Equals(node.trigger, "tutorial_battle", StringComparison.Ordinal))
            {
                StartBattle();
                return;
            }

            HideAllViews();
            CurrentScreen = ApplicationScreen.Story;
            storyView.SetVisible(true);
            storyView.ShowNode(node, settings.textSpeed);
            ApplyStoryCue(node);
            if (node.id == "silent_forest")
            {
                SaveProgress(node.id);
            }
        }

        private void AdvanceStory()
        {
            var currentStoryNode = storySession.CurrentNode;
            if (CurrentScreen != ApplicationScreen.Story || currentStoryNode == null || currentStoryNode.choices?.Length > 0)
            {
                return;
            }

            if (string.IsNullOrWhiteSpace(currentStoryNode.nextNodeId))
            {
                if (currentStoryNode.id == "prototype_complete")
                {
                    ShowCompletionPage();
                }

                return;
            }

            var next = storySession.Advance();
            ShowStoryNode(next.id);
        }

        private void SelectStoryChoice(StoryChoice choice)
        {
            if (choice == null || storySession.CurrentNode == null)
            {
                return;
            }

            var next = storySession.SelectChoice(choice.id);
            saveData.expressionTendency = storySession.ExpressionTendency;
            TryLogEvent("story_choice_selected", "Story", new PrototypeEventPayload { choiceId = choice.id });
            SaveProgress(next.id);
            storyView.ShowAutosave();
            ShowStoryNode(next.id);
        }

        private void ApplyStoryCue(StoryNode node)
        {
            var trigger = node.trigger ?? string.Empty;
            if (trigger.Contains("bgm_classroom")) audioService.PlayBgm("bgm_classroom");
            if (trigger.Contains("bgm_library")) audioService.PlayBgm("bgm_library");
            if (trigger.Contains("stop_bgm"))
            {
                audioService.StopBgm(0.35f);
                audioService.PlayBgm("ambience_silent_forest");
            }

            if (!string.IsNullOrWhiteSpace(node.audioKey) && node.audioKey.StartsWith("vocab_", StringComparison.Ordinal))
            {
                audioService.PlayVocabulary(node.audioKey);
                LogFirstAudio(node.audioKey);
            }
            else if (!string.IsNullOrWhiteSpace(node.audioKey) && node.audioKey.StartsWith("sfx_", StringComparison.Ordinal))
            {
                audioService.PlaySfx(node.audioKey);
            }
        }

        private void StartBattle()
        {
            CancelAudioRoutine();
            battleSession = new BattleRuntimeSession(questions, shuffleSeed++);
            inputLocked = false;
            audioPlaybackLocksAnswers = false;
            audioCompleted = false;
            questionReplayedAudio = false;
            questionAssistUsed = false;
            HideAllViews();
            CurrentScreen = ApplicationScreen.Battle;
            battleView.SetVisible(true);
            battleView.ShowSafeListening(false);
            if (settings.autoPlayFirstVocabulary)
            {
                PlayBattleAudio(false);
            }
        }

        private void PlayBattleAudio(bool slow)
        {
            if (CurrentScreen != ApplicationScreen.Battle || battleSession == null || feedbackController.IsPlaying)
            {
                return;
            }

            CancelAudioRoutine();
            audioCompleted = false;
            battleView.SetCanConfirm(false);
            var answering = battleSession.State == BattleState.AwaitingAnswer;
            if (answering)
            {
                inputLocked = true;
                audioPlaybackLocksAnswers = true;
                battleView.SetAnswersEnabled(false);
            }
            var requestedKey = slow ? "vocab_a_slow" : battleSession.CurrentQuestion.AudioKey;
            var resolution = AudioPlaybackPolicy.Resolve(requestedKey, IsAudioClipAvailable);
            if (resolution.ShowFailureMessage)
            {
                Debug.LogWarning("Audio temporarily cannot play; audioKey='" + requestedKey + "'. Applying the safe listening fallback.");
                if (resolution.UsesEmergencyPlaceholder) battleView.SetAudioEmergencyFallback();
                else battleView.SetAudioFailure();
            }

            if (!resolution.HasPlayableAudio || !audioService.TryPlayVocabulary(resolution.SelectedAudioKey, slow ? 0.92f : 1f))
            {
                Debug.LogError("No audible vocabulary fallback could be started; listening remains retryable and locked.");
                battleView.SetAudioFault();
                return;
            }

            if (!resolution.ShowFailureMessage) battleView.SetAudioPlaying(true);
            LogFirstAudio(resolution.SelectedAudioKey);
            var clip = audioService.GetClip(resolution.SelectedAudioKey);
            var duration = AudioPlaybackPolicy.EffectiveDuration(clip == null ? 0f : clip.length, vocabularySource.pitch);
#if UNITY_INCLUDE_TESTS
            duration = testAudioDurationOverride ?? duration;
#endif
            if (duration <= 0f)
            {
                audioService.StopVocabulary();
                Debug.LogError("Vocabulary clip duration is invalid; listening remains retryable and locked.");
                battleView.SetAudioFault();
                return;
            }
            audioRoutine = StartCoroutine(FinishAudioAfter(duration));
        }

        private bool IsAudioClipAvailable(string audioKey)
        {
#if UNITY_INCLUDE_TESTS
            if (testDisableFallbackAudio && audioKey == AudioPlaybackPolicy.FallbackVocabularyKey) return false;
            if (testDisableEmergencyAudio && audioKey == AudioPlaybackPolicy.EmergencyVocabularyKey) return false;
#endif
            return audioService.GetClip(audioKey) != null;
        }

        private IEnumerator FinishAudioAfter(float seconds)
        {
            yield return new WaitForSecondsRealtime(Mathf.Max(0.08f, seconds));
            audioRoutine = null;
            MarkAudioFinished();
        }

        private void MarkAudioFinished()
        {
            CancelAudioRoutine();
            if (CurrentScreen != ApplicationScreen.Battle)
            {
                return;
            }

            audioCompleted = true;
            battleView.SetAudioPlaying(false);
            if (audioPlaybackLocksAnswers && battleSession != null && battleSession.State == BattleState.AwaitingAnswer)
            {
                audioPlaybackLocksAnswers = false;
                inputLocked = false;
                battleView.SetAnswersEnabled(true);
            }
            else
            {
                battleView.SetCanConfirm(true);
            }
        }

        private void ConfirmListening()
        {
            if (!audioCompleted || CurrentScreen != ApplicationScreen.Battle || battleSession.State != BattleState.AwaitingAudio)
            {
                return;
            }

            var shuffled = battleSession.ConfirmListening();
            battleView.ShowQuestion(battleSession.CurrentQuestion.Prompt, shuffled, 0);
        }

        private void ReplayBattleAudio()
        {
            if (battleSession == null) return;
            battleSession.MarkReplay();
            questionReplayedAudio = true;
            TryLogEvent("audio_replayed", "Battle", new PrototypeEventPayload
            {
                questionId = battleSession.CurrentQuestion?.Id,
                targetKana = battleSession.CurrentQuestion?.TargetKana
            });
            PlayBattleAudio(false);
        }

        private void SubmitAnswer(string answer)
        {
            if (inputLocked || feedbackController.IsPlaying || battleSession == null || battleSession.State != BattleState.AwaitingAnswer)
            {
                return;
            }

            inputLocked = true;
            var question = battleSession.CurrentQuestion;
            var attemptIndex = battleSession.WrongCountForQuestion + 1;
            var transition = battleSession.SubmitAnswer(answer);
            var correct = transition == BattleTransition.QuestionAdvanced || transition == BattleTransition.Completed;
            if (!correct && battleSession.WrongCountForQuestion >= question.MaxAttemptsBeforeAssist)
            {
                questionAssistUsed = true;
                if (assistEventsLogged.Add(question.Id))
                {
                    TryLogEvent("assist_activated", "Battle", new PrototypeEventPayload
                    {
                        questionId = question.Id,
                        targetKana = question.TargetKana,
                        attemptCount = attemptIndex,
                        status = "visual_hint"
                    });
                }
            }

            var answerResult = new AnswerResult(
                question.Id,
                question.TargetKana,
                answer,
                correct,
                attemptIndex,
                questionReplayedAudio,
                questionAssistUsed,
                DateTimeOffset.UtcNow.ToUnixTimeMilliseconds());
            learningService.RecordAnswer(answerResult);
            saveData.answerHistory.Add(answerResult);
            saveData.learningProgressRecords = learningService.ProgressRecords.ToList();
            TryLogAnswer(question, answer, correct);
            TrySaveData("Battle");
            if (!correct)
            {
                feedbackController.PlayWrong(answer, battleSession.WrongCountForQuestion, () => FinishWrongFeedback(answer));
                return;
            }

            feedbackController.PlayCorrect(question.TargetKana, transition == BattleTransition.Completed, () => FinishCorrectFeedback(transition));
        }

        private void FinishWrongFeedback(string selectedAnswer)
        {
            battleSession.MarkReplay();
            questionReplayedAudio = true;
            var visibleOptions = battleSession.GetVisibleOptions(selectedAnswer);
            battleView.ShowQuestion(battleSession.CurrentQuestion.Prompt, visibleOptions, battleSession.WrongCountForQuestion);
            battleView.SetAnswersEnabled(false);
            TryLogEvent("audio_replayed", "Battle", new PrototypeEventPayload
            {
                questionId = battleSession.CurrentQuestion.Id,
                targetKana = battleSession.CurrentQuestion.TargetKana,
                status = "automatic_after_wrong"
            });
            PlayBattleAudio(false);
        }

        private void FinishCorrectFeedback(BattleTransition transition)
        {
            inputLocked = false;
            if (transition == BattleTransition.Completed)
            {
                CompleteBattle();
                return;
            }

            questionReplayedAudio = false;
            questionAssistUsed = false;
            audioCompleted = false;
            battleView.ShowSafeListening(true);
        }

        private void CompleteBattle()
        {
            if (completionCount > 0)
            {
                return;
            }

            completionCount++;
            saveData.tutorialBattleCompleted = true;
            learningService.MarkTutorialCompleted("あ", DateTimeOffset.UtcNow.ToUnixTimeMilliseconds());
            saveData.learningProgressRecords = learningService.ProgressRecords.ToList();
            TryLogEvent("tutorial_battle_completed", "Battle", new PrototypeEventPayload
            {
                targetKana = "あ",
                attemptCount = battleSession.TotalAttempts,
                status = "completed"
            });
            audioService.PlaySfx("sfx_sound_restored");
            SaveProgress("battle_result");
            storySession.Start("battle_result", saveData.expressionTendency);
            ShowStoryNode("battle_result");
        }

        private void ReplayCompletionAudio()
        {
            battleSession?.MarkReplay();
            audioService.PlayVocabulary("vocab_a_normal");
        }

        private void ShowCompletionPage()
        {
            if (completionPageShown) return;
            completionPageShown = true;
            var isFirstCompletion = !saveData.endingViewed;
            saveData.endingViewed = true;
            saveData.currentStoryNode = "prototype_complete";
            saveData.currentScene = "Completion";
            if (isFirstCompletion)
            {
                TryLogEvent("prototype_completed", "Completion", new PrototypeEventPayload
                {
                    targetKana = "あ",
                    attemptCount = battleSession == null ? 0 : battleSession.TotalAttempts,
                    status = "completed"
                });
                TrySaveData("Completion");
            }
            HideAllViews();
            CurrentScreen = ApplicationScreen.Completion;
            completionView.Show(
                battleSession == null ? saveData.answerHistory.Count : battleSession.TotalAttempts,
                battleSession != null && battleSession.ReplayedAudio,
                battleSession != null && battleSession.VisualHintUsed,
                battleSession != null && battleSession.AssistUsed);
        }

        private void ContinueAfterCompletion()
        {
            ReturnToMenu();
        }

        private void ReturnToMenu()
        {
            CancelAudioRoutine();
            audioService.StopVocabulary();
            feedbackController.CancelFeedback();
            if (saveData != null)
            {
                var returnNode = saveData.tutorialBattleCompleted
                    ? saveData.currentStoryNode
                    : storySession?.CurrentNode == null ? saveData.currentStoryNode : storySession.CurrentNode.id;
                SaveProgress(returnNode);
            }

            ShowMainMenu();
        }

        private void SaveProgress(string nodeId)
        {
            if (saveData == null) return;
            saveData.currentStoryNode = string.IsNullOrWhiteSpace(nodeId) ? "prologue_start" : nodeId;
            if (CurrentScreen != ApplicationScreen.Completion)
            {
                saveData.currentScene = "Story";
            }

            TrySaveData(saveData.currentScene);
            storyView?.ShowAutosave();
        }

        private void TryLogAnswer(QuestionData question, string answer, bool correct)
        {
            try
            {
                eventLogger.Log("question_answered", "Battle", new PrototypeEventPayload
                {
                    questionId = question.Id,
                    targetKana = question.TargetKana,
                    selectedAnswer = answer,
                    isCorrect = correct,
                    attemptCount = battleSession == null ? 0 : battleSession.TotalAttempts,
                    status = correct ? "correct" : "incorrect"
                });
            }
            catch (Exception exception)
            {
                Debug.LogWarning("Could not append the local tutorial event: " + exception.Message);
            }
        }

        private void LogFirstAudio(string audioKey)
        {
            if (hasPlayedFirstAudio) return;
            hasPlayedFirstAudio = true;
            TryLogEvent("first_audio_played", CurrentScreen.ToString(), new PrototypeEventPayload
            {
                status = string.IsNullOrWhiteSpace(audioKey) ? "placeholder" : audioKey
            });
        }

        private void TrySaveData(string sceneName)
        {
            try
            {
                saveService.Save(saveData);
                TryLogEvent("save_written", sceneName, new PrototypeEventPayload { status = "success" });
            }
            catch (Exception exception)
            {
                Debug.LogWarning("Could not write prototype save: " + exception.Message);
                TryLogEvent("save_failed", sceneName, new PrototypeEventPayload { status = "io_error" });
            }
        }

        private void TryLogEvent(string eventName, string sceneName, PrototypeEventPayload payload = null)
        {
            try
            {
                eventLogger?.Log(eventName, string.IsNullOrWhiteSpace(sceneName) ? "Prototype" : sceneName, payload);
            }
            catch (Exception exception)
            {
                Debug.LogWarning("Could not append local event '" + eventName + "': " + exception.Message);
            }
        }

        private void HideAllViews()
        {
            menuView?.SetVisible(false);
            storyView?.SetVisible(false);
            battleView?.SetVisible(false);
            settingsView?.SetVisible(false);
            completionView?.SetVisible(false);
        }

        private void CancelAudioRoutine()
        {
            if (audioRoutine == null) return;
            StopCoroutine(audioRoutine);
            audioRoutine = null;
        }

        private static StoryService LoadStory()
        {
            var result = StoryService.LoadPrototype();
            if (result.IsValid) return result.Service;
            const string fallback = "{\"startNodeId\":\"prologue_start\",\"nodes\":[{\"id\":\"prologue_start\",\"speaker\":\"澪\",\"text\":\"故事数据暂时不可用。让我们先安全地听见「あ」。\",\"backgroundId\":\"classroom\",\"characterId\":\"mio\",\"trigger\":\"\",\"audioKey\":\"\",\"nextNodeId\":\"tutorial_battle\",\"choices\":[]},{\"id\":\"tutorial_battle\",\"speaker\":\"狐音\",\"text\":\"先听一听。\",\"backgroundId\":\"silent_forest\",\"characterId\":\"kitsune\",\"trigger\":\"tutorial_battle\",\"audioKey\":\"\",\"nextNodeId\":\"battle_result\",\"choices\":[]},{\"id\":\"battle_result\",\"speaker\":\"丸丸\",\"text\":\"我听见了！\",\"backgroundId\":\"silent_forest\",\"characterId\":\"marumaru\",\"trigger\":\"\",\"audioKey\":\"\",\"nextNodeId\":\"\",\"choices\":[]}]}";
            return StoryService.Parse(fallback).Service;
        }

        private static List<QuestionData> LoadQuestions()
        {
            var asset = Resources.Load<TextAsset>("Data/PrototypeQuestions");
            var file = asset == null ? null : JsonUtility.FromJson<QuestionFile>(asset.text);
            return SelectRuntimeQuestions(file?.questions);
        }

        private static List<QuestionData> SelectRuntimeQuestions(IEnumerable<QuestionData> candidates)
        {
            var validator = new QuestionValidator();
            var valid = candidates == null
                ? new List<QuestionData>()
                : candidates.Select(validator.ValidateAndNormalize)
                    .Where(result => result.Validation.IsValid)
                    .Select(result => result.Question)
                    .ToList();
            if (valid.Count >= 2) return valid.Take(2).ToList();
            Debug.LogError("Question data is missing or invalid; using the safe built-in tutorial questions.");
            return new List<QuestionData>
            {
                CreateFallbackQuestion("tutorial_a_safe_001", "听一听，哪个是假名「あ」？"),
                CreateFallbackQuestion("tutorial_a_safe_002", "再确认一次这个声音。")
            };
        }

        private static QuestionData CreateFallbackQuestion(string id, string prompt)
        {
            return new QuestionData
            {
                Id = id,
                TargetKana = "あ",
                Prompt = prompt,
                CorrectAnswer = "あ",
                Options = new[] { "あ", "お", "え" },
                AudioKey = "vocab_a_normal",
                Explanation = "这是「あ」。重新听一次，注意张开的起音。",
                MaxAttemptsBeforeAssist = 2
            };
        }

        private void OnDestroy()
        {
            CancelAudioRoutine();
            UnsubscribeViews();
            feedbackController?.CancelFeedback();
            if (ownsServices)
            {
                audioService?.Dispose();
                ownsServices = false;
            }
        }

#if UNITY_INCLUDE_TESTS
        internal bool TestHasValidSave => saveService.HasValidSave();
        internal int TestCompletionCount => completionCount;
        internal bool TestCanContinue => saveService.HasValidSave();
        internal string TestAudioError => battleView.AudioStatus;
        internal bool TestCanConfirmListening => battleView.CanConfirmListening;
        internal string TestFeedbackText => battleView.FeedbackText;
        internal string TestAssistText => battleView.AssistText;
        internal int TestVisibleOptionCount => battleView.VisibleOptionCount;
        internal float TestMasterVolume => settings.masterVolume;
        internal float TestTextSpeed => settings.textSpeed;
        internal float TestVocabularyVolume => vocabularySource.volume;
        internal float TestSfxVolume => sfxSource.volume;
        internal float TestBgmVolume => bgmSource.volume;
        internal bool TestHapticEnabled => settings.hapticEnabled;
        internal bool TestAutoPlayVocabulary => settings.autoPlayFirstVocabulary;
        internal string TestVocabularyClipName => vocabularySource.clip == null ? string.Empty : vocabularySource.clip.name;
        internal bool TestVocabularyIsPlaying => vocabularySource.isPlaying;
        internal bool TestInputLocked => inputLocked;
        internal int TestAnswerHistoryCount => saveData == null || saveData.answerHistory == null ? 0 : saveData.answerHistory.Count;
        internal int TestPersistedAnswerCount => saveService.Load().answerHistory.Count;
        internal string TestPersistedAnswerTargetKana => saveService.Load().answerHistory.Last().TargetKana;
        internal int TestPersistedAnswerAttemptIndex => saveService.Load().answerHistory.Last().AttemptIndex;
        internal long TestPersistedAnswerTimestamp => saveService.Load().answerHistory.Last().AnsweredAtUnixMs;
        internal int TestPersistedProgressTotal => saveService.Load().learningProgressRecords.First().TotalAttempts;
        internal string TestCurrentStoryNode => storySession?.CurrentNode?.id ?? string.Empty;
        internal string[] TestLoggedEventNames
        {
            get
            {
                if (eventLogger == null || !File.Exists(eventLogger.EventLogPath)) return Array.Empty<string>();
                return File.ReadAllLines(eventLogger.EventLogPath)
                    .Select(line => Regex.Match(line, "\\\"eventName\\\":\\\"([^\\\"]+)\\\"").Groups[1].Value)
                    .Where(value => !string.IsNullOrWhiteSpace(value)).ToArray();
            }
        }

        internal void TestClearSave()
        {
            testDisableFallbackAudio = false;
            testDisableEmergencyAudio = false;
            testAudioDurationOverride = null;
            var testRoot = Path.Combine(Application.temporaryCachePath, "GojuonIsekaiRuntimeSmoke");
            Directory.CreateDirectory(testRoot);
            eventLogger = new LocalEventLogger(Path.Combine(testRoot, "prototype_events.jsonl"));
            questions = LoadQuestions();
            settings = new PrototypeSettings();
            ApplySettings();
            settingsService.Save(settings);
            ClearSave();
        }
        internal void TestBeginNewGame() => BeginNewGame();
        internal void TestContinue() => ContinueGame();
        internal void TestReturnToMenu() => ReturnToMenu();

        internal void TestAdvanceToBattle()
        {
            var guard = 0;
            while (CurrentScreen == ApplicationScreen.Story && guard++ < 40)
            {
                if (storySession.CurrentNode.choices != null && storySession.CurrentNode.choices.Length > 0)
                {
                    SelectStoryChoice(storySession.CurrentNode.choices[0]);
                }
                else
                {
                    AdvanceStory();
                }
            }
        }

        internal void TestListenAndConfirm()
        {
            PlayBattleAudio(false);
            MarkAudioFinished();
            ConfirmListening();
        }

        internal void TestSubmitAnswer(string answer) => SubmitAnswer(answer);

        internal void TestSimulateAudioFailure()
        {
            questions[0].AudioKey = "missing_audio_key";
            testDisableFallbackAudio = true;
            PlayBattleAudio(false);
        }

        internal void TestSetQuestionAudioKey(int questionIndex, string audioKey) => questions[questionIndex].AudioKey = audioKey;
        internal void TestDisableFallbackAudio() => testDisableFallbackAudio = true;
        internal void TestDisableAllAudioFallbacks()
        {
            testDisableFallbackAudio = true;
            testDisableEmergencyAudio = true;
        }
        internal void TestEnableAudioFallbacks()
        {
            testDisableFallbackAudio = false;
            testDisableEmergencyAudio = false;
        }
        internal void TestOverrideAudioDuration(float seconds) => testAudioDurationOverride = seconds;
        internal void TestAdvanceEpilogueToCompletion()
        {
            var guard = 0;
            while (CurrentScreen == ApplicationScreen.Story && guard++ < 20)
            {
                AdvanceStory();
            }
        }

        internal void TestUseUnwritableEventPath()
        {
            var blockedPath = Path.Combine(Application.temporaryCachePath, "GojuonIsekaiRuntimeSmoke", "event-log-directory");
            Directory.CreateDirectory(blockedPath);
            eventLogger = new LocalEventLogger(blockedPath);
        }
#endif

        [Serializable]
        private sealed class QuestionFile
        {
            public QuestionData[] questions;
        }
    }
}
