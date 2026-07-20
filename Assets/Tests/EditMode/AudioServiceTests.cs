using NUnit.Framework;
using GojuonIsekai.Audio;
using System;
using System.Threading;

namespace GojuonIsekai.Tests
{
    public sealed class AudioServiceTests
    {
        [Test]
        public void Constructor_CachesClearlyLabeledPlaceholderClipsForEveryRequiredKey()
        {
            using (var service = new ProceduralAudioService())
            {
                foreach (var key in ProceduralAudioService.RequiredAudioKeys)
                {
                    var clip = service.GetClip(key);
                    Assert.That(clip, Is.Not.Null, key);
                    Assert.That(clip.name, Does.StartWith("PLACEHOLDER_"), key);
                    Assert.That(service.GetClip(key), Is.SameAs(clip), key + " must be created only once.");
                    Assert.That(service.GetReplacementMetadata(key), Does.Contain("Replace"), key);
                }
            }
        }

        [Test]
        public void GetClip_UnknownKeySafelyReturnsNull()
        {
            using (var service = new ProceduralAudioService())
            {
                Assert.That(service.GetClip("missing_audio"), Is.Null);
            }
        }

        [Test]
        public void MultipleConsumers_ShareClipsUntilTheLastOwnerDisposes()
        {
            var first = new ProceduralAudioService();
            var second = new ProceduralAudioService();
            var sharedClip = first.GetClip("vocab_a_normal");

            Assert.That(second.GetClip("vocab_a_normal"), Is.SameAs(sharedClip));

            first.Dispose();
            Assert.That(sharedClip == null, Is.False, "A remaining owner must keep the shared native clip alive.");
            Assert.That(second.GetClip("vocab_a_normal"), Is.SameAs(sharedClip));

            second.Dispose();
            Assert.That(sharedClip == null, Is.True, "The final owner must release the shared native clip.");

            using (var nextLifecycle = new ProceduralAudioService())
            {
                Assert.That(nextLifecycle.GetClip("vocab_a_normal"), Is.Not.SameAs(sharedClip));
            }
        }

        [Test]
        public void Constructor_RejectsUseOutsideTheOwningUnityThread()
        {
            using (var owner = new ProceduralAudioService())
            {
                Exception workerException = null;
                var worker = new Thread(() =>
                {
                    try
                    {
                        using (var unexpected = new ProceduralAudioService())
                        {
                        }
                    }
                    catch (Exception exception)
                    {
                        workerException = exception;
                    }
                });

                worker.Start();
                worker.Join();

                Assert.That(workerException, Is.TypeOf<InvalidOperationException>());
                Assert.That(workerException.Message, Does.Contain("Unity main thread"));
            }
        }
    }
}
