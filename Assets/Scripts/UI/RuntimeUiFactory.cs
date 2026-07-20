using System;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace GojuonIsekai.UI
{
    /// <summary>Builds the complete prototype UI without scene-authored object dependencies.</summary>
    public static class RuntimeUiFactory
    {
        public static RectTransform CreateCanvas(Transform parent, out RectTransform safeRoot, out Image inputBlocker)
        {
            EnsureEventSystem();
            var canvasObject = new GameObject("PrototypeCanvas", typeof(RectTransform), typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
            canvasObject.transform.SetParent(parent, false);
            var canvas = canvasObject.GetComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 100;
            var scaler = canvasObject.GetComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920f, 1080f);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
            scaler.matchWidthOrHeight = 0.5f;

            safeRoot = CreateRect(canvasObject.transform, "SafeArea", Vector2.zero, Vector2.one);
            safeRoot.gameObject.AddComponent<SafeAreaFitter>();
            inputBlocker = CreatePanel(canvasObject.transform, "InputBlocker", new Color(0f, 0f, 0f, 0.001f), Vector2.zero, Vector2.one);
            inputBlocker.raycastTarget = true;
            inputBlocker.gameObject.SetActive(false);
            return canvasObject.GetComponent<RectTransform>();
        }

        public static T CreateView<T>(RectTransform parent, string name) where T : MonoBehaviour
        {
            var root = CreateRect(parent, name, Vector2.zero, Vector2.one);
            return root.gameObject.AddComponent<T>();
        }

        public static RectTransform CreateRect(Transform parent, string name, Vector2 anchorMin, Vector2 anchorMax)
        {
            var gameObject = new GameObject(name, typeof(RectTransform));
            gameObject.transform.SetParent(parent, false);
            var rect = gameObject.GetComponent<RectTransform>();
            rect.anchorMin = anchorMin;
            rect.anchorMax = anchorMax;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
            return rect;
        }

        public static Image CreatePanel(Transform parent, string name, Color color, Vector2 anchorMin, Vector2 anchorMax)
        {
            var rect = CreateRect(parent, name, anchorMin, anchorMax);
            var image = rect.gameObject.AddComponent<Image>();
            image.color = color;
            return image;
        }

        public static Text CreateText(Transform parent, string name, string value, int fontSize, Color color, TextAnchor alignment = TextAnchor.MiddleCenter)
        {
            var rect = CreateRect(parent, name, Vector2.zero, Vector2.one);
            var text = rect.gameObject.AddComponent<Text>();
            text.font = PrototypeTheme.Font;
            text.fontSize = fontSize;
            text.color = color;
            text.alignment = alignment;
            text.text = value;
            text.supportRichText = true;
            text.horizontalOverflow = HorizontalWrapMode.Wrap;
            text.verticalOverflow = VerticalWrapMode.Truncate;
            text.raycastTarget = false;
            return text;
        }

        public static Button CreateButton(Transform parent, string name, string label, Action onClick, Color? color = null)
        {
            var buttonObject = new GameObject(name, typeof(RectTransform), typeof(Image), typeof(Button), typeof(LayoutElement));
            buttonObject.transform.SetParent(parent, false);
            var rect = buttonObject.GetComponent<RectTransform>();
            rect.sizeDelta = new Vector2(360f, PrototypeTheme.MinimumControlSize);
            var layout = buttonObject.GetComponent<LayoutElement>();
            layout.minWidth = 160f;
            layout.minHeight = PrototypeTheme.MinimumControlSize;
            layout.preferredHeight = PrototypeTheme.MinimumControlSize;
            var image = buttonObject.GetComponent<Image>();
            image.color = color ?? PrototypeTheme.Vermilion;
            var button = buttonObject.GetComponent<Button>();
            if (onClick != null)
            {
                button.onClick.AddListener(() => onClick());
            }

            var text = CreateText(buttonObject.transform, "Label", label, 30, PrototypeTheme.Paper);
            text.resizeTextForBestFit = true;
            text.resizeTextMinSize = 20;
            text.resizeTextMaxSize = 30;
            return button;
        }

        public static RectTransform CreateVerticalGroup(Transform parent, string name, float spacing, TextAnchor alignment = TextAnchor.UpperCenter)
        {
            var rect = CreateRect(parent, name, Vector2.zero, Vector2.one);
            var group = rect.gameObject.AddComponent<VerticalLayoutGroup>();
            group.spacing = spacing;
            group.childAlignment = alignment;
            group.childControlWidth = true;
            group.childControlHeight = true;
            group.childForceExpandWidth = true;
            group.childForceExpandHeight = false;
            return rect;
        }

        public static void SetOffsets(RectTransform rect, float left, float bottom, float right, float top)
        {
            rect.offsetMin = new Vector2(left, bottom);
            rect.offsetMax = new Vector2(-right, -top);
        }

        private static void EnsureEventSystem()
        {
            if (UnityEngine.Object.FindObjectOfType<EventSystem>() != null)
            {
                return;
            }

            var eventSystem = new GameObject("RuntimeEventSystem", typeof(EventSystem), typeof(StandaloneInputModule));
            UnityEngine.Object.DontDestroyOnLoad(eventSystem);
        }
    }
}
