namespace GojuonIsekai.Audio
{
    public interface IAudioService
    {
        void PlayVocabulary(string audioKey, float speed = 1f);
        void PlaySfx(string audioKey);
        void PlayBgm(string audioKey, bool loop = true);
        void StopVocabulary();
        void StopBgm(float fadeSeconds = 0f);
    }
}
