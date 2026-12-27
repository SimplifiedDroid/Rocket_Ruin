class_name BoardShapes
extends RefCounted

static var _cached_shapes: Array[ShapeDefinition] = []


static func parse_ascii(
	p_id: String,
	p_display_name: String,
	rows: PackedStringArray
) -> ShapeDefinition:
	if rows.is_empty():
		push_error("BoardShapes.parse_ascii: rows cannot be empty for shape '%s'." % p_id)
		return ShapeDefinition.new(p_id, p_display_name, 0, 0, PackedByteArray())

	var parsed_height: int = rows.size()
	var parsed_width: int = rows[0].length()
	if parsed_width <= 0:
		push_error("BoardShapes.parse_ascii: row width must be > 0 for shape '%s'." % p_id)
		return ShapeDefinition.new(p_id, p_display_name, 0, 0, PackedByteArray())

	var mask: PackedByteArray = PackedByteArray()
	mask.resize(parsed_width * parsed_height)

	for y: int in range(parsed_height):
		var row: String = rows[y]
		if row.length() != parsed_width:
			push_error("BoardShapes.parse_ascii: row %d width %d != %d for shape '%s'." % [
				y,
				row.length(),
				parsed_width,
				p_id,
			])
			return ShapeDefinition.new(p_id, p_display_name, 0, 0, PackedByteArray())
		for x: int in range(parsed_width):
			var ch: String = row.substr(x, 1)
			mask[y * parsed_width + x] = 1 if ch == "#" else 0

	return ShapeDefinition.new(p_id, p_display_name, parsed_width, parsed_height, mask)


static func get_all_shapes() -> Array[ShapeDefinition]:
	var shapes: Array[ShapeDefinition] = _ensure_shapes()
	var copy: Array[ShapeDefinition] = []
	copy.assign(shapes)
	return copy


static func get_shape_by_id(id: String) -> ShapeDefinition:
	for shape: ShapeDefinition in _ensure_shapes():
		if shape.id == id:
			return shape
	return null


static func _ensure_shapes() -> Array[ShapeDefinition]:
	if not _cached_shapes.is_empty():
		return _cached_shapes

	_cached_shapes = [
		parse_ascii("heart", "Heart", PackedStringArray([
			".###..###.",
			"####..####",
			"##########",
			"##########",
			"##########",
			"##########",
			".########.",
			"..######..",
			"...####...",
			"....##....",
		])),
		parse_ascii("rocket", "Rocket", PackedStringArray([
			"....##....",
			"...####...",
			"...####...",
			"..######..",
			"..######..",
			"..######..",
			".########.",
			"##########",
			"##.####.##",
			"##..##..##",
		])),
		parse_ascii("diamond", "Diamond", PackedStringArray([
			"....##....",
			"...####...",
			"..######..",
			".########.",
			"##########",
			"##########",
			".########.",
			"..######..",
			"...####...",
			"....##....",
		])),
		parse_ascii("cross", "Cross", PackedStringArray([
			"...####...",
			"...####...",
			"...####...",
			"##########",
			"##########",
			"##########",
			"##########",
			"...####...",
			"...####...",
			"...####...",
		])),
		parse_ascii("ring", "Ring", PackedStringArray([
			"..######..",
			".########.",
			"##########",
			"###....###",
			"###....###",
			"###....###",
			"###....###",
			"##########",
			".########.",
			"..######..",
		])),
		parse_ascii("hourglass", "Hourglass", PackedStringArray([
			"##########",
			"##########",
			".########.",
			"..######..",
			"...####...",
			"...####...",
			"..######..",
			".########.",
			"##########",
			"##########",
		])),
	]
	return _cached_shapes
