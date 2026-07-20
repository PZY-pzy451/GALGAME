using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace GojuonIsekai.Editor
{
    public sealed class PrototypeInitializationReport
    {
        public List<string> Created { get; } = new List<string>();
        public List<string> Repaired { get; } = new List<string>();
        public List<string> Skipped { get; } = new List<string>();
        public override string ToString() => "Created\n" + Lines(Created) + "\nRepaired\n" + Lines(Repaired) + "\nSkipped\n" + Lines(Skipped);
        private static string Lines(IReadOnlyList<string> values) => values.Count == 0 ? "- None" : string.Join("\n", values.Select(value => "- " + value));
    }

    public static class PrototypeInitializer
    {
        public const string BootstrapScenePath = "Assets/Scenes/Bootstrap.unity";
        public const string QuestionsAssetPath = "Assets/Resources/Data/PrototypeQuestions.json";
        public const string StoryAssetPath = "Assets/Resources/Data/PrototypeStory.json";
        public const string ConfigAssetPath = "Assets/Resources/Data/PrototypeConfig.json";
        public const string CatalogAssetPath = "Assets/Resources/Data/PrototypeAssetCatalog.json";
        public const string CameraObjectName = "Main Camera";
        public const string MarkerObjectName = "[GojuonIsekai] Runtime Bootstrap Scene";
        public const string CompanyName = "沧州旅者教育科技有限公司";
        public const string ProductName = "五十音异世界：失落的声音";
        public const string PrototypeVersion = "0.2";
        public const string AndroidApplicationId = "com.cangzhoutraveler.gojuonisekai";

        private static readonly string[] RequiredDirectories =
        {
            "Assets/Scenes", "Assets/Resources", "Assets/Resources/Data", "Assets/Art", "Assets/Art/Backgrounds",
            "Assets/Art/Characters", "Assets/Art/Enemies", "Assets/Art/Effects", "Assets/Audio", "Assets/Prefabs", "BuildReports"
        };

        [MenuItem("Tools/Gojuon Isekai/Initialize or Repair Prototype", priority = 10)]
        public static void InitializeOrRepair()
        {
            var report = new PrototypeInitializationReport();
            foreach (var directory in RequiredDirectories) EnsureDirectory(directory, report);
            EnsureTextAsset(ConfigAssetPath, DefaultConfigJson(), report);
            EnsureTextAsset(CatalogAssetPath, DefaultCatalogJson(), report);
            EnsureTextAsset(QuestionsAssetPath, DefaultQuestionsJson(), report);
            AssetDatabase.Refresh();
            EnsureBootstrapScene(report);
            ConfigurePlayerSettings(report);
            ConfigureBuildSettings(report);
            AssetDatabase.SaveAssets();
            Debug.Log("Gojuon Isekai prototype initialization complete.\n" + report);
        }

        public static void EnsureRuntimeCompatibleScene(Scene scene)
        {
            if (!scene.IsValid()) throw new ArgumentException("A valid scene is required.", nameof(scene));
            var roots = scene.GetRootGameObjects();
            if (!roots.Any(root => root.name == MarkerObjectName))
            {
                var marker = new GameObject(MarkerObjectName);
                SceneManager.MoveGameObjectToScene(marker, scene);
            }

            if (!roots.SelectMany(root => root.GetComponentsInChildren<Camera>(true)).Any())
            {
                var cameraObject = new GameObject(CameraObjectName, typeof(Camera), typeof(AudioListener));
                cameraObject.tag = "MainCamera";
                cameraObject.transform.position = new Vector3(0f, 0f, -10f);
                cameraObject.GetComponent<Camera>().clearFlags = CameraClearFlags.SolidColor;
                cameraObject.GetComponent<Camera>().backgroundColor = new Color32(12, 24, 38, 255);
                SceneManager.MoveGameObjectToScene(cameraObject, scene);
            }
        }

        public static void EnsureRuntimeCompatibleSceneAsset(string assetPath)
        {
            if (string.IsNullOrWhiteSpace(assetPath)) throw new ArgumentException("A scene asset path is required.", nameof(assetPath));
            var loaded = SceneManager.GetSceneByPath(assetPath);
            var assetExists = AssetDatabase.LoadAssetAtPath<SceneAsset>(assetPath) != null;
            var shouldClose = false;
            var shouldRestoreEmptyUntitledScene = false;
            Scene scene;
            if (loaded.IsValid())
            {
                scene = loaded;
            }
            else
            {
                var active = SceneManager.GetActiveScene();
                var activeIsEmptyUntitled = string.IsNullOrEmpty(active.path) && active.GetRootGameObjects().Length == 0;
                if (activeIsEmptyUntitled)
                {
                    scene = assetExists
                        ? EditorSceneManager.OpenScene(assetPath, OpenSceneMode.Single)
                        : active;
                    shouldRestoreEmptyUntitledScene = true;
                }
                else if (string.IsNullOrEmpty(active.path))
                {
                    throw new InvalidOperationException("Save the current untitled scene before creating or repairing the Bootstrap scene.");
                }
                else
                {
                    scene = assetExists
                        ? EditorSceneManager.OpenScene(assetPath, OpenSceneMode.Additive)
                        : EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Additive);
                    shouldClose = true;
                }
            }

            try
            {
                EnsureRuntimeCompatibleScene(scene);
                EditorSceneManager.SaveScene(scene, assetPath);
            }
            finally
            {
                if (shouldClose) EditorSceneManager.CloseScene(scene, true);
                if (shouldRestoreEmptyUntitledScene) EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            }
        }

        public static void ConfigureBuildSettings(PrototypeInitializationReport report = null)
        {
            var expected = new[] { new EditorBuildSettingsScene(BootstrapScenePath, true) };
            var alreadyConfigured = EditorBuildSettings.scenes.Length == 1 && EditorBuildSettings.scenes[0].enabled
                && EditorBuildSettings.scenes[0].path == BootstrapScenePath;
            if (alreadyConfigured)
            {
                report?.Skipped.Add("Build Settings already contain only Bootstrap as the enabled startup scene.");
                return;
            }

            EditorBuildSettings.scenes = expected;
            report?.Repaired.Add("Build Settings scene order.");
        }

        public static void ConfigurePlayerSettings(PrototypeInitializationReport report = null)
        {
            PlayerSettings.companyName = CompanyName;
            PlayerSettings.productName = ProductName;
            PlayerSettings.bundleVersion = PrototypeVersion;
            PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
            PlayerSettings.allowedAutorotateToPortrait = false;
            PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
            PlayerSettings.allowedAutorotateToLandscapeLeft = true;
            PlayerSettings.allowedAutorotateToLandscapeRight = true;
            PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, AndroidApplicationId);
            PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel23;
            PlayerSettings.Android.forceInternetPermission = false;
            PlayerSettings.Android.forceSDCardPermission = false;
            report?.Repaired.Add("Player Settings: company, product, version, landscape, Android ID/API and permission-safe defaults.");
        }

        private static void EnsureBootstrapScene(PrototypeInitializationReport report)
        {
            var existing = AssetDatabase.LoadAssetAtPath<SceneAsset>(BootstrapScenePath) != null;
            EnsureRuntimeCompatibleSceneAsset(BootstrapScenePath);
            if (existing) report.Repaired.Add("Runtime-compatible Bootstrap scene (or safely preserved while an unsaved scene is open)." );
            else report.Created.Add(BootstrapScenePath);
        }

        private static void EnsureDirectory(string path, PrototypeInitializationReport report)
        {
            if (Directory.Exists(path))
            {
                report.Skipped.Add(path + " already exists.");
                return;
            }

            Directory.CreateDirectory(path);
            report.Created.Add(path);
        }

        private static void EnsureTextAsset(string path, string contents, PrototypeInitializationReport report)
        {
            if (File.Exists(path))
            {
                report.Skipped.Add(path + " preserved (existing user/formal asset)." );
                return;
            }

            File.WriteAllText(path, contents, new System.Text.UTF8Encoding(false));
            report.Created.Add(path);
        }

        private static string DefaultConfigJson()
        {
            return "{\n  \"prototypeVersion\": \"0.2\",\n  \"saveVersion\": 2,\n  \"companyFooter\": \"沧州旅者教育科技有限公司\",\n  \"fontStrategy\": \"Runtime OS CJK fallback with glyph validation\",\n  \"audioKeys\": [\"vocab_a_normal\", \"vocab_a_slow\", \"vocab_emergency\", \"sfx_correct\", \"sfx_wrong_circle\", \"sfx_wrong_board\", \"sfx_enemy_hit\", \"sfx_sound_restored\", \"bgm_classroom\", \"bgm_library\", \"ambience_silent_forest\"]\n}\n";
        }

        private static string DefaultCatalogJson()
        {
            return "{\n  \"programmatic\": true,\n  \"marker\": \"PLACEHOLDER\",\n  \"backgrounds\": [\"classroom\", \"school_hall\", \"library\", \"silent_forest\"],\n  \"characters\": [\"mio\", \"marumaru\", \"kitsune\"],\n  \"enemies\": [\"silence_bug\"],\n  \"effects\": [\"correct_light\", \"wrong_circle\", \"wrong_board\", \"sound_barrier\"]\n}\n";
        }

        private static string DefaultQuestionsJson()
        {
            return "{\n  \"questions\": [\n    {\"Id\":\"tutorial_a_001\",\"Prompt\":\"听一听，哪个是假名「あ」？\",\"TargetKana\":\"あ\",\"CorrectAnswer\":\"あ\",\"Options\":[\"あ\",\"お\",\"え\"],\"AudioKey\":\"vocab_a_normal\",\"Explanation\":\"这是「あ」。重新听一次，注意声音开始时张开的感觉。\",\"MaxAttemptsBeforeAssist\":2},\n    {\"Id\":\"tutorial_a_002\",\"Prompt\":\"再听一次，选择「a」的假名。\",\"TargetKana\":\"あ\",\"CorrectAnswer\":\"あ\",\"Options\":[\"え\",\"あ\",\"お\"],\"AudioKey\":\"vocab_a_normal\",\"Explanation\":\"再确认一次这个声音。\",\"MaxAttemptsBeforeAssist\":2}\n  ]\n}\n";
        }
    }
}
