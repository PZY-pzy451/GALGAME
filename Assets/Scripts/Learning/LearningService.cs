using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.Linq;

namespace GojuonIsekai.Learning
{
    [Serializable]
    public sealed class LearningProgress
    {
        public string TargetKana;
        public int CorrectCount;
        public int WrongCount;
        public int TotalAttempts;
        public bool FirstIndependentSuccess;
        public bool TutorialCompleted;
        public long LastAnsweredAtUnixMs;

        public LearningProgress Clone()
        {
            return new LearningProgress
            {
                TargetKana = TargetKana,
                CorrectCount = CorrectCount,
                WrongCount = WrongCount,
                TotalAttempts = TotalAttempts,
                FirstIndependentSuccess = FirstIndependentSuccess,
                TutorialCompleted = TutorialCompleted,
                LastAnsweredAtUnixMs = LastAnsweredAtUnixMs
            };
        }
    }

    public sealed class LearningService
    {
        private readonly HashSet<AnswerResult> recordedAnswerObjects = new HashSet<AnswerResult>();
        private readonly HashSet<string> answeredQuestionIds = new HashSet<string>(StringComparer.Ordinal);
        private readonly HashSet<string> masteredQuestionIds = new HashSet<string>(StringComparer.Ordinal);
        private readonly Dictionary<string, LearningProgress> progressByKana =
            new Dictionary<string, LearningProgress>(StringComparer.Ordinal);

        public LearningService(IEnumerable<LearningProgress> existingProgress = null)
        {
            if (existingProgress == null) return;
            foreach (var progress in existingProgress)
            {
                if (progress == null || string.IsNullOrWhiteSpace(progress.TargetKana)) continue;
                progressByKana[progress.TargetKana] = progress.Clone();
            }
        }

        public IReadOnlyCollection<string> AnsweredQuestionIds => CreateReadOnlySnapshot(answeredQuestionIds);

        public IReadOnlyCollection<string> MasteredQuestionIds => CreateReadOnlySnapshot(masteredQuestionIds);

        public IReadOnlyList<LearningProgress> ProgressRecords => new ReadOnlyCollection<LearningProgress>(
            progressByKana.Values.OrderBy(progress => progress.TargetKana, StringComparer.Ordinal)
                .Select(progress => progress.Clone()).ToList());

        public bool RecordAnswer(AnswerResult answer)
        {
            if (answer == null) throw new ArgumentNullException(nameof(answer));
            if (string.IsNullOrWhiteSpace(answer.QuestionId))
            {
                throw new ArgumentException("Question ID is required.", nameof(answer));
            }

            if (!recordedAnswerObjects.Add(answer)) return false;
            var targetKana = ResolveTargetKana(answer);
            var progress = GetOrCreateProgress(targetKana);
            progress.TotalAttempts++;
            if (answer.IsCorrect)
            {
                progress.CorrectCount++;
                progress.FirstIndependentSuccess |= !answer.ReplayedAudio && !answer.AssistUsed;
                masteredQuestionIds.Add(answer.QuestionId);
            }
            else
            {
                progress.WrongCount++;
            }

            progress.LastAnsweredAtUnixMs = Math.Max(progress.LastAnsweredAtUnixMs, answer.AnsweredAtUnixMs);
            answeredQuestionIds.Add(answer.QuestionId);
            return true;
        }

        public bool MarkTutorialCompleted(string targetKana, long completedAtUnixMs)
        {
            if (string.IsNullOrWhiteSpace(targetKana)) throw new ArgumentException("Target kana is required.", nameof(targetKana));
            var progress = GetOrCreateProgress(targetKana.Trim());
            var changed = !progress.TutorialCompleted;
            progress.TutorialCompleted = true;
            progress.LastAnsweredAtUnixMs = Math.Max(progress.LastAnsweredAtUnixMs, completedAtUnixMs);
            return changed;
        }

        public LearningProgress GetProgress(string targetKana)
        {
            if (string.IsNullOrWhiteSpace(targetKana)) return null;
            LearningProgress progress;
            return progressByKana.TryGetValue(targetKana.Trim(), out progress) ? progress.Clone() : null;
        }

        private LearningProgress GetOrCreateProgress(string targetKana)
        {
            LearningProgress progress;
            if (progressByKana.TryGetValue(targetKana, out progress)) return progress;
            progress = new LearningProgress { TargetKana = targetKana };
            progressByKana.Add(targetKana, progress);
            return progress;
        }

        private static string ResolveTargetKana(AnswerResult answer)
        {
            var targetKana = answer.TargetKana;
            if (string.IsNullOrWhiteSpace(targetKana) && answer.IsCorrect) targetKana = answer.Answer;
            if (string.IsNullOrWhiteSpace(targetKana))
            {
                throw new ArgumentException("Target kana is required for learning aggregation.", nameof(answer));
            }

            return targetKana.Trim();
        }

        private static IReadOnlyCollection<string> CreateReadOnlySnapshot(HashSet<string> questionIds)
        {
            return new ReadOnlyCollection<string>(new List<string>(questionIds));
        }
    }
}
