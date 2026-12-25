class_name ShapePreview
extends Control

var _shape: ShapeDefinition = null
var _tile_color: Color = GameConfig.SHAPE_PREVIEW_TILE
var _tile_style: StyleBoxFlat = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_shape(shape: ShapeDefinition, tile_color: Color = GameConfig.SHAPE_PREVIEW_TILE) -> void:
	_shape = shape
	_tile_color = tile_color
	_tile_style = null
	queue_redraw()


func _draw() -> void:
	if _shape == null or _shape.width <= 0 or _shape.height <= 0:
		return

	if _tile_style == null:
		_tile_style = StyleBoxFlat.new()
		_tile_style.bg_color = _tile_color
		_tile_style.set_corner_radius_all(2)

	var padding: float = 6.0
	var avail_w: float = maxf(8.0, size.x - padding * 2.0)
	var avail_h: float = maxf(8.0, size.y - padding * 2.0)
	var cell_sz: float = floorf(minf(avail_w / float(_shape.width), avail_h / float(_shape.height)))
	cell_sz = maxf(2.0, cell_sz)

	var total_w: float = float(_shape.width) * cell_sz
	var total_h: float = float(_shape.height) * cell_sz
	var origin: Vector2 = Vector2((size.x - total_w) * 0.5, (size.y - total_h) * 0.5)
	var gap: float = clampf(cell_sz * 0.12, 1.0, 2.0)

	for y: int in range(_shape.height):
		for x: int in range(_shape.width):
			var cell: Vector2i = Vector2i(x, y)
			if _shape.is_cell_playable(cell):
				var rect: Rect2 = Rect2(
					origin.x + float(x) * cell_sz + gap,
					origin.y + float(y) * cell_sz + gap,
					maxf(1.0, cell_sz - gap * 2.0),
					maxf(1.0, cell_sz - gap * 2.0)
				)
				draw_style_box(_tile_style, rect)
