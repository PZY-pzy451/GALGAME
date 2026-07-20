using UnityEngine;

namespace GojuonIsekai.UI
{
    /// <summary>Shared runtime colours, spacing, and dynamic CJK font fallback.</summary>
    public static class PrototypeTheme
    {
        public static readonly Color Ink = new Color32(25, 40, 56, 255);
        public static readonly Color DeepInk = new Color32(12, 24, 38, 255);
        public static readonly Color Paper = new Color32(244, 239, 222, 255);
        public static readonly Color PaperTranslucent = new Color32(244, 239, 222, 235);
        public static readonly Color Vermilion = new Color32(172, 64, 57, 255);
        public static readonly Color SoftGold = new Color32(213, 176, 103, 255);
        public static readonly Color Forest = new Color32(38, 67, 66, 255);
        public static readonly Color Disabled = new Color32(112, 117, 121, 255);
        public const float MinimumControlSize = 64f;
        private const string RequiredGlyphs = "あ澪声中";

        private static Font runtimeFont;

        public static Font Font
        {
            get
            {
                if (runtimeFont == null)
                {
                    runtimeFont = CreateFont();
                }

                return runtimeFont;
            }
        }

        public static float EaseOutCubic(float value)
        {
            value = Mathf.Clamp01(value);
            return 1f - Mathf.Pow(1f - value, 3f);
        }

        public static bool HasRequiredGlyphs(Font font)
        {
            if (font == null) return false;
            font.RequestCharactersInTexture(RequiredGlyphs, 32, FontStyle.Normal);
            foreach (var glyph in RequiredGlyphs)
            {
                if (!font.HasCharacter(glyph)) return false;
            }

            return true;
        }

        private static Font CreateFont()
        {
            var preferredNames = new[]
            {
                "Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC",
                "PingFang SC", "Yu Gothic UI", "Arial Unicode MS", "Arial"
            };

            foreach (var fontName in preferredNames)
            {
                try
                {
                    var candidate = Font.CreateDynamicFontFromOSFont(fontName, 32);
                    if (candidate != null && HasRequiredGlyphs(candidate))
                    {
                        candidate.name = "Runtime CJK Fallback (" + fontName + ")";
                        return candidate;
                    }

                    if (candidate != null)
                    {
                        Debug.LogWarning("Runtime font candidate '" + fontName + "' lacks one or more required glyphs: " + RequiredGlyphs + ". Trying the next local system font.");
                        if (Application.isPlaying) Object.Destroy(candidate);
                        else Object.DestroyImmediate(candidate);
                    }
                }
                catch
                {
                    // Continue through the platform-specific fallback list.
                }
            }

            var builtin = Resources.GetBuiltinResource<Font>("Arial.ttf");
            if (!HasRequiredGlyphs(builtin))
            {
                Debug.LogError("No local runtime font contains all required prototype glyphs: " + RequiredGlyphs + ". Chinese or Japanese text may be incomplete.");
            }

            return builtin;
        }
    }
}
