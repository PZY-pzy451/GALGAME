using System.Collections.Generic;
using System.Linq;
using GojuonIsekai.Battle;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Editor;
using GojuonIsekai.Save;
using NUnit.Framework;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

namespace GojuonIsekai.Tests
{
    public sealed class ValidatorTests
    {
        [Test]
        public void MissingBootstrapScene_IsAnError()
        {
            var context = ValidContext();
            context.BootstrapSceneExists = false;

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("Bootstrap scene"));
        }

        [Test]
        public void UnsupportedConfiguredAudioKey_IsAnErrorEvenWhenDeclaredInConfig()
        {
            var context = ValidContext();
            context.Questions[0].AudioKey = "declared_but_unsupported";
            context.MappedAudioKeys.Add("declared_but_unsupported");

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("declared_but_unsupported").And.Contains("runtime"));
        }

        [Test]
        public void DuplicateQuestionIds_AreAnError()
        {
            var context = ValidContext();
            context.Questions.Add(Question("tutorial_a_001", "vocab_a_normal"));

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("Duplicate question ID 'tutorial_a_001'"));
        }

        [Test]
        public void MissingQuestionAudio_WithEmergencyPlaceholder_IsOnlyAWarning()
        {
            var context = ValidContext();
            context.Questions[0].AudioKey = "missing_recording";
            context.HasEmergencyAudioPlaceholder = true;

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.None.Contains("missing_recording"));
            Assert.That(report.Warnings, Has.Some.Contains("missing_recording"));
        }

        [Test]
        public void MissingQuestionAudio_WithoutEmergencyPlaceholder_IsAnError()
        {
            var context = ValidContext();
            context.Questions[0].AudioKey = "missing_recording";
            context.HasEmergencyAudioPlaceholder = false;

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("missing_recording"));
        }

        [Test]
        public void EnabledDeferredFeature_IsAWarning()
        {
            var context = ValidContext();
            context.FeatureFlags["EnableGacha"] = true;

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Warnings, Has.Some.Contains("EnableGacha"));
        }

        [Test]
        public void MissingCompanyFooter_IsAnError()
        {
            var context = ValidContext();
            context.CompanyFooter = "";

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("Company footer"));
        }

        [Test]
        public void WrongCompanyFooter_IsAnError()
        {
            var context = ValidContext();
            context.CompanyFooter = "其他公司";

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("Company footer"));
        }

        [Test]
        public void StoryReferenceMissingFromCatalog_IsAnError()
        {
            var context = ValidContext();
            context.ValidCharacterIds.Remove("mio");

            var report = PrototypeValidator.Validate(context);

            Assert.That(report.Errors, Has.Some.Contains("unknown character ID 'mio'"));
        }

        [Test]
        public void MalformedBootstrapScene_IsRejectedByActualSceneInspection()
        {
            const string path = "Assets/Scenes/Task5MalformedBootstrap.unity";
            AssetDatabase.DeleteAsset(path);
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var sentinel = new GameObject("NotABootstrap");
            EditorSceneManager.SaveScene(SceneManager.GetActiveScene(), path);
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            try
            {
                Assert.That(PrototypeValidator.HasRuntimeCompatibleBootstrapScene(path), Is.False);
            }
            finally
            {
                Object.DestroyImmediate(sentinel);
                AssetDatabase.DeleteAsset(path);
            }
        }

        [Test]
        public void ActualBootstrapAndCjkFontCapabilities_AreResolvedAtRuntime()
        {
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            Assert.That(PrototypeValidator.HasRuntimeCompatibleBootstrapScene(PrototypeInitializer.BootstrapScenePath), Is.True, "Bootstrap scene must contain the runtime marker plus a camera with an audio listener.");
            Assert.That(PrototypeValidator.ResolveCjkFontCapability(), Is.True, "Resolved runtime font must contain the required Japanese and Chinese glyphs.");
        }

        [Test]
        public void ActualProjectData_PassesPrototypeValidation()
        {
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var report = PrototypeValidator.ValidateProject();

            Assert.That(report.Errors, Is.Empty, report.Format());
        }

        [Test]
        public void InitializerSceneRepair_IsIdempotent()
        {
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var scene = SceneManager.GetActiveScene();
            try
            {
                PrototypeInitializer.EnsureRuntimeCompatibleScene(scene);
                PrototypeInitializer.EnsureRuntimeCompatibleScene(scene);

                var roots = scene.GetRootGameObjects();
                Assert.That(roots.Count(root => root.name == PrototypeInitializer.CameraObjectName), Is.EqualTo(1));
                Assert.That(roots.Count(root => root.name == PrototypeInitializer.MarkerObjectName), Is.EqualTo(1));
                Assert.That(roots.Count(root => root.GetComponent<Camera>() != null), Is.EqualTo(1));
            }
            finally
            {
                foreach (var root in scene.GetRootGameObjects().Where(root => root.name == PrototypeInitializer.CameraObjectName || root.name == PrototypeInitializer.MarkerObjectName))
                {
                    Object.DestroyImmediate(root);
                }
            }
        }

        [Test]
        public void InitializerCanCreateSceneAssetWhileActiveSceneIsUnsaved()
        {
            const string path = "Assets/Scenes/Task5InitializerRegression.unity";
            AssetDatabase.DeleteAsset(path);
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            try
            {
                PrototypeInitializer.EnsureRuntimeCompatibleSceneAsset(path);
                PrototypeInitializer.EnsureRuntimeCompatibleSceneAsset(path);

                Assert.That(AssetDatabase.LoadAssetAtPath<SceneAsset>(path), Is.Not.Null);
                var scene = SceneManager.GetSceneByPath(path);
                Assert.That(scene.IsValid(), Is.False, "Initializer should close the additively created scene after saving it.");
            }
            finally
            {
                AssetDatabase.DeleteAsset(path);
            }
        }

        [Test]
        public void InitializerRefusesNonEmptyUntitledSceneWithoutLosingObjects()
        {
            const string path = "Assets/Scenes/Task5UnsavedSafetyRegression.unity";
            AssetDatabase.DeleteAsset(path);
            EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            var sentinel = new GameObject("UnsavedUserObject");
            try
            {
                Assert.Throws<System.InvalidOperationException>(() => PrototypeInitializer.EnsureRuntimeCompatibleSceneAsset(path));
                Assert.That(sentinel, Is.Not.Null);
                Assert.That(sentinel.scene.IsValid(), Is.True);
                Assert.That(sentinel.name, Is.EqualTo("UnsavedUserObject"));
                Assert.That(AssetDatabase.LoadAssetAtPath<SceneAsset>(path), Is.Null);
            }
            finally
            {
                Object.DestroyImmediate(sentinel);
                AssetDatabase.DeleteAsset(path);
            }
        }

        private static PrototypeValidationContext ValidContext()
        {
            return new PrototypeValidationContext
            {
                BootstrapSceneExists = true,
                BootstrapFirstEnabledScene = true,
                BootstrapSceneStructureValid = true,
                RequiredScriptTypesPresent = true,
                Questions = new List<QuestionData>
                {
                    Question("tutorial_a_001", "vocab_a_normal"),
                    Question("tutorial_a_002", "vocab_a_normal")
                },
                MappedAudioKeys = new HashSet<string> { "vocab_a_normal", "vocab_emergency" },
                SupportedAudioKeys = new HashSet<string> { "vocab_a_normal", "vocab_emergency" },
                HasEmergencyAudioPlaceholder = true,
                HasCjkFontStrategy = true,
                SaveVersion = PrototypeSaveData.CurrentSaveVersion,
                HasProgrammaticPlaceholderCatalog = true,
                ValidCharacterIds = new HashSet<string> { "mio", "marumaru", "kitsune" },
                ValidBackgroundIds = new HashSet<string> { "classroom", "school_hall", "library", "silent_forest" },
                StoryNodes = new[]
                {
                    new StoryNode { id = "start", characterId = "mio", backgroundId = "classroom" }
                },
                FeatureFlags = new Dictionary<string, bool> { { "EnableGacha", false } },
                CompanyFooter = "沧州旅者教育科技有限公司"
            };
        }

        private static QuestionData Question(string id, string audioKey)
        {
            return new QuestionData
            {
                Id = id,
                Prompt = "选择「あ」",
                TargetKana = "あ",
                CorrectAnswer = "あ",
                Options = new[] { "あ", "お", "え" },
                AudioKey = audioKey
            };
        }
    }
}
