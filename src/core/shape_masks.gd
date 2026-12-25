class_name ShapeMasks
extends RefCounted


static func get_all_shapes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for shape: ShapeDefinition in BoardShapes.get_all_shapes():
		result.append({
			"id": shape.id,
			"label": shape.display_name,
			"width": shape.width,
			"height": shape.height,
			"mask": shape.shape_mask.duplicate(),
		})
	return result


static func get_mask(shape_id: String) -> PackedByteArray:
	var shape: ShapeDefinition = BoardShapes.get_shape_by_id(shape_id)
	if shape == null:
		return PackedByteArray()
	return shape.shape_mask.duplicate()


static func is_cell_active(mask: PackedByteArray, width: int, x: int, y: int) -> bool:
	if width <= 0 or x < 0 or y < 0 or x >= width:
		return false
	var idx: int = y * width + x
	if idx < 0 or idx >= mask.size():
		return false
	return mask[idx] != 0


static func count_active_cells(mask: PackedByteArray) -> int:
	var count: int = 0
	for val: int in mask:
		if val != 0:
			count += 1
	return count
