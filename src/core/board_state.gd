class_name BoardState
extends RefCounted

const EMPTY_CELL: int = -1

var width: int = 0
var height: int = 0

var _occupancy: PackedInt32Array = PackedInt32Array()
var _arrows: Dictionary[int, ArrowData] = {}


func load_level(level: LevelData) -> void:
	width = level.width
	height = level.height
	_arrows.clear()

	_occupancy.resize(width * height)
	_occupancy.fill(EMPTY_CELL)

	for arrow: ArrowData in level.arrows:
		_arrows[arrow.id] = arrow
		for cell: Vector2i in arrow.cells:
			if is_in_bounds(cell):
				_occupancy[_cell_index(cell)] = arrow.id


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func has_arrow(arrow_id: int) -> bool:
	return _arrows.has(arrow_id)


func get_arrow(arrow_id: int) -> ArrowData:
	if _arrows.has(arrow_id):
		return _arrows[arrow_id]
	return null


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
	var cursor: Vector2i = arrow.get_head() + arrow.direction
	while is_in_bounds(cursor):
		if _occupancy[_cell_index(cursor)] != EMPTY_CELL:
			return false
		cursor += arrow.direction
	return true


func try_remove_arrow(arrow_id: int) -> bool:
	if not can_arrow_escape(arrow_id):
		return false

	var arrow: ArrowData = _arrows[arrow_id]
	for cell: Vector2i in arrow.cells:
		if is_in_bounds(cell):
			_occupancy[_cell_index(cell)] = EMPTY_CELL
	_arrows.erase(arrow_id)
	return true


func _cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x
