using NUnit.Framework;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Battle;
using System.IO;
using System.Text;
using UnityEngine;
using System.Collections.Generic;

namespace GojuonIsekai.Tests
{
    public sealed class StoryDataTests
    {
        private static readonly string[] RequiredNodeIds =
        {
            "prologue_start", "classroom_reading", "classroom_choice", "after_school", "old_library", "blank_book",
            "first_kana_a", "fall_into_world", "silent_forest", "meet_marumaru", "meet_kitsune", "safe_listening",
            "tutorial_battle", "battle_result", "sound_restored", "prototype_complete"
        };

        [Test]
        public void Parse_ValidGraphWithChoiceAndBattleExit_IsReachable()
        {
            const string json = "{\"startNodeId\":\"prologue_start\",\"nodes\":[{\"id\":\"prologue_start\",\"speaker\":\"澪\",\"text\":\"……\",\"backgroundId\":\"classroom\",\"characterId\":\"mio\",\"trigger\":\"\",\"nextNodeId\":\"classroom_choice\",\"choices\":[]},{\"id\":\"classroom_choice\",\"speaker\":\"澪\",\"text\":\"怎么办？\",\"backgroundId\":\"classroom\",\"characterId\":\"mio\",\"trigger\":\"expression_choice\",\"nextNodeId\":\"\",\"choices\":[{\"id\":\"try_again\",\"text\":\"再试一次\",\"nextNodeId\":\"forest_listen\",\"expressionTendency\":\"Courage\"},{\"id\":\"apologize\",\"text\":\"向老师道歉\",\"nextNodeId\":\"forest_question\",\"expressionTendency\":\"Empathy\"},{\"id\":\"pretend_ill\",\"text\":\"假装身体不舒服\",\"nextNodeId\":\"forest_speak\",\"expressionTendency\":\"Avoidance\"}]},{\"id\":\"forest_listen\",\"speaker\":\"狐音\",\"text\":\"听。\",\"backgroundId\":\"forest\",\"characterId\":\"kitsune\",\"trigger\":\"\",\"nextNodeId\":\"tutorial_battle\",\"choices\":[]},{\"id\":\"forest_question\",\"speaker\":\"狐音\",\"text\":\"听。\",\"backgroundId\":\"forest\",\"characterId\":\"kitsune\",\"trigger\":\"\",\"nextNodeId\":\"tutorial_battle\",\"choices\":[]},{\"id\":\"forest_speak\",\"speaker\":\"狐音\",\"text\":\"听。\",\"backgroundId\":\"forest\",\"characterId\":\"kitsune\",\"trigger\":\"\",\"nextNodeId\":\"tutorial_battle\",\"choices\":[]},{\"id\":\"tutorial_battle\",\"speaker\":\"狐音\",\"text\":\"准备。\",\"backgroundId\":\"forest\",\"characterId\":\"kitsune\",\"trigger\":\"tutorial_battle\",\"nextNodeId\":\"battle_result\",\"choices\":[]},{\"id\":\"battle_result\",\"speaker\":\"澪\",\"text\":\"成功了。\",\"backgroundId\":\"forest\",\"characterId\":\"mio\",\"trigger\":\"\",\"nextNodeId\":\"prototype_complete\",\"choices\":[]},{\"id\":\"prototype_complete\",\"speaker\":\"澪\",\"text\":\"继续吧。\",\"backgroundId\":\"forest\",\"characterId\":\"mio\",\"trigger\":\"complete\",\"nextNodeId\":\"\",\"choices\":[]}]}";

            var result = StoryService.Parse(json);

            Assert.That(result.IsValid, Is.True, string.Join("\n", result.Errors));
            Assert.That(result.Service.CanReach("classroom_choice", "tutorial_battle"), Is.True);
            Assert.That(result.Service.CanReach("tutorial_battle", "prototype_complete"), Is.True);
            Assert.That(result.Service.GetNode("classroom_choice").choices, Has.Length.EqualTo(3));
        }

        [Test]
        public void Parse_MissingChoiceTarget_ReportsTheSourceNodeAndTargetId()
        {
            const string json = "{\"startNodeId\":\"prologue_start\",\"nodes\":[{\"id\":\"prologue_start\",\"speaker\":\"澪\",\"text\":\"……\",\"backgroundId\":\"classroom\",\"characterId\":\"mio\",\"trigger\":\"\",\"nextNodeId\":\"\",\"choices\":[{\"id\":\"missing\",\"text\":\"继续\",\"nextNodeId\":\"not_found\",\"expressionTendency\":\"Neutral\"}]}]}";

            var result = StoryService.Parse(json);

            Assert.That(result.IsValid, Is.False);
            Assert.That(result.Errors, Does.Contain("Story node 'prologue_start' choice 'missing' targets missing node 'not_found'."));
            Assert.That(result.Service.GetNode("prologue_start"), Is.Null);
            Assert.That(result.Service.CanReach("prologue_start", "not_found"), Is.False);
        }

        [Test]
        public void Parse_SemanticallyInvalidGraphs_ReturnNonTraversableEmptyFallbacks()
        {
            var invalidGraphs = new[]
            {
                "{\"startNodeId\":\"missing_start\",\"nodes\":[" + ValidNodeJson("present", "") + "]}",
                "{\"startNodeId\":\"duplicate\",\"nodes\":[" + ValidNodeJson("duplicate", "") + "," + ValidNodeJson("duplicate", "") + "]}",
                "{\"startNodeId\":\"source\",\"nodes\":[" + ValidNodeJson("source", "missing_target") + "]}"
            };

            foreach (var json in invalidGraphs)
            {
                var result = StoryService.Parse(json);

                Assert.That(result.IsValid, Is.False, json);
                Assert.That(result.Service.GetNode("present"), Is.Null, json);
                Assert.That(result.Service.GetNode("duplicate"), Is.Null, json);
                Assert.That(result.Service.GetNode("source"), Is.Null, json);
                Assert.That(result.Service.CanReach("source", "missing_target"), Is.False, json);
            }
        }

        [Test]
        public void PrototypeStory_ContainsTheCompleteConvergentTutorialGraph()
        {
            var storyPath = Path.Combine(Application.dataPath, "Resources", "Data", "PrototypeStory.json");

            Assert.That(File.Exists(storyPath), Is.True, "Canonical story JSON must be present in Resources/Data.");
            var result = StoryService.Parse(File.ReadAllText(storyPath, new UTF8Encoding(false)));

            Assert.That(result.IsValid, Is.True, string.Join("\n", result.Errors));
            foreach (var nodeId in RequiredNodeIds)
            {
                var node = result.Service.GetNode(nodeId);
                Assert.That(node, Is.Not.Null, nodeId);
                Assert.That(node.text.Length, Is.LessThanOrEqualTo(160), nodeId + " must avoid a long lore dump.");
            }

            var choiceNode = result.Service.GetNode("classroom_choice");
            Assert.That(choiceNode.choices, Has.Length.EqualTo(3));
            Assert.That(choiceNode.choices[0].text, Is.EqualTo("再试一次"));
            Assert.That(choiceNode.choices[1].text, Is.EqualTo("向老师道歉"));
            Assert.That(choiceNode.choices[2].text, Is.EqualTo("假装身体不舒服"));
            foreach (var choice in choiceNode.choices)
            {
                Assert.That(
                    result.Service.CanReach(choice.nextNodeId, "tutorial_battle"),
                    Is.True,
                    "Choice '" + choice.id + "' must individually reach tutorial_battle.");
            }

            Assert.That(result.Service.CanReach("tutorial_battle", "prototype_complete"), Is.True);
        }

        [Test]
        public void PrototypeStory_PacingSupportsAnEightToTwelveMinuteUnguidedSession()
        {
            var storyPath = Path.Combine(Application.dataPath, "Resources", "Data", "PrototypeStory.json");
            var result = StoryService.Parse(File.ReadAllText(storyPath, new UTF8Encoding(false)));
            var data = result.Service.Data;

            Assert.That(result.IsValid, Is.True, string.Join("\n", result.Errors));
            Assert.That(data.nodes, Has.Length.GreaterThanOrEqualTo(32), "Sixteen one-line nodes are too short for the target session.");
            Assert.That(data.estimatedBattleSeconds, Is.InRange(120, 360));

            var path = FollowFirstChoicePath(result.Service);
            var totalSeconds = data.estimatedBattleSeconds;
            var secondsToChoice = 0;
            var secondsToFirstKana = 0;
            var secondsToBattle = 0;
            var sawChoice = false;
            var sawFirstKana = false;
            var sawBattle = false;
            var consecutiveDialogue = 0;
            foreach (var node in path)
            {
                Assert.That(node.text.Length, Is.LessThanOrEqualTo(100), node.id + " must be a short dialogue beat.");
                Assert.That(node.estimatedReadSeconds, Is.InRange(3, 24), node.id);
                totalSeconds += node.estimatedReadSeconds;
                if (!sawChoice) secondsToChoice += node.estimatedReadSeconds;
                if (!sawFirstKana) secondsToFirstKana += node.estimatedReadSeconds;
                if (!sawBattle) secondsToBattle += node.estimatedReadSeconds;
                sawChoice |= node.id == "classroom_choice";
                sawFirstKana |= node.id == "first_kana_a";
                sawBattle |= node.id == "tutorial_battle";

                consecutiveDialogue = node.pacingBreak ? 0 : consecutiveDialogue + 1;
                Assert.That(consecutiveDialogue, Is.LessThanOrEqualTo(12), node.id + " exceeds the continuous-dialogue limit.");
            }

            Assert.That(secondsToChoice, Is.LessThanOrEqualTo(45));
            Assert.That(secondsToFirstKana, Is.LessThanOrEqualTo(240));
            Assert.That(secondsToBattle, Is.LessThanOrEqualTo(360), "The first tutorial battle must begin within six minutes.");
            Assert.That(totalSeconds, Is.InRange(480, 720));
        }

        [Test]
        public void PrototypeQuestions_ContainTwoValidatedUnicodeTutorialRecords()
        {
            var questionsPath = Path.Combine(Application.dataPath, "Resources", "Data", "PrototypeQuestions.json");

            Assert.That(File.Exists(questionsPath), Is.True, "Canonical question JSON must be present in Resources/Data.");
            var data = JsonUtility.FromJson<PrototypeQuestionFile>(File.ReadAllText(questionsPath, new UTF8Encoding(false)));

            Assert.That(data, Is.Not.Null);
            Assert.That(data.questions, Has.Length.EqualTo(2));
            Assert.That(data.questions[0].Id, Is.EqualTo("tutorial_a_001"));
            Assert.That(data.questions[1].Id, Is.EqualTo("tutorial_a_002"));
            foreach (var question in data.questions)
            {
                Assert.That(question.CorrectAnswer, Is.EqualTo("あ"));
                Assert.That(question.AudioKey, Is.EqualTo("vocab_a_normal"));
                Assert.That(new QuestionValidator().Validate(question).IsValid, Is.True, question.Id);
            }
        }

        [System.Serializable]
        private sealed class PrototypeQuestionFile
        {
            public QuestionData[] questions;
        }

        private static string ValidNodeJson(string id, string nextNodeId)
        {
            return "{\"id\":\"" + id + "\",\"speaker\":\"澪\",\"text\":\"……\",\"backgroundId\":\"classroom\",\"characterId\":\"mio\",\"trigger\":\"\",\"nextNodeId\":\"" + nextNodeId + "\",\"choices\":[]}";
        }

        private static List<StoryNode> FollowFirstChoicePath(StoryService service)
        {
            var path = new List<StoryNode>();
            var visited = new HashSet<string>();
            var node = service.GetNode(service.Data.startNodeId);
            while (node != null && visited.Add(node.id))
            {
                path.Add(node);
                var next = node.choices != null && node.choices.Length > 0
                    ? node.choices[0].nextNodeId
                    : node.nextNodeId;
                node = service.GetNode(next);
            }

            return path;
        }
    }
}
