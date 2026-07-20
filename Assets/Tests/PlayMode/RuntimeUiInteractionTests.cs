using System;
using System.Collections;
using System.Linq;
using System.Reflection;
using System.Text.RegularExpressions;
using GojuonIsekai.Core;
using GojuonIsekai.UI;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;
using UnityEngine.UI;

namespace GojuonIsekai.Tests
{
    public sealed class RuntimeUiInteractionTests
    {
        [UnityTest]
        public IEnumerator ActualButtonsDriveMenuStoryBattleCompletionReturnAndContinue()
        {
            var controller = PrepareCleanController();
            yield return null;

            Button("NewGameButton").onClick.Invoke();
            yield return null;
            Assert.That(GameObject.Find("StoryView"), Is.Not.Null);

            var dialogue = Button("DialoguePanel");
            dialogue.onClick.Invoke();
            Assert.That(Text("DialogueText").text, Is.EqualTo("轮到我朗读了。教室忽然安静得能听见翻页声。"), "First click must complete the typewriter.");
            dialogue.onClick.Invoke();
            yield return null;
            Button("DialoguePanel").onClick.Invoke();
            Button("DialoguePanel").onClick.Invoke();
            yield return null;
            Button("DialoguePanel").onClick.Invoke();
            Button("DialoguePanel").onClick.Invoke();
            yield return null;
            Button("DialoguePanel").onClick.Invoke();
            var choice = Button("Choice_try_again");
            choice.onClick.Invoke();
            Assert.That(choice.interactable, Is.False, "Choice must lock after one submission.");
            yield return null;

            var renderedKitsuneWritingPlaceholder = false;
            for (var guard = 0; guard < 40 && GameObject.Find("BattleView") == null; guard++)
            {
                var advance = Button("DialoguePanel");
                advance.onClick.Invoke();
                if (Text("DialogueText").text.Contains("狐音用光写下"))
                {
                    var staging = Text("StagingEffect");
                    Assert.That(staging, Is.Not.Null);
                    Assert.That(staging.gameObject.activeInHierarchy, Is.True);
                    Assert.That(staging.text, Does.Contain("PLACEHOLDER"));
                    renderedKitsuneWritingPlaceholder = true;
                }
                advance.onClick.Invoke();
                yield return null;
            }

            Assert.That(GameObject.Find("BattleView"), Is.Not.Null);
            Assert.That(renderedKitsuneWritingPlaceholder, Is.True,
                "The kitsune_writes_a node must be active and rendered before its placeholder label is asserted.");
            Assert.That(GameObject.Find("SoundBarrier").GetComponentInChildren<Text>().text, Does.Contain("PLACEHOLDER"));
            var confirm = Button("ConfirmListeningButton");
            Assert.That(confirm.interactable, Is.False);
            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.62f);
            Assert.That(confirm.interactable, Is.True);
            confirm.onClick.Invoke();
            yield return null;
            Button("Option_あ").onClick.Invoke();
            Assert.That(ButtonsNamedPrefix("Option_").All(button => !button.interactable), Is.True);
            Assert.That(GameObject.Find("InputBlocker"), Is.Not.Null);
            yield return new WaitForSecondsRealtime(1.15f);

            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.62f);
            Button("ConfirmListeningButton").onClick.Invoke();
            yield return null;
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);

            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
            Assert.That(Text("CompletionSummary").text, Does.Contain("是否使用提示：否"));
            Assert.That(Text("CompletionSummary").text, Does.EndWith("你第一次开口，声音就找到了方向。"));
            Assert.That(Text("RestoredKana").text, Does.Contain("PLACEHOLDER"));
            Button("ReturnMenuButton").onClick.Invoke();
            yield return null;
            Button("NewGameButton").onClick.Invoke();
            Assert.That(GameObject.Find("ConfirmationDialog"), Is.Not.Null);
            Button("CancelButton").onClick.Invoke();
            Assert.That(Button("ContinueButton").interactable, Is.True);
            Button("ContinueButton").onClick.Invoke();
            yield return null;
            Assert.That(GameObject.Find("StoryView"), Is.Not.Null);
        }

        [UnityTest]
        public IEnumerator MissingAudioFallsBackThenActualButtonsStillComplete()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestSetQuestionAudioKey", 0, "missing_audio_key");
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");

            Button("PlayAudioButton").onClick.Invoke();
            Assert.That(Text("AudioStatus").text, Is.EqualTo("音频暂时无法播放，请再次点击"));
            yield return new WaitForSecondsRealtime(0.62f);
            Assert.That(Button("ConfirmListeningButton").interactable, Is.True, "Fallback listening must unlock confirmation.");
            Button("ConfirmListeningButton").onClick.Invoke();
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);
            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.62f);
            Button("ConfirmListeningButton").onClick.Invoke();
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
        }

        [UnityTest]
        public IEnumerator MissingFallbackPlaysEmergencyPlaceholderBeforeUnlockingAndCompletes()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestSetQuestionAudioKey", 0, "missing_audio_key");
            Invoke(controller, "TestDisableFallbackAudio");
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Button("PlayAudioButton").onClick.Invoke();
            Assert.That(Text("AudioStatus").text, Does.Contain("PLACEHOLDER"));
            Assert.That(Text("AudioStatus").text, Does.Not.Contain("播放完毕"));
            Assert.That(GetProperty(controller, "TestVocabularyClipName"), Is.EqualTo("PLACEHOLDER_vocab_emergency"));
            Assert.That(GetProperty(controller, "TestVocabularyIsPlaying"), Is.EqualTo(true));
            Assert.That(Button("ConfirmListeningButton").interactable, Is.False);
            yield return new WaitForSecondsRealtime(0.3f);
            Assert.That(Button("ConfirmListeningButton").interactable, Is.False,
                "Emergency audio must not be treated as completed before its effective playback duration.");
            Assert.That(Text("AudioStatus").text, Does.Not.Contain("播放完毕"));
            yield return new WaitForSecondsRealtime(0.5f);
            Assert.That(Button("ConfirmListeningButton").interactable, Is.True);
            Button("ConfirmListeningButton").onClick.Invoke();
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);
            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.72f);
            Button("ConfirmListeningButton").onClick.Invoke();
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
        }

        [UnityTest]
        public IEnumerator LongEffectivePlaybackDoesNotUnlockAtLegacyCap()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestOverrideAudioDuration", 1.6f);
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.25f);
            Assert.That(Button("ConfirmListeningButton").interactable, Is.False);
            yield return new WaitForSecondsRealtime(0.45f);
            Assert.That(Button("ConfirmListeningButton").interactable, Is.True);
        }

        [UnityTest]
        public IEnumerator SettingsControlsApplyAndSafeAreaUsesNormalizedAnchors()
        {
            var controller = PrepareCleanController();
            yield return null;
            Button("SettingsButton").onClick.Invoke();
            var sliders = UnityEngine.Object.FindObjectsOfType<Slider>().OrderBy(slider => slider.transform.parent.GetSiblingIndex()).ToArray();
            Assert.That(sliders.Length, Is.EqualTo(5));
            sliders[0].value = 0.4f;
            sliders[1].value = 0.5f;
            sliders[2].value = 0.6f;
            sliders[3].value = 0.7f;
            sliders[4].value = 1.5f;
            var toggles = UnityEngine.Object.FindObjectsOfType<Toggle>();
            foreach (var toggle in toggles) toggle.isOn = false;
            Assert.That(GetProperty(controller, "TestMasterVolume"), Is.EqualTo(0.4f));
            Assert.That(GetProperty(controller, "TestTextSpeed"), Is.EqualTo(1.5f));
            Assert.That(GetProperty(controller, "TestVocabularyVolume"), Is.EqualTo(0.28f).Within(0.001f));
            Assert.That(GetProperty(controller, "TestSfxVolume"), Is.EqualTo(0.24f).Within(0.001f));
            Assert.That(GetProperty(controller, "TestBgmVolume"), Is.EqualTo(0.2f).Within(0.001f));
            Assert.That(GetProperty(controller, "TestHapticEnabled"), Is.EqualTo(false));
            Assert.That(GetProperty(controller, "TestAutoPlayVocabulary"), Is.EqualTo(false));

            var fitter = UnityEngine.Object.FindObjectOfType<SafeAreaFitter>();
            Invoke(fitter, "TestApplySafeArea", new Rect(100f, 50f, 1800f, 900f), new Vector2Int(2000, 1000));
            var rect = fitter.GetComponent<RectTransform>();
            Assert.That(rect.anchorMin.x, Is.EqualTo(0.05f).Within(0.001f));
            Assert.That(rect.anchorMin.y, Is.EqualTo(0.05f).Within(0.001f));
            Assert.That(rect.anchorMax.x, Is.EqualTo(0.95f).Within(0.001f));
            Assert.That(rect.anchorMax.y, Is.EqualTo(0.95f).Within(0.001f));
        }

        [UnityTest]
        public IEnumerator BootstrapDeduplicatesControllersBeforeApplicationUse()
        {
            var controller = PrepareCleanController();
            var duplicate = new GameObject("DuplicateController");
            duplicate.AddComponent<PrototypeAppController>();
            EnsureBootstrap();
            EnsureBootstrap();
            yield return null;
            Assert.That(UnityEngine.Object.FindObjectsOfType<PrototypeAppController>().Length, Is.EqualTo(1));
            Assert.That(UnityEngine.Object.FindObjectsOfType<Canvas>().Count(canvas => canvas.name == "PrototypeCanvas"), Is.EqualTo(1));
            Assert.That(controller, Is.Not.Null);
        }

        [UnityTest]
        public IEnumerator OneWrongWithoutAssistShowsExactVisibleRetryCopy()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            yield return CompleteBattleWithActualButtons(new[] { "お", "あ", "あ" });
            Assert.That(Text("CompletionSummary").text, Does.Contain("是否使用提示：是"));
            Assert.That(Text("CompletionSummary").text, Does.EndWith("声音并不要求第一次就完美。\n你愿意再说一次，它就会再次回应。"));
        }

        [UnityTest]
        public IEnumerator TwoWrongsShowsExactVisibleAssistCopy()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            yield return CompleteBattleWithActualButtons(new[] { "お", "え", "あ", "あ" });
            Assert.That(Text("CompletionSummary").text, Does.Contain("是否使用提示：是"));
            Assert.That(Text("CompletionSummary").text, Does.EndWith("你认真听过，也愿意重新尝试。\n这同样是声音留下来的方式。"));
        }

        [UnityTest]
        public IEnumerator AssistEscalationResetsOnSecondQuestionUsingActualButtons()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            yield return ListenAndConfirmWithActualButtons();

            WrongOptionButton().onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.65f);
            Assert.That(ButtonsNamedPrefix("Option_").Length, Is.EqualTo(3));
            Assert.That(Text("AssistIndicator").text, Does.Contain("视觉提示"));
            WrongOptionButton().onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.65f);
            Assert.That(ButtonsNamedPrefix("Option_").Length, Is.EqualTo(2));
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.65f);

            yield return ListenAndConfirmWithActualButtons();
            WrongOptionButton().onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.65f);
            Assert.That(ButtonsNamedPrefix("Option_").Length, Is.EqualTo(3));
            Assert.That(Text("AssistIndicator").text, Does.Contain("视觉提示"));
            WrongOptionButton().onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.65f);
            Assert.That(ButtonsNamedPrefix("Option_").Length, Is.EqualTo(2));
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);

            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
            Assert.That(Text("CompletionSummary").text, Does.Contain("是否使用提示：是"));
            Assert.That(Text("CompletionSummary").text, Does.EndWith("你认真听过，也愿意重新尝试。\n这同样是声音留下来的方式。"));
            Assert.That((string[])GetProperty(controller, "TestLoggedEventNames"), Does.Contain("assist_activated"));
        }

        [UnityTest]
        public IEnumerator FinalCorrectRequiresBattleResultSoundRestoredAndPrototypeCompleteBeforeCompletion()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");

            yield return ListenConfirmAndAnswer("あ");
            yield return ListenConfirmAndAnswer("あ");

            Assert.That(GameObject.Find("CompletionView"), Is.Null);
            Assert.That(GameObject.Find("StoryView"), Is.Not.Null);
            Assert.That(GetProperty(controller, "TestCurrentStoryNode"), Is.EqualTo("battle_result"));
            Button("DialoguePanel").onClick.Invoke();
            Assert.That(Text("DialogueText").text, Does.Contain("错误没有嘲笑我"));
            Assert.That(GetProperty(controller, "TestCompletionCount"), Is.EqualTo(1));

            Button("DialoguePanel").onClick.Invoke();
            yield return null;
            Assert.That(GetProperty(controller, "TestCurrentStoryNode"), Is.EqualTo("sound_restored"));
            Button("DialoguePanel").onClick.Invoke();
            Assert.That(Text("DialogueText").text, Does.Contain("啊！"), "sound_restored must follow battle_result.");
            Assert.That(GameObject.Find("CompletionView"), Is.Null);

            Button("DialoguePanel").onClick.Invoke();
            yield return null;
            Assert.That(GetProperty(controller, "TestCurrentStoryNode"), Is.EqualTo("prototype_complete"));
            Button("DialoguePanel").onClick.Invoke();
            Assert.That(Text("DialogueText").text, Does.Contain("下一个声音"), "prototype_complete must follow sound_restored.");
            Assert.That(GameObject.Find("CompletionView"), Is.Null);

            Button("DialoguePanel").onClick.Invoke();
            yield return null;
            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
            Assert.That(GetProperty(controller, "TestCompletionCount"), Is.EqualTo(1));

            Button("ContinueStoryButton").onClick.Invoke();
            yield return null;
            Assert.That(GameObject.Find("StoryView"), Is.Null, "Completion continue must never rewind to battle_result.");
            Assert.That(GameObject.Find("MainMenuView"), Is.Not.Null);
        }

        [UnityTest]
        public IEnumerator CompletedSaveCanReopenCompletionInSameSessionWithoutDuplicateSettlement()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            yield return CompleteBattleWithActualButtons(new[] { "あ", "あ" });
            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
            var completedEventsBefore = ((string[])GetProperty(controller, "TestLoggedEventNames"))
                .Count(eventName => eventName == "prototype_completed");

            Button("ContinueStoryButton").onClick.Invoke();
            yield return null;
            Button("ContinueButton").onClick.Invoke();
            yield return null;
            Assert.That(GetProperty(controller, "TestCurrentStoryNode"), Is.EqualTo("prototype_complete"));
            Button("DialoguePanel").onClick.Invoke();
            Button("DialoguePanel").onClick.Invoke();
            yield return null;

            Assert.That(GameObject.Find("CompletionView"), Is.Not.Null);
            Assert.That(GetProperty(controller, "TestCompletionCount"), Is.EqualTo(1));
            var completedEventsAfter = ((string[])GetProperty(controller, "TestLoggedEventNames"))
                .Count(eventName => eventName == "prototype_completed");
            Assert.That(completedEventsAfter, Is.EqualTo(completedEventsBefore), "Reopening a completed save must not re-award completion.");
        }

        [UnityTest]
        public IEnumerator ActiveReplayLocksRealAnswerButtonsUntilAudioActuallyEnds()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestOverrideAudioDuration", 1.0f);
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Invoke(controller, "TestListenAndConfirm");

            Button("ReplayButton").onClick.Invoke();
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(true));
            Assert.That(ButtonsNamedPrefix("Option_").All(button => !button.interactable), Is.True);
            Button("Option_あ").onClick.Invoke();
            Assert.That(GetProperty(controller, "TestAnswerHistoryCount"), Is.EqualTo(0));
            yield return new WaitForSecondsRealtime(0.35f);
            Assert.That(ButtonsNamedPrefix("Option_").All(button => !button.interactable), Is.True);
            yield return new WaitForSecondsRealtime(0.75f);
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(false));
            Assert.That(ButtonsNamedPrefix("Option_").All(button => button.interactable), Is.True);
        }

        [UnityTest]
        public IEnumerator WrongAnswerAutoReplayKeepsRealButtonsLockedUntilPlaybackEnds()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestOverrideAudioDuration", 0.9f);
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Invoke(controller, "TestListenAndConfirm");

            WrongOptionButton().onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.05f);
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(true));
            Assert.That(ButtonsNamedPrefix("Option_").All(button => !button.interactable), Is.True);
            Button("Option_あ").onClick.Invoke();
            Assert.That(GetProperty(controller, "TestAnswerHistoryCount"), Is.EqualTo(1));
            yield return new WaitForSecondsRealtime(0.95f);
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(false));
            Assert.That(ButtonsNamedPrefix("Option_").All(button => button.interactable), Is.True);
        }

        [UnityTest]
        public IEnumerator RuntimeEmitsRequiredPrivacySafePrototypeEventsWithoutBlockingFlow()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            yield return ListenConfirmAndAnswer("お");
            yield return new WaitForSecondsRealtime(0.7f);
            Button("Option_あ").onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);
            yield return ListenConfirmAndAnswer("あ");
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            yield return AdvanceCurrentDialogue();
            Button("ReturnMenuButton").onClick.Invoke();
            Button("ContinueButton").onClick.Invoke();
            yield return null;

            var eventNames = (string[])GetProperty(controller, "TestLoggedEventNames");
            Assert.That(eventNames, Does.Contain("game_started"));
            Assert.That(eventNames, Does.Contain("new_game_started"));
            Assert.That(eventNames, Does.Contain("story_choice_selected"));
            Assert.That(eventNames, Does.Contain("first_audio_played"));
            Assert.That(eventNames, Does.Contain("audio_replayed"));
            Assert.That(eventNames, Does.Contain("question_answered"));
            Assert.That(eventNames, Does.Contain("tutorial_battle_completed"));
            Assert.That(eventNames, Does.Contain("prototype_completed"));
            Assert.That(eventNames, Does.Contain("save_written"));
            Assert.That(eventNames, Does.Contain("save_loaded"));
            Assert.That(eventNames, Does.Contain("continue_game_selected"));
        }

        [UnityTest]
        public IEnumerator EventWriteFailureDoesNotBlockNewGame()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestUseUnwritableEventPath");
            LogAssert.Expect(LogType.Warning, new Regex("Could not append local event 'new_game_started'"));
            LogAssert.Expect(LogType.Warning, new Regex("Could not append local event 'save_written'"));

            Assert.DoesNotThrow(() => Invoke(controller, "TestBeginNewGame"));
            yield return null;

            Assert.That(GameObject.Find("StoryView"), Is.Not.Null);
        }

        [UnityTest]
        public IEnumerator EveryAnswerSubmissionImmediatelyPersistsCompleteLearningRecord()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Invoke(controller, "TestListenAndConfirm");

            WrongOptionButton().onClick.Invoke();

            Assert.That(GetProperty(controller, "TestPersistedAnswerCount"), Is.EqualTo(1));
            Assert.That(GetProperty(controller, "TestPersistedAnswerTargetKana"), Is.EqualTo("あ"));
            Assert.That(GetProperty(controller, "TestPersistedAnswerAttemptIndex"), Is.EqualTo(1));
            Assert.That(GetProperty(controller, "TestPersistedAnswerTimestamp"), Is.GreaterThan(0L));
            Assert.That(GetProperty(controller, "TestPersistedProgressTotal"), Is.EqualTo(1));
            yield return null;
        }

        [UnityTest]
        public IEnumerator ReplayFailureKeepsAnswersLockedButAllowsAudioRetry()
        {
            var controller = PrepareCleanController();
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Invoke(controller, "TestListenAndConfirm");
            Invoke(controller, "TestSetQuestionAudioKey", 0, "missing_audio_key");
            Invoke(controller, "TestDisableAllAudioFallbacks");

            LogAssert.Expect(LogType.Warning, new Regex("Audio temporarily cannot play"));
            LogAssert.Expect(LogType.Error, "No audible vocabulary fallback could be started; listening remains retryable and locked.");
            Button("ReplayButton").onClick.Invoke();
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(true));
            Assert.That(ButtonsNamedPrefix("Option_").All(button => !button.interactable), Is.True);
            Assert.That(Text("AudioStatus").text, Does.Contain("重试"));
            yield return new WaitForSecondsRealtime(0.8f);
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(true));

            Invoke(controller, "TestEnableAudioFallbacks");
            Button("ReplayButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.7f);
            Assert.That(GetProperty(controller, "TestInputLocked"), Is.EqualTo(false));
            Assert.That(ButtonsNamedPrefix("Option_").All(button => button.interactable), Is.True);
        }

        private static IEnumerator CompleteBattleWithActualButtons(string[] answers)
        {
            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.62f);
            Button("ConfirmListeningButton").onClick.Invoke();
            var answerIndex = 0;
            while (answerIndex < answers.Length)
            {
                Button("Option_" + answers[answerIndex++]).onClick.Invoke();
                yield return new WaitForSecondsRealtime(1.65f);
                if (GameObject.Find("CompletionView") != null) yield break;
                if (GameObject.Find("ConfirmListeningButton") != null && Button("ConfirmListeningButton").gameObject.activeInHierarchy)
                {
                    Button("PlayAudioButton").onClick.Invoke();
                    yield return new WaitForSecondsRealtime(0.62f);
                    Button("ConfirmListeningButton").onClick.Invoke();
                }
            }

            if (GameObject.Find("StoryView") != null)
            {
                yield return AdvanceCurrentDialogue();
                yield return AdvanceCurrentDialogue();
                yield return AdvanceCurrentDialogue();
            }
        }

        private static IEnumerator ListenAndConfirmWithActualButtons()
        {
            Button("PlayAudioButton").onClick.Invoke();
            yield return new WaitForSecondsRealtime(0.62f);
            Button("ConfirmListeningButton").onClick.Invoke();
            yield return null;
        }

        private static IEnumerator ListenConfirmAndAnswer(string answer)
        {
            yield return ListenAndConfirmWithActualButtons();
            Button("Option_" + answer).onClick.Invoke();
            yield return new WaitForSecondsRealtime(1.15f);
        }

        private static IEnumerator AdvanceCurrentDialogue()
        {
            Button("DialoguePanel").onClick.Invoke();
            Button("DialoguePanel").onClick.Invoke();
            yield return null;
        }

        private static Button WrongOptionButton()
        {
            var button = ButtonsNamedPrefix("Option_").FirstOrDefault(item => item.name != "Option_あ");
            Assert.That(button, Is.Not.Null, "Expected at least one visible wrong option.");
            return button;
        }

        private static PrototypeAppController PrepareCleanController()
        {
            EnsureBootstrap();
            var controller = UnityEngine.Object.FindObjectOfType<PrototypeAppController>();
            Invoke(controller, "TestClearSave");
            return controller;
        }

        private static void EnsureBootstrap()
        {
            typeof(RuntimeBootstrap).GetMethod("EnsureInitialized", BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic).Invoke(null, null);
        }

        private static Button Button(string name)
        {
            var button = UnityEngine.Object.FindObjectsOfType<Button>().FirstOrDefault(item => item.name == name);
            Assert.That(button, Is.Not.Null, "Expected active button: " + name);
            return button;
        }

        private static Button[] ButtonsNamedPrefix(string prefix)
        {
            return UnityEngine.Object.FindObjectsOfType<Button>().Where(item => item.name.StartsWith(prefix, StringComparison.Ordinal)).ToArray();
        }

        private static Text Text(string name)
        {
            return UnityEngine.Object.FindObjectsOfType<Text>().FirstOrDefault(item => item.name == name);
        }

        private static void Invoke(object target, string methodName, params object[] arguments)
        {
            var method = target.GetType().GetMethod(methodName, BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
            Assert.That(method, Is.Not.Null, "Missing test seam: " + methodName);
            method.Invoke(target, arguments);
        }

        private static object GetProperty(object target, string propertyName)
        {
            var property = target.GetType().GetProperty(propertyName, BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
            Assert.That(property, Is.Not.Null, "Missing observable property: " + propertyName);
            return property.GetValue(target);
        }
    }
}
