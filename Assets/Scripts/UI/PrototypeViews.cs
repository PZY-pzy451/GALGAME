using System;
using System.Collections;
using System.Collections.Generic;
using GojuonIsekai.Core;
using GojuonIsekai.Dialogue;
using GojuonIsekai.Settings;
using UnityEngine;
using UnityEngine.UI;

namespace GojuonIsekai.UI
{
    public abstract class PrototypeView : MonoBehaviour
    {
        public void SetVisible(bool visible)
        {
            gameObject.SetActive(visible);
        }
    }

    public sealed class MainMenuView : PrototypeView
    {
        public event Action NewGameRequested;
        public event Action ContinueRequested;
        public event Action SettingsRequested;
        public event Action ClearSaveRequested;

        private Button continueButton;
        private GameObject confirmationPanel;
        private Text confirmationText;
        private Action pendingConfirmation;
        private bool hasSave;

        public void Build()
        {
            RuntimeUiFactory.CreatePanel(transform, "MenuBackground", PrototypeTheme.DeepInk, Vector2.zero, Vector2.one);
            var title = RuntimeUiFactory.CreateText(transform, "Title", "五十音异世界：失落的声音", 62, PrototypeTheme.Paper);
            SetAnchors(title.rectTransform, new Vector2(0.12f, 0.76f), new Vector2(0.88f, 0.94f));
            var subtitle = RuntimeUiFactory.CreateText(transform, "Subtitle", "害怕也没关系，先听见第一声。", 30, PrototypeTheme.SoftGold);
            SetAnchors(subtitle.rectTransform, new Vector2(0.2f, 0.68f), new Vector2(0.8f, 0.77f));

            var menu = RuntimeUiFactory.CreateVerticalGroup(transform, "MenuButtons", 18f);
            SetAnchors(menu, new Vector2(0.35f, 0.23f), new Vector2(0.65f, 0.64f));
            RuntimeUiFactory.CreateButton(menu, "NewGameButton", "新游戏", RequestNewGame);
            continueButton = RuntimeUiFactory.CreateButton(menu, "ContinueButton", "继续游戏", () => ContinueRequested?.Invoke());
            RuntimeUiFactory.CreateButton(menu, "SettingsButton", "设置", () => SettingsRequested?.Invoke(), PrototypeTheme.Ink);
            RuntimeUiFactory.CreateButton(menu, "ClearSaveButton", "清除存档", RequestClearSave, PrototypeTheme.Ink);

            var footer = RuntimeUiFactory.CreateText(transform, "CompanyFooter", "沧州旅者教育科技有限公司   ·   版本 0.2", 22, new Color(PrototypeTheme.Paper.r, PrototypeTheme.Paper.g, PrototypeTheme.Paper.b, 0.72f));
            SetAnchors(footer.rectTransform, new Vector2(0.12f, 0.04f), new Vector2(0.88f, 0.12f));
            BuildConfirmation();
        }

        public void Show(bool validSave)
        {
            hasSave = validSave;
            continueButton.interactable = validSave;
            HideConfirmation();
            SetVisible(true);
        }

        private void RequestNewGame()
        {
            if (hasSave)
            {
                ShowConfirmation("已有存档。要覆盖并开始新游戏吗？", () => NewGameRequested?.Invoke());
                return;
            }

            NewGameRequested?.Invoke();
        }

        private void RequestClearSave()
        {
            if (!hasSave)
            {
                return;
            }

            ShowConfirmation("确定清除当前存档吗？此操作无法撤销。", () => ClearSaveRequested?.Invoke());
        }

        private void BuildConfirmation()
        {
            confirmationPanel = RuntimeUiFactory.CreatePanel(transform, "ConfirmationDialog", new Color(0.03f, 0.05f, 0.08f, 0.96f), Vector2.zero, Vector2.one).gameObject;
            var card = RuntimeUiFactory.CreatePanel(confirmationPanel.transform, "ConfirmationCard", PrototypeTheme.Paper, new Vector2(0.27f, 0.32f), new Vector2(0.73f, 0.68f));
            confirmationText = RuntimeUiFactory.CreateText(card.transform, "Message", string.Empty, 30, PrototypeTheme.Ink);
            SetAnchors(confirmationText.rectTransform, new Vector2(0.08f, 0.42f), new Vector2(0.92f, 0.9f));
            var row = RuntimeUiFactory.CreateRect(card.transform, "Actions", new Vector2(0.1f, 0.1f), new Vector2(0.9f, 0.38f));
            var group = row.gameObject.AddComponent<HorizontalLayoutGroup>();
            group.spacing = 24f;
            group.childControlHeight = true;
            group.childControlWidth = true;
            group.childForceExpandWidth = true;
            RuntimeUiFactory.CreateButton(row, "CancelButton", "取消", HideConfirmation, PrototypeTheme.Ink);
            RuntimeUiFactory.CreateButton(row, "ConfirmButton", "确认", Confirm);
            confirmationPanel.SetActive(false);
        }

        private void ShowConfirmation(string message, Action action)
        {
            pendingConfirmation = action;
            confirmationText.text = message;
            confirmationPanel.SetActive(true);
            confirmationPanel.transform.SetAsLastSibling();
        }

        private void Confirm()
        {
            var action = pendingConfirmation;
            HideConfirmation();
            action?.Invoke();
        }

        private void HideConfirmation()
        {
            pendingConfirmation = null;
            if (confirmationPanel != null)
            {
                confirmationPanel.SetActive(false);
            }
        }

        private static void SetAnchors(RectTransform rect, Vector2 min, Vector2 max)
        {
            rect.anchorMin = min;
            rect.anchorMax = max;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }
    }

    public sealed class StoryView : PrototypeView
    {
        public event Action AdvanceRequested;
        public event Action<StoryChoice> ChoiceSelected;
        public event Action ReturnMenuRequested;

        private Image background;
        private Text backgroundLabel;
        private Image character;
        private Text characterLabel;
        private Text effectLabel;
        private Text speakerText;
        private Text bodyText;
        private Text continueIndicator;
        private RectTransform choiceContainer;
        private Text autosaveIndicator;
        private Image fadeOverlay;
        private Coroutine typingRoutine;
        private Coroutine fadeRoutine;
        private string fullText;
        private StoryChoice[] currentChoices;
        private bool typing;
        private bool choiceLocked;

        public void Build()
        {
            background = RuntimeUiFactory.CreatePanel(transform, "Background", PrototypeTheme.Ink, Vector2.zero, Vector2.one);
            backgroundLabel = RuntimeUiFactory.CreateText(background.transform, "BackgroundLabel", "PLACEHOLDER 背景", 26, new Color(1f, 1f, 1f, 0.42f), TextAnchor.UpperLeft);
            RuntimeUiFactory.SetOffsets(backgroundLabel.rectTransform, 28f, 28f, 28f, 28f);
            character = RuntimeUiFactory.CreatePanel(transform, "CharacterSilhouette", new Color(0.05f, 0.08f, 0.12f, 0.9f), new Vector2(0.08f, 0.22f), new Vector2(0.36f, 0.78f));
            characterLabel = RuntimeUiFactory.CreateText(character.transform, "CharacterLabel", "PLACEHOLDER · 白音澪", 30, PrototypeTheme.Paper);
            effectLabel = RuntimeUiFactory.CreateText(transform, "StagingEffect", string.Empty, 72, PrototypeTheme.SoftGold);
            SetAnchors(effectLabel.rectTransform, new Vector2(0.37f, 0.37f), new Vector2(0.82f, 0.83f));

            var top = RuntimeUiFactory.CreateRect(transform, "TopControls", new Vector2(0.02f, 0.88f), new Vector2(0.98f, 0.98f));
            var menuButton = RuntimeUiFactory.CreateButton(top, "ReturnMenuButton", "返回主菜单", () => ReturnMenuRequested?.Invoke(), PrototypeTheme.Ink);
            SetAnchors(menuButton.GetComponent<RectTransform>(), new Vector2(0f, 0f), new Vector2(0.16f, 1f));
            autosaveIndicator = RuntimeUiFactory.CreateText(top, "AutoSaveIndicator", string.Empty, 22, PrototypeTheme.Paper, TextAnchor.MiddleRight);
            SetAnchors(autosaveIndicator.rectTransform, new Vector2(0.68f, 0f), Vector2.one);

            var dialoguePanel = RuntimeUiFactory.CreatePanel(transform, "DialoguePanel", PrototypeTheme.PaperTranslucent, new Vector2(0.07f, 0.04f), new Vector2(0.93f, 0.34f));
            var dialogueButton = dialoguePanel.gameObject.AddComponent<Button>();
            dialogueButton.targetGraphic = dialoguePanel;
            dialogueButton.onClick.AddListener(OnDialogueClicked);
            speakerText = RuntimeUiFactory.CreateText(dialoguePanel.transform, "SpeakerName", string.Empty, 30, PrototypeTheme.Vermilion, TextAnchor.MiddleLeft);
            SetAnchors(speakerText.rectTransform, new Vector2(0.04f, 0.72f), new Vector2(0.4f, 0.96f));
            bodyText = RuntimeUiFactory.CreateText(dialoguePanel.transform, "DialogueText", string.Empty, 34, PrototypeTheme.Ink, TextAnchor.UpperLeft);
            SetAnchors(bodyText.rectTransform, new Vector2(0.04f, 0.12f), new Vector2(0.94f, 0.72f));
            continueIndicator = RuntimeUiFactory.CreateText(dialoguePanel.transform, "ContinueIndicator", "▼", 24, PrototypeTheme.Vermilion, TextAnchor.LowerRight);
            SetAnchors(continueIndicator.rectTransform, new Vector2(0.9f, 0.02f), new Vector2(0.97f, 0.18f));

            choiceContainer = RuntimeUiFactory.CreateVerticalGroup(transform, "ChoiceContainer", 12f);
            SetAnchors(choiceContainer, new Vector2(0.34f, 0.38f), new Vector2(0.78f, 0.72f));
            choiceContainer.gameObject.SetActive(false);
            fadeOverlay = RuntimeUiFactory.CreatePanel(transform, "FadeOverlay", PrototypeTheme.DeepInk, Vector2.zero, Vector2.one);
            fadeOverlay.raycastTarget = false;
        }

        public void ShowNode(StoryNode node, float textSpeed)
        {
            if (node == null)
            {
                return;
            }

            StopPresentationCoroutines();
            choiceLocked = false;
            speakerText.text = node.speaker;
            fullText = node.text ?? string.Empty;
            currentChoices = node.choices ?? new StoryChoice[0];
            bodyText.text = string.Empty;
            continueIndicator.gameObject.SetActive(false);
            choiceContainer.gameObject.SetActive(false);
            ClearChoices();
            ApplyStaging(node);
            typingRoutine = StartCoroutine(Typewriter(Mathf.Max(0.25f, textSpeed)));
            fadeRoutine = StartCoroutine(FadeIn());
        }

        public void ShowAutosave()
        {
            autosaveIndicator.text = "自动保存 ✓";
            CancelInvoke(nameof(HideAutosave));
            Invoke(nameof(HideAutosave), 1.5f);
        }

        private IEnumerator Typewriter(float speed)
        {
            typing = true;
            var shown = 0f;
            while (bodyText.text.Length < fullText.Length)
            {
                shown += Time.unscaledDeltaTime * 30f * speed;
                var count = Mathf.Min(fullText.Length, Mathf.FloorToInt(shown));
                bodyText.text = fullText.Substring(0, count);
                yield return null;
            }

            CompleteTyping();
        }

        private IEnumerator FadeIn()
        {
            fadeOverlay.gameObject.SetActive(true);
            var elapsed = 0f;
            while (elapsed < 0.28f)
            {
                elapsed += Time.unscaledDeltaTime;
                var color = fadeOverlay.color;
                color.a = 1f - PrototypeTheme.EaseOutCubic(elapsed / 0.28f);
                fadeOverlay.color = color;
                yield return null;
            }

            fadeOverlay.gameObject.SetActive(false);
            fadeRoutine = null;
        }

        private void OnDialogueClicked()
        {
            if (typing)
            {
                if (typingRoutine != null)
                {
                    StopCoroutine(typingRoutine);
                }

                CompleteTyping();
                return;
            }

            if (currentChoices.Length == 0)
            {
                AdvanceRequested?.Invoke();
            }
        }

        private void CompleteTyping()
        {
            typing = false;
            typingRoutine = null;
            bodyText.text = fullText;
            if (currentChoices.Length > 0)
            {
                BuildChoices();
            }
            else
            {
                continueIndicator.gameObject.SetActive(true);
            }
        }

        private void BuildChoices()
        {
            choiceContainer.gameObject.SetActive(true);
            foreach (var choice in currentChoices)
            {
                var captured = choice;
                RuntimeUiFactory.CreateButton(choiceContainer, "Choice_" + captured.id, captured.text, () => SelectChoice(captured), PrototypeTheme.Vermilion);
            }
        }

        private void SelectChoice(StoryChoice choice)
        {
            if (choiceLocked)
            {
                return;
            }

            choiceLocked = true;
            foreach (var button in choiceContainer.GetComponentsInChildren<Button>())
            {
                button.interactable = false;
            }

            ChoiceSelected?.Invoke(choice);
        }

        private void ApplyStaging(StoryNode node)
        {
            backgroundLabel.text = "PLACEHOLDER 背景：" + BackgroundName(node.backgroundId);
            background.color = node.backgroundId == "silent_forest" ? PrototypeTheme.Forest :
                node.backgroundId == "library" ? new Color32(67, 57, 58, 255) : new Color32(70, 91, 108, 255);
            characterLabel.text = "PLACEHOLDER · " + CharacterName(node.characterId);
            character.color = node.characterId == "marumaru" ? new Color32(103, 71, 52, 245) :
                node.characterId == "kitsune" ? new Color32(94, 62, 82, 245) : new Color32(28, 43, 62, 245);
            effectLabel.text = string.Empty;
            var trigger = node.trigger ?? string.Empty;
            if (trigger.Contains("white_book_page_fade"))
            {
                effectLabel.text = "PLACEHOLDER 白书\n微光正在聚拢";
            }
            else if (trigger.Contains("white_book_a_appear"))
            {
                effectLabel.text = "PLACEHOLDER 微光效果\nあ\n◯";
            }
            else if (trigger.Contains("mute_marumaru"))
            {
                effectLabel.text = "（　　　）\nPLACEHOLDER 空白气泡被吞走";
            }
            else if (trigger.Contains("kitsune_writes_a"))
            {
                effectLabel.text = "PLACEHOLDER 光尾书写效果\n光尾写下：あ";
            }
        }

        private void ClearChoices()
        {
            for (var i = choiceContainer.childCount - 1; i >= 0; i--)
            {
                Destroy(choiceContainer.GetChild(i).gameObject);
            }
        }

        private void HideAutosave()
        {
            autosaveIndicator.text = string.Empty;
        }

        private void StopPresentationCoroutines()
        {
            if (typingRoutine != null) StopCoroutine(typingRoutine);
            if (fadeRoutine != null) StopCoroutine(fadeRoutine);
            typingRoutine = null;
            fadeRoutine = null;
            typing = false;
        }

        private void OnDisable()
        {
            StopPresentationCoroutines();
            if (fadeOverlay != null) fadeOverlay.gameObject.SetActive(false);
        }

        private static string BackgroundName(string id)
        {
            switch (id)
            {
                case "classroom": return "教室";
                case "school_hall": return "放学后的走廊";
                case "library": return "旧图书馆";
                case "silent_forest": return "无声森林";
                default: return id ?? "未知";
            }
        }

        private static string CharacterName(string id)
        {
            switch (id)
            {
                case "mio": return "白音澪";
                case "kitsune": return "狐音";
                case "marumaru": return "丸丸";
                default: return id ?? "未知";
            }
        }

        private static void SetAnchors(RectTransform rect, Vector2 min, Vector2 max)
        {
            rect.anchorMin = min;
            rect.anchorMax = max;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }
    }

    public sealed class BattleView : PrototypeView
    {
        public event Action<bool> PlayAudioRequested;
        public event Action ConfirmListeningRequested;
        public event Action<string> AnswerSelected;
        public event Action ReplayRequested;
        public event Action ReturnMenuRequested;

        private Text promptText;
        private Text targetKana;
        private Text audioStatus;
        private Button confirmButton;
        private RectTransform options;
        private Text explanation;
        private Text assistIndicator;
        private Text effect;
        private RectTransform enemy;
        private RectTransform barrier;
        private RectTransform marumaru;
        private Vector2 effectOrigin;

        public Transform TargetKanaTransform => targetKana.transform;
        public Transform EnemyTransform => enemy;
        public Transform BarrierTransform => barrier;

        public void Build()
        {
            RuntimeUiFactory.CreatePanel(transform, "BattleBackground", PrototypeTheme.Forest, Vector2.zero, Vector2.one);
            var label = RuntimeUiFactory.CreateText(transform, "BattleBackgroundLabel", "PLACEHOLDER 背景：无声森林", 24, new Color(1f, 1f, 1f, 0.38f), TextAnchor.UpperLeft);
            SetAnchors(label.rectTransform, new Vector2(0.02f, 0.91f), new Vector2(0.5f, 0.98f));
            var enemyImage = RuntimeUiFactory.CreatePanel(transform, "SilenceBug", new Color32(20, 20, 25, 255), new Vector2(0.65f, 0.43f), new Vector2(0.87f, 0.76f));
            enemy = enemyImage.rectTransform;
            RuntimeUiFactory.CreateText(enemy, "EnemyLabel", "PLACEHOLDER\n噤声虫", 28, PrototypeTheme.Paper);
            barrier = RuntimeUiFactory.CreatePanel(transform, "SoundBarrier", new Color(0.85f, 0.69f, 0.36f, 0.35f), new Vector2(0.60f, 0.36f), new Vector2(0.92f, 0.83f)).rectTransform;
            RuntimeUiFactory.CreateText(barrier, "BarrierLabel", "PLACEHOLDER · 音障", 22, PrototypeTheme.SoftGold);
            barrier.SetSiblingIndex(enemy.GetSiblingIndex());
            var mio = RuntimeUiFactory.CreatePanel(transform, "Mio", new Color32(28, 43, 62, 245), new Vector2(0.06f, 0.37f), new Vector2(0.21f, 0.68f));
            RuntimeUiFactory.CreateText(mio.transform, "Label", "PLACEHOLDER\n白音澪", 24, PrototypeTheme.Paper);
            var marumaruImage = RuntimeUiFactory.CreatePanel(transform, "Marumaru", new Color32(103, 71, 52, 245), new Vector2(0.25f, 0.4f), new Vector2(0.39f, 0.65f));
            marumaru = marumaruImage.rectTransform;
            RuntimeUiFactory.CreateText(marumaru, "Label", "PLACEHOLDER\n丸丸", 24, PrototypeTheme.Paper);

            var top = RuntimeUiFactory.CreateRect(transform, "TopControls", new Vector2(0.02f, 0.89f), new Vector2(0.98f, 0.98f));
            var returnButton = RuntimeUiFactory.CreateButton(top, "ReturnMenuButton", "返回主菜单", () => ReturnMenuRequested?.Invoke(), PrototypeTheme.Ink);
            SetAnchors(returnButton.GetComponent<RectTransform>(), Vector2.zero, new Vector2(0.17f, 1f));

            var promptPanel = RuntimeUiFactory.CreatePanel(transform, "PromptPanel", PrototypeTheme.PaperTranslucent, new Vector2(0.08f, 0.69f), new Vector2(0.54f, 0.88f));
            promptText = RuntimeUiFactory.CreateText(promptPanel.transform, "PromptText", string.Empty, 30, PrototypeTheme.Ink);
            SetAnchors(promptText.rectTransform, new Vector2(0.04f, 0.56f), new Vector2(0.96f, 0.95f));
            targetKana = RuntimeUiFactory.CreateText(promptPanel.transform, "TargetKana", "あ", 78, PrototypeTheme.Vermilion);
            SetAnchors(targetKana.rectTransform, new Vector2(0.36f, 0.02f), new Vector2(0.64f, 0.62f));

            var audioRow = RuntimeUiFactory.CreateRect(transform, "AudioControls", new Vector2(0.08f, 0.55f), new Vector2(0.54f, 0.67f));
            var audioLayout = audioRow.gameObject.AddComponent<HorizontalLayoutGroup>();
            audioLayout.spacing = 14f;
            audioLayout.childControlWidth = true;
            audioLayout.childForceExpandWidth = true;
            RuntimeUiFactory.CreateButton(audioRow, "PlayAudioButton", "▶ 标准音", () => PlayAudioRequested?.Invoke(false), PrototypeTheme.Vermilion);
            RuntimeUiFactory.CreateButton(audioRow, "SlowAudioButton", "慢速音", () => PlayAudioRequested?.Invoke(true), PrototypeTheme.Ink);
            RuntimeUiFactory.CreateButton(audioRow, "ReplayButton", "再听一次", () => ReplayRequested?.Invoke(), PrototypeTheme.Ink);

            audioStatus = RuntimeUiFactory.CreateText(transform, "AudioStatus", string.Empty, 24, PrototypeTheme.Paper);
            SetAnchors(audioStatus.rectTransform, new Vector2(0.08f, 0.49f), new Vector2(0.54f, 0.55f));
            confirmButton = RuntimeUiFactory.CreateButton(transform, "ConfirmListeningButton", "我听见了", () => ConfirmListeningRequested?.Invoke());
            SetAnchors(confirmButton.GetComponent<RectTransform>(), new Vector2(0.19f, 0.38f), new Vector2(0.43f, 0.48f));

            options = RuntimeUiFactory.CreateRect(transform, "OptionContainer", new Vector2(0.12f, 0.1f), new Vector2(0.88f, 0.31f));
            var optionLayout = options.gameObject.AddComponent<HorizontalLayoutGroup>();
            optionLayout.spacing = 28f;
            optionLayout.childControlWidth = true;
            optionLayout.childControlHeight = true;
            optionLayout.childForceExpandWidth = true;
            optionLayout.childForceExpandHeight = true;

            explanation = RuntimeUiFactory.CreateText(transform, "ExplanationPanel", string.Empty, 27, PrototypeTheme.Paper);
            SetAnchors(explanation.rectTransform, new Vector2(0.08f, 0.31f), new Vector2(0.92f, 0.39f));
            assistIndicator = RuntimeUiFactory.CreateText(transform, "AssistIndicator", string.Empty, 24, PrototypeTheme.SoftGold);
            SetAnchors(assistIndicator.rectTransform, new Vector2(0.55f, 0.82f), new Vector2(0.94f, 0.9f));
            effect = RuntimeUiFactory.CreateText(transform, "FeedbackEffect", string.Empty, 92, PrototypeTheme.SoftGold);
            SetAnchors(effect.rectTransform, new Vector2(0.2f, 0.35f), new Vector2(0.9f, 0.85f));
            effectOrigin = effect.rectTransform.anchoredPosition;
        }

        public void ShowSafeListening(bool subsequentQuestion)
        {
            promptText.text = subsequentQuestion ? "再听一次，然后确认这个声音" : "先听一听这个声音";
            targetKana.text = "あ";
            audioStatus.text = "点击播放，不计时，也不会失败。";
            confirmButton.gameObject.SetActive(true);
            confirmButton.interactable = false;
            options.gameObject.SetActive(false);
            explanation.text = string.Empty;
            assistIndicator.text = string.Empty;
            ResetFeedbackVisuals();
        }

        public void SetAudioPlaying(bool playing)
        {
            audioStatus.text = playing ? "正在播放……" : "声音播放完毕，可以确认。";
        }

        public void SetAudioFailure()
        {
            audioStatus.text = "音频暂时无法播放，请再次点击";
            confirmButton.interactable = false;
        }

        public void SetAudioEmergencyFallback()
        {
            audioStatus.text = "原音频暂时无法播放，正在播放 PLACEHOLDER 紧急发音……";
            confirmButton.interactable = false;
        }

        public void SetAudioFault()
        {
            audioStatus.text = "PLACEHOLDER 紧急发音无法播放，请点击“标准音”重试";
            confirmButton.interactable = false;
        }

        public void SetCanConfirm(bool canConfirm)
        {
            confirmButton.interactable = canConfirm;
        }

        public void ShowQuestion(string prompt, IReadOnlyList<string> shuffledOptions, int wrongCount)
        {
            promptText.text = prompt;
            targetKana.text = "?";
            confirmButton.gameObject.SetActive(false);
            options.gameObject.SetActive(true);
            ClearOptions();
            foreach (var option in shuffledOptions)
            {
                var captured = option;
                var button = RuntimeUiFactory.CreateButton(options, "Option_" + captured, captured, () => Submit(captured), PrototypeTheme.Vermilion);
                button.GetComponentInChildren<Text>().fontSize = 48;
            }

            if (wrongCount == 1)
            {
                assistIndicator.text = "视觉提示：注意「あ」张开的起音与字形。";
            }
            else if (wrongCount >= 2)
            {
                assistIndicator.text = "辅助已开启：移除一个错误选项，慢慢听。";
            }
        }

        public void SetAnswersEnabled(bool enabled)
        {
            foreach (var button in options.GetComponentsInChildren<Button>())
            {
                button.interactable = enabled;
            }
        }

        public void ShowCorrectFeedback(string message)
        {
            explanation.text = message;
        }

        public void ShowWrongFeedback(string selectedAnswer, int attemptIndex)
        {
            if (selectedAnswer == "お")
            {
                explanation.text = "丸丸：“这个魔法很圆！可是它好像抓错人了！”\n狐音：“你选成了「お」。重新听一次，注意最开始张开的声音。”";
            }
            else if (selectedAnswer == "え")
            {
                explanation.text = "丸丸：“它挡在前面了，但敌人还在后面！”\n狐音：“这是「え」。重新听一次，把两个声音分开。”";
            }
            else
            {
                explanation.text = "这个声音还没有对上。重新听一次，再试试看。";
            }
        }

        public void SetCorrectEffect(float progress, string kana)
        {
            effect.gameObject.SetActive(true);
            effect.text = "PLACEHOLDER 光效\n" + kana + "  ✦";
            effect.color = new Color(PrototypeTheme.SoftGold.r, PrototypeTheme.SoftGold.g, PrototypeTheme.SoftGold.b, Mathf.Sin(progress * Mathf.PI));
            effect.rectTransform.anchoredPosition = Vector2.Lerp(new Vector2(-260f, -80f), new Vector2(260f, 70f), progress);
        }

        public void SetWrongEffect(bool circle, float progress)
        {
            effect.gameObject.SetActive(true);
            effect.text = circle ? "PLACEHOLDER 圆环\n◎" : "PLACEHOLDER 光板\n━━━━";
            effect.color = circle ? PrototypeTheme.SoftGold : PrototypeTheme.Paper;
            var start = circle ? new Vector2(-280f, 360f) : new Vector2(320f, 20f);
            var end = circle ? new Vector2(-280f, -80f) : new Vector2(180f, 20f);
            effect.rectTransform.anchoredPosition = Vector2.Lerp(start, end, progress);
            if (circle)
            {
                var bounce = Mathf.Sin(progress * Mathf.PI) * 0.12f;
                marumaru.localScale = Vector3.one * (1f + bounce);
            }
        }

        public void ResetFeedbackVisuals(bool clearMessage = true)
        {
            if (targetKana != null) targetKana.transform.localScale = Vector3.one;
            if (enemy != null) enemy.localScale = Vector3.one;
            if (barrier != null) barrier.localScale = Vector3.one;
            if (marumaru != null) marumaru.localScale = Vector3.one;
            if (effect != null)
            {
                effect.rectTransform.anchoredPosition = effectOrigin;
                effect.gameObject.SetActive(false);
            }

            if (clearMessage && explanation != null) explanation.text = string.Empty;
        }

        public string AudioStatus => audioStatus == null ? string.Empty : audioStatus.text;
        public bool CanConfirmListening => confirmButton != null && confirmButton.gameObject.activeInHierarchy && confirmButton.interactable;
        internal string FeedbackText => explanation == null ? string.Empty : explanation.text;
        internal string AssistText => assistIndicator == null ? string.Empty : assistIndicator.text;
        internal int VisibleOptionCount => options == null ? 0 : options.GetComponentsInChildren<Button>().Length;

        private void Submit(string answer)
        {
            SetAnswersEnabled(false);
            AnswerSelected?.Invoke(answer);
        }

        private void ClearOptions()
        {
            for (var i = options.childCount - 1; i >= 0; i--)
            {
                Destroy(options.GetChild(i).gameObject);
            }
        }

        private static void SetAnchors(RectTransform rect, Vector2 min, Vector2 max)
        {
            rect.anchorMin = min;
            rect.anchorMax = max;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }
    }

    public sealed class SettingsView : PrototypeView
    {
        public event Action<PrototypeSettings> SettingsChanged;
        public event Action BackRequested;

        private readonly List<SliderBinding> sliders = new List<SliderBinding>();
        private Toggle hapticToggle;
        private Toggle autoplayToggle;
        private PrototypeSettings current;
        private bool suppressEvents;

        public void Build()
        {
            RuntimeUiFactory.CreatePanel(transform, "SettingsBackground", PrototypeTheme.DeepInk, Vector2.zero, Vector2.one);
            var title = RuntimeUiFactory.CreateText(transform, "SettingsTitle", "设置", 52, PrototypeTheme.Paper);
            SetAnchors(title.rectTransform, new Vector2(0.3f, 0.86f), new Vector2(0.7f, 0.96f));
            var group = RuntimeUiFactory.CreateVerticalGroup(transform, "SettingsRows", 12f, TextAnchor.UpperCenter);
            SetAnchors(group, new Vector2(0.22f, 0.18f), new Vector2(0.78f, 0.82f));
            sliders.Add(CreateSlider(group, "主音量", 0f, 1f, value => current.masterVolume = value));
            sliders.Add(CreateSlider(group, "音乐音量", 0f, 1f, value => current.musicVolume = value));
            sliders.Add(CreateSlider(group, "音效音量", 0f, 1f, value => current.sfxVolume = value));
            sliders.Add(CreateSlider(group, "语音音量", 0f, 1f, value => current.voiceVolume = value));
            sliders.Add(CreateSlider(group, "文字速度", 0.5f, 2f, value => current.textSpeed = value));
            hapticToggle = CreateToggle(group, "启用触感");
            autoplayToggle = CreateToggle(group, "首次展示时自动播放标准音");
            hapticToggle.onValueChanged.AddListener(value => Changed(() => current.hapticEnabled = value));
            autoplayToggle.onValueChanged.AddListener(value => Changed(() => current.autoPlayFirstVocabulary = value));
            var back = RuntimeUiFactory.CreateButton(transform, "BackButton", "返回", () => BackRequested?.Invoke(), PrototypeTheme.Vermilion);
            SetAnchors(back.GetComponent<RectTransform>(), new Vector2(0.4f, 0.05f), new Vector2(0.6f, 0.14f));
        }

        public void Show(PrototypeSettings settings)
        {
            current = Clone(settings);
            suppressEvents = true;
            sliders[0].slider.value = current.masterVolume;
            sliders[1].slider.value = current.musicVolume;
            sliders[2].slider.value = current.sfxVolume;
            sliders[3].slider.value = current.voiceVolume;
            sliders[4].slider.value = current.textSpeed;
            hapticToggle.isOn = current.hapticEnabled;
            autoplayToggle.isOn = current.autoPlayFirstVocabulary;
            suppressEvents = false;
            SetVisible(true);
        }

        private SliderBinding CreateSlider(Transform parent, string label, float min, float max, Action<float> setter)
        {
            var row = new GameObject(label + "Row", typeof(RectTransform), typeof(LayoutElement), typeof(HorizontalLayoutGroup));
            row.transform.SetParent(parent, false);
            row.GetComponent<LayoutElement>().preferredHeight = PrototypeTheme.MinimumControlSize;
            var layout = row.GetComponent<HorizontalLayoutGroup>();
            layout.spacing = 18f;
            layout.childControlWidth = true;
            layout.childForceExpandWidth = true;
            var title = RuntimeUiFactory.CreateText(row.transform, "Label", label, 26, PrototypeTheme.Paper, TextAnchor.MiddleLeft);
            title.gameObject.AddComponent<LayoutElement>().preferredWidth = 180f;
            var sliderObject = new GameObject("Slider", typeof(RectTransform), typeof(Image), typeof(Slider), typeof(LayoutElement));
            sliderObject.transform.SetParent(row.transform, false);
            sliderObject.GetComponent<Image>().color = PrototypeTheme.Ink;
            sliderObject.GetComponent<LayoutElement>().minHeight = PrototypeTheme.MinimumControlSize;
            var slider = sliderObject.GetComponent<Slider>();
            slider.minValue = min;
            slider.maxValue = max;
            var fill = RuntimeUiFactory.CreatePanel(sliderObject.transform, "Fill", PrototypeTheme.SoftGold, new Vector2(0f, 0.2f), new Vector2(1f, 0.8f));
            slider.fillRect = fill.rectTransform;
            var handle = RuntimeUiFactory.CreatePanel(sliderObject.transform, "Handle", PrototypeTheme.Vermilion, new Vector2(0f, 0f), new Vector2(0.06f, 1f));
            slider.handleRect = handle.rectTransform;
            slider.targetGraphic = handle;
            slider.onValueChanged.AddListener(value => Changed(() => setter(value)));
            return new SliderBinding { slider = slider };
        }

        private Toggle CreateToggle(Transform parent, string label)
        {
            var toggleObject = new GameObject(label + "Toggle", typeof(RectTransform), typeof(Image), typeof(Toggle), typeof(LayoutElement));
            toggleObject.transform.SetParent(parent, false);
            toggleObject.GetComponent<LayoutElement>().preferredHeight = PrototypeTheme.MinimumControlSize;
            toggleObject.GetComponent<Image>().color = PrototypeTheme.Ink;
            var toggle = toggleObject.GetComponent<Toggle>();
            var mark = RuntimeUiFactory.CreatePanel(toggleObject.transform, "Checkmark", PrototypeTheme.SoftGold, new Vector2(0.02f, 0.2f), new Vector2(0.08f, 0.8f));
            toggle.graphic = mark;
            toggle.targetGraphic = toggleObject.GetComponent<Image>();
            var text = RuntimeUiFactory.CreateText(toggleObject.transform, "Label", label, 26, PrototypeTheme.Paper, TextAnchor.MiddleLeft);
            SetAnchors(text.rectTransform, new Vector2(0.12f, 0f), Vector2.one);
            return toggle;
        }

        private void Changed(Action mutation)
        {
            if (suppressEvents || current == null) return;
            mutation();
            SettingsChanged?.Invoke(Clone(current));
        }

        private static PrototypeSettings Clone(PrototypeSettings source)
        {
            return new PrototypeSettings
            {
                masterVolume = source.masterVolume,
                musicVolume = source.musicVolume,
                sfxVolume = source.sfxVolume,
                voiceVolume = source.voiceVolume,
                textSpeed = source.textSpeed,
                hapticEnabled = source.hapticEnabled,
                autoPlayFirstVocabulary = source.autoPlayFirstVocabulary
            };
        }

        private static void SetAnchors(RectTransform rect, Vector2 min, Vector2 max)
        {
            rect.anchorMin = min;
            rect.anchorMax = max;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }

        private sealed class SliderBinding
        {
            public Slider slider;
        }
    }

    public sealed class CompletionView : PrototypeView
    {
        public event Action ReplayAudioRequested;
        public event Action ContinueStoryRequested;
        public event Action ReturnMenuRequested;
        private Text summary;

        public void Build()
        {
            RuntimeUiFactory.CreatePanel(transform, "CompletionBackground", PrototypeTheme.DeepInk, Vector2.zero, Vector2.one);
            var glow = RuntimeUiFactory.CreateText(transform, "RestoredKana", "PLACEHOLDER 恢复光效\nあ\n◯", 104, PrototypeTheme.SoftGold);
            SetAnchors(glow.rectTransform, new Vector2(0.1f, 0.48f), new Vector2(0.45f, 0.88f));
            var title = RuntimeUiFactory.CreateText(transform, "CompletionTitle", "第一声已经回应你", 54, PrototypeTheme.Paper);
            SetAnchors(title.rectTransform, new Vector2(0.42f, 0.73f), new Vector2(0.9f, 0.9f));
            summary = RuntimeUiFactory.CreateText(transform, "CompletionSummary", string.Empty, 30, PrototypeTheme.Paper, TextAnchor.UpperLeft);
            SetAnchors(summary.rectTransform, new Vector2(0.42f, 0.35f), new Vector2(0.9f, 0.73f));
            var row = RuntimeUiFactory.CreateRect(transform, "CompletionActions", new Vector2(0.18f, 0.12f), new Vector2(0.82f, 0.24f));
            var group = row.gameObject.AddComponent<HorizontalLayoutGroup>();
            group.spacing = 18f;
            group.childControlWidth = true;
            group.childForceExpandWidth = true;
            RuntimeUiFactory.CreateButton(row, "ReplayAudioButton", "▶ 标准发音", () => ReplayAudioRequested?.Invoke(), PrototypeTheme.Ink);
            RuntimeUiFactory.CreateButton(row, "ContinueStoryButton", "继续剧情", () => ContinueStoryRequested?.Invoke());
            RuntimeUiFactory.CreateButton(row, "ReturnMenuButton", "返回主菜单", () => ReturnMenuRequested?.Invoke(), PrototypeTheme.Ink);
        }

        public void Show(int attempts, bool replayed, bool visualHintUsed, bool assistUsed)
        {
            var message = CompletionSummary.Resolve(visualHintUsed, assistUsed);
            summary.text = "恢复的声音：あ\n尝试次数：" + attempts + "\n是否重新聆听：" + (replayed ? "是" : "否") +
                "\n是否使用提示：" + (visualHintUsed ? "是" : "否") + "\n\n" + message;
            SetVisible(true);
        }

        private static void SetAnchors(RectTransform rect, Vector2 min, Vector2 max)
        {
            rect.anchorMin = min;
            rect.anchorMax = max;
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }
    }
}
