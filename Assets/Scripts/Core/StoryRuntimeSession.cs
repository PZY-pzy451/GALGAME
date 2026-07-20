using System;
using System.Linq;
using GojuonIsekai.Dialogue;

namespace GojuonIsekai.Core
{
    /// <summary>Owns data-driven story and expression progression independently of presentation.</summary>
    public sealed class StoryRuntimeSession
    {
        private readonly StoryService story;

        public StoryRuntimeSession(StoryService storyService)
        {
            story = storyService ?? throw new ArgumentNullException(nameof(storyService));
        }

        public StoryNode CurrentNode { get; private set; }
        public ExpressionTendency ExpressionTendency { get; private set; } = ExpressionTendency.Neutral;

        public StoryNode Start(string nodeId = null, ExpressionTendency tendency = ExpressionTendency.Neutral)
        {
            ExpressionTendency = tendency;
            return MoveTo(string.IsNullOrWhiteSpace(nodeId) ? story.Data.startNodeId : nodeId);
        }

        public StoryNode Advance()
        {
            if (CurrentNode == null || (CurrentNode.choices != null && CurrentNode.choices.Length > 0)) return CurrentNode;
            return string.IsNullOrWhiteSpace(CurrentNode.nextNodeId) ? CurrentNode : MoveTo(CurrentNode.nextNodeId);
        }

        public StoryNode SelectChoice(string choiceId)
        {
            if (CurrentNode?.choices == null) throw new InvalidOperationException("The current story node has no choices.");
            var choice = CurrentNode.choices.FirstOrDefault(item => item != null && item.id == choiceId);
            if (choice == null) throw new ArgumentException("Choice '" + choiceId + "' is not available at node '" + CurrentNode.id + "'.", nameof(choiceId));
            ExpressionTendency = ParseTendency(choice.expressionTendency);
            return MoveTo(choice.nextNodeId);
        }

        private StoryNode MoveTo(string nodeId)
        {
            var node = story.GetNode(nodeId);
            if (node == null) throw new InvalidOperationException("Story node '" + nodeId + "' is unavailable.");
            CurrentNode = node;
            return node;
        }

        private static ExpressionTendency ParseTendency(string value)
        {
            switch (value)
            {
                case "Courage": return ExpressionTendency.Courage;
                case "Empathy": return ExpressionTendency.Empathy;
                case "Avoidance": return ExpressionTendency.Avoidance;
                default: return ExpressionTendency.Neutral;
            }
        }
    }
}
