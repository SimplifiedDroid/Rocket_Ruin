class_name UIStyles
extends RefCounted

enum ButtonVariant {
	PRIMARY,
	SECONDARY,
	DANGER,
}


static func make_popup_card() -> StyleBoxFlat:
	return create_popup_panel_style()


static func make_panel_surface(palette: Dictionary = {}) -> StyleBoxFlat:
	var p: Dictionary = ThemePalette.get_palette(ThemePalette.THEME_BLACK) if palette.is_empty() else palette
	return _make_style_box(
		p["surface"] as Color,
		p["border"] as Color,
		2,
		14,
		20,
		16,
		6
	)


static func make_button_styles(accent_color: Color = GameConfig.RUNE_CYAN) -> Dictionary:
	return {
		"normal": _make_style_box(GameConfig.BTN_SECONDARY_BG, GameConfig.BTN_SECONDARY_BORDER, 2, 12, 20, 12, 4),
		"hover": _make_style_box(GameConfig.BTN_SECONDARY_HOVER, accent_color, 2, 12, 20, 12, 6),
		"pressed": _make_style_box(GameConfig.BTN_SECONDARY_PRESSED, accent_color, 2, 12, 20, 12, 0),
		"disabled": _make_style_box(GameConfig.BTN_SECONDARY_DISABLED, GameConfig.SURFACE_BORDER, 1, 12, 20, 12, 0),
		"focus": _make_style_box(GameConfig.BTN_SECONDARY_BG, accent_color, 2, 12, 20, 12, 4),
	}


static func apply_button_theme(button: Button, accent_color: Color = GameConfig.RUNE_CYAN) -> void:
	if button == null:
		return
	var styles: Dictionary = make_button_styles(accent_color)
	for key: Variant in styles.keys():
		button.add_theme_stylebox_override(StringName(str(key)), styles[key] as StyleBoxFlat)
	button.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	button.add_theme_color_override(&"font_hover_color", GameConfig.TEXT_PRIMARY)
	button.add_theme_color_override(&"font_pressed_color", GameConfig.TEXT_PRIMARY)
	button.add_theme_color_override(&"font_focus_color", GameConfig.TEXT_PRIMARY)
	button.add_theme_color_override(&"font_disabled_color", GameConfig.TEXT_MUTED)


static func create_popup_panel_style() -> StyleBoxFlat:
	return _make_style_box(
		GameConfig.SURFACE_PANEL,
		GameConfig.SURFACE_BORDER,
		2,
		16,
		32,
		28,
		16
	)


static func create_board_backing_style() -> StyleBoxFlat:
	return _make_style_box(
		GameConfig.BOARD_SURFACE,
		GameConfig.BOARD_BORDER,
		2,
		GameConfig.BOARD_CORNER_RADIUS,
		0,
		0,
		12
	)


static func apply_popup_card(panel: PanelContainer, palette: Dictionary = {}) -> void:
	if panel == null:
		return
	if palette.is_empty():
		panel.add_theme_stylebox_override(&"panel", create_popup_panel_style())
		return
	panel.add_theme_stylebox_override(
		&"panel",
		_make_style_box(palette["surface"] as Color, palette["border"] as Color, 2, 16, 32, 28, 16)
	)


static func apply_button_style(
	button: Button,
	variant: ButtonVariant = ButtonVariant.SECONDARY,
	palette: Dictionary = {}
) -> void:
	if button == null:
		return

	var normal_bg: Color = GameConfig.BTN_SECONDARY_BG
	var hover_bg: Color = GameConfig.BTN_SECONDARY_HOVER
	var pressed_bg: Color = GameConfig.BTN_SECONDARY_PRESSED
	var border_col: Color = GameConfig.BTN_SECONDARY_BORDER
	var font_col: Color = GameConfig.TEXT_PRIMARY

	if not palette.is_empty():
		match variant:
			ButtonVariant.PRIMARY:
				normal_bg = palette["cta_bg"] as Color
				hover_bg = palette["cta_bg_hover"] as Color
				pressed_bg = palette["cta_bg_hover"] as Color
				border_col = palette["cta_bg"] as Color
				font_col = palette["cta_text"] as Color
			ButtonVariant.DANGER:
				normal_bg = palette["blocked"] as Color
				hover_bg = (palette["blocked"] as Color).lightened(0.1)
				pressed_bg = (palette["blocked"] as Color).darkened(0.15)
				border_col = palette["blocked"] as Color
				font_col = Color("#FFFFFF")
			ButtonVariant.SECONDARY:
				normal_bg = palette["secondary_btn_bg"] as Color
				hover_bg = palette["surface_elevated"] as Color
				pressed_bg = palette["surface"] as Color
				border_col = palette["secondary_btn_border"] as Color
				font_col = palette["secondary_btn_text"] as Color
	else:
		match variant:
			ButtonVariant.PRIMARY:
				normal_bg = GameConfig.BTN_PRIMARY_BG
				hover_bg = GameConfig.BTN_PRIMARY_HOVER
				pressed_bg = GameConfig.BTN_PRIMARY_PRESSED
				border_col = GameConfig.BTN_PRIMARY_BORDER
			ButtonVariant.DANGER:
				normal_bg = GameConfig.BTN_DANGER_BG
				hover_bg = GameConfig.BTN_DANGER_HOVER
				pressed_bg = GameConfig.BTN_DANGER_PRESSED
				border_col = GameConfig.BTN_DANGER_BORDER
			ButtonVariant.SECONDARY:
				pass

	var style_normal: StyleBoxFlat = _make_style_box(normal_bg, border_col, 2, 12, 20, 12, 4)
	var style_hover: StyleBoxFlat = _make_style_box(hover_bg, border_col, 2, 12, 20, 12, 6)
	var style_pressed: StyleBoxFlat = _make_style_box(pressed_bg, border_col, 2, 12, 20, 12, 0)
	var style_disabled: StyleBoxFlat = _make_style_box(
		GameConfig.BTN_SECONDARY_DISABLED,
		border_col,
		1,
		12,
		20,
		12,
		0
	)
	var style_focus: StyleBoxFlat = _make_style_box(normal_bg, border_col, 2, 12, 20, 12, 4)

	button.add_theme_stylebox_override(&"normal", style_normal)
	button.add_theme_stylebox_override(&"hover", style_hover)
	button.add_theme_stylebox_override(&"pressed", style_pressed)
	button.add_theme_stylebox_override(&"disabled", style_disabled)
	button.add_theme_stylebox_override(&"focus", style_focus)

	button.add_theme_color_override(&"font_color", font_col)
	button.add_theme_color_override(&"font_hover_color", font_col)
	button.add_theme_color_override(&"font_pressed_color", font_col)
	button.add_theme_color_override(&"font_focus_color", font_col)
	button.add_theme_color_override(&"font_disabled_color", GameConfig.TEXT_MUTED)


static func _make_style_box(
	bg_color: Color,
	border_color: Color,
	border_width: int,
	corner_radius: int,
	margin_x: int,
	margin_y: int,
	shadow_size: int
) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = border_color
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(corner_radius)
	box.content_margin_left = float(margin_x)
	box.content_margin_right = float(margin_x)
	box.content_margin_top = float(margin_y)
	box.content_margin_bottom = float(margin_y)
	box.shadow_color = GameConfig.SHADOW_COLOR
	box.shadow_size = shadow_size
	if shadow_size > 0:
		box.shadow_offset = Vector2(0.0, 4.0)
	return box
