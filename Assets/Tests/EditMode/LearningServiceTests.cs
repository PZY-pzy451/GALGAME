using System;
using System.Collections.Generic;
using NUnit.Framework;
using GojuonIsekai.Learning;

namespace GojuonIsekai.Tests
{
    public sealed class LearningServiceTests
    {
        [Test]
        public void RecordAnswer_DeduplicatesRepeatedCorrectAnswerForTheSameQuestion()
        {
            var service = new LearningService();
            var answer = new AnswerResult("kana_i", "い", true);

            service.RecordAnswer(answer);
            service.RecordAnswer(answer);

            Assert.That(service.AnsweredQuestionIds, Is.EquivalentTo(new[] { "kana_i" }));
            Assert.That(service.MasteredQuestionIds, Is.EquivalentTo(new[] { "kana_i" }));
        }

        [Test]
        public void RecordAnswer_AllowsAnIncorrectAttemptToBecomeMasteredOnceCorrect()
        {
            var service = new LearningService();

            service.RecordAnswer(new AnswerResult("kana_i", "あ", false));
            service.RecordAnswer(new AnswerResult("kana_i", "い", true));

            Assert.That(service.AnsweredQuestionIds, Is.EquivalentTo(new[] { "kana_i" }));
            Assert.That(service.MasteredQuestionIds, Is.EquivalentTo(new[] { "kana_i" }));
        }

        [Test]
        public void AnsweredQuestionIds_DoesNotExposeAMutableBackingCollection()
        {
            var service = new LearningService();
            service.RecordAnswer(new AnswerResult("kana_i", "い", true));
            var exposedIds = (ICollection<string>)service.AnsweredQuestionIds;

            Assert.That(exposedIds.IsReadOnly, Is.True);
            Assert.That(() => exposedIds.Add("tampered"), Throws.TypeOf<NotSupportedException>());
            Assert.That(service.AnsweredQuestionIds, Is.EquivalentTo(new[] { "kana_i" }));
        }

        [Test]
        public void MasteredQuestionIds_DoesNotExposeAMutableBackingCollection()
        {
            var service = new LearningService();
            service.RecordAnswer(new AnswerResult("kana_i", "い", true));
            var exposedIds = (ICollection<string>)service.MasteredQuestionIds;

            Assert.That(exposedIds.IsReadOnly, Is.True);
            Assert.That(() => exposedIds.Add("tampered"), Throws.TypeOf<NotSupportedException>());
            Assert.That(service.MasteredQuestionIds, Is.EquivalentTo(new[] { "kana_i" }));
        }

        [Test]
        public void RecordAnswer_AggregatesCompletePerKanaLearningProgress()
        {
            var service = new LearningService();
            service.RecordAnswer(new AnswerResult("kana_a_1", "あ", "お", false, 1, false, false, 1000));
            service.RecordAnswer(new AnswerResult("kana_a_1", "あ", "あ", true, 2, true, true, 2000));
            service.MarkTutorialCompleted("あ", 3000);

            var progress = service.GetProgress("あ");

            Assert.That(progress.TargetKana, Is.EqualTo("あ"));
            Assert.That(progress.CorrectCount, Is.EqualTo(1));
            Assert.That(progress.WrongCount, Is.EqualTo(1));
            Assert.That(progress.TotalAttempts, Is.EqualTo(2));
            Assert.That(progress.FirstIndependentSuccess, Is.False);
            Assert.That(progress.TutorialCompleted, Is.True);
            Assert.That(progress.LastAnsweredAtUnixMs, Is.EqualTo(3000));
        }

        [Test]
        public void RecordAnswer_SameAnswerResultObjectIsCountedOnlyOnce()
        {
            var service = new LearningService();
            var result = new AnswerResult("kana_a_1", "あ", "あ", true, 1, false, false, 1234);

            Assert.That(service.RecordAnswer(result), Is.True);
            Assert.That(service.RecordAnswer(result), Is.False);

            var progress = service.GetProgress("あ");
            Assert.That(progress.TotalAttempts, Is.EqualTo(1));
            Assert.That(progress.CorrectCount, Is.EqualTo(1));
            Assert.That(progress.FirstIndependentSuccess, Is.True);
        }

        [Test]
        public void AnswerResult_LegacyConstructorRemainsCompatibleWithNewSchema()
        {
            var legacy = new AnswerResult("kana_a", "あ", true);

            Assert.That(legacy.QuestionId, Is.EqualTo("kana_a"));
            Assert.That(legacy.Answer, Is.EqualTo("あ"));
            Assert.That(legacy.IsCorrect, Is.True);
            Assert.That(legacy.TargetKana, Is.EqualTo("あ"));
            Assert.That(legacy.AttemptIndex, Is.EqualTo(1));
            Assert.That(legacy.ReplayedAudio, Is.False);
            Assert.That(legacy.AssistUsed, Is.False);
            Assert.That(legacy.AnsweredAtUnixMs, Is.GreaterThan(0));
        }
    }
}
