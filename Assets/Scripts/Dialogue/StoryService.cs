using System;
using System.Collections.Generic;
using UnityEngine;

namespace GojuonIsekai.Dialogue
{
    public sealed class StoryParseResult
    {
        public StoryParseResult(StoryService service, IReadOnlyList<string> errors)
        {
            Service = service ?? throw new ArgumentNullException(nameof(service));
            Errors = errors ?? throw new ArgumentNullException(nameof(errors));
        }

        public StoryService Service { get; }

        public IReadOnlyList<string> Errors { get; }

        public bool IsValid => Errors.Count == 0;
    }

    /// <summary>Loads and traverses the local, data-driven prototype story graph.</summary>
    public sealed class StoryService
    {
        public const string PrototypeStoryResourcePath = "Data/PrototypeStory";

        private readonly Dictionary<string, StoryNode> nodesById;

        private StoryService(StoryData data)
        {
            Data = data ?? new StoryData { nodes = new StoryNode[0] };
            nodesById = new Dictionary<string, StoryNode>(StringComparer.Ordinal);
            if (Data.nodes == null)
            {
                return;
            }

            foreach (var node in Data.nodes)
            {
                if (node != null && !string.IsNullOrWhiteSpace(node.id) && !nodesById.ContainsKey(node.id))
                {
                    nodesById.Add(node.id, node);
                }
            }
        }

        public StoryData Data { get; }

        public StoryNode GetNode(string nodeId)
        {
            StoryNode node;
            return !string.IsNullOrWhiteSpace(nodeId) && nodesById.TryGetValue(nodeId, out node) ? node : null;
        }

        public bool CanReach(string originNodeId, string destinationNodeId)
        {
            if (string.IsNullOrWhiteSpace(originNodeId) || string.IsNullOrWhiteSpace(destinationNodeId))
            {
                return false;
            }

            var pending = new Queue<string>();
            var visited = new HashSet<string>(StringComparer.Ordinal);
            pending.Enqueue(originNodeId);
            while (pending.Count > 0)
            {
                var currentId = pending.Dequeue();
                if (!visited.Add(currentId))
                {
                    continue;
                }

                if (string.Equals(currentId, destinationNodeId, StringComparison.Ordinal))
                {
                    return true;
                }

                var node = GetNode(currentId);
                if (node == null)
                {
                    continue;
                }

                EnqueueTarget(node.nextNodeId, pending, visited);
                if (node.choices == null)
                {
                    continue;
                }

                foreach (var choice in node.choices)
                {
                    if (choice != null)
                    {
                        EnqueueTarget(choice.nextNodeId, pending, visited);
                    }
                }
            }

            return false;
        }

        public static StoryParseResult LoadPrototype()
        {
            var storyAsset = Resources.Load<TextAsset>(PrototypeStoryResourcePath);
            if (storyAsset == null)
            {
                const string error = "Story data resource 'Data/PrototypeStory' was not found.";
                Debug.LogError(error);
                return CreateInvalidResult(error);
            }

            return Parse(storyAsset.text);
        }

        public static StoryParseResult Parse(string json)
        {
            if (string.IsNullOrWhiteSpace(json))
            {
                return CreateInvalidResult("Prototype story JSON is empty.");
            }

            try
            {
                var data = JsonUtility.FromJson<StoryData>(json);
                if (data == null)
                {
                    return CreateInvalidResult("Prototype story JSON produced no story data.");
                }

                var candidateService = new StoryService(data);
                var errors = Validate(data, candidateService);
                return errors.Count == 0
                    ? new StoryParseResult(candidateService, errors)
                    : new StoryParseResult(CreateEmptyService(), errors);
            }
            catch (Exception exception)
            {
                var error = "Prototype story JSON could not be parsed: " + exception.Message;
                Debug.LogError(error);
                return CreateInvalidResult(error);
            }
        }

        private static List<string> Validate(StoryData data, StoryService service)
        {
            var errors = new List<string>();
            if (data.nodes == null || data.nodes.Length == 0)
            {
                errors.Add("Prototype story has no nodes.");
                return errors;
            }

            var ids = new HashSet<string>(StringComparer.Ordinal);
            foreach (var node in data.nodes)
            {
                if (node == null)
                {
                    errors.Add("Prototype story contains a null node.");
                    continue;
                }

                if (string.IsNullOrWhiteSpace(node.id))
                {
                    errors.Add("Story node ID is required.");
                    continue;
                }

                if (!ids.Add(node.id))
                {
                    errors.Add("Story node ID '" + node.id + "' is duplicated.");
                }

                ValidateRequiredNodeField(node, node.speaker, "speaker", errors);
                ValidateRequiredNodeField(node, node.text, "text", errors);
                ValidateRequiredNodeField(node, node.backgroundId, "backgroundId", errors);
                ValidateRequiredNodeField(node, node.characterId, "characterId", errors);
            }

            if (string.IsNullOrWhiteSpace(data.startNodeId) || service.GetNode(data.startNodeId) == null)
            {
                errors.Add("Story start node '" + (data.startNodeId ?? string.Empty) + "' does not exist.");
            }

            foreach (var node in data.nodes)
            {
                if (node == null || string.IsNullOrWhiteSpace(node.id))
                {
                    continue;
                }

                ValidateTarget(node.id, "next", node.nextNodeId, service, errors);
                if (node.choices == null)
                {
                    continue;
                }

                foreach (var choice in node.choices)
                {
                    if (choice == null || string.IsNullOrWhiteSpace(choice.id))
                    {
                        errors.Add("Story node '" + node.id + "' has a choice without an ID.");
                        continue;
                    }

                    if (string.IsNullOrWhiteSpace(choice.text))
                    {
                        errors.Add("Story node '" + node.id + "' choice '" + choice.id + "' has no text.");
                    }

                    if (string.IsNullOrWhiteSpace(choice.nextNodeId) || service.GetNode(choice.nextNodeId) == null)
                    {
                        errors.Add("Story node '" + node.id + "' choice '" + choice.id + "' targets missing node '" + (choice.nextNodeId ?? string.Empty) + "'.");
                    }
                }
            }

            return errors;
        }

        private static void ValidateRequiredNodeField(StoryNode node, string value, string fieldName, List<string> errors)
        {
            if (string.IsNullOrWhiteSpace(value))
            {
                errors.Add("Story node '" + node.id + "' requires " + fieldName + ".");
            }
        }

        private static void ValidateTarget(string sourceId, string label, string targetId, StoryService service, List<string> errors)
        {
            if (!string.IsNullOrWhiteSpace(targetId) && service.GetNode(targetId) == null)
            {
                errors.Add("Story node '" + sourceId + "' " + label + " targets missing node '" + targetId + "'.");
            }
        }

        private static void EnqueueTarget(string targetId, Queue<string> pending, HashSet<string> visited)
        {
            if (!string.IsNullOrWhiteSpace(targetId) && !visited.Contains(targetId))
            {
                pending.Enqueue(targetId);
            }
        }

        private static StoryParseResult CreateInvalidResult(string error)
        {
            return new StoryParseResult(CreateEmptyService(), new[] { error });
        }

        private static StoryService CreateEmptyService()
        {
            return new StoryService(new StoryData { nodes = new StoryNode[0] });
        }
    }
}
