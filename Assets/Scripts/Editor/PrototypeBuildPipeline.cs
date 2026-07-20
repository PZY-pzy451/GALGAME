using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using UnityEditor.Build;

namespace GojuonIsekai.Editor
{
    public enum PrototypeBuildTarget
    {
        Windows,
        Android
    }

    public sealed class PrototypeBuildDiagnostic
    {
        public PrototypeBuildDiagnostic(string step, string severity, string message)
        {
            Step = step ?? string.Empty;
            Severity = severity ?? string.Empty;
            Message = message ?? string.Empty;
        }

        public string Step { get; }
        public string Severity { get; }
        public string Message { get; }
    }

    public sealed class PrototypeBuildBackendResult
    {
        public PrototypeBuildBackendResult(PrototypeBuildStatus status, TimeSpan duration, ulong sizeBytes, IReadOnlyList<PrototypeBuildDiagnostic> diagnostics)
        {
            Status = status;
            Duration = duration;
            SizeBytes = sizeBytes;
            Diagnostics = diagnostics ?? Array.Empty<PrototypeBuildDiagnostic>();
        }

        public PrototypeBuildStatus Status { get; }
        public TimeSpan Duration { get; }
        public ulong SizeBytes { get; }
        public IReadOnlyList<PrototypeBuildDiagnostic> Diagnostics { get; }
    }

    public sealed class PrototypeBuildExecutionResult
    {
        public PrototypeBuildExecutionResult(PrototypeBuildStatus status, PrototypeBuildBackendResult backendResult, string executableHash = null, string archiveHash = null)
        {
            Status = status;
            BackendResult = backendResult;
            ExecutableHash = executableHash;
            ArchiveHash = archiveHash;
        }

        public PrototypeBuildStatus Status { get; }
        public PrototypeBuildBackendResult BackendResult { get; }
        public string ExecutableHash { get; }
        public string ArchiveHash { get; }
    }

    public interface IPrototypeBuildBackend
    {
        PrototypeBuildBackendResult Build(PrototypeBuildTarget target, string outputPath);
    }

    public sealed class PrototypeBuildPaths
    {
        public const string VersionedName = "GojuonIsekai_Prototype_0.2";

        private PrototypeBuildPaths(string projectRoot)
        {
            ProjectRoot = Path.GetFullPath(projectRoot);
            var windowsRoot = Path.Combine(ProjectRoot, "Builds", "Windows");
            WindowsFinalDirectory = Path.Combine(windowsRoot, VersionedName);
            WindowsFinalExecutable = Path.Combine(WindowsFinalDirectory, VersionedName + ".exe");
            WindowsZip = Path.Combine(windowsRoot, VersionedName + ".zip");
            WindowsChecksum = Path.Combine(windowsRoot, VersionedName + "_SHA256.txt");
            WindowsStagingDirectory = Path.Combine(windowsRoot, "." + VersionedName + ".staging");
            WindowsStagedPayloadDirectory = Path.Combine(WindowsStagingDirectory, VersionedName);
            WindowsStagedExecutable = Path.Combine(WindowsStagedPayloadDirectory, VersionedName + ".exe");
            WindowsStagedZip = Path.Combine(WindowsStagingDirectory, VersionedName + ".zip");
            WindowsStagedChecksum = Path.Combine(WindowsStagingDirectory, VersionedName + "_SHA256.txt");

            var androidRoot = Path.Combine(ProjectRoot, "Builds", "Android");
            AndroidFinalApk = Path.Combine(androidRoot, VersionedName + ".apk");
            AndroidStagingDirectory = Path.Combine(androidRoot, "." + VersionedName + ".staging");
            AndroidStagedApk = Path.Combine(AndroidStagingDirectory, VersionedName + ".apk");
        }

        public string ProjectRoot { get; }
        public string WindowsFinalDirectory { get; }
        public string WindowsFinalExecutable { get; }
        public string WindowsZip { get; }
        public string WindowsChecksum { get; }
        public string WindowsStagingDirectory { get; }
        public string WindowsStagedPayloadDirectory { get; }
        public string WindowsStagedExecutable { get; }
        public string WindowsStagedZip { get; }
        public string WindowsStagedChecksum { get; }
        public string AndroidFinalApk { get; }
        public string AndroidStagingDirectory { get; }
        public string AndroidStagedApk { get; }

        public static PrototypeBuildPaths ForRoot(string projectRoot)
        {
            if (string.IsNullOrWhiteSpace(projectRoot)) throw new ArgumentException("A project root is required.", nameof(projectRoot));
            return new PrototypeBuildPaths(projectRoot);
        }
    }

    public static class PrototypeBuildPipeline
    {
        public static PrototypeBuildExecutionResult ExecuteWindows(PrototypeBuildPaths paths, IPrototypeBuildBackend backend)
        {
            if (paths == null) throw new ArgumentNullException(nameof(paths));
            if (backend == null) throw new ArgumentNullException(nameof(backend));
            ClearWindowsOutputs(paths);
            Directory.CreateDirectory(paths.WindowsStagedPayloadDirectory);
            PrototypeBuildBackendResult backendResult = null;
            try
            {
                backendResult = backend.Build(PrototypeBuildTarget.Windows, paths.WindowsStagedExecutable);
                if (backendResult == null || backendResult.Status != PrototypeBuildStatus.Succeeded || !File.Exists(paths.WindowsStagedExecutable))
                {
                    ClearWindowsOutputs(paths);
                    return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Failed, backendResult);
                }

                ZipFile.CreateFromDirectory(paths.WindowsStagedPayloadDirectory, paths.WindowsStagedZip, CompressionLevel.Optimal, false);
                var executableHash = ComputeSha256(paths.WindowsStagedExecutable);
                var archiveHash = ComputeSha256(paths.WindowsStagedZip);
                var executableRelativePath = PrototypeBuildPaths.VersionedName + "/" + PrototypeBuildPaths.VersionedName + ".exe";
                File.WriteAllText(paths.WindowsStagedChecksum,
                    executableHash + "  " + executableRelativePath + Environment.NewLine
                    + archiveHash + "  " + Path.GetFileName(paths.WindowsZip) + Environment.NewLine,
                    new UTF8Encoding(false));

                PublishWindows(paths);
                return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Succeeded, backendResult, executableHash, archiveHash);
            }
            catch (Exception exception)
            {
                ClearWindowsOutputs(paths);
                var diagnostics = new List<PrototypeBuildDiagnostic>();
                if (backendResult?.Diagnostics != null) diagnostics.AddRange(backendResult.Diagnostics);
                diagnostics.Add(new PrototypeBuildDiagnostic("Publish Windows artifacts", "Error", exception.Message));
                var failed = new PrototypeBuildBackendResult(PrototypeBuildStatus.Failed, backendResult?.Duration ?? TimeSpan.Zero,
                    backendResult?.SizeBytes ?? 0UL, diagnostics);
                return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Failed, failed);
            }
        }

        public static PrototypeBuildExecutionResult ExecuteAndroid(PrototypeBuildPaths paths, IPrototypeBuildBackend backend, bool androidPlayerAvailable)
        {
            if (paths == null) throw new ArgumentNullException(nameof(paths));
            if (backend == null) throw new ArgumentNullException(nameof(backend));
            ClearAndroidOutputs(paths);
            if (!androidPlayerAvailable) return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Unavailable, null);
            Directory.CreateDirectory(paths.AndroidStagingDirectory);
            PrototypeBuildBackendResult backendResult = null;
            try
            {
                backendResult = backend.Build(PrototypeBuildTarget.Android, paths.AndroidStagedApk);
                if (backendResult == null || backendResult.Status != PrototypeBuildStatus.Succeeded || !File.Exists(paths.AndroidStagedApk))
                {
                    ClearAndroidOutputs(paths);
                    return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Failed, backendResult);
                }

                Directory.CreateDirectory(Path.GetDirectoryName(paths.AndroidFinalApk));
                File.Move(paths.AndroidStagedApk, paths.AndroidFinalApk);
                DeleteDirectory(paths.AndroidStagingDirectory);
                return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Succeeded, backendResult, ComputeSha256(paths.AndroidFinalApk));
            }
            catch (Exception exception)
            {
                ClearAndroidOutputs(paths);
                var diagnostics = new List<PrototypeBuildDiagnostic>();
                if (backendResult?.Diagnostics != null) diagnostics.AddRange(backendResult.Diagnostics);
                diagnostics.Add(new PrototypeBuildDiagnostic("Publish Android artifact", "Error", exception.Message));
                var failed = new PrototypeBuildBackendResult(PrototypeBuildStatus.Failed, backendResult?.Duration ?? TimeSpan.Zero,
                    backendResult?.SizeBytes ?? 0UL, diagnostics);
                return new PrototypeBuildExecutionResult(PrototypeBuildStatus.Failed, failed);
            }
        }

        public static void ClearWindowsOutputs(PrototypeBuildPaths paths)
        {
            if (paths == null) throw new ArgumentNullException(nameof(paths));
            DeleteDirectory(paths.WindowsStagingDirectory);
            DeleteDirectory(paths.WindowsFinalDirectory);
            DeleteFile(paths.WindowsZip);
            DeleteFile(paths.WindowsChecksum);
        }

        public static void ClearAndroidOutputs(PrototypeBuildPaths paths)
        {
            if (paths == null) throw new ArgumentNullException(nameof(paths));
            DeleteDirectory(paths.AndroidStagingDirectory);
            DeleteFile(paths.AndroidFinalApk);
        }

        public static string FormatDiagnostics(IEnumerable<PrototypeBuildDiagnostic> diagnostics)
        {
            if (diagnostics == null) return "Build Diagnostics\n- None";
            var values = diagnostics.ToArray();
            return values.Length == 0
                ? "Build Diagnostics\n- None"
                : "Build Diagnostics\n" + string.Join("\n", values.Select(value => "- [" + value.Severity + "] " + value.Step + ": " + value.Message));
        }

        public static void EnsureCommandLineOutcome(PrototypeBuildStatus status, bool isBatchMode, string platform)
        {
            if (isBatchMode && status != PrototypeBuildStatus.Succeeded)
            {
                throw new BuildFailedException((platform ?? "Prototype") + " build ended with status " + status + ".");
            }
        }

        public static string ComputeSha256(string path)
        {
            using (var stream = File.OpenRead(path))
            using (var sha256 = SHA256.Create())
            {
                return string.Concat(sha256.ComputeHash(stream).Select(value => value.ToString("x2")));
            }
        }

        private static void PublishWindows(PrototypeBuildPaths paths)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(paths.WindowsFinalDirectory));
            try
            {
                Directory.Move(paths.WindowsStagedPayloadDirectory, paths.WindowsFinalDirectory);
                File.Move(paths.WindowsStagedZip, paths.WindowsZip);
                File.Move(paths.WindowsStagedChecksum, paths.WindowsChecksum);
                DeleteDirectory(paths.WindowsStagingDirectory);
            }
            catch
            {
                DeleteDirectory(paths.WindowsFinalDirectory);
                DeleteFile(paths.WindowsZip);
                DeleteFile(paths.WindowsChecksum);
                throw;
            }
        }

        private static void DeleteDirectory(string path)
        {
            if (Directory.Exists(path)) Directory.Delete(path, true);
        }

        private static void DeleteFile(string path)
        {
            if (File.Exists(path)) File.Delete(path);
        }
    }
}
