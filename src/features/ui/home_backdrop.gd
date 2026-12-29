class_name HomeBackdrop
extends Control

const OPTIONAL_ART_PATH: String = "res://assets/art/home_bg.png"

var _colors: AppColors = AppColors.dark()
var _reduced_motion: bool = false
var _anim_time: float = 0.0
var _art_rect: TextureRect = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(OPTIONAL_ART_PATH):
		var tex: Texture2D = load(OPTIONAL_ART_PATH) as Texture2D
		if tex != null:
			_art_rect = TextureRect.new()
			_art_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_art_rect.texture = tex
			_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_art_rect)
	set_process(visible and not _reduced_motion and _art_rect == null)


func set_reduced_motion(enabled: bool) -> void:
	_reduced_motion = enabled
	set_process(visible and not _reduced_motion and _art_rect == null)


func set_active(active: bool) -> void:
	visible = active
	set_process(active and not _reduced_motion and _art_rect == null)
	if active:
		queue_redraw()


func apply_colors(c: AppColors) -> void:
	_colors = c
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or _reduced_motion or _art_rect != null:
		set_process(false)
		return
	_anim_time += minf(delta, 0.05)
	queue_redraw()


func _draw() -> void:
	if size.x < 16.0 or size.y < 16.0:
		return
	if _art_rect != null:
		draw_rect(Rect2(Vector2.ZERO, size), _colors.overlay, true)
		return

	# Smooth vertical sky gradient
	var bands: int = 16
	var band_h: float = size.y / float(bands)
	for i: int in range(bands):
		var t: float = float(i) / float(bands - 1)
		draw_rect(Rect2(0.0, float(i) * band_h, size.x, band_h + 1.0), _colors.sky_top.lerp(_colors.sky_bottom, t), true)

	if _colors.is_dark:
		# Starry Lofi Night: pastel crescent moon + twinkling stars
		var mc: Vector2 = Vector2(size.x * 0.20, size.y * 0.14)
		draw_circle(mc, 30.0, _colors.backdrop_glow)
		draw_circle(mc, 22.0, _colors.emblem_flame_inner)
		draw_circle(mc + Vector2(8.0, -6.0), 19.0, _colors.sky_top)
		for i: int in range(10):
			var sx: float = fmod(float(i * 137 + 41), size.x)
			var sy: float = fmod(float(i * 89 + 53), size.y * 0.55)
			var twinkle: float = 2.0 if _reduced_motion else (1.5 + 1.2 * absf(sin(_anim_time * 1.5 + float(i))))
			draw_circle(Vector2(sx, sy), twinkle, _colors.emblem_flame_inner)
	else:
		# Sunny Morning: warm sun glow behind puffy clouds
		draw_circle(Vector2(size.x * 0.5, size.y * 0.24), size.x * 0.44, _colors.backdrop_glow)

	# Puffy multi-circle drifting clouds
	var drift: float = 0.0 if _reduced_motion else fmod(_anim_time * 8.0, size.x + 220.0)
	_draw_cloud(Vector2(fmod(drift + size.x * 0.18, size.x + 200.0) - 100.0, size.y * 0.18), 1.0)
	_draw_cloud(Vector2(fmod(drift * 0.65 + size.x * 0.72, size.x + 200.0) - 100.0, size.y * 0.30), 0.8)

	# Layered rolling hills
	draw_circle(Vector2(size.x * 0.22, size.y * 0.96), size.x * 0.52, _colors.backdrop_hill_far)
	draw_circle(Vector2(size.x * 0.82, size.y * 0.98), size.x * 0.48, _colors.backdrop_hill_near)

	# Charming miniature mossy ruin arch + swaying coral pennant flag on lower-right hill
	var rx: float = size.x - 104.0
	var ry: float = size.y - 168.0
	draw_rect(Rect2(rx, ry + 18.0, 58.0, 74.0), _colors.backdrop_ruin_fill, true)
	draw_circle(Vector2(rx + 29.0, ry + 92.0), 16.0, _colors.backdrop_hill_near)
	draw_circle(Vector2(rx + 12.0, ry + 18.0), 11.0, _colors.backdrop_ruin_moss)
	draw_circle(Vector2(rx + 46.0, ry + 20.0), 9.0, _colors.backdrop_ruin_moss)
	var flag_wave: float = 0.0 if _reduced_motion else sin(_anim_time * 3.0) * 3.0
	draw_line(Vector2(rx + 29.0, ry + 18.0), Vector2(rx + 29.0, ry - 8.0), _colors.backdrop_ruin_fill, 2.5, true)
	var flag_pts: PackedVector2Array = PackedVector2Array([
		Vector2(rx + 29.0, ry - 8.0),
		Vector2(rx + 50.0, ry - 2.0 + flag_wave),
		Vector2(rx + 29.0, ry + 4.0),
	])
	draw_colored_polygon(flag_pts, _colors.backdrop_flag)


func _draw_cloud(c: Vector2, sc: float) -> void:
	draw_circle(c, 22.0 * sc, _colors.backdrop_cloud)
	draw_circle(c + Vector2(-20.0 * sc, 5.0 * sc), 16.0 * sc, _colors.backdrop_cloud)
	draw_circle(c + Vector2(20.0 * sc, 6.0 * sc), 17.0 * sc, _colors.backdrop_cloud)
