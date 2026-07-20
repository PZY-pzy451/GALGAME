using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using GojuonIsekai.Save;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;
using Debug = UnityEngine.Debug;

namespace GojuonIsekai.Editor
{
    public enum PrototypeBuildStatus
    {
        Succeeded,
        Failed,
        Unavailable
    }

    public static class PrototypeBuildMenu
    {
        [MenuItem("Tools/Gojuon Isekai/Run Prototype Checks", priority = 30)]
        public static void RunPrototypeChecks()
        {
            PrototypeValidator.ValidateFromMenu();
        }

        [MenuItem("Tools/Gojuon Isekai/Open Save Folder", priority = 40)]
        public static void OpenSaveFolder()
        {
            Directory.CreateDirectory(Application.persistentDataPath);
            EditorUtility.RevealInFinder(Application.persistentDataPath);
        }

        [MenuItem("Tools/Gojuon Isekai/Clear Local Save", priority = 41)]
        public static void ClearLocalSave()
        {
            if (!Application.isBatchMode && !EditorUtility.DisplayDialog("Clear Local Save", "Delete the local prototype save and its recovery files?", "Clear", "Cancel")) return;
            new JsonFileSaveService().DeleteSave();
            Debug.Log("Local prototype save, backup, temporary and recovery files were cleared.");
        }

        [MenuItem("Tools/Gojuon Isekai/Build Windows Prototype", priority = 50)]
        public static PrototypeBuildStatus BuildWindows()
        {
            var paths = PrototypeBuildPaths.ForRoot(Path.GetFullPath("."));
            var log = new StringBuilder();
            AppendHeader(log, "Windows", DateTime.UtcNow);
            PrototypeBuildStatus status;
            PrototypeBuildPipeline.ClearWindowsOutputs(paths);
            try
            {
                PrepareBuild();
                var validation = PrototypeValidator.ValidateProject();
                PrototypeValidator.WriteReport(validation);
                log.AppendLine(validation.Format());
                if (validation.HasErrors)
                {
                    log.AppendLine("Build Diagnostics\n- [Error] Validation: Windows build blocked by prototype validation errors.");
                    status = PrototypeBuildStatus.Failed;
                }
                else
                {
                    var result = PrototypeBuildPipeline.ExecuteWindows(paths, new UnityBuildBackend());
                    AppendBackendResult(log, result);
                    status = result.Status;
                    if (status == PrototypeBuildStatus.Succeeded)
                    {
                        log.AppendLine("Executable SHA-256: " + result.ExecutableHash);
                        log.AppendLine("Distribution ZIP SHA-256: " + result.ArchiveHash);
                    }
                }
            }
            catch (Exception exception)
            {
                PrototypeBuildPipeline.ClearWindowsOutputs(paths);
                log.AppendLine("Build Diagnostics\n- [Error] Windows build orchestration: " + exception);
                status = PrototypeBuildStatus.Failed;
            }

            log.AppendLine("Result: " + status.ToString().ToUpperInvariant());
            WriteBuildLog("BuildReports/WindowsBuild.log", log);
            if (status == PrototypeBuildStatus.Succeeded) Debug.Log("Windows prototype build succeeded: " + paths.WindowsFinalExecutable);
            else Debug.LogError("Windows prototype build did not succeed. See BuildReports/WindowsBuild.log.");
            PrototypeBuildPipeline.EnsureCommandLineOutcome(status, Application.isBatchMode, "Windows");
            return status;
        }

        [MenuItem("Tools/Gojuon Isekai/Build Android Prototype", priority = 51)]
        public static PrototypeBuildStatus BuildAndroid()
        {
            var paths = PrototypeBuildPaths.ForRoot(Path.GetFullPath("."));
            var log = new StringBuilder();
            AppendHeader(log, "Android", DateTime.UtcNow);
            PrototypeBuildStatus status;
            PrototypeBuildPipeline.ClearAndroidOutputs(paths);
            try
            {
                PrepareBuild();
                var validation = PrototypeValidator.ValidateProject();
                PrototypeValidator.WriteReport(validation);
                log.AppendLine(validation.Format());
                if (validation.HasErrors)
                {
                    log.AppendLine("Build Diagnostics\n- [Error] Validation: Android build blocked by prototype validation errors.");
                    status = PrototypeBuildStatus.Failed;
                }
                else
                {
                    EditorUserBuildSettings.buildAppBundle = false;
                    var available = IsAndroidPlayerAvailable();
                    var result = PrototypeBuildPipeline.ExecuteAndroid(paths, new UnityBuildBackend(), available);
                    AppendBackendResult(log, result);
                    status = result.Status;
                    if (status == PrototypeBuildStatus.Unavailable)
                    {
                        log.AppendLine("Android Build Support is unavailable. Install Android Build Support, Android SDK & NDK Tools, and OpenJDK through Unity Hub for 2022.3.62f3c1.");
                    }
                    else if (status == PrototypeBuildStatus.Succeeded)
                    {
                        log.AppendLine("APK SHA-256: " + result.ExecutableHash);
                    }
                }
            }
            catch (Exception exception)
            {
                PrototypeBuildPipeline.ClearAndroidOutputs(paths);
                log.AppendLine("Build Diagnostics\n- [Error] Android build orchestration: " + exception);
                status = PrototypeBuildStatus.Failed;
            }

            log.AppendLine("Result: " + status.ToString().ToUpperInvariant());
            WriteBuildLog("BuildReports/AndroidBuild.log", log);
            if (status == PrototypeBuildStatus.Succeeded) Debug.Log("Android prototype build succeeded: " + paths.AndroidFinalApk);
            else Debug.LogWarning("Android prototype build ended with status " + status + ". No current APK is published.");
            PrototypeBuildPipeline.EnsureCommandLineOutcome(status, Application.isBatchMode, "Android");
            return status;
        }

        private static void PrepareBuild()
        {
            PrototypeInitializer.ConfigurePlayerSettings();
            PrototypeInitializer.ConfigureBuildSettings();
            AssetDatabase.SaveAssets();
        }

        private static bool IsAndroidPlayerAvailable()
        {
            if (!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Android, BuildTarget.Android)) return false;
            var playbackEngine = BuildPipeline.GetPlaybackEngineDirectory(BuildTarget.Android, BuildOptions.None);
            return !string.IsNullOrWhiteSpace(playbackEngine) && Directory.Exists(playbackEngine);
        }

        private static void AppendBackendResult(StringBuilder log, PrototypeBuildExecutionResult result)
        {
            if (result?.BackendResult == null)
            {
                log.AppendLine("Unity result: " + (result == null ? PrototypeBuildStatus.Failed : result.Status));
                log.AppendLine("Build Diagnostics\n- None");
                return;
            }

            log.AppendLine("Unity result: " + result.BackendResult.Status);
            log.AppendLine("Duration: " + result.BackendResult.Duration);
            log.AppendLine("Size bytes: " + result.BackendResult.SizeBytes);
            log.AppendLine(PrototypeBuildPipeline.FormatDiagnostics(result.BackendResult.Diagnostics));
        }

        private static void AppendHeader(StringBuilder log, string platform, DateTime started)
        {
            log.AppendLine("Gojuon Isekai Prototype 0.2 " + platform + " build");
            log.AppendLine("Unity version: " + Application.unityVersion);
            log.AppendLine("Started UTC: " + started.ToString("O"));
            log.AppendLine("Development build: false");
        }

        private static void WriteBuildLog(string relativePath, StringBuilder log)
        {
            log.AppendLine("Finished UTC: " + DateTime.UtcNow.ToString("O"));
            var path = Path.GetFullPath(relativePath);
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            File.WriteAllText(path, log.ToString(), new UTF8Encoding(false));
        }

        private sealed class UnityBuildBackend : IPrototypeBuildBackend
        {
            public PrototypeBuildBackendResult Build(PrototypeBuildTarget target, string outputPath)
            {
                try
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(outputPath));
                    var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
                    {
                        scenes = new[] { PrototypeInitializer.BootstrapScenePath },
                        locationPathName = outputPath,
                        target = target == PrototypeBuildTarget.Windows ? BuildTarget.StandaloneWindows64 : BuildTarget.Android,
                        targetGroup = target == PrototypeBuildTarget.Windows ? BuildTargetGroup.Standalone : BuildTargetGroup.Android,
                        options = BuildOptions.None
                    });
                    var status = report.summary.result == BuildResult.Succeeded ? PrototypeBuildStatus.Succeeded : PrototypeBuildStatus.Failed;
                    return new PrototypeBuildBackendResult(status, report.summary.totalTime, report.summary.totalSize, Diagnostics(report));
                }
                catch (Exception exception)
                {
                    return new PrototypeBuildBackendResult(PrototypeBuildStatus.Failed, TimeSpan.Zero, 0UL,
                        new[] { new PrototypeBuildDiagnostic("Unity BuildPipeline", "Error", exception.ToString()) });
                }
            }

            private static IReadOnlyList<PrototypeBuildDiagnostic> Diagnostics(BuildReport report)
            {
                var diagnostics = new List<PrototypeBuildDiagnostic>();
                foreach (var step in report.steps ?? Array.Empty<BuildStep>())
                {
                    foreach (var message in step.messages ?? Array.Empty<BuildStepMessage>())
                    {
                        diagnostics.Add(new PrototypeBuildDiagnostic(step.name, message.type.ToString(), message.content));
                    }
                }

                return diagnostics;
            }
        }
    }
}
