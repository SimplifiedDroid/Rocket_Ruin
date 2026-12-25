class_name LevelData
extends RefCounted

var level_number: int = 1
var width: int = 5
var height: int = 5
var hearts: int = GameConfig.DEFAULT_HEARTS
var arrows: Array[ArrowData] = []
var shape_mask: PackedByteArray = PackedByteArray()
var mode: String = "infinite"
var shape_id: String = ""


func _init(
	p_level_number: int,
	p_width: int,
	p_height: int,
	p_hearts: int,
	p_arrows: Array[ArrowData],
	p_shape_mask: PackedByteArray = PackedByteArray(),
	p_mode: String = "infinite",
	p_shape_id: String = ""
) -> void:
	level_number = p_level_number
	width = p_width
	height = p_height
	hearts = p_hearts
	arrows.assign(p_arrows)
	shape_mask = p_shape_mask.duplicate()
	mode = p_mode
	shape_id = p_shape_id


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < width and cell.y >= 0 and cell.y < height


func is_cell_playable(cell: Vector2i) -> bool:
	if not is_in_bounds(cell):
		return false
	if shape_mask.is_empty():
		return true
	if shape_mask.size() != width * height:
		return false
	return shape_mask[cell.y * width + cell.x] != 0

