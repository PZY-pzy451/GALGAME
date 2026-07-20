using System;
using System.Collections.Generic;
using System.Linq;
using GojuonIsekai.Battle;

namespace GojuonIsekai.Core
{
    /// <summary>Owns tutorial question progression, attempts, shuffling, and assist escalation.</summary>
    public sealed class BattleRuntimeSession
    {
        private readonly TutorialBattleMachine machine;
        private readonly QuestionShuffler shuffler = new QuestionShuffler();
        private int shuffleSeed;
        private IReadOnlyList<string> shuffledOptions;

        public BattleRuntimeSession(IEnumerable<QuestionData> questions, int seed)
        {
            machine = new TutorialBattleMachine(questions);
            shuffleSeed = seed;
        }

        public QuestionData CurrentQuestion => machine.CurrentQuestion;
        public BattleState State => machine.State;
        public bool HadWrongAnswer { get; private set; }
        public bool VisualHintUsed { get; private set; }
        public bool AssistUsed { get; private set; }
        public bool ReplayedAudio { get; private set; }
        public int WrongCountForQuestion { get; private set; }
        public int TotalAttempts { get; private set; }
        public bool IsCompleted => machine.State == BattleState.Completed;
        public int CompletionCount => machine.CompletionCount;

        public IReadOnlyList<string> ConfirmListening()
        {
            if (machine.State != BattleState.AwaitingAudio) return shuffledOptions ?? Array.Empty<string>();
            machine.AcknowledgeAudio();
            shuffledOptions = shuffler.ShuffleOptions(machine.CurrentQuestion, new Random(shuffleSeed++)).ToArray();
            return shuffledOptions;
        }

        public BattleTransition SubmitAnswer(string answer)
        {
            TotalAttempts++;
            var transition = machine.SubmitAnswer(answer);
            if (transition == BattleTransition.Incorrect)
            {
                HadWrongAnswer = true;
                WrongCountForQuestion++;
                VisualHintUsed = true;
                var threshold = Math.Max(2, CurrentQuestion.MaxAttemptsBeforeAssist);
                AssistUsed |= WrongCountForQuestion >= threshold;
                return transition;
            }

            if (transition == BattleTransition.QuestionAdvanced || transition == BattleTransition.Completed)
            {
                WrongCountForQuestion = 0;
                shuffledOptions = null;
            }

            return transition;
        }

        public IReadOnlyList<string> GetVisibleOptions(string selectedAnswer)
        {
            var result = (shuffledOptions ?? Array.Empty<string>()).ToList();
            var threshold = Math.Max(2, CurrentQuestion.MaxAttemptsBeforeAssist);
            if (WrongCountForQuestion < threshold || result.Count <= 2) return result;
            var correct = CurrentQuestion.CorrectAnswer;
            var removable = result.FirstOrDefault(value => value != correct && value != selectedAnswer)
                ?? result.FirstOrDefault(value => value != correct);
            if (removable != null) result.Remove(removable);
            return result;
        }

        public void MarkReplay()
        {
            ReplayedAudio = true;
        }
    }
}
