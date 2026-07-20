using NUnit.Framework;
using GojuonIsekai.Dialogue;

namespace GojuonIsekai.Tests
{
    public sealed class StoryResultTests
    {
        [TestCase(ExpressionPath.Quiet, "forest_listen")]
        [TestCase(ExpressionPath.Curious, "forest_question")]
        [TestCase(ExpressionPath.Courageous, "forest_speak")]
        public void ResolveExpression_ReturnsTheDeterministicNodeForEveryExpressionPath(
            ExpressionPath path,
            string expectedNodeId)
        {
            var result = new StoryFlow().ResolveExpression(path);

            Assert.That(result.NextNodeId, Is.EqualTo(expectedNodeId));
            Assert.That(result.Path, Is.EqualTo(path));
        }

        [TestCase(ExpressionPath.Quiet)]
        [TestCase(ExpressionPath.Curious)]
        [TestCase(ExpressionPath.Courageous)]
        public void CanReachTutorialBattle_IsTrueForEveryExpressionPath(ExpressionPath path)
        {
            var flow = new StoryFlow();

            Assert.That(flow.CanReachTutorialBattle(path), Is.True);
        }
    }
}
