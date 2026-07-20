using System;
using System.Collections.Generic;

namespace GojuonIsekai.Battle
{
    public sealed class QuestionValidationResult
    {
        public QuestionValidationResult(IReadOnlyList<string> errors)
        {
            Errors = errors ?? throw new ArgumentNullException(nameof(errors));
        }

        public bool IsValid => Errors.Count == 0;

        public IReadOnlyList<string> Errors { get; }
    }

    public sealed class QuestionValidator
    {
        public QuestionValidationResult Validate(QuestionData question)
        {
            return ValidateNormalized(Normalize(question));
        }

        public QuestionNormalizationResult ValidateAndNormalize(QuestionData question)
        {
            var normalized = Normalize(question);
            return new QuestionNormalizationResult(normalized, ValidateNormalized(normalized));
        }

        public QuestionData Normalize(QuestionData question)
        {
            if (question == null) return null;
            var options = question.Options == null ? null : new string[question.Options.Length];
            if (options != null)
            {
                for (var index = 0; index < options.Length; index++)
                {
                    options[index] = question.Options[index]?.Trim();
                }
            }

            return new QuestionData
            {
                Id = question.Id?.Trim(),
                Prompt = question.Prompt?.Trim(),
                TargetKana = question.TargetKana?.Trim(),
                CorrectAnswer = question.CorrectAnswer?.Trim(),
                Options = options,
                AudioKey = question.AudioKey?.Trim(),
                Explanation = question.Explanation?.Trim(),
                MaxAttemptsBeforeAssist = question.MaxAttemptsBeforeAssist
            };
        }

        private static QuestionValidationResult ValidateNormalized(QuestionData question)
        {
            var errors = new List<string>();
            if (question == null)
            {
                errors.Add("Question data is required.");
                return new QuestionValidationResult(errors);
            }

            if (string.IsNullOrWhiteSpace(question.Id))
            {
                errors.Add("Question ID is required.");
            }

            if (string.IsNullOrWhiteSpace(question.Prompt))
            {
                errors.Add("Question prompt is required.");
            }

            if (string.IsNullOrWhiteSpace(question.TargetKana))
            {
                errors.Add("Target kana is required.");
            }

            if (string.IsNullOrWhiteSpace(question.CorrectAnswer))
            {
                errors.Add("Correct answer is required.");
            }

            ValidateOptions(question, errors);

            if (string.IsNullOrWhiteSpace(question.AudioKey))
            {
                errors.Add("Audio key is required.");
            }

            if (question.MaxAttemptsBeforeAssist <= 0)
            {
                errors.Add("Max attempts before assist must be greater than zero.");
            }

            return new QuestionValidationResult(errors);
        }

        private static void ValidateOptions(QuestionData question, List<string> errors)
        {
            if (question.Options == null || question.Options.Length < 2 || question.Options.Length > 4)
            {
                errors.Add("Questions require between two and four options.");
                return;
            }

            var seenOptions = new HashSet<string>(StringComparer.Ordinal);
            var optionsAreUniqueAndNonEmpty = true;
            for (var index = 0; index < question.Options.Length; index++)
            {
                var option = question.Options[index];
                if (string.IsNullOrWhiteSpace(option) || !seenOptions.Add(option))
                {
                    optionsAreUniqueAndNonEmpty = false;
                }
            }

            if (!optionsAreUniqueAndNonEmpty)
            {
                errors.Add("Options must be unique and non-empty.");
            }

            if (!string.IsNullOrWhiteSpace(question.CorrectAnswer)
                && !seenOptions.Contains(question.CorrectAnswer))
            {
                errors.Add("Options must include the correct answer.");
            }
        }
    }

    public sealed class QuestionNormalizationResult
    {
        public QuestionNormalizationResult(QuestionData question, QuestionValidationResult validation)
        {
            Question = question;
            Validation = validation ?? throw new ArgumentNullException(nameof(validation));
        }

        public QuestionData Question { get; }
        public QuestionValidationResult Validation { get; }
    }
}
