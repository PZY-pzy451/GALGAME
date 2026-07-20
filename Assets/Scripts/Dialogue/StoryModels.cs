using System;

namespace GojuonIsekai.Dialogue
{
    [Serializable]
    public sealed class StoryData
    {
        public string startNodeId;
        public int estimatedBattleSeconds;
        public StoryNode[] nodes;
    }

    [Serializable]
    public sealed class StoryNode
    {
        public string id;
        public string speaker;
        public string text;
        public string backgroundId;
        public string characterId;
        public string trigger;
        public string audioKey;
        public string nextNodeId;
        public StoryChoice[] choices;
        public int estimatedReadSeconds;
        public bool pacingBreak;
    }

    [Serializable]
    public sealed class StoryChoice
    {
        public string id;
        public string text;
        public string nextNodeId;
        public string expressionTendency;
    }
}
