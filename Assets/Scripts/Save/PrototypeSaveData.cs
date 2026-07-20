using System;
using System.Collections.Generic;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Learning;

namespace GojuonIsekai.Save
{
    [Serializable]
    public sealed class PrototypeSaveData
    {
        public const int CurrentSaveVersion = 3;

        public int saveVersion = CurrentSaveVersion;
        public string currentStoryNode = "prologue_start";
        public string currentScene = "Story";
        public bool tutorialBattleCompleted;
        public bool endingViewed;
        public List<AnswerResult> answerHistory = new List<AnswerResult>();
        public List<string> learningProgress = new List<string> { "あ" };
        public List<LearningProgress> learningProgressRecords = new List<LearningProgress>();
        public ExpressionTendency expressionTendency = ExpressionTendency.Neutral;
    }

    public interface ISaveService
    {
        bool HasValidSave();
        PrototypeSaveData Load();
        void Save(PrototypeSaveData saveData);
        void DeleteSave();
    }
}
