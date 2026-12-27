class_name ShapePreview
extends Control

var _shape: ShapeDefinition = null
var _paper_style: StyleBoxFlat = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_shape(shape: ShapeDefinition) -> void:
	_shape = shape
	_paper_style = null
	queue_redraw()


func _draw() -> void:
	if _shape == null or _shape.width <= 0 or _shape.height <= 0:
		return

	if _paper_style == null:
		_paper_style = StyleBoxFlat.new()
		_paper_style.bg_color = GameConfig.SHAPE_BOARD_BG
		_paper_style.border_color = GameConfig.SHAPE_BOARD_BORDER
		_paper_style.set_border_width_all(1)
		_paper_style.set_corner_radius_all(6)
	draw_style_box(_paper_style, Rect2(Vector2.ZERO, size))

	var padding: float = 10.0
	var avail_w: float = maxf(8.0, size.x - padding * 2.0)
	var avail_h: float = maxf(8.0, size.y - padding * 2.0)
	var cell_sz: float = floorf(minf(avail_w / float(_shape.width), avail_h / float(_shape.height)))
	cell_sz = maxf(2.0, cell_sz)

	var total_w: float = float(_shape.width) * cell_sz
	var total_h: float = float(_shape.height) * cell_sz
	var origin: Vector2 = Vector2((size.x - total_w) * 0.5, (size.y - total_h) * 0.5)

	for y: int in range(_shape.height):
		for x: int in range(_shape.width):
			var cell: Vector2i = Vector2i(x, y)
			if _shape.is_cell_playable(cell):
				var rect: Rect2 = Rect2(
					origin + Vector2(float(x), float(y)) * cell_sz,
					Vector2.ONE * cell_sz
				)
				draw_rect(rect, GameConfig.SHAPE_ARROW_COLOR)
