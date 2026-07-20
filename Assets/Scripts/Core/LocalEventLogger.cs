using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using UnityEngine;

namespace GojuonIsekai.Core
{
    public sealed class LocalEventLogger
    {
        public const string DefaultFileName = "prototype_events.jsonl";

        private readonly string eventLogPath;
        private readonly string sessionId;
        private readonly Func<string> timestampProvider;
        private static readonly HashSet<string> AllowedEventNames = new HashSet<string>(StringComparer.Ordinal)
        {
            "game_started", "new_game_started", "continue_game_selected", "story_choice_selected",
            "first_audio_played", "audio_replayed", "question_answered", "assist_activated",
            "tutorial_battle_completed", "prototype_completed", "save_written", "save_loaded", "save_failed",
            "answer_recorded"
        };

        public LocalEventLogger(string path = null, string currentSessionId = null, Func<string> currentTimestampProvider = null)
        {
            eventLogPath = string.IsNullOrWhiteSpace(path)
                ? Path.Combine(Application.persistentDataPath, DefaultFileName)
                : path;
            sessionId = string.IsNullOrWhiteSpace(currentSessionId) ? Guid.NewGuid().ToString("N") : currentSessionId;
            timestampProvider = currentTimestampProvider ?? (() => DateTime.UtcNow.ToString("O"));
        }

        public string EventLogPath => eventLogPath;

        public void Log(string eventName, string sceneName, PrototypeEventPayload payload = null)
        {
            if (string.IsNullOrWhiteSpace(eventName))
            {
                throw new ArgumentException("Event name is required.", nameof(eventName));
            }

            if (string.IsNullOrWhiteSpace(sceneName))
            {
                throw new ArgumentException("Scene name is required.", nameof(sceneName));
            }

            if (!AllowedEventNames.Contains(eventName))
            {
                throw new ArgumentException("Event name is not in the privacy-safe prototype allowlist.", nameof(eventName));
            }

            payload = payload ?? new PrototypeEventPayload();
            payload.Validate();

            var directory = Path.GetDirectoryName(eventLogPath);
            if (!string.IsNullOrEmpty(directory))
            {
                Directory.CreateDirectory(directory);
            }

            var record = new LocalEventRecord
            {
                eventName = eventName,
                timestamp = timestampProvider(),
                sessionId = sessionId,
                sceneName = sceneName,
                payload = payload
            };
            File.AppendAllText(eventLogPath, JsonUtility.ToJson(record) + Environment.NewLine, new UTF8Encoding(false));
        }

        [Serializable]
        private sealed class LocalEventRecord
        {
            public string eventName;
            public string timestamp;
            public string sessionId;
            public string sceneName;
            public PrototypeEventPayload payload;
        }
    }

    [Serializable]
    public sealed class PrototypeEventPayload
    {
        public string questionId;
        public string targetKana;
        public string selectedAnswer;
        public string choiceId;
        public bool isCorrect;
        public int attemptCount;
        public string status;

        internal void Validate()
        {
            ValidateOptionalIdentifier(questionId, nameof(questionId));
            ValidateOptionalKana(targetKana, nameof(targetKana));
            ValidateOptionalKana(selectedAnswer, nameof(selectedAnswer));
            ValidateOptionalIdentifier(choiceId, nameof(choiceId));
            if (attemptCount < 0 || attemptCount > 100)
            {
                throw new ArgumentOutOfRangeException(nameof(attemptCount), "Attempt count must be between 0 and 100.");
            }

            ValidateOptionalIdentifier(status, nameof(status));
        }

        private static void ValidateOptionalIdentifier(string value, string fieldName)
        {
            if (string.IsNullOrWhiteSpace(value)) return;

            foreach (var character in value)
            {
                var isAsciiLetter = (character >= 'A' && character <= 'Z') || (character >= 'a' && character <= 'z');
                var isAsciiDigit = character >= '0' && character <= '9';
                if (!isAsciiLetter && !isAsciiDigit && character != '_' && character != '-' && character != '.')
                {
                    throw new ArgumentException("Event identifiers may only contain letters, digits, underscores, hyphens, and periods.", fieldName);
                }
            }
        }

        private static void ValidateOptionalKana(string value, string fieldName)
        {
            if (string.IsNullOrWhiteSpace(value)) return;

            foreach (var character in value)
            {
                var isHiragana = character >= '\u3041' && character <= '\u3096';
                var isKatakana = character >= '\u30A1' && character <= '\u30FA';
                if (!isHiragana && !isKatakana && character != '\u30FC')
                {
                    throw new ArgumentException("Kana fields may only contain hiragana or katakana.", fieldName);
                }
            }
        }
    }
}
