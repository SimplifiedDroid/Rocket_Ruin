class_name BoardState
extends RefCounted

const EMPTY_CELL: int = -1
const BITMASK_LIMIT: int = 64
const CHUNK_MASK_32: int = 0xFFFFFFFF

var width: int = 0
var height: int = 0

var _occupancy: PackedInt32Array = PackedInt32Array()
var _row_chunks: PackedInt64Array = PackedInt64Array()
var _col_chunks: PackedInt64Array = PackedInt64Array()
var _use_chunk_bitmasks: bool = false
var _full_row_lo: int = 0
var _full_row_hi: int = 0
var _full_col_lo: int = 0
var _full_col_hi: int = 0

var _arrows: Dictionary[int, ArrowData] = {}
var _sorted_ids: PackedInt32Array = PackedInt32Array()


func load_level(level: LevelData) -> void:
	width = maxi(0, level.width)
	height = maxi(0, level.height)
	_arrows.clear()
	_sorted_ids.resize(0)

	_occupancy.resize(width * height)
	_occupancy.fill(EMPTY_CELL)

	_use_chunk_bitmasks = width > 0 and height > 0 and width <= BITMASK_LIMIT and height <= BITMASK_LIMIT
	if _use_chunk_bitmasks:
		_row_chunks.resize(height * 2)
		_row_chunks.fill(0)
		_col_chunks.resize(width * 2)
		_col_chunks.fill(0)
		_full_row_lo = (1 << mini(32, width)) - 1
		_full_row_hi = ((1 << (width - 32)) - 1) if width > 32 else 0
		_full_col_lo = (1 << mini(32, height)) - 1
		_full_col_hi = ((1 << (height - 32)) - 1) if height > 32 else 0
	else:
		_row_chunks.resize(0)
		_col_chunks.resize(0)
		_full_row_lo = 0
		_full_row_hi = 0
		_full_col_lo = 0
		_full_col_hi = 0

	var raw_ids: Array[int] = []
	for arrow: ArrowData in level.arrows:
		if arrow == null or arrow.cells.is_empty():
			push_error("BoardState.load_level: ignoring empty or null arrow.")
			continue
		if _arrows.has(arrow.id):
			push_error("BoardState.load_level: duplicate arrow id %d." % arrow.id)
			continue

		var valid_arrow: bool = true
		var seen_indices: Dictionary[int, bool] = {}
		for cell: Vector2i in arrow.cells:
			if not is_in_bounds(cell):
				valid_arrow = false
				break
			if not level.is_cell_playable(cell):
				valid_arrow = false
				break
			var idx: int = cell.y * width + cell.x
			if _occupancy[idx] != EMPTY_CELL or seen_indices.has(idx):
				valid_arrow = false
				break
			seen_indices[idx] = true

		if not valid_arrow:
			push_error("BoardState.load_level: rejected arrow id %d on invalid/non-playable/occupied cell." % arrow.id)
			continue

		_arrows[arrow.id] = arrow
		raw_ids.append(arrow.id)
		for cell: Vector2i in arrow.cells:
			_occupancy[cell.y * width + cell.x] = arrow.id
			if _use_chunk_bitmasks:
				_row_chunks[cell.y * 2 + (cell.x >> 5)] |= (1 << (cell.x & 31))
				_col_chunks[cell.x * 2 + (cell.y >> 5)] |= (1 << (cell.y & 31))

	raw_ids.sort()
	_sorted_ids.resize(raw_ids.size())
	for i: int in range(raw_ids.size()):
		_sorted_ids[i] = raw_ids[i]


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func is_using_bitmasks() -> bool:
	return width > 0 and height > 0 and width <= 63 and height <= 63


func get_row_mask(y: int) -> int:
	if not _use_chunk_bitmasks or y < 0 or y >= height:
		return 0
	var base: int = y * 2
	return _row_chunks[base] | (_row_chunks[base + 1] << 32)


func get_col_mask(x: int) -> int:
	if not _use_chunk_bitmasks or x < 0 or x >= width:
		return 0
	var base: int = x * 2
	return _col_chunks[base] | (_col_chunks[base + 1] << 32)


func get_arrow_at(cell: Vector2i) -> int:
	if not is_in_bounds(cell):
		return EMPTY_CELL
	return _occupancy[cell.y * width + cell.x]


func has_arrow(arrow_id: int) -> bool:
	return _arrows.has(arrow_id)


func get_arrow(arrow_id: int) -> ArrowData:
	if _arrows.has(arrow_id):
		return _arrows[arrow_id]
	return null


func get_remaining_count() -> int:
	return _arrows.size()


func is_cleared() -> bool:
	return _arrows.is_empty()


func get_hint_arrow_id() -> int:
	var count: int = _sorted_ids.size()
	for i: int in range(count):
		var arrow_id: int = _sorted_ids[i]
		if can_arrow_escape(arrow_id):
			return arrow_id
	return EMPTY_CELL


func can_arrow_escape(arrow_id: int) -> bool:
	if not _arrows.has(arrow_id):
		return false

	var arrow: ArrowData = _arrows[arrow_id]
	if arrow.cells.is_empty():
		return false

	var head: Vector2i = arrow.get_head()
	if not is_in_bounds(head):
		return false

	if _use_chunk_bitmasks:
		return is_ray_clear_chunks(
			head.x,
			head.y,
			arrow.direction.x,
			arrow.direction.y,
			width,
			height,
			_row_chunks,
			_col_chunks,
			_full_row_lo,
			_full_row_hi,
			_full_col_lo,
			_full_col_hi
		)

	var cursor: Vector2i = head + arrow.direction
	while is_in_bounds(cursor):
		if _occupancy[cursor.y * width + cursor.x] != EMPTY_CELL:
			return false
		cursor += arrow.direction
	return true


func remove_arrow(arrow_id: int) -> bool:
	return try_remove_arrow(arrow_id)


func try_remove_arrow(arrow_id: int) -> bool:
	if not can_arrow_escape(arrow_id):
		return false

	var arrow: ArrowData = _arrows[arrow_id]
	for cell: Vector2i in arrow.cells:
		if is_in_bounds(cell):
			_occupancy[cell.y * width + cell.x] = EMPTY_CELL
			if _use_chunk_bitmasks:
				_row_chunks[cell.y * 2 + (cell.x >> 5)] &= ~(1 << (cell.x & 31))
				_col_chunks[cell.x * 2 + (cell.y >> 5)] &= ~(1 << (cell.y & 31))

	_arrows.erase(arrow_id)
	var pos: int = _sorted_ids.bsearch(arrow_id)
	if pos >= 0 and pos < _sorted_ids.size() and _sorted_ids[pos] == arrow_id:
		_sorted_ids.remove_at(pos)
	return true


static func is_ray_clear_chunks(
	hx: int,
	hy: int,
	dx: int,
	dy: int,
	grid_width: int,
	grid_height: int,
	row_chunks: PackedInt64Array,
	col_chunks: PackedInt64Array,
	full_row_lo: int,
	full_row_hi: int,
	full_col_lo: int,
	full_col_hi: int
) -> bool:
	if dx > 0:
		if hx >= grid_width - 1:
			return true
		var r_base: int = hy * 2
		if hx < 31:
			var lo_mask: int = full_row_lo & (~((1 << (hx + 1)) - 1))
			if (row_chunks[r_base] & lo_mask) != 0:
				return false
			if full_row_hi != 0 and (row_chunks[r_base + 1] & full_row_hi) != 0:
				return false
			return true
		if hx == 31:
			return (row_chunks[r_base + 1] & full_row_hi) == 0
		var hi_mask: int = full_row_hi & (~((1 << (hx - 31)) - 1))
		return (row_chunks[r_base + 1] & hi_mask) == 0

	if dx < 0:
		if hx <= 0:
			return true
		var r_base: int = hy * 2
		if hx <= 32:
			var lo_mask: int = (1 << hx) - 1
			return (row_chunks[r_base] & lo_mask) == 0
		if (row_chunks[r_base] & CHUNK_MASK_32) != 0:
			return false
		var hi_mask: int = (1 << (hx - 32)) - 1
		return (row_chunks[r_base + 1] & hi_mask) == 0

	if dy > 0:
		if hy >= grid_height - 1:
			return true
		var c_base: int = hx * 2
		if hy < 31:
			var lo_mask: int = full_col_lo & (~((1 << (hy + 1)) - 1))
			if (col_chunks[c_base] & lo_mask) != 0:
				return false
			if full_col_hi != 0 and (col_chunks[c_base + 1] & full_col_hi) != 0:
				return false
			return true
		if hy == 31:
			return (col_chunks[c_base + 1] & full_col_hi) == 0
		var hi_mask: int = full_col_hi & (~((1 << (hy - 31)) - 1))
		return (col_chunks[c_base + 1] & hi_mask) == 0

	if dy < 0:
		if hy <= 0:
			return true
		var c_base: int = hx * 2
		if hy <= 32:
			var lo_mask: int = (1 << hy) - 1
			return (col_chunks[c_base] & lo_mask) == 0
		if (col_chunks[c_base] & CHUNK_MASK_32) != 0:
			return false
		var hi_mask: int = (1 << (hy - 32)) - 1
		return (col_chunks[c_base + 1] & hi_mask) == 0

	return false


func _cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x
