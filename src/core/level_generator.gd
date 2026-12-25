class_name LevelGenerator
extends RefCounted

const EMPTY_CELL: int = -1
const SHAPE_MIN_COVERAGE: float = 0.65
const INFINITE_MIN_COVERAGE: float = 0.62
const LARGE_GRID_MIN_COVERAGE: float = 0.65
const MAX_RETRY_SALTS: int = 24
const LARGE_GRID_MAX_RETRY_SALTS: int = 4
const CANDIDATE_SAMPLE_LIMIT: int = 28
const LARGE_GRID_SAMPLE_LIMIT: int = 8
const CARDINAL_DIRS: Array[Vector2i] = [
	Vector2i.RIGHT,
	Vector2i.LEFT,
	Vector2i.DOWN,
	Vector2i.UP,
]


static func hash_string_deterministic(text: String) -> int:
	var hash_val: int = 2166136261
	var bytes: PackedByteArray = text.to_utf8_buffer()
	for byte_val: int in bytes:
		hash_val = ((hash_val ^ byte_val) * 16777619) & 0x7FFFFFFF
	return hash_val


func generate_infinite_level(level_number: int) -> LevelData:
	var safe_level: int = maxi(1, level_number)
	var dims: Vector2i = _get_infinite_dimensions(safe_level)
	var width: int = dims.x
	var height: int = dims.y

	var min_len: int = 2
	var max_len: int = _get_infinite_max_length(safe_level)
	var target_coverage: float = _get_infinite_target_coverage(safe_level)
	var min_coverage: float = maxf(INFINITE_MIN_COVERAGE, target_coverage - 0.10)

	var full_mask: PackedByteArray = PackedByteArray()
	full_mask.resize(width * height)
	full_mask.fill(1)

	var base_seed: int = (1337001 + safe_level * 2654435761) & 0x7FFFFFFF
	return _generate_with_retries(
		safe_level,
		width,
		height,
		full_mask,
		"infinite",
		"",
		base_seed,
		min_len,
		max_len,
		target_coverage,
		min_coverage,
		PackedByteArray()
	)


func generate_shape_level(shape: ShapeDefinition, puzzle_index: int) -> LevelData:
	if shape == null or shape.width <= 0 or shape.height <= 0:
		push_error("LevelGenerator.generate_shape_level: invalid shape definition.")
		return generate_infinite_level(maxi(1, puzzle_index))

	var safe_index: int = maxi(1, puzzle_index)
	var shape_hash: int = hash_string_deterministic(shape.id)
	var min_len: int = 2
	var max_len: int = 4 if safe_index <= 3 else 5
	var target_coverage: float = 0.78 if safe_index <= 3 else 0.82
	var base_seed: int = (shape_hash * 1000003 + safe_index * 2654435761) & 0x7FFFFFFF

	return _generate_with_retries(
		safe_index,
		shape.width,
		shape.height,
		shape.shape_mask,
		"shape",
		shape.id,
		base_seed,
		min_len,
		max_len,
		target_coverage,
		SHAPE_MIN_COVERAGE,
		shape.shape_mask
	)


func generate_grid_level(p_width: int, p_height: int, seed_index: int = 1) -> LevelData:
	var width: int = GridPresets.clamp_grid_size(p_width)
	var height: int = GridPresets.clamp_grid_size(p_height)
	var safe_index: int = maxi(1, seed_index)
	var area: int = width * height

	var min_len: int = 2
	var max_len: int = 5
	var target_coverage: float = 0.78
	var min_coverage: float = INFINITE_MIN_COVERAGE
	if area >= 1024:
		max_len = 7
		target_coverage = 0.74
		min_coverage = LARGE_GRID_MIN_COVERAGE
	elif area > 144:
		max_len = 6
		target_coverage = 0.76
		min_coverage = LARGE_GRID_MIN_COVERAGE

	var full_mask: PackedByteArray = PackedByteArray()
	full_mask.resize(area)
	full_mask.fill(1)

	var base_seed: int = (
		(width * 73856093)
		^ (height * 19349663)
		^ (safe_index * 2654435761)
	) & 0x7FFFFFFF

	return _generate_with_retries(
		safe_index,
		width,
		height,
		full_mask,
		"grid",
		"%dx%d" % [width, height],
		base_seed,
		min_len,
		max_len,
		target_coverage,
		min_coverage,
		PackedByteArray()
	)


func _generate_with_retries(
	level_number: int,
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	mode: String,
	shape_id: String,
	base_seed: int,
	min_len: int,
	max_len: int,
	target_coverage: float,
	min_coverage: float,
	output_mask: PackedByteArray
) -> LevelData:
	var playable_total: int = _count_playable(playable_mask)
	var best_level: LevelData = null
	var best_filled: int = -1
	var max_retries: int = LARGE_GRID_MAX_RETRY_SALTS if playable_total >= 1024 else MAX_RETRY_SALTS

	for salt: int in range(max_retries):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = (base_seed + salt * 0x9E3779B9) & 0x7FFFFFFF

		var result: Dictionary = _attempt_generate(
			width,
			height,
			playable_mask,
			playable_total,
			min_len,
			max_len,
			target_coverage,
			rng
		)
		var candidate_arrows: Array[ArrowData] = result["arrows"]
		var filled_cells: int = result["filled_cells"]

		var candidate_level: LevelData = LevelData.new(
			level_number,
			width,
			height,
			GameConfig.DEFAULT_HEARTS,
			candidate_arrows,
			output_mask,
			mode,
			shape_id
		)

		if not _verify_solvable(candidate_level):
			continue

		if filled_cells > best_filled:
			best_filled = filled_cells
			best_level = candidate_level

		var ratio: float = float(filled_cells) / float(maxi(1, playable_total))
		if ratio >= min_coverage and candidate_arrows.size() >= 2:
			return candidate_level

	if best_level != null:
		return best_level

	push_error("LevelGenerator: fallback empty-safe generation for mode=%s id=%s #%d." % [
		mode,
		shape_id,
		level_number,
	])
	return LevelData.new(
		level_number,
		width,
		height,
		GameConfig.DEFAULT_HEARTS,
		[],
		output_mask,
		mode,
		shape_id
	)


func _attempt_generate(
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	playable_total: int,
	min_len: int,
	max_len: int,
	target_coverage: float,
	rng: RandomNumberGenerator
) -> Dictionary:
	var occupancy: PackedInt32Array = PackedInt32Array()
	occupancy.resize(width * height)
	occupancy.fill(EMPTY_CELL)

	var ray_hits: PackedInt32Array = PackedInt32Array()
	ray_hits.resize(width * height)
	ray_hits.fill(0)

	var row_min_occ: PackedInt32Array = PackedInt32Array()
	row_min_occ.resize(height)
	row_min_occ.fill(width)
	var row_max_occ: PackedInt32Array = PackedInt32Array()
	row_max_occ.resize(height)
	row_max_occ.fill(-1)
	var col_min_occ: PackedInt32Array = PackedInt32Array()
	col_min_occ.resize(width)
	col_min_occ.fill(height)
	var col_max_occ: PackedInt32Array = PackedInt32Array()
	col_max_occ.resize(width)
	col_max_occ.fill(-1)

	var center: Vector2 = Vector2(float(width - 1) * 0.5, float(height - 1) * 0.5)
	var max_dist: float = maxf(1.0, float(width - 1) * 0.5 + float(height - 1) * 0.5)

	# Order playable cells center-outward with mild radial jitter so interior cores
	# fill before outer lanes seal rows/columns.
	var keyed_cells: Array[Dictionary] = []
	for y: int in range(height):
		for x: int in range(width):
			var c_idx: int = y * width + x
			if playable_mask[c_idx] != 0:
				var dx: float = absf(float(x) - center.x)
				var dy: float = absf(float(y) - center.y)
				var ring_key: float = maxf(dx, dy) * 0.65 + (dx + dy) * 0.35 + rng.randf_range(0.0, 2.25)
				keyed_cells.append({
					"key": ring_key,
					"cell": Vector2i(x, y),
				})
	keyed_cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["key"]) < float(b["key"]))

	var ordered_cells: Array[Vector2i] = []
	ordered_cells.resize(keyed_cells.size())
	for i: int in range(keyed_cells.size()):
		ordered_cells[i] = keyed_cells[i]["cell"]

	var arrows: Array[ArrowData] = []
	var filled_cells: int = 0
	var next_id: int = 1
	var target_cells: int = mini(playable_total, int(ceil(float(playable_total) * target_coverage)))
	var is_large_grid: bool = playable_total > 256
	var sample_cap: int = LARGE_GRID_SAMPLE_LIMIT if is_large_grid else CANDIDATE_SAMPLE_LIMIT
	var cell_cursor: int = 0
	var max_passes: int = 2

	for pass_idx: int in range(max_passes):
		if pass_idx > 0:
			cell_cursor = 0
		while filled_cells < target_cells and cell_cursor < ordered_cells.size():
			var collected: Dictionary = _collect_frontier_head_dirs(
				ordered_cells,
				cell_cursor,
				sample_cap,
				width,
				height,
				playable_mask,
				occupancy,
				row_min_occ,
				row_max_occ,
				col_min_occ,
				col_max_occ
			)
			var head_dir_pairs: Array[Dictionary] = collected["pairs"]
			var first_valid_idx: int = int(collected["first_valid_idx"])
			if head_dir_pairs.is_empty():
				break
			if first_valid_idx > cell_cursor:
				cell_cursor = first_valid_idx

			var fill_progress: float = float(filled_cells) / float(maxi(1, playable_total))
			var sample_count: int = mini(head_dir_pairs.size(), sample_cap)

			var best_score: float = -1000000.0
			var best_cells: Array[Vector2i] = []
			var best_dir: Vector2i = Vector2i.ZERO

			for idx: int in range(sample_count):
				var entry: Dictionary = head_dir_pairs[idx]
				var head: Vector2i = entry["head"]
				var dir: Vector2i = entry["dir"]
				var want_len: int = rng.randi_range(min_len, max_len)

				var built: Dictionary = _build_candidate_body(
					head,
					dir,
					want_len,
					width,
					height,
					playable_mask,
					occupancy,
					rng
				)
				var body_cells: Array[Vector2i] = built["cells"]
				if body_cells.size() < min_len:
					continue

				var turn_count: int = built["turns"]
				var score: float = _score_candidate(
					body_cells,
					turn_count,
					fill_progress,
					center,
					max_dist,
					width,
					height,
					playable_mask,
					occupancy,
					ray_hits,
					arrows.size(),
					rng
				)
				if score > best_score:
					best_score = score
					best_cells = body_cells
					best_dir = dir

			if best_cells.is_empty():
				cell_cursor += 1
				continue

			var arrow: ArrowData = ArrowData.new(next_id, best_dir, best_cells)
			arrows.append(arrow)
			next_id += 1
			filled_cells += best_cells.size()

			for cell: Vector2i in best_cells:
				occupancy[cell.y * width + cell.x] = arrow.id
				if cell.x < row_min_occ[cell.y]:
					row_min_occ[cell.y] = cell.x
				if cell.x > row_max_occ[cell.y]:
					row_max_occ[cell.y] = cell.x
				if cell.y < col_min_occ[cell.x]:
					col_min_occ[cell.x] = cell.y
				if cell.y > col_max_occ[cell.x]:
					col_max_occ[cell.x] = cell.y

			var ray_cursor: Vector2i = arrow.get_head() + best_dir
			while _in_bounds(ray_cursor, width, height):
				ray_hits[ray_cursor.y * width + ray_cursor.x] += 1
				ray_cursor += best_dir

	# Reverse order only changes presentation draw order, keep sorted ascending IDs cleanly
	return {
		"arrows": arrows,
		"filled_cells": filled_cells,
	}


func _collect_frontier_head_dirs(
	ordered_cells: Array[Vector2i],
	start_cursor: int,
	target_pairs: int,
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	occupancy: PackedInt32Array,
	row_min_occ: PackedInt32Array,
	row_max_occ: PackedInt32Array,
	col_min_occ: PackedInt32Array,
	col_max_occ: PackedInt32Array
) -> Dictionary:
	var pairs: Array[Dictionary] = []
	var first_valid_idx: int = ordered_cells.size()
	var total: int = ordered_cells.size()

	for idx: int in range(start_cursor, total):
		var head: Vector2i = ordered_cells[idx]
		if occupancy[head.y * width + head.x] != EMPTY_CELL:
			continue
		var found_for_cell: bool = false
		for dir: Vector2i in CARDINAL_DIRS:
			var neck: Vector2i = head - dir
			if not _is_cell_free(neck, width, height, playable_mask, occupancy):
				continue
			if _is_ray_clear_bounds(head, dir, row_min_occ, row_max_occ, col_min_occ, col_max_occ):
				pairs.append({
					"head": head,
					"dir": dir,
				})
				found_for_cell = true
		if found_for_cell and first_valid_idx == total:
			first_valid_idx = idx
		if pairs.size() >= target_pairs:
			break

	return {
		"pairs": pairs,
		"first_valid_idx": first_valid_idx,
	}


func _is_ray_clear_bounds(
	head: Vector2i,
	dir: Vector2i,
	row_min_occ: PackedInt32Array,
	row_max_occ: PackedInt32Array,
	col_min_occ: PackedInt32Array,
	col_max_occ: PackedInt32Array
) -> bool:
	if dir == Vector2i.RIGHT:
		return head.x > row_max_occ[head.y]
	if dir == Vector2i.LEFT:
		return head.x < row_min_occ[head.y]
	if dir == Vector2i.DOWN:
		return head.y > col_max_occ[head.x]
	if dir == Vector2i.UP:
		return head.y < col_min_occ[head.x]
	return false


func _build_candidate_body(
	head: Vector2i,
	dir: Vector2i,
	want_len: int,
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	occupancy: PackedInt32Array,
	rng: RandomNumberGenerator
) -> Dictionary:
	var neck: Vector2i = head - dir
	# Walk backward from neck to tail, then reverse to [tail, ..., neck, head]
	var reversed_cells: Array[Vector2i] = [head, neck]

	var cur: Vector2i = neck
	var prev_step: Vector2i = -dir
	var turn_count: int = 0

	while reversed_cells.size() < want_len:
		var candidates: Array[Vector2i] = []
		var weights: Array[float] = []

		for step: Vector2i in CARDINAL_DIRS:
			var next_cell: Vector2i = cur + step
			if next_cell in reversed_cells:
				continue
			if not _is_cell_free(next_cell, width, height, playable_mask, occupancy):
				continue
			# Never intersect own forward ray so the arrow stays strictly non-self-blocking
			if _is_on_forward_ray(next_cell, head, dir):
				continue

			candidates.append(next_cell)
			# Encourage gentle snakes / bends while keeping compact local shapes
			var weight: float = 1.6 if step != prev_step else 1.15
			weights.append(weight)

		if candidates.is_empty():
			break

		var chosen_idx: int = _weighted_pick(weights, rng)
		var chosen: Vector2i = candidates[chosen_idx]
		var step_dir: Vector2i = chosen - cur
		if step_dir != prev_step:
			turn_count += 1
		prev_step = step_dir
		cur = chosen
		reversed_cells.append(chosen)

	var cells: Array[Vector2i] = []
	for i: int in range(reversed_cells.size() - 1, -1, -1):
		cells.append(reversed_cells[i])

	return {
		"cells": cells,
		"turns": turn_count,
	}


func _score_candidate(
	cells: Array[Vector2i],
	turn_count: int,
	fill_progress: float,
	center: Vector2,
	max_dist: float,
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	occupancy: PackedInt32Array,
	ray_hits: PackedInt32Array,
	existing_count: int,
	rng: RandomNumberGenerator
) -> float:
	var lock_count: int = 0
	var ray_sum: int = 0
	var dist_sum: float = 0.0

	for cell: Vector2i in cells:
		var hits: int = ray_hits[cell.y * width + cell.x]
		if hits > 0:
			lock_count += 1
			ray_sum += hits
		var d: float = absf(float(cell.x) - center.x) + absf(float(cell.y) - center.y)
		dist_sum += d / max_dist

	var orphan_count: int = 0
	for cell: Vector2i in cells:
		for dir: Vector2i in CARDINAL_DIRS:
			var nb: Vector2i = cell + dir
			if nb in cells:
				continue
			if not _is_cell_free(nb, width, height, playable_mask, occupancy):
				continue
			var free_nbs: int = 0
			for nb_dir: Vector2i in CARDINAL_DIRS:
				var nb2: Vector2i = nb + nb_dir
				if nb2 in cells:
					continue
				if _is_cell_free(nb2, width, height, playable_mask, occupancy):
					free_nbs += 1
					break
			if free_nbs == 0:
				orphan_count += 1

	var mean_dist: float = dist_sum / float(maxi(1, cells.size()))
	var lock_weight: float = 4.5 if existing_count >= 2 else 1.0
	var interior_weight: float = 3.2 if fill_progress < 0.50 else 0.8

	var score: float = 0.0
	score += float(lock_count) * lock_weight + float(ray_sum) * 0.75
	score += (1.0 - mean_dist) * interior_weight
	score += float(cells.size()) * 0.75
	score += float(turn_count) * 0.45
	score -= float(orphan_count) * 3.8
	score += rng.randf_range(0.0, 1.35)
	return score


func _verify_solvable(level: LevelData) -> bool:
	if level.arrows.is_empty():
		return false
	var sim: BoardState = BoardState.new()
	sim.load_level(level)
	if sim.get_remaining_count() != level.arrows.size():
		return false

	# First verify exact reverse-construction peel via BoardState in O(arrows)
	for i: int in range(level.arrows.size() - 1, -1, -1):
		if not sim.try_remove_arrow(level.arrows[i].id):
			break
	while not sim.is_cleared():
		var hint_id: int = sim.get_hint_arrow_id()
		if hint_id == BoardState.EMPTY_CELL:
			return false
		if not sim.try_remove_arrow(hint_id):
			return false
	return true


func _shuffle_vec2i(items: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = items[i]
		items[i] = items[j]
		items[j] = tmp


func _is_on_forward_ray(cell: Vector2i, head: Vector2i, dir: Vector2i) -> bool:
	if dir == Vector2i.RIGHT:
		return cell.y == head.y and cell.x > head.x
	if dir == Vector2i.LEFT:
		return cell.y == head.y and cell.x < head.x
	if dir == Vector2i.DOWN:
		return cell.x == head.x and cell.y > head.y
	if dir == Vector2i.UP:
		return cell.x == head.x and cell.y < head.y
	return false


func _is_cell_free(
	cell: Vector2i,
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	occupancy: PackedInt32Array
) -> bool:
	if not _in_bounds(cell, width, height):
		return false
	var idx: int = cell.y * width + cell.x
	return playable_mask[idx] != 0 and occupancy[idx] == EMPTY_CELL


func _in_bounds(cell: Vector2i, width: int, height: int) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func _count_playable(mask: PackedByteArray) -> int:
	var count: int = 0
	for value: int in mask:
		if value != 0:
			count += 1
	return count


func _weighted_pick(weights: Array[float], rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for w: float in weights:
		total += w
	if total <= 0.0:
		return 0
	var roll: float = rng.randf() * total
	var acc: float = 0.0
	for i: int in range(weights.size()):
		acc += weights[i]
		if roll <= acc:
			return i
	return weights.size() - 1


func _shuffle_dicts(items: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Dictionary = items[i]
		items[i] = items[j]
		items[j] = tmp


func _get_infinite_dimensions(level_number: int) -> Vector2i:
	if level_number <= 3:
		return Vector2i(5, 5)
	if level_number <= 7:
		return Vector2i(6, 6)
	if level_number <= 12:
		return Vector2i(7, 7)
	if level_number <= 18:
		return Vector2i(8, 8)
	if level_number <= 21:
		return Vector2i(7, 9)
	if level_number <= 25:
		return Vector2i(9, 9)
	if level_number <= 31:
		return Vector2i(8, 10)
	if level_number % 3 == 0:
		return Vector2i(8, 10)
	return Vector2i(10, 10)


func _get_infinite_max_length(level_number: int) -> int:
	if level_number <= 3:
		return 3
	if level_number <= 12:
		return 4
	if level_number <= 25:
		return 5
	return 6


func _get_infinite_target_coverage(level_number: int) -> float:
	if level_number <= 3:
		return 0.72
	if level_number <= 12:
		return 0.76
	if level_number <= 25:
		return 0.80
	return 0.82
