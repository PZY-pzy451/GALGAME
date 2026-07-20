using System;
using System.Linq;
using GojuonIsekai.Battle;
using GojuonIsekai.Core;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Feedback;
using GojuonIsekai.UI;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;
using System.Reflection;
using System.Collections.Generic;

namespace GojuonIsekai.Tests
{
    public sealed class RuntimeCoordinatorTests
    {
        [Test]
        public void AudioPlaybackPolicy_UsesPitchAdjustedDurationWithoutTruncation()
        {
            Assert.That(AudioPlaybackPolicy.EffectiveDuration(2.4f, 0.5f), Is.EqualTo(4.8f).Within(0.001f));
            Assert.That(AudioPlaybackPolicy.EffectiveDuration(2.4f, 2f), Is.EqualTo(1.2f).Within(0.001f));
        }

        [Test]
        public void AudioPlaybackPolicy_MissingKeysRequireAudibleEmergencyPlaceholder()
        {
            var fallback = AudioPlaybackPolicy.Resolve("missing_key", key => key == "vocab_a_normal");
            Assert.That(fallback.ShowFailureMessage, Is.True);
            Assert.That(fallback.SelectedAudioKey, Is.EqualTo("vocab_a_normal"));
            var emergency = AudioPlaybackPolicy.Resolve("missing_key", key => key == AudioPlaybackPolicy.EmergencyVocabularyKey);
            Assert.That(emergency.ShowFailureMessage, Is.True);
            Assert.That(emergency.SelectedAudioKey, Is.EqualTo(AudioPlaybackPolicy.EmergencyVocabularyKey));
            Assert.That(emergency.UsesEmergencyPlaceholder, Is.True);

            var fault = AudioPlaybackPolicy.Resolve("missing_key", key => false);
            Assert.That(fault.SelectedAudioKey, Is.Null);
            Assert.That(fault.HasPlayableAudio, Is.False);
        }

        [Test]
        public void StoryRuntimeSession_GenericChoiceFollowsDataTargetAndRecordsTendency()
        {
            const string json = "{\"startNodeId\":\"start\",\"nodes\":[{\"id\":\"start\",\"speaker\":\"澪\",\"text\":\"选择\",\"backgroundId\":\"classroom\",\"characterId\":\"mio\",\"nextNodeId\":\"\",\"choices\":[{\"id\":\"generic_choice\",\"text\":\"关心对方\",\"nextNodeId\":\"target\",\"expressionTendency\":\"Empathy\"}]},{\"id\":\"target\",\"speaker\":\"狐音\",\"text\":\"抵达\",\"backgroundId\":\"forest\",\"characterId\":\"kitsune\",\"nextNodeId\":\"\",\"choices\":[]}]}";
            var service = StoryService.Parse(json).Service;
            var session = new StoryRuntimeSession(service);

            session.Start();
            var selected = session.SelectChoice("generic_choice");

            Assert.That(selected.id, Is.EqualTo("target"));
            Assert.That(session.ExpressionTendency, Is.EqualTo(ExpressionTendency.Empathy));
        }

        [Test]
        public void BattleRuntimeSession_SeparatesWrongAnswerFromSecondWrongAssist()
        {
            var wrongOnly = new BattleRuntimeSession(Questions(), 17);
            wrongOnly.ConfirmListening();
            wrongOnly.SubmitAnswer("お");
            Assert.That(wrongOnly.HadWrongAnswer, Is.True);
            Assert.That(wrongOnly.AssistUsed, Is.False);
            Assert.That(wrongOnly.GetVisibleOptions("お"), Has.Count.EqualTo(3));
            wrongOnly.SubmitAnswer("あ");
            wrongOnly.ConfirmListening();
            wrongOnly.SubmitAnswer("あ");
            Assert.That(wrongOnly.IsCompleted, Is.True);
            Assert.That(wrongOnly.AssistUsed, Is.False);

            var assisted = new BattleRuntimeSession(Questions(), 17);
            assisted.ConfirmListening();
            assisted.SubmitAnswer("お");
            assisted.SubmitAnswer("え");
            Assert.That(assisted.HadWrongAnswer, Is.True);
            Assert.That(assisted.AssistUsed, Is.True);
            Assert.That(assisted.GetVisibleOptions("え"), Has.Count.EqualTo(2));
        }

        [Test]
        public void BattleRuntimeSession_AssistEscalationResetsForEveryQuestion()
        {
            var session = new BattleRuntimeSession(Questions(), 23);
            session.ConfirmListening();

            session.SubmitAnswer("お");
            Assert.That(session.WrongCountForQuestion, Is.EqualTo(1));
            Assert.That(session.VisualHintUsed, Is.True);
            Assert.That(session.AssistUsed, Is.False);
            Assert.That(session.GetVisibleOptions("お"), Has.Count.EqualTo(3));

            session.SubmitAnswer("え");
            Assert.That(session.AssistUsed, Is.True);
            Assert.That(session.GetVisibleOptions("え"), Has.Count.EqualTo(2));
            session.SubmitAnswer("あ");
            Assert.That(session.WrongCountForQuestion, Is.Zero);

            session.ConfirmListening();
            session.SubmitAnswer("お");
            Assert.That(session.WrongCountForQuestion, Is.EqualTo(1));
            Assert.That(session.GetVisibleOptions("お"), Has.Count.EqualTo(3),
                "Run-wide assist history must not remove an option on the next question's first wrong answer.");
            session.SubmitAnswer("え");
            Assert.That(session.GetVisibleOptions("え"), Has.Count.EqualTo(2));
        }

        [Test]
        public void RuntimeQuestionSelection_BlankTargetKanaForcesSafeFallbackSet()
        {
            var invalid = Questions();
            invalid[1].TargetKana = " ";
            var method = typeof(PrototypeAppController).GetMethod(
                "SelectRuntimeQuestions",
                BindingFlags.Static | BindingFlags.NonPublic);

            Assert.That(method, Is.Not.Null, "Runtime question selection must be testable at the validator boundary.");
            LogAssert.Expect(LogType.Error, "Question data is missing or invalid; using the safe built-in tutorial questions.");
            var selected = (List<QuestionData>)method.Invoke(null, new object[] { invalid });

            Assert.That(selected, Has.Count.EqualTo(2));
            Assert.That(selected.All(question => question.Id.StartsWith("tutorial_a_safe_", StringComparison.Ordinal)), Is.True);
            Assert.That(selected.All(question => question.TargetKana == "あ"), Is.True);
        }

        [TestCase(false, false, "你第一次开口，声音就找到了方向。")]
        [TestCase(true, false, "声音并不要求第一次就完美。\n你愿意再说一次，它就会再次回应。")]
        [TestCase(true, true, "你认真听过，也愿意重新尝试。\n这同样是声音留下来的方式。")]
        public void CompletionSummary_ReturnsExactReachableVariant(bool hadWrong, bool assistUsed, string expected)
        {
            Assert.That(CompletionSummary.Resolve(hadWrong, assistUsed), Is.EqualTo(expected));
        }

        [Test]
        public void RuntimeFont_VerifiesRequiredChineseAndJapaneseGlyphs()
        {
            Assert.That(PrototypeTheme.HasRequiredGlyphs(PrototypeTheme.Font), Is.True);
        }

        [Test]
        public void HapticService_EditorInvocationsAreSafeNoOps()
        {
            var hostObject = new GameObject("HapticServiceEditorTestHost");
            try
            {
                var host = hostObject.AddComponent<SafeAreaFitter>();
                var enabledProviderCalls = 0;
                var service = new HapticService(host, () =>
                {
                    enabledProviderCalls++;
                    return true;
                });

                Assert.DoesNotThrow(service.PlayLightSuccess);
                Assert.DoesNotThrow(service.PlayShortError);
                Assert.That(enabledProviderCalls, Is.Zero,
                    "Unsupported Editor execution must no-op before querying the user's enabled setting.");
            }
            finally
            {
                UnityEngine.Object.DestroyImmediate(hostObject);
            }
        }

        private static QuestionData[] Questions()
        {
            return new[]
            {
                new QuestionData { Id = "q1", TargetKana = "あ", Prompt = "q1", CorrectAnswer = "あ", Options = new[] { "あ", "お", "え" }, AudioKey = "vocab_a_normal" },
                new QuestionData { Id = "q2", TargetKana = "あ", Prompt = "q2", CorrectAnswer = "あ", Options = new[] { "あ", "お", "え" }, AudioKey = "vocab_a_normal" }
            };
        }
    }
}
