using System;

namespace GojuonIsekai.Learning
{
    [Serializable]
    public sealed class AnswerResult
    {
        public AnswerResult(string questionId, string answer, bool isCorrect)
            : this(questionId, answer, answer, isCorrect, 1, false, false,
                DateTimeOffset.UtcNow.ToUnixTimeMilliseconds())
        {
        }

        public AnswerResult(
            string questionId,
            string targetKana,
            string answer,
            bool isCorrect,
            int attemptIndex,
            bool replayedAudio,
            bool assistUsed,
            long answeredAtUnixMs)
        {
            QuestionId = questionId;
            TargetKana = targetKana;
            Answer = answer;
            IsCorrect = isCorrect;
            AttemptIndex = attemptIndex;
            ReplayedAudio = replayedAudio;
            AssistUsed = assistUsed;
            AnsweredAtUnixMs = answeredAtUnixMs;
        }

        public string QuestionId;

        public string Answer;

        public bool IsCorrect;

        public string TargetKana;

        public int AttemptIndex;

        public bool ReplayedAudio;

        public bool AssistUsed;

        public long AnsweredAtUnixMs;
    }
}
