class_name ArcadeModeButton
extends Button

enum IconKind {
	NONE = -1,
	PLAY = 0,
	SHAPES = 1,
	STORY = 2,
}

var icon_kind: int = IconKind.NONE
var is_hero: bool = false
var is_story: bool = false
var _colors: AppColors = AppColors.dark()
var _reduced_motion: bool = false
var _is_pressed_down: bool = false
var _title_label: Label = null
var _spring_tween: Tween = null


func _ready() -> void:
	custom_minimum_size = Vector2(360.0, 74.0 if is_hero else 68.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_NONE
	button_down.connect(_on_press_down)
	button_up.connect(_on_press_up)
	mouse_exited.connect(_on_press_up)
	_build_content()
	apply_colors(_colors)


func _build_content() -> void:
	if _title_label != null:
		return
	_title_label = Label.new()
	_title_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 28 if is_hero else 25)
	add_child(_title_label)


func set_title_text(title_str: String) -> void:
	_build_content()
	_title_label.text = title_str


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled


func get_title_label() -> Label:
	return _title_label


func apply_colors(c: AppColors) -> void:
	_colors = c
	_build_content()
	var fill: Color = c.hero_btn_fill if is_hero else (c.story_btn_fill if is_story else c.arcade_btn_fill)
	var hover: Color = c.hero_btn_hover if is_hero else (c.story_btn_hover if is_story else c.arcade_btn_hover)
	var pressed: Color = c.hero_btn_pressed if is_hero else (c.story_btn_pressed if is_story else c.arcade_btn_pressed)
	var rim: Color = c.hero_btn_rim if is_hero else (c.story_btn_rim if is_story else c.arcade_btn_rim)
	var lip: Color = c.hero_btn_lip if is_hero else (c.story_btn_lip if is_story else c.arcade_btn_lip)
	var txt: Color = c.hero_btn_text if is_hero else (c.story_btn_text if is_story else c.arcade_btn_text)

	add_theme_stylebox_override(&"normal", _make_pill_box(fill, rim, lip, 5, c.shadow_subtle))
	add_theme_stylebox_override(&"hover", _make_pill_box(hover, rim, lip, 5, c.shadow_subtle))
	add_theme_stylebox_override(&"pressed", _make_pill_box(pressed, rim, lip, 2, c.shadow_subtle))
	add_theme_stylebox_override(&"focus", _make_pill_box(fill, rim, lip, 5, c.shadow_subtle))
	_title_label.add_theme_color_override(&"font_color", txt)
	queue_redraw()


func _make_pill_box(fill: Color, _rim: Color, lip: Color, bottom_w: int, shadow_col: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = lip
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = bottom_w
	sb.set_corner_radius_all(26)
	sb.shadow_color = shadow_col
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 20.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


func _on_press_down() -> void:
	_is_pressed_down = true
	if _title_label != null:
		_title_label.offset_top = 2.0
		_title_label.offset_bottom = 2.0
	if _spring_tween != null:
		_spring_tween.kill()
	if not _reduced_motion:
		pivot_offset = size * 0.5
		scale = Vector2(1.03, 0.93)
	queue_redraw()


func _on_press_up() -> void:
	if not _is_pressed_down:
		return
	_is_pressed_down = false
	if _title_label != null:
		_title_label.offset_top = 0.0
		_title_label.offset_bottom = 0.0
	if _reduced_motion:
		scale = Vector2.ONE
	else:
		if _spring_tween != null:
			_spring_tween.kill()
		_spring_tween = create_tween()
		_spring_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spring_tween.tween_property(self, "scale", Vector2.ONE, 0.18)
	queue_redraw()


func _draw() -> void:
	# Cute marshmallow glossy highlight bean + sparkle dot
	var rim_col: Color = _colors.hero_btn_rim if is_hero else (_colors.story_btn_rim if is_story else _colors.arcade_btn_rim)
	rim_col.a = 0.65
	draw_line(Vector2(24.0, 11.0), Vector2(46.0, 11.0), rim_col, 6.0, true)
	draw_circle(Vector2(56.0, 11.0), 2.5, rim_col)

	if icon_kind == IconKind.NONE:
		return
	var icon_col: Color = _colors.hero_btn_text if is_hero else (_colors.story_btn_text if is_story else _colors.arcade_btn_text)
	var y_nudge: float = 2.0 if _is_pressed_down else 0.0
	var c: Vector2 = Vector2(46.0, size.y * 0.5 - 1.0 + y_nudge)

	if icon_kind == IconKind.PLAY:
		var pts: PackedVector2Array = PackedVector2Array([
			c + Vector2(-8.0, -10.0),
			c + Vector2(11.0, 0.0),
			c + Vector2(-8.0, 10.0),
		])
		draw_colored_polygon(pts, icon_col)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), icon_col, 4.0, true)
	elif icon_kind == IconKind.SHAPES:
		draw_circle(c + Vector2(0.0, -8.0), 6.0, icon_col)
		draw_rect(Rect2(c + Vector2(-12.0, 2.0), Vector2(10.0, 10.0)), icon_col, true)
		var tri: PackedVector2Array = PackedVector2Array([
			c + Vector2(7.0, 1.0),
			c + Vector2(1.0, 12.0),
			c + Vector2(13.0, 12.0),
		])
		draw_colored_polygon(tri, icon_col)
	elif icon_kind == IconKind.STORY:
		draw_rect(Rect2(c + Vector2(-12.0, -9.0), Vector2(11.0, 17.0)), icon_col, false, 2.4)
		draw_rect(Rect2(c + Vector2(1.0, -9.0), Vector2(11.0, 17.0)), icon_col, false, 2.4)
		# Tiny dangling ribbon bookmark
		draw_line(c + Vector2(6.0, 8.0), c + Vector2(6.0, 14.0), icon_col, 3.0, true)
