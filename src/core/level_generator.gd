class_name LevelGenerator
extends RefCounted

const EMPTY_CELL: int = -1
const SHAPE_MIN_COVERAGE: float = 0.65
const INFINITE_MIN_COVERAGE: float = 0.62
const LARGE_GRID_MIN_COVERAGE: float = 0.65
const MAX_RETRY_SALTS: int = 24
const LARGE_GRID_MAX_RETRY_SALTS: int = 4

enum LengthTier {
	VERY_SHORT,
	SHORT,
	MEDIUM,
	LONG,
	VERY_LONG,
}

const VERY_SHORT_MIN_LENGTH: int = 2
const VERY_SHORT_MAX_LENGTH: int = 3
const SHORT_MIN_LENGTH: int = 4
const SHORT_MAX_LENGTH: int = 6
const MEDIUM_MIN_LENGTH: int = 7
const MEDIUM_MAX_LENGTH: int = 12
const LONG_MIN_LENGTH: int = 13
const LONG_MAX_LENGTH: int = 22
const LARGE_GRID_LONG_MAX_LENGTH: int = 30
const VERY_LONG_MIN_LENGTH: int = 23
const VERY_LONG_MAX_LENGTH: int = 36
const LARGE_GRID_VERY_LONG_MAX_LENGTH: int = 60
const LARGE_ARROW_CELL_BUDGET_RATIO: float = 0.42

const DIR_RIGHT: int = 0
const DIR_LEFT: int = 1
const DIR_DOWN: int = 2
const DIR_UP: int = 3

const DIR_VECS: Array[Vector2i] = [
	Vector2i.RIGHT,
	Vector2i.LEFT,
	Vector2i.DOWN,
	Vector2i.UP,
]
const DIR_DX: Array[int] = [1, -1, 0, 0]
const DIR_DY: Array[int] = [0, 0, 1, -1]
const OPP_DIR: Array[int] = [DIR_LEFT, DIR_RIGHT, DIR_UP, DIR_DOWN]


static func hash_string_deterministic(text: String) -> int:
	var hash_val: int = 2166136261
	var bytes: PackedByteArray = text.to_utf8_buffer()
	for byte_val: int in bytes:
		hash_val = ((hash_val ^ byte_val) * 16777619) & 0x7FFFFFFF
	return hash_val


static func classify_length_tier(length: int, is_large_grid: bool = false) -> int:
	if length >= VERY_SHORT_MIN_LENGTH and length <= VERY_SHORT_MAX_LENGTH:
		return LengthTier.VERY_SHORT
	if length >= SHORT_MIN_LENGTH and length <= SHORT_MAX_LENGTH:
		return LengthTier.SHORT
	if length >= MEDIUM_MIN_LENGTH and length <= MEDIUM_MAX_LENGTH:
		return LengthTier.MEDIUM
	if length >= LONG_MIN_LENGTH and length <= (LARGE_GRID_LONG_MAX_LENGTH if is_large_grid else LONG_MAX_LENGTH):
		return LengthTier.LONG
	if length >= VERY_LONG_MIN_LENGTH and length <= (LARGE_GRID_VERY_LONG_MAX_LENGTH if is_large_grid else VERY_LONG_MAX_LENGTH):
		return LengthTier.VERY_LONG
	return -1


static func _get_tier_min_length(tier: int) -> int:
	match tier:
		LengthTier.VERY_SHORT:
			return VERY_SHORT_MIN_LENGTH
		LengthTier.SHORT:
			return SHORT_MIN_LENGTH
		LengthTier.MEDIUM:
			return MEDIUM_MIN_LENGTH
		LengthTier.LONG:
			return LONG_MIN_LENGTH
		LengthTier.VERY_LONG:
			return VERY_LONG_MIN_LENGTH
	return VERY_SHORT_MIN_LENGTH


func _get_tier_max_length(tier: int, is_large_grid: bool) -> int:
	match tier:
		LengthTier.VERY_SHORT:
			return VERY_SHORT_MAX_LENGTH
		LengthTier.SHORT:
			return SHORT_MAX_LENGTH
		LengthTier.MEDIUM:
			return MEDIUM_MAX_LENGTH
		LengthTier.LONG:
			return LARGE_GRID_LONG_MAX_LENGTH if is_large_grid else LONG_MAX_LENGTH
		LengthTier.VERY_LONG:
			return LARGE_GRID_VERY_LONG_MAX_LENGTH if is_large_grid else VERY_LONG_MAX_LENGTH
	return VERY_SHORT_MAX_LENGTH


func _build_tier_schedule(
	playable_total: int,
	width: int,
	height: int,
	rng: RandomNumberGenerator
) -> Array[int]:
	var schedule: Array[int] = []
	var is_master_board: bool = width >= 9 and height >= 9

	if width >= 16 and height >= 16:
		var hero_cap: int = int(floor(float(playable_total) * 0.15))
		var hero_slots: int = 4 if hero_cap >= VERY_LONG_MIN_LENGTH else 0
		var hero_count: int = rng.randi_range(0, hero_slots)
		for i: int in range(hero_count):
			schedule.append(LengthTier.VERY_LONG)

		var scaled_long_cap: int = mini(12, maxi(1, playable_total / 96))
		var long_count: int = rng.randi_range(0, scaled_long_cap)
		for i: int in range(long_count):
			schedule.append(LengthTier.LONG)
	elif is_master_board:
		var hero_cap: int = int(floor(float(playable_total) * 0.28))
		if hero_cap >= VERY_LONG_MIN_LENGTH:
			var hero_count: int = rng.randi_range(0, 1)
			for i: int in range(hero_count):
				schedule.append(LengthTier.VERY_LONG)
		var long_count: int = rng.randi_range(0, 2)
		for i: int in range(long_count):
			schedule.append(LengthTier.LONG)
	elif width >= 7 and height >= 7:
		var long_count: int = rng.randi_range(0, 2)
		for i: int in range(long_count):
			schedule.append(LengthTier.LONG)

	var min_short: int = 2 if playable_total > 36 else 1
	var min_medium: int = min_short
	for i: int in range(min_short):
		schedule.append(LengthTier.SHORT)
	for i: int in range(min_medium):
		schedule.append(LengthTier.MEDIUM)

	var max_slots: int = maxi(schedule.size(), playable_total / 2 + 1)
	while schedule.size() < max_slots:
		var roll: float = rng.randf()
		if roll < 0.40:
			schedule.append(LengthTier.MEDIUM)
		elif roll < 0.85:
			schedule.append(LengthTier.SHORT)
		else:
			schedule.append(LengthTier.VERY_SHORT)
	return schedule


func _roll_target_length(
	tier: int,
	width: int,
	height: int,
	playable_total: int,
	remaining_large_budget: int,
	max_len: int,
	is_gap_fill: bool,
	rng: RandomNumberGenerator
) -> int:
	var is_large_grid: bool = width >= 32 or height >= 32
	var min_length: int = _get_tier_min_length(tier)
	var tier_max: int = _get_tier_max_length(tier, is_large_grid)
	var upper_length: int = mini(tier_max, max_len)

	if is_gap_fill:
		upper_length = mini(upper_length, 5)
	if tier == LengthTier.VERY_LONG:
		var hero_ratio: float = 0.15 if width >= 16 and height >= 16 else 0.28
		upper_length = mini(upper_length, int(floor(float(playable_total) * hero_ratio)))
	if tier == LengthTier.LONG or tier == LengthTier.VERY_LONG:
		upper_length = mini(upper_length, remaining_large_budget)

	if upper_length < min_length:
		return 0
	return rng.randi_range(min_length, upper_length)


func generate_infinite_level(level_number: int) -> LevelData:
	var spec: Dictionary = InfiniteProgression.get_level_spec(level_number)
	var safe_level: int = int(spec["level_number"])
	var width: int = int(spec["width"])
	var height: int = int(spec["height"])

	var min_len: int = int(spec["min_len"])
	var max_len: int = int(spec["max_len"])
	var target_coverage: float = float(spec["target_coverage"])
	var min_coverage: float = float(spec["min_coverage"])
	var base_seed: int = int(spec["seed"])

	var full_mask: PackedByteArray = PackedByteArray()
	full_mask.resize(width * height)
	full_mask.fill(1)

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
	var min_len: int = 3
	var max_len: int = VERY_LONG_MAX_LENGTH
	var target_coverage: float = 0.90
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

	var min_len: int = 3
	var max_len: int = VERY_LONG_MAX_LENGTH
	var target_coverage: float = 0.91
	var min_coverage: float = 0.78
	if area >= 1024:
		min_len = 8
		max_len = LARGE_GRID_VERY_LONG_MAX_LENGTH
		target_coverage = 0.89
		min_coverage = 0.74
	elif area > 144:
		min_len = 6
		max_len = VERY_LONG_MAX_LENGTH
		target_coverage = 0.90
		min_coverage = 0.76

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
		var filled_cells: int = int(result["filled_cells"])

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

		if not _has_valid_length_distribution(candidate_arrows, playable_total, width, height):
			continue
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


func _has_valid_length_distribution(
	arrows: Array[ArrowData],
	playable_total: int,
	width: int,
	height: int
) -> bool:
	var is_large_grid: bool = width >= 32 or height >= 32
	var min_required: int = 2 if playable_total > 36 else 1
	var short_count: int = 0
	var medium_count: int = 0
	var large_cells: int = 0
	for arrow: ArrowData in arrows:
		var tier: int = classify_length_tier(arrow.cells.size(), is_large_grid)
		if tier == LengthTier.SHORT:
			short_count += 1
		elif tier == LengthTier.MEDIUM:
			medium_count += 1
		elif tier == LengthTier.LONG or tier == LengthTier.VERY_LONG:
			large_cells += arrow.cells.size()
	return (
		short_count >= min_required
		and medium_count >= min_required
		and float(large_cells) <= float(playable_total) * 0.50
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
	var area: int = width * height
	var occupancy: PackedInt32Array = PackedInt32Array()
	occupancy.resize(area)
	occupancy.fill(EMPTY_CELL)

	var ray_hits: PackedInt32Array = PackedInt32Array()
	ray_hits.resize(area)
	ray_hits.fill(0)

	var row_chunks: PackedInt64Array = PackedInt64Array()
	row_chunks.resize(height * 2)
	row_chunks.fill(0)
	var col_chunks: PackedInt64Array = PackedInt64Array()
	col_chunks.resize(width * 2)
	col_chunks.fill(0)

	var full_row_lo: int = (1 << mini(32, width)) - 1
	var full_row_hi: int = ((1 << (width - 32)) - 1) if width > 32 else 0
	var full_col_lo: int = (1 << mini(32, height)) - 1
	var full_col_hi: int = ((1 << (height - 32)) - 1) if height > 32 else 0

	var cx: float = float(width - 1) * 0.5
	var cy: float = float(height - 1) * 0.5
	var max_dist: float = maxf(1.0, cx + cy)

	# Bucket-sort playable cell indices center-outward with zero Dictionary/lambda allocations.
	var max_ring: int = int(ceil(cx + cy)) + 3
	var ring_counts: PackedInt32Array = PackedInt32Array()
	ring_counts.resize(max_ring + 1)
	ring_counts.fill(0)

	var cell_rings: PackedInt32Array = PackedInt32Array()
	cell_rings.resize(area)
	cell_rings.fill(0)

	for y: int in range(height):
		var dy: float = absf(float(y) - cy)
		var row_base: int = y * width
		for x: int in range(width):
			var c_idx: int = row_base + x
			if playable_mask[c_idx] == 0:
				continue
			var dx: float = absf(float(x) - cx)
			var ring: int = clampi(int(maxf(dx, dy) * 0.65 + (dx + dy) * 0.35 + rng.randf_range(0.0, 2.2)), 0, max_ring)
			cell_rings[c_idx] = ring
			ring_counts[ring] += 1

	var ring_offsets: PackedInt32Array = PackedInt32Array()
	ring_offsets.resize(max_ring + 1)
	var running: int = 0
	for r: int in range(max_ring + 1):
		ring_offsets[r] = running
		running += ring_counts[r]

	var ordered_cells: PackedInt32Array = PackedInt32Array()
	ordered_cells.resize(playable_total)
	var ring_write: PackedInt32Array = ring_offsets.duplicate()
	for idx: int in range(area):
		if playable_mask[idx] != 0:
			var r: int = cell_rings[idx]
			ordered_cells[ring_write[r]] = idx
			ring_write[r] += 1

	# Shuffle within each ring locally for seed variety
	for r: int in range(max_ring + 1):
		var start_r: int = ring_offsets[r]
		var end_r: int = start_r + ring_counts[r] - 1
		for i: int in range(end_r, start_r, -1):
			var j: int = rng.randi_range(start_r, i)
			var tmp: int = ordered_cells[i]
			ordered_cells[i] = ordered_cells[j]
			ordered_cells[j] = tmp

	var is_large_grid: bool = playable_total > 256
	var sample_cap: int = 3 if playable_total >= 1024 else (5 if is_large_grid else 8)

	# Pre-allocated scratch buffers (zero inner-loop allocations)
	var cand_heads: PackedInt32Array = PackedInt32Array()
	cand_heads.resize(sample_cap + 4)
	var cand_dirs: PackedInt32Array = PackedInt32Array()
	cand_dirs.resize(sample_cap + 4)

	var body_scratch: PackedInt32Array = PackedInt32Array()
	body_scratch.resize(max_len)
	var best_body: PackedInt32Array = PackedInt32Array()
	best_body.resize(max_len)
	var body_stamp: PackedInt32Array = PackedInt32Array()
	body_stamp.resize(area)
	body_stamp.fill(0)
	var cur_stamp: int = 0

	var arrows: Array[ArrowData] = []
	var filled_cells: int = 0
	var next_id: int = 1
	var target_cells: int = mini(playable_total, int(ceil(float(playable_total) * target_coverage)))
	var cell_cursor: int = 0
	var max_passes: int = 3
	var tier_schedule: Array[int] = _build_tier_schedule(playable_total, width, height, rng)
	var tier_slot: int = 0
	var large_cell_budget: int = int(floor(float(playable_total) * LARGE_ARROW_CELL_BUDGET_RATIO))
	var large_cells_used: int = 0

	for pass_idx: int in range(max_passes):
		if pass_idx > 0:
			cell_cursor = 0
		while filled_cells < target_cells and cell_cursor < playable_total:
			var desired_tier: int
			if pass_idx == 0:
				if tier_slot >= tier_schedule.size():
					break
				desired_tier = tier_schedule[tier_slot]
			else:
				desired_tier = LengthTier.SHORT if rng.randf() < 0.65 else LengthTier.VERY_SHORT

			var remaining_large_budget: int = large_cell_budget - large_cells_used
			if pass_idx == 0 and desired_tier >= LengthTier.LONG:
				var tier_minimum: int = _get_tier_min_length(desired_tier)
				if remaining_large_budget < tier_minimum:
					tier_slot += 1
					continue

			var cand_count: int = 0
			var first_valid_idx: int = playable_total

			for idx: int in range(cell_cursor, playable_total):
				var head_idx: int = ordered_cells[idx]
				if occupancy[head_idx] != EMPTY_CELL:
					continue
				var hx: int = head_idx % width
				var hy: int = head_idx / width
				var found_for_cell: bool = false

				for dir_id: int in range(4):
					var nx: int = hx - DIR_DX[dir_id]
					var ny: int = hy - DIR_DY[dir_id]
					if nx < 0 or ny < 0 or nx >= width or ny >= height:
						continue
					var neck_idx: int = ny * width + nx
					if playable_mask[neck_idx] == 0 or occupancy[neck_idx] != EMPTY_CELL:
						continue
					if BoardState.is_ray_clear_chunks(
						hx, hy, DIR_DX[dir_id], DIR_DY[dir_id],
						width, height,
						row_chunks, col_chunks,
						full_row_lo, full_row_hi, full_col_lo, full_col_hi
					):
						cand_heads[cand_count] = head_idx
						cand_dirs[cand_count] = dir_id
						cand_count += 1
						found_for_cell = true
						if cand_count >= sample_cap:
							break

				if found_for_cell and first_valid_idx == playable_total:
					first_valid_idx = idx
				if cand_count >= sample_cap:
					break

			if cand_count == 0:
				break
			if first_valid_idx > cell_cursor:
				cell_cursor = first_valid_idx

			var fill_progress: float = float(filled_cells) / float(maxi(1, playable_total))
			var lock_weight: float = 4.5 if arrows.size() >= 2 else 1.0
			var interior_weight: float = 2.6 if fill_progress < 0.50 else 0.6

			var best_score: float = -1000000.0
			var best_len: int = 0
			var best_dir_id: int = 0

			for c_i: int in range(cand_count):
				var head_idx: int = cand_heads[c_i]
				var dir_id: int = cand_dirs[c_i]
				var hx: int = head_idx % width
				var hy: int = head_idx / width
				var dx: int = DIR_DX[dir_id]
				var dy: int = DIR_DY[dir_id]
				var neck_idx: int = (hy - dy) * width + (hx - dx)

				var target_len: int = _roll_target_length(
					desired_tier,
					width,
					height,
					playable_total,
					remaining_large_budget,
					max_len,
					pass_idx > 0,
					rng
				)
				if target_len == 0:
					continue

				# Step B & C: Head-first reverse growth with O(1) body_stamp + Warnsdorff + Hairpin rhythm
				cur_stamp += 1
				body_scratch[0] = head_idx
				body_scratch[1] = neck_idx
				body_stamp[head_idx] = cur_stamp
				body_stamp[neck_idx] = cur_stamp
				var body_len: int = 2
				var cur_idx: int = neck_idx
				var prev_step_dir: int = OPP_DIR[dir_id]
				var run_len: int = 1
				var turn_count: int = 0
				var lock_count: int = (1 if ray_hits[head_idx] > 0 else 0) + (1 if ray_hits[neck_idx] > 0 else 0)
				var ray_sum: int = ray_hits[head_idx] + ray_hits[neck_idx]
				var dist_sum: float = (
					(absf(float(hx) - cx) + absf(float(hy) - cy)) / max_dist
					+ (absf(float(hx - dx) - cx) + absf(float(hy - dy) - cy)) / max_dist
				)

				while body_len < target_len:
					var cur_x: int = cur_idx % width
					var cur_y: int = cur_idx / width
					var best_step_score: float = -1000000.0
					var chosen_next_idx: int = -1
					var chosen_dir: int = -1

					for step_dir: int in range(4):
						var sx: int = cur_x + DIR_DX[step_dir]
						var sy: int = cur_y + DIR_DY[step_dir]
						if sx < 0 or sy < 0 or sx >= width or sy >= height:
							continue
						var next_idx: int = sy * width + sx
						if playable_mask[next_idx] == 0 or occupancy[next_idx] != EMPTY_CELL:
							continue
						if body_stamp[next_idx] == cur_stamp:
							continue
						# O(1) Self-Ray Guard: never intersect own forward escape ray
						if (dx > 0 and sy == hy and sx > hx) or (dx < 0 and sy == hy and sx < hx) or (dy > 0 and sx == hx and sy > hy) or (dy < 0 and sx == hx and sy < hy):
							continue

						# Warnsdorff tightness: count free active unvisited non-self-ray neighbors of (sx, sy)
						var free_deg: int = 0
						for nd: int in range(4):
							var nbx: int = sx + DIR_DX[nd]
							var nby: int = sy + DIR_DY[nd]
							if nbx < 0 or nby < 0 or nbx >= width or nby >= height:
								continue
							var nb_idx: int = nby * width + nbx
							if playable_mask[nb_idx] == 0 or occupancy[nb_idx] != EMPTY_CELL:
								continue
							if body_stamp[nb_idx] == cur_stamp:
								continue
							if (dx > 0 and nby == hy and nbx > hx) or (dx < 0 and nby == hy and nbx < hx) or (dy > 0 and nbx == hx and nby > hy) or (dy < 0 and nbx == hx and nby < hy):
								continue
							free_deg += 1

						var step_score: float = 0.0
						if free_deg == 1:
							step_score += 18.0
						elif free_deg == 2:
							step_score += 11.0
						elif free_deg == 3:
							step_score += 4.0
						else:
							# deg == 0: dead-end; avoid early termination unless almost at target length
							step_score += 2.0 if body_len >= target_len - 2 else -5.0

						# Run-and-Hairpin rhythm (2..5 straight cells then 90-deg turn)
						if step_dir == prev_step_dir:
							if run_len < 2:
								step_score += 5.5
							elif run_len < 5:
								step_score += 2.5
							else:
								step_score -= 4.5
						else:
							if run_len >= 2:
								step_score += 6.0
							else:
								step_score -= 2.5

						# Dependency blocking bonus
						var rh_step: int = ray_hits[next_idx]
						if rh_step > 0:
							step_score += 4.5 + minf(float(rh_step), 4.0) * 1.5

						step_score += rng.randf_range(0.0, 1.2)
						if step_score > best_step_score:
							best_step_score = step_score
							chosen_next_idx = next_idx
							chosen_dir = step_dir

					if chosen_next_idx == -1:
						break

					if chosen_dir == prev_step_dir:
						run_len += 1
					else:
						turn_count += 1
						run_len = 1
					prev_step_dir = chosen_dir
					cur_idx = chosen_next_idx
					body_scratch[body_len] = cur_idx
					body_stamp[cur_idx] = cur_stamp
					body_len += 1

					var c_rh: int = ray_hits[cur_idx]
					if c_rh > 0:
						lock_count += 1
						ray_sum += c_rh
					var bx: int = cur_idx % width
					var by: int = cur_idx / width
					dist_sum += (absf(float(bx) - cx) + absf(float(by) - cy)) / max_dist

				if body_len < _get_tier_min_length(desired_tier):
					continue

				var mean_dist: float = dist_sum / float(body_len)
				var score: float = (
					float(lock_count) * lock_weight
					+ float(ray_sum) * 0.75
					+ (1.0 - mean_dist) * interior_weight
					+ float(body_len) * 1.25
					+ float(turn_count) * 0.65
					+ rng.randf_range(0.0, 1.35)
				)
				if score > best_score:
					best_score = score
					best_len = body_len
					best_dir_id = dir_id
					for bi: int in range(body_len):
						best_body[bi] = body_scratch[bi]

			if best_len == 0:
				cell_cursor += 1
				if cell_cursor >= playable_total:
					if pass_idx == 0 and tier_slot < tier_schedule.size():
						tier_slot += 1
						cell_cursor = 0
					else:
						break
				continue

			var arrow_cells: Array[Vector2i] = []
			arrow_cells.resize(best_len)
			for bi: int in range(best_len):
				var c_idx: int = best_body[best_len - 1 - bi]
				var ax: int = c_idx % width
				var ay: int = c_idx / width
				arrow_cells[bi] = Vector2i(ax, ay)
				occupancy[c_idx] = next_id
				row_chunks[ay * 2 + (ax >> 5)] |= (1 << (ax & 31))
				col_chunks[ax * 2 + (ay >> 5)] |= (1 << (ay & 31))

			var arrow: ArrowData = ArrowData.new(next_id, DIR_VECS[best_dir_id], arrow_cells)
			arrows.append(arrow)
			next_id += 1
			filled_cells += best_len
			var placed_tier: int = classify_length_tier(best_len, width >= 32 or height >= 32)
			if placed_tier == LengthTier.LONG or placed_tier == LengthTier.VERY_LONG:
				large_cells_used += best_len
			if pass_idx == 0:
				tier_slot += 1

			var head_cell_idx: int = best_body[0]
			var rx: int = (head_cell_idx % width) + DIR_DX[best_dir_id]
			var ry: int = (head_cell_idx / width) + DIR_DY[best_dir_id]
			var r_dx: int = DIR_DX[best_dir_id]
			var r_dy: int = DIR_DY[best_dir_id]
			while rx >= 0 and ry >= 0 and rx < width and ry < height:
				ray_hits[ry * width + rx] += 1
				rx += r_dx
				ry += r_dy

	return {
		"arrows": arrows,
		"filled_cells": filled_cells,
	}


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


func _count_playable(mask: PackedByteArray) -> int:
	var count: int = 0
	for value: int in mask:
		if value != 0:
			count += 1
	return count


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
