using System;
using System.IO;
using System.Text;
using UnityEngine;

namespace GojuonIsekai.Settings
{
    public sealed class SettingsService
    {
        public const string DefaultFileName = "prototype_settings.json";

        private readonly string settingsPath;

        public SettingsService(string path = null)
        {
            settingsPath = string.IsNullOrWhiteSpace(path)
                ? Path.Combine(Application.persistentDataPath, DefaultFileName)
                : path;
        }

        public string SettingsPath => settingsPath;
        // These sidecar paths are reserved and owned by this service.
        public string BackupPath => settingsPath + ".backup";
        public string TemporaryPath => settingsPath + ".tmp";
        public string QuarantinePath => settingsPath + ".corrupt";
        public string PreviousPath => settingsPath + ".previous";

        public PrototypeSettings Load()
        {
            if (!File.Exists(settingsPath) && !File.Exists(BackupPath))
            {
                return new PrototypeSettings();
            }

            PrototypeSettings settings;
            if (TryLoad(settingsPath, out settings))
            {
                return settings;
            }

            Debug.LogWarning("The primary prototype settings are unavailable or corrupt. Trying the backup.");
            if (TryLoad(BackupPath, out settings))
            {
                return settings;
            }

            Debug.LogError("Neither the primary nor backup prototype settings could be loaded. Applying safe defaults.");
            return new PrototypeSettings();
        }

        public void Save(PrototypeSettings settings)
        {
            if (settings == null)
            {
                throw new ArgumentNullException(nameof(settings));
            }

            Normalize(settings);
            var directory = Path.GetDirectoryName(settingsPath);
            if (!string.IsNullOrEmpty(directory))
            {
                Directory.CreateDirectory(directory);
            }

            File.WriteAllText(TemporaryPath, JsonUtility.ToJson(settings), new UTF8Encoding(false));
            PrototypeSettings validatedTemporarySettings;
            if (!TryLoad(TemporaryPath, out validatedTemporarySettings))
            {
                throw new InvalidDataException("The temporary prototype settings file failed validation and was not promoted.");
            }

            PrototypeSettings existingSettings;
            var primaryIsValid = File.Exists(settingsPath) && TryLoad(settingsPath, out existingSettings);
            if (primaryIsValid)
            {
                File.Copy(settingsPath, BackupPath, true);
            }

            if (File.Exists(settingsPath))
            {
                PromoteTemporaryFile(primaryIsValid);
                return;
            }

            File.Move(TemporaryPath, settingsPath);
        }

        private static bool TryLoad(string path, out PrototypeSettings settings)
        {
            settings = null;
            if (!File.Exists(path))
            {
                return false;
            }

            try
            {
                var json = File.ReadAllText(path, new UTF8Encoding(false));
                if (string.IsNullOrWhiteSpace(json))
                {
                    Debug.LogWarning("Prototype settings file is empty: " + path);
                    return false;
                }

                settings = JsonUtility.FromJson<PrototypeSettings>(json);
                if (settings == null)
                {
                    Debug.LogWarning("Prototype settings JSON has no data: " + path);
                    return false;
                }

                Normalize(settings);
                return true;
            }
            catch (Exception exception)
            {
                Debug.LogWarning("Could not read prototype settings '" + path + "': " + exception.Message);
                settings = null;
                return false;
            }
        }

        private void PromoteTemporaryFile(bool primaryIsValid)
        {
            var displacedPath = primaryIsValid ? PreviousPath : QuarantinePath;
            DeleteIfPresent(displacedPath);
            File.Move(settingsPath, displacedPath);

            try
            {
                File.Move(TemporaryPath, settingsPath);
            }
            catch (Exception promotionException)
            {
                try
                {
                    File.Move(displacedPath, settingsPath);
                }
                catch (Exception restoreException)
                {
                    throw new IOException(
                        "Could not promote the temporary prototype settings and restore the displaced primary. " +
                        "The displaced file remains at '" + displacedPath + "'. Restore error: " + restoreException.Message,
                        promotionException);
                }

                throw;
            }

            if (primaryIsValid)
            {
                DeleteIfPresent(displacedPath);
            }
        }

        private static void Normalize(PrototypeSettings settings)
        {
            settings.masterVolume = NormalizeVolume(settings.masterVolume, PrototypeSettings.DefaultMasterVolume);
            settings.musicVolume = NormalizeVolume(settings.musicVolume, 0.7f);
            settings.sfxVolume = NormalizeVolume(settings.sfxVolume, 0.85f);
            settings.voiceVolume = NormalizeVolume(settings.voiceVolume, 1f);

            if (settings.textSpeed <= 0f)
            {
                settings.textSpeed = PrototypeSettings.DefaultTextSpeed;
            }
        }

        private static float NormalizeVolume(float value, float fallback)
        {
            return value < 0f || value > 1f ? fallback : value;
        }

        private static void DeleteIfPresent(string path)
        {
            if (File.Exists(path))
            {
                File.Delete(path);
            }
        }
    }
}
