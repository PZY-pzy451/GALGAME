using System;
using UnityEngine;

namespace GojuonIsekai.Core
{
    public readonly struct AudioPlaybackResolution
    {
        public AudioPlaybackResolution(string selectedAudioKey, bool showFailureMessage, bool usesEmergencyPlaceholder)
        {
            SelectedAudioKey = selectedAudioKey;
            ShowFailureMessage = showFailureMessage;
            UsesEmergencyPlaceholder = usesEmergencyPlaceholder;
        }

        public string SelectedAudioKey { get; }
        public bool ShowFailureMessage { get; }
        public bool UsesEmergencyPlaceholder { get; }
        public bool HasPlayableAudio => !string.IsNullOrWhiteSpace(SelectedAudioKey);
    }

    /// <summary>Deterministic missing-audio fallback and playback-duration rules.</summary>
    public static class AudioPlaybackPolicy
    {
        public const string FallbackVocabularyKey = "vocab_a_normal";
        public const string EmergencyVocabularyKey = "vocab_emergency";
        public const string FailureMessage = "音频暂时无法播放，请再次点击";

        public static AudioPlaybackResolution Resolve(string requestedAudioKey, Func<string, bool> isAvailable)
        {
            if (isAvailable == null) throw new ArgumentNullException(nameof(isAvailable));
            if (!string.IsNullOrWhiteSpace(requestedAudioKey) && isAvailable(requestedAudioKey))
            {
                return new AudioPlaybackResolution(requestedAudioKey, false, false);
            }

            if (isAvailable(FallbackVocabularyKey))
            {
                return new AudioPlaybackResolution(FallbackVocabularyKey, true, false);
            }

            if (isAvailable(EmergencyVocabularyKey))
            {
                return new AudioPlaybackResolution(EmergencyVocabularyKey, true, true);
            }

            return new AudioPlaybackResolution(null, true, false);
        }

        public static float EffectiveDuration(float clipLength, float pitch)
        {
            if (clipLength <= 0f) return 0f;
            var speed = Mathf.Abs(pitch);
            return speed < 0.01f ? clipLength : clipLength / speed;
        }
    }
}
