using System;
using System.Collections.Generic;

namespace GojuonIsekai.Battle
{
    public sealed class QuestionShuffler
    {
        public IReadOnlyList<string> ShuffleOptions(QuestionData question, Random random)
        {
            if (question == null)
            {
                throw new ArgumentNullException(nameof(question));
            }

            if (question.Options == null)
            {
                throw new ArgumentException("Question options are required.", nameof(question));
            }

            if (random == null)
            {
                throw new ArgumentNullException(nameof(random));
            }

            var shuffled = (string[])question.Options.Clone();
            for (var index = shuffled.Length - 1; index > 0; index--)
            {
                var swapIndex = random.Next(index + 1);
                var option = shuffled[index];
                shuffled[index] = shuffled[swapIndex];
                shuffled[swapIndex] = option;
            }

            return shuffled;
        }
    }
}
