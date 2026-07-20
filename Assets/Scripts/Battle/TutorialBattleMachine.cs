using System;
using System.Collections.Generic;

namespace GojuonIsekai.Battle
{
    public enum BattleState
    {
        AwaitingAudio,
        AwaitingAnswer,
        Completed
    }

    public enum BattleTransition
    {
        IgnoredUntilAudioAcknowledged,
        Incorrect,
        QuestionAdvanced,
        Completed,
        AlreadyCompleted,
        AssistShown,
        AssistUnavailable
    }

    public sealed class TutorialBattleMachine
    {
        private readonly List<QuestionData> questions;
        private int currentQuestionIndex;

        public TutorialBattleMachine(IEnumerable<QuestionData> questions)
        {
            if (questions == null)
            {
                throw new ArgumentNullException(nameof(questions));
            }

            this.questions = new List<QuestionData>(questions);
            if (this.questions.Count == 0)
            {
                throw new ArgumentException("At least one question is required.", nameof(questions));
            }

            for (var index = 0; index < this.questions.Count; index++)
            {
                if (this.questions[index] == null)
                {
                    throw new ArgumentException("Questions cannot contain null entries.", nameof(questions));
                }
            }

            State = BattleState.AwaitingAudio;
        }

        public BattleState State { get; private set; }

        public QuestionData CurrentQuestion => State == BattleState.Completed
            ? null
            : questions[currentQuestionIndex];

        public bool IsAssistAvailable { get; private set; }

        public bool IsAssistShown { get; private set; }

        public int CompletionCount { get; private set; }

        public void AcknowledgeAudio()
        {
            if (State == BattleState.AwaitingAudio)
            {
                State = BattleState.AwaitingAnswer;
            }
        }

        public BattleTransition SubmitAnswer(string answer)
        {
            if (State == BattleState.Completed)
            {
                return BattleTransition.AlreadyCompleted;
            }

            if (State == BattleState.AwaitingAudio)
            {
                return BattleTransition.IgnoredUntilAudioAcknowledged;
            }

            if (!string.Equals(answer, CurrentQuestion.CorrectAnswer, StringComparison.Ordinal))
            {
                IsAssistAvailable = true;
                return BattleTransition.Incorrect;
            }

            IsAssistAvailable = false;
            IsAssistShown = false;
            currentQuestionIndex++;
            if (currentQuestionIndex < questions.Count)
            {
                State = BattleState.AwaitingAudio;
                return BattleTransition.QuestionAdvanced;
            }

            State = BattleState.Completed;
            CompletionCount++;
            return BattleTransition.Completed;
        }

        public BattleTransition UseAssist()
        {
            if (State != BattleState.AwaitingAnswer || !IsAssistAvailable)
            {
                return BattleTransition.AssistUnavailable;
            }

            IsAssistShown = true;
            return BattleTransition.AssistShown;
        }
    }
}
