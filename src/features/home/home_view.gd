class_name HomeView
extends Control

signal infinite_selected
signal levels_menu_requested
signal shapes_menu_requested
signal shape_selected(shape_id: String)
signal random_shapes_selected
signal grids_menu_requested
signal grid_selected(width: int, height: int)
signal story_selected
signal settings_requested
signal back_to_home_requested

var _safe_container: Control = null
var _home_page: Control = null
var _shapes_page: Control = null
var _grids_page: Control = null

var _settings_btn: Button = null
var _gear_icon: GearIcon = null
var _home_backdrop: HomeBackdrop = null
var _hero_emblem: HomeHeroEmblem = null
var _asset_pill_panel: PanelContainer = null
var _asset_pill_label: Label = null
var _home_title_label: Label = null
var _home_tagline_label: Label = null
var _infinite_btn: Button = null
var _infinite_title_label: Label = null
var _infinite_sub_label: Label = null
var _shapes_btn: Button = null
var _shapes_title_label: Label = null
var _shapes_sub_label: Label = null
var _story_btn: Button = null
var _story_title_label: Label = null
var _grids_btn: Button = null
var _picker_back_btn: Button = null
var _shape_grid: GridContainer = null
var _random_shapes_btn: Button = null
var _random_shapes_badge: Label = null
var _grids_back_btn: Button = null
var _presets_box: VBoxContainer = null
var _preset_badge_labels: Dictionary[String, Label] = {}
var _custom_width_input: LineEdit = null
var _custom_height_input: LineEdit = null
var _custom_play_btn: Button = null
var _custom_error_label: Label = null


class RandomShapesIcon extends Control:
	func _draw() -> void:
		var die_rect: Rect2 = Rect2(7.0, 7.0, 42.0, 42.0)
		draw_rect(die_rect, GameConfig.BOARD_SURFACE, true)
		draw_rect(die_rect, GameConfig.RUNE_CYAN, false, 2.0)
		draw_circle(Vector2(17.0, 17.0), 2.5, GameConfig.TEXT_PRIMARY)
		draw_circle(Vector2(39.0, 17.0), 2.5, GameConfig.TEXT_PRIMARY)
		draw_circle(Vector2(28.0, 28.0), 2.5, GameConfig.TEXT_PRIMARY)
		draw_circle(Vector2(17.0, 39.0), 2.5, GameConfig.TEXT_PRIMARY)
		draw_circle(Vector2(39.0, 39.0), 2.5, GameConfig.TEXT_PRIMARY)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func apply_safe_insets(insets: Vector4) -> void:
	if _safe_container == null:
		return
	var pad_x: float = 28.0
	var pad_y: float = 24.0
	_safe_container.offset_left = pad_x + insets.x
	_safe_container.offset_top = pad_y + insets.y
	_safe_container.offset_right = -(pad_x + insets.z)
	_safe_container.offset_bottom = -(pad_y + insets.w)


func show_home(infinite_level: int, highest_level_reached: int = -1, random_cleared_count: int = 0) -> void:
	visible = true
	if _home_backdrop != null:
		_home_backdrop.set_active(true)
	if _home_page != null:
		_home_page.visible = true
	if _shapes_page != null:
		_shapes_page.visible = false
	if _grids_page != null:
		_grids_page.visible = false
	if _asset_pill_label != null:
		_asset_pill_label.text = "H %d · R %d" % [
			EconomyConfig.STARTING_HINTS,
			EconomyConfig.STARTING_RETRIES,
		]
	if _infinite_sub_label != null:
		var safe_cur: int = maxi(1, infinite_level)
		var safe_best: int = maxi(safe_cur, highest_level_reached)
		_infinite_sub_label.text = GameConfig.TEXT_MODE_INFINITE_PROGRESS_FMT % [safe_cur, safe_best]
	if _shapes_sub_label != null:
		var safe_shapes: int = maxi(0, random_cleared_count)
		_shapes_sub_label.text = (
			GameConfig.TEXT_BADGE_CLEARED_FMT % safe_shapes
			if safe_shapes > 0
			else GameConfig.TEXT_RANDOM_SHAPES_SUB
		)


func show_shape_picker(
	shapes: Array[ShapeDefinition],
	cleared_counts: Dictionary[String, int],
	random_cleared_count: int = 0
) -> void:
	visible = true
	if _home_page != null:
		_home_page.visible = false
	if _shapes_page != null:
		_shapes_page.visible = true
	if _grids_page != null:
		_grids_page.visible = false
	if _random_shapes_badge != null:
		_random_shapes_badge.text = GameConfig.TEXT_BADGE_CLEARED_FMT % maxi(0, random_cleared_count)
	_rebuild_shape_cards(shapes, cleared_counts)


func show_grids_picker(grid_cleared_counts: Dictionary[String, int] = {}) -> void:
	if not GameConfig.ENABLE_GRIDS_MODE:
		return
	visible = true
	if _home_page != null:
		_home_page.visible = false
	if _shapes_page != null:
		_shapes_page.visible = false
	if _grids_page != null:
		_grids_page.visible = true
	_clear_custom_error()
	for grid_key: String in _preset_badge_labels:
		var badge_lbl: Label = _preset_badge_labels[grid_key]
		var count: int = maxi(0, int(grid_cleared_counts.get(grid_key, 0)))
		if count > 0:
			badge_lbl.text = GameConfig.TEXT_BADGE_CLEARED_FMT % count
			badge_lbl.visible = true
		else:
			badge_lbl.text = ""
			badge_lbl.visible = false


func apply_theme(palette: Dictionary) -> void:
	var c: AppColors = AppColors.of(str(palette.get("id", AppColors.THEME_BLACK)))
	if _home_backdrop != null:
		_home_backdrop.apply_colors(c)
	if _hero_emblem != null:
		_hero_emblem.apply_colors(c)
	if _asset_pill_panel != null:
		var pill_sb: StyleBoxFlat = StyleBoxFlat.new()
		pill_sb.bg_color = c.cozy_pill_bg
		pill_sb.border_color = c.cozy_pill_lip
		pill_sb.border_width_left = 1
		pill_sb.border_width_top = 1
		pill_sb.border_width_right = 1
		pill_sb.border_width_bottom = 3
		pill_sb.set_corner_radius_all(20)
		pill_sb.content_margin_left = 14.0
		pill_sb.content_margin_right = 14.0
		pill_sb.content_margin_top = 8.0
		pill_sb.content_margin_bottom = 8.0
		_asset_pill_panel.add_theme_stylebox_override(&"panel", pill_sb)
	if _asset_pill_label != null:
		_asset_pill_label.add_theme_color_override(&"font_color", c.cozy_pill_text)
	if _home_title_label != null:
		_home_title_label.add_theme_color_override(&"font_color", c.text_primary)
	if _home_tagline_label != null:
		_home_tagline_label.add_theme_color_override(&"font_color", c.text_secondary)
	if _infinite_btn is ArcadeModeButton:
		(_infinite_btn as ArcadeModeButton).apply_colors(c)
	elif _infinite_btn != null:
		UIStyles.apply_button_style(_infinite_btn, UIStyles.ButtonVariant.PRIMARY, palette)
	if _infinite_title_label != null:
		_infinite_title_label.add_theme_color_override(&"font_color", c.hero_btn_text if _infinite_btn is ArcadeModeButton else c.on_accent)
	if _shapes_btn is ArcadeModeButton:
		(_shapes_btn as ArcadeModeButton).apply_colors(c)
	elif _shapes_btn != null:
		UIStyles.apply_button_style(_shapes_btn, UIStyles.ButtonVariant.SECONDARY, palette)
	if _shapes_title_label != null:
		_shapes_title_label.add_theme_color_override(&"font_color", c.arcade_btn_text if _shapes_btn is ArcadeModeButton else c.secondary_btn_text)
	if _story_btn is ArcadeModeButton:
		(_story_btn as ArcadeModeButton).apply_colors(c)
	elif _story_btn != null:
		UIStyles.apply_button_style(_story_btn, UIStyles.ButtonVariant.SECONDARY, palette)
	if _story_title_label != null:
		_story_title_label.add_theme_color_override(&"font_color", c.story_btn_text if _story_btn is ArcadeModeButton else c.secondary_btn_text)
	if _settings_btn != null:
		var set_sb: StyleBoxFlat = StyleBoxFlat.new()
		set_sb.bg_color = c.cozy_pill_bg
		set_sb.border_color = c.cozy_pill_lip
		set_sb.border_width_left = 2
		set_sb.border_width_top = 2
		set_sb.border_width_right = 2
		set_sb.border_width_bottom = 4
		set_sb.set_corner_radius_all(20)
		_settings_btn.add_theme_stylebox_override(&"normal", set_sb)
		_settings_btn.add_theme_stylebox_override(&"hover", set_sb)
		_settings_btn.add_theme_stylebox_override(&"pressed", set_sb)
	if _gear_icon != null:
		_gear_icon.apply_colors(c.cozy_pill_text, c.cozy_pill_bg)


func hide_view() -> void:
	visible = false
	if _home_backdrop != null:
		_home_backdrop.set_active(false)


func get_shape_card_count() -> int:
	if _shape_grid == null:
		return 0
	return _shape_grid.get_child_count()


func get_random_shapes_card_min_height() -> float:
	if _random_shapes_btn == null:
		return 0.0
	return _random_shapes_btn.custom_minimum_size.y


func get_random_shapes_badge_text() -> String:
	if _random_shapes_badge == null:
		return ""
	return _random_shapes_badge.text


func press_random_shapes_for_test() -> void:
	_on_random_shapes_pressed()


func get_grid_preset_count() -> int:
	if _presets_box == null:
		return 0
	return _presets_box.get_child_count()


func set_custom_inputs_for_test(width_text: String, height_text: String) -> void:
	if _custom_width_input != null:
		_custom_width_input.text = width_text
	if _custom_height_input != null:
		_custom_height_input.text = height_text


func submit_custom_grid_for_test() -> void:
	_on_custom_play_pressed()


func get_custom_error_text() -> String:
	if _custom_error_label == null or not _custom_error_label.visible:
		return ""
	return _custom_error_label.text


func _build_ui() -> void:
	_safe_container = Control.new()
	_safe_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_container.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_safe_container)
	apply_safe_insets(Vector4.ZERO)

	_build_home_page()
	_build_shapes_page()
	_build_grids_page()


func _build_home_page() -> void:
	_home_page = VBoxContainer.new()
	_home_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_home_page.mouse_filter = Control.MOUSE_FILTER_PASS
	_home_page.add_theme_constant_override("separation", 12)
	_safe_container.add_child(_home_page)

	var top_actions: HBoxContainer = HBoxContainer.new()
	top_actions.mouse_filter = Control.MOUSE_FILTER_PASS
	_home_page.add_child(top_actions)

	_home_backdrop = HomeBackdrop.new()
	add_child(_home_backdrop)
	move_child(_home_backdrop, 0)

	_asset_pill_panel = PanelContainer.new()
	_asset_pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_asset_pill_label = Label.new()
	_asset_pill_label.text = "H 5 · R 5"
	_asset_pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_asset_pill_label.add_theme_font_size_override("font_size", 16)
	_asset_pill_panel.add_child(_asset_pill_label)
	top_actions.add_child(_asset_pill_panel)

	var left_spacer: Control = Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_actions.add_child(left_spacer)

	_settings_btn = Button.new()
	_settings_btn.custom_minimum_size = Vector2(52.0, 52.0)
	_settings_btn.tooltip_text = GameConfig.TEXT_SETTINGS_TITLE
	UIStyles.apply_button_style(_settings_btn, UIStyles.ButtonVariant.SECONDARY)
	_settings_btn.pressed.connect(_on_settings_pressed)
	top_actions.add_child(_settings_btn)

	_gear_icon = GearIcon.new()
	_gear_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_btn.add_child(_gear_icon)

	var center: CenterContainer = CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_home_page.add_child(center)

	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(400.0, 0.0)
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)

	_hero_emblem = HomeHeroEmblem.new()
	_hero_emblem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_hero_emblem)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	column.add_child(spacer)

	var inf_btn: ArcadeModeButton = ArcadeModeButton.new()
	inf_btn.is_hero = true
	inf_btn.icon_kind = ArcadeModeButton.IconKind.PLAY
	inf_btn.set_title_text(GameConfig.TEXT_MODE_INFINITE)
	inf_btn.pressed.connect(_on_infinite_pressed)
	_infinite_btn = inf_btn
	_infinite_title_label = inf_btn.get_title_label()
	column.add_child(_infinite_btn)

	var shp_btn: ArcadeModeButton = ArcadeModeButton.new()
	shp_btn.is_hero = false
	shp_btn.icon_kind = ArcadeModeButton.IconKind.SHAPES
	shp_btn.set_title_text(GameConfig.TEXT_RANDOM_SHAPES)
	shp_btn.pressed.connect(_on_shapes_pressed)
	_shapes_btn = shp_btn
	_shapes_title_label = shp_btn.get_title_label()
	column.add_child(_shapes_btn)

	var sty_btn: ArcadeModeButton = ArcadeModeButton.new()
	sty_btn.is_hero = false
	sty_btn.is_story = true
	sty_btn.icon_kind = ArcadeModeButton.IconKind.STORY
	sty_btn.set_title_text(GameConfig.TEXT_MODE_STORY)
	sty_btn.pressed.connect(func() -> void: story_selected.emit())
	_story_btn = sty_btn
	_story_title_label = sty_btn.get_title_label()
	column.add_child(_story_btn)

	_grids_btn = _create_mode_card(
		GameConfig.TEXT_MODE_GRIDS,
		GameConfig.TEXT_MODE_GRIDS_SUB,
		UIStyles.ButtonVariant.SECONDARY
	)
	_grids_btn.pressed.connect(_on_grids_pressed)
	if not GameConfig.ENABLE_GRIDS_MODE:
		_grids_btn.visible = false
		_grids_btn.disabled = true
		_grids_btn.focus_mode = Control.FOCUS_NONE
	column.add_child(_grids_btn)


func _create_mode_card(
	title_text: String,
	subtitle_text: String,
	variant: UIStyles.ButtonVariant
) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(440.0, 114.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyles.apply_button_style(btn, variant)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	btn.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = title_text
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	vbox.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = subtitle_text
	sub_lbl.visible = false
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_lbl.add_theme_font_size_override("font_size", 18)
	sub_lbl.add_theme_color_override("font_color", GameConfig.TEXT_MUTED if variant == UIStyles.ButtonVariant.SECONDARY else GameConfig.TEXT_PRIMARY)
	vbox.add_child(sub_lbl)

	if variant == UIStyles.ButtonVariant.PRIMARY:
		_infinite_title_label = title_lbl
		_infinite_sub_label = sub_lbl
	elif title_text == GameConfig.TEXT_RANDOM_SHAPES:
		_shapes_title_label = title_lbl
		_shapes_sub_label = sub_lbl
	elif title_text == GameConfig.TEXT_MODE_STORY:
		_story_title_label = title_lbl

	return btn


func _build_shapes_page() -> void:
	_shapes_page = VBoxContainer.new()
	_shapes_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shapes_page.mouse_filter = Control.MOUSE_FILTER_PASS
	_shapes_page.add_theme_constant_override("separation", 20)
	_shapes_page.visible = false
	_safe_container.add_child(_shapes_page)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_shapes_page.add_child(header)

	_picker_back_btn = Button.new()
	_picker_back_btn.text = GameConfig.TEXT_BTN_BACK
	_picker_back_btn.custom_minimum_size = Vector2(120.0, 56.0)
	_picker_back_btn.add_theme_font_size_override("font_size", 22)
	UIStyles.apply_button_style(_picker_back_btn, UIStyles.ButtonVariant.SECONDARY)
	_picker_back_btn.pressed.connect(_on_back_to_home_pressed)
	header.add_child(_picker_back_btn)

	var picker_title: Label = Label.new()
	picker_title.text = GameConfig.TEXT_SHAPE_PICKER_TITLE
	picker_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	picker_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker_title.add_theme_font_size_override("font_size", 30)
	picker_title.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	header.add_child(picker_title)

	var balance_spacer: Control = Control.new()
	balance_spacer.custom_minimum_size = Vector2(120.0, 56.0)
	header.add_child(balance_spacer)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shapes_page.add_child(scroll)

	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	_random_shapes_btn = Button.new()
	_random_shapes_btn.custom_minimum_size = Vector2(0.0, 84.0)
	_random_shapes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_random_shapes_btn.tooltip_text = GameConfig.TEXT_RANDOM_SHAPES_SUB
	UIStyles.apply_button_style(_random_shapes_btn, UIStyles.ButtonVariant.PRIMARY)
	_random_shapes_btn.pressed.connect(_on_random_shapes_pressed)
	content.add_child(_random_shapes_btn)

	var random_margin: MarginContainer = MarginContainer.new()
	random_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	random_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	random_margin.add_theme_constant_override("margin_left", 16)
	random_margin.add_theme_constant_override("margin_right", 16)
	random_margin.add_theme_constant_override("margin_top", 8)
	random_margin.add_theme_constant_override("margin_bottom", 8)
	_random_shapes_btn.add_child(random_margin)

	var random_row: HBoxContainer = HBoxContainer.new()
	random_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	random_row.add_theme_constant_override("separation", 14)
	random_margin.add_child(random_row)

	var random_icon: RandomShapesIcon = RandomShapesIcon.new()
	random_icon.custom_minimum_size = Vector2(56.0, 56.0)
	random_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	random_row.add_child(random_icon)

	var random_text: VBoxContainer = VBoxContainer.new()
	random_text.alignment = BoxContainer.ALIGNMENT_CENTER
	random_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	random_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	random_text.add_theme_constant_override("separation", 2)
	random_row.add_child(random_text)

	var random_title: Label = Label.new()
	random_title.text = GameConfig.TEXT_RANDOM_SHAPES
	random_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	random_title.add_theme_font_size_override("font_size", 23)
	random_title.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	random_text.add_child(random_title)

	var random_subtitle: Label = Label.new()
	random_subtitle.text = GameConfig.TEXT_RANDOM_SHAPES_SUB
	random_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	random_subtitle.add_theme_font_size_override("font_size", 15)
	random_subtitle.add_theme_color_override("font_color", GameConfig.TEXT_MUTED)
	random_text.add_child(random_subtitle)

	_random_shapes_badge = Label.new()
	_random_shapes_badge.text = GameConfig.TEXT_BADGE_CLEARED_FMT % 0
	_random_shapes_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_random_shapes_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_random_shapes_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_random_shapes_badge.add_theme_font_size_override("font_size", 16)
	_random_shapes_badge.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	random_row.add_child(_random_shapes_badge)

	_shape_grid = GridContainer.new()
	_shape_grid.columns = 2
	_shape_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shape_grid.add_theme_constant_override("h_separation", 16)
	_shape_grid.add_theme_constant_override("v_separation", 16)
	content.add_child(_shape_grid)


func _build_grids_page() -> void:
	_grids_page = VBoxContainer.new()
	_grids_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grids_page.mouse_filter = Control.MOUSE_FILTER_PASS
	_grids_page.add_theme_constant_override("separation", 20)
	_grids_page.visible = false
	if not GameConfig.ENABLE_GRIDS_MODE:
		_grids_page.process_mode = Node.PROCESS_MODE_DISABLED
	_safe_container.add_child(_grids_page)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_grids_page.add_child(header)

	_grids_back_btn = Button.new()
	_grids_back_btn.text = GameConfig.TEXT_BTN_BACK
	_grids_back_btn.custom_minimum_size = Vector2(120.0, 56.0)
	_grids_back_btn.add_theme_font_size_override("font_size", 22)
	UIStyles.apply_button_style(_grids_back_btn, UIStyles.ButtonVariant.SECONDARY)
	_grids_back_btn.pressed.connect(_on_back_to_home_pressed)
	header.add_child(_grids_back_btn)

	var title_lbl: Label = Label.new()
	title_lbl.text = GameConfig.TEXT_GRIDS_TITLE
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	header.add_child(title_lbl)

	var balance_spacer: Control = Control.new()
	balance_spacer.custom_minimum_size = Vector2(120.0, 56.0)
	header.add_child(balance_spacer)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grids_page.add_child(scroll)

	var content_col: VBoxContainer = VBoxContainer.new()
	content_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_col.add_theme_constant_override("separation", 16)
	scroll.add_child(content_col)

	_presets_box = VBoxContainer.new()
	_presets_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_presets_box.add_theme_constant_override("separation", 14)
	content_col.add_child(_presets_box)

	_preset_badge_labels.clear()
	for preset: Dictionary in GridPresets.get_presets():
		var w: int = int(preset["width"])
		var h: int = int(preset["height"])
		var difficulty: String = str(preset["difficulty"])
		var grid_key: String = "%dx%d" % [w, h]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0.0, 74.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIStyles.apply_button_style(btn, UIStyles.ButtonVariant.SECONDARY)
		btn.pressed.connect(_on_grid_preset_pressed.bind(w, h))
		_presets_box.add_child(btn)

		var row_margin: MarginContainer = MarginContainer.new()
		row_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		row_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_margin.add_theme_constant_override("margin_left", 22)
		row_margin.add_theme_constant_override("margin_right", 22)
		btn.add_child(row_margin)

		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		row_margin.add_child(row)

		var title_preset: Label = Label.new()
		title_preset.text = GameConfig.TEXT_GRID_PRESET_FMT % [w, h, difficulty]
		title_preset.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_preset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_preset.add_theme_font_size_override("font_size", 24)
		title_preset.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
		row.add_child(title_preset)

		var badge: Label = Label.new()
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", GameConfig.RUNE_CYAN)
		row.add_child(badge)
		_preset_badge_labels[grid_key] = badge

	var custom_card: PanelContainer = PanelContainer.new()
	custom_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIStyles.apply_popup_card(custom_card)
	content_col.add_child(custom_card)

	var custom_vbox: VBoxContainer = VBoxContainer.new()
	custom_vbox.add_theme_constant_override("separation", 14)
	custom_card.add_child(custom_vbox)

	var custom_title: Label = Label.new()
	custom_title.text = GameConfig.TEXT_GRID_CUSTOM_TITLE
	custom_title.add_theme_font_size_override("font_size", 24)
	custom_title.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	custom_vbox.add_child(custom_title)

	var input_row: HBoxContainer = HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 10)
	custom_vbox.add_child(input_row)

	var width_field: Dictionary = _create_numeric_field(GameConfig.TEXT_GRID_WIDTH_LABEL)
	_custom_width_input = width_field["input"] as LineEdit
	input_row.add_child(width_field["container"] as Control)

	var cross_lbl: Label = Label.new()
	cross_lbl.text = "×"
	cross_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cross_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	cross_lbl.custom_minimum_size = Vector2(20.0, 56.0)
	cross_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cross_lbl.add_theme_font_size_override("font_size", 24)
	cross_lbl.add_theme_color_override("font_color", GameConfig.TEXT_MUTED)
	input_row.add_child(cross_lbl)

	var height_field: Dictionary = _create_numeric_field(GameConfig.TEXT_GRID_HEIGHT_LABEL)
	_custom_height_input = height_field["input"] as LineEdit
	input_row.add_child(height_field["container"] as Control)

	_custom_play_btn = Button.new()
	_custom_play_btn.text = GameConfig.TEXT_GRID_PLAY
	_custom_play_btn.custom_minimum_size = Vector2(128.0, 56.0)
	_custom_play_btn.size_flags_vertical = Control.SIZE_SHRINK_END
	_custom_play_btn.add_theme_font_size_override("font_size", 24)
	UIStyles.apply_button_style(_custom_play_btn, UIStyles.ButtonVariant.PRIMARY)
	_custom_play_btn.pressed.connect(_on_custom_play_pressed)
	input_row.add_child(_custom_play_btn)

	_custom_error_label = Label.new()
	_custom_error_label.visible = false
	_custom_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_custom_error_label.add_theme_font_size_override("font_size", 18)
	_custom_error_label.add_theme_color_override("font_color", GameConfig.ERROR_COLOR)
	custom_vbox.add_child(_custom_error_label)


func _create_numeric_field(label_text: String) -> Dictionary:
	var field_col: VBoxContainer = VBoxContainer.new()
	field_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_col.add_theme_constant_override("separation", 6)

	var caption: Label = Label.new()
	caption.text = label_text
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", GameConfig.TEXT_MUTED)
	field_col.add_child(caption)

	var input: LineEdit = LineEdit.new()
	input.text = "12"
	input.placeholder_text = GameConfig.TEXT_GRID_PLACEHOLDER
	input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.max_length = 4
	input.custom_minimum_size = Vector2(0.0, 56.0)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.add_theme_font_size_override("font_size", 22)
	input.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	input.add_theme_color_override("font_placeholder_color", GameConfig.TEXT_MUTED)

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = GameConfig.BG_COLOR
	normal_style.border_color = GameConfig.SURFACE_BORDER
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(10)
	normal_style.content_margin_left = 10.0
	normal_style.content_margin_right = 10.0

	var focus_style: StyleBoxFlat = StyleBoxFlat.new()
	focus_style.bg_color = GameConfig.BG_COLOR
	focus_style.border_color = GameConfig.RUNE_CYAN
	focus_style.set_border_width_all(2)
	focus_style.set_corner_radius_all(10)
	focus_style.content_margin_left = 10.0
	focus_style.content_margin_right = 10.0

	input.add_theme_stylebox_override(&"normal", normal_style)
	input.add_theme_stylebox_override(&"focus", focus_style)
	input.text_changed.connect(_on_custom_input_changed)
	input.text_submitted.connect(_on_custom_input_submitted)
	field_col.add_child(input)

	return {
		"container": field_col,
		"input": input,
	}


func _rebuild_shape_cards(
	shapes: Array[ShapeDefinition],
	cleared_counts: Dictionary[String, int]
) -> void:
	if _shape_grid == null:
		return
	for child: Node in _shape_grid.get_children():
		_shape_grid.remove_child(child)
		child.queue_free()

	for i: int in range(shapes.size()):
		var shape: ShapeDefinition = shapes[i]
		var card: Button = Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0.0, 224.0)
		UIStyles.apply_button_style(card, UIStyles.ButtonVariant.SECONDARY)
		card.pressed.connect(_on_shape_card_pressed.bind(shape.id))
		_shape_grid.add_child(card)

		var margin: MarginContainer = MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 14)
		margin.add_theme_constant_override("margin_right", 14)
		margin.add_theme_constant_override("margin_top", 14)
		margin.add_theme_constant_override("margin_bottom", 14)
		card.add_child(margin)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 8)
		margin.add_child(vbox)

		var preview: ShapePreview = ShapePreview.new()
		preview.custom_minimum_size = Vector2(116.0, 116.0)
		preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		preview.set_shape(shape)
		vbox.add_child(preview)

		var name_lbl: Label = Label.new()
		name_lbl.text = shape.display_name
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_size_override("font_size", 24)
		name_lbl.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
		vbox.add_child(name_lbl)

		var cleared: int = maxi(0, int(cleared_counts.get(shape.id, 0)))
		var cleared_lbl: Label = Label.new()
		cleared_lbl.text = (GameConfig.TEXT_BADGE_CLEARED_FMT % cleared) if cleared > 0 else (GameConfig.TEXT_SHAPE_CLEARED_FMT % 0)
		cleared_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cleared_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cleared_lbl.add_theme_font_size_override("font_size", 17)
		cleared_lbl.add_theme_color_override("font_color", GameConfig.RUNE_CYAN if cleared > 0 else GameConfig.TEXT_MUTED)
		vbox.add_child(cleared_lbl)


func _clear_custom_error() -> void:
	if _custom_error_label != null:
		_custom_error_label.text = ""
		_custom_error_label.visible = false


func _on_settings_pressed() -> void:
	settings_requested.emit()


func _on_infinite_pressed() -> void:
	infinite_selected.emit()


func _on_levels_pressed() -> void:
	levels_menu_requested.emit()


func _on_shapes_pressed() -> void:
	random_shapes_selected.emit()


func _on_grids_pressed() -> void:
	grids_menu_requested.emit()


func _on_grid_preset_pressed(w: int, h: int) -> void:
	_clear_custom_error()
	grid_selected.emit(w, h)


func _on_custom_play_pressed() -> void:
	var w_text: String = _custom_width_input.text if _custom_width_input != null else ""
	var h_text: String = _custom_height_input.text if _custom_height_input != null else ""
	var res: Dictionary = GridPresets.validate_custom_dimensions(w_text, h_text)
	if not bool(res["valid"]):
		if _custom_error_label != null:
			_custom_error_label.text = str(res["error"])
			_custom_error_label.visible = true
		return
	_clear_custom_error()
	grid_selected.emit(int(res["width"]), int(res["height"]))


func _on_custom_input_changed(_new_text: String) -> void:
	_clear_custom_error()


func _on_custom_input_submitted(_text: String) -> void:
	_on_custom_play_pressed()


func _on_shape_card_pressed(shape_id: String) -> void:
	shape_selected.emit(shape_id)


func _on_random_shapes_pressed() -> void:
	random_shapes_selected.emit()


func _on_back_to_home_pressed() -> void:
	back_to_home_requested.emit()
