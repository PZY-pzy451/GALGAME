using System;
using System.Collections;
using System.Reflection;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;
using UnityEngine.UI;

namespace GojuonIsekai.Tests
{
    public sealed class PrototypeFlowSmokeTests
    {
        private const string ControllerTypeName = "GojuonIsekai.Core.PrototypeAppController, GojuonIsekai.Runtime";
        private const string BootstrapTypeName = "GojuonIsekai.Core.RuntimeBootstrap, GojuonIsekai.Runtime";

        [UnityTest]
        public IEnumerator BootstrapCreatesOneResponsiveSafeAreaApplication()
        {
            EnsureRuntimeStarted();
            yield return null;

            var controllerType = Type.GetType(ControllerTypeName);
            Assert.That(controllerType, Is.Not.Null, "The playable runtime controller must exist.");
            Assert.That(UnityEngine.Object.FindObjectsOfType(controllerType).Length, Is.EqualTo(1));

            var canvasObject = GameObject.Find("PrototypeCanvas");
            Assert.That(canvasObject, Is.Not.Null);
            var scaler = canvasObject.GetComponent<CanvasScaler>();
            Assert.That(scaler, Is.Not.Null);
            Assert.That(scaler.referenceResolution, Is.EqualTo(new Vector2(1920f, 1080f)));
            Assert.That(Type.GetType("GojuonIsekai.UI.SafeAreaFitter, GojuonIsekai.Runtime"), Is.Not.Null);

            foreach (var button in canvasObject.GetComponentsInChildren<Button>(true))
            {
                Assert.That(button.GetComponent<RectTransform>().rect.width, Is.GreaterThanOrEqualTo(44f));
                Assert.That(button.GetComponent<RectTransform>().rect.height, Is.GreaterThanOrEqualTo(44f));
            }
        }

        [UnityTest]
        public IEnumerator MenuToCompletionSmokePersistsAContinuePoint()
        {
            EnsureRuntimeStarted();
            yield return null;

            var controllerType = Type.GetType(ControllerTypeName);
            Assert.That(controllerType, Is.Not.Null, "The menu-to-completion flow has not been implemented.");
            var controllers = UnityEngine.Object.FindObjectsOfType(controllerType);
            Assert.That(controllers.Length, Is.EqualTo(1));
            var controller = controllers[0];

            Invoke(controller, "TestClearSave");
            Invoke(controller, "TestBeginNewGame");
            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Story"));

            Invoke(controller, "TestAdvanceToBattle");
            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Battle"));
            Invoke(controller, "TestListenAndConfirm");
            Invoke(controller, "TestSubmitAnswer", "あ");
            yield return new WaitForSeconds(1.35f);
            Invoke(controller, "TestListenAndConfirm");
            Invoke(controller, "TestSubmitAnswer", "あ");
            yield return new WaitForSeconds(1.35f);

            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Story"));
            Assert.That(GetProperty(controller, "TestCurrentStoryNode"), Is.EqualTo("battle_result"));
            Invoke(controller, "TestAdvanceEpilogueToCompletion");

            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Completion"));
            Assert.That(GetProperty(controller, "TestHasValidSave"), Is.EqualTo(true));
            Assert.That(GetProperty(controller, "TestCompletionCount"), Is.EqualTo(1));

            Invoke(controller, "TestReturnToMenu");
            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("MainMenu"));
            Assert.That(GetProperty(controller, "TestCanContinue"), Is.EqualTo(true));
            Invoke(controller, "TestContinue");
            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Story"));
        }

        [UnityTest]
        public IEnumerator AudioFailureIsVisibleAndLeavesListeningRetryable()
        {
            EnsureRuntimeStarted();
            yield return null;

            var controllerType = Type.GetType(ControllerTypeName);
            Assert.That(controllerType, Is.Not.Null);
            var controller = UnityEngine.Object.FindObjectsOfType(controllerType)[0];
            Invoke(controller, "TestClearSave");
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");

            Invoke(controller, "TestSimulateAudioFailure");

            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Battle"));
            Assert.That(GetProperty(controller, "TestAudioError").ToString(), Does.Contain("PLACEHOLDER"));
            Assert.That(GetProperty(controller, "TestCanConfirmListening"), Is.EqualTo(false));
            Invoke(controller, "TestListenAndConfirm");
            Assert.That(GetProperty(controller, "TestCanConfirmListening"), Is.EqualTo(false));
        }

        [UnityTest]
        public IEnumerator DistinctWrongMagicEscalatesAssistAndNeverBlocksCompletion()
        {
            EnsureRuntimeStarted();
            yield return null;
            var controllerType = Type.GetType(ControllerTypeName);
            var controller = UnityEngine.Object.FindObjectsOfType(controllerType)[0];
            Invoke(controller, "TestClearSave");
            Invoke(controller, "TestBeginNewGame");
            Invoke(controller, "TestAdvanceToBattle");
            Invoke(controller, "TestListenAndConfirm");

            Invoke(controller, "TestSubmitAnswer", "お");
            yield return new WaitForSeconds(1.65f);
            Assert.That(GetProperty(controller, "TestFeedbackText").ToString(), Does.Contain("很圆"));
            Assert.That(GetProperty(controller, "TestAssistText").ToString(), Does.Contain("视觉提示"));
            Assert.That(GetProperty(controller, "TestVisibleOptionCount"), Is.EqualTo(3));

            Invoke(controller, "TestSubmitAnswer", "え");
            yield return new WaitForSeconds(1.65f);
            Assert.That(GetProperty(controller, "TestFeedbackText").ToString(), Does.Contain("挡在前面"));
            Assert.That(GetProperty(controller, "TestAssistText").ToString(), Does.Contain("移除一个错误选项"));
            Assert.That(GetProperty(controller, "TestVisibleOptionCount"), Is.EqualTo(2));

            Invoke(controller, "TestSubmitAnswer", "あ");
            yield return new WaitForSeconds(1.2f);
            Invoke(controller, "TestListenAndConfirm");
            Invoke(controller, "TestSubmitAnswer", "あ");
            yield return new WaitForSeconds(1.2f);
            Invoke(controller, "TestAdvanceEpilogueToCompletion");
            Assert.That(GetProperty(controller, "CurrentScreen"), Is.EqualTo("Completion"));
            Assert.That(GetProperty(controller, "TestCompletionCount"), Is.EqualTo(1));
        }

        private static void EnsureRuntimeStarted()
        {
            var bootstrapType = Type.GetType(BootstrapTypeName);
            bootstrapType?.GetMethod("EnsureInitialized", BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic)
                ?.Invoke(null, null);
        }

        private static void Invoke(UnityEngine.Object target, string methodName, params object[] arguments)
        {
            var method = target.GetType().GetMethod(methodName, BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
            Assert.That(method, Is.Not.Null, "Missing test-only runtime hook: " + methodName);
            method.Invoke(target, arguments);
        }

        private static object GetProperty(UnityEngine.Object target, string propertyName)
        {
            var property = target.GetType().GetProperty(propertyName, BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
            Assert.That(property, Is.Not.Null, "Missing observable runtime state: " + propertyName);
            var value = property.GetValue(target);
            return value is Enum ? value.ToString() : value;
        }
    }
}
