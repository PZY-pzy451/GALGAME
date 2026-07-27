extends RefCounted
class_name DesignTokens

const BASE_RESOLUTION := Vector2i(1920, 1080)
const SAFE_AREA := Rect2i(48, 32, 1824, 1016)

const BACKGROUND_PRIMARY := Color("#0B1536")
const BACKGROUND_SECONDARY := Color("#101B43")
const PANEL_PRIMARY := Color("#152143")
const PANEL_SECONDARY := Color("#1B294D")
const ACCENT_CYAN := Color("#50C5BC")
const ACCENT_PURPLE := Color("#806CE9")
const ACCENT_GOLD := Color("#F2BD4A")
const TEXT_PRIMARY := Color("#F6F7FC")
const TEXT_SECONDARY := Color("#AAB4CD")
const SUCCESS := Color("#55D6B1")
const WARNING := Color("#F2BD4A")
const DANGER := Color("#E66D7A")
const DISABLED := Color("#69728F")
const FOCUS_OUTLINE := Color("#64E7D8")

const SPACE_XS: int = 8
const SPACE_S: int = 16
const SPACE_M: int = 24
const SPACE_L: int = 32
const SPACE_XL: int = 48
const SPACE_XXL: int = 64

const RADIUS_SMALL: int = 8
const RADIUS_MEDIUM: int = 16
const RADIUS_LARGE: int = 24

const FONT_DISPLAY: int = 64
const FONT_H1: int = 48
const FONT_H2: int = 36
const FONT_H3: int = 30
const FONT_BODY: int = 28
const FONT_SMALL: int = 22
const FONT_CAPTION: int = 18

const MOTION_BUTTON: float = 0.15
const MOTION_PANEL: float = 0.24
const MOTION_SCENE_TRANSITION: float = 0.35
const MOTION_NARRATIVE_CHARACTER: float = 0.45
const MOTION_FEEDBACK_MIN: float = 0.8

const TOUCH_MINIMUM := Vector2(64.0, 64.0)
const TOUCH_PRIMARY_RECOMMENDED := Vector2(88.0, 64.0)


static func font_fallbacks() -> PackedStringArray:
	return PackedStringArray(["Noto Sans CJK SC", "Noto Sans CJK JP"])


static func color_map() -> Dictionary:
	return {
		"background_primary": BACKGROUND_PRIMARY,
		"background_secondary": BACKGROUND_SECONDARY,
		"panel_primary": PANEL_PRIMARY,
		"panel_secondary": PANEL_SECONDARY,
		"accent_cyan": ACCENT_CYAN,
		"accent_purple": ACCENT_PURPLE,
		"accent_gold": ACCENT_GOLD,
		"text_primary": TEXT_PRIMARY,
		"text_secondary": TEXT_SECONDARY,
		"success": SUCCESS,
		"warning": WARNING,
		"danger": DANGER,
		"disabled": DISABLED,
		"focus_outline": FOCUS_OUTLINE,
	}


static func make_style_box(
	fill: Color,
	radius: int = RADIUS_MEDIUM,
	border_color: Color = Color.TRANSPARENT,
	border_width: int = 0,
	content_padding: int = SPACE_M
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = border_color
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.content_margin_left = content_padding
	style.content_margin_top = content_padding
	style.content_margin_right = content_padding
	style.content_margin_bottom = content_padding
	return style
