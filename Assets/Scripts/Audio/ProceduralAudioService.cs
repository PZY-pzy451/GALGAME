using System;
using System.Collections.Generic;
using System.Threading;
using UnityEngine;

namespace GojuonIsekai.Audio
{
    /// <summary>Provides cached, clearly labelled prototype audio until reviewed recordings replace it.</summary>
    /// <remarks>
    /// Construct, use and dispose this service on the Unity main thread. Each instance owns one lease on the
    /// process-wide placeholder cache; the final disposed lease destroys the native AudioClip objects.
    /// </remarks>
    public sealed class ProceduralAudioService : IAudioService, IDisposable
    {
        public static readonly string[] RequiredAudioKeys =
        {
            "vocab_a_normal", "vocab_a_slow", "vocab_emergency", "sfx_correct", "sfx_wrong_circle", "sfx_wrong_board",
            "sfx_enemy_hit", "sfx_sound_restored", "bgm_classroom", "bgm_library", "ambience_silent_forest"
        };

        private const int SampleRate = 44100;
        private static readonly object CacheGate = new object();
        private static readonly Dictionary<string, string> ReplacementMetadata = CreateReplacementMetadata();
        private static Dictionary<string, AudioClip> sharedClips;
        private static int cacheOwnerCount;
        private static int cacheThreadId;

        private readonly AudioSource vocabularySource;
        private readonly AudioSource sfxSource;
        private readonly AudioSource bgmSource;
        private bool disposed;

        public ProceduralAudioService(AudioSource vocabularySource = null, AudioSource sfxSource = null, AudioSource bgmSource = null)
        {
            this.vocabularySource = vocabularySource;
            this.sfxSource = sfxSource;
            this.bgmSource = bgmSource;
            AcquireSharedCache();
        }

        public AudioClip GetClip(string audioKey)
        {
            if (disposed || string.IsNullOrWhiteSpace(audioKey))
            {
                return null;
            }

            lock (CacheGate)
            {
                EnsureCacheThread();
                AudioClip clip;
                return sharedClips != null && sharedClips.TryGetValue(audioKey, out clip) ? clip : null;
            }
        }

        /// <summary>Gets the explicit replacement note for a non-final placeholder sound.</summary>
        public string GetReplacementMetadata(string audioKey)
        {
            string metadata;
            return !string.IsNullOrWhiteSpace(audioKey) && ReplacementMetadata.TryGetValue(audioKey, out metadata) ? metadata : null;
        }

        public void PlayVocabulary(string audioKey, float speed = 1f)
        {
            TryPlayVocabulary(audioKey, speed);
        }

        /// <summary>Attempts an audible vocabulary playback and reports whether an AudioSource accepted the clip.</summary>
        public bool TryPlayVocabulary(string audioKey, float speed = 1f)
        {
            var clip = GetClip(audioKey);
            if (clip == null)
            {
                LogMissingKey(audioKey);
                return false;
            }

            if (vocabularySource == null)
            {
                Debug.LogError("Vocabulary audio source is unavailable; audioKey='" + audioKey + "'.");
                return false;
            }

            try
            {
                Play(vocabularySource, clip, Mathf.Clamp(speed, 0.85f, 1.1f), false);
                return vocabularySource.clip == clip;
            }
            catch (Exception exception)
            {
                Debug.LogError("Vocabulary playback failed; audioKey='" + audioKey + "'. " + exception.Message);
                return false;
            }
        }

        public void PlaySfx(string audioKey)
        {
            var clip = GetClip(audioKey);
            if (clip == null)
            {
                LogMissingKey(audioKey);
                return;
            }

            Play(sfxSource, clip, 1f, false);
        }

        public void PlayBgm(string audioKey, bool loop = true)
        {
            var clip = GetClip(audioKey);
            if (clip == null)
            {
                LogMissingKey(audioKey);
                return;
            }

            Play(bgmSource, clip, 1f, loop);
        }

        public void StopVocabulary()
        {
            if (vocabularySource != null)
            {
                vocabularySource.Stop();
            }
        }

        public void StopBgm(float fadeSeconds = 0f)
        {
            if (bgmSource != null)
            {
                bgmSource.Stop();
            }
        }

        public void Dispose()
        {
            if (disposed)
            {
                return;
            }

            lock (CacheGate)
            {
                EnsureCacheThread();
                disposed = true;
                cacheOwnerCount--;
                if (cacheOwnerCount > 0)
                {
                    return;
                }

                foreach (var clip in sharedClips.Values)
                {
                    if (Application.isPlaying)
                    {
                        UnityEngine.Object.Destroy(clip);
                    }
                    else
                    {
                        UnityEngine.Object.DestroyImmediate(clip);
                    }
                }

                sharedClips.Clear();
                sharedClips = null;
                cacheOwnerCount = 0;
                cacheThreadId = 0;
            }
        }

        private static void AcquireSharedCache()
        {
            lock (CacheGate)
            {
                if (sharedClips != null)
                {
                    EnsureCacheThread();
                    cacheOwnerCount++;
                    return;
                }

                cacheThreadId = Thread.CurrentThread.ManagedThreadId;
                sharedClips = CreatePlaceholderClips();
                cacheOwnerCount = 1;
            }
        }

        private static Dictionary<string, AudioClip> CreatePlaceholderClips()
        {
            return new Dictionary<string, AudioClip>(StringComparer.Ordinal)
            {
                { "vocab_a_normal", CreateTone("vocab_a_normal", 0.55f, 440f, 0.22f) },
                { "vocab_a_slow", CreateTone("vocab_a_slow", 0.9f, 440f, 0.18f) },
                { "vocab_emergency", CreateTone("vocab_emergency", 0.65f, 392f, 0.22f) },
                { "sfx_correct", CreateTone("sfx_correct", 0.22f, 660f, 0.16f) },
                { "sfx_wrong_circle", CreateTone("sfx_wrong_circle", 0.24f, 230f, 0.14f) },
                { "sfx_wrong_board", CreateTone("sfx_wrong_board", 0.2f, 180f, 0.14f) },
                { "sfx_enemy_hit", CreateTone("sfx_enemy_hit", 0.16f, 320f, 0.18f) },
                { "sfx_sound_restored", CreateTone("sfx_sound_restored", 0.6f, 520f, 0.18f) },
                { "bgm_classroom", CreateTone("bgm_classroom", 1.4f, 262f, 0.06f) },
                { "bgm_library", CreateTone("bgm_library", 1.4f, 330f, 0.05f) },
                { "ambience_silent_forest", CreateTone("ambience_silent_forest", 1.4f, 95f, 0.025f) }
            };
        }

        private static Dictionary<string, string> CreateReplacementMetadata()
        {
            return new Dictionary<string, string>(StringComparer.Ordinal)
            {
                { "vocab_a_normal", "Replace PLACEHOLDER with a Japanese-native-speaker reviewed recording of あ." },
                { "vocab_a_slow", "Replace PLACEHOLDER with a separately recorded, intelligible slow Japanese あ." },
                { "vocab_emergency", "Replace only with an equally reliable audible fault-protection vocabulary fallback." },
                { "sfx_correct", "Replace PLACEHOLDER with approved correct-answer SFX." },
                { "sfx_wrong_circle", "Replace PLACEHOLDER with approved wrong-circle SFX." },
                { "sfx_wrong_board", "Replace PLACEHOLDER with approved wrong-board SFX." },
                { "sfx_enemy_hit", "Replace PLACEHOLDER with approved enemy-hit SFX." },
                { "sfx_sound_restored", "Replace PLACEHOLDER with approved sound-restored SFX." },
                { "bgm_classroom", "Replace PLACEHOLDER with licensed classroom BGM." },
                { "bgm_library", "Replace PLACEHOLDER with licensed library BGM." },
                { "ambience_silent_forest", "Replace PLACEHOLDER with licensed silent-forest ambience." }
            };
        }

        private static void EnsureCacheThread()
        {
            if (cacheThreadId != 0 && Thread.CurrentThread.ManagedThreadId != cacheThreadId)
            {
                throw new InvalidOperationException("ProceduralAudioService must be constructed, used and disposed on the owning Unity main thread.");
            }
        }

        private static AudioClip CreateTone(string key, float seconds, float frequency, float amplitude)
        {
            var sampleCount = Mathf.CeilToInt(seconds * SampleRate);
            var samples = new float[sampleCount];
            for (var sampleIndex = 0; sampleIndex < sampleCount; sampleIndex++)
            {
                var normalizedTime = sampleIndex / (float)sampleCount;
                var envelope = Mathf.Clamp01(normalizedTime / 0.05f) * Mathf.Clamp01((1f - normalizedTime) / 0.08f);
                samples[sampleIndex] = Mathf.Sin(2f * Mathf.PI * frequency * sampleIndex / SampleRate) * amplitude * envelope;
            }

            var clip = AudioClip.Create("PLACEHOLDER_" + key, sampleCount, 1, SampleRate, false);
            clip.SetData(samples, 0);
            return clip;
        }

        private static void Play(AudioSource source, AudioClip clip, float pitch, bool loop)
        {
            if (source == null)
            {
                return;
            }

            source.clip = clip;
            source.pitch = pitch;
            source.loop = loop;
            source.Play();
        }

        private static void LogMissingKey(string audioKey)
        {
            Debug.LogWarning("Audio temporarily cannot play; audioKey='" + (audioKey ?? string.Empty) + "'. The game can continue and the player may retry.");
        }
    }
}
