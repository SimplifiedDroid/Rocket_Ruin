class_name ShapeDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var width: int = 0
var height: int = 0
var shape_mask: PackedByteArray = PackedByteArray()


func _init(
	p_id: String = "",
	p_display_name: String = "",
	p_width: int = 0,
	p_height: int = 0,
	p_shape_mask: PackedByteArray = PackedByteArray()
) -> void:
	id = p_id
	display_name = p_display_name
	width = maxi(0, p_width)
	height = maxi(0, p_height)
	shape_mask = p_shape_mask.duplicate()


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < width and cell.y >= 0 and cell.y < height


func is_cell_playable(cell: Vector2i) -> bool:
	if not is_in_bounds(cell):
		return false
	if shape_mask.size() != width * height:
		return false
	return shape_mask[cell.y * width + cell.x] != 0


func get_playable_count() -> int:
	if shape_mask.size() != width * height:
		return 0
	var count: int = 0
	for value: int in shape_mask:
		if value != 0:
			count += 1
	return count


func has_isolated_cells() -> bool:
	if width <= 0 or height <= 0 or shape_mask.size() != width * height:
		return false
	var dirs: Array[Vector2i] = [
		Vector2i.RIGHT,
		Vector2i.LEFT,
		Vector2i.DOWN,
		Vector2i.UP,
	]
	for y: int in range(height):
		for x: int in range(width):
			var cell: Vector2i = Vector2i(x, y)
			if not is_cell_playable(cell):
				continue
			var has_neighbor: bool = false
			for dir: Vector2i in dirs:
				if is_cell_playable(cell + dir):
					has_neighbor = true
					break
			if not has_neighbor:
				return true
	return false
