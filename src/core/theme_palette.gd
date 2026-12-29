class_name ThemePalette
extends RefCounted

const THEME_BLACK: String = "black"
const THEME_WHITE: String = "white"


static func sanitize_theme_id(raw: String) -> String:
	return THEME_WHITE if raw.strip_edges().to_lower() == THEME_WHITE else THEME_BLACK


static func get_palette(theme_id: String) -> Dictionary:
	if sanitize_theme_id(theme_id) == THEME_WHITE:
		return {
			"id": THEME_WHITE,
			"bg": Color("#FFFFFF"),
			"board_bg": Color("#FFFFFF"),
			"surface": Color("#F5F5F5"),
			"surface_elevated": Color("#EBEBEB"),
			"border": Color("#DCDCDC"),
			"border_strong": Color("#BDBDBD"),
			"text_primary": Color("#000000"),
			"text_secondary": Color("#5A5A5A"),
			"text_muted": Color("#8A8A8A"),
			"cta_bg": Color("#000000"),
			"cta_bg_hover": Color("#262626"),
			"cta_text": Color("#FFFFFF"),
			"secondary_btn_bg": Color("#F2F2F2"),
			"secondary_btn_border": Color("#CCCCCC"),
			"secondary_btn_text": Color("#000000"),
			"scrim": Color(0.0, 0.0, 0.0, 0.45),
			"grid_dot": Color(0.0, 0.0, 0.0, 0.14),
			"mono_arrow": Color("#000000"),
			"hint": Color("#2563EB"),
			"blocked": Color("#DC2626"),
			"star_earned": Color("#CA8A04"),
			"star_empty": Color("#D4D4D4"),
			"cleared_accent": Color("#16A34A"),
			"frontier_accent": Color("#000000"),
			"map_path_outer": Color("#E5E5E5"),
			"map_path_unlocked": Color("#000000"),
			"map_path_locked": Color("#BDBDBD"),
			"map_node_cleared_bg": Color("#FFFFFF"),
			"map_node_locked_bg": Color(0.95, 0.95, 0.95, 0.85),
			"infinite_tier_colors": [
				Color("#3B6D8C"),
				Color("#2E7D52"),
				Color("#9A6B10"),
				Color("#B84A14"),
				Color("#B91C1C"),
			],
		}

	return {
		"id": THEME_BLACK,
		"bg": Color("#000000"),
		"board_bg": Color("#000000"),
		"surface": Color("#0D0D0D"),
		"surface_elevated": Color("#161616"),
		"border": Color("#262626"),
		"border_strong": Color("#404040"),
		"text_primary": Color("#FFFFFF"),
		"text_secondary": Color("#9A9A9A"),
		"text_muted": Color("#666666"),
		"cta_bg": Color("#FFFFFF"),
		"cta_bg_hover": Color("#E5E5E5"),
		"cta_text": Color("#000000"),
		"secondary_btn_bg": Color("#141414"),
		"secondary_btn_border": Color("#333333"),
		"secondary_btn_text": Color("#FFFFFF"),
		"scrim": Color(0.0, 0.0, 0.0, 0.80),
		"grid_dot": Color(1.0, 1.0, 1.0, 0.14),
		"mono_arrow": Color("#FFFFFF"),
		"hint": Color("#38BDF8"),
		"blocked": Color("#EF4444"),
		"star_earned": Color("#EAB308"),
		"star_empty": Color("#333333"),
		"cleared_accent": Color("#4ADE80"),
		"frontier_accent": Color("#FFFFFF"),
		"map_path_outer": Color("#1C1C1C"),
		"map_path_unlocked": Color("#FFFFFF"),
		"map_path_locked": Color("#333333"),
		"map_node_cleared_bg": Color("#0F0F0F"),
		"map_node_locked_bg": Color(0.08, 0.08, 0.08, 0.72),
		"infinite_tier_colors": [
			Color("#60A5FA"),
			Color("#4ADE80"),
			Color("#FACC15"),
			Color("#FB923C"),
			Color("#F87171"),
		],
	}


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
	var lighter: float = maxf(la, lb)
	var darker: float = minf(la, lb)
	return (lighter + 0.05) / (darker + 0.05)
