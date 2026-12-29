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


static func compute_border_mask(
	active_mask: PackedByteArray,
	width: int,
	height: int
) -> PackedByteArray:
	if width <= 0 or height <= 0 or active_mask.size() != width * height:
		push_error("LevelGenerator.compute_border_mask: mask dimensions do not match.")
		return PackedByteArray()

	var border_mask: PackedByteArray = PackedByteArray()
	border_mask.resize(width * height)
	border_mask.fill(0)
	for y: int in range(height):
		for x: int in range(width):
			var cell_idx: int = y * width + x
			if active_mask[cell_idx] != 1:
				continue
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					var neighbor_x: int = x + dx
					var neighbor_y: int = y + dy
					if (
						neighbor_x < 0
						or neighbor_y < 0
						or neighbor_x >= width
						or neighbor_y >= height
						or active_mask[neighbor_y * width + neighbor_x] != 1
					):
						border_mask[cell_idx] = 1
						break
				if border_mask[cell_idx] != 0:
					break
	return border_mask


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


func _roll_border_target_length(
	width: int,
	height: int,
	remaining_large_budget: int,
	rng: RandomNumberGenerator
) -> int:
	var border_max_len: int = 14 if maxi(width, height) <= 10 else 28
	var tier_roll: float = rng.randf()
	var tier: int
	if tier_roll < 0.18:
		tier = LengthTier.VERY_SHORT
	elif tier_roll < 0.43:
		tier = LengthTier.SHORT
	elif tier_roll < 0.72:
		tier = LengthTier.MEDIUM
	elif tier_roll < 0.92:
		tier = LengthTier.LONG
	else:
		tier = LengthTier.VERY_LONG

	if tier == LengthTier.VERY_LONG and border_max_len < VERY_LONG_MIN_LENGTH:
		tier = LengthTier.MEDIUM
	var min_length: int = _get_tier_min_length(tier)
	var tier_max: int = _get_tier_max_length(tier, width >= 32 or height >= 32)
	var upper_length: int = mini(tier_max, border_max_len)
	if tier == LengthTier.LONG or tier == LengthTier.VERY_LONG:
		upper_length = mini(upper_length, remaining_large_budget)
	if upper_length < min_length:
		tier = LengthTier.MEDIUM
		min_length = MEDIUM_MIN_LENGTH
		upper_length = mini(MEDIUM_MAX_LENGTH, border_max_len)
	if upper_length < min_length:
		tier = LengthTier.SHORT
		min_length = SHORT_MIN_LENGTH
		upper_length = mini(SHORT_MAX_LENGTH, border_max_len)
	return rng.randi_range(min_length, maxi(min_length, upper_length))


func generate_infinite_level(level_number: int) -> LevelData:
	var spec: Dictionary = InfiniteProgression.get_level_spec(level_number)
	var safe_level: int = int(spec["level_number"])
	if safe_level == 1:
		return TutorialScript.build_level_one_level()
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


func generate_random_shape_level(
	shape_id: String,
	width: int,
	height: int,
	shape_mask: PackedByteArray,
	puzzle_index: int,
	shape_difficulty: int = GameConfig.ShapeDifficulty.HARD
) -> LevelData:
	var safe_index: int = maxi(1, puzzle_index)
	if (
		shape_id.is_empty()
		or width < 20
		or height < 20
		or width > 62
		or height > 62
		or shape_mask.size() != width * height
	):
		push_error("LevelGenerator.generate_random_shape_level: invalid silhouette.")
		return generate_infinite_level(safe_index)

	var spec: Dictionary = GameConfig.get_shape_difficulty_spec(shape_difficulty)
	var allow_vl: bool = bool(spec.get("allow_very_long", true))
	var min_len: int = 2 if not allow_vl else 3
	var max_len: int = VERY_LONG_MAX_LENGTH if allow_vl else LONG_MAX_LENGTH
	var target_coverage: float = 0.96
	var min_coverage: float = 0.90
	var shape_hash: int = hash_string_deterministic(shape_id)
	var base_seed: int = (
		shape_hash * 1000003
		+ safe_index * 2654435761
		+ (shape_difficulty + 1) * 73856093
	) & 0x7FFFFFFF
	return _generate_with_retries(
		safe_index,
		width,
		height,
		shape_mask,
		"random_shapes",
		shape_id,
		base_seed,
		min_len,
		max_len,
		target_coverage,
		min_coverage,
		shape_mask
	)


func generate_story_level(story_level: int) -> LevelData:
	var spec: Dictionary = StoryProgression.get_level_spec(story_level)
	var safe_level: int = int(spec["story_level"])
	var width: int = int(spec["width"])
	var height: int = int(spec["height"])
	var chamber: Rect2i = spec["chamber_rect"]
	var chamber_mask: PackedByteArray = StoryProgression.build_chamber_mask(width, height, chamber)
	var base_seed: int = int(spec["seed"])
	return _generate_with_retries(
		safe_level,
		width,
		height,
		chamber_mask,
		"story",
		"story_%d" % safe_level,
		base_seed,
		3,
		VERY_LONG_MAX_LENGTH,
		0.96,
		0.93,
		chamber_mask,
		chamber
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
	output_mask: PackedByteArray,
	blocked_rect: Rect2i = Rect2i()
) -> LevelData:
	var active_mask: PackedByteArray = playable_mask
	if active_mask.is_empty():
		active_mask.resize(width * height)
		active_mask.fill(1)
	elif active_mask.size() != width * height:
		push_error("LevelGenerator: active mask size does not match the board dimensions.")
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
	var playable_total: int = _count_playable(active_mask)
	var border_mask: PackedByteArray = PackedByteArray()
	if not output_mask.is_empty():
		border_mask = compute_border_mask(active_mask, width, height)
	var best_level: LevelData = null
	var best_filled: int = -1
	var max_retries: int = LARGE_GRID_MAX_RETRY_SALTS if playable_total >= 1024 else MAX_RETRY_SALTS

	for salt: int in range(max_retries):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = (base_seed + salt * 0x9E3779B9) & 0x7FFFFFFF

		var result: Dictionary = _attempt_generate(
			width,
			height,
			active_mask,
			playable_total,
			min_len,
			max_len,
			target_coverage,
			border_mask,
			rng,
			blocked_rect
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

		var ratio: float = float(filled_cells) / float(maxi(1, playable_total))
		if mode == "random_shapes" and ratio < 0.93:
			continue
		if playable_total != width * height and not _all_active_components_have_arrows(candidate_level):
			continue
		if not _has_valid_length_distribution(candidate_arrows, playable_total, width, height):
			continue
		if not _verify_solvable(candidate_level):
			continue

		if filled_cells > best_filled:
			best_filled = filled_cells
			best_level = candidate_level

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


func _label_active_components(
	mask: PackedByteArray,
	width: int,
	height: int
) -> Dictionary:
	var area: int = width * height
	var component_ids: PackedInt32Array = PackedInt32Array()
	component_ids.resize(area)
	component_ids.fill(-1)
	var component_sizes: Array[int] = []
	var queue: PackedInt32Array = PackedInt32Array()
	queue.resize(area)

	for start_idx: int in range(area):
		if mask[start_idx] == 0 or component_ids[start_idx] != -1:
			continue
		var component_id: int = component_sizes.size()
		var read_idx: int = 0
		var write_idx: int = 1
		var component_size: int = 0
		queue[0] = start_idx
		component_ids[start_idx] = component_id
		while read_idx < write_idx:
			var cell_idx: int = queue[read_idx]
			read_idx += 1
			component_size += 1
			var cell_x: int = cell_idx % width
			var cell_y: int = cell_idx / width
			for dir_idx: int in range(4):
				var next_x: int = cell_x + DIR_DX[dir_idx]
				var next_y: int = cell_y + DIR_DY[dir_idx]
				if next_x < 0 or next_y < 0 or next_x >= width or next_y >= height:
					continue
				var next_idx: int = next_y * width + next_x
				if mask[next_idx] == 0 or component_ids[next_idx] != -1:
					continue
				component_ids[next_idx] = component_id
				queue[write_idx] = next_idx
				write_idx += 1
		component_sizes.append(component_size)
	return {
		"ids": component_ids,
		"sizes": component_sizes,
	}


func _all_active_components_have_arrows(level: LevelData) -> bool:
	var mask: PackedByteArray = level.shape_mask
	if mask.is_empty():
		mask.resize(level.width * level.height)
		mask.fill(1)
	var connectivity: Dictionary = _label_active_components(mask, level.width, level.height)
	var component_ids: PackedInt32Array = connectivity["ids"]
	var component_sizes: Array[int] = connectivity["sizes"]
	var covered: PackedByteArray = PackedByteArray()
	covered.resize(component_sizes.size())
	covered.fill(0)
	for arrow: ArrowData in level.arrows:
		if arrow.cells.is_empty():
			continue
		var head: Vector2i = arrow.cells[0]
		if level.is_in_bounds(head):
			var component_id: int = component_ids[head.y * level.width + head.x]
			if component_id >= 0:
				covered[component_id] = 1
	for value: int in covered:
		if value == 0:
			return false
	return true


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


func _has_unoccupied_in_axis_range(
	low_words: PackedInt64Array,
	high_words: PackedInt64Array,
	axis_index: int,
	start: int,
	end_exclusive: int
) -> bool:
	var low_start: int = maxi(0, start)
	var low_end: int = mini(32, end_exclusive)
	if low_start < low_end:
		var low_mask: int = ((1 << low_end) - 1) ^ ((1 << low_start) - 1)
		if (low_words[axis_index] & low_mask) != 0:
			return true

	var high_start: int = maxi(32, start) - 32
	var high_end: int = end_exclusive - 32
	if high_start < high_end:
		var high_mask: int = ((1 << high_end) - 1) ^ ((1 << high_start) - 1)
		if (high_words[axis_index] & high_mask) != 0:
			return true
	return false


func _is_peel_ray_clear(
	head_x: int,
	head_y: int,
	dir_id: int,
	width: int,
	height: int,
	unocc_row_lo: PackedInt64Array,
	unocc_row_hi: PackedInt64Array,
	unocc_col_lo: PackedInt64Array,
	unocc_col_hi: PackedInt64Array
) -> bool:
	match dir_id:
		DIR_RIGHT:
			return not _has_unoccupied_in_axis_range(
				unocc_row_lo,
				unocc_row_hi,
				head_y,
				head_x + 1,
				width
			)
		DIR_LEFT:
			return not _has_unoccupied_in_axis_range(
				unocc_row_lo,
				unocc_row_hi,
				head_y,
				0,
				head_x
			)
		DIR_DOWN:
			return not _has_unoccupied_in_axis_range(
				unocc_col_lo,
				unocc_col_hi,
				head_x,
				head_y + 1,
				height
			)
		DIR_UP:
			return not _has_unoccupied_in_axis_range(
				unocc_col_lo,
				unocc_col_hi,
				head_x,
				0,
				head_y
			)
	return false


func _is_unoccupied_boundary_cell(
	cell_idx: int,
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	occupancy: PackedInt32Array
) -> bool:
	var x: int = cell_idx % width
	var y: int = cell_idx / width
	for dir_id: int in range(4):
		var nx: int = x + DIR_DX[dir_id]
		var ny: int = y + DIR_DY[dir_id]
		if nx < 0 or ny < 0 or nx >= width or ny >= height:
			return true
		var next_idx: int = ny * width + nx
		if playable_mask[next_idx] == 0 or occupancy[next_idx] != EMPTY_CELL:
			return true
	return false


func _clear_unoccupied_cell(
	x: int,
	y: int,
	unocc_row_lo: PackedInt64Array,
	unocc_row_hi: PackedInt64Array,
	unocc_col_lo: PackedInt64Array,
	unocc_col_hi: PackedInt64Array
) -> void:
	if x < 32:
		unocc_row_lo[y] &= ~(1 << x)
	else:
		unocc_row_hi[y] &= ~(1 << (x - 32))
	if y < 32:
		unocc_col_lo[x] &= ~(1 << y)
	else:
		unocc_col_hi[x] &= ~(1 << (y - 32))


func _collect_peel_candidates(
	width: int,
	height: int,
	boundary_cells: PackedInt32Array,
	border_mask: PackedByteArray,
	border_only: bool,
	playable_mask: PackedByteArray,
	occupancy: PackedInt32Array,
	sharp_tip_mask: PackedByteArray,
	sharp_neck_counts: PackedInt32Array,
	component_ids: PackedInt32Array,
	component_filter: int,
	sample_cap: int,
	unocc_row_lo: PackedInt64Array,
	unocc_row_hi: PackedInt64Array,
	unocc_col_lo: PackedInt64Array,
	unocc_col_hi: PackedInt64Array,
	candidate_heads: PackedInt32Array,
	candidate_dirs: PackedInt32Array,
	candidate_is_sharp: PackedByteArray,
	blocked_rect: Rect2i = Rect2i()
) -> int:
	var candidate_count: int = 0
	for head_idx: int in boundary_cells:
		if occupancy[head_idx] != EMPTY_CELL:
			continue
		if border_only and border_mask[head_idx] == 0:
			continue
		if component_filter >= 0 and component_ids[head_idx] != component_filter:
			continue
		if sharp_tip_mask[head_idx] == 0:
			continue

		var head_x: int = head_idx % width
		var head_y: int = head_idx / width
		var neck_idx: int = -1
		for neighbor_dir: int in range(4):
			var neck_x: int = head_x + DIR_DX[neighbor_dir]
			var neck_y: int = head_y + DIR_DY[neighbor_dir]
			if neck_x < 0 or neck_y < 0 or neck_x >= width or neck_y >= height:
				continue
			var next_idx: int = neck_y * width + neck_x
			if playable_mask[next_idx] != 0 and occupancy[next_idx] == EMPTY_CELL:
				if border_only and border_mask[next_idx] == 0:
					continue
				neck_idx = next_idx
		if neck_idx < 0:
			continue

		var direction_x: int = head_x - neck_idx % width
		var direction_y: int = head_y - neck_idx / width
		var dir_id: int = -1
		for candidate_dir: int in range(4):
			if DIR_DX[candidate_dir] == direction_x and DIR_DY[candidate_dir] == direction_y:
				dir_id = candidate_dir
				break
		if dir_id < 0 or (
			blocked_rect.has_area()
			and StoryProgression.ray_intersects_rect(Vector2i(head_x, head_y), DIR_VECS[dir_id], blocked_rect)
		) or not _is_peel_ray_clear(
			head_x,
			head_y,
			dir_id,
			width,
			height,
			unocc_row_lo,
			unocc_row_hi,
			unocc_col_lo,
			unocc_col_hi
		):
			continue
		candidate_heads[candidate_count] = head_idx
		candidate_dirs[candidate_count] = dir_id
		candidate_is_sharp[candidate_count] = 1
		candidate_count += 1

	if candidate_count > 0:
		return candidate_count

	for head_idx: int in boundary_cells:
		if occupancy[head_idx] != EMPTY_CELL:
			continue
		if border_only and border_mask[head_idx] == 0:
			continue
		if component_filter >= 0 and component_ids[head_idx] != component_filter:
			continue
		if sharp_tip_mask[head_idx] != 0 or sharp_neck_counts[head_idx] > 0:
			continue

		var head_x: int = head_idx % width
		var head_y: int = head_idx / width
		for dir_id: int in range(4):
			var neck_x: int = head_x - DIR_DX[dir_id]
			var neck_y: int = head_y - DIR_DY[dir_id]
			if neck_x < 0 or neck_y < 0 or neck_x >= width or neck_y >= height:
				continue
			var neck_idx: int = neck_y * width + neck_x
			if playable_mask[neck_idx] == 0 or occupancy[neck_idx] != EMPTY_CELL:
				continue
			if border_only and border_mask[neck_idx] == 0:
				continue
			if sharp_tip_mask[neck_idx] != 0 or sharp_neck_counts[neck_idx] > 0:
				continue
			if (
				blocked_rect.has_area()
				and StoryProgression.ray_intersects_rect(Vector2i(head_x, head_y), DIR_VECS[dir_id], blocked_rect)
			) or not _is_peel_ray_clear(
				head_x,
				head_y,
				dir_id,
				width,
				height,
				unocc_row_lo,
				unocc_row_hi,
				unocc_col_lo,
				unocc_col_hi
			):
				continue
			candidate_heads[candidate_count] = head_idx
			candidate_dirs[candidate_count] = dir_id
			candidate_is_sharp[candidate_count] = 0
			candidate_count += 1
			if candidate_count >= sample_cap:
				return candidate_count
	return candidate_count


func _shuffle_peel_boundary(
	boundary_cells: PackedInt32Array,
	boundary_slots: PackedInt32Array,
	rng: RandomNumberGenerator
) -> void:
	for i: int in range(boundary_cells.size() - 1, 0, -1):
		var swap_idx: int = rng.randi_range(0, i)
		if swap_idx == i:
			continue
		var cell_i: int = boundary_cells[i]
		var cell_swap: int = boundary_cells[swap_idx]
		boundary_cells[i] = cell_swap
		boundary_cells[swap_idx] = cell_i
		boundary_slots[cell_i] = swap_idx
		boundary_slots[cell_swap] = i


func _has_adjacent_same_heading_stub(
	head_idx: int,
	dir_id: int,
	width: int,
	height: int,
	occupancy: PackedInt32Array,
	arrows: Array[ArrowData]
) -> bool:
	var head_x: int = head_idx % width
	var head_y: int = head_idx / width
	var side_a: int
	var side_b: int
	if dir_id == DIR_RIGHT or dir_id == DIR_LEFT:
		side_a = DIR_UP
		side_b = DIR_DOWN
	else:
		side_a = DIR_LEFT
		side_b = DIR_RIGHT
	for side_slot: int in range(2):
		var side_dir: int = side_a if side_slot == 0 else side_b
		var side_x: int = head_x + DIR_DX[side_dir]
		var side_y: int = head_y + DIR_DY[side_dir]
		if side_x < 0 or side_y < 0 or side_x >= width or side_y >= height:
			continue
		var neighbor_id: int = occupancy[side_y * width + side_x]
		if neighbor_id <= 0 or neighbor_id > arrows.size():
			continue
		var neighbor_arrow: ArrowData = arrows[neighbor_id - 1]
		if neighbor_arrow.cells.size() <= VERY_SHORT_MAX_LENGTH and neighbor_arrow.direction == DIR_VECS[dir_id]:
			return true
	return false


func _attempt_generate(
	width: int,
	height: int,
	playable_mask: PackedByteArray,
	playable_total: int,
	min_len: int,
	max_len: int,
	target_coverage: float,
	border_mask: PackedByteArray,
	rng: RandomNumberGenerator,
	blocked_rect: Rect2i = Rect2i()
) -> Dictionary:
	var area: int = width * height
	var has_border_phase: bool = border_mask.size() == area and area > 0
	var occupancy: PackedInt32Array = PackedInt32Array()
	occupancy.resize(area)
	occupancy.fill(EMPTY_CELL)

	var ray_hits: PackedInt32Array = PackedInt32Array()
	ray_hits.resize(area)
	ray_hits.fill(0)

	var unocc_row_lo: PackedInt64Array = PackedInt64Array()
	unocc_row_lo.resize(height)
	unocc_row_lo.fill(0)
	var unocc_row_hi: PackedInt64Array = PackedInt64Array()
	unocc_row_hi.resize(height)
	unocc_row_hi.fill(0)
	var unocc_col_lo: PackedInt64Array = PackedInt64Array()
	unocc_col_lo.resize(width)
	unocc_col_lo.fill(0)
	var unocc_col_hi: PackedInt64Array = PackedInt64Array()
	unocc_col_hi.resize(width)
	unocc_col_hi.fill(0)
	for y: int in range(height):
		for x: int in range(width):
			var active_idx: int = y * width + x
			if playable_mask[active_idx] == 0:
				continue
			if x < 32:
				unocc_row_lo[y] |= 1 << x
			else:
				unocc_row_hi[y] |= 1 << (x - 32)
			if y < 32:
				unocc_col_lo[x] |= 1 << y
			else:
				unocc_col_hi[x] |= 1 << (y - 32)
	var component_ids: PackedInt32Array = PackedInt32Array()
	var component_sizes: Array[int] = []
	if playable_total == area:
		component_ids.resize(area)
		component_ids.fill(0)
		component_sizes.append(area)
	else:
		var connectivity: Dictionary = _label_active_components(playable_mask, width, height)
		component_ids = connectivity["ids"]
		component_sizes = connectivity["sizes"]
	var covered_components: PackedByteArray = PackedByteArray()
	covered_components.resize(component_sizes.size())
	covered_components.fill(0)
	var sharp_tip_mask: PackedByteArray = PackedByteArray()
	sharp_tip_mask.resize(area)
	sharp_tip_mask.fill(0)
	var sharp_neck_counts: PackedInt32Array = PackedInt32Array()
	sharp_neck_counts.resize(area)
	sharp_neck_counts.fill(0)
	for tip_idx: int in range(area):
		if playable_mask[tip_idx] == 0:
			continue
		var tip_x: int = tip_idx % width
		var tip_y: int = tip_idx / width
		var active_neighbors: int = 0
		var only_neck_idx: int = -1
		for neighbor_dir: int in range(4):
			var neighbor_x: int = tip_x + DIR_DX[neighbor_dir]
			var neighbor_y: int = tip_y + DIR_DY[neighbor_dir]
			if neighbor_x < 0 or neighbor_y < 0 or neighbor_x >= width or neighbor_y >= height:
				continue
			var neighbor_idx: int = neighbor_y * width + neighbor_x
			if playable_mask[neighbor_idx] == 0:
				continue
			active_neighbors += 1
			only_neck_idx = neighbor_idx
		if active_neighbors == 1 and only_neck_idx >= 0:
			sharp_tip_mask[tip_idx] = 1
			sharp_neck_counts[only_neck_idx] += 1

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

	var remaining_cells: PackedInt32Array = ordered_cells.duplicate()
	var remaining_slots: PackedInt32Array = PackedInt32Array()
	remaining_slots.resize(area)
	remaining_slots.fill(-1)
	for slot: int in range(remaining_cells.size()):
		remaining_slots[remaining_cells[slot]] = slot

	var boundary_cells: PackedInt32Array = PackedInt32Array()
	var boundary_slots: PackedInt32Array = PackedInt32Array()
	boundary_slots.resize(area)
	boundary_slots.fill(-1)
	for cell_idx: int in ordered_cells:
		if not _is_unoccupied_boundary_cell(
			cell_idx,
			width,
			height,
			playable_mask,
			occupancy
		):
			continue
		boundary_slots[cell_idx] = boundary_cells.size()
		boundary_cells.append(cell_idx)

	var border_cells: PackedInt32Array = PackedInt32Array()
	var border_slots: PackedInt32Array = PackedInt32Array()
	border_slots.resize(area)
	border_slots.fill(-1)
	if has_border_phase:
		for cell_idx: int in ordered_cells:
			if border_mask[cell_idx] == 0:
				continue
			border_slots[cell_idx] = border_cells.size()
			border_cells.append(cell_idx)

	var is_large_grid: bool = playable_total > 256
	var sample_cap: int = 3 if playable_total >= 1024 else (5 if is_large_grid else 8)

	# Pre-allocated scratch buffers (zero inner-loop allocations)
	var cand_heads: PackedInt32Array = PackedInt32Array()
	cand_heads.resize(playable_total)
	var cand_dirs: PackedInt32Array = PackedInt32Array()
	cand_dirs.resize(playable_total)
	var cand_is_sharp: PackedByteArray = PackedByteArray()
	cand_is_sharp.resize(playable_total)

	var scratch_cap: int = maxi(max_len, 32)
	var body_scratch: PackedInt32Array = PackedInt32Array()
	body_scratch.resize(scratch_cap)
	var best_body: PackedInt32Array = PackedInt32Array()
	best_body.resize(scratch_cap)
	var body_stamp: PackedInt32Array = PackedInt32Array()
	body_stamp.resize(area)
	body_stamp.fill(0)
	var cur_stamp: int = 0

	var arrows: Array[ArrowData] = []
	var filled_cells: int = 0
	var next_id: int = 1
	var target_cells: int = mini(playable_total, int(ceil(float(playable_total) * target_coverage)))
	var max_passes: int = 4 if has_border_phase else 3
	var tier_schedule: Array[int] = _build_tier_schedule(playable_total, width, height, rng)
	var tier_slot: int = 0
	var large_cell_budget: int = int(floor(float(playable_total) * LARGE_ARROW_CELL_BUDGET_RATIO))
	var large_cells_used: int = 0
	var border_phase_arrows: int = 0

	for pass_idx: int in range(max_passes):
		while (
			(has_border_phase and pass_idx == 0)
			or filled_cells < target_cells
			or _first_uncovered_component(covered_components) != -1
		):
			var border_pass: bool = has_border_phase and pass_idx == 0
			var tiered_pass: bool = (
				(has_border_phase and pass_idx == 1)
				or (not has_border_phase and pass_idx == 0)
			)
			var uncovered_component: int = _first_uncovered_component(covered_components)
			var desired_tier: int
			if tiered_pass:
				if tier_slot >= tier_schedule.size():
					break
				desired_tier = tier_schedule[tier_slot]
			else:
				desired_tier = LengthTier.SHORT if rng.randf() < 0.65 else LengthTier.VERY_SHORT
			if not border_pass and uncovered_component != -1:
				var uncovered_size: int = component_sizes[uncovered_component]
				if uncovered_size < _get_tier_min_length(desired_tier):
					desired_tier = LengthTier.SHORT

			var remaining_large_budget: int = large_cell_budget - large_cells_used
			if tiered_pass and desired_tier >= LengthTier.LONG:
				var tier_minimum: int = _get_tier_min_length(desired_tier)
				if remaining_large_budget < tier_minimum:
					tier_slot += 1
					continue

			if border_pass:
				_shuffle_peel_boundary(border_cells, border_slots, rng)
			else:
				_shuffle_peel_boundary(boundary_cells, boundary_slots, rng)
			var cand_count: int = 0
			for component_pass: int in range(2):
				var component_filter: int = uncovered_component if component_pass == 0 else -1
				if component_pass == 1 and uncovered_component == -1:
					break
				cand_count = _collect_peel_candidates(
					width,
					height,
					border_cells if border_pass else boundary_cells,
					border_mask,
					border_pass,
					playable_mask,
					occupancy,
					sharp_tip_mask,
					sharp_neck_counts,
					component_ids,
					component_filter,
					sample_cap,
					unocc_row_lo,
					unocc_row_hi,
					unocc_col_lo,
					unocc_col_hi,
					cand_heads,
					cand_dirs,
					cand_is_sharp,
					blocked_rect
				)
				if cand_count > 0:
					break

			if cand_count == 0:
				break

			var fill_progress: float = float(filled_cells) / float(maxi(1, playable_total))
			var lock_weight: float = 4.5 if arrows.size() >= 2 else 1.0
			var interior_weight: float = 2.6 if fill_progress < 0.50 else 0.6

			var best_score: float = -1000000.0
			var best_len: int = 0
			var best_dir_id: int = 0
			var best_head_idx: int = -1
			var best_neck_idx: int = -1
			var best_is_sharp: bool = false

			for c_i: int in range(cand_count):
				var head_idx: int = cand_heads[c_i]
				var dir_id: int = cand_dirs[c_i]
				var is_sharp_candidate: bool = cand_is_sharp[c_i] != 0
				var hx: int = head_idx % width
				var hy: int = head_idx / width
				var dx: int = DIR_DX[dir_id]
				var dy: int = DIR_DY[dir_id]
				var neck_idx: int = (hy - dy) * width + (hx - dx)

				var candidate_tier: int = desired_tier
				var target_len: int
				if border_pass:
					target_len = mini(max_len, _roll_border_target_length(
						width,
						height,
						remaining_large_budget,
						rng
					))
				else:
					target_len = _roll_target_length(
						candidate_tier,
						width,
						height,
						playable_total,
						remaining_large_budget,
						max_len,
						not tiered_pass,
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
						if border_pass and border_mask[next_idx] == 0:
							continue
						if body_stamp[next_idx] == cur_stamp:
							continue
						if sharp_tip_mask[next_idx] != 0 or sharp_neck_counts[next_idx] > 0:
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
							if border_pass and border_mask[nb_idx] == 0:
								continue
							if body_stamp[nb_idx] == cur_stamp:
								continue
							if (dx > 0 and nby == hy and nbx > hx) or (dx < 0 and nby == hy and nbx < hx) or (dy > 0 and nbx == hx and nby > hy) or (dy < 0 and nbx == hx and nby < hy):
								continue
							free_deg += 1

						var step_score: float = -float(free_deg) * 5.0
						if free_deg == 0 and body_len < target_len - 2:
							step_score -= 10.0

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
						if border_pass and step_dir == prev_step_dir:
							step_score += 1.0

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

				if not border_pass and body_len < _get_tier_min_length(candidate_tier):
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
				if (
					target_len <= VERY_SHORT_MAX_LENGTH
					and _has_adjacent_same_heading_stub(
						head_idx,
						dir_id,
						width,
						height,
						occupancy,
						arrows
					)
				):
					score -= 1.5
				if score > best_score:
					best_score = score
					best_len = body_len
					best_dir_id = dir_id
					best_head_idx = head_idx
					best_neck_idx = neck_idx
					best_is_sharp = is_sharp_candidate
					for bi: int in range(body_len):
						best_body[bi] = body_scratch[bi]

			if best_len == 0:
				if tiered_pass and tier_slot < tier_schedule.size():
					tier_slot += 1
					continue
				break

			var arrow_cells: Array[Vector2i] = []
			arrow_cells.resize(best_len)
			for bi: int in range(best_len):
				var c_idx: int = best_body[best_len - 1 - bi]
				var ax: int = c_idx % width
				var ay: int = c_idx / width
				arrow_cells[bi] = Vector2i(ax, ay)
				occupancy[c_idx] = next_id
				_clear_unoccupied_cell(
					ax,
					ay,
					unocc_row_lo,
					unocc_row_hi,
					unocc_col_lo,
					unocc_col_hi
				)
				var remaining_slot: int = remaining_slots[c_idx]
				if remaining_slot >= 0:
					var remaining_last_slot: int = remaining_cells.size() - 1
					var remaining_last_cell: int = remaining_cells[remaining_last_slot]
					remaining_cells[remaining_slot] = remaining_last_cell
					remaining_slots[remaining_last_cell] = remaining_slot
					remaining_cells.resize(remaining_last_slot)
					remaining_slots[c_idx] = -1
				var boundary_slot: int = boundary_slots[c_idx]
				if boundary_slot >= 0:
					var boundary_last_slot: int = boundary_cells.size() - 1
					var boundary_last_cell: int = boundary_cells[boundary_last_slot]
					boundary_cells[boundary_slot] = boundary_last_cell
					boundary_slots[boundary_last_cell] = boundary_slot
					boundary_cells.resize(boundary_last_slot)
					boundary_slots[c_idx] = -1
				var border_slot: int = border_slots[c_idx]
				if border_slot >= 0:
					var border_last_slot: int = border_cells.size() - 1
					var border_last_cell: int = border_cells[border_last_slot]
					border_cells[border_slot] = border_last_cell
					border_slots[border_last_cell] = border_slot
					border_cells.resize(border_last_slot)
					border_slots[c_idx] = -1

			var arrow: ArrowData = ArrowData.new(next_id, DIR_VECS[best_dir_id], arrow_cells)
			for bi: int in range(best_len):
				var source_idx: int = best_body[bi]
				var source_x: int = source_idx % width
				var source_y: int = source_idx / width
				for neighbor_dir: int in range(4):
					var neighbor_x: int = source_x + DIR_DX[neighbor_dir]
					var neighbor_y: int = source_y + DIR_DY[neighbor_dir]
					if (
						neighbor_x < 0
						or neighbor_y < 0
						or neighbor_x >= width
						or neighbor_y >= height
					):
						continue
					var neighbor_idx: int = neighbor_y * width + neighbor_x
					if (
						playable_mask[neighbor_idx] == 0
						or occupancy[neighbor_idx] != EMPTY_CELL
						or remaining_slots[neighbor_idx] < 0
						or boundary_slots[neighbor_idx] >= 0
					):
						continue
					boundary_slots[neighbor_idx] = boundary_cells.size()
					boundary_cells.append(neighbor_idx)
			arrows.append(arrow)
			next_id += 1
			filled_cells += best_len
			if best_is_sharp and best_head_idx >= 0 and best_neck_idx >= 0:
				sharp_tip_mask[best_head_idx] = 0
				sharp_neck_counts[best_neck_idx] = maxi(0, sharp_neck_counts[best_neck_idx] - 1)
			var placed_component: int = component_ids[best_body[0]]
			if placed_component >= 0:
				covered_components[placed_component] = 1
			var placed_tier: int = classify_length_tier(best_len, width >= 32 or height >= 32)
			if placed_tier == LengthTier.LONG or placed_tier == LengthTier.VERY_LONG:
				large_cells_used += best_len
			if border_pass:
				border_phase_arrows += 1
			if tiered_pass:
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

	var pocket_found: bool = true
	while pocket_found:
		pocket_found = false
		for boundary_pass: int in range(2):
			for remaining_index: int in range(remaining_cells.size()):
				var head_idx: int = remaining_cells[remaining_index]
				if occupancy[head_idx] != EMPTY_CELL:
					continue
				if boundary_pass == 0 and not _is_unoccupied_boundary_cell(
					head_idx,
					width,
					height,
					playable_mask,
					occupancy
				):
					continue
				var head_x: int = head_idx % width
				var head_y: int = head_idx / width
				for dir_id: int in range(4):
					var neck_x: int = head_x - DIR_DX[dir_id]
					var neck_y: int = head_y - DIR_DY[dir_id]
					if neck_x < 0 or neck_y < 0 or neck_x >= width or neck_y >= height:
						continue
					var neck_idx: int = neck_y * width + neck_x
					if playable_mask[neck_idx] == 0 or occupancy[neck_idx] != EMPTY_CELL:
						continue
					if (
				blocked_rect.has_area()
				and StoryProgression.ray_intersects_rect(Vector2i(head_x, head_y), DIR_VECS[dir_id], blocked_rect)
			) or not _is_peel_ray_clear(
						head_x,
						head_y,
						dir_id,
						width,
						height,
						unocc_row_lo,
						unocc_row_hi,
						unocc_col_lo,
						unocc_col_hi
					):
						continue

					cur_stamp += 1
					body_scratch[0] = head_idx
					body_scratch[1] = neck_idx
					body_stamp[head_idx] = cur_stamp
					body_stamp[neck_idx] = cur_stamp
					var body_len: int = 2
					var current_idx: int = neck_idx
					var dx: int = DIR_DX[dir_id]
					var dy: int = DIR_DY[dir_id]
					while body_len < 5:
						var current_x: int = current_idx % width
						var current_y: int = current_idx / width
						var best_free_degree: int = 5
						var chosen_next_idx: int = -1
						for step_dir: int in range(4):
							var next_x: int = current_x + DIR_DX[step_dir]
							var next_y: int = current_y + DIR_DY[step_dir]
							if next_x < 0 or next_y < 0 or next_x >= width or next_y >= height:
								continue
							var next_idx: int = next_y * width + next_x
							if playable_mask[next_idx] == 0 or occupancy[next_idx] != EMPTY_CELL:
								continue
							if body_stamp[next_idx] == cur_stamp:
								continue
							if (
								(dx > 0 and next_y == head_y and next_x > head_x)
								or (dx < 0 and next_y == head_y and next_x < head_x)
								or (dy > 0 and next_x == head_x and next_y > head_y)
								or (dy < 0 and next_x == head_x and next_y < head_y)
							):
								continue

							var free_degree: int = 0
							for neighbor_dir: int in range(4):
								var neighbor_x: int = next_x + DIR_DX[neighbor_dir]
								var neighbor_y: int = next_y + DIR_DY[neighbor_dir]
								if (
									neighbor_x < 0
									or neighbor_y < 0
									or neighbor_x >= width
									or neighbor_y >= height
								):
									continue
								var neighbor_idx: int = neighbor_y * width + neighbor_x
								if (
									playable_mask[neighbor_idx] == 0
									or occupancy[neighbor_idx] != EMPTY_CELL
									or body_stamp[neighbor_idx] == cur_stamp
								):
									continue
								if (
									(dx > 0 and neighbor_y == head_y and neighbor_x > head_x)
									or (dx < 0 and neighbor_y == head_y and neighbor_x < head_x)
									or (dy > 0 and neighbor_x == head_x and neighbor_y > head_y)
									or (dy < 0 and neighbor_x == head_x and neighbor_y < head_y)
								):
									continue
								free_degree += 1
							if free_degree < best_free_degree:
								best_free_degree = free_degree
								chosen_next_idx = next_idx

						if chosen_next_idx < 0:
							break
						current_idx = chosen_next_idx
						body_scratch[body_len] = current_idx
						body_stamp[current_idx] = cur_stamp
						body_len += 1

					var arrow_cells: Array[Vector2i] = []
					arrow_cells.resize(body_len)
					for body_idx: int in range(body_len):
						var cell_idx: int = body_scratch[body_len - body_idx - 1]
						var cell_x: int = cell_idx % width
						var cell_y: int = cell_idx / width
						arrow_cells[body_idx] = Vector2i(cell_x, cell_y)
						occupancy[cell_idx] = next_id
						_clear_unoccupied_cell(
							cell_x,
							cell_y,
							unocc_row_lo,
							unocc_row_hi,
							unocc_col_lo,
							unocc_col_hi
						)
						var remaining_slot: int = remaining_slots[cell_idx]
						if remaining_slot >= 0:
							var remaining_last_slot: int = remaining_cells.size() - 1
							var remaining_last_cell: int = remaining_cells[remaining_last_slot]
							remaining_cells[remaining_slot] = remaining_last_cell
							remaining_slots[remaining_last_cell] = remaining_slot
							remaining_cells.resize(remaining_last_slot)
							remaining_slots[cell_idx] = -1
					arrows.append(ArrowData.new(next_id, DIR_VECS[dir_id], arrow_cells))
					next_id += 1
					filled_cells += body_len
					var placed_component: int = component_ids[head_idx]
					if placed_component >= 0:
						covered_components[placed_component] = 1
					pocket_found = true
					break
				if pocket_found:
					break
			if pocket_found:
				break

	return {
		"arrows": arrows,
		"filled_cells": filled_cells,
		"border_phase_arrows": border_phase_arrows,
	}


func _first_uncovered_component(covered_components: PackedByteArray) -> int:
	for component_id: int in range(covered_components.size()):
		if covered_components[component_id] == 0:
			return component_id
	return -1


func _verify_solvable(level: LevelData) -> bool:
	if level.arrows.is_empty():
		return false
	var sim: BoardState = BoardState.new()
	sim.load_level(level)
	if sim.get_remaining_count() != level.arrows.size():
		return false

	for arrow: ArrowData in level.arrows:
		if not sim.try_remove_arrow(arrow.id):
			return false
	return sim.is_cleared()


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
