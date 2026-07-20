using System;

namespace GojuonIsekai.Settings
{
    [Serializable]
    public sealed class PrototypeSettings
    {
        public const float DefaultMasterVolume = 1f;
        public const float DefaultTextSpeed = 1f;

        public float masterVolume = DefaultMasterVolume;
        public float musicVolume = 0.7f;
        public float sfxVolume = 0.85f;
        public float voiceVolume = 1f;
        public float textSpeed = DefaultTextSpeed;
        public bool hapticEnabled = true;
        public bool autoPlayFirstVocabulary = true;
    }
}
