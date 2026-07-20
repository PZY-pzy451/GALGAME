using UnityEngine;

namespace GojuonIsekai.Core
{
    /// <summary>Creates exactly one runtime application controller from any playable scene.</summary>
    public static class RuntimeBootstrap
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
        internal static void EnsureInitialized()
        {
            var controllers = Object.FindObjectsOfType<PrototypeAppController>(true);
            if (controllers.Length == 0)
            {
                var host = new GameObject("[Runtime] Gojuon Isekai Prototype");
                Object.DontDestroyOnLoad(host);
                host.AddComponent<PrototypeAppController>();
                return;
            }

            var keeper = controllers[0];
            for (var index = 1; index < controllers.Length; index++)
            {
                var candidate = controllers[index];
                var keeperHasCanvas = keeper.transform.Find("PrototypeCanvas") != null;
                var candidateHasCanvas = candidate.transform.Find("PrototypeCanvas") != null;
                if ((!keeperHasCanvas && candidateHasCanvas)
                    || (keeperHasCanvas == candidateHasCanvas && candidate.GetInstanceID() < keeper.GetInstanceID()))
                {
                    keeper = candidate;
                }
            }

            Object.DontDestroyOnLoad(keeper.gameObject);
            foreach (var controller in controllers)
            {
                if (controller != keeper) Object.Destroy(controller.gameObject);
            }
        }
    }
}
