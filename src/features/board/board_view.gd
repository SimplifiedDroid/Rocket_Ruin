class_name BoardView
extends Node2D

signal arrow_tapped(arrow_id: int)

var _grid_w: int = 0
var _grid_h: int = 0
var _cell_size: float = 80.0
var _input_enabled: bool = false
var _active_touch_index: int = -1
var _hinted_arrow_id: int = -1
var _top_inset: float = GameConfig.BOARD_TOP_INSET
var _bottom_inset: float = GameConfig.BOARD_BOTTOM_INSET
var _horizontal_inset: float = GameConfig.BOARD_MARGIN_X
var _dots_layer: Node2D = null
var _board_style: StyleBoxFlat = null
var _arrow_views: Dictionary[int, ArrowView] = {}


func _ready() -> void:
	_ensure_dots_layer()


func build_board(level: LevelData, viewport_size: Vector2) -> void:
	_ensure_dots_layer()
	clear_board()
	_grid_w = level.width
	_grid_h = level.height
	_layout(viewport_size)

	for i: int in range(level.arrows.size()):
		var data: ArrowData = level.arrows[i]
		var view: ArrowView = ArrowView.new()
		add_child(view)
		var color: Color = GameConfig.PALETTE[i % GameConfig.PALETTE.size()]
		view.setup(data, _cell_size, _grid_w, _grid_h, color)
		_arrow_views[data.id] = view

	if _dots_layer != null:
		_dots_layer.queue_redraw()


func clear_board() -> void:
	clear_hint()
	_active_touch_index = -1
	for child: Node in get_children():
		if child is ArrowView or child is CPUParticles2D:
			child.queue_free()
	_arrow_views.clear()


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not _input_enabled:
		_active_touch_index = -1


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
	if (
		viewport_size.x <= 0.0
		or viewport_size.y <= 0.0
		or window_rect.size.x <= 0
		or window_rect.size.y <= 0
		or safe_area.size.x <= 0
		or safe_area.size.y <= 0
	):
		return Vector4.ZERO

	# On desktop, DisplayServer.get_display_safe_area() can return the monitor's
	# usable area (larger than the preview window); fall back to zero insets unless
	# running on mobile or the safe area is explicitly inside the window bounds.
	if not is_mobile and not window_rect.encloses(safe_area):
		return Vector4.ZERO

	var clipped: Rect2i = window_rect.intersection(safe_area)
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return Vector4.ZERO

	var scale_x: float = viewport_size.x / float(window_rect.size.x)
	var scale_y: float = viewport_size.y / float(window_rect.size.y)

	var left_vp: float = float(maxi(0, clipped.position.x - window_rect.position.x)) * scale_x
	var top_vp: float = float(maxi(0, clipped.position.y - window_rect.position.y)) * scale_y
	var right_vp: float = float(maxi(0, window_rect.end.x - clipped.end.x)) * scale_x
	var bottom_vp: float = float(maxi(0, window_rect.end.y - clipped.end.y)) * scale_y
	return Vector4(left_vp, top_vp, right_vp, bottom_vp)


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
	var travel: float = float(maxi(_grid_w, _grid_h)) + float(view.cells.size()) + 1.5
	view.play_escape(travel, reduced_motion_override)


func play_arrow_bump(arrow_id: int) -> void:
	clear_hint()
	if not _arrow_views.has(arrow_id):
		return
	_arrow_views[arrow_id].play_bump(GameConfig.BUMP_DISTANCE_CELLS)


func _unhandled_input(event: InputEvent) -> void:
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
	var usable_w: float = maxf(1.0, viewport_size.x - _horizontal_inset)
	var usable_h: float = maxf(1.0, viewport_size.y - (_top_inset + _bottom_inset))
	_cell_size = maxf(1.0, floorf(minf(usable_w / float(_grid_w), usable_h / float(_grid_h))))
	position = Vector2(
		(viewport_size.x - float(_grid_w) * _cell_size) * 0.5,
		_top_inset + (usable_h - float(_grid_h) * _cell_size) * 0.5
	)


func _draw_dot_grid() -> void:
	if _grid_w <= 0 or _grid_h <= 0:
		return
	if _board_style == null:
		_board_style = UIStyles.create_board_backing_style()
	var pad: float = clampf(_cell_size * 0.22, 10.0, 18.0)
	var board_rect: Rect2 = Rect2(
		-pad,
		-pad,
		float(_grid_w) * _cell_size + pad * 2.0,
		float(_grid_h) * _cell_size + pad * 2.0
	)
	_dots_layer.draw_style_box(_board_style, board_rect)

	var radius: float = _cell_size * GameConfig.DOT_RADIUS_RATIO
	var core_radius: float = radius * 0.45
	for y: int in range(_grid_h):
		for x: int in range(_grid_w):
			var center: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) * _cell_size
			_dots_layer.draw_circle(center, radius, GameConfig.DOT_COLOR)
			_dots_layer.draw_circle(center, core_radius, GameConfig.DOT_CORE_COLOR)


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

	for arrow_id: int in _arrow_views:
		var view: ArrowView = _arrow_views[arrow_id]
		if not view.is_escaping and view.cells.has(tapped_cell):
			return arrow_id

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
