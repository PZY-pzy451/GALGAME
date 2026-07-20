using System;
using System.Collections;
using GojuonIsekai.Audio;
using GojuonIsekai.UI;
using UnityEngine;
using UnityEngine.UI;

namespace GojuonIsekai.Feedback
{
    /// <summary>Runs short readable feedback sequences and always restores the global input lock.</summary>
    public sealed class FeedbackController : MonoBehaviour
    {
        private BattleView view;
        private Image inputBlocker;
        private IAudioService audioService;
        private IHapticService hapticService;
        private Coroutine activeRoutine;

        public bool IsPlaying => activeRoutine != null;

        public void Initialize(BattleView battleView, Image blocker, IAudioService audio, IHapticService haptics)
        {
            view = battleView;
            inputBlocker = blocker;
            audioService = audio;
            hapticService = haptics;
        }

        public bool PlayCorrect(string targetKana, bool finishing, Action onComplete)
        {
            if (IsPlaying || view == null)
            {
                return false;
            }

            activeRoutine = StartCoroutine(CorrectRoutine(targetKana, finishing, onComplete));
            return true;
        }

        public bool PlayWrong(string selectedAnswer, int attemptIndex, Action onComplete)
        {
            if (IsPlaying || view == null)
            {
                return false;
            }

            activeRoutine = StartCoroutine(WrongRoutine(selectedAnswer, attemptIndex, onComplete));
            return true;
        }

        public void CancelFeedback()
        {
            if (activeRoutine != null)
            {
                StopCoroutine(activeRoutine);
                activeRoutine = null;
            }

            RestorePresentation();
        }

        private IEnumerator CorrectRoutine(string targetKana, bool finishing, Action onComplete)
        {
            SetLocked(true);
            var kanaTransform = view.TargetKanaTransform;
            var enemyTransform = view.EnemyTransform;
            var barrierTransform = view.BarrierTransform;
            var startKanaScale = kanaTransform.localScale;
            var startEnemyScale = enemyTransform.localScale;
            view.ShowCorrectFeedback(finishing
                ? "丸丸：“我听见了！刚才真的有声音！”"
                : "狐音：“很好。声音已经回应你了。”");
            audioService?.PlaySfx("sfx_correct");
            hapticService?.PlayLightSuccess();

            var elapsed = 0f;
            const float duration = 1.05f;
            while (elapsed < duration)
            {
                elapsed += Time.unscaledDeltaTime;
                var normalized = Mathf.Clamp01(elapsed / duration);
                var eased = PrototypeTheme.EaseOutCubic(normalized);
                var anticipation = normalized < 0.16f ? Mathf.Lerp(1f, 1.14f, normalized / 0.16f) : Mathf.Lerp(1.14f, 1f, eased);
                kanaTransform.localScale = startKanaScale * anticipation;
                var impact = Mathf.Sin(Mathf.Clamp01((normalized - 0.28f) * 3.2f) * Mathf.PI);
                enemyTransform.localScale = Vector3.Scale(startEnemyScale, new Vector3(1f + impact * 0.18f, 1f - impact * 0.2f, 1f));
                barrierTransform.localScale = Vector3.one * Mathf.Lerp(1f, finishing ? 0.18f : 0.68f, eased);
                view.SetCorrectEffect(eased, targetKana);
                yield return null;
            }

            audioService?.PlaySfx("sfx_enemy_hit");
            RestorePresentation();
            activeRoutine = null;
            onComplete?.Invoke();
        }

        private IEnumerator WrongRoutine(string selectedAnswer, int attemptIndex, Action onComplete)
        {
            SetLocked(true);
            var isCircle = string.Equals(selectedAnswer, "お", StringComparison.Ordinal);
            audioService?.PlaySfx(isCircle ? "sfx_wrong_circle" : "sfx_wrong_board");
            hapticService?.PlayShortError();
            view.ShowWrongFeedback(selectedAnswer, attemptIndex);

            var elapsed = 0f;
            const float duration = 0.95f;
            while (elapsed < duration)
            {
                elapsed += Time.unscaledDeltaTime;
                var normalized = Mathf.Clamp01(elapsed / duration);
                view.SetWrongEffect(isCircle, PrototypeTheme.EaseOutCubic(normalized));
                yield return null;
            }

            RestorePresentation(false);
            activeRoutine = null;
            onComplete?.Invoke();
        }

        private void RestorePresentation(bool clearMessage = true)
        {
            SetLocked(false);
            if (view != null)
            {
                view.ResetFeedbackVisuals(clearMessage);
            }
        }

        private void SetLocked(bool locked)
        {
            if (inputBlocker != null)
            {
                inputBlocker.gameObject.SetActive(locked);
                inputBlocker.transform.SetAsLastSibling();
            }
        }

        private void OnDisable()
        {
            CancelFeedback();
        }

        private void OnDestroy()
        {
            CancelFeedback();
        }
    }
}
