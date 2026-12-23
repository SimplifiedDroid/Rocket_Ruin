class_name BoardView
extends Node2D

signal arrow_tapped(arrow_id: int)

var _grid_w: int = 0
var _grid_h: int = 0
var _cell_size: float = 80.0
var _input_enabled: bool = false
var _top_inset: float = GameConfig.BOARD_TOP_INSET
var _bottom_inset: float = GameConfig.BOARD_BOTTOM_INSET
var _horizontal_inset: float = GameConfig.BOARD_MARGIN_X
var _dots_layer: Node2D = null
var _arrow_views: Dictionary[int, ArrowView] = {}


func _ready() -> void:
	_dots_layer = Node2D.new()
	_dots_layer.draw.connect(_draw_dot_grid)
	add_child(_dots_layer)


func build_board(level: LevelData, viewport_size: Vector2) -> void:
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

	_dots_layer.queue_redraw()


func clear_board() -> void:
	for arrow_id: int in _arrow_views:
		var view: ArrowView = _arrow_views[arrow_id]
		if is_instance_valid(view):
			view.queue_free()
	_arrow_views.clear()


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled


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
	_layout(viewport_size)
	for arrow_id: int in _arrow_views:
		var view: ArrowView = _arrow_views[arrow_id]
		if is_instance_valid(view):
			view.update_cell_size(_cell_size)
	_dots_layer.queue_redraw()


func is_arrow_busy(arrow_id: int) -> bool:
	if not _arrow_views.has(arrow_id):
		return true
	return _arrow_views[arrow_id].is_busy


func play_arrow_escape(arrow_id: int) -> void:
	if not _arrow_views.has(arrow_id):
		return
	var view: ArrowView = _arrow_views[arrow_id]
	_arrow_views.erase(arrow_id)
	var travel: float = float(maxi(_grid_w, _grid_h)) + float(view.cells.size()) + 1.5
	view.play_escape(travel)


func play_arrow_bump(arrow_id: int) -> void:
	if not _arrow_views.has(arrow_id):
		return
	_arrow_views[arrow_id].play_bump(GameConfig.BUMP_DISTANCE_CELLS)


func _unhandled_input(event: InputEvent) -> void:
	if not _input_enabled:
		return
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			var world_pos: Vector2 = get_canvas_transform().affine_inverse() * mouse_event.position
			var arrow_id: int = _pick_arrow_at(world_pos)
			if arrow_id != -1:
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
	var radius: float = _cell_size * GameConfig.DOT_RADIUS_RATIO
	for y: int in range(_grid_h):
		for x: int in range(_grid_w):
			var center: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) * _cell_size
			_dots_layer.draw_circle(center, radius, GameConfig.DOT_COLOR)


func _pick_arrow_at(world_pos: Vector2) -> int:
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
		if view.is_escaping:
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
