extends RefCounted
class_name MainMenuViewModel

const BRANDING: Dictionary = {
	"badge": "声音 × 假名 × 异世界物语",
	"title": "五十音异世界",
	"subtitle": "失 落 的 声 音",
	"promise": "聆听每一个音节，找回被遗忘的名字。",
}

const DEFAULT_THEME_PREVIEW: Dictionary = {
	"kana_rows": ["あ", "か", "さ", "た", "な"],
	"title": "风铃镇的回声正在苏醒",
	"description": "声音化为光纹，在夜色中指向第一道裂隙。",
}

var branding: Dictionary
var has_valid_save: bool
var recent_echo: Dictionary
var theme_preview: Dictionary
var selected_kana_index: int
var locked: bool
var version_text: String


func _init(
	has_valid_save_value: bool = false,
	recent_echo_value: Dictionary = {},
	selected_kana_index_value: int = 0,
	locked_value: bool = false
) -> void:
	branding = BRANDING.duplicate(true)
	has_valid_save = has_valid_save_value
	recent_echo = recent_echo_value.duplicate(true)
	theme_preview = DEFAULT_THEME_PREVIEW.duplicate(true)
	selected_kana_index = clampi(selected_kana_index_value, 0, 4)
	locked = locked_value
	version_text = AppVersionInfo.footer_text()
