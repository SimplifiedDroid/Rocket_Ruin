class_name LevelLoader
extends RefCounted


static func level_exists(level_number: int) -> bool:
	return FileAccess.file_exists(GameConfig.LEVEL_PATH_TEMPLATE % level_number)


static func get_max_level() -> int:
	var level_num: int = 1
	while level_exists(level_num):
		level_num += 1
	return level_num - 1


static func load_level(level_number: int) -> LevelData:
	var path: String = GameConfig.LEVEL_PATH_TEMPLATE % level_number
	if not FileAccess.file_exists(path):
		return null

	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_error("LevelLoader: invalid JSON root in %s" % path)
		return null

	var root: Dictionary = parsed
	var width: int = int(root.get("width", 0))
	var height: int = int(root.get("height", 0))
	var hearts: int = int(root.get("hearts", GameConfig.DEFAULT_HEARTS))
	if width <= 0 or height <= 0:
		push_error("LevelLoader: invalid board size in %s" % path)
		return null

	var raw_arrows: Variant = root.get("arrows", [])
	if not (raw_arrows is Array):
		push_error("LevelLoader: 'arrows' is not an Array in %s" % path)
		return null

	var arrow_entries: Array = raw_arrows
	var arrows: Array[ArrowData] = []
	for raw_entry: Variant in arrow_entries:
		var arrow: ArrowData = _parse_arrow(raw_entry)
		if arrow != null:
			arrows.append(arrow)

	return LevelData.new(level_number, width, height, hearts, arrows)


static func _parse_arrow(raw_entry: Variant) -> ArrowData:
	if not (raw_entry is Dictionary):
		return null

	var entry: Dictionary = raw_entry
	var raw_dir: Variant = entry.get("dir", [])
	var raw_cells: Variant = entry.get("cells", [])
	if not (raw_dir is Array) or not (raw_cells is Array):
		return null

	var dir_arr: Array = raw_dir
	var cells_arr: Array = raw_cells
	if dir_arr.size() != 2 or cells_arr.size() < 2:
		return null

	var arrow_id: int = int(entry.get("id", -1))
	var direction: Vector2i = Vector2i(int(dir_arr[0]), int(dir_arr[1]))
	var cells: Array[Vector2i] = []
	for raw_pt: Variant in cells_arr:
		if raw_pt is Array:
			var pt: Array = raw_pt
			if pt.size() == 2:
				cells.append(Vector2i(int(pt[0]), int(pt[1])))

	if cells.size() < 2:
		return null
	return ArrowData.new(arrow_id, direction, cells)
