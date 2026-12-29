class_name GearIcon
extends Control

var _icon_color: Color = Color.WHITE
var _hole_color: Color = Color.BLACK


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func apply_colors(icon_col: Color, hole_col: Color) -> void:
	_icon_color = icon_col
	_hole_color = hole_col
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var outer_r: float = minf(size.x, size.y) * 0.36
	var inner_ring_r: float = outer_r * 0.68
	var hole_r: float = outer_r * 0.28

	var teeth: int = 8
	for i: int in range(teeth):
		var angle: float = TAU * float(i) / float(teeth)
		var p1: Vector2 = center + Vector2.from_angle(angle) * (inner_ring_r * 0.85)
		var p2: Vector2 = center + Vector2.from_angle(angle) * outer_r
		draw_line(p1, p2, _icon_color, maxf(3.0, outer_r * 0.34), true)

	draw_circle(center, inner_ring_r, _icon_color)
	draw_circle(center, hole_r, _hole_color)
