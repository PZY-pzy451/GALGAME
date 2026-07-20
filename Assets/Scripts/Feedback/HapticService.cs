using System.Collections;
using UnityEngine;

namespace GojuonIsekai.Feedback
{
    public interface IHapticService
    {
        void PlayLightSuccess();
        void PlayShortError();
    }

    /// <summary>Permission-free haptic fallback that silently skips unsupported platforms and the Editor.</summary>
    public sealed class HapticService : IHapticService
    {
        private readonly MonoBehaviour coroutineHost;
        private readonly System.Func<bool> enabledProvider;

        public HapticService(MonoBehaviour coroutineHost, System.Func<bool> enabledProvider)
        {
            this.coroutineHost = coroutineHost;
            this.enabledProvider = enabledProvider;
        }

        public void PlayLightSuccess()
        {
            VibrateOnce();
        }

        public void PlayShortError()
        {
            if (!CanVibrate() || coroutineHost == null)
            {
                return;
            }

            coroutineHost.StartCoroutine(DoublePulse());
        }

        private IEnumerator DoublePulse()
        {
#if UNITY_ANDROID || UNITY_IOS
            Handheld.Vibrate();
            yield return new WaitForSecondsRealtime(0.08f);
            if (CanVibrate())
            {
                Handheld.Vibrate();
            }
#else
            yield break;
#endif
        }

        private void VibrateOnce()
        {
#if UNITY_ANDROID || UNITY_IOS
            if (CanVibrate())
            {
                Handheld.Vibrate();
            }
#endif
        }

        private bool CanVibrate()
        {
#if UNITY_EDITOR
            return false;
#elif UNITY_ANDROID || UNITY_IOS
            return enabledProvider == null || enabledProvider();
#else
            return false;
#endif
        }
    }
}
