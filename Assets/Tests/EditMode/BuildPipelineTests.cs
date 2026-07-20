using System;
using System.Collections.Generic;
using System.IO;
using GojuonIsekai.Editor;
using NUnit.Framework;

namespace GojuonIsekai.Tests
{
    public sealed class BuildPipelineTests
    {
        private string root;
        private PrototypeBuildPaths paths;

        [SetUp]
        public void SetUp()
        {
            root = Path.Combine(Path.GetTempPath(), "GojuonIsekaiBuildPipelineTests", Guid.NewGuid().ToString("N"));
            paths = PrototypeBuildPaths.ForRoot(root);
        }

        [TearDown]
        public void TearDown()
        {
            if (Directory.Exists(root)) Directory.Delete(root, true);
        }

        [Test]
        public void FailedWindowsAttempt_RemovesStaleFinalAndStagingArtifacts()
        {
            Write(paths.WindowsFinalExecutable, "stale exe");
            Write(paths.WindowsZip, "stale zip");
            Write(paths.WindowsChecksum, "stale checksum");
            Write(Path.Combine(paths.WindowsStagingDirectory, "stale.tmp"), "stale stage");
            var backend = new FakeBuildBackend(PrototypeBuildStatus.Failed, false);

            var result = PrototypeBuildPipeline.ExecuteWindows(paths, backend);

            Assert.That(result.Status, Is.EqualTo(PrototypeBuildStatus.Failed));
            Assert.That(Directory.Exists(paths.WindowsFinalDirectory), Is.False);
            Assert.That(Directory.Exists(paths.WindowsStagingDirectory), Is.False);
            Assert.That(File.Exists(paths.WindowsZip), Is.False);
            Assert.That(File.Exists(paths.WindowsChecksum), Is.False);
        }

        [Test]
        public void UnavailableAndroidAttempt_RemovesStaleFinalAndStagingArtifacts()
        {
            Write(paths.AndroidFinalApk, "stale apk");
            Write(Path.Combine(paths.AndroidStagingDirectory, "stale.tmp"), "stale stage");
            var backend = new FakeBuildBackend(PrototypeBuildStatus.Succeeded, true);

            var result = PrototypeBuildPipeline.ExecuteAndroid(paths, backend, false);

            Assert.That(result.Status, Is.EqualTo(PrototypeBuildStatus.Unavailable));
            Assert.That(File.Exists(paths.AndroidFinalApk), Is.False);
            Assert.That(Directory.Exists(paths.AndroidStagingDirectory), Is.False);
            Assert.That(backend.InvocationCount, Is.Zero);
        }

        [Test]
        public void SuccessfulWindowsAttempt_AtomicallyPublishesVerifiableRelativeManifest()
        {
            var backend = new FakeBuildBackend(PrototypeBuildStatus.Succeeded, true);

            var result = PrototypeBuildPipeline.ExecuteWindows(paths, backend);

            Assert.That(result.Status, Is.EqualTo(PrototypeBuildStatus.Succeeded));
            Assert.That(File.Exists(paths.WindowsFinalExecutable), Is.True);
            Assert.That(File.Exists(paths.WindowsZip), Is.True);
            Assert.That(File.Exists(paths.WindowsChecksum), Is.True);
            Assert.That(Directory.Exists(paths.WindowsStagingDirectory), Is.False);
            var expectedRelativePath = "GojuonIsekai_Prototype_0.2/GojuonIsekai_Prototype_0.2.exe";
            var manifest = File.ReadAllText(paths.WindowsChecksum);
            Assert.That(manifest, Does.Contain(PrototypeBuildPipeline.ComputeSha256(paths.WindowsFinalExecutable) + "  " + expectedRelativePath));
            var manifestDirectory = Path.GetDirectoryName(paths.WindowsChecksum);
            Assert.That(File.Exists(Path.Combine(manifestDirectory, expectedRelativePath.Replace('/', Path.DirectorySeparatorChar))), Is.True);
        }

        [Test]
        public void DiagnosticFormatter_IncludesStepSeverityAndActionableMessage()
        {
            var diagnostics = new[]
            {
                new PrototypeBuildDiagnostic("Compile player scripts", "Error", "Assets/Foo.cs(7,2): CS1002 ; expected")
            };

            var formatted = PrototypeBuildPipeline.FormatDiagnostics(diagnostics);

            Assert.That(formatted, Does.Contain("Compile player scripts"));
            Assert.That(formatted, Does.Contain("Error"));
            Assert.That(formatted, Does.Contain("Assets/Foo.cs(7,2): CS1002"));
        }

        [TestCase(PrototypeBuildStatus.Failed)]
        [TestCase(PrototypeBuildStatus.Unavailable)]
        public void BatchCommandOutcome_ThrowsForEveryNonSuccess(PrototypeBuildStatus status)
        {
            Assert.Throws<UnityEditor.Build.BuildFailedException>(() => PrototypeBuildPipeline.EnsureCommandLineOutcome(status, true, "Android"));
        }

        [Test]
        public void InteractiveUnavailableAndBatchSuccess_ReturnNormally()
        {
            Assert.DoesNotThrow(() => PrototypeBuildPipeline.EnsureCommandLineOutcome(PrototypeBuildStatus.Unavailable, false, "Android"));
            Assert.DoesNotThrow(() => PrototypeBuildPipeline.EnsureCommandLineOutcome(PrototypeBuildStatus.Succeeded, true, "Android"));
        }

        private static void Write(string path, string contents)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            File.WriteAllText(path, contents);
        }

        private sealed class FakeBuildBackend : IPrototypeBuildBackend
        {
            private readonly PrototypeBuildStatus status;
            private readonly bool createOutput;

            public FakeBuildBackend(PrototypeBuildStatus status, bool createOutput)
            {
                this.status = status;
                this.createOutput = createOutput;
            }

            public int InvocationCount { get; private set; }

            public PrototypeBuildBackendResult Build(PrototypeBuildTarget target, string outputPath)
            {
                InvocationCount++;
                if (createOutput)
                {
                    Write(outputPath, target == PrototypeBuildTarget.Windows ? "fresh exe" : "fresh apk");
                    if (target == PrototypeBuildTarget.Windows) Write(Path.Combine(Path.GetDirectoryName(outputPath), "GojuonIsekai_Prototype_0.2_Data", "data.bin"), "data");
                }

                return new PrototypeBuildBackendResult(status, TimeSpan.FromSeconds(2), createOutput ? 9UL : 0UL,
                    new List<PrototypeBuildDiagnostic> { new PrototypeBuildDiagnostic("Fake build", status.ToString(), "deterministic test diagnostic") });
            }
        }
    }
}
