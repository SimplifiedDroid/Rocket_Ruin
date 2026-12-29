class_name AppColors
extends RefCounted

const THEME_BLACK: String = "black"
const THEME_WHITE: String = "white"

# Story middle-event subject colors
const STORY_WATER_FILL: Color = Color("#0EA5E9")
const STORY_WATER_HIGHLIGHT: Color = Color("#0284C7")
const STORY_PIPE: Color = Color("#64748B")
const STORY_CAT_FUR: Color = Color("#F97316")
const STORY_CAT_DARK: Color = Color("#1E293B")
const STORY_ROCK: Color = Color("#64748B")
const STORY_REACTOR_SAFE: Color = Color("#42DFFF")
const STORY_REACTOR_HOT: Color = Color("#DC2626")
const STORY_AIRLOCK_O2: Color = Color("#42DFFF")

# Shapes difficulty badge colors
const DIFF_EASY: Color = Color("#76BA8E")
const DIFF_HARD: Color = Color("#DEC06E")
const DIFF_EXTREME: Color = Color("#DF8B4D")
const DIFF_GOD: Color = Color("#E06366")

static var _dark_instance: AppColors = null
static var _light_instance: AppColors = null

var is_dark: bool = true

# 60% Background family
var bg: Color = Color("#000000")
var board_bg: Color = Color("#000000")
var surface: Color = Color("#0E0E0E")
var elevated: Color = Color("#181818")
var border: Color = Color("#2A2A2A")
var border_strong: Color = Color("#444444")
var surface_highlight: Color = Color("#222222")

# 30% Foreground family
var text_primary: Color = Color("#FFFFFF")
var text_secondary: Color = Color("#A3A3A3")
var text_muted: Color = Color("#6B6B6B")
var on_surface: Color = Color("#F5F5F5")

# 10% Accent & button family
var accent: Color = Color("#FFFFFF")
var accent_dim: Color = Color("#D4D4D4")
var accent_subtle: Color = Color("#1F1F1F")
var on_accent: Color = Color("#000000")
var secondary_btn_bg: Color = Color("#121212")
var secondary_btn_hover: Color = Color("#1E1E1E")
var secondary_btn_border: Color = Color("#333333")
var secondary_btn_text: Color = Color("#FFFFFF")

# Star & status (<5%)
var star: Color = Color("#FFB800")
var star_subtle: Color = Color(1.0, 0.72, 0.0, 0.16)
var star_empty: Color = Color("#333333")
var error: Color = Color("#FF453A")
var error_subtle: Color = Color(1.0, 0.27, 0.23, 0.16)
var success: Color = Color("#34D399")
var success_subtle: Color = Color(0.20, 0.83, 0.60, 0.16)
var warning: Color = Color("#FF9F0A")
var warning_subtle: Color = Color(1.0, 0.62, 0.04, 0.16)
var info: Color = Color("#38BDF8")
var info_subtle: Color = Color(0.22, 0.74, 0.97, 0.16)

# Chrome & depth
var overlay: Color = Color(0.0, 0.0, 0.0, 0.80)
var shadow: Color = Color(0.0, 0.0, 0.0, 0.65)
var shadow_subtle: Color = Color(0.0, 0.0, 0.0, 0.35)
var divider: Color = Color("#222222")
var disabled: Color = Color("#4A4A4A")

# Gameplay & map tokens
var grid_dot: Color = Color(1.0, 1.0, 1.0, 0.14)
var mono_arrow: Color = Color("#FFFFFF")
var hint: Color = Color("#38BDF8")
var blocked: Color = Color("#EF4444")
var infinite_tier_colors: PackedColorArray = PackedColorArray()
var map_path_outer: Color = Color("#1E1E1E")
var map_path_unlocked: Color = Color("#FFFFFF")
var map_path_locked: Color = Color("#3A3A3A")
var map_node_cleared_bg: Color = Color("#0E0E0E")
var map_node_locked_bg: Color = Color(0.08, 0.08, 0.08, 0.78)
var map_starlight: Color = Color(1.0, 1.0, 1.0, 0.14)

# Gamified Cozy Storybook Home Hub tokens (Starry Lofi Night defaults)
var hero_btn_fill: Color = Color("#F6C86E")
var hero_btn_hover: Color = Color("#FAD587")
var hero_btn_pressed: Color = Color("#E5B454")
var hero_btn_rim: Color = Color("#FFE9B8")
var hero_btn_lip: Color = Color("#B8822E")
var hero_btn_text: Color = Color("#24170E")

var arcade_btn_fill: Color = Color("#2A2D4A")
var arcade_btn_hover: Color = Color("#35395C")
var arcade_btn_pressed: Color = Color("#20233B")
var arcade_btn_rim: Color = Color("#4D5280")
var arcade_btn_lip: Color = Color("#16182B")
var arcade_btn_text: Color = Color("#FFF7EC")

var story_btn_fill: Color = Color("#213B3B")
var story_btn_hover: Color = Color("#2A4A4A")
var story_btn_pressed: Color = Color("#192E2E")
var story_btn_rim: Color = Color("#3F6B6B")
var story_btn_lip: Color = Color("#122121")
var story_btn_text: Color = Color("#FFF7EC")

var cozy_pill_bg: Color = Color("#232238")
var cozy_pill_border: Color = Color("#403E63")
var cozy_pill_lip: Color = Color("#141322")
var cozy_pill_text: Color = Color("#FFF7EC")

var emblem_stone_fill: Color = Color("#1F1E33")
var emblem_stone_border: Color = Color("#44416B")
var emblem_rivet: Color = Color("#F6C86E")
var emblem_rocket_body: Color = Color("#FFF7EC")
var emblem_rocket_nose: Color = Color("#FF8585")
var emblem_rocket_window: Color = Color("#7DD3FC")
var emblem_flame_inner: Color = Color("#FFF3B0")
var emblem_flame_outer: Color = Color("#F6A5C0")
var emblem_title_top: Color = Color("#FFF7EC")
var emblem_title_bottom: Color = Color("#F6C86E")
var emblem_tagline_bg: Color = Color("#151424")
var emblem_tagline_text: Color = Color("#D6CEE8")

var dock_bg: Color = Color(0.12, 0.12, 0.20, 0.94)
var dock_border: Color = Color("#3A385C")
var dock_active_pill: Color = Color("#353257")
var dock_badge_red: Color = Color("#FF6B6B")
var dock_badge_text: Color = Color("#FFFFFF")

var sky_top: Color = Color("#111326")
var sky_bottom: Color = Color("#242242")
var backdrop_cloud: Color = Color(0.28, 0.27, 0.46, 0.42)
var backdrop_hill_far: Color = Color("#1B1D36")
var backdrop_hill_near: Color = Color("#14172B")
var backdrop_ruin_fill: Color = Color("#2B2A47")
var backdrop_ruin_moss: Color = Color("#4C7A6B")
var backdrop_flag: Color = Color("#FF8585")
var backdrop_ruin_far: Color = Color("#1B1D36")
var backdrop_ruin_near: Color = Color("#14172B")
var backdrop_glow: Color = Color(0.96, 0.82, 0.48, 0.45)


static func sanitize_theme_id(raw: String) -> String:
	return THEME_WHITE if raw.strip_edges().to_lower() == THEME_WHITE else THEME_BLACK


static func dark() -> AppColors:
	if _dark_instance != null:
		return _dark_instance
	var c: AppColors = AppColors.new()
	c.is_dark = true
	c.infinite_tier_colors = PackedColorArray([
		Color("#60A5FA"),
		Color("#4ADE80"),
		Color("#FACC15"),
		Color("#FB923C"),
		Color("#F87171"),
	])
	_dark_instance = c
	return c


static func light() -> AppColors:
	if _light_instance != null:
		return _light_instance
	var c: AppColors = AppColors.new()
	c.is_dark = false
	c.bg = Color("#FFFFFF")
	c.board_bg = Color("#FFFFFF")
	c.surface = Color("#F5F5F5")
	c.elevated = Color("#FFFFFF")
	c.border = Color("#D4D4D4")
	c.border_strong = Color("#A3A3A3")
	c.surface_highlight = Color("#EBEBEB")
	c.text_primary = Color("#000000")
	c.text_secondary = Color("#4A4A4A")
	c.text_muted = Color("#737373")
	c.on_surface = Color("#111111")
	c.accent = Color("#000000")
	c.accent_dim = Color("#262626")
	c.accent_subtle = Color("#EBEBEB")
	c.on_accent = Color("#FFFFFF")
	c.secondary_btn_bg = Color("#F5F5F5")
	c.secondary_btn_hover = Color("#E8E8E8")
	c.secondary_btn_border = Color("#CCCCCC")
	c.secondary_btn_text = Color("#000000")
	c.star = Color("#D98A00")
	c.star_subtle = Color(0.85, 0.54, 0.0, 0.14)
	c.star_empty = Color("#D4D4D4")
	c.error = Color("#D92D20")
	c.error_subtle = Color(0.85, 0.18, 0.13, 0.12)
	c.success = Color("#079455")
	c.success_subtle = Color(0.03, 0.58, 0.33, 0.12)
	c.warning = Color("#C25E00")
	c.warning_subtle = Color(0.76, 0.37, 0.0, 0.12)
	c.info = Color("#0077CC")
	c.info_subtle = Color(0.0, 0.47, 0.80, 0.12)
	c.overlay = Color(0.0, 0.0, 0.0, 0.45)
	c.shadow = Color(0.0, 0.0, 0.0, 0.12)
	c.shadow_subtle = Color(0.0, 0.0, 0.0, 0.07)
	c.divider = Color("#E5E5E5")
	c.disabled = Color("#B0B0B0")
	c.grid_dot = Color(0.0, 0.0, 0.0, 0.14)
	c.mono_arrow = Color("#000000")
	c.hint = Color("#2563EB")
	c.blocked = Color("#DC2626")
	c.map_path_outer = Color("#E5E5E5")
	c.map_path_unlocked = Color("#000000")
	c.map_path_locked = Color("#BDBDBD")
	c.map_node_cleared_bg = Color("#FFFFFF")
	c.map_node_locked_bg = Color(0.95, 0.95, 0.95, 0.88)
	c.map_starlight = Color(0.0, 0.0, 0.0, 0.06)
	c.hero_btn_fill = Color("#FFD670")
	c.hero_btn_hover = Color("#FFE08A")
	c.hero_btn_pressed = Color("#F5C34E")
	c.hero_btn_rim = Color("#FFF4CC")
	c.hero_btn_lip = Color("#D99B38")
	c.hero_btn_text = Color("#2E1D12")
	c.arcade_btn_fill = Color("#C8DCFA")
	c.arcade_btn_hover = Color("#D6E5FC")
	c.arcade_btn_pressed = Color("#B5CEF5")
	c.arcade_btn_rim = Color("#EFF6FF")
	c.arcade_btn_lip = Color("#8BAAD9")
	c.arcade_btn_text = Color("#1F2A3D")
	c.story_btn_fill = Color("#C3E8D5")
	c.story_btn_hover = Color("#D2F0E0")
	c.story_btn_pressed = Color("#AFDCC5")
	c.story_btn_rim = Color("#ECFAF2")
	c.story_btn_lip = Color("#7EB89A")
	c.story_btn_text = Color("#1A3026")
	c.cozy_pill_bg = Color("#FFF9F0")
	c.cozy_pill_border = Color("#E6D5C3")
	c.cozy_pill_lip = Color("#D6C0A9")
	c.cozy_pill_text = Color("#3A2920")
	c.emblem_stone_fill = Color("#FFF8EE")
	c.emblem_stone_border = Color("#DFCBB5")
	c.emblem_rivet = Color("#E8B87D")
	c.emblem_rocket_body = Color("#FFFDF9")
	c.emblem_rocket_nose = Color("#FF7F7F")
	c.emblem_rocket_window = Color("#7DD3FC")
	c.emblem_flame_inner = Color("#FFF3B0")
	c.emblem_flame_outer = Color("#FFB4A2")
	c.emblem_title_top = Color("#3A2920")
	c.emblem_title_bottom = Color("#E07A3F")
	c.emblem_tagline_bg = Color("#F5E8D7")
	c.emblem_tagline_text = Color("#5C4334")
	c.sky_top = Color("#CBE8FF")
	c.sky_bottom = Color("#FFF5E1")
	c.backdrop_cloud = Color(1.0, 0.99, 0.97, 0.92)
	c.backdrop_hill_far = Color("#B7DFC5")
	c.backdrop_hill_near = Color("#8DC9A6")
	c.backdrop_ruin_fill = Color("#E8DCC8")
	c.backdrop_ruin_moss = Color("#72B889")
	c.backdrop_flag = Color("#FF7F7F")
	c.backdrop_ruin_far = Color("#B7DFC5")
	c.backdrop_ruin_near = Color("#8DC9A6")
	c.backdrop_glow = Color(1.0, 0.94, 0.72, 0.55)
	c.dock_bg = Color(1.0, 0.98, 0.95, 0.94)
	c.dock_border = Color("#E6D8C8")
	c.dock_active_pill = Color("#FFE49E")
	c.dock_badge_red = Color("#FF6B6B")
	c.dock_badge_text = Color("#FFFFFF")
	c.infinite_tier_colors = PackedColorArray([
		Color("#2B5B7A"),
		Color("#1F6E43"),
		Color("#9A6B00"),
		Color("#B54708"),
		Color("#B42318"),
	])
	_light_instance = c
	return c


static func of(theme_id: String) -> AppColors:
	return light() if sanitize_theme_id(theme_id) == THEME_WHITE else dark()


func background() -> Color:
	return bg


func primary() -> Color:
	return accent


func on_primary() -> Color:
	return on_accent


static func _linear_channel(c: float) -> float:
	if c <= 0.03928:
		return c / 12.92
	return pow((c + 0.055) / 1.055, 2.4)


static func relative_luminance(col: Color) -> float:
	return (
		0.2126 * _linear_channel(col.r)
		+ 0.7152 * _linear_channel(col.g)
		+ 0.0722 * _linear_channel(col.b)
	)


static func contrast_ratio(a: Color, b: Color) -> float:
	var la: float = relative_luminance(a)
	var lb: float = relative_luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
