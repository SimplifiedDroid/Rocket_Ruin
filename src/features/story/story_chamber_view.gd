class_name StoryChamberView
extends Control

var _event_type: int = StoryProgression.EventType.FLOOD_RESCUE
var _hazard_progress: float = 0.0
var _anim_time: float = 0.0
var _relief_flash: float = 0.0
var _won: bool = false
var _paused: bool = false
var _reduced_motion: bool = false
var _palette: Dictionary = ThemePalette.get_palette(ThemePalette.THEME_BLACK)

var _scratch_wave: PackedVector2Array = PackedVector2Array()
var _scratch_cat_ears: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	visible = false
	set_process(false)
	_scratch_wave.resize(14)
	_scratch_cat_ears.resize(3)


func configure_event(event_type: int, p_reduced_motion: bool = false) -> void:
	_event_type = event_type
	_hazard_progress = 0.0
	_anim_time = 0.0
	_relief_flash = 0.0
	_won = false
	_paused = false
	_reduced_motion = p_reduced_motion
	visible = true
	set_process(not _reduced_motion)
	queue_redraw()


func set_hazard_progress(progress: float) -> void:
	_hazard_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func trigger_relief_pulse() -> void:
	_relief_flash = 1.0
	queue_redraw()


func trigger_rescue_win() -> void:
	_won = true
	_relief_flash = 1.0
	set_process(false)
	queue_redraw()


func set_paused(paused: bool) -> void:
	_paused = paused
	set_process(visible and not _paused and not _won and not _reduced_motion)


func apply_theme(palette: Dictionary) -> void:
	_palette = palette
	queue_redraw()


func hide_chamber() -> void:
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	if not visible or _paused or _won or _reduced_motion:
		set_process(false)
		return
	var dt: float = minf(delta, 0.05)
	_anim_time += dt
	if _relief_flash > 0.0:
		_relief_flash = maxf(0.0, _relief_flash - dt * 3.0)
	queue_redraw()


func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0:
		return
	match _event_type:
		StoryProgression.EventType.CORE_MELTDOWN:
			_draw_core_meltdown()
		StoryProgression.EventType.AIRLOCK_SEAL:
			_draw_airlock_seal()
		_:
			_draw_flood_rescue()

	var border_col: Color = (_palette["cleared_accent"] as Color) if _won else (_palette["border_strong"] as Color)
	if _relief_flash > 0.05 and not _won:
		border_col = border_col.lerp(_palette["hint"] as Color, _relief_flash * 0.7)
	draw_rect(Rect2(Vector2.ZERO, size), border_col, false, 3.0)


func _draw_flood_rescue() -> void:
	# Crisp pale-blue chamber interior
	draw_rect(Rect2(Vector2.ZERO, size), Color("#F0F9FF"), true)

	var water_ratio: float = 0.0 if _won else clampf(_hazard_progress, 0.0, 1.0)
	var water_top: float = size.y * (1.0 - water_ratio * 0.88)

	# Top-right water pipe
	var pipe_rect: Rect2 = Rect2(size.x - 28.0, 0.0, 20.0, 22.0)
	draw_rect(pipe_rect, Color("#64748B"), true)
	draw_rect(pipe_rect, Color("#334155"), false, 1.5)
	if not _won and water_ratio < 0.99:
		draw_rect(Rect2(size.x - 22.0, 22.0, 8.0, maxf(0.0, water_top - 22.0)), Color("#0EA5E9", 0.75), true)

	# Rising wave-topped water
	if water_ratio > 0.01:
		draw_rect(Rect2(0.0, water_top, size.x, size.y - water_top), Color("#0EA5E9", 0.82), true)
		var amp: float = 0.0 if _reduced_motion else 3.5
		for i: int in range(12):
			var t: float = float(i) / 11.0
			var wx: float = t * size.x
			var wy: float = water_top + sin(_anim_time * 5.0 + t * 8.0) * amp
			_scratch_wave[i] = Vector2(wx, wy)
		_scratch_wave[12] = Vector2(size.x, size.y)
		_scratch_wave[13] = Vector2(0.0, size.y)
		draw_colored_polygon(_scratch_wave, Color("#0284C7", 0.65))

	# Rocky pedestal
	var ped_w: float = size.x * 0.42
	var ped_h: float = size.y * 0.16
	var ped_x: float = (size.x - ped_w) * 0.5
	var ped_y: float = size.y - ped_h - 4.0
	draw_rect(Rect2(ped_x, ped_y, ped_w, ped_h), Color("#64748B"), true)
	draw_rect(Rect2(ped_x, ped_y, ped_w, ped_h), Color("#334155"), false, 1.5)

	# Vector orange cat
	var shiver: float = 0.0
	if not _won and not _reduced_motion and _hazard_progress > 0.65:
		shiver = sin(_anim_time * 32.0) * 2.0
	var jump: float = -6.0 if _won else 0.0
	var cat_c: Vector2 = Vector2(size.x * 0.5 + shiver, ped_y - 16.0 + jump)
	var cat_col: Color = Color("#F97316")
	draw_circle(cat_c, 15.0, cat_col)
	# Ears
	_scratch_cat_ears[0] = cat_c + Vector2(-13.0, -6.0)
	_scratch_cat_ears[1] = cat_c + Vector2(-10.0, -21.0)
	_scratch_cat_ears[2] = cat_c + Vector2(-2.0, -13.0)
	draw_colored_polygon(_scratch_cat_ears, cat_col)
	_scratch_cat_ears[0] = cat_c + Vector2(13.0, -6.0)
	_scratch_cat_ears[1] = cat_c + Vector2(10.0, -21.0)
	_scratch_cat_ears[2] = cat_c + Vector2(2.0, -13.0)
	draw_colored_polygon(_scratch_cat_ears, cat_col)
	# Eyes
	var eye_r: float = 3.2 if _hazard_progress > 0.65 and not _won else 2.2
	draw_circle(cat_c + Vector2(-5.5, -2.0), eye_r, Color("#1E293B"))
	draw_circle(cat_c + Vector2(5.5, -2.0), eye_r, Color("#1E293B"))


func _draw_core_meltdown() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#111827"), true)
	var center: Vector2 = size * 0.5
	var max_r: float = minf(size.x, size.y) * 0.34
	var core_col: Color = (_palette["hint"] as Color) if _won else Color("#DEC06E").lerp(Color("#F97316"), clampf(_hazard_progress * 1.5, 0.0, 1.0))
	if not _won and _hazard_progress > 0.6:
		core_col = core_col.lerp(Color("#DC2626"), clampf((_hazard_progress - 0.6) / 0.4, 0.0, 1.0))

	var pulse: float = 0.0 if _reduced_motion or _won else sin(_anim_time * (3.0 + _hazard_progress * 10.0)) * 4.0
	draw_arc(center, max_r + pulse, 0.0, TAU, 32, core_col, 4.0, true)
	draw_circle(center, max_r * 0.58, core_col)
	draw_circle(center, max_r * 0.28, Color("#FFFFFF", 0.85))

	# Thermal side bars
	var bar_h: float = size.y * 0.72
	var bar_y: float = (size.y - bar_h) * 0.5
	var fill_h: float = bar_h * (0.15 if _won else _hazard_progress)
	draw_rect(Rect2(10.0, bar_y, 8.0, bar_h), Color("#1F2937"), true)
	draw_rect(Rect2(10.0, bar_y + bar_h - fill_h, 8.0, fill_h), core_col, true)
	draw_rect(Rect2(size.x - 18.0, bar_y, 8.0, bar_h), Color("#1F2937"), true)
	draw_rect(Rect2(size.x - 18.0, bar_y + bar_h - fill_h, 8.0, fill_h), core_col, true)


func _draw_airlock_seal() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0F172A"), true)
	var center: Vector2 = size * 0.5
	var accent: Color = (_palette["cleared_accent"] as Color) if _won else (_palette["hint"] as Color)
	# Astronaut helmet pod
	draw_circle(center + Vector2(0.0, -6.0), minf(size.x, size.y) * 0.24, Color("#E2E8F0"))
	draw_circle(center + Vector2(0.0, -6.0), minf(size.x, size.y) * 0.16, Color("#0F172A"))
	draw_arc(center + Vector2(0.0, -6.0), minf(size.x, size.y) * 0.24, 0.0, TAU, 28, accent, 2.5, true)

	# O2 gauge bar (drains as hazard rises)
	var o2_ratio: float = 1.0 if _won else (1.0 - _hazard_progress)
	var gauge_w: float = size.x * 0.72
	var gauge_x: float = (size.x - gauge_w) * 0.5
	var gauge_y: float = size.y - 24.0
	draw_rect(Rect2(gauge_x, gauge_y, gauge_w, 10.0), Color("#1E293B"), true)
	draw_rect(Rect2(gauge_x, gauge_y, gauge_w * o2_ratio, 10.0), accent, true)
