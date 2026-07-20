using System;

namespace GojuonIsekai.Battle
{
    [Serializable]
    public sealed class QuestionData
    {
        public string Id;
        public string Prompt;
        public string TargetKana;
        public string CorrectAnswer;
        public string[] Options;
        public string AudioKey;
        public string Explanation;
        public int MaxAttemptsBeforeAssist = 2;
    }
}
