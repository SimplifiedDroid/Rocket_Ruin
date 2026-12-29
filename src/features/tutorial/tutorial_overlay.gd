class_name TutorialOverlay
extends Control

signal story_intro_dismissed()

const STORY_INTRO_TEXT: String = "Clear the outer arrows before the chamber fills. Blocked taps speed up the hazard."
const ZOOM_TIP_TEXT: String = "Pinch to zoom · Drag to pan"
const ZOOM_TIP_DURATION_SEC: float = 3.5

var _colors: AppColors = AppColors.dark()
var _reduced_motion: bool = false
var _tutorial_active: bool = false
var _story_intro_active: bool = false
var _zoom_tip_active: bool = false
var _zoom_tip_timer: float = 0.0
var _anim_time: float = 0.0
var _target_screen_pos: Vector2 = Vector2.ZERO
var _target_radius: float = 28.0
var _has_target: bool = false

var _banner_panel: PanelContainer = null
var _step_label: Label = null
var _prompt_label: Label = null
var _story_panel: PanelContainer = null
var _story_label: Label = null
var _story_got_it_btn: Button = null
var _zoom_panel: PanelContainer = null
var _zoom_label: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40
	visible = false
	_build_ui()
	set_process(false)


func _build_ui() -> void:
	if _banner_panel != null:
		return

	_banner_panel = PanelContainer.new()
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_panel.offset_left = 24.0
	_banner_panel.offset_right = -24.0
	_banner_panel.offset_top = 132.0
	_banner_panel.offset_bottom = 224.0
	var banner_hbox: HBoxContainer = HBoxContainer.new()
	banner_hbox.add_theme_constant_override("separation", 14)
	_banner_panel.add_child(banner_hbox)

	_step_label = Label.new()
	_step_label.text = "1 / 4"
	_step_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_step_label.add_theme_font_size_override("font_size", 20)
	_step_label.custom_minimum_size = Vector2(58.0, 0.0)
	banner_hbox.add_child(_step_label)

	_prompt_label = Label.new()
	_prompt_label.text = ""
	_prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_label.add_theme_font_size_override("font_size", 20)
	banner_hbox.add_child(_prompt_label)
	add_child(_banner_panel)

	_story_panel = PanelContainer.new()
	_story_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_story_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_story_panel.offset_left = 24.0
	_story_panel.offset_right = -24.0
	_story_panel.offset_top = 132.0
	_story_panel.offset_bottom = 264.0
	_story_panel.visible = false
	var story_vbox: VBoxContainer = VBoxContainer.new()
	story_vbox.add_theme_constant_override("separation", 12)
	_story_panel.add_child(story_vbox)

	_story_label = Label.new()
	_story_label.text = STORY_INTRO_TEXT
	_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_label.add_theme_font_size_override("font_size", 19)
	story_vbox.add_child(_story_label)

	_story_got_it_btn = Button.new()
	_story_got_it_btn.text = "Got It"
	_story_got_it_btn.custom_minimum_size = Vector2(140.0, 48.0)
	_story_got_it_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_story_got_it_btn.pressed.connect(func() -> void:
		dismiss_story_intro()
	)
	story_vbox.add_child(_story_got_it_btn)
	add_child(_story_panel)

	_zoom_panel = PanelContainer.new()
	_zoom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_zoom_panel.offset_left = 48.0
	_zoom_panel.offset_right = -48.0
	_zoom_panel.offset_bottom = -124.0
	_zoom_panel.offset_top = -180.0
	_zoom_panel.visible = false
	_zoom_label = Label.new()
	_zoom_label.text = ZOOM_TIP_TEXT
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_label.add_theme_font_size_override("font_size", 18)
	_zoom_panel.add_child(_zoom_label)
	add_child(_zoom_panel)

	apply_theme(_colors)


func apply_theme(c: AppColors) -> void:
	_colors = c
	if _banner_panel == null:
		return
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = c.surface
	panel_style.border_color = c.border
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	_banner_panel.add_theme_stylebox_override(&"panel", panel_style)
	_story_panel.add_theme_stylebox_override(&"panel", panel_style.duplicate() as StyleBoxFlat)
	_zoom_panel.add_theme_stylebox_override(&"panel", panel_style.duplicate() as StyleBoxFlat)

	_step_label.add_theme_color_override(&"font_color", c.hint)
	_prompt_label.add_theme_color_override(&"font_color", c.text_primary)
	_story_label.add_theme_color_override(&"font_color", c.text_primary)
	_zoom_label.add_theme_color_override(&"font_color", c.text_primary)

	var btn_style: StyleBoxFlat = StyleBoxFlat.new()
	btn_style.bg_color = c.accent
	btn_style.set_corner_radius_all(10)
	btn_style.content_margin_left = 20.0
	btn_style.content_margin_right = 20.0
	btn_style.content_margin_top = 10.0
	btn_style.content_margin_bottom = 10.0
	_story_got_it_btn.add_theme_stylebox_override(&"normal", btn_style)
	_story_got_it_btn.add_theme_stylebox_override(&"hover", btn_style)
	_story_got_it_btn.add_theme_stylebox_override(&"pressed", btn_style)
	_story_got_it_btn.add_theme_color_override(&"font_color", c.on_accent)
	_story_got_it_btn.add_theme_color_override(&"font_hover_color", c.on_accent)
	_story_got_it_btn.add_theme_color_override(&"font_pressed_color", c.on_accent)
	queue_redraw()


func show_tutorial_step(
	step_idx: int,
	prompt_text: String,
	target_screen_pos: Vector2,
	target_radius: float,
	top_offset: float,
	reduced_motion: bool,
	c: AppColors
) -> void:
	_build_ui()
	_tutorial_active = true
	_reduced_motion = reduced_motion
	_target_screen_pos = target_screen_pos
	_target_radius = maxf(20.0, target_radius)
	_has_target = target_screen_pos != Vector2.ZERO
	_banner_panel.offset_top = top_offset
	_banner_panel.offset_bottom = top_offset + 84.0
	_banner_panel.visible = true
	_story_panel.visible = false
	_step_label.text = "%d / %d" % [clampi(step_idx + 1, 1, TutorialScript.TOTAL_STEPS), TutorialScript.TOTAL_STEPS]
	_prompt_label.text = prompt_text
	apply_theme(c)
	visible = true
	set_process(not _reduced_motion)
	queue_redraw()


func update_blocked_feedback(message: String) -> void:
	if _prompt_label != null:
		_prompt_label.text = message


func update_target(target_screen_pos: Vector2, target_radius: float) -> void:
	_target_screen_pos = target_screen_pos
	_target_radius = maxf(20.0, target_radius)
	_has_target = target_screen_pos != Vector2.ZERO
	queue_redraw()


func hide_tutorial() -> void:
	_tutorial_active = false
	_has_target = false
	if _banner_panel != null:
		_banner_panel.visible = false
	_sync_visibility()
	queue_redraw()


func show_story_intro(top_offset: float, c: AppColors) -> void:
	_build_ui()
	_story_intro_active = true
	_story_panel.offset_top = top_offset
	_story_panel.offset_bottom = top_offset + 128.0
	_story_panel.visible = true
	_banner_panel.visible = false
	apply_theme(c)
	visible = true
	_sync_process()


func dismiss_story_intro() -> void:
	if not _story_intro_active:
		return
	_story_intro_active = false
	if _story_panel != null:
		_story_panel.visible = false
	_sync_visibility()
	story_intro_dismissed.emit()


func is_story_intro_visible() -> bool:
	return _story_intro_active


func show_zoom_tip(bottom_margin: float, c: AppColors) -> void:
	_build_ui()
	_zoom_tip_active = true
	_zoom_tip_timer = ZOOM_TIP_DURATION_SEC
	_zoom_panel.modulate.a = 1.0
	_zoom_panel.offset_bottom = -bottom_margin
	_zoom_panel.offset_top = -(bottom_margin + 52.0)
	_zoom_panel.visible = true
	apply_theme(c)
	visible = true
	set_process(true)


func hide_all() -> void:
	_tutorial_active = false
	_story_intro_active = false
	_zoom_tip_active = false
	_has_target = false
	if _banner_panel != null:
		_banner_panel.visible = false
	if _story_panel != null:
		_story_panel.visible = false
	if _zoom_panel != null:
		_zoom_panel.visible = false
	visible = false
	set_process(false)
	queue_redraw()


func _sync_visibility() -> void:
	visible = _tutorial_active or _story_intro_active or _zoom_tip_active
	_sync_process()


func _sync_process() -> void:
	set_process(_zoom_tip_active or (_tutorial_active and not _reduced_motion))


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if _tutorial_active and not _reduced_motion:
		_anim_time += dt
		queue_redraw()

	if _zoom_tip_active:
		_zoom_tip_timer -= dt
		if _zoom_tip_timer <= 0.0:
			_zoom_tip_active = false
			if _zoom_panel != null:
				_zoom_panel.visible = false
			_sync_visibility()
		elif _zoom_tip_timer < 0.8 and _zoom_panel != null:
			_zoom_panel.modulate.a = clampf(_zoom_tip_timer / 0.8, 0.0, 1.0)


func _draw() -> void:
	if not _tutorial_active or not _has_target:
		return
	var pulse: float = 0.0 if _reduced_motion else sin(_anim_time * 4.5)
	var ring_r: float = _target_radius + pulse * 5.0
	var ring_col: Color = _colors.hint
	ring_col.a = 0.85 if _reduced_motion else (0.70 + 0.25 * (pulse * 0.5 + 0.5))
	draw_arc(_target_screen_pos, ring_r, 0.0, TAU, 36, ring_col, 4.0, true)

	# Procedural vector chevron pointer bobbing above the target ring
	var bob: float = 0.0 if _reduced_motion else pulse * 4.0
	var tip: Vector2 = _target_screen_pos + Vector2(0.0, -(ring_r + 8.0 + bob))
	var pts: PackedVector2Array = PackedVector2Array([
		tip,
		tip + Vector2(-10.0, -12.0),
		tip + Vector2(10.0, -12.0),
	])
	draw_colored_polygon(pts, ring_col)
