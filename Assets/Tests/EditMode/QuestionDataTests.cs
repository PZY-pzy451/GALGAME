using System;
using NUnit.Framework;
using GojuonIsekai.Battle;

namespace GojuonIsekai.Tests
{
    public sealed class QuestionDataTests
    {
        [Test]
        public void Validate_RejectsBlankQuestionId()
        {
            var question = CreateValidQuestion();
            question.Id = " ";

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Question ID is required."));
        }

        [Test]
        public void Validate_RejectsOptionsThatDoNotContainTheCorrectAnswer()
        {
            var question = CreateValidQuestion();
            question.Options = new[] { "あ", "う", "え" };

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Options must include the correct answer."));
        }

        [Test]
        public void Validate_RejectsDuplicateOrBlankOptions()
        {
            var question = CreateValidQuestion();
            question.Options = new[] { "い", "い", " " };

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Options must be unique and non-empty."));
        }

        [Test]
        public void Validate_RejectsMissingAudioKey()
        {
            var question = CreateValidQuestion();
            question.AudioKey = string.Empty;

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Audio key is required."));
        }

        [Test]
        public void Validate_RejectsBlankTargetKana()
        {
            var question = CreateValidQuestion();
            question.TargetKana = " \t ";

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Target kana is required."));
        }

        [Test]
        public void ValidateAndNormalize_TrimsOptionsAndCorrectAnswerWithoutChangingJapanese()
        {
            var question = CreateValidQuestion();
            question.CorrectAnswer = " い ";
            question.Options = new[] { " あ ", " い ", " う " };

            var result = new QuestionValidator().ValidateAndNormalize(question);

            Assert.That(result.Validation.IsValid, Is.True, string.Join("\n", result.Validation.Errors));
            Assert.That(result.Question.CorrectAnswer, Is.EqualTo("い"));
            Assert.That(result.Question.Options, Is.EqualTo(new[] { "あ", "い", "う" }));
            Assert.That(question.CorrectAnswer, Is.EqualTo(" い "), "Normalization must not mutate loaded source data.");
        }

        [TestCase(1)]
        [TestCase(5)]
        public void Validate_RejectsOptionCountsOutsideTwoThroughFour(int count)
        {
            var question = CreateValidQuestion();
            question.Options = new[] { "い", "あ", "う", "え", "お" };
            Array.Resize(ref question.Options, count);

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Questions require between two and four options."));
        }

        [Test]
        public void Validate_UsesTrimmedValuesForDuplicateAndCorrectOptionChecks()
        {
            var question = CreateValidQuestion();
            question.CorrectAnswer = " い ";
            question.Options = new[] { "い", " い ", "う" };

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Options must be unique and non-empty."));
            Assert.That(result.Errors, Does.Not.Contain("Options must include the correct answer."));
        }

        [Test]
        public void Validate_RejectsNonPositiveAssistThreshold()
        {
            var question = CreateValidQuestion();
            question.MaxAttemptsBeforeAssist = 0;

            var result = new QuestionValidator().Validate(question);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Max attempts before assist must be greater than zero."));
        }

        [Test]
        public void ShuffleOptions_ReturnsShuffledCopyWithoutMutatingQuestionData()
        {
            var question = CreateValidQuestion();
            var original = (string[])question.Options.Clone();

            var shuffled = new QuestionShuffler().ShuffleOptions(question, new Random(12));

            Assert.That(shuffled, Is.Not.SameAs(question.Options));
            Assert.That(shuffled, Is.EquivalentTo(original));
            Assert.That(question.Options, Is.EqualTo(original));
        }

        [Test]
        public void ShuffleOptions_UsesTheSeedToProduceARepeatableKnownOrder()
        {
            var question = CreateValidQuestion();

            var firstShuffle = new QuestionShuffler().ShuffleOptions(question, new Random(12));
            var secondShuffle = new QuestionShuffler().ShuffleOptions(question, new Random(12));

            Assert.That(firstShuffle, Is.EqualTo(new[] { "い", "あ", "う" }));
            Assert.That(secondShuffle, Is.EqualTo(firstShuffle));
        }

        private static QuestionData CreateValidQuestion()
        {
            return new QuestionData
            {
                Id = "kana_i",
                Prompt = "Select the kana for i.",
                TargetKana = "い",
                CorrectAnswer = "い",
                Options = new[] { "あ", "い", "う" },
                AudioKey = "kana_i"
            };
        }
    }
}
