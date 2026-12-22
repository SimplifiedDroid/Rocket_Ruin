class_name BoardView
extends Node2D

signal arrow_tapped(arrow_id: int)

var _grid_w: int = 0
var _grid_h: int = 0
var _cell_size: float = 80.0
var _input_enabled: bool = false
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
	var usable_w: float = viewport_size.x - GameConfig.BOARD_MARGIN_X
	var usable_h: float = viewport_size.y - (GameConfig.BOARD_TOP_INSET + GameConfig.BOARD_BOTTOM_INSET)
	_cell_size = floorf(minf(usable_w / float(_grid_w), usable_h / float(_grid_h)))
	position = Vector2(
		(viewport_size.x - float(_grid_w) * _cell_size) * 0.5,
		GameConfig.BOARD_TOP_INSET + (usable_h - float(_grid_h) * _cell_size) * 0.5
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
