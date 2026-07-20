using System;
using System.Collections.Generic;

namespace GojuonIsekai.Dialogue
{
    public enum ExpressionPath
    {
        Quiet,
        Curious,
        Courageous
    }

    public sealed class StoryResult
    {
        public StoryResult(ExpressionPath path, string nextNodeId)
        {
            Path = path;
            NextNodeId = nextNodeId;
        }

        public ExpressionPath Path { get; }

        public string NextNodeId { get; }
    }

    public sealed class StoryFlow
    {
        private const string TutorialBattleNodeId = "tutorial_battle";

        private static readonly IReadOnlyDictionary<ExpressionPath, string> ExpressionNodes =
            new Dictionary<ExpressionPath, string>
            {
                { ExpressionPath.Quiet, "forest_listen" },
                { ExpressionPath.Curious, "forest_question" },
                { ExpressionPath.Courageous, "forest_speak" }
            };

        private static readonly IReadOnlyDictionary<string, string> NextNodes =
            new Dictionary<string, string>(StringComparer.Ordinal)
            {
                { "forest_listen", TutorialBattleNodeId },
                { "forest_question", TutorialBattleNodeId },
                { "forest_speak", TutorialBattleNodeId }
            };

        public StoryResult ResolveExpression(ExpressionPath path)
        {
            string nextNodeId;
            if (!ExpressionNodes.TryGetValue(path, out nextNodeId))
            {
                throw new ArgumentOutOfRangeException(nameof(path), path, "Unknown expression path.");
            }

            return new StoryResult(path, nextNodeId);
        }

        public bool CanReachTutorialBattle(ExpressionPath path)
        {
            return IsReachable(ResolveExpression(path).NextNodeId, TutorialBattleNodeId);
        }

        public bool IsReachable(string originNodeId, string destinationNodeId)
        {
            if (string.IsNullOrWhiteSpace(originNodeId))
            {
                throw new ArgumentException("Origin node ID is required.", nameof(originNodeId));
            }

            if (string.IsNullOrWhiteSpace(destinationNodeId))
            {
                throw new ArgumentException("Destination node ID is required.", nameof(destinationNodeId));
            }

            var visitedNodes = new HashSet<string>(StringComparer.Ordinal);
            var currentNodeId = originNodeId;
            while (visitedNodes.Add(currentNodeId))
            {
                if (string.Equals(currentNodeId, destinationNodeId, StringComparison.Ordinal))
                {
                    return true;
                }

                string nextNodeId;
                if (!NextNodes.TryGetValue(currentNodeId, out nextNodeId))
                {
                    return false;
                }

                currentNodeId = nextNodeId;
            }

            return false;
        }
    }
}
