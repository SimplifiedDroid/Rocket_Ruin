class_name InfiniteMapLayout
extends RefCounted

const PAGE_SIZE: int = 50
const MAX_LOADED_PAGES: int = 2
const PREFETCH_TRIGGER_RATIO: float = 0.5
const VERTICAL_STEP: float = 112.0
const MILESTONE_EXTRA_GAP: float = 76.0
const TOP_PADDING: float = 160.0
const CAP_BANNER_EXTRA_TOP_PADDING: float = 96.0
const BOTTOM_PADDING: float = 220.0
const INTER_TIER_MILESTONES: Array[int] = [4, 9, 16, 26]

const MIN_DISPLAY_LEVELS: int = 20
const MAX_TOTAL_LEVELS: int = 100000
const MIN_CANVAS_WIDTH: float = 200.0
const MIN_VERTICAL_STEP: float = 40.0
const LOOKAHEAD_LEVELS: int = 15
const HORIZONTAL_MIN_RATIO: float = 0.22
const HORIZONTAL_MAX_RATIO: float = 0.78
const WAVE_FREQUENCY: float = 0.72


static func count_inter_milestones(low_level_exclusive: int, high_level_inclusive: int) -> int:
	if high_level_inclusive <= low_level_exclusive:
		return 0
	var count: int = 0
	for m: int in INTER_TIER_MILESTONES:
		if m > low_level_exclusive and m <= high_level_inclusive:
			count += 1
	return count


static func get_vertical_distance(
	low_level: int,
	high_level: int,
	vertical_step: float = VERTICAL_STEP
) -> float:
	if high_level <= low_level:
		return 0.0
	var safe_step: float = maxf(vertical_step, MIN_VERTICAL_STEP)
	return (
		float(high_level - low_level) * safe_step
		+ float(count_inter_milestones(low_level, high_level)) * MILESTONE_EXTRA_GAP
	)


static func get_max_page_index() -> int:
	return maxi(0, (InfiniteProgression.MAX_LEVEL - 1) / PAGE_SIZE)


static func get_page_index_for_level(level_number: int) -> int:
	var safe_level: int = InfiniteProgression.clamp_level(level_number)
	return maxi(0, (safe_level - 1) / PAGE_SIZE)


static func get_page_bounds(page_index: int) -> Vector2i:
	var safe_page: int = clampi(page_index, 0, get_max_page_index())
	var start_level: int = safe_page * PAGE_SIZE + 1
	var end_level: int = mini(start_level + PAGE_SIZE - 1, InfiniteProgression.MAX_LEVEL)
	return Vector2i(start_level, end_level)


static func get_cap_banner_y(
	start_level: int,
	end_level: int,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> float:
	var node_end: Vector2 = get_node_position_in_window(
		end_level,
		start_level,
		end_level,
		MIN_CANVAS_WIDTH,
		vertical_step,
		top_padding,
		bottom_padding
	)
	return node_end.y - 86.0


static func get_window_height(
	start_level: int,
	end_level: int,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> float:
	var safe_start: int = maxi(1, start_level)
	var safe_end: int = maxi(safe_start, end_level)
	return maxf(0.0, top_padding) + get_vertical_distance(safe_start, safe_end, vertical_step) + maxf(0.0, bottom_padding)


static func get_node_position_in_window(
	level_number: int,
	start_level: int,
	end_level: int,
	canvas_width: float,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> Vector2:
	var safe_start: int = maxi(1, start_level)
	var safe_end: int = maxi(safe_start, end_level)
	var safe_w: float = maxf(canvas_width, MIN_CANVAS_WIDTH)
	var safe_lvl: int = clampi(level_number, safe_start, safe_end)

	var center_x: float = safe_w * 0.5
	var amplitude: float = safe_w * ((HORIZONTAL_MAX_RATIO - HORIZONTAL_MIN_RATIO) * 0.5)
	var x: float = center_x + sin(float(maxi(1, level_number) - 1) * WAVE_FREQUENCY) * amplitude

	var y: float = maxf(0.0, top_padding) + get_vertical_distance(safe_lvl, safe_end, vertical_step)
	var _unused_bottom: float = bottom_padding
	return Vector2(x, y)


static func get_milestone_banner_y(
	level_number: int,
	start_level: int,
	end_level: int,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> float:
	var node_pos: Vector2 = get_node_position_in_window(
		level_number,
		start_level,
		end_level,
		MIN_CANVAS_WIDTH,
		vertical_step,
		top_padding,
		bottom_padding
	)
	if level_number == 1:
		return node_pos.y + 84.0
	return node_pos.y + 98.0


static func _find_level_at_y(
	target_y: float,
	start_level: int,
	end_level: int,
	vertical_step: float,
	top_padding: float
) -> int:
	var lo: int = maxi(1, start_level)
	var hi: int = maxi(lo, end_level)
	var best_lvl: int = lo
	var best_dist: float = INF
	var safe_top: float = maxf(0.0, top_padding)
	while lo <= hi:
		var mid: int = lo + ((hi - lo) >> 1)
		var mid_y: float = safe_top + get_vertical_distance(mid, end_level, vertical_step)
		var dist: float = absf(mid_y - target_y)
		if dist < best_dist:
			best_dist = dist
			best_lvl = mid
		if mid_y > target_y:
			lo = mid + 1
		else:
			hi = mid - 1
	return best_lvl


static func evaluate_pagination(
	scroll_y: float,
	viewport_height: float,
	loaded_start_page: int,
	loaded_end_page: int,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> Dictionary:
	var safe_start_page: int = maxi(0, loaded_start_page)
	var safe_end_page: int = maxi(safe_start_page, loaded_end_page)
	var safe_vh: float = maxf(1.0, viewport_height)

	var start_level: int = get_page_bounds(safe_start_page).x
	var end_level: int = get_page_bounds(safe_end_page).y
	var center_y: float = scroll_y + safe_vh * 0.5
	var center_level: int = _find_level_at_y(center_y, start_level, end_level, vertical_step, top_padding)

	var trigger_offset: int = int(float(PAGE_SIZE) * PREFETCH_TRIGGER_RATIO)
	var end_page_start: int = get_page_bounds(safe_end_page).x
	var start_page_start: int = get_page_bounds(safe_start_page).x

	var new_start_page: int = safe_start_page
	var new_end_page: int = safe_end_page
	var scroll_delta_y: float = 0.0
	var changed: bool = false

	var max_page: int = get_max_page_index()
	if safe_end_page < max_page and center_level >= end_page_start + trigger_offset:
		new_end_page = safe_end_page + 1
		var new_end_level: int = get_page_bounds(new_end_page).y
		scroll_delta_y = get_vertical_distance(end_level, new_end_level, vertical_step)
		changed = true
		if (new_end_page - new_start_page + 1) > MAX_LOADED_PAGES:
			new_start_page += 1
	elif safe_start_page > 0 and center_level <= start_page_start + trigger_offset:
		new_start_page = safe_start_page - 1
		changed = true
		if (new_end_page - new_start_page + 1) > MAX_LOADED_PAGES:
			new_end_page -= 1
			var trimmed_end_level: int = get_page_bounds(new_end_page).y
			scroll_delta_y = -get_vertical_distance(trimmed_end_level, end_level, vertical_step)

	var _unused_bottom: float = bottom_padding
	return {
		"changed": changed,
		"start_page": new_start_page,
		"end_page": new_end_page,
		"scroll_delta_y": scroll_delta_y,
	}


static func get_visible_level_range(
	scroll_y: float,
	viewport_height: float,
	start_level: int,
	end_level: int,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> Vector2i:
	var safe_start: int = maxi(1, start_level)
	var safe_end: int = maxi(safe_start, end_level)
	var safe_step: float = maxf(vertical_step, MIN_VERTICAL_STEP)
	var safe_vh: float = maxf(1.0, viewport_height)

	var max_vis_y: float = scroll_y + safe_vh + safe_step * 2.0
	var min_vis_y: float = scroll_y - safe_step * 2.0

	var vis_min: int = _find_level_at_y(max_vis_y, safe_start, safe_end, safe_step, top_padding)
	var vis_max: int = _find_level_at_y(min_vis_y, safe_start, safe_end, safe_step, top_padding)
	vis_min = clampi(vis_min - 1, safe_start, safe_end)
	vis_max = clampi(vis_max + 1, vis_min, safe_end)
	if vis_max - vis_min > 30:
		vis_max = vis_min + 30
	var _unused_bottom: float = bottom_padding
	return Vector2i(vis_min, vis_max)


static func hit_test_level_in_window(
	content_pos: Vector2,
	start_level: int,
	end_level: int,
	canvas_width: float,
	hit_radius: float,
	vertical_step: float = VERTICAL_STEP,
	top_padding: float = TOP_PADDING,
	bottom_padding: float = BOTTOM_PADDING
) -> int:
	if hit_radius <= 0.0:
		return 0
	var safe_start: int = maxi(1, start_level)
	var safe_end: int = maxi(safe_start, end_level)
	var safe_w: float = maxf(canvas_width, MIN_CANVAS_WIDTH)
	var approx_level: int = _find_level_at_y(content_pos.y, safe_start, safe_end, vertical_step, top_padding)
	var min_lvl: int = clampi(approx_level - 1, safe_start, safe_end)
	var max_lvl: int = clampi(approx_level + 1, min_lvl, safe_end)
	var radius_sq: float = hit_radius * hit_radius
	var best_level: int = 0
	var best_dist_sq: float = radius_sq

	for lvl: int in range(min_lvl, max_lvl + 1):
		var node_pos: Vector2 = get_node_position_in_window(
			lvl,
			safe_start,
			safe_end,
			safe_w,
			vertical_step,
			top_padding,
			bottom_padding
		)
		var dist_sq: float = content_pos.distance_squared_to(node_pos)
		if dist_sq <= best_dist_sq:
			best_dist_sq = dist_sq
			best_level = lvl
	return best_level


static func get_display_level_count(highest_level: int) -> int:
	return clampi(maxi(MIN_DISPLAY_LEVELS, maxi(1, highest_level) + LOOKAHEAD_LEVELS), 1, MAX_TOTAL_LEVELS)


static func get_canvas_height(
	total_levels: int,
	vertical_step: float,
	top_padding: float,
	bottom_padding: float
) -> float:
	var count: int = clampi(total_levels, 1, MAX_TOTAL_LEVELS)
	return get_window_height(1, count, vertical_step, top_padding, bottom_padding)


static func get_node_position(
	level_number: int,
	total_levels: int,
	canvas_width: float,
	vertical_step: float,
	top_padding: float,
	bottom_padding: float
) -> Vector2:
	var count: int = clampi(total_levels, 1, MAX_TOTAL_LEVELS)
	var safe_level: int = clampi(level_number, 1, count)
	return get_node_position_in_window(safe_level, 1, count, canvas_width, vertical_step, top_padding, bottom_padding)


static func get_tier_milestone_label(level_number: int) -> String:
	match level_number:
		1:
			return "5×5 · Ignition"
		4:
			return "6×6 · Orbit"
		9:
			return "7×7 · Nebula"
		16:
			return "8×8 · Deep Space"
		26:
			return "9×9 · Endless"
	return ""


static func hit_test_level(
	local_pos: Vector2,
	total_levels: int,
	canvas_width: float,
	vertical_step: float,
	top_padding: float,
	bottom_padding: float,
	hit_radius: float
) -> int:
	var count: int = clampi(total_levels, 1, MAX_TOTAL_LEVELS)
	return hit_test_level_in_window(local_pos, 1, count, canvas_width, hit_radius, vertical_step, top_padding, bottom_padding)
