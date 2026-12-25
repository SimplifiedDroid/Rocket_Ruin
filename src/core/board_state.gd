class_name BoardState
extends RefCounted

const EMPTY_CELL: int = -1
const BITMASK_LIMIT: int = 63
const FULL_MASK_63: int = 0x7FFFFFFFFFFFFFFF

var width: int = 0
var height: int = 0

var _occupancy: PackedInt32Array = PackedInt32Array()
var _row_masks: PackedInt64Array = PackedInt64Array()
var _col_masks: PackedInt64Array = PackedInt64Array()
var _row_min_x: PackedInt32Array = PackedInt32Array()
var _row_max_x: PackedInt32Array = PackedInt32Array()
var _col_min_y: PackedInt32Array = PackedInt32Array()
var _col_max_y: PackedInt32Array = PackedInt32Array()
var _use_bitmasks: bool = false
var _arrows: Dictionary[int, ArrowData] = {}


func load_level(level: LevelData) -> void:
	width = maxi(0, level.width)
	height = maxi(0, level.height)
	_arrows.clear()

	_occupancy.resize(width * height)
	_occupancy.fill(EMPTY_CELL)

	_row_min_x.resize(height)
	_row_min_x.fill(width)
	_row_max_x.resize(height)
	_row_max_x.fill(-1)
	_col_min_y.resize(width)
	_col_min_y.fill(height)
	_col_max_y.resize(width)
	_col_max_y.fill(-1)

	_use_bitmasks = width > 0 and height > 0 and width <= BITMASK_LIMIT and height <= BITMASK_LIMIT
	if _use_bitmasks:
		_row_masks.resize(height)
		_row_masks.fill(0)
		_col_masks.resize(width)
		_col_masks.fill(0)
	else:
		_row_masks.resize(0)
		_col_masks.resize(0)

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
			var idx: int = _cell_index(cell)
			if _occupancy[idx] != EMPTY_CELL or seen_indices.has(idx):
				valid_arrow = false
				break
			seen_indices[idx] = true

		if not valid_arrow:
			push_error("BoardState.load_level: rejected arrow id %d on invalid/non-playable/occupied cell." % arrow.id)
			continue

		_arrows[arrow.id] = arrow
		for cell: Vector2i in arrow.cells:
			_occupancy[_cell_index(cell)] = arrow.id
			if cell.x < _row_min_x[cell.y]:
				_row_min_x[cell.y] = cell.x
			if cell.x > _row_max_x[cell.y]:
				_row_max_x[cell.y] = cell.x
			if cell.y < _col_min_y[cell.x]:
				_col_min_y[cell.x] = cell.y
			if cell.y > _col_max_y[cell.x]:
				_col_max_y[cell.x] = cell.y
			if _use_bitmasks:
				_row_masks[cell.y] |= (1 << cell.x)
				_col_masks[cell.x] |= (1 << cell.y)


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func is_using_bitmasks() -> bool:
	return _use_bitmasks


func get_row_mask(y: int) -> int:
	if y < 0 or y >= _row_masks.size():
		return 0
	return _row_masks[y]


func get_col_mask(x: int) -> int:
	if x < 0 or x >= _col_masks.size():
		return 0
	return _col_masks[x]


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
	if _arrows.is_empty():
		return EMPTY_CELL

	var ids: Array[int] = []
	ids.assign(_arrows.keys())
	ids.sort()
	for arrow_id: int in ids:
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
	if _use_bitmasks:
		return is_ray_clear_bitmask(head, arrow.direction, width, height, _row_masks, _col_masks)

	return _can_escape_with_bounds(head, arrow.direction)


func try_remove_arrow(arrow_id: int) -> bool:
	if not can_arrow_escape(arrow_id):
		return false

	var arrow: ArrowData = _arrows[arrow_id]
	var dirty_rows: Dictionary[int, bool] = {}
	var dirty_cols: Dictionary[int, bool] = {}

	for cell: Vector2i in arrow.cells:
		if is_in_bounds(cell):
			_occupancy[_cell_index(cell)] = EMPTY_CELL
			if cell.x == _row_min_x[cell.y] or cell.x == _row_max_x[cell.y]:
				dirty_rows[cell.y] = true
			if cell.y == _col_min_y[cell.x] or cell.y == _col_max_y[cell.x]:
				dirty_cols[cell.x] = true
			if _use_bitmasks:
				_row_masks[cell.y] &= ~(1 << cell.x)
				_col_masks[cell.x] &= ~(1 << cell.y)
	_arrows.erase(arrow_id)

	for row_y: int in dirty_rows:
		_recompute_row_bounds(row_y)
	for col_x: int in dirty_cols:
		_recompute_col_bounds(col_x)
	return true


func _can_escape_with_bounds(head: Vector2i, direction: Vector2i) -> bool:
	if direction == Vector2i.RIGHT:
		return head.x >= _row_max_x[head.y]
	if direction == Vector2i.LEFT:
		return head.x <= _row_min_x[head.y]
	if direction == Vector2i.DOWN:
		return head.y >= _col_max_y[head.x]
	if direction == Vector2i.UP:
		return head.y <= _col_min_y[head.x]
	return false


func _recompute_row_bounds(y: int) -> void:
	var min_x: int = width
	var max_x: int = -1
	var row_offset: int = y * width
	for x: int in range(width):
		if _occupancy[row_offset + x] != EMPTY_CELL:
			if x < min_x:
				min_x = x
			if x > max_x:
				max_x = x
	_row_min_x[y] = min_x
	_row_max_x[y] = max_x


func _recompute_col_bounds(x: int) -> void:
	var min_y: int = height
	var max_y: int = -1
	for y: int in range(height):
		if _occupancy[y * width + x] != EMPTY_CELL:
			if y < min_y:
				min_y = y
			if y > max_y:
				max_y = y
	_col_min_y[x] = min_y
	_col_max_y[x] = max_y


static func is_ray_clear_bitmask(
	head: Vector2i,
	direction: Vector2i,
	grid_width: int,
	grid_height: int,
	row_masks: PackedInt64Array,
	col_masks: PackedInt64Array
) -> bool:
	if direction == Vector2i.RIGHT:
		if head.x >= grid_width - 1:
			return true
		var full_row_mask: int = FULL_MASK_63 if grid_width == BITMASK_LIMIT else ((1 << grid_width) - 1)
		var before_and_self: int = (1 << (head.x + 1)) - 1
		var ray_mask: int = full_row_mask & (~before_and_self)
		return (row_masks[head.y] & ray_mask) == 0

	if direction == Vector2i.LEFT:
		if head.x <= 0:
			return true
		var ray_mask: int = (1 << head.x) - 1
		return (row_masks[head.y] & ray_mask) == 0

	if direction == Vector2i.DOWN:
		if head.y >= grid_height - 1:
			return true
		var full_col_mask: int = FULL_MASK_63 if grid_height == BITMASK_LIMIT else ((1 << grid_height) - 1)
		var before_and_self: int = (1 << (head.y + 1)) - 1
		var ray_mask: int = full_col_mask & (~before_and_self)
		return (col_masks[head.x] & ray_mask) == 0

	if direction == Vector2i.UP:
		if head.y <= 0:
			return true
		var ray_mask: int = (1 << head.y) - 1
		return (col_masks[head.x] & ray_mask) == 0

	return false


func _cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x
