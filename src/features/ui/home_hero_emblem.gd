class_name HomeHeroEmblem
extends Control

var _colors: AppColors = AppColors.dark()
var _reduced_motion: bool = false
var _anim_time: float = 0.0
var _title_top: Label = null
var _title_bottom: Label = null
var _tagline_label: Label = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(360.0, 200.0)
	_build_labels()
	apply_colors(_colors)
	set_process(visible and not _reduced_motion)


func _build_labels() -> void:
	if _title_top != null:
		return
	_title_top = Label.new()
	_title_top.text = "Rocket"
	_title_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_top.offset_top = 48.0
	_title_top.offset_bottom = 104.0
	_title_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_top.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_top.add_theme_font_size_override("font_size", 46)
	_title_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_top)

	_title_bottom = Label.new()
	_title_bottom.text = "Ruin"
	_title_bottom.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title_bottom.offset_top = 92.0
	_title_bottom.offset_bottom = 152.0
	_title_bottom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_bottom.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_bottom.add_theme_font_size_override("font_size", 50)
	_title_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title_bottom)

	_tagline_label = Label.new()
	_tagline_label.text = GameConfig.TEXT_HOME_TAGLINE
	_tagline_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_tagline_label.offset_top = -36.0
	_tagline_label.offset_bottom = -8.0
	_tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tagline_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tagline_label.add_theme_font_size_override("font_size", 14)
	_tagline_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tagline_label)


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	set_process(visible and not _reduced_motion)


func apply_colors(c: AppColors) -> void:
	_colors = c
	_build_labels()
	_title_top.add_theme_color_override(&"font_color", c.emblem_title_top)
	_title_bottom.add_theme_color_override(&"font_color", c.emblem_title_bottom)
	_tagline_label.add_theme_color_override(&"font_color", c.emblem_tagline_text)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or _reduced_motion:
		set_process(false)
		return
	_anim_time += minf(delta, 0.05)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 120.0 or h < 120.0:
		return

	var bob: float = 0.0 if _reduced_motion else sin(_anim_time * 1.8) * 4.0

	# Rounded cloud-and-wood storybook plaque
	var plaque: Rect2 = Rect2(w * 0.08, 42.0, w * 0.84, 114.0)
	draw_rect(plaque.grow(3.0), _colors.emblem_stone_border, true)
	draw_rect(plaque, _colors.emblem_stone_fill, true)

	# Decorative corner sparkle dots
	for pt: Vector2 in [
		Vector2(plaque.position.x + 12.0, plaque.position.y + 12.0),
		Vector2(plaque.end.x - 12.0, plaque.position.y + 12.0),
		Vector2(plaque.position.x + 12.0, plaque.end.y - 12.0),
		Vector2(plaque.end.x - 12.0, plaque.end.y - 12.0),
	]:
		draw_circle(pt, 3.5, _colors.emblem_rivet)

	# Soft tagline pill
	var sub: Rect2 = Rect2(w * 0.12, h - 38.0, w * 0.76, 30.0)
	draw_rect(sub, _colors.emblem_tagline_bg, true)

	# Pastel puff cloud trail + plump Chibi Rocket soaring gently above the title
	var rc: Vector2 = Vector2(w * 0.5, 22.0 + bob)
	draw_circle(rc + Vector2(-46.0, 12.0), 5.0, _colors.emblem_flame_outer)
	draw_circle(rc + Vector2(-32.0, 8.0), 7.5, _colors.emblem_flame_inner)
	draw_circle(rc + Vector2(-18.0, 5.0), 9.0, _colors.emblem_flame_outer)

	# Stubby fins
	draw_circle(rc + Vector2(-10.0, 10.0), 6.0, _colors.emblem_rocket_nose)
	draw_circle(rc + Vector2(-10.0, -8.0), 6.0, _colors.emblem_rocket_nose)
	# Rounded fuselage
	draw_circle(rc + Vector2(-4.0, 0.0), 12.0, _colors.emblem_rocket_body)
	draw_circle(rc + Vector2(6.0, 0.0), 12.0, _colors.emblem_rocket_body)
	# Cute coral nose cone
	draw_circle(rc + Vector2(15.0, 0.0), 8.5, _colors.emblem_rocket_nose)
	# Porthole window + tiny white reflection dot
	draw_circle(rc + Vector2(4.0, 0.0), 5.5, _colors.emblem_rocket_window)
	draw_circle(rc + Vector2(2.5, -1.8), 1.8, _colors.emblem_rocket_body)
