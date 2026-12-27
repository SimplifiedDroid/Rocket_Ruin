class_name HeartsView
extends Control

const HEART_SIZE: float = 32.0
const HEART_SPACING: float = 10.0
const HEART_PADDING: float = 6.0
const HEART_SAMPLES: int = 28

var _current_hearts: int = GameConfig.DEFAULT_HEARTS
var _max_hearts: int = GameConfig.DEFAULT_HEARTS
var _unit_polygon: PackedVector2Array = PackedVector2Array()
var _loss_anim_index: int = -1
var _loss_anim_progress: float = 0.0
var _loss_tween: Tween = null
var _save_manager_override: Node = null
var _has_reduced_motion_override: bool = false
var _reduced_motion_override: bool = false


func _init() -> void:
	_build_unit_polygon()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	_kill_loss_tween()
	_loss_anim_index = -1


func set_hearts(current: int, max_hearts: int, animate_loss: bool = false) -> void:
	var prev_hearts: int = _current_hearts
	var prev_max: int = _max_hearts

	_max_hearts = maxi(1, max_hearts)
	_current_hearts = clampi(current, 0, _max_hearts)

	if _max_hearts != prev_max:
		update_minimum_size()

	_kill_loss_tween()
	_loss_anim_index = -1
	_loss_anim_progress = 0.0

	if animate_loss and _current_hearts < prev_hearts and not _is_reduced_motion() and is_inside_tree():
		_loss_anim_index = _current_hearts
		_loss_tween = create_tween()
		_loss_tween.tween_method(
			_update_loss_anim,
			0.0,
			1.0,
			GameConfig.HEART_LOSS_DURATION
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_loss_tween.tween_callback(_on_loss_anim_finished)
	else:
		queue_redraw()


func get_current_hearts() -> int:
	return _current_hearts


func get_max_hearts() -> int:
	return _max_hearts


func get_lost_hearts() -> int:
	return maxi(0, _max_hearts - _current_hearts)


func _get_minimum_size() -> Vector2:
	var total_w: float = (
		float(_max_hearts) * HEART_SIZE
		+ float(maxi(0, _max_hearts - 1)) * HEART_SPACING
		+ HEART_PADDING * 2.0
	)
	var total_h: float = HEART_SIZE + HEART_PADDING * 2.0
	return Vector2(total_w, total_h)


func _draw() -> void:
	if _unit_polygon.is_empty():
		_build_unit_polygon()

	var total_w: float = (
		float(_max_hearts) * HEART_SIZE
		+ float(maxi(0, _max_hearts - 1)) * HEART_SPACING
	)
	var start_x: float = maxf(HEART_PADDING, size.x - HEART_PADDING - total_w)
	var center_y: float = size.y * 0.5 if size.y > 0.0 else (HEART_SIZE * 0.5 + HEART_PADDING)

	for idx: int in range(_max_hearts):
		var center: Vector2 = Vector2(
			start_x + float(idx) * (HEART_SIZE + HEART_SPACING) + HEART_SIZE * 0.5,
			center_y
		)
		var is_active: bool = idx < _current_hearts
		var is_animating_loss: bool = idx == _loss_anim_index
		_draw_heart(center, is_active, is_animating_loss)


func _draw_heart(center: Vector2, is_active: bool, is_animating_loss: bool) -> void:
	var scale_factor: float = HEART_SIZE
	var fill_color: Color = GameConfig.ERROR_COLOR if is_active else GameConfig.HEART_LOST_FILL
	var outline_color: Color = GameConfig.HEART_ACTIVE_BORDER if is_active else GameConfig.HEART_LOST_OUTLINE

	if is_animating_loss:
		var pop: float = sin(_loss_anim_progress * PI)
		scale_factor = HEART_SIZE * (1.0 + 0.28 * pop)
		fill_color = GameConfig.ERROR_COLOR.lerp(GameConfig.HEART_LOST_FILL, _loss_anim_progress)
		outline_color = GameConfig.ERROR_COLOR.lerp(GameConfig.HEART_LOST_OUTLINE, _loss_anim_progress)

	var poly: PackedVector2Array = PackedVector2Array()
	poly.resize(_unit_polygon.size())
	for i: int in range(_unit_polygon.size()):
		poly[i] = center + _unit_polygon[i] * scale_factor

	draw_colored_polygon(poly, fill_color)

	var closed_poly: PackedVector2Array = PackedVector2Array(poly)
	closed_poly.append(poly[0])
	draw_polyline(closed_poly, outline_color, 1.8, true)

	if is_active:
		draw_circle(
			center + Vector2(-scale_factor * 0.19, -scale_factor * 0.16),
			scale_factor * 0.085,
			GameConfig.HEART_ACTIVE_HIGHLIGHT
		)


func _build_unit_polygon() -> void:
	_unit_polygon.clear()
	_unit_polygon.resize(HEART_SAMPLES)
	for i: int in range(HEART_SAMPLES):
		var t: float = float(i) / float(HEART_SAMPLES) * TAU
		var hx: float = 16.0 * pow(sin(t), 3.0)
		var hy: float = -(
			13.0 * cos(t)
			- 5.0 * cos(2.0 * t)
			- 2.0 * cos(3.0 * t)
			- cos(4.0 * t)
		)
		_unit_polygon[i] = Vector2(hx / 32.0, (hy - 2.0) / 31.0)


func _update_loss_anim(progress: float) -> void:
	_loss_anim_progress = progress
	queue_redraw()


func _on_loss_anim_finished() -> void:
	_loss_anim_index = -1
	_loss_anim_progress = 0.0
	queue_redraw()


func _kill_loss_tween() -> void:
	if _loss_tween != null and _loss_tween.is_valid():
		_loss_tween.kill()
	_loss_tween = null


func set_save_manager_for_test(mgr: Node) -> void:
	_save_manager_override = mgr


func set_reduced_motion(enabled: bool) -> void:
	_has_reduced_motion_override = true
	_reduced_motion_override = enabled


func _is_reduced_motion() -> bool:
	if _has_reduced_motion_override:
		return _reduced_motion_override
	if is_instance_valid(_save_manager_override):
		return bool(_save_manager_override.get("reduced_motion"))
	if not is_inside_tree():
		return false
	var save_mgr: Node = get_node_or_null("/root/SaveManager")
	if save_mgr != null:
		return bool(save_mgr.get("reduced_motion"))
	return false
