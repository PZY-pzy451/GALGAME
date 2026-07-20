using System;
using System.Linq;
using System.Reflection;
using NUnit.Framework;
using GojuonIsekai.Core;

namespace GojuonIsekai.Tests
{
    public sealed class PrototypeFeatureTests
    {
        private static readonly string[] DeferredFeatureFlags =
        {
            "EnableGacha", "EnableCardGrowth", "EnableLeaderboard", "EnableStore", "EnablePaidCurrency",
            "EnableLoginRewards", "EnableDailyTasks", "EnableBattlePass", "EnableGuild", "EnableFriends",
            "EnablePvp", "EnableCloudSave", "EnablePayments", "EnablePronunciationScoring", "EnableMicrophone",
            "EnableMultiCharacterParty", "EnableEquipment", "EnableStamina", "EnableMultipleEndings", "EnableFullRomanceRoute"
        };

        [Test]
        public void EveryMasterSpecDeferredFeature_HasAnExplicitFalseConstant()
        {
            var publicConstants = typeof(PrototypeFeatures)
                .GetFields(BindingFlags.Public | BindingFlags.Static)
                .Where(field => field.IsLiteral && !field.IsInitOnly)
                .ToDictionary(field => field.Name, StringComparer.Ordinal);

            foreach (var flagName in DeferredFeatureFlags)
            {
                Assert.That(publicConstants.ContainsKey(flagName), Is.True, flagName + " must be explicit.");
                Assert.That(publicConstants[flagName].FieldType, Is.EqualTo(typeof(bool)), flagName);
                Assert.That(publicConstants[flagName].GetRawConstantValue(), Is.EqualTo(false), flagName);
            }

            foreach (var field in publicConstants.Values)
            {
                Assert.That(field.FieldType, Is.EqualTo(typeof(bool)), field.Name + " must remain a boolean feature flag.");
                Assert.That(field.GetRawConstantValue(), Is.EqualTo(false), field.Name + " must remain disabled in prototype 0.2.");
            }
        }
    }
}
