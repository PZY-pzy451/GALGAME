namespace GojuonIsekai.Core
{
    public static class CompletionSummary
    {
        public static string Resolve(bool hadWrongAnswer, bool assistUsed)
        {
            if (assistUsed)
            {
                return "你认真听过，也愿意重新尝试。\n这同样是声音留下来的方式。";
            }

            return hadWrongAnswer
                ? "声音并不要求第一次就完美。\n你愿意再说一次，它就会再次回应。"
                : "你第一次开口，声音就找到了方向。";
        }
    }
}
