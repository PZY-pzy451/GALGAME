using NUnit.Framework;
using GojuonIsekai.Battle;

namespace GojuonIsekai.Tests
{
    public sealed class BattleStateTests
    {
        [Test]
        public void SubmitAnswer_RequiresListeningBeforeAnswersAreAccepted()
        {
            var machine = new TutorialBattleMachine(CreateQuestions());

            var transition = machine.SubmitAnswer("い");

            Assert.That(transition, Is.EqualTo(BattleTransition.IgnoredUntilAudioAcknowledged));
            Assert.That(machine.State, Is.EqualTo(BattleState.AwaitingAudio));
        }

        [Test]
        public void SubmitAnswer_EnablesAndUsesAssistAfterAnIncorrectAnswer()
        {
            var machine = new TutorialBattleMachine(CreateQuestions());
            machine.AcknowledgeAudio();

            var incorrectTransition = machine.SubmitAnswer("あ");
            var assistTransition = machine.UseAssist();

            Assert.That(incorrectTransition, Is.EqualTo(BattleTransition.Incorrect));
            Assert.That(machine.IsAssistAvailable, Is.True);
            Assert.That(assistTransition, Is.EqualTo(BattleTransition.AssistShown));
            Assert.That(machine.IsAssistShown, Is.True);
        }

        [Test]
        public void SubmitAnswer_CompletesOnlyOnceAfterTheSecondCorrectAnswer()
        {
            var machine = new TutorialBattleMachine(CreateQuestions());
            machine.AcknowledgeAudio();
            var firstTransition = machine.SubmitAnswer("い");
            machine.AcknowledgeAudio();
            var completionTransition = machine.SubmitAnswer("え");
            var repeatedTransition = machine.SubmitAnswer("え");

            Assert.That(firstTransition, Is.EqualTo(BattleTransition.QuestionAdvanced));
            Assert.That(completionTransition, Is.EqualTo(BattleTransition.Completed));
            Assert.That(repeatedTransition, Is.EqualTo(BattleTransition.AlreadyCompleted));
            Assert.That(machine.State, Is.EqualTo(BattleState.Completed));
            Assert.That(machine.CompletionCount, Is.EqualTo(1));
        }

        private static QuestionData[] CreateQuestions()
        {
            return new[]
            {
                new QuestionData
                {
                    Id = "kana_i",
                    Prompt = "Select i.",
                    CorrectAnswer = "い",
                    Options = new[] { "あ", "い", "う" },
                    AudioKey = "kana_i"
                },
                new QuestionData
                {
                    Id = "kana_e",
                    Prompt = "Select e.",
                    CorrectAnswer = "え",
                    Options = new[] { "う", "え", "お" },
                    AudioKey = "kana_e"
                }
            };
        }
    }
}
