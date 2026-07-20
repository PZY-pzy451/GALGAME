using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using GojuonIsekai.Core;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Learning;
using GojuonIsekai.Save;
using GojuonIsekai.Settings;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;

namespace GojuonIsekai.Tests
{
    public sealed class SaveServiceTests
    {
        private string testDirectory;

        [SetUp]
        public void SetUp()
        {
            testDirectory = Path.Combine(Path.GetTempPath(), "GojuonIsekaiSaveTests", Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(testDirectory);
        }

        [TearDown]
        public void TearDown()
        {
            if (Directory.Exists(testDirectory))
            {
                Directory.Delete(testDirectory, true);
            }
        }

        [Test]
        public void SaveAndLoad_PreservesJapaneseUnicodeAndLearningData()
        {
            var service = new JsonFileSaveService(SavePath());
            var expected = new PrototypeSaveData
            {
                answerHistory = new List<AnswerResult> { new AnswerResult("kana_a", "あ", true) },
                learningProgress = new List<string> { "あ", "ん" },
                expressionTendency = ExpressionTendency.Curious
            };

            service.Save(expected);
            var loaded = service.Load();

            Assert.That(File.ReadAllText(SavePath(), new UTF8Encoding(false)), Does.Contain("あ"));
            Assert.That(loaded.answerHistory[0].Answer, Is.EqualTo("あ"));
            Assert.That(loaded.learningProgress, Is.EqualTo(new[] { "あ", "ん" }));
            Assert.That(loaded.expressionTendency, Is.EqualTo(ExpressionTendency.Curious));
            Assert.That(service.HasValidSave(), Is.True);
        }

        [Test]
        public void Load_MigratesLegacyMissingVersionAndNullListsToSafeDefaults()
        {
            File.WriteAllText(SavePath(), "{\"answerHistory\":null,\"learningProgress\":null}", new UTF8Encoding(false));

            var loaded = new JsonFileSaveService(SavePath()).Load();

            Assert.That(loaded.saveVersion, Is.EqualTo(PrototypeSaveData.CurrentSaveVersion));
            Assert.That(loaded.answerHistory, Is.Not.Null);
            Assert.That(loaded.learningProgress, Is.EqualTo(new[] { "あ" }));
            Assert.That(loaded.expressionTendency, Is.EqualTo(ExpressionTendency.Neutral));
            Assert.That(loaded.learningProgressRecords, Is.Not.Null);
        }

        [Test]
        public void Load_MigratesLegacyAnswerResultsIntoCompleteLearningSchema()
        {
            File.WriteAllText(SavePath(),
                "{\"saveVersion\":2,\"answerHistory\":[{\"QuestionId\":\"legacy_a\",\"Answer\":\"あ\",\"IsCorrect\":true}],\"learningProgress\":[\"あ\"]}",
                new UTF8Encoding(false));

            var loaded = new JsonFileSaveService(SavePath()).Load();

            Assert.That(loaded.saveVersion, Is.EqualTo(PrototypeSaveData.CurrentSaveVersion));
            Assert.That(loaded.answerHistory, Has.Count.EqualTo(1));
            Assert.That(loaded.answerHistory[0].TargetKana, Is.EqualTo("あ"));
            Assert.That(loaded.answerHistory[0].AttemptIndex, Is.EqualTo(1));
            Assert.That(loaded.learningProgressRecords, Has.Count.EqualTo(1));
            Assert.That(loaded.learningProgressRecords[0].TargetKana, Is.EqualTo("あ"));
            Assert.That(loaded.learningProgressRecords[0].CorrectCount, Is.EqualTo(1));
            Assert.That(loaded.learningProgressRecords[0].TotalAttempts, Is.EqualTo(1));
        }

        [Test]
        public void Load_UsesBackupWhenOfficialSaveIsCorrupt()
        {
            var service = new JsonFileSaveService(SavePath());
            service.Save(new PrototypeSaveData { learningProgress = new List<string> { "か" } });
            service.Save(new PrototypeSaveData { learningProgress = new List<string> { "さ" } });
            File.WriteAllText(SavePath(), "not json", new UTF8Encoding(false));

            var loaded = service.Load();

            Assert.That(loaded.learningProgress, Is.EqualTo(new[] { "か" }));
        }

        [Test]
        public void Load_ReturnsSafeEmptyStateWhenOfficialAndBackupAreCorrupt()
        {
            File.WriteAllText(SavePath(), "not json", new UTF8Encoding(false));
            File.WriteAllText(SavePath() + ".backup", "also not json", new UTF8Encoding(false));
            LogAssert.Expect(LogType.Error, "Neither the primary nor backup prototype save could be loaded. Starting with a safe empty state.");

            var loaded = new JsonFileSaveService(SavePath()).Load();

            Assert.That(loaded.answerHistory, Is.Empty);
            Assert.That(loaded.learningProgress, Is.EqualTo(new[] { "あ" }));
            Assert.That(loaded.expressionTendency, Is.EqualTo(ExpressionTendency.Neutral));
        }

        [Test]
        public void Load_ReturnsSafeEmptyStateWithoutLoggingWhenNoSaveFilesExist()
        {
            LogAssert.NoUnexpectedReceived();

            var loaded = new JsonFileSaveService(SavePath()).Load();

            Assert.That(loaded.answerHistory, Is.Empty);
            Assert.That(loaded.learningProgress, Is.EqualTo(new[] { "あ" }));
        }

        [Test]
        public void Save_RecoversFromCorruptPrimaryWithoutOverwritingLastValidBackup()
        {
            var service = new JsonFileSaveService(SavePath());
            service.Save(new PrototypeSaveData { learningProgress = new List<string> { "か" } });
            service.Save(new PrototypeSaveData { learningProgress = new List<string> { "さ" } });
            File.WriteAllText(SavePath(), "not json", new UTF8Encoding(false));

            var recovered = service.Load();
            service.Save(recovered);
            File.WriteAllText(SavePath(), "still not json", new UTF8Encoding(false));

            Assert.That(service.Load().learningProgress, Is.EqualTo(new[] { "か" }));
        }

        [Test]
        public void Save_QuarantinesCorruptPrimaryWhilePreservingTheLastValidBackup()
        {
            var service = new JsonFileSaveService(SavePath());
            service.Save(new PrototypeSaveData { learningProgress = new List<string> { "か" } });
            service.Save(new PrototypeSaveData { learningProgress = new List<string> { "さ" } });
            File.WriteAllText(SavePath(), "corrupt primary", new UTF8Encoding(false));

            service.Save(service.Load());

            Assert.That(File.ReadAllText(service.QuarantinePath, new UTF8Encoding(false)), Is.EqualTo("corrupt primary"));
            Assert.That(new JsonFileSaveService(service.BackupPath).Load().learningProgress, Is.EqualTo(new[] { "か" }));
        }

        [Test]
        public void DeleteSave_RemovesOfficialTemporaryAndBackupFiles()
        {
            var service = new JsonFileSaveService(SavePath());
            service.Save(new PrototypeSaveData());
            File.WriteAllText(SavePath() + ".tmp", "temporary", new UTF8Encoding(false));
            File.WriteAllText(service.QuarantinePath, "corrupt", new UTF8Encoding(false));
            File.WriteAllText(service.PreviousPath, "previous", new UTF8Encoding(false));

            service.DeleteSave();

            Assert.That(File.Exists(SavePath()), Is.False);
            Assert.That(File.Exists(SavePath() + ".backup"), Is.False);
            Assert.That(File.Exists(SavePath() + ".tmp"), Is.False);
            Assert.That(File.Exists(service.QuarantinePath), Is.False);
            Assert.That(File.Exists(service.PreviousPath), Is.False);
            Assert.That(service.HasValidSave(), Is.False);
        }

        [Test]
        public void Settings_UseSeparateFileAndApplyDefaultsForMissingValues()
        {
            var saveService = new JsonFileSaveService(SavePath());
            var settingsPath = Path.Combine(testDirectory, "prototype_settings.json");
            var settingsService = new SettingsService(settingsPath);
            saveService.Save(new PrototypeSaveData { learningProgress = new List<string> { "た" } });
            File.WriteAllText(settingsPath, "{\"textSpeed\":0}", new UTF8Encoding(false));

            var settings = settingsService.Load();

            Assert.That(settings.masterVolume, Is.EqualTo(PrototypeSettings.DefaultMasterVolume));
            Assert.That(settings.textSpeed, Is.EqualTo(PrototypeSettings.DefaultTextSpeed));
            Assert.That(File.ReadAllText(SavePath(), new UTF8Encoding(false)), Does.Not.Contain("textSpeed"));
            Assert.That(File.ReadAllText(settingsPath, new UTF8Encoding(false)), Does.Not.Contain("learningProgress"));
        }

        [Test]
        public void Settings_SaveAndLoad_PreservesConfiguredValues()
        {
            var settingsPath = Path.Combine(testDirectory, "prototype_settings.json");
            var service = new SettingsService(settingsPath);

            service.Save(new PrototypeSettings
            {
                masterVolume = 0.4f,
                musicVolume = 0.35f,
                sfxVolume = 0.6f,
                voiceVolume = 0.75f,
                textSpeed = 1.5f,
                hapticEnabled = false,
                autoPlayFirstVocabulary = false
            });

            var loaded = service.Load();
            Assert.That(loaded.masterVolume, Is.EqualTo(0.4f));
            Assert.That(loaded.musicVolume, Is.EqualTo(0.35f));
            Assert.That(loaded.sfxVolume, Is.EqualTo(0.6f));
            Assert.That(loaded.voiceVolume, Is.EqualTo(0.75f));
            Assert.That(loaded.textSpeed, Is.EqualTo(1.5f));
            Assert.That(loaded.hapticEnabled, Is.False);
            Assert.That(loaded.autoPlayFirstVocabulary, Is.False);
        }

        [Test]
        public void Settings_RecoverySave_PreservesLastValidBackupWhenPrimaryIsCorrupt()
        {
            var settingsPath = Path.Combine(testDirectory, "prototype_settings.json");
            var service = new SettingsService(settingsPath);
            service.Save(new PrototypeSettings { masterVolume = 0.4f });
            service.Save(new PrototypeSettings { masterVolume = 0.8f });
            File.WriteAllText(settingsPath, "not json", new UTF8Encoding(false));

            var recovered = service.Load();
            service.Save(recovered);
            File.WriteAllText(settingsPath, "still not json", new UTF8Encoding(false));

            Assert.That(service.Load().masterVolume, Is.EqualTo(0.4f));
        }

        [Test]
        public void EventLogger_AppendsPrivacySafeUtf8JsonLines()
        {
            var logPath = Path.Combine(testDirectory, "prototype_events.jsonl");
            var logger = new LocalEventLogger(logPath, "session-42", () => "2026-07-20T01:02:03.0000000Z");

            logger.Log("answer_recorded", "Tutorial", new PrototypeEventPayload
            {
                questionId = "kana_a",
                targetKana = "あ",
                selectedAnswer = "あ",
                choiceId = "choice_1",
                isCorrect = true,
                attemptCount = 1,
                status = "correct"
            });

            var line = File.ReadAllText(logPath, new UTF8Encoding(false));
            Assert.That(line, Does.Contain("\"eventName\":\"answer_recorded\""));
            Assert.That(line, Does.Contain("\"timestamp\":\"2026-07-20T01:02:03.0000000Z\""));
            Assert.That(line, Does.Contain("\"sessionId\":\"session-42\""));
            Assert.That(line, Does.Contain("\"sceneName\":\"Tutorial\""));
            Assert.That(line, Does.Contain("あ"));
            Assert.That(line, Does.Not.Contain("deviceId"));
            Assert.That(line, Does.Not.Contain("email"));
        }

        [Test]
        public void EventLogger_AllowsEmptyAndEventSpecificOptionalPayloads()
        {
            var logPath = Path.Combine(testDirectory, "prototype_events.jsonl");
            var logger = new LocalEventLogger(logPath, "session-42", () => "2026-07-20T01:02:03.0000000Z");

            logger.Log("game_started", "MainMenu");
            logger.Log("story_choice_selected", "Story", new PrototypeEventPayload { choiceId = "try_again" });
            logger.Log("save_failed", "Story", new PrototypeEventPayload { status = "io_error" });

            var lines = File.ReadAllLines(logPath, new UTF8Encoding(false));
            Assert.That(lines, Has.Length.EqualTo(3));
            Assert.That(lines[0], Does.Contain("\"eventName\":\"game_started\""));
            Assert.That(lines[1], Does.Contain("\"choiceId\":\"try_again\""));
            Assert.That(lines[2], Does.Contain("\"status\":\"io_error\""));
        }

        [Test]
        public void EventLogger_SupportsEveryRequiredPrototypeEventName()
        {
            var logPath = Path.Combine(testDirectory, "prototype_events.jsonl");
            var logger = new LocalEventLogger(logPath);
            var required = new[]
            {
                "game_started", "new_game_started", "continue_game_selected", "story_choice_selected",
                "first_audio_played", "audio_replayed", "question_answered", "assist_activated",
                "tutorial_battle_completed", "prototype_completed", "save_written", "save_loaded", "save_failed"
            };

            foreach (var eventName in required)
            {
                Assert.DoesNotThrow(() => logger.Log(eventName, "Prototype"), eventName);
            }

            Assert.That(File.ReadAllLines(logPath), Has.Length.EqualTo(required.Length));
        }

        [Test]
        public void EventLogger_RejectsPersonalDataAndDoesNotExposeRawPayloadApi()
        {
            var logPath = Path.Combine(testDirectory, "prototype_events.jsonl");
            var logger = new LocalEventLogger(logPath, "session-42", () => "2026-07-20T01:02:03.0000000Z");
            var prohibitedPayload = new PrototypeEventPayload
            {
                questionId = "kana_a",
                targetKana = "あ",
                selectedAnswer = "alice@example.com",
                choiceId = "choice_1",
                status = "correct"
            };

            Assert.That(() => logger.Log("answer_recorded", "Tutorial", prohibitedPayload), Throws.TypeOf<ArgumentException>());
            Assert.That(typeof(LocalEventLogger).GetMethod("Log", new[] { typeof(string), typeof(string), typeof(string) }), Is.Null);
            Assert.That(File.Exists(logPath), Is.False);
        }

        [Test]
        public void EventLogger_RejectsNonAllowlistedIdentifierValues()
        {
            var logger = new LocalEventLogger(Path.Combine(testDirectory, "prototype_events.jsonl"));
            var prohibitedPayload = new PrototypeEventPayload
            {
                questionId = "山田太郎",
                targetKana = "あ",
                selectedAnswer = "あ",
                choiceId = "choice_1",
                status = "correct"
            };

            Assert.That(() => logger.Log("answer_recorded", "Tutorial", prohibitedPayload), Throws.TypeOf<ArgumentException>());
        }

        private string SavePath()
        {
            return Path.Combine(testDirectory, "prototype_save.json");
        }
    }
}
