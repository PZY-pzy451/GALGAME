using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;

namespace GojuonIsekai.Save
{
    public sealed class JsonFileSaveService : ISaveService
    {
        public const string DefaultFileName = "prototype_save.json";

        private readonly string savePath;

        public JsonFileSaveService(string path = null)
        {
            savePath = string.IsNullOrWhiteSpace(path)
                ? Path.Combine(Application.persistentDataPath, DefaultFileName)
                : path;
        }

        // These paths are reserved and owned by this service.
        public string SavePath => savePath;
        public string BackupPath => savePath + ".backup";
        public string TemporaryPath => savePath + ".tmp";
        public string QuarantinePath => savePath + ".corrupt";
        public string PreviousPath => savePath + ".previous";

        public bool HasValidSave()
        {
            PrototypeSaveData ignored;
            return TryLoad(savePath, out ignored) || TryLoad(BackupPath, out ignored);
        }

        public PrototypeSaveData Load()
        {
            if (!File.Exists(savePath) && !File.Exists(BackupPath))
            {
                return CreateSafeEmptyState();
            }

            PrototypeSaveData saveData;
            if (TryLoad(savePath, out saveData))
            {
                return saveData;
            }

            Debug.LogWarning("The primary prototype save is unavailable or corrupt. Trying its backup.");
            if (TryLoad(BackupPath, out saveData))
            {
                return saveData;
            }

            Debug.LogError("Neither the primary nor backup prototype save could be loaded. Starting with a safe empty state.");
            return CreateSafeEmptyState();
        }

        public void Save(PrototypeSaveData saveData)
        {
            if (saveData == null)
            {
                throw new ArgumentNullException(nameof(saveData));
            }

            Normalize(saveData);
            EnsureParentDirectory(savePath);
            WriteUtf8(TemporaryPath, JsonUtility.ToJson(saveData));

            PrototypeSaveData validatedTemporaryData;
            if (!TryLoad(TemporaryPath, out validatedTemporaryData))
            {
                throw new InvalidDataException("The temporary prototype save failed validation and was not promoted.");
            }

            PrototypeSaveData existingSave;
            var primaryIsValid = File.Exists(savePath) && TryLoad(savePath, out existingSave);
            if (primaryIsValid)
            {
                File.Copy(savePath, BackupPath, true);
            }

            if (File.Exists(savePath))
            {
                PromoteTemporaryFile(primaryIsValid);
                return;
            }

            File.Move(TemporaryPath, savePath);
        }

        public void DeleteSave()
        {
            DeleteIfPresent(savePath);
            DeleteIfPresent(BackupPath);
            DeleteIfPresent(TemporaryPath);
            DeleteIfPresent(QuarantinePath);
            DeleteIfPresent(PreviousPath);
        }

        private static bool TryLoad(string path, out PrototypeSaveData saveData)
        {
            saveData = null;
            if (!File.Exists(path))
            {
                return false;
            }

            try
            {
                var json = File.ReadAllText(path, new UTF8Encoding(false));
                if (string.IsNullOrWhiteSpace(json))
                {
                    Debug.LogWarning("Prototype save file is empty: " + path);
                    return false;
                }

                saveData = JsonUtility.FromJson<PrototypeSaveData>(json);
                if (saveData == null)
                {
                    Debug.LogWarning("Prototype save JSON has no data: " + path);
                    return false;
                }

                Normalize(saveData);
                return true;
            }
            catch (Exception exception)
            {
                Debug.LogWarning("Could not read prototype save '" + path + "': " + exception.Message);
                saveData = null;
                return false;
            }
        }

        private static PrototypeSaveData CreateSafeEmptyState()
        {
            return new PrototypeSaveData();
        }

        private static void Normalize(PrototypeSaveData saveData)
        {
            if (saveData.answerHistory == null)
            {
                saveData.answerHistory = new List<Learning.AnswerResult>();
            }

            if (saveData.learningProgress == null || saveData.learningProgress.Count == 0)
            {
                saveData.learningProgress = new List<string> { "あ" };
            }

            var fallbackKana = saveData.learningProgress[0];
            var attemptByQuestion = new Dictionary<string, int>(StringComparer.Ordinal);
            foreach (var answer in saveData.answerHistory)
            {
                if (answer == null) continue;
                if (string.IsNullOrWhiteSpace(answer.TargetKana))
                {
                    answer.TargetKana = answer.IsCorrect && !string.IsNullOrWhiteSpace(answer.Answer)
                        ? answer.Answer.Trim()
                        : fallbackKana;
                }

                int previousAttempts;
                attemptByQuestion.TryGetValue(answer.QuestionId ?? string.Empty, out previousAttempts);
                if (answer.AttemptIndex <= 0) answer.AttemptIndex = previousAttempts + 1;
                attemptByQuestion[answer.QuestionId ?? string.Empty] = Math.Max(previousAttempts, answer.AttemptIndex);
            }

            if (saveData.learningProgressRecords == null || saveData.learningProgressRecords.Count == 0)
            {
                var learning = new Learning.LearningService();
                foreach (var answer in saveData.answerHistory)
                {
                    if (answer != null) learning.RecordAnswer(answer);
                }

                if (saveData.tutorialBattleCompleted) learning.MarkTutorialCompleted(fallbackKana, 0);
                saveData.learningProgressRecords = new List<Learning.LearningProgress>(learning.ProgressRecords);
            }

            if (saveData.saveVersion <= 0)
            {
                saveData.saveVersion = 1;
            }

            if (saveData.saveVersion < PrototypeSaveData.CurrentSaveVersion)
            {
                saveData.saveVersion = PrototypeSaveData.CurrentSaveVersion;
            }

            if (string.IsNullOrWhiteSpace(saveData.currentStoryNode))
            {
                saveData.currentStoryNode = saveData.tutorialBattleCompleted ? "battle_result" : "prologue_start";
            }

            if (string.IsNullOrWhiteSpace(saveData.currentScene))
            {
                saveData.currentScene = "Story";
            }
        }

        private static void EnsureParentDirectory(string path)
        {
            var directory = Path.GetDirectoryName(path);
            if (!string.IsNullOrEmpty(directory))
            {
                Directory.CreateDirectory(directory);
            }
        }

        private static void WriteUtf8(string path, string contents)
        {
            File.WriteAllText(path, contents, new UTF8Encoding(false));
        }

        private void PromoteTemporaryFile(bool primaryIsValid)
        {
            var displacedPath = primaryIsValid ? PreviousPath : QuarantinePath;
            DeleteIfPresent(displacedPath);
            File.Move(savePath, displacedPath);

            try
            {
                File.Move(TemporaryPath, savePath);
            }
            catch (Exception promotionException)
            {
                try
                {
                    File.Move(displacedPath, savePath);
                }
                catch (Exception restoreException)
                {
                    throw new IOException(
                        "Could not promote the temporary prototype save and restore the displaced primary. " +
                        "The displaced file remains at '" + displacedPath + "'. Restore error: " + restoreException.Message,
                        promotionException);
                }

                throw;
            }

            if (primaryIsValid)
            {
                DeleteIfPresent(displacedPath);
            }
        }

        private static void DeleteIfPresent(string path)
        {
            if (File.Exists(path))
            {
                File.Delete(path);
            }
        }
    }
}
