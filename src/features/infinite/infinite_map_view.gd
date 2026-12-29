class_name InfiniteMapView
extends Control

signal level_selected(level_number: int)
signal back_requested

const NODE_RADIUS: float = 34.0
const FRONTIER_SCALE: float = 1.22
const HIT_RADIUS: float = 48.0
const TAP_DEADZONE_PX: float = 14.0
const WHEEL_IMPULSE_PX_SEC: float = 950.0
const MAX_VELOCITY: float = 4200.0
const MIN_COAST_VELOCITY: float = 12.0
const INERTIA_DECAY_RATE: float = 3.6
const OVERSCROLL_RESISTANCE: float = 0.35
const MAX_OVERSCROLL_PX: float = 90.0
const OVERSCROLL_SPRING_RATE: float = 14.0
const VELOCITY_SAMPLES: int = 8
const VELOCITY_WINDOW_SEC: float = 0.09
const VELOCITY_STALE_SEC: float = 0.08
const CURVE_STEPS: int = 5
const STARLIGHT_DOT_COUNT: int = 28

var _safe_container: Control = null
var _header_bar: HBoxContainer = null
var _back_btn: Button = null
var _best_pill_label: Label = null
var _canvas: _InfiniteMapCanvas = null
var _play_frontier_btn: Button = null

var _highest_level: int = 1
var _stars_by_level: Dictionary[int, int] = {}
var _reduced_motion: bool = false
var _palette: Dictionary = ThemePalette.get_palette(ThemePalette.THEME_BLACK)
var _loaded_start_page: int = 0
var _loaded_end_page: int = 0
var _bg_rect: ColorRect = null


class _InfiniteMapCanvas extends Control:
	var owner_view: InfiniteMapView = null
	var _scroll_y: float = 0.0
	var _overscroll_y: float = 0.0
	var _velocity_y: float = 0.0
	var _pulse_time: float = 0.0
	var _scroll_dirty: bool = false
	var _pointer_down: bool = false
	var _active_touch_id: int = -1
	var _mouse_down: bool = false
	var _pointer_last: Vector2 = Vector2.ZERO
	var _total_drag: float = 0.0
	var _pending_center_level: int = 0

	# Pre-allocated velocity ring buffer (zero allocations)
	var _vel_dy: PackedFloat32Array = PackedFloat32Array()
	var _vel_time: PackedFloat32Array = PackedFloat32Array()
	var _vel_write: int = 0
	var _vel_count: int = 0

	# Pre-allocated _draw() scratch buffers (zero allocations)
	var _scratch_seg: PackedVector2Array = PackedVector2Array()
	var _scratch_star_unit: PackedVector2Array = PackedVector2Array()
	var _scratch_star_draw: PackedVector2Array = PackedVector2Array()
	var _scratch_chevron: PackedVector2Array = PackedVector2Array()
	var _starlight_norm: PackedVector2Array = PackedVector2Array()
	var _cached_font: Font = null

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_process(false)
		_vel_dy.resize(VELOCITY_SAMPLES)
		_vel_time.resize(VELOCITY_SAMPLES)
		_scratch_seg.resize(CURVE_STEPS + 1)
		_scratch_star_unit.resize(10)
		_scratch_star_draw.resize(10)
		_scratch_chevron.resize(3)
		for i: int in range(10):
			var angle: float = -PI * 0.5 + float(i) * (PI / 5.0)
			var rad: float = 1.0 if (i % 2 == 0) else 0.48
			_scratch_star_unit[i] = Vector2(cos(angle) * rad, sin(angle) * rad)

		_starlight_norm.resize(STARLIGHT_DOT_COUNT)
		for i: int in range(STARLIGHT_DOT_COUNT):
			var hx: int = ((i + 1) * 73856093) & 0xFFFF
			var hy: int = ((i + 1) * 19349663) & 0xFFFF
			_starlight_norm[i] = Vector2(float(hx % 1000) / 1000.0, float(hy % 1000) / 1000.0)

		_cached_font = get_theme_default_font()
		if _cached_font == null:
			_cached_font = ThemeDB.fallback_font

		resized.connect(_on_canvas_resized)
		visibility_changed.connect(_on_visibility_changed)

	func _on_canvas_resized() -> void:
		if _pending_center_level > 0 and size.x >= 16.0 and size.y >= 16.0:
			var target_lvl: int = _pending_center_level
			_pending_center_level = 0
			center_on_level(target_lvl)
		else:
			queue_redraw()

	func _on_visibility_changed() -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _reset_velocity_buffer() -> void:
		_vel_write = 0
		_vel_count = 0

	func record_drag_sample(dy: float, now_sec: float) -> void:
		_vel_dy[_vel_write] = dy
		_vel_time[_vel_write] = now_sec
		_vel_write = (_vel_write + 1) % VELOCITY_SAMPLES
		if _vel_count < VELOCITY_SAMPLES:
			_vel_count += 1

	func compute_release_velocity(now_sec: float) -> float:
		if _vel_count == 0:
			return 0.0
		var newest_idx: int = (_vel_write - 1 + VELOCITY_SAMPLES) % VELOCITY_SAMPLES
		var newest_time: float = _vel_time[newest_idx]
		if now_sec - newest_time > VELOCITY_STALE_SEC:
			return 0.0
		var sum_dy: float = 0.0
		var oldest_time: float = newest_time
		for k: int in range(_vel_count):
			var idx: int = (_vel_write - 1 - k + VELOCITY_SAMPLES) % VELOCITY_SAMPLES
			var t_sample: float = _vel_time[idx]
			if now_sec - t_sample > VELOCITY_WINDOW_SEC:
				break
			sum_dy += _vel_dy[idx]
			if t_sample < oldest_time:
				oldest_time = t_sample
		var span: float = maxf(0.016, newest_time - oldest_time)
		return clampf(-sum_dy / span, -MAX_VELOCITY, MAX_VELOCITY)

	func _process(delta: float) -> void:
		if owner_view == null or not owner_view.visible:
			set_process(false)
			return
		var dt: float = minf(delta, 0.05)
		var needs_redraw: bool = false

		if not _pointer_down:
			if absf(_velocity_y) >= MIN_COAST_VELOCITY:
				_scroll_y += _velocity_y * dt
				_velocity_y *= exp(-INERTIA_DECAY_RATE * dt)
				_scroll_dirty = true
				needs_redraw = true
			elif _velocity_y != 0.0:
				_velocity_y = 0.0

			if absf(_overscroll_y) >= 0.5:
				_overscroll_y *= exp(-OVERSCROLL_SPRING_RATE * dt)
				if absf(_overscroll_y) < 0.5:
					_overscroll_y = 0.0
				needs_redraw = true

		if _scroll_dirty:
			_scroll_dirty = false
			_clamp_and_paginate()
			needs_redraw = true

		if not owner_view._reduced_motion:
			_pulse_time += dt
			needs_redraw = true

		if needs_redraw:
			queue_redraw()

		if (
			not _pointer_down
			and _velocity_y == 0.0
			and absf(_overscroll_y) < 0.5
			and not _scroll_dirty
			and owner_view._reduced_motion
		):
			set_process(false)

	func sync_process_state() -> void:
		var active: bool = owner_view != null and owner_view.visible and (
			_pointer_down
			or _scroll_dirty
			or absf(_velocity_y) >= MIN_COAST_VELOCITY
			or absf(_overscroll_y) >= 0.5
			or not owner_view._reduced_motion
		)
		set_process(active)
		if owner_view == null or owner_view._reduced_motion:
			_pulse_time = 0.0
		queue_redraw()

	func center_on_level(level_number: int) -> void:
		if size.x < 16.0 or size.y < 16.0:
			_pending_center_level = level_number
			return
		_pending_center_level = 0
		var bounds: Vector2i = owner_view._get_loaded_level_bounds()
		var cw: float = maxf(InfiniteMapLayout.MIN_CANVAS_WIDTH, size.x)
		var vh: float = maxf(1.0, size.y)
		var pos: Vector2 = InfiniteMapLayout.get_node_position_in_window(level_number, bounds.x, bounds.y, cw)
		_scroll_y = pos.y - vh * 0.5
		_overscroll_y = 0.0
		_velocity_y = 0.0
		_scroll_dirty = false
		_clamp_scroll_only()
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if owner_view == null:
			return
		if event is InputEventScreenTouch:
			var touch: InputEventScreenTouch = event
			if touch.pressed:
				if _active_touch_id == -1:
					_active_touch_id = touch.index
					_pointer_down = true
					_mouse_down = false
					_pointer_last = touch.position
					_total_drag = 0.0
					_velocity_y = 0.0
					_reset_velocity_buffer()
					set_process(true)
			elif touch.index == _active_touch_id:
				var now_sec: float = float(Time.get_ticks_usec()) / 1000000.0
				_active_touch_id = -1
				_pointer_down = false
				if _total_drag < TAP_DEADZONE_PX:
					_velocity_y = 0.0
					_try_activate_at(touch.position)
				else:
					_velocity_y = compute_release_velocity(now_sec)
				sync_process_state()
		elif event is InputEventScreenDrag:
			var drag: InputEventScreenDrag = event
			if _pointer_down and drag.index == _active_touch_id:
				_apply_drag(drag.position)
		elif event is InputEventMouseButton:
			var mouse: InputEventMouseButton = event
			if mouse.device == InputEvent.DEVICE_ID_EMULATION or _active_touch_id != -1:
				return
			if mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
				_velocity_y = clampf(_velocity_y - WHEEL_IMPULSE_PX_SEC, -MAX_VELOCITY, MAX_VELOCITY)
				set_process(true)
				return
			if mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_velocity_y = clampf(_velocity_y + WHEEL_IMPULSE_PX_SEC, -MAX_VELOCITY, MAX_VELOCITY)
				set_process(true)
				return
			if mouse.button_index == MOUSE_BUTTON_LEFT:
				if mouse.pressed:
					_mouse_down = true
					_pointer_down = true
					_pointer_last = mouse.position
					_total_drag = 0.0
					_velocity_y = 0.0
					_reset_velocity_buffer()
					set_process(true)
				elif _mouse_down:
					var now_sec: float = float(Time.get_ticks_usec()) / 1000000.0
					_mouse_down = false
					_pointer_down = false
					if _total_drag < TAP_DEADZONE_PX:
						_velocity_y = 0.0
						_try_activate_at(mouse.position)
					else:
						_velocity_y = compute_release_velocity(now_sec)
					sync_process_state()
		elif event is InputEventMouseMotion:
			var motion: InputEventMouseMotion = event
			if motion.device == InputEvent.DEVICE_ID_EMULATION or _active_touch_id != -1:
				return
			if _mouse_down and _pointer_down:
				_apply_drag(motion.position)

	func _apply_drag(pos: Vector2) -> void:
		var dy: float = pos.y - _pointer_last.y
		_total_drag += pos.distance_to(_pointer_last)
		_pointer_last = pos
		var now_sec: float = float(Time.get_ticks_usec()) / 1000000.0
		record_drag_sample(dy, now_sec)

		var bounds: Vector2i = owner_view._get_loaded_level_bounds()
		var win_h: float = InfiniteMapLayout.get_window_height(bounds.x, bounds.y)
		var max_scroll: float = maxf(0.0, win_h - maxf(1.0, size.y))
		var proposed_y: float = _scroll_y - dy

		if owner_view._loaded_start_page == 0 and proposed_y > max_scroll:
			_scroll_y = max_scroll
			_overscroll_y = clampf(_overscroll_y - dy * OVERSCROLL_RESISTANCE, -MAX_OVERSCROLL_PX, MAX_OVERSCROLL_PX)
		elif owner_view._loaded_end_page >= InfiniteMapLayout.get_max_page_index() and proposed_y < 0.0:
			_scroll_y = 0.0
			_overscroll_y = clampf(_overscroll_y - dy * OVERSCROLL_RESISTANCE, -MAX_OVERSCROLL_PX, MAX_OVERSCROLL_PX)
		else:
			_overscroll_y = 0.0
			_scroll_y = proposed_y

		_scroll_dirty = true
		set_process(true)

	func _clamp_scroll_only() -> void:
		var bounds: Vector2i = owner_view._get_loaded_level_bounds()
		var win_h: float = InfiniteMapLayout.get_window_height(bounds.x, bounds.y)
		var max_scroll: float = maxf(0.0, win_h - maxf(1.0, size.y))
		_scroll_y = clampf(_scroll_y, 0.0, max_scroll)

	func _clamp_and_paginate() -> void:
		_clamp_scroll_only()
		if size.y < 16.0:
			return
		var res: Dictionary = InfiniteMapLayout.evaluate_pagination(
			_scroll_y,
			size.y,
			owner_view._loaded_start_page,
			owner_view._loaded_end_page
		)
		if bool(res["changed"]):
			owner_view._loaded_start_page = int(res["start_page"])
			owner_view._loaded_end_page = int(res["end_page"])
			_scroll_y += float(res["scroll_delta_y"])
			_clamp_scroll_only()

	func _try_activate_at(local_pos: Vector2) -> void:
		var bounds: Vector2i = owner_view._get_loaded_level_bounds()
		var content_pos: Vector2 = Vector2(local_pos.x, local_pos.y + _scroll_y + _overscroll_y)
		var tapped_level: int = InfiniteMapLayout.hit_test_level_in_window(
			content_pos,
			bounds.x,
			bounds.y,
			size.x,
			HIT_RADIUS
		)
		if tapped_level >= 1 and tapped_level <= owner_view._highest_level:
			owner_view.level_selected.emit(tapped_level)

	func _draw() -> void:
		if owner_view == null or size.x < 16.0 or size.y < 16.0:
			return
		var effective_scroll: float = _scroll_y + _overscroll_y
		var bounds: Vector2i = owner_view._get_loaded_level_bounds()
		var vis: Vector2i = InfiniteMapLayout.get_visible_level_range(
			effective_scroll,
			size.y,
			bounds.x,
			bounds.y
		)
		var min_level: int = vis.x
		var max_level: int = vis.y
		var font: Font = _cached_font if _cached_font != null else ThemeDB.fallback_font
		var highest: int = owner_view._highest_level

		# Static pre-baked starlight dots
		for i: int in range(_starlight_norm.size()):
			var norm: Vector2 = _starlight_norm[i]
			var sy: float = fposmod(norm.y * size.y - effective_scroll * 0.15, size.y)
			draw_circle(Vector2(norm.x * size.x, sy), 1.4, Color(0.95, 0.97, 1.0, 0.14))

		# Milestone dividers drawn BEFORE path ribbon and nodes at exact milestone Y
		for lvl: int in range(min_level, max_level + 1):
			var milestone: String = InfiniteMapLayout.get_tier_milestone_label(lvl)
			if milestone.is_empty():
				continue
			var line_y: float = InfiniteMapLayout.get_milestone_banner_y(lvl, bounds.x, bounds.y) - effective_scroll
			var stride: float = 22.0
			var span: float = maxf(0.0, size.x - 56.0)
			var dash_count: int = clampi(int(ceil(span / stride)), 0, 128)
			for d_idx: int in range(dash_count):
				var x_start: float = 28.0 + float(d_idx) * stride
				var x_end: float = minf(x_start + 12.0, size.x - 28.0)
				if x_end <= x_start:
					break
				draw_line(Vector2(x_start, line_y), Vector2(x_end, line_y), Color(0.165, 0.251, 0.388, 0.65), 2.0)
			var pill_w: float = 190.0
			var pill_h: float = 28.0
			var pill_rect: Rect2 = Rect2((size.x - pill_w) * 0.5, line_y - pill_h * 0.5, pill_w, pill_h)
			draw_rect(pill_rect, GameConfig.SURFACE_PANEL, true)
			draw_rect(pill_rect, GameConfig.SURFACE_BORDER, false, 1.5)
			if font != null:
				draw_string(font, Vector2(pill_rect.position.x, pill_rect.position.y + 19.0), milestone, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 15, GameConfig.TEXT_MUTED)

		# Winding path ribbon (zero-allocation scratch buffer, lean subdivision)
		var path_start: int = maxi(bounds.x, min_level - 1)
		var path_end: int = mini(bounds.y - 1, max_level + 1)
		for lvl: int in range(path_start, path_end + 1):
			var p0: Vector2 = InfiniteMapLayout.get_node_position_in_window(lvl, bounds.x, bounds.y, size.x)
			var p1: Vector2 = InfiniteMapLayout.get_node_position_in_window(lvl + 1, bounds.x, bounds.y, size.x)
			p0.y -= effective_scroll
			p1.y -= effective_scroll
			_fill_curve_segment(p0, p1)
			draw_polyline(_scratch_seg, owner_view._palette["map_path_outer"] as Color, 24.0, false)
			var is_unlocked_seg: bool = lvl < highest
			var spine_col: Color = (
				owner_view._palette["map_path_unlocked"] as Color
				if is_unlocked_seg
				else owner_view._palette["map_path_locked"] as Color
			)
			draw_polyline(_scratch_seg, spine_col, 4.0, false)

		# Cap banner above final level (MAX_LEVEL)
		if bounds.y == InfiniteProgression.MAX_LEVEL and max_level == InfiniteProgression.MAX_LEVEL:
			var cap_y: float = InfiniteMapLayout.get_cap_banner_y(bounds.x, bounds.y) - effective_scroll
			var cap_pill_w: float = 280.0
			var cap_pill_h: float = 34.0
			var cap_rect: Rect2 = Rect2((size.x - cap_pill_w) * 0.5, cap_y - cap_pill_h * 0.5, cap_pill_w, cap_pill_h)
			draw_rect(cap_rect, GameConfig.SURFACE_PANEL, true)
			draw_rect(cap_rect, GameConfig.SURFACE_BORDER, false, 1.5)
			if font != null:
				draw_string(font, Vector2(cap_rect.position.x, cap_rect.position.y + 22.0), "More Levels Coming Soon", HORIZONTAL_ALIGNMENT_CENTER, cap_pill_w, 16, Color("#94A3B8"))

		# Visible nodes
		for lvl: int in range(min_level, max_level + 1):
			var pos: Vector2 = InfiniteMapLayout.get_node_position_in_window(lvl, bounds.x, bounds.y, size.x)
			pos.y -= effective_scroll
			if lvl < highest:
				_draw_cleared_node(pos, lvl, font)
			elif lvl == highest:
				_draw_frontier_node(pos, lvl, font)
			else:
				_draw_locked_node(pos, lvl, font)

		# Subtle 4px scrollbar thumb along right edge
		var win_h: float = InfiniteMapLayout.get_window_height(bounds.x, bounds.y)
		if win_h > size.y + 1.0:
			var max_scroll: float = win_h - size.y
			var ratio: float = clampf(_scroll_y / max_scroll, 0.0, 1.0)
			var thumb_h: float = clampf(size.y * (size.y / win_h), 36.0, 140.0)
			var thumb_y: float = ratio * (size.y - thumb_h)
			draw_rect(Rect2(size.x - 8.0, thumb_y, 4.0, thumb_h), Color(0.26, 0.87, 1.0, 0.35), true)

	func _fill_curve_segment(p0: Vector2, p1: Vector2) -> void:
		var c1: Vector2 = Vector2(p0.x, lerpf(p0.y, p1.y, 0.45))
		var c2: Vector2 = Vector2(p1.x, lerpf(p0.y, p1.y, 0.55))
		for i: int in range(CURVE_STEPS + 1):
			var t: float = float(i) / float(CURVE_STEPS)
			var u: float = 1.0 - t
			_scratch_seg[i] = (
				u * u * u * p0
				+ 3.0 * u * u * t * c1
				+ 3.0 * u * t * t * c2
				+ t * t * t * p1
			)

	func _draw_cleared_node(pos: Vector2, lvl: int, font: Font) -> void:
		draw_circle(pos, NODE_RADIUS, GameConfig.SURFACE_PANEL)
		draw_arc(pos, NODE_RADIUS, 0.0, TAU, 28, Color("#76BA8E"), 3.5, true)
		_draw_centered_number(pos, str(lvl), 22, GameConfig.TEXT_PRIMARY, font)
		var stars: int = clampi(int(owner_view._stars_by_level.get(lvl, 0)), 0, 3)
		if stars > 0:
			var star_y: float = pos.y + NODE_RADIUS + 13.0
			var spacing: float = 16.0
			var start_x: float = pos.x - float(stars - 1) * spacing * 0.5
			for s: int in range(stars):
				_draw_mini_star_inplace(Vector2(start_x + float(s) * spacing, star_y), 6.5, Color("#DEC06E"))

	func _draw_frontier_node(pos: Vector2, lvl: int, font: Font) -> void:
		var pulse: float = 0.0 if owner_view._reduced_motion else (0.5 + 0.5 * sin(_pulse_time * 4.0))
		var r: float = NODE_RADIUS * FRONTIER_SCALE
		var glow_r: float = r + 7.0 + pulse * 6.0
		draw_arc(pos, glow_r, 0.0, TAU, 32, Color(0.25882354, 0.8745098, 1.0, 0.35 + pulse * 0.25), 3.0, true)
		draw_circle(pos, r, GameConfig.SURFACE_PANEL)
		draw_arc(pos, r, 0.0, TAU, 32, GameConfig.RUNE_CYAN, 4.0, true)
		_draw_centered_number(pos, str(lvl), 26, GameConfig.TEXT_PRIMARY, font)
		var bob: float = 0.0 if owner_view._reduced_motion else (sin(_pulse_time * 4.0) * 3.0)
		var tip_y: float = pos.y - r - 10.0 + bob
		_scratch_chevron[0] = Vector2(pos.x, tip_y + 8.0)
		_scratch_chevron[1] = Vector2(pos.x - 9.0, tip_y)
		_scratch_chevron[2] = Vector2(pos.x + 9.0, tip_y)
		draw_colored_polygon(_scratch_chevron, GameConfig.RUNE_CYAN)

	func _draw_locked_node(pos: Vector2, lvl: int, font: Font) -> void:
		draw_circle(pos, NODE_RADIUS * 0.92, Color(0.086, 0.141, 0.227, 0.55))
		draw_arc(pos, NODE_RADIUS * 0.92, 0.0, TAU, 24, GameConfig.SURFACE_BORDER, 2.0, true)
		_draw_centered_number(pos, str(lvl), 20, Color(0.56, 0.64, 0.77, 0.65), font)

	func _draw_centered_number(pos: Vector2, text: String, font_size: int, col: Color, font: Font) -> void:
		if font == null:
			return
		var box_w: float = 90.0
		draw_string(font, Vector2(pos.x - box_w * 0.5, pos.y + float(font_size) * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, box_w, font_size, col)

	func _draw_mini_star_inplace(center: Vector2, outer_r: float, color: Color) -> void:
		for i: int in range(10):
			_scratch_star_draw[i] = center + _scratch_star_unit[i] * outer_r
		draw_colored_polygon(_scratch_star_draw, color)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func apply_safe_insets(insets: Vector4) -> void:
	if _safe_container != null:
		_safe_container.offset_left = insets.x
		_safe_container.offset_top = insets.y
		_safe_container.offset_right = -insets.z
		_safe_container.offset_bottom = -insets.w
	if _play_frontier_btn != null and _play_frontier_btn.get_parent() is MarginContainer:
		var btn_margin: MarginContainer = _play_frontier_btn.get_parent() as MarginContainer
		btn_margin.add_theme_constant_override("margin_bottom", int(24.0 + insets.w))


func get_loaded_level_bounds_for_test() -> Vector2i:
	return _get_loaded_level_bounds()


func _get_loaded_level_bounds() -> Vector2i:
	var start_lvl: int = InfiniteMapLayout.get_page_bounds(_loaded_start_page).x
	var end_lvl: int = InfiniteMapLayout.get_page_bounds(_loaded_end_page).y
	return Vector2i(start_lvl, end_lvl)


func apply_theme(palette: Dictionary) -> void:
	_palette = palette
	if _bg_rect != null:
		_bg_rect.color = palette["bg"] as Color
	if _back_btn != null:
		UIStyles.apply_button_style(_back_btn, UIStyles.ButtonVariant.SECONDARY, palette)
	if _play_frontier_btn != null:
		UIStyles.apply_button_style(_play_frontier_btn, UIStyles.ButtonVariant.PRIMARY, palette)
	if _canvas != null:
		_canvas.queue_redraw()


func open_for_frontier(highest_level: int) -> void:
	show_map(highest_level, _stars_by_level, _reduced_motion)


func show_map(
	highest_level: int,
	stars_by_level: Dictionary[int, int],
	reduced_motion: bool
) -> void:
	_highest_level = maxi(1, highest_level)
	_stars_by_level = stars_by_level.duplicate()
	_reduced_motion = reduced_motion
	_loaded_start_page = InfiniteMapLayout.get_page_index_for_level(_highest_level)
	_loaded_end_page = _loaded_start_page
	visible = true

	var is_all_cleared: bool = _highest_level > InfiniteProgression.MAX_LEVEL
	var display_target: int = InfiniteProgression.clamp_level(_highest_level)
	if _best_pill_label != null:
		_best_pill_label.text = (
			"Best · %d/%d" % [InfiniteProgression.MAX_LEVEL, InfiniteProgression.MAX_LEVEL]
			if is_all_cleared
			else "Best · Lv %d" % _highest_level
		)
	if _play_frontier_btn != null:
		_play_frontier_btn.text = (
			"Replay Level %d" % InfiniteProgression.MAX_LEVEL
			if is_all_cleared
			else "Play Level %d" % display_target
		)

	if _canvas != null:
		_canvas.center_on_level(display_target)
		_canvas.sync_process_state()


func hide_map() -> void:
	visible = false
	if _canvas != null:
		_canvas.sync_process_state()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = _palette["bg"] as Color
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_rect)

	_safe_container = Control.new()
	_safe_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_container.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_safe_container)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 0)
	_safe_container.add_child(vbox)

	var header_margin: MarginContainer = MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 24)
	header_margin.add_theme_constant_override("margin_right", 24)
	header_margin.add_theme_constant_override("margin_top", 16)
	header_margin.add_theme_constant_override("margin_bottom", 12)
	vbox.add_child(header_margin)

	_header_bar = HBoxContainer.new()
	_header_bar.add_theme_constant_override("separation", 12)
	header_margin.add_child(_header_bar)

	_back_btn = Button.new()
	_back_btn.text = GameConfig.TEXT_BTN_BACK
	_back_btn.custom_minimum_size = Vector2(116.0, 56.0)
	_back_btn.add_theme_font_size_override("font_size", 22)
	UIStyles.apply_button_style(_back_btn, UIStyles.ButtonVariant.SECONDARY)
	_back_btn.pressed.connect(func() -> void: back_requested.emit())
	_header_bar.add_child(_back_btn)

	var title_lbl: Label = Label.new()
	title_lbl.text = GameConfig.TEXT_MODE_INFINITE
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", GameConfig.TEXT_PRIMARY)
	_header_bar.add_child(title_lbl)

	var best_pill: PanelContainer = PanelContainer.new()
	best_pill.add_theme_stylebox_override(&"panel", UIStyles.make_panel_surface())
	_header_bar.add_child(best_pill)

	_best_pill_label = Label.new()
	_best_pill_label.text = "Best · Lv 1"
	_best_pill_label.add_theme_font_size_override("font_size", 18)
	_best_pill_label.add_theme_color_override("font_color", GameConfig.RUNE_CYAN)
	best_pill.add_child(_best_pill_label)

	_canvas = _InfiniteMapCanvas.new()
	_canvas.owner_view = self
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(_canvas)

	var bottom_wrap: MarginContainer = MarginContainer.new()
	bottom_wrap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_wrap.offset_top = -112.0
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_wrap.add_theme_constant_override("margin_left", 48)
	bottom_wrap.add_theme_constant_override("margin_right", 48)
	bottom_wrap.add_theme_constant_override("margin_bottom", 24)
	_safe_container.add_child(bottom_wrap)

	_play_frontier_btn = Button.new()
	_play_frontier_btn.text = "Play Level 1"
	_play_frontier_btn.custom_minimum_size = Vector2(0.0, 64.0)
	_play_frontier_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_frontier_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_play_frontier_btn.add_theme_font_size_override("font_size", 24)
	UIStyles.apply_button_style(_play_frontier_btn, UIStyles.ButtonVariant.PRIMARY)
	_play_frontier_btn.pressed.connect(func() -> void: level_selected.emit(InfiniteProgression.clamp_level(_highest_level)))
	bottom_wrap.add_child(_play_frontier_btn)
