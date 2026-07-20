using UnityEngine;

namespace GojuonIsekai.UI
{
    /// <summary>Fits a RectTransform to the current landscape device safe area.</summary>
    [DisallowMultipleComponent]
    public sealed class SafeAreaFitter : MonoBehaviour
    {
        private Rect lastSafeArea;
        private Vector2Int lastScreenSize;

        private void OnEnable()
        {
            Apply();
        }

        private void Update()
        {
            if (lastSafeArea != Screen.safeArea || lastScreenSize.x != Screen.width || lastScreenSize.y != Screen.height)
            {
                Apply();
            }
        }

        public void Apply()
        {
            var rect = transform as RectTransform;
            if (rect == null || Screen.width <= 0 || Screen.height <= 0)
            {
                return;
            }

            ApplySafeArea(rect, Screen.safeArea, Screen.width, Screen.height);
            var safeArea = Screen.safeArea;
            lastSafeArea = safeArea;
            lastScreenSize = new Vector2Int(Screen.width, Screen.height);
        }

        private static void ApplySafeArea(RectTransform rect, Rect safeArea, int width, int height)
        {
            rect.anchorMin = new Vector2(safeArea.xMin / width, safeArea.yMin / height);
            rect.anchorMax = new Vector2(safeArea.xMax / width, safeArea.yMax / height);
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }

#if UNITY_INCLUDE_TESTS
        internal void TestApplySafeArea(Rect safeArea, Vector2Int screenSize)
        {
            ApplySafeArea((RectTransform)transform, safeArea, screenSize.x, screenSize.y);
        }
#endif
    }
}
