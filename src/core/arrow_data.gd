class_name ArrowData
extends RefCounted

var id: int = -1
var direction: Vector2i = Vector2i.ZERO
var cells: Array[Vector2i] = []


func _init(p_id: int, p_direction: Vector2i, p_cells: Array[Vector2i]) -> void:
	id = p_id
	direction = p_direction
	cells.assign(p_cells)


func get_head() -> Vector2i:
	return cells[cells.size() - 1]


func get_segment_length() -> int:
	return maxi(1, cells.size() - 1)
