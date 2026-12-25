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
var _hint_tween: Tween = null
var _is_hint_active: bool = false


func _exit_tree() -> void:
	_is_hint_active = false
	_kill_hint_tween()
	_kill_tween()
	_restore_visual_state()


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
	if _is_hint_active and _hint_tween == null:
		_line.width *= GameConfig.HINT_WIDTH_SCALE
	_head.polygon = _build_head_polygon()
	if not is_busy:
		_apply_offset(0.0)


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
	_set_color(GameConfig.ERROR_COLOR)

	_tween = create_tween()
	if _is_reduced_motion():
		_tween.tween_interval(GameConfig.BUMP_OUT_DURATION + GameConfig.BUMP_BACK_DURATION)
	else:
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
	_line.begin_cap_mode = Line2D.LINE_CAP_BOX
	_line.end_cap_mode = Line2D.LINE_CAP_NONE
	_line.joint_mode = Line2D.LINE_JOINT_SHARP
	_line.sharp_limit = 2.0
	_line.antialiased = true
	add_child(_line)

	_head = Polygon2D.new()
	_head.color = _base_color
	_head.polygon = _build_head_polygon()
	add_child(_head)


func _build_head_polygon() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(cell_size * 0.38, 0.0),
		Vector2(-cell_size * 0.18, -cell_size * 0.25),
		Vector2(-cell_size * 0.08, 0.0),
		Vector2(-cell_size * 0.18, cell_size * 0.25),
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


func _apply_hint_pulse(t: float) -> void:
	if _line == null or _head == null:
		return
	var base_w: float = cell_size * GameConfig.LINE_WIDTH_RATIO
	_line.width = lerpf(base_w * 1.08, base_w * GameConfig.HINT_WIDTH_SCALE, t)
	var head_s: float = lerpf(1.04, GameConfig.HINT_HEAD_SCALE, t)
	_head.scale = Vector2(head_s, head_s)
	_set_color(_base_color.lerp(GameConfig.HINT_COLOR, lerpf(0.65, 1.0, t)))
	modulate.a = lerpf(0.84, 1.0, t)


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
	sparks.color = _base_color.lerp(GameConfig.RUNE_CYAN, 0.38)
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
		_line.width = cell_size * GameConfig.LINE_WIDTH_RATIO
		_line.default_color = _base_color
	if _head != null:
		_head.scale = Vector2.ONE
		_head.color = _base_color


func _set_color(color: Color) -> void:
	_line.default_color = color
	_head.color = color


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
