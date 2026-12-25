class_name SafeAreaHelper
extends RefCounted


static func compute_margins(
	window_size: Vector2i,
	safe_rect: Rect2i,
	scale_factor: float = 1.0
) -> Dictionary:
	if (
		window_size.x <= 0
		or window_size.y <= 0
		or safe_rect.size.x <= 0
		or safe_rect.size.y <= 0
		or scale_factor <= 0.0
	):
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

	var window_rect: Rect2i = Rect2i(Vector2i.ZERO, window_size)
	var clipped: Rect2i = window_rect.intersection(safe_rect)
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

	return {
		"left": maxf(0.0, float(clipped.position.x) * scale_factor),
		"top": maxf(0.0, float(clipped.position.y) * scale_factor),
		"right": maxf(0.0, float(window_size.x - clipped.end.x) * scale_factor),
		"bottom": maxf(0.0, float(window_size.y - clipped.end.y) * scale_factor),
	}


static func compute_insets_from_window(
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

	if not is_mobile and not window_rect.encloses(safe_area):
		return Vector4.ZERO

	var local_safe: Rect2i = Rect2i(
		safe_area.position - window_rect.position,
		safe_area.size
	)
	var clipped: Rect2i = Rect2i(Vector2i.ZERO, window_rect.size).intersection(local_safe)
	if clipped.size.x <= 0 or clipped.size.y <= 0:
		return Vector4.ZERO

	var scale_x: float = viewport_size.x / float(window_rect.size.x)
	var scale_y: float = viewport_size.y / float(window_rect.size.y)
	var margins_x: Dictionary = compute_margins(window_rect.size, clipped, scale_x)
	var margins_y: Dictionary = compute_margins(window_rect.size, clipped, scale_y)
	return Vector4(
		float(margins_x["left"]),
		float(margins_y["top"]),
		float(margins_x["right"]),
		float(margins_y["bottom"])
	)
