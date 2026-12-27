class_name BoardView
extends Node2D

signal arrow_tapped(arrow_id: int)
signal zoom_changed(new_zoom: float)

enum GestureMode {
	NONE,
	PENDING_TAP,
	PANNING,
	PINCHING,
}

var _grid_w: int = 0
var _grid_h: int = 0
var _cell_size: float = 80.0
var _input_enabled: bool = false
var _active_touch_index: int = -1
var _hinted_arrow_id: int = -1
var _top_inset: float = GameConfig.BOARD_TOP_INSET
var _bottom_inset: float = GameConfig.BOARD_BOTTOM_INSET
var _horizontal_inset: float = GameConfig.BOARD_MARGIN_X
var _viewport_size: Vector2 = Vector2(720.0, 1280.0)
var _zoom: float = 1.0
var _last_emitted_zoom: float = 1.0
var _max_zoom: float = 1.0
var _pan_offset: Vector2 = Vector2.ZERO
var _touches: Dictionary[int, Vector2] = {}
var _gesture_mode: GestureMode = GestureMode.NONE
var _primary_start_pos: Vector2 = Vector2.ZERO
var _primary_last_pos: Vector2 = Vector2.ZERO
var _prev_pinch_dist: float = 0.0
var _prev_pinch_mid: Vector2 = Vector2.ZERO
var _suppress_tap_until_all_released: bool = false
var _mouse_pressed: bool = false
var _mouse_panning: bool = false
var _mouse_start_pos: Vector2 = Vector2.ZERO
var _mouse_last_pos: Vector2 = Vector2.ZERO
var _dots_layer: Node2D = null
var _sparks_pool: EscapeSparksPool = null
var _board_style: StyleBoxFlat = null
var is_shape_board: bool = false
var _shape_mask: PackedByteArray = PackedByteArray()
var _render_min_cell: Vector2 = Vector2.ZERO
var _render_size_cells: Vector2 = Vector2.ZERO
var _cell_to_arrow: PackedInt32Array = PackedInt32Array()
var _arrow_views: Dictionary[int, ArrowView] = {}


func _ready() -> void:
	_ensure_dots_layer()
	_ensure_sparks_pool()


func build_board(level: LevelData, viewport_size: Vector2) -> void:
	_ensure_dots_layer()
	_ensure_sparks_pool()
	clear_board()
	_grid_w = level.width
	_grid_h = level.height
	_shape_mask = level.shape_mask.duplicate()
	is_shape_board = _shape_mask.size() > 0
	_update_render_bounds()
	_cell_to_arrow.resize(_grid_w * _grid_h)
	_cell_to_arrow.fill(-1)
	_layout(viewport_size)

	for data: ArrowData in level.arrows:
		var view: ArrowView = ArrowView.new()
		add_child(view)
		var color: Color = GameConfig.get_arrow_color(data.cells.size(), is_shape_board)
		view.setup(data, _cell_size, _grid_w, _grid_h, color, is_shape_board)
		_arrow_views[data.id] = view
		for cell: Vector2i in data.cells:
			if cell.x >= 0 and cell.y >= 0 and cell.x < _grid_w and cell.y < _grid_h:
				_cell_to_arrow[cell.y * _grid_w + cell.x] = data.id

	if _dots_layer != null:
		_dots_layer.queue_redraw()


func clear_board() -> void:
	clear_hint()
	_reset_navigation_and_touches()
	_grid_w = 0
	_grid_h = 0
	_zoom = 1.0
	_max_zoom = 1.0
	_pan_offset = Vector2.ZERO
	scale = Vector2.ONE
	if not is_equal_approx(_last_emitted_zoom, 1.0):
		_last_emitted_zoom = 1.0
		zoom_changed.emit(1.0)
	is_shape_board = false
	_shape_mask = PackedByteArray()
	_render_min_cell = Vector2.ZERO
	_render_size_cells = Vector2.ZERO
	_cell_to_arrow.resize(0)
	for child: Node in get_children():
		if child is ArrowView or child is CPUParticles2D:
			child.queue_free()
	_arrow_views.clear()
	if _dots_layer != null:
		_dots_layer.queue_redraw()


func is_cell_playable(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= _grid_w or cell.y >= _grid_h:
		return false
	if _shape_mask.is_empty():
		return true
	if _shape_mask.size() != _grid_w * _grid_h:
		return false
	return _shape_mask[cell.y * _grid_w + cell.x] != 0


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not _input_enabled:
		_reset_navigation_and_touches()


func is_navigation_enabled() -> bool:
	return _grid_w > 0 and _grid_h > 0 and (
		_cell_size < GameConfig.MIN_COMFORTABLE_CELL_SIZE
		or maxi(_grid_w, _grid_h) >= GameConfig.MIN_NAVIGABLE_GRID_DIM
	)


func get_zoom() -> float:
	return _zoom


var story_chamber_rect: Rect2i = Rect2i()


func get_chamber_local_rect() -> Rect2:
	if not story_chamber_rect.has_area() or _cell_size <= 0.0:
		return Rect2()
	return Rect2(
		Vector2(story_chamber_rect.position) * _cell_size,
		Vector2(story_chamber_rect.size) * _cell_size
	)


func get_chamber_screen_rect() -> Rect2:
	if not story_chamber_rect.has_area() or _cell_size <= 0.0:
		return Rect2()
	var local_pos: Vector2 = Vector2(story_chamber_rect.position) * _cell_size
	var local_size: Vector2 = Vector2(story_chamber_rect.size) * _cell_size
	return Rect2(position + local_pos * _zoom, local_size * _zoom)


func get_max_zoom() -> float:
	return _max_zoom


func get_pan_offset() -> Vector2:
	return _pan_offset


func reset_view() -> void:
	_zoom = 1.0
	_pan_offset = Vector2.ZERO
	_apply_transform()


func set_zoom_at_screen_pos(target_zoom: float, focus_screen_pos: Vector2) -> void:
	if not is_navigation_enabled():
		_zoom = 1.0
		_pan_offset = Vector2.ZERO
		_apply_transform()
		return
	var canvas_xform: Transform2D = get_canvas_transform() if is_inside_tree() else Transform2D.IDENTITY
	var focus_world: Vector2 = canvas_xform.affine_inverse() * focus_screen_pos
	var focus_local: Vector2 = (focus_world - position) / maxf(0.001, _zoom)
	_zoom = clampf(target_zoom, 1.0, _max_zoom)
	var board_center_fit: Vector2 = _get_playable_center()
	_pan_offset = (
		focus_world
		- focus_local * _zoom
		- board_center_fit
		+ _get_render_center_local() * _zoom
	)
	_apply_transform()


func set_safe_insets(
	top_inset: float,
	bottom_inset: float,
	horizontal_inset: float = GameConfig.BOARD_MARGIN_X
) -> void:
	_top_inset = maxf(0.0, top_inset)
	_bottom_inset = maxf(0.0, bottom_inset)
	_horizontal_inset = maxf(0.0, horizontal_inset)


static func compute_safe_insets(
	safe_area: Rect2i,
	window_rect: Rect2i,
	viewport_size: Vector2,
	is_mobile: bool
) -> Vector4:
	return SafeAreaHelper.compute_insets_from_window(
		safe_area,
		window_rect,
		viewport_size,
		is_mobile
	)


func update_layout(viewport_size: Vector2) -> void:
	if _grid_w <= 0 or _grid_h <= 0:
		return
	_ensure_dots_layer()
	_layout(viewport_size)
	for arrow_id: int in _arrow_views:
		var view: ArrowView = _arrow_views[arrow_id]
		if is_instance_valid(view):
			view.update_cell_size(_cell_size)
	if _dots_layer != null:
		_dots_layer.queue_redraw()


func _ensure_dots_layer() -> void:
	if _dots_layer == null:
		_dots_layer = Node2D.new()
		_dots_layer.draw.connect(_draw_dot_grid)
		add_child(_dots_layer)


func _ensure_sparks_pool() -> void:
	if _sparks_pool == null:
		_sparks_pool = EscapeSparksPool.new()
		add_child(_sparks_pool)


func get_sparks_pool() -> EscapeSparksPool:
	_ensure_sparks_pool()
	return _sparks_pool


func is_arrow_busy(arrow_id: int) -> bool:
	if not _arrow_views.has(arrow_id):
		return true
	return _arrow_views[arrow_id].is_busy


func show_hint(arrow_id: int, reduced_motion: bool = false) -> void:
	clear_hint()
	if not _arrow_views.has(arrow_id):
		return
	var view: ArrowView = _arrow_views[arrow_id]
	if not is_instance_valid(view) or view.is_escaping or view.is_busy:
		return
	_hinted_arrow_id = arrow_id
	view.set_hint_active(true, reduced_motion)


func clear_hint() -> void:
	if _hinted_arrow_id == -1:
		return
	if _arrow_views.has(_hinted_arrow_id):
		var view: ArrowView = _arrow_views[_hinted_arrow_id]
		if is_instance_valid(view):
			view.set_hint_active(false)
	_hinted_arrow_id = -1


func play_arrow_escape(arrow_id: int, reduced_motion_override: int = -1) -> void:
	clear_hint()
	if not _arrow_views.has(arrow_id):
		return
	var view: ArrowView = _arrow_views[arrow_id]
	_arrow_views.erase(arrow_id)
	for cell: Vector2i in view.cells:
		if cell.x >= 0 and cell.y >= 0 and cell.x < _grid_w and cell.y < _grid_h:
			var idx: int = cell.y * _grid_w + cell.x
			if idx < _cell_to_arrow.size() and _cell_to_arrow[idx] == arrow_id:
				_cell_to_arrow[idx] = -1

	var use_pool: bool = reduced_motion_override == -1
	if use_pool and not view.cells.is_empty():
		_ensure_sparks_pool()
		var head_cell: Vector2i = view.cells[view.cells.size() - 1]
		var head_world: Vector2 = to_global((Vector2(head_cell) + Vector2(0.5, 0.5)) * _cell_size)
		var is_reduced: bool = false
		if is_inside_tree():
			var save_mgr: Node = get_node_or_null("/root/SaveManager")
			if save_mgr != null:
				is_reduced = bool(save_mgr.get("reduced_motion"))
		_sparks_pool.burst_at(
			head_world,
			GameConfig.get_arrow_color(view.cells.size(), is_shape_board),
			is_reduced
		)

	var travel: float = float(maxi(_grid_w, _grid_h)) + float(view.cells.size()) + 1.5
	view.play_escape(travel, reduced_motion_override, not use_pool)


func play_arrow_bump(arrow_id: int) -> void:
	clear_hint()
	if not _arrow_views.has(arrow_id):
		return
	_arrow_views[arrow_id].play_bump(GameConfig.BUMP_DISTANCE_CELLS)


func _unhandled_input(event: InputEvent) -> void:
	if is_navigation_enabled():
		_handle_navigable_input(event)
		return

	if event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event
		if not touch_event.pressed:
			if touch_event.index == _active_touch_index:
				_active_touch_index = -1
			return
		if not _input_enabled or _active_touch_index != -1:
			return
		_active_touch_index = touch_event.index
		_handle_tap_at_screen_pos(touch_event.position)
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _input_enabled or _active_touch_index != -1:
			return
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_handle_tap_at_screen_pos(mouse_event.position)


func _handle_navigable_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event
		if touch_event.pressed:
			if not _input_enabled:
				return
			_touches[touch_event.index] = touch_event.position
			if _touches.size() == 1 and not _suppress_tap_until_all_released:
				_active_touch_index = touch_event.index
				_gesture_mode = GestureMode.PENDING_TAP
				_primary_start_pos = touch_event.position
				_primary_last_pos = touch_event.position
			elif _touches.size() >= 2:
				_gesture_mode = GestureMode.PINCHING
				_suppress_tap_until_all_released = true
				_active_touch_index = -1
				var pair: Array[Vector2] = _get_first_two_touches()
				_prev_pinch_dist = maxf(1.0, pair[0].distance_to(pair[1]))
				_prev_pinch_mid = (pair[0] + pair[1]) * 0.5
		else:
			var released_pos: Vector2 = touch_event.position
			_touches.erase(touch_event.index)
			if _touches.is_empty():
				var should_tap: bool = (
					_input_enabled
					and _gesture_mode == GestureMode.PENDING_TAP
					and not _suppress_tap_until_all_released
					and released_pos.distance_to(_primary_start_pos) <= GameConfig.PAN_DEADZONE_PX
				)
				_reset_navigation_and_touches()
				if should_tap:
					_handle_tap_at_screen_pos(released_pos)
			elif _touches.size() == 1:
				_suppress_tap_until_all_released = true
				_gesture_mode = GestureMode.PANNING
				var remaining_idx: int = int(_touches.keys()[0])
				_active_touch_index = remaining_idx
				_primary_last_pos = _touches[remaining_idx]
			else:
				var pair: Array[Vector2] = _get_first_two_touches()
				_prev_pinch_dist = maxf(1.0, pair[0].distance_to(pair[1]))
				_prev_pinch_mid = (pair[0] + pair[1]) * 0.5
		return

	if event is InputEventScreenDrag:
		if not _input_enabled:
			return
		var drag_event: InputEventScreenDrag = event
		if not _touches.has(drag_event.index):
			return
		_touches[drag_event.index] = drag_event.position

		if _touches.size() >= 2:
			_gesture_mode = GestureMode.PINCHING
			_suppress_tap_until_all_released = true
			var pair: Array[Vector2] = _get_first_two_touches()
			var cur_dist: float = maxf(1.0, pair[0].distance_to(pair[1]))
			var cur_mid: Vector2 = (pair[0] + pair[1]) * 0.5
			var zoom_factor: float = cur_dist / maxf(1.0, _prev_pinch_dist)
			_apply_pinch_delta(zoom_factor, _prev_pinch_mid, cur_mid)
			_prev_pinch_dist = cur_dist
			_prev_pinch_mid = cur_mid
			_mark_input_handled()
			return

		if drag_event.index == _active_touch_index:
			if _gesture_mode == GestureMode.PENDING_TAP:
				if drag_event.position.distance_to(_primary_start_pos) > GameConfig.PAN_DEADZONE_PX:
					_suppress_tap_until_all_released = true
					if _zoom > 1.01:
						_gesture_mode = GestureMode.PANNING
						_pan_by_screen_delta(drag_event.position - _primary_last_pos)
						_primary_last_pos = drag_event.position
						_mark_input_handled()
					else:
						_gesture_mode = GestureMode.NONE
			elif _gesture_mode == GestureMode.PANNING:
				if _zoom > 1.01:
					_pan_by_screen_delta(drag_event.position - _primary_last_pos)
				_primary_last_pos = drag_event.position
				_mark_input_handled()
		return

	if event is InputEventMagnifyGesture:
		if not _input_enabled or _touches.size() >= 2:
			return
		var magnify: InputEventMagnifyGesture = event
		if not is_equal_approx(magnify.factor, 1.0):
			set_zoom_at_screen_pos(_zoom * magnify.factor, magnify.position)
			_mark_input_handled()
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _input_enabled or not _touches.is_empty():
			return
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom_at_screen_pos(_zoom * GameConfig.ZOOM_STEP_FACTOR, mouse_event.position)
			_mark_input_handled()
			return
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom_at_screen_pos(_zoom / GameConfig.ZOOM_STEP_FACTOR, mouse_event.position)
			_mark_input_handled()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			if mouse_event.pressed:
				_mouse_pressed = true
				_mouse_panning = false
				_mouse_start_pos = mouse_event.position
				_mouse_last_pos = mouse_event.position
			else:
				var was_panning: bool = _mouse_panning
				var was_pressed: bool = _mouse_pressed
				_mouse_pressed = false
				_mouse_panning = false
				if was_pressed and not was_panning and mouse_event.position.distance_to(_mouse_start_pos) <= GameConfig.PAN_DEADZONE_PX:
					_handle_tap_at_screen_pos(mouse_event.position)
		return

	if event is InputEventMouseMotion:
		if not _input_enabled or not _mouse_pressed or not _touches.is_empty():
			return
		var motion_event: InputEventMouseMotion = event
		if motion_event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if not _mouse_panning:
			if motion_event.position.distance_to(_mouse_start_pos) > GameConfig.PAN_DEADZONE_PX:
				_mouse_panning = true
				if _zoom > 1.01:
					_pan_by_screen_delta(motion_event.position - _mouse_last_pos)
				_mouse_last_pos = motion_event.position
				_mark_input_handled()
		else:
			if _zoom > 1.01:
				_pan_by_screen_delta(motion_event.position - _mouse_last_pos)
			_mouse_last_pos = motion_event.position
			_mark_input_handled()


func _mark_input_handled() -> void:
	var vp: Viewport = get_viewport() if is_inside_tree() else null
	if vp != null:
		vp.set_input_as_handled()


func _reset_navigation_and_touches() -> void:
	_active_touch_index = -1
	_touches.clear()
	_gesture_mode = GestureMode.NONE
	_suppress_tap_until_all_released = false
	_mouse_pressed = false
	_mouse_panning = false


func _get_first_two_touches() -> Array[Vector2]:
	var keys: Array = _touches.keys()
	keys.sort()
	return [_touches[int(keys[0])], _touches[int(keys[1])]]


func _pan_by_screen_delta(screen_delta: Vector2) -> void:
	var canvas_xform: Transform2D = get_canvas_transform() if is_inside_tree() else Transform2D.IDENTITY
	var inv: Transform2D = canvas_xform.affine_inverse()
	var world_delta: Vector2 = inv.basis_xform(screen_delta)
	_pan_offset += world_delta
	_apply_transform()


func _apply_pinch_delta(zoom_factor: float, prev_mid_screen: Vector2, cur_mid_screen: Vector2) -> void:
	var canvas_xform: Transform2D = get_canvas_transform() if is_inside_tree() else Transform2D.IDENTITY
	var inv: Transform2D = canvas_xform.affine_inverse()
	var prev_mid_world: Vector2 = inv * prev_mid_screen
	var cur_mid_world: Vector2 = inv * cur_mid_screen

	var focus_local: Vector2 = (prev_mid_world - position) / maxf(0.001, _zoom)
	_zoom = clampf(_zoom * zoom_factor, 1.0, _max_zoom)
	var board_center_fit: Vector2 = _get_playable_center()
	_pan_offset = (
		cur_mid_world
		- focus_local * _zoom
		- board_center_fit
		+ _get_render_center_local() * _zoom
	)
	_apply_transform()


func _handle_tap_at_screen_pos(screen_pos: Vector2) -> void:
	var canvas_xform: Transform2D = get_canvas_transform() if is_inside_tree() else Transform2D.IDENTITY
	var world_pos: Vector2 = canvas_xform.affine_inverse() * screen_pos
	var arrow_id: int = _pick_arrow_at(world_pos)
	if arrow_id != -1:
		var vp: Viewport = get_viewport() if is_inside_tree() else null
		if vp != null:
			vp.set_input_as_handled()
		arrow_tapped.emit(arrow_id)


func _layout(viewport_size: Vector2) -> void:
	if _grid_w <= 0 or _grid_h <= 0:
		return
	_viewport_size = viewport_size
	var usable_w: float = maxf(1.0, viewport_size.x - _horizontal_inset)
	var usable_h: float = maxf(1.0, viewport_size.y - (_top_inset + _bottom_inset))
	_cell_size = maxf(
		1.0,
		floorf(
			minf(
				usable_w / maxf(1.0, _render_size_cells.x),
				usable_h / maxf(1.0, _render_size_cells.y)
			)
		)
	)
	if is_navigation_enabled():
		_max_zoom = maxf(2.0, GameConfig.MAX_ZOOM_CELL_SIZE / maxf(1.0, _cell_size))
		if maxi(_grid_w, _grid_h) >= 40:
			_max_zoom = maxf(_max_zoom, 4.5)
	else:
		_max_zoom = 1.0
		_zoom = 1.0
		_pan_offset = Vector2.ZERO
	_apply_transform()


func _get_playable_center() -> Vector2:
	var usable_h: float = maxf(1.0, _viewport_size.y - (_top_inset + _bottom_inset))
	return Vector2(
		_viewport_size.x * 0.5,
		_top_inset + usable_h * 0.5
	)


func _update_render_bounds() -> void:
	_render_min_cell = Vector2.ZERO
	_render_size_cells = Vector2(float(_grid_w), float(_grid_h))
	if _shape_mask.is_empty() or _shape_mask.size() != _grid_w * _grid_h:
		return

	var min_x: int = _grid_w
	var min_y: int = _grid_h
	var max_x: int = -1
	var max_y: int = -1
	for idx: int in range(_shape_mask.size()):
		if _shape_mask[idx] == 0:
			continue
		var x: int = idx % _grid_w
		var y: int = idx / _grid_w
		min_x = mini(min_x, x)
		min_y = mini(min_y, y)
		max_x = maxi(max_x, x)
		max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return

	_render_min_cell = Vector2(float(min_x - 1), float(min_y - 1))
	_render_size_cells = Vector2(
		float(max_x - min_x + 3),
		float(max_y - min_y + 3)
	)


func _get_render_center_local() -> Vector2:
	return (_render_min_cell + _render_size_cells * 0.5) * _cell_size


func _apply_transform() -> void:
	if _grid_w <= 0 or _grid_h <= 0:
		scale = Vector2.ONE
		return
	_zoom = clampf(_zoom, 1.0, _max_zoom)
	var render_local_size: Vector2 = _render_size_cells * _cell_size
	var scaled_size: Vector2 = render_local_size * _zoom
	var usable_w: float = maxf(1.0, _viewport_size.x - _horizontal_inset)
	var usable_h: float = maxf(1.0, _viewport_size.y - (_top_inset + _bottom_inset))

	var max_pan_x: float = 0.0
	if scaled_size.x > usable_w:
		max_pan_x = (scaled_size.x - usable_w) * 0.5 + 36.0
	var max_pan_y: float = 0.0
	if scaled_size.y > usable_h:
		max_pan_y = (scaled_size.y - usable_h) * 0.5 + 24.0

	_pan_offset.x = clampf(_pan_offset.x, -max_pan_x, max_pan_x)
	_pan_offset.y = clampf(_pan_offset.y, -max_pan_y, max_pan_y)

	var board_center: Vector2 = _get_playable_center() + _pan_offset
	scale = Vector2(_zoom, _zoom)
	position = board_center - _get_render_center_local() * _zoom
	if not is_equal_approx(_last_emitted_zoom, _zoom):
		_last_emitted_zoom = _zoom
		zoom_changed.emit(_zoom)


func _draw_dot_grid() -> void:
	if _grid_w <= 0 or _grid_h <= 0:
		return

	var pad: float = _cell_size * GameConfig.BOARD_CARD_PADDING_RATIO
	var render_top_left: Vector2 = _render_min_cell * _cell_size
	var render_size: Vector2 = _render_size_cells * _cell_size
	var board_rect: Rect2 = Rect2(
		render_top_left - Vector2.ONE * pad,
		render_size + Vector2.ONE * pad * 2.0
	)
	_dots_layer.draw_style_box(_get_board_style(), board_rect)

	var dot_alpha: float = GameConfig.SHAPE_DOT_ALPHA if is_shape_board else GameConfig.GRID_DOT_ALPHA
	if dot_alpha <= 0.0:
		return
	var dot_color: Color = GameConfig.SHAPE_DOT_COLOR if is_shape_board else GameConfig.DOT_COLOR
	dot_color.a = dot_alpha
	var core_color: Color = GameConfig.DOT_CORE_COLOR
	core_color.a = dot_alpha
	var radius: float = (
		maxf(1.0, _cell_size * 0.06)
		if is_shape_board
		else _cell_size * GameConfig.DOT_RADIUS_RATIO
	)
	var core_radius: float = radius * 0.45
	var start_x: int = int(floor(_render_min_cell.x))
	var start_y: int = int(floor(_render_min_cell.y))
	var end_x: int = int(ceil(_render_min_cell.x + _render_size_cells.x))
	var end_y: int = int(ceil(_render_min_cell.y + _render_size_cells.y))
	for y: int in range(start_y, end_y):
		for x: int in range(start_x, end_x):
			if is_shape_board and not is_cell_playable(Vector2i(x, y)):
				continue
			var center: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) * _cell_size
			_dots_layer.draw_circle(center, radius, dot_color)
			if not is_shape_board:
				_dots_layer.draw_circle(center, core_radius, core_color)


func _get_board_style() -> StyleBoxFlat:
	if _board_style == null:
		_board_style = UIStyles.create_board_backing_style()
	_board_style.bg_color = GameConfig.SHAPE_BOARD_BG if is_shape_board else GameConfig.BOARD_SURFACE
	_board_style.border_color = GameConfig.SHAPE_BOARD_BORDER if is_shape_board else GameConfig.BOARD_BORDER
	return _board_style


func _pick_arrow_at(world_pos: Vector2) -> int:
	if _grid_w <= 0 or _grid_h <= 0 or _cell_size <= 0.0:
		return -1

	var grid_pos: Vector2 = to_local(world_pos) / _cell_size
	if (
		grid_pos.x < -0.5
		or grid_pos.y < -0.5
		or grid_pos.x > float(_grid_w) + 0.5
		or grid_pos.y > float(_grid_h) + 0.5
	):
		return -1

	var tapped_cell: Vector2i = Vector2i(int(floor(grid_pos.x)), int(floor(grid_pos.y)))
	if (
		not _shape_mask.is_empty()
		and tapped_cell.x >= 0
		and tapped_cell.y >= 0
		and tapped_cell.x < _grid_w
		and tapped_cell.y < _grid_h
		and not is_cell_playable(tapped_cell)
	):
		return -1

	if tapped_cell.x >= 0 and tapped_cell.y >= 0 and tapped_cell.x < _grid_w and tapped_cell.y < _grid_h:
		var idx: int = tapped_cell.y * _grid_w + tapped_cell.x
		if idx < _cell_to_arrow.size() and _cell_to_arrow[idx] != -1:
			return _cell_to_arrow[idx]

	var best_id: int = -1
	var best_dist: float = GameConfig.TAP_TOLERANCE_CELLS
	for arrow_id: int in _arrow_views:
		var view: ArrowView = _arrow_views[arrow_id]
		if view.is_escaping or view.cells.is_empty():
			continue
		if view.cells.size() == 1:
			var center: Vector2 = Vector2(view.cells[0]) + Vector2(0.5, 0.5)
			var dist: float = grid_pos.distance_to(center)
			if dist < best_dist:
				best_dist = dist
				best_id = arrow_id
			continue
		for i: int in range(view.cells.size() - 1):
			var seg_a: Vector2 = Vector2(view.cells[i]) + Vector2(0.5, 0.5)
			var seg_b: Vector2 = Vector2(view.cells[i + 1]) + Vector2(0.5, 0.5)
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(grid_pos, seg_a, seg_b)
			var dist: float = grid_pos.distance_to(closest)
			if dist < best_dist:
				best_dist = dist
				best_id = arrow_id
	return best_id
