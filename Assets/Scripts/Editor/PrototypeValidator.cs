using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using GojuonIsekai.Audio;
using GojuonIsekai.Battle;
using GojuonIsekai.Core;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Save;
using GojuonIsekai.UI;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace GojuonIsekai.Editor
{
    public sealed class PrototypeValidationReport
    {
        public List<string> Errors { get; } = new List<string>();
        public List<string> Warnings { get; } = new List<string>();
        public List<string> PassedChecks { get; } = new List<string>();
        public bool HasErrors => Errors.Count > 0;

        public string Format()
        {
            return "Errors\n" + FormatSection(Errors) + "\nWarnings\n" + FormatSection(Warnings)
                + "\nPassed Checks\n" + FormatSection(PassedChecks);
        }

        private static string FormatSection(IReadOnlyList<string> values)
        {
            return values.Count == 0 ? "- None" : string.Join("\n", values.Select(value => "- " + value));
        }
    }

    public sealed class PrototypeValidationContext
    {
        public bool BootstrapSceneExists;
        public bool BootstrapFirstEnabledScene;
        public bool BootstrapSceneStructureValid;
        public bool RequiredScriptTypesPresent;
        public List<QuestionData> Questions = new List<QuestionData>();
        public HashSet<string> MappedAudioKeys = new HashSet<string>(StringComparer.Ordinal);
        public HashSet<string> SupportedAudioKeys = new HashSet<string>(StringComparer.Ordinal);
        public bool HasEmergencyAudioPlaceholder;
        public bool HasCjkFontStrategy;
        public int SaveVersion;
        public bool HasProgrammaticPlaceholderCatalog;
        public HashSet<string> ValidCharacterIds = new HashSet<string>(StringComparer.Ordinal);
        public HashSet<string> ValidBackgroundIds = new HashSet<string>(StringComparer.Ordinal);
        public StoryNode[] StoryNodes = Array.Empty<StoryNode>();
        public Dictionary<string, bool> FeatureFlags = new Dictionary<string, bool>(StringComparer.Ordinal);
        public string CompanyFooter;
    }

    public static class PrototypeValidator
    {
        private const string ValidationLogPath = "BuildReports/PrototypeValidation.log";
        public const string RequiredCompanyFooter = "沧州旅者教育科技有限公司";

        [MenuItem("Tools/Gojuon Isekai/Validate Prototype Data", priority = 20)]
        public static void ValidateFromMenu()
        {
            var report = ValidateProject();
            WriteReport(report);
            if (report.HasErrors)
            {
                Debug.LogError("Prototype validation failed.\n" + report.Format());
            }
            else
            {
                Debug.Log("Prototype validation passed.\n" + report.Format());
            }
        }

        public static void ValidateFromCommandLine()
        {
            var report = ValidateProject();
            WriteReport(report);
            if (report.HasErrors)
            {
                throw new UnityEditor.Build.BuildFailedException("Prototype validation failed.\n" + report.Format());
            }

            Debug.Log("Prototype validation passed.\n" + report.Format());
        }

        public static PrototypeValidationReport ValidateProject()
        {
            try
            {
                return Validate(LoadProjectContext());
            }
            catch (Exception exception)
            {
                var report = new PrototypeValidationReport();
                report.Errors.Add("Validator could not inspect the project: " + exception.Message);
                return report;
            }
        }

        public static PrototypeValidationReport Validate(PrototypeValidationContext context)
        {
            if (context == null) throw new ArgumentNullException(nameof(context));
            var report = new PrototypeValidationReport();
            Check(context.BootstrapSceneExists, "Bootstrap scene exists.", "Bootstrap scene is missing.", report);
            Check(context.BootstrapFirstEnabledScene, "Bootstrap is the first enabled Build Settings scene.", "Bootstrap scene is not the first enabled Build Settings scene.", report);
            Check(context.BootstrapSceneStructureValid, "Bootstrap scene has a runtime-compatible camera/listener/marker structure.", "Bootstrap scene is empty, malformed, or not runtime-bootstrap-compatible.", report);
            Check(context.RequiredScriptTypesPresent, "Required runtime script types load.", "One or more required runtime script types cannot be loaded.", report);
            ValidateAudioConfiguration(context, report);
            ValidateQuestions(context, report);
            Check(context.HasCjkFontStrategy, "Runtime CJK font fallback strategy is available.", "Chinese/Japanese runtime font strategy is missing.", report);
            Check(context.SaveVersion == PrototypeSaveData.CurrentSaveVersion,
                "Save version matches " + PrototypeSaveData.CurrentSaveVersion + ".",
                "Save version is " + context.SaveVersion + "; expected " + PrototypeSaveData.CurrentSaveVersion + ".", report);
            Check(context.HasProgrammaticPlaceholderCatalog, "Programmatic placeholder catalog is present.", "Programmatic placeholder resources/catalog are missing.", report);
            ValidateStoryAssetIds(context, report);
            ValidateFeatureFlags(context, report);
            Check(string.Equals(context.CompanyFooter, RequiredCompanyFooter, StringComparison.Ordinal),
                "Company footer text exactly matches the required company.", "Company footer text is missing or does not exactly match '" + RequiredCompanyFooter + "'.", report);
            return report;
        }

        private static void ValidateAudioConfiguration(PrototypeValidationContext context, PrototypeValidationReport report)
        {
            foreach (var key in context.MappedAudioKeys ?? new HashSet<string>())
            {
                if (!context.SupportedAudioKeys.Contains(key)) report.Errors.Add("Audio key '" + key + "' is declared in config but unsupported by the runtime audio service.");
            }
        }

        private static void ValidateQuestions(PrototypeValidationContext context, PrototypeValidationReport report)
        {
            if (context.Questions == null || context.Questions.Count == 0)
            {
                report.Errors.Add("No prototype questions were loaded.");
                return;
            }

            var ids = new HashSet<string>(StringComparer.Ordinal);
            var questionValidator = new QuestionValidator();
            foreach (var question in context.Questions)
            {
                if (question != null && !string.IsNullOrWhiteSpace(question.Id) && !ids.Add(question.Id))
                {
                    report.Errors.Add("Duplicate question ID '" + question.Id + "'.");
                }

                foreach (var error in questionValidator.Validate(question).Errors)
                {
                    report.Errors.Add("Question '" + (question == null ? "<null>" : question.Id) + "': " + error);
                }

                if (question == null || string.IsNullOrWhiteSpace(question.AudioKey)) continue;
                if (!context.MappedAudioKeys.Contains(question.AudioKey))
                {
                    var message = "Audio key '" + question.AudioKey + "' has no configured mapping.";
                    if (context.HasEmergencyAudioPlaceholder) report.Warnings.Add(message + " Emergency placeholder audio is available.");
                    else report.Errors.Add(message + " Emergency placeholder audio is unavailable.");
                }
                else if (!context.SupportedAudioKeys.Contains(question.AudioKey))
                {
                    report.Errors.Add("Audio key '" + question.AudioKey + "' is declared but unsupported by the runtime audio service.");
                }
            }

            if (!report.Errors.Any(value => value.Contains("Question '") || value.Contains("question ID")))
            {
                report.PassedChecks.Add("Question IDs, correct options and option uniqueness are valid.");
            }

            if (!report.Errors.Any(value => value.Contains("Audio key")) && !report.Warnings.Any(value => value.Contains("Audio key")))
            {
                report.PassedChecks.Add("Question audio keys have mappings.");
            }
        }

        private static void ValidateStoryAssetIds(PrototypeValidationContext context, PrototypeValidationReport report)
        {
            var invalid = new List<string>();
            var nodes = context.StoryNodes ?? Array.Empty<StoryNode>();
            if (nodes.Length == 0) invalid.Add("No story nodes were loaded for character/background ID validation.");
            foreach (var node in nodes)
            {
                if (!string.IsNullOrWhiteSpace(node.characterId) && !context.ValidCharacterIds.Contains(node.characterId))
                {
                    invalid.Add("Story node '" + node.id + "' uses unknown character ID '" + node.characterId + "'.");
                }

                if (!string.IsNullOrWhiteSpace(node.backgroundId) && !context.ValidBackgroundIds.Contains(node.backgroundId))
                {
                    invalid.Add("Story node '" + node.id + "' uses unknown background ID '" + node.backgroundId + "'.");
                }
            }

            if (invalid.Count == 0) report.PassedChecks.Add("Character and background IDs are valid.");
            else report.Errors.AddRange(invalid);
        }

        private static void ValidateFeatureFlags(PrototypeValidationContext context, PrototypeValidationReport report)
        {
            var enabled = (context.FeatureFlags ?? new Dictionary<string, bool>()).Where(pair => pair.Value).Select(pair => pair.Key).ToArray();
            if (enabled.Length == 0)
            {
                report.PassedChecks.Add("All deferred prototype feature flags are disabled.");
                return;
            }

            foreach (var flag in enabled) report.Warnings.Add("Deferred feature flag '" + flag + "' is enabled.");
        }

        private static PrototypeValidationContext LoadProjectContext()
        {
            var config = ReadJson<PrototypeConfigFile>(PrototypeInitializer.ConfigAssetPath) ?? new PrototypeConfigFile();
            var catalog = ReadJson<PrototypeAssetCatalogFile>(PrototypeInitializer.CatalogAssetPath) ?? new PrototypeAssetCatalogFile();
            var questionFile = ReadJson<PrototypeQuestionFile>(PrototypeInitializer.QuestionsAssetPath) ?? new PrototypeQuestionFile();
            var story = ReadJson<StoryData>(PrototypeInitializer.StoryAssetPath) ?? new StoryData();
            var enabledScenes = EditorBuildSettings.scenes.Where(scene => scene.enabled).ToArray();
            var supportedAudioKeys = ResolveSupportedAudioKeys();
            var context = new PrototypeValidationContext
            {
                BootstrapSceneExists = AssetDatabase.LoadAssetAtPath<SceneAsset>(PrototypeInitializer.BootstrapScenePath) != null,
                BootstrapFirstEnabledScene = enabledScenes.Length > 0 && enabledScenes[0].path == PrototypeInitializer.BootstrapScenePath,
                BootstrapSceneStructureValid = HasRuntimeCompatibleBootstrapScene(PrototypeInitializer.BootstrapScenePath),
                RequiredScriptTypesPresent = RequiredTypes().All(type => type != null),
                Questions = questionFile.questions == null ? new List<QuestionData>() : questionFile.questions.ToList(),
                MappedAudioKeys = new HashSet<string>(config.audioKeys ?? Array.Empty<string>(), StringComparer.Ordinal),
                SupportedAudioKeys = supportedAudioKeys,
                HasEmergencyAudioPlaceholder = supportedAudioKeys.Contains("vocab_emergency"),
                HasCjkFontStrategy = ResolveCjkFontCapability(),
                SaveVersion = config.saveVersion,
                HasProgrammaticPlaceholderCatalog = HasRequiredPlaceholderCatalog(catalog),
                ValidCharacterIds = new HashSet<string>(catalog.characters ?? Array.Empty<string>(), StringComparer.Ordinal),
                ValidBackgroundIds = new HashSet<string>(catalog.backgrounds ?? Array.Empty<string>(), StringComparer.Ordinal),
                StoryNodes = story.nodes ?? Array.Empty<StoryNode>(),
                FeatureFlags = ReadFeatureFlags(),
                CompanyFooter = config.companyFooter
            };
            return context;
        }

        public static bool HasRuntimeCompatibleBootstrapScene(string assetPath)
        {
            if (AssetDatabase.LoadAssetAtPath<SceneAsset>(assetPath) == null) return false;
            var scene = SceneManager.GetSceneByPath(assetPath);
            var shouldClose = false;
            var shouldRestoreEmpty = false;
            if (!scene.IsValid())
            {
                var active = SceneManager.GetActiveScene();
                if (string.IsNullOrEmpty(active.path))
                {
                    if (active.GetRootGameObjects().Length != 0) return false;
                    scene = EditorSceneManager.OpenScene(assetPath, OpenSceneMode.Single);
                    shouldRestoreEmpty = true;
                }
                else
                {
                    scene = EditorSceneManager.OpenScene(assetPath, OpenSceneMode.Additive);
                    shouldClose = true;
                }
            }

            try
            {
                var roots = scene.GetRootGameObjects();
                var hasMarker = roots.Any(root => root.name == PrototypeInitializer.MarkerObjectName);
                var cameras = roots.SelectMany(root => root.GetComponentsInChildren<Camera>(true)).ToArray();
                var hasCameraAndListener = cameras.Any(camera => camera.GetComponent<AudioListener>() != null);
                return hasMarker && hasCameraAndListener;
            }
            finally
            {
                if (shouldClose) EditorSceneManager.CloseScene(scene, true);
                if (shouldRestoreEmpty) EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            }
        }

        public static bool ResolveCjkFontCapability()
        {
            try
            {
                return PrototypeTheme.HasRequiredGlyphs(PrototypeTheme.Font);
            }
            catch (Exception exception)
            {
                Debug.LogError("CJK font capability check failed: " + exception.Message);
                return false;
            }
        }

        private static HashSet<string> ResolveSupportedAudioKeys()
        {
            var supported = new HashSet<string>(StringComparer.Ordinal);
            using (var service = new ProceduralAudioService())
            {
                foreach (var key in ProceduralAudioService.RequiredAudioKeys)
                {
                    if (service.GetClip(key) != null) supported.Add(key);
                }
            }

            return supported;
        }

        private static bool HasRequiredPlaceholderCatalog(PrototypeAssetCatalogFile catalog)
        {
            var characters = new HashSet<string>(catalog.characters ?? Array.Empty<string>(), StringComparer.Ordinal);
            var backgrounds = new HashSet<string>(catalog.backgrounds ?? Array.Empty<string>(), StringComparer.Ordinal);
            var enemies = new HashSet<string>(catalog.enemies ?? Array.Empty<string>(), StringComparer.Ordinal);
            var effects = new HashSet<string>(catalog.effects ?? Array.Empty<string>(), StringComparer.Ordinal);
            return catalog.programmatic && string.Equals(catalog.marker, "PLACEHOLDER", StringComparison.Ordinal)
                && new[] { "mio", "marumaru", "kitsune" }.All(characters.Contains)
                && new[] { "classroom", "school_hall", "library", "silent_forest" }.All(backgrounds.Contains)
                && enemies.Contains("silence_bug")
                && new[] { "correct_light", "wrong_circle", "wrong_board", "sound_barrier" }.All(effects.Contains);
        }

        private static Type[] RequiredTypes()
        {
            return new[] { typeof(RuntimeBootstrap), typeof(PrototypeAppController), typeof(StoryService), typeof(QuestionValidator), typeof(ProceduralAudioService), typeof(JsonFileSaveService) };
        }

        private static Dictionary<string, bool> ReadFeatureFlags()
        {
            return typeof(PrototypeFeatures).GetFields(BindingFlags.Public | BindingFlags.Static)
                .Where(field => field.FieldType == typeof(bool))
                .ToDictionary(field => field.Name, field => (bool)field.GetValue(null), StringComparer.Ordinal);
        }

        private static T ReadJson<T>(string assetPath) where T : class
        {
            var fullPath = Path.GetFullPath(assetPath);
            return File.Exists(fullPath) ? JsonUtility.FromJson<T>(File.ReadAllText(fullPath)) : null;
        }

        private static void Check(bool passed, string passMessage, string errorMessage, PrototypeValidationReport report)
        {
            if (passed) report.PassedChecks.Add(passMessage);
            else report.Errors.Add(errorMessage);
        }

        internal static void WriteReport(PrototypeValidationReport report)
        {
            var path = Path.GetFullPath(ValidationLogPath);
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            File.WriteAllText(path, "Gojuon Isekai Prototype 0.2 validation\nUTC: " + DateTime.UtcNow.ToString("O") + "\n\n" + report.Format());
        }

        [Serializable]
        private sealed class PrototypeQuestionFile { public QuestionData[] questions; }
        [Serializable]
        private sealed class PrototypeConfigFile { public int saveVersion; public string companyFooter; public string[] audioKeys; }
        [Serializable]
        private sealed class PrototypeAssetCatalogFile { public bool programmatic; public string marker; public string[] backgrounds; public string[] characters; public string[] enemies; public string[] effects; }
    }
}
