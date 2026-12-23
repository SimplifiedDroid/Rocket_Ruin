class_name ArrowView
extends Node2D

var arrow_id: int = -1
var cells: Array[Vector2i] = []
var direction: Vector2i = Vector2i.ZERO
var cell_size: float = 80.0
var is_busy: bool = false
var is_escaping: bool = false

var _line: Line2D = null
var _head: Polygon2D = null
var _base_color: Color = Color.BLACK
var _track_grid: Array[Vector2] = []
var _seg_len: float = 0.0
var _tween: Tween = null


func setup(
	data: ArrowData,
	p_cell_size: float,
	grid_w: int,
	grid_h: int,
	color: Color
) -> void:
	arrow_id = data.id
	cells.assign(data.cells)
	direction = data.direction
	cell_size = p_cell_size
	_base_color = color
	_seg_len = float(data.get_segment_length())

	_build_track(grid_w, grid_h)
	_build_visuals()
	_apply_offset(0.0)


func update_cell_size(p_cell_size: float) -> void:
	if is_escaping or _line == null or _head == null:
		return
	cell_size = p_cell_size
	_line.width = cell_size * GameConfig.LINE_WIDTH_RATIO
	_head.polygon = _build_head_polygon()
	if not is_busy:
		_apply_offset(0.0)


func play_escape(max_travel: float) -> void:
	is_escaping = true
	is_busy = true
	_kill_tween()

	var duration: float = clampf(
		max_travel * GameConfig.ESCAPE_STEP_DURATION,
		GameConfig.ESCAPE_MIN_DURATION,
		GameConfig.ESCAPE_MAX_DURATION
	)
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN)
	_tween.tween_method(_apply_offset, 0.0, max_travel, duration)
	_tween.tween_callback(queue_free)


func play_bump(bump_cells: float = GameConfig.BUMP_DISTANCE_CELLS) -> void:
	if is_busy:
		return
	is_busy = true
	_kill_tween()
	_set_color(GameConfig.ERROR_COLOR)

	_tween = create_tween()
	var tw_out: MethodTweener = _tween.tween_method(
		_apply_offset, 0.0, bump_cells, GameConfig.BUMP_OUT_DURATION
	)
	tw_out.set_trans(Tween.TRANS_QUAD)
	tw_out.set_ease(Tween.EASE_OUT)
	var tw_back: MethodTweener = _tween.tween_method(
		_apply_offset, bump_cells, 0.0, GameConfig.BUMP_BACK_DURATION
	)
	tw_back.set_trans(Tween.TRANS_QUAD)
	tw_back.set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_bump_finished)


func _build_track(grid_w: int, grid_h: int) -> void:
	_track_grid.clear()
	for cell: Vector2i in cells:
		_track_grid.append(Vector2(cell) + Vector2(0.5, 0.5))

	var ext_steps: int = maxi(grid_w, grid_h) + int(_seg_len) + 4
	var tail_end: Vector2 = _track_grid[_track_grid.size() - 1]
	for i: int in range(1, ext_steps + 1):
		_track_grid.append(tail_end + Vector2(direction) * float(i))


func _build_visuals() -> void:
	_line = Line2D.new()
	_line.width = cell_size * GameConfig.LINE_WIDTH_RATIO
	_line.default_color = _base_color
	_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_line.antialiased = true
	add_child(_line)

	_head = Polygon2D.new()
	_head.color = _base_color
	_head.polygon = _build_head_polygon()
	add_child(_head)


func _build_head_polygon() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cell_size * 0.34, 0.0),
		Vector2(-cell_size * 0.20, -cell_size * 0.26),
		Vector2(-cell_size * 0.20, cell_size * 0.26),
	])


func _sample_grid(distance: float) -> Vector2:
	var max_d: float = float(_track_grid.size() - 1)
	var clamped: float = clampf(distance, 0.0, max_d)
	var idx: int = int(floor(clamped))
	if idx >= _track_grid.size() - 1:
		return _track_grid[_track_grid.size() - 1]
	return _track_grid[idx].lerp(_track_grid[idx + 1], clamped - float(idx))


func _apply_offset(offset: float) -> void:
	var s_start: float = offset
	var s_end: float = offset + _seg_len

	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(_sample_grid(s_start) * cell_size)

	var first_mid: int = int(floor(s_start)) + 1
	var last_mid: int = int(ceil(s_end))
	for i: int in range(first_mid, last_mid):
		if i > 0 and i < _track_grid.size():
			pts.append(_track_grid[i] * cell_size)

	pts.append(_sample_grid(s_end) * cell_size)
	_line.points = pts

	var tip_g: Vector2 = _sample_grid(s_end)
	var prev_g: Vector2 = _sample_grid(maxf(0.0, s_end - 0.15))
	var tangent: Vector2 = tip_g - prev_g
	if tangent.length_squared() < 0.0001:
		tangent = Vector2(direction)
	_head.position = tip_g * cell_size
	_head.rotation = tangent.angle()


func _set_color(color: Color) -> void:
	_line.default_color = color
	_head.color = color


func _on_bump_finished() -> void:
	_set_color(_base_color)
	is_busy = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
