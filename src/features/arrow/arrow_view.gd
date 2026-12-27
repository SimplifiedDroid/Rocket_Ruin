class_name ArrowView
extends Node2D

var arrow_id: int = -1
var cells: Array[Vector2i] = []
var direction: Vector2i = Vector2i.ZERO
var cell_size: float = 80.0
var is_busy: bool = false
var is_escaping: bool = false
var _is_shape_board: bool = false

var _line: Line2D = null
var _head: Polygon2D = null
var _base_color: Color = Color.BLACK
var _track_grid: Array[Vector2] = []
var _line_points: PackedVector2Array = PackedVector2Array()
var _seg_len: float = 0.0
var _visible_start_distance: float = 0.0
var _visible_end_distance: float = 0.0
var _tail_elbow_grid: Vector2 = Vector2.ZERO
var _has_tail_elbow: bool = false
var _tween: Tween = null
var _hint_tween: Tween = null
var _is_hint_active: bool = false


func _exit_tree() -> void:
	_is_hint_active = false
	_kill_hint_tween()
	_kill_tween()
	_restore_visual_state()


func _draw() -> void:
	if _line == null or _track_grid.size() < 3:
		return
	var stroke_w: float = _line.width
	var half_stroke: Vector2 = Vector2.ONE * (stroke_w * 0.5)
	for i: int in range(1, cells.size() - 1):
		var before: Vector2 = _track_grid[i] - _track_grid[i - 1]
		var after: Vector2 = _track_grid[i + 1] - _track_grid[i]
		if is_equal_approx(before.x, after.x) and is_equal_approx(before.y, after.y):
			continue
		var distance: float = float(i)
		if distance <= _visible_start_distance or distance >= _visible_end_distance:
			continue
		var corner: Vector2 = _track_grid[i] * cell_size
		draw_rect(
			Rect2(corner - half_stroke, Vector2.ONE * stroke_w),
			_line.default_color,
			true
		)
	if _has_tail_elbow and _visible_start_distance < _seg_len:
		var elbow: Vector2 = _tail_elbow_grid * cell_size
		draw_rect(
			Rect2(elbow - half_stroke, Vector2.ONE * stroke_w),
			_line.default_color,
			true
		)


func setup(
	data: ArrowData,
	p_cell_size: float,
	grid_w: int,
	grid_h: int,
	color: Color,
	p_is_shape_board: bool = false
) -> void:
	arrow_id = data.id
	cells.assign(data.cells)
	direction = data.direction
	cell_size = p_cell_size
	_is_shape_board = p_is_shape_board
	_base_color = color
	_seg_len = float(data.get_segment_length())

	_build_track(grid_w, grid_h)
	_build_visuals()
	_apply_offset(0.0)


func update_cell_size(p_cell_size: float) -> void:
	if is_escaping or _line == null or _head == null:
		return
	cell_size = p_cell_size
	_line.width = cell_size * GameConfig.ARROW_STROKE_RATIO
	if _is_hint_active and _hint_tween == null:
		_line.width *= GameConfig.HINT_WIDTH_SCALE
	_head.polygon = _build_head_polygon()
	if not is_busy:
		_apply_offset(0.0)
	else:
		queue_redraw()


func set_hint_active(active: bool, p_reduced_motion: bool = false) -> void:
	if not active:
		_is_hint_active = false
		_kill_hint_tween()
		_restore_visual_state()
		return

	if is_escaping or is_busy or _line == null or _head == null:
		return

	_kill_hint_tween()
	_is_hint_active = true

	var use_reduced_motion: bool = p_reduced_motion or _is_reduced_motion()
	if use_reduced_motion:
		_apply_hint_pulse(1.0)
		return

	_apply_hint_pulse(0.0)
	_hint_tween = create_tween()
	_hint_tween.set_loops()
	var tw_up: MethodTweener = _hint_tween.tween_method(
		_apply_hint_pulse, 0.0, 1.0, GameConfig.HINT_PULSE_HALF_DURATION
	)
	tw_up.set_trans(Tween.TRANS_SINE)
	tw_up.set_ease(Tween.EASE_IN_OUT)
	var tw_down: MethodTweener = _hint_tween.tween_method(
		_apply_hint_pulse, 1.0, 0.0, GameConfig.HINT_PULSE_HALF_DURATION
	)
	tw_down.set_trans(Tween.TRANS_SINE)
	tw_down.set_ease(Tween.EASE_IN_OUT)


func get_base_color() -> Color:
	return _base_color


static func simplify_polyline(points: PackedVector2Array) -> PackedVector2Array:
	var orthogonal: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		if orthogonal.is_empty():
			orthogonal.append(point)
			continue
		var previous: Vector2 = orthogonal[orthogonal.size() - 1]
		if absf(point.x - previous.x) > 0.001 and absf(point.y - previous.y) > 0.001:
			orthogonal.append(Vector2(point.x, previous.y))
		if not point.is_equal_approx(orthogonal[orthogonal.size() - 1]):
			orthogonal.append(point)

	var simplified: PackedVector2Array = PackedVector2Array()
	for i: int in range(orthogonal.size()):
		if i == 0 or i == orthogonal.size() - 1:
			simplified.append(orthogonal[i])
			continue
		var incoming: Vector2 = orthogonal[i] - orthogonal[i - 1]
		var outgoing: Vector2 = orthogonal[i + 1] - orthogonal[i]
		var collinear_forward: bool = (
			(absf(incoming.x) < 0.001 and absf(outgoing.x) < 0.001)
			or (absf(incoming.y) < 0.001 and absf(outgoing.y) < 0.001)
		) and incoming.dot(outgoing) >= 0.0
		if not collinear_forward:
			simplified.append(orthogonal[i])
	return simplified


static func build_simplified_polyline(
	arrow_cells: Array[Vector2i],
	arrow_direction: Vector2i
) -> PackedVector2Array:
	var empty: PackedVector2Array = PackedVector2Array()
	if arrow_cells.size() < 2 or absi(arrow_direction.x) + absi(arrow_direction.y) != 1:
		return empty

	for i: int in range(1, arrow_cells.size()):
		var step: Vector2i = arrow_cells[i] - arrow_cells[i - 1]
		if absi(step.x) + absi(step.y) != 1:
			return empty

	var result: PackedVector2Array = PackedVector2Array()
	var tail_center: Vector2 = Vector2(arrow_cells[0]) + Vector2(0.5, 0.5)
	var first_step: Vector2 = Vector2(arrow_cells[1] - arrow_cells[0])
	var tail_direction: Vector2 = -first_step.normalized()
	result.append(tail_center + tail_direction * GameConfig.ARROW_TAIL_EXTEND_RATIO)
	for i: int in range(arrow_cells.size() - 1):
		result.append(Vector2(arrow_cells[i]) + Vector2(0.5, 0.5))

	var head_center: Vector2 = Vector2(arrow_cells[arrow_cells.size() - 1]) + Vector2(0.5, 0.5)
	var neck_to_head: Vector2 = Vector2(
		arrow_cells[arrow_cells.size() - 1] - arrow_cells[arrow_cells.size() - 2]
	)
	var pullback: float = minf(
		maxf(0.0, GameConfig.ARROW_HEAD_LENGTH_RATIO - GameConfig.ARROW_HEAD_REACH_RATIO),
		1.0
	)
	var head_base: Vector2 = head_center - Vector2(arrow_direction) * pullback
	if neck_to_head == Vector2(arrow_direction):
		result.append(head_base)
	else:
		result.append(head_center)
		result.append(head_base)
	return simplify_polyline(result)


func play_escape(max_travel: float, p_reduced_motion_override: int = -1, spawn_self_sparks: bool = true) -> void:
	set_hint_active(false)
	var skip_sparks: bool = _is_reduced_motion() if p_reduced_motion_override == -1 else (p_reduced_motion_override == 1)
	if spawn_self_sparks and not skip_sparks:
		_spawn_escape_sparks()
	is_escaping = true
	is_busy = true
	_kill_tween()

	var duration: float = clampf(
		0.24 + sqrt(maxf(1.0, max_travel)) * GameConfig.ESCAPE_STEP_DURATION,
		GameConfig.ESCAPE_MIN_DURATION,
		GameConfig.ESCAPE_MAX_DURATION
	)
	_tween = create_tween()
	if skip_sparks:
		duration = minf(duration, 0.14)
		_tween.set_trans(Tween.TRANS_LINEAR)
		_tween.set_ease(Tween.EASE_OUT)
	else:
		_tween.set_trans(Tween.TRANS_SINE)
		_tween.set_ease(Tween.EASE_IN)
	_tween.tween_method(_apply_offset, 0.0, max_travel, duration)
	_tween.tween_callback(queue_free)


func play_bump(bump_cells: float = GameConfig.BUMP_DISTANCE_CELLS) -> void:
	if is_busy:
		return
	set_hint_active(false)
	is_busy = true
	_kill_tween()
	var impact_color: Color = (
		GameConfig.get_blocked_color(true)
		if _is_shape_board
		else GameConfig.BLOCKED_IMPACT_COLOR
	)
	var blocked_color: Color = GameConfig.get_blocked_color(_is_shape_board)
	_set_color(impact_color)

	_tween = create_tween()
	if _is_reduced_motion():
		var tw_reduced_peak: MethodTweener = _tween.tween_method(
			_apply_bump_color,
			impact_color,
			blocked_color,
			GameConfig.BUMP_OUT_DURATION
		)
		tw_reduced_peak.set_trans(Tween.TRANS_SINE)
		tw_reduced_peak.set_ease(Tween.EASE_OUT)
		var tw_reduced_return: MethodTweener = _tween.tween_method(
			_apply_bump_color,
			blocked_color,
			_base_color,
			GameConfig.BUMP_BACK_DURATION
		)
		tw_reduced_return.set_trans(Tween.TRANS_SINE)
		tw_reduced_return.set_ease(Tween.EASE_IN_OUT)
	else:
		var tw_out: MethodTweener = _tween.tween_method(
			_apply_offset, 0.0, bump_cells, GameConfig.BUMP_OUT_DURATION
		)
		tw_out.set_trans(Tween.TRANS_QUAD)
		tw_out.set_ease(Tween.EASE_OUT)
		var tw_peak: MethodTweener = _tween.parallel().tween_method(
			_apply_bump_color,
			impact_color,
			blocked_color,
			GameConfig.BUMP_OUT_DURATION
		)
		tw_peak.set_trans(Tween.TRANS_SINE)
		tw_peak.set_ease(Tween.EASE_OUT)
		var tw_back: MethodTweener = _tween.tween_method(
			_apply_offset, bump_cells, 0.0, GameConfig.BUMP_BACK_DURATION
		)
		tw_back.set_trans(Tween.TRANS_QUAD)
		tw_back.set_ease(Tween.EASE_IN)
		var tw_color_return: MethodTweener = _tween.parallel().tween_method(
			_apply_bump_color,
			blocked_color,
			_base_color,
			GameConfig.BUMP_BACK_DURATION
		)
		tw_color_return.set_trans(Tween.TRANS_SINE)
		tw_color_return.set_ease(Tween.EASE_IN_OUT)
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
	_line.width = cell_size * GameConfig.ARROW_STROKE_RATIO
	_line.default_color = _base_color
	_line.begin_cap_mode = Line2D.LINE_CAP_BOX
	_line.end_cap_mode = Line2D.LINE_CAP_NONE
	_line.joint_mode = Line2D.LINE_JOINT_SHARP
	_line.sharp_limit = 2.0
	_line.antialiased = true
	_line_points.resize(cells.size() + 3)
	_line.clear_points()
	for i: int in range(_line_points.size()):
		_line_points[i] = Vector2.ZERO
		_line.add_point(Vector2.ZERO)
	add_child(_line)

	_head = Polygon2D.new()
	_head.color = _base_color
	_head.polygon = _build_head_polygon()
	add_child(_head)


func _build_head_polygon() -> PackedVector2Array:
	var reach: float = GameConfig.ARROW_HEAD_REACH_RATIO * cell_size
	var base_x: float = (
		GameConfig.ARROW_HEAD_REACH_RATIO - GameConfig.ARROW_HEAD_LENGTH_RATIO
	) * cell_size
	var half_width: float = GameConfig.ARROW_HEAD_WIDTH_RATIO * cell_size * 0.5
	return PackedVector2Array([
		Vector2(reach, 0.0),
		Vector2(base_x, -half_width),
		Vector2(base_x, half_width),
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
	var tail_g: Vector2 = _sample_grid(s_start)
	var tail_next_g: Vector2 = _sample_grid(s_start + 0.01)
	var local_tail_direction: Vector2 = tail_next_g - tail_g
	if local_tail_direction.length_squared() < 0.0001:
		local_tail_direction = Vector2(direction)
	else:
		local_tail_direction = local_tail_direction.normalized()
	var first_step: Vector2 = Vector2(cells[1] - cells[0])
	var tail_back_direction: Vector2 = -first_step.normalized()
	_tail_elbow_grid = tail_g
	_has_tail_elbow = tail_back_direction.distance_squared_to(-local_tail_direction) > 0.0001
	var point_count: int = 0
	_line_points[point_count] = (
		tail_g + tail_back_direction * GameConfig.ARROW_TAIL_EXTEND_RATIO
	) * cell_size
	point_count += 1
	if _has_tail_elbow:
		_line_points[point_count] = tail_g * cell_size
		point_count += 1
	var head_pullback: float = minf(
		maxf(0.0, GameConfig.ARROW_HEAD_LENGTH_RATIO - GameConfig.ARROW_HEAD_REACH_RATIO),
		minf(_seg_len, 1.0)
	)
	var head_base_distance: float = s_end - head_pullback
	var first_mid: int = int(floor(s_start)) + 1
	var mid: int = first_mid
	while float(mid) < head_base_distance and mid < _track_grid.size():
		_line_points[point_count] = _track_grid[mid] * cell_size
		point_count += 1
		mid += 1
	var base_point: Vector2 = _sample_grid(head_base_distance) * cell_size
	_line_points[point_count] = base_point
	point_count += 1
	for i: int in range(point_count, _line_points.size()):
		_line_points[i] = base_point
	for i: int in range(_line_points.size()):
		_line.set_point_position(i, _line_points[i])

	var tip_g: Vector2 = _sample_grid(s_end)
	var prev_g: Vector2 = _sample_grid(maxf(0.0, s_end - 0.15))
	var tangent: Vector2 = tip_g - prev_g
	if tangent.length_squared() < 0.0001:
		tangent = Vector2(direction)
	_head.position = tip_g * cell_size
	_head.rotation = tangent.angle()
	_visible_start_distance = s_start
	_visible_end_distance = head_base_distance
	queue_redraw()


func _apply_hint_pulse(t: float) -> void:
	if _line == null or _head == null:
		return
	var base_w: float = cell_size * GameConfig.ARROW_STROKE_RATIO
	_line.width = lerpf(base_w * 1.08, base_w * GameConfig.HINT_WIDTH_SCALE, t)
	var head_s: float = lerpf(1.04, GameConfig.HINT_HEAD_SCALE, t)
	_head.scale = Vector2(head_s, head_s)
	_set_color(
		_base_color.lerp(
			GameConfig.get_hint_color(_is_shape_board),
			lerpf(0.65, 1.0, t)
		)
	)
	modulate.a = lerpf(0.84, 1.0, t)
	queue_redraw()


func _spawn_escape_sparks() -> void:
	if not is_inside_tree() or get_parent() == null or _head == null:
		return

	var spark_ramp: Gradient = Gradient.new()
	spark_ramp.set_color(0, Color.WHITE)
	spark_ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))

	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.position = _head.position
	sparks.amount = GameConfig.SPARK_PARTICLE_COUNT
	sparks.lifetime = GameConfig.SPARK_LIFETIME
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.direction = -Vector2(direction)
	sparks.spread = 65.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = cell_size * 0.9
	sparks.initial_velocity_max = cell_size * 2.3
	sparks.damping_min = cell_size * 2.2
	sparks.damping_max = cell_size * 3.4
	sparks.scale_amount_min = maxf(3.0, cell_size * 0.055)
	sparks.scale_amount_max = maxf(5.5, cell_size * 0.105)
	sparks.color = _base_color
	sparks.color_ramp = spark_ramp
	sparks.finished.connect(sparks.queue_free)
	get_parent().add_child(sparks)
	sparks.emitting = true


func _is_reduced_motion() -> bool:
	if not is_inside_tree():
		return false
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null:
		return bool(save_mgr.get("reduced_motion"))
	return false


func _restore_visual_state() -> void:
	modulate = Color.WHITE
	if _line != null:
		_line.width = cell_size * GameConfig.ARROW_STROKE_RATIO
		_line.default_color = _base_color
	if _head != null:
		_head.scale = Vector2.ONE
		_head.color = _base_color
	queue_redraw()


func _set_color(color: Color) -> void:
	_line.default_color = color
	_head.color = color
	queue_redraw()


func _apply_bump_color(color: Color) -> void:
	_set_color(color)


func _on_bump_finished() -> void:
	_restore_visual_state()
	is_busy = false


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _kill_hint_tween() -> void:
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint_tween = null
