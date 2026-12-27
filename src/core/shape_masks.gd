class_name ShapeMasks
extends RefCounted

static var _cached_random_shape_pool: Array[Dictionary] = []
static var _cached_random_shape_masks: Dictionary[String, PackedByteArray] = {}


static func get_all_shapes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for shape: ShapeDefinition in BoardShapes.get_all_shapes():
		result.append({
			"id": shape.id,
			"label": shape.display_name,
			"width": shape.width,
			"height": shape.height,
			"mask": shape.shape_mask.duplicate(),
		})
	return result


static func get_mask(shape_id: String) -> PackedByteArray:
	var shape: ShapeDefinition = BoardShapes.get_shape_by_id(shape_id)
	if shape == null:
		return PackedByteArray()
	return shape.shape_mask.duplicate()


static func is_cell_active(mask: PackedByteArray, width: int, x: int, y: int) -> bool:
	if width <= 0 or x < 0 or y < 0 or x >= width:
		return false
	var idx: int = y * width + x
	if idx < 0 or idx >= mask.size():
		return false
	return mask[idx] != 0


static func count_active_cells(mask: PackedByteArray) -> int:
	var count: int = 0
	for val: int in mask:
		if val != 0:
			count += 1
	return count


static func point_in_polygon(p: Vector2, poly: PackedVector2Array) -> bool:
	if poly.size() < 3:
		return false
	var inside: bool = false
	var previous: int = poly.size() - 1
	for current: int in range(poly.size()):
		var current_point: Vector2 = poly[current]
		var previous_point: Vector2 = poly[previous]
		if (current_point.y > p.y) != (previous_point.y > p.y):
			var cross_x: float = (
				(previous_point.x - current_point.x)
				* (p.y - current_point.y)
				/ (previous_point.y - current_point.y)
				+ current_point.x
			)
			if p.x < cross_x:
				inside = not inside
		previous = current
	return inside


static func rasterize_shape(
	width: int,
	height: int,
	include_polys: Array,
	subtract_polys: Array = [],
	extra_circles: Array = [],
	subtract_circles: Array = []
) -> PackedByteArray:
	if width <= 0 or height <= 0:
		push_error("ShapeMasks.rasterize_shape: dimensions must be positive.")
		return PackedByteArray()

	var mask: PackedByteArray = PackedByteArray()
	mask.resize(width * height)
	mask.fill(0)
	for y: int in range(height):
		var normalized_y: float = (float(y) + 0.5) / float(height)
		for x: int in range(width):
			var p: Vector2 = Vector2(
				(float(x) + 0.5) / float(width),
				normalized_y
			)
			var included: bool = false
			for polygon_value: Variant in include_polys:
				var polygon: PackedVector2Array = polygon_value
				if point_in_polygon(p, polygon):
					included = true
					break
			if not included:
				for circle_value: Variant in extra_circles:
					var circle: Vector3 = circle_value
					var center: Vector2 = Vector2(circle.x, circle.y)
					if p.distance_squared_to(center) <= circle.z * circle.z:
						included = true
						break
			if not included:
				continue

			var excluded: bool = false
			for polygon_value: Variant in subtract_polys:
				var polygon: PackedVector2Array = polygon_value
				if point_in_polygon(p, polygon):
					excluded = true
					break
			if not excluded:
				for circle_value: Variant in subtract_circles:
					var circle: Vector3 = circle_value
					var center: Vector2 = Vector2(circle.x, circle.y)
					if p.distance_squared_to(center) <= circle.z * circle.z:
						excluded = true
						break
			if not excluded:
				mask[y * width + x] = 1
	return prune_isolated_cells(mask, width, height)


static func prune_isolated_cells(
	mask: PackedByteArray,
	width: int,
	height: int
) -> PackedByteArray:
	if width <= 0 or height <= 0 or mask.size() != width * height:
		push_error("ShapeMasks.prune_isolated_cells: mask dimensions do not match.")
		return PackedByteArray()
	var result: PackedByteArray = mask.duplicate()
	for y: int in range(height):
		for x: int in range(width):
			var idx: int = y * width + x
			if mask[idx] == 0:
				continue
			var degree: int = 0
			if x > 0 and mask[idx - 1] != 0:
				degree += 1
			if x + 1 < width and mask[idx + 1] != 0:
				degree += 1
			if y > 0 and mask[idx - width] != 0:
				degree += 1
			if y + 1 < height and mask[idx + width] != 0:
				degree += 1
			if degree == 0:
				result[idx] = 0
	return result


static func compile_ascii_mask(rows: PackedStringArray) -> PackedByteArray:
	if rows.is_empty():
		push_error("ShapeMasks.compile_ascii_mask: rows cannot be empty.")
		return PackedByteArray()
	var width: int = rows[0].length()
	if width <= 0:
		push_error("ShapeMasks.compile_ascii_mask: row width must be > 0.")
		return PackedByteArray()

	var mask: PackedByteArray = PackedByteArray()
	mask.resize(width * rows.size())
	for y: int in range(rows.size()):
		var row: String = rows[y]
		if row.length() != width:
			push_error(
				"ShapeMasks.compile_ascii_mask: row %d width %d != %d."
				% [y, row.length(), width]
			)
			return PackedByteArray()
		for x: int in range(width):
			var symbol: String = row.substr(x, 1)
			if symbol != "#" and symbol != ".":
				push_error(
					"ShapeMasks.compile_ascii_mask: invalid symbol '%s' at (%d, %d)."
					% [symbol, x, y]
				)
				return PackedByteArray()
			mask[y * width + x] = 1 if symbol == "#" else 0
	return mask


static func get_random_shape_pool() -> Array[Dictionary]:
	_ensure_random_shape_pool()
	var result: Array[Dictionary] = []
	for shape: Dictionary in _cached_random_shape_pool:
		var shape_id: String = str(shape["id"])
		result.append({
			"id": shape_id,
			"label": str(shape["label"]),
			"width": int(shape["width"]),
			"height": int(shape["height"]),
			"mask": _cached_random_shape_masks[shape_id].duplicate(),
			"is_silhouette_pool": true,
		})
	return result


static func get_shape_for_difficulty(
	shape_id: String,
	difficulty: int = GameConfig.ShapeDifficulty.HARD
) -> Dictionary:
	var spec: Dictionary = GameConfig.get_shape_difficulty_spec(difficulty)
	var diff_id: String = str(spec["id"])
	var cache_key: String = "%s_%s" % [shape_id, diff_id]

	var def_entry: Dictionary = {}
	for entry: Dictionary in _get_random_shape_definitions():
		if str(entry["id"]) == shape_id:
			def_entry = entry
			break
	if def_entry.is_empty():
		return {}

	var base_w: int = int(def_entry["width"])
	var base_h: int = int(def_entry["height"])
	var scale_factor: float = float(spec["scale"])
	var scaled_w: int = clampi(int(round(float(base_w) * scale_factor)), 20, 62)
	var scaled_h: int = clampi(int(round(float(base_h) * scale_factor)), 20, 62)

	var mask: PackedByteArray
	if _cached_random_shape_masks.has(cache_key):
		mask = _cached_random_shape_masks[cache_key]
	else:
		if shape_id == "heart":
			mask = _rasterize_heart(scaled_w, scaled_h)
		else:
			mask = rasterize_shape(
				scaled_w,
				scaled_h,
				def_entry["include_polys"],
				def_entry["subtract_polys"],
				def_entry["extra_circles"],
				def_entry["subtract_circles"]
			)
		_cached_random_shape_masks[cache_key] = mask

	return {
		"id": shape_id,
		"label": str(def_entry["label"]),
		"width": scaled_w,
		"height": scaled_h,
		"mask": mask.duplicate(),
		"difficulty": difficulty,
		"difficulty_id": diff_id,
		"difficulty_label": str(spec["label"]),
		"is_silhouette_pool": true,
	}


static func pick_random_shape_challenge(
	rng: RandomNumberGenerator,
	exclude_shape_id: String = ""
) -> Dictionary:
	if rng == null:
		push_error("ShapeMasks.pick_random_shape_challenge: rng cannot be null.")
		return {}
	var base_shape: Dictionary = pick_random_shape(rng, exclude_shape_id)
	if base_shape.is_empty():
		return {}
	var shape_id: String = str(base_shape["id"])
	var diffs: Array[int] = GameConfig.get_all_shape_difficulties()
	var picked_diff: int = diffs[rng.randi_range(0, diffs.size() - 1)]
	return get_shape_for_difficulty(shape_id, picked_diff)


static func pick_random_shape(
	rng: RandomNumberGenerator,
	exclude_id: String = ""
) -> Dictionary:
	if rng == null:
		push_error("ShapeMasks.pick_random_shape: rng cannot be null.")
		return {}
	var pool: Array[Dictionary] = get_random_shape_pool()
	if pool.is_empty():
		return {}
	var choices: Array[Dictionary] = []
	for shape: Dictionary in pool:
		if str(shape["id"]) != exclude_id:
			choices.append(shape)
	if choices.is_empty():
		return {}
	return choices[rng.randi_range(0, choices.size() - 1)]


static func _ensure_random_shape_pool() -> void:
	if not _cached_random_shape_pool.is_empty():
		return
	for shape: Dictionary in _get_random_shape_definitions():
		var shape_id: String = str(shape["id"])
		var width: int = int(shape["width"])
		var height: int = int(shape["height"])
		var mask: PackedByteArray
		if shape_id == "heart":
			mask = _rasterize_heart(width, height)
		else:
			mask = rasterize_shape(
				width,
				height,
				shape["include_polys"],
				shape["subtract_polys"],
				shape["extra_circles"],
				shape["subtract_circles"]
			)
		_cached_random_shape_masks[shape_id] = mask
		_cached_random_shape_pool.append({
			"id": shape_id,
			"label": str(shape["label"]),
			"width": width,
			"height": height,
		})


static func _get_random_shape_definitions() -> Array[Dictionary]:
	return [
		{
			"id": "star",
			"label": "Star",
			"width": 34,
			"height": 34,
			"include_polys": [_make_star_polygon()],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [],
		},
		{
			"id": "heart",
			"label": "Heart",
			"width": 32,
			"height": 32,
			"include_polys": [],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [],
		},
		{
			"id": "crown",
			"label": "Crown",
			"width": 34,
			"height": 30,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.14, 0.88),
					Vector2(0.10, 0.20),
					Vector2(0.31, 0.42),
					Vector2(0.50, 0.07),
					Vector2(0.69, 0.42),
					Vector2(0.90, 0.20),
					Vector2(0.86, 0.88),
					Vector2(0.76, 0.92),
					Vector2(0.24, 0.92),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [
				Vector3(0.34, 0.78, 0.026),
				Vector3(0.50, 0.78, 0.026),
				Vector3(0.66, 0.78, 0.026),
			],
		},
		{
			"id": "sword",
			"label": "Sword",
			"width": 30,
			"height": 36,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.50, 0.04),
					Vector2(0.60, 0.19),
					Vector2(0.58, 0.56),
					Vector2(0.42, 0.56),
					Vector2(0.40, 0.19),
				]),
				PackedVector2Array([
					Vector2(0.16, 0.58),
					Vector2(0.84, 0.58),
					Vector2(0.70, 0.69),
					Vector2(0.30, 0.69),
				]),
				PackedVector2Array([
					Vector2(0.45, 0.67),
					Vector2(0.55, 0.67),
					Vector2(0.55, 0.86),
					Vector2(0.45, 0.86),
				]),
				PackedVector2Array([
					Vector2(0.50, 0.81),
					Vector2(0.64, 0.91),
					Vector2(0.50, 0.99),
					Vector2(0.36, 0.91),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [],
		},
		{
			"id": "lightning",
			"label": "Lightning",
			"width": 30,
			"height": 34,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.70, 0.05),
					Vector2(0.25, 0.55),
					Vector2(0.48, 0.55),
					Vector2(0.33, 0.96),
					Vector2(0.82, 0.38),
					Vector2(0.57, 0.38),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [],
		},
		{
			"id": "rocket",
			"label": "Rocket",
			"width": 32,
			"height": 36,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.50, 0.04),
					Vector2(0.64, 0.20),
					Vector2(0.64, 0.68),
					Vector2(0.92, 0.87),
					Vector2(0.70, 0.82),
					Vector2(0.64, 0.97),
					Vector2(0.36, 0.97),
					Vector2(0.30, 0.82),
					Vector2(0.08, 0.87),
					Vector2(0.36, 0.68),
					Vector2(0.36, 0.20),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [Vector3(0.50, 0.40, 0.07)],
		},
		{
			"id": "shield",
			"label": "Shield",
			"width": 32,
			"height": 34,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.15, 0.12),
					Vector2(0.34, 0.15),
					Vector2(0.50, 0.13),
					Vector2(0.66, 0.15),
					Vector2(0.85, 0.12),
					Vector2(0.85, 0.58),
					Vector2(0.78, 0.75),
					Vector2(0.50, 0.95),
					Vector2(0.22, 0.75),
					Vector2(0.15, 0.58),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [],
		},
		{
			"id": "rook",
			"label": "Rook",
			"width": 32,
			"height": 34,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.12, 0.76),
					Vector2(0.12, 0.72),
					Vector2(0.26, 0.62),
					Vector2(0.22, 0.34),
					Vector2(0.14, 0.28),
					Vector2(0.14, 0.06),
					Vector2(0.32, 0.06),
					Vector2(0.32, 0.22),
					Vector2(0.44, 0.22),
					Vector2(0.44, 0.06),
					Vector2(0.56, 0.06),
					Vector2(0.56, 0.22),
					Vector2(0.68, 0.22),
					Vector2(0.68, 0.06),
					Vector2(0.86, 0.06),
					Vector2(0.86, 0.28),
					Vector2(0.78, 0.34),
					Vector2(0.74, 0.62),
					Vector2(0.88, 0.72),
					Vector2(0.88, 0.76),
				]),
				PackedVector2Array([
					Vector2(0.08, 0.84),
					Vector2(0.92, 0.84),
					Vector2(0.92, 0.96),
					Vector2(0.08, 0.96),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [],
		},
		{
			"id": "knight",
			"label": "Knight",
			"width": 30,
			"height": 34,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.14, 0.76),
					Vector2(0.86, 0.76),
					Vector2(0.86, 0.62),
					Vector2(0.84, 0.44),
					Vector2(0.76, 0.26),
					Vector2(0.64, 0.14),
					Vector2(0.50, 0.08),
					Vector2(0.42, 0.04),
					Vector2(0.38, 0.11),
					Vector2(0.28, 0.16),
					Vector2(0.14, 0.28),
					Vector2(0.10, 0.36),
					Vector2(0.16, 0.43),
					Vector2(0.26, 0.42),
					Vector2(0.36, 0.36),
					Vector2(0.44, 0.38),
					Vector2(0.40, 0.48),
					Vector2(0.26, 0.58),
					Vector2(0.16, 0.68),
					Vector2(0.14, 0.76),
				]),
				PackedVector2Array([
					Vector2(0.10, 0.84),
					Vector2(0.90, 0.84),
					Vector2(0.90, 0.96),
					Vector2(0.10, 0.96),
				]),
			],
			"subtract_polys": [],
			"extra_circles": [],
			"subtract_circles": [Vector3(0.24, 0.39, 0.025)],
		},
		{
			"id": "cat",
			"label": "Cat",
			"width": 32,
			"height": 32,
			"include_polys": [
				PackedVector2Array([
					Vector2(0.15, 0.42),
					Vector2(0.12, 0.08),
					Vector2(0.39, 0.28),
					Vector2(0.50, 0.25),
					Vector2(0.61, 0.28),
					Vector2(0.88, 0.08),
					Vector2(0.85, 0.42),
					Vector2(0.91, 0.55),
					Vector2(0.87, 0.71),
					Vector2(0.76, 0.84),
					Vector2(0.62, 0.91),
					Vector2(0.50, 0.94),
					Vector2(0.38, 0.91),
					Vector2(0.24, 0.84),
					Vector2(0.13, 0.71),
					Vector2(0.09, 0.55),
				]),
			],
			"subtract_polys": [
				_make_ellipse_polygon(Vector2(0.34, 0.46), Vector2(0.085, 0.065)),
				_make_ellipse_polygon(Vector2(0.66, 0.46), Vector2(0.085, 0.065)),
			],
			"extra_circles": [],
			"subtract_circles": [],
		},
	]


static func _make_star_polygon() -> PackedVector2Array:
	var polygon: PackedVector2Array = PackedVector2Array()
	polygon.resize(10)
	for vertex: int in range(10):
		var radius: float = 0.47 if vertex % 2 == 0 else 0.19
		var angle: float = -PI / 2.0 + float(vertex) * PI / 5.0
		polygon[vertex] = Vector2(
			0.50 + cos(angle) * radius,
			0.54 + sin(angle) * radius
		)
	return polygon


static func _make_ellipse_polygon(
	center: Vector2,
	radii: Vector2,
	segments: int = 16
) -> PackedVector2Array:
	var polygon: PackedVector2Array = PackedVector2Array()
	polygon.resize(segments)
	for vertex: int in range(segments):
		var angle: float = TAU * float(vertex) / float(segments)
		polygon[vertex] = Vector2(
			center.x + cos(angle) * radii.x,
			center.y + sin(angle) * radii.y
		)
	return polygon


static func _rasterize_heart(width: int, height: int) -> PackedByteArray:
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(width * height)
	mask.fill(0)
	for y: int in range(height):
		var normalized_y: float = (float(y) + 0.5) / float(height)
		var py: float = 1.32 - normalized_y * 2.44
		for x: int in range(width):
			var normalized_x: float = (float(x) + 0.5) / float(width)
			var px: float = normalized_x * 2.56 - 1.28
			var radial: float = px * px + py * py - 1.0
			var curve: float = pow(radial, 3.0) - px * px * pow(py, 3.0)
			if curve <= 0.0:
				mask[y * width + x] = 1
	return prune_isolated_cells(mask, width, height)
