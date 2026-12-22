"""Writes strictly typed ArrowEscape GDScript 2.0 modules, wires main.tscn,
and generates 20 verified solvable levels into data/levels/.

Run from the Godot project root with Godot CLOSED:
    python tools/bootstrap_game.py
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

FILES: dict[str, str] = {
    "src/core/game_config.gd": """class_name GameConfig
extends RefCounted

const LEVEL_PATH_TEMPLATE: String = "res://data/levels/level_%03d.json"
const DEFAULT_HEARTS: int = 3

const PALETTE: Array[Color] = [
\tColor("#243447"), # Slate Navy
\tColor("#2B6E6B"), # Deep Teal
\tColor("#C96A3B"), # Terracotta
\tColor("#5B4E77"), # Muted Plum
\tColor("#3C6E47"), # Forest
]

const DOT_COLOR: Color = Color("#CFC6B6")
const ERROR_COLOR: Color = Color("#D94A4A")

const BOARD_MARGIN_X: float = 72.0
const BOARD_TOP_INSET: float = 150.0
const BOARD_BOTTOM_INSET: float = 90.0

const LINE_WIDTH_RATIO: float = 0.22
const DOT_RADIUS_RATIO: float = 0.045
const TAP_TOLERANCE_CELLS: float = 0.45
const BUMP_DISTANCE_CELLS: float = 0.28

const ESCAPE_STEP_DURATION: float = 0.055
const ESCAPE_MIN_DURATION: float = 0.30
const ESCAPE_MAX_DURATION: float = 0.70
const BUMP_OUT_DURATION: float = 0.09
const BUMP_BACK_DURATION: float = 0.12
const LEVEL_CLEAR_DELAY: float = 0.45
const GAME_OVER_DELAY: float = 0.30

const HAPTIC_ESCAPE_MS: int = 15
const HAPTIC_BLOCKED_MS: int = 45

const TEXT_LEVEL_FMT: String = "Level %d"
const TEXT_CLEARED_FMT: String = "Level %d Cleared!"
const TEXT_ALL_CLEARED: String = "All Levels Cleared!"
const TEXT_OUT_OF_HEARTS: String = "Out of Hearts"
const TEXT_BTN_NEXT: String = "Next Level"
const TEXT_BTN_RETRY: String = "Retry"
const TEXT_BTN_REPLAY: String = "Replay Level 1"
const HEART_GLYPH: String = "♥"
""",
    "src/core/arrow_data.gd": """class_name ArrowData
extends RefCounted

var id: int = -1
var direction: Vector2i = Vector2i.ZERO
var cells: Array[Vector2i] = []


func _init(p_id: int, p_direction: Vector2i, p_cells: Array[Vector2i]) -> void:
\tid = p_id
\tdirection = p_direction
\tcells.assign(p_cells)


func get_head() -> Vector2i:
\treturn cells[cells.size() - 1]


func get_segment_length() -> int:
\treturn maxi(1, cells.size() - 1)
""",
    "src/core/level_data.gd": """class_name LevelData
extends RefCounted

var level_number: int = 1
var width: int = 5
var height: int = 5
var hearts: int = GameConfig.DEFAULT_HEARTS
var arrows: Array[ArrowData] = []


func _init(
\tp_level_number: int,
\tp_width: int,
\tp_height: int,
\tp_hearts: int,
\tp_arrows: Array[ArrowData]
) -> void:
\tlevel_number = p_level_number
\twidth = p_width
\theight = p_height
\thearts = p_hearts
\tarrows.assign(p_arrows)
""",
    "src/core/board_state.gd": """class_name BoardState
extends RefCounted

const EMPTY_CELL: int = -1

var width: int = 0
var height: int = 0

var _occupancy: PackedInt32Array = PackedInt32Array()
var _arrows: Dictionary[int, ArrowData] = {}


func load_level(level: LevelData) -> void:
\twidth = level.width
\theight = level.height
\t_arrows.clear()

\t_occupancy.resize(width * height)
\t_occupancy.fill(EMPTY_CELL)

\tfor arrow: ArrowData in level.arrows:
\t\t_arrows[arrow.id] = arrow
\t\tfor cell: Vector2i in arrow.cells:
\t\t\tif is_in_bounds(cell):
\t\t\t\t_occupancy[_cell_index(cell)] = arrow.id


func is_in_bounds(cell: Vector2i) -> bool:
\treturn cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func has_arrow(arrow_id: int) -> bool:
\treturn _arrows.has(arrow_id)


func get_arrow(arrow_id: int) -> ArrowData:
\tif _arrows.has(arrow_id):
\t\treturn _arrows[arrow_id]
\treturn null


func is_cleared() -> bool:
\treturn _arrows.is_empty()


func can_arrow_escape(arrow_id: int) -> bool:
\tif not _arrows.has(arrow_id):
\t\treturn false

\tvar arrow: ArrowData = _arrows[arrow_id]
\tvar cursor: Vector2i = arrow.get_head() + arrow.direction
\twhile is_in_bounds(cursor):
\t\tif _occupancy[_cell_index(cursor)] != EMPTY_CELL:
\t\t\treturn false
\t\tcursor += arrow.direction
\treturn true


func try_remove_arrow(arrow_id: int) -> bool:
\tif not can_arrow_escape(arrow_id):
\t\treturn false

\tvar arrow: ArrowData = _arrows[arrow_id]
\tfor cell: Vector2i in arrow.cells:
\t\tif is_in_bounds(cell):
\t\t\t_occupancy[_cell_index(cell)] = EMPTY_CELL
\t_arrows.erase(arrow_id)
\treturn true


func _cell_index(cell: Vector2i) -> int:
\treturn cell.y * width + cell.x
""",
    "src/core/level_loader.gd": """class_name LevelLoader
extends RefCounted


static func level_exists(level_number: int) -> bool:
\treturn FileAccess.file_exists(GameConfig.LEVEL_PATH_TEMPLATE % level_number)


static func load_level(level_number: int) -> LevelData:
\tvar path: String = GameConfig.LEVEL_PATH_TEMPLATE % level_number
\tif not FileAccess.file_exists(path):
\t\treturn null

\tvar raw_text: String = FileAccess.get_file_as_string(path)
\tvar parsed: Variant = JSON.parse_string(raw_text)
\tif not (parsed is Dictionary):
\t\tpush_error("LevelLoader: invalid JSON root in %s" % path)
\t\treturn null

\tvar root: Dictionary = parsed
\tvar width: int = int(root.get("width", 0))
\tvar height: int = int(root.get("height", 0))
\tvar hearts: int = int(root.get("hearts", GameConfig.DEFAULT_HEARTS))
\tif width <= 0 or height <= 0:
\t\tpush_error("LevelLoader: invalid board size in %s" % path)
\t\treturn null

\tvar raw_arrows: Variant = root.get("arrows", [])
\tif not (raw_arrows is Array):
\t\tpush_error("LevelLoader: 'arrows' is not an Array in %s" % path)
\t\treturn null

\tvar arrow_entries: Array = raw_arrows
\tvar arrows: Array[ArrowData] = []
\tfor raw_entry: Variant in arrow_entries:
\t\tvar arrow: ArrowData = _parse_arrow(raw_entry)
\t\tif arrow != null:
\t\t\tarrows.append(arrow)

\treturn LevelData.new(level_number, width, height, hearts, arrows)


static func _parse_arrow(raw_entry: Variant) -> ArrowData:
\tif not (raw_entry is Dictionary):
\t\treturn null

\tvar entry: Dictionary = raw_entry
\tvar raw_dir: Variant = entry.get("dir", [])
\tvar raw_cells: Variant = entry.get("cells", [])
\tif not (raw_dir is Array) or not (raw_cells is Array):
\t\treturn null

\tvar dir_arr: Array = raw_dir
\tvar cells_arr: Array = raw_cells
\tif dir_arr.size() != 2 or cells_arr.size() < 2:
\t\treturn null

\tvar arrow_id: int = int(entry.get("id", -1))
\tvar direction: Vector2i = Vector2i(int(dir_arr[0]), int(dir_arr[1]))
\tvar cells: Array[Vector2i] = []
\tfor raw_pt: Variant in cells_arr:
\t\tif raw_pt is Array:
\t\t\tvar pt: Array = raw_pt
\t\t\tif pt.size() == 2:
\t\t\t\tcells.append(Vector2i(int(pt[0]), int(pt[1])))

\tif cells.size() < 2:
\t\treturn null
\treturn ArrowData.new(arrow_id, direction, cells)
""",
    "src/features/arrow/arrow_view.gd": """class_name ArrowView
extends Node2D

var arrow_id: int = -1
var cells: Array[Vector2i] = []
var direction: Vector2i = Vector2i.ZERO
var cell_size: float = 80.0
var is_busy: bool = false
var is_escaping: bool = false

var _line: Line2D = null
var _head: Polygon2D = null
var _base_color: Color = Color.BLACK
var _track_grid: Array[Vector2] = []
var _seg_len: float = 0.0
var _tween: Tween = null


func setup(
\tdata: ArrowData,
\tp_cell_size: float,
\tgrid_w: int,
\tgrid_h: int,
\tcolor: Color
) -> void:
\tarrow_id = data.id
\tcells.assign(data.cells)
\tdirection = data.direction
\tcell_size = p_cell_size
\t_base_color = color
\t_seg_len = float(data.get_segment_length())

\t_build_track(grid_w, grid_h)
\t_build_visuals()
\t_apply_offset(0.0)


func play_escape(max_travel: float) -> void:
\tis_escaping = true
\tis_busy = true
\t_kill_tween()

\tvar duration: float = clampf(
\t\tmax_travel * GameConfig.ESCAPE_STEP_DURATION,
\t\tGameConfig.ESCAPE_MIN_DURATION,
\t\tGameConfig.ESCAPE_MAX_DURATION
\t)
\t_tween = create_tween()
\t_tween.set_trans(Tween.TRANS_SINE)
\t_tween.set_ease(Tween.EASE_IN)
\t_tween.tween_method(_apply_offset, 0.0, max_travel, duration)
\t_tween.tween_callback(queue_free)


func play_bump(bump_cells: float = GameConfig.BUMP_DISTANCE_CELLS) -> void:
\tif is_busy:
\t\treturn
\tis_busy = true
\t_kill_tween()
\t_set_color(GameConfig.ERROR_COLOR)

\t_tween = create_tween()
\tvar tw_out: MethodTweener = _tween.tween_method(
\t\t_apply_offset, 0.0, bump_cells, GameConfig.BUMP_OUT_DURATION
\t)
\ttw_out.set_trans(Tween.TRANS_QUAD)
\ttw_out.set_ease(Tween.EASE_OUT)
\tvar tw_back: MethodTweener = _tween.tween_method(
\t\t_apply_offset, bump_cells, 0.0, GameConfig.BUMP_BACK_DURATION
\t)
\ttw_back.set_trans(Tween.TRANS_QUAD)
\ttw_back.set_ease(Tween.EASE_IN)
\t_tween.tween_callback(_on_bump_finished)


func _build_track(grid_w: int, grid_h: int) -> void:
\t_track_grid.clear()
\tfor cell: Vector2i in cells:
\t\t_track_grid.append(Vector2(cell) + Vector2(0.5, 0.5))

\tvar ext_steps: int = maxi(grid_w, grid_h) + int(_seg_len) + 4
\tvar tail_end: Vector2 = _track_grid[_track_grid.size() - 1]
\tfor i: int in range(1, ext_steps + 1):
\t\t_track_grid.append(tail_end + Vector2(direction) * float(i))


func _build_visuals() -> void:
\t_line = Line2D.new()
\t_line.width = cell_size * GameConfig.LINE_WIDTH_RATIO
\t_line.default_color = _base_color
\t_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
\t_line.end_cap_mode = Line2D.LINE_CAP_ROUND
\t_line.joint_mode = Line2D.LINE_JOINT_ROUND
\t_line.antialiased = true
\tadd_child(_line)

\t_head = Polygon2D.new()
\t_head.color = _base_color
\t_head.polygon = PackedVector2Array([
\t\tVector2(cell_size * 0.34, 0.0),
\t\tVector2(-cell_size * 0.20, -cell_size * 0.26),
\t\tVector2(-cell_size * 0.20, cell_size * 0.26),
\t])
\tadd_child(_head)


func _sample_grid(distance: float) -> Vector2:
\tvar max_d: float = float(_track_grid.size() - 1)
\tvar clamped: float = clampf(distance, 0.0, max_d)
\tvar idx: int = int(floor(clamped))
\tif idx >= _track_grid.size() - 1:
\t\treturn _track_grid[_track_grid.size() - 1]
\treturn _track_grid[idx].lerp(_track_grid[idx + 1], clamped - float(idx))


func _apply_offset(offset: float) -> void:
\tvar s_start: float = offset
\tvar s_end: float = offset + _seg_len

\tvar pts: PackedVector2Array = PackedVector2Array()
\tpts.append(_sample_grid(s_start) * cell_size)

\tvar first_mid: int = int(floor(s_start)) + 1
\tvar last_mid: int = int(ceil(s_end))
\tfor i: int in range(first_mid, last_mid):
\t\tif i > 0 and i < _track_grid.size():
\t\t\tpts.append(_track_grid[i] * cell_size)

\tpts.append(_sample_grid(s_end) * cell_size)
\t_line.points = pts

\tvar tip_g: Vector2 = _sample_grid(s_end)
\tvar prev_g: Vector2 = _sample_grid(maxf(0.0, s_end - 0.15))
\tvar tangent: Vector2 = tip_g - prev_g
\tif tangent.length_squared() < 0.0001:
\t\ttangent = Vector2(direction)
\t_head.position = tip_g * cell_size
\t_head.rotation = tangent.angle()


func _set_color(color: Color) -> void:
\t_line.default_color = color
\t_head.color = color


func _on_bump_finished() -> void:
\t_set_color(_base_color)
\tis_busy = false


func _kill_tween() -> void:
\tif _tween != null and _tween.is_valid():
\t\t_tween.kill()
\t_tween = null
""",
    "src/features/board/board_view.gd": """class_name BoardView
extends Node2D

signal arrow_tapped(arrow_id: int)

var _grid_w: int = 0
var _grid_h: int = 0
var _cell_size: float = 80.0
var _input_enabled: bool = false
var _dots_layer: Node2D = null
var _arrow_views: Dictionary[int, ArrowView] = {}


func _ready() -> void:
\t_dots_layer = Node2D.new()
\t_dots_layer.draw.connect(_draw_dot_grid)
\tadd_child(_dots_layer)


func build_board(level: LevelData, viewport_size: Vector2) -> void:
\tclear_board()
\t_grid_w = level.width
\t_grid_h = level.height
\t_layout(viewport_size)

\tfor i: int in range(level.arrows.size()):
\t\tvar data: ArrowData = level.arrows[i]
\t\tvar view: ArrowView = ArrowView.new()
\t\tadd_child(view)
\t\tvar color: Color = GameConfig.PALETTE[i % GameConfig.PALETTE.size()]
\t\tview.setup(data, _cell_size, _grid_w, _grid_h, color)
\t\t_arrow_views[data.id] = view

\t_dots_layer.queue_redraw()


func clear_board() -> void:
\tfor arrow_id: int in _arrow_views:
\t\tvar view: ArrowView = _arrow_views[arrow_id]
\t\tif is_instance_valid(view):
\t\t\tview.queue_free()
\t_arrow_views.clear()


func set_input_enabled(enabled: bool) -> void:
\t_input_enabled = enabled


func is_arrow_busy(arrow_id: int) -> bool:
\tif not _arrow_views.has(arrow_id):
\t\treturn true
\treturn _arrow_views[arrow_id].is_busy


func play_arrow_escape(arrow_id: int) -> void:
\tif not _arrow_views.has(arrow_id):
\t\treturn
\tvar view: ArrowView = _arrow_views[arrow_id]
\t_arrow_views.erase(arrow_id)
\tvar travel: float = float(maxi(_grid_w, _grid_h)) + float(view.cells.size()) + 1.5
\tview.play_escape(travel)


func play_arrow_bump(arrow_id: int) -> void:
\tif not _arrow_views.has(arrow_id):
\t\treturn
\t_arrow_views[arrow_id].play_bump(GameConfig.BUMP_DISTANCE_CELLS)


func _unhandled_input(event: InputEvent) -> void:
\tif not _input_enabled:
\t\treturn
\tif event is InputEventMouseButton:
\t\tvar mouse_event: InputEventMouseButton = event
\t\tif mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
\t\t\tvar world_pos: Vector2 = get_canvas_transform().affine_inverse() * mouse_event.position
\t\t\tvar arrow_id: int = _pick_arrow_at(world_pos)
\t\t\tif arrow_id != -1:
\t\t\t\tarrow_tapped.emit(arrow_id)


func _layout(viewport_size: Vector2) -> void:
\tvar usable_w: float = viewport_size.x - GameConfig.BOARD_MARGIN_X
\tvar usable_h: float = viewport_size.y - (GameConfig.BOARD_TOP_INSET + GameConfig.BOARD_BOTTOM_INSET)
\t_cell_size = floorf(minf(usable_w / float(_grid_w), usable_h / float(_grid_h)))
\tposition = Vector2(
\t\t(viewport_size.x - float(_grid_w) * _cell_size) * 0.5,
\t\tGameConfig.BOARD_TOP_INSET + (usable_h - float(_grid_h) * _cell_size) * 0.5
\t)


func _draw_dot_grid() -> void:
\tvar radius: float = _cell_size * GameConfig.DOT_RADIUS_RATIO
\tfor y: int in range(_grid_h):
\t\tfor x: int in range(_grid_w):
\t\t\tvar center: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) * _cell_size
\t\t\t_dots_layer.draw_circle(center, radius, GameConfig.DOT_COLOR)


func _pick_arrow_at(world_pos: Vector2) -> int:
\tvar grid_pos: Vector2 = to_local(world_pos) / _cell_size
\tif (
\t\tgrid_pos.x < -0.5
\t\tor grid_pos.y < -0.5
\t\tor grid_pos.x > float(_grid_w) + 0.5
\t\tor grid_pos.y > float(_grid_h) + 0.5
\t):
\t\treturn -1

\tvar tapped_cell: Vector2i = Vector2i(int(floor(grid_pos.x)), int(floor(grid_pos.y)))

\tfor arrow_id: int in _arrow_views:
\t\tvar view: ArrowView = _arrow_views[arrow_id]
\t\tif not view.is_escaping and view.cells.has(tapped_cell):
\t\t\treturn arrow_id

\tvar best_id: int = -1
\tvar best_dist: float = GameConfig.TAP_TOLERANCE_CELLS
\tfor arrow_id: int in _arrow_views:
\t\tvar view: ArrowView = _arrow_views[arrow_id]
\t\tif view.is_escaping:
\t\t\tcontinue
\t\tfor i: int in range(view.cells.size() - 1):
\t\t\tvar seg_a: Vector2 = Vector2(view.cells[i]) + Vector2(0.5, 0.5)
\t\t\tvar seg_b: Vector2 = Vector2(view.cells[i + 1]) + Vector2(0.5, 0.5)
\t\t\tvar closest: Vector2 = Geometry2D.get_closest_point_to_segment(grid_pos, seg_a, seg_b)
\t\t\tvar dist: float = grid_pos.distance_to(closest)
\t\t\tif dist < best_dist:
\t\t\t\tbest_dist = dist
\t\t\t\tbest_id = arrow_id
\treturn best_id
""",
    "src/features/game/game_controller.gd": """class_name GameController
extends Node2D

enum PopupAction {
\tNONE,
\tNEXT_LEVEL,
\tRETRY_LEVEL,
\tREPLAY_FROM_START,
}

@onready var _board_view: BoardView = %BoardRoot as BoardView
@onready var _level_label: Label = %LevelLabel as Label
@onready var _hearts_label: Label = %HeartsLabel as Label
@onready var _result_popup: ColorRect = %ResultPopup as ColorRect
@onready var _status_label: Label = %StatusLabel as Label
@onready var _action_button: Button = %ActionButton as Button

var _board_state: BoardState = BoardState.new()
var _current_level: int = 1
var _hearts: int = GameConfig.DEFAULT_HEARTS
var _pending_action: PopupAction = PopupAction.NONE


func _ready() -> void:
\t_board_view.arrow_tapped.connect(_on_arrow_tapped)
\t_action_button.pressed.connect(_on_action_button_pressed)
\t_load_level(_current_level)


func _load_level(level_number: int) -> void:
\t_current_level = level_number
\t_hide_popup()

\tif not LevelLoader.level_exists(level_number):
\t\t_board_view.set_input_enabled(false)
\t\t_board_view.clear_board()
\t\t_show_popup(
\t\t\tGameConfig.TEXT_ALL_CLEARED,
\t\t\tGameConfig.TEXT_BTN_REPLAY,
\t\t\tPopupAction.REPLAY_FROM_START
\t\t)
\t\treturn

\tvar level: LevelData = LevelLoader.load_level(level_number)
\tif level == null:
\t\t_board_view.set_input_enabled(false)
\t\tpush_error("GameController: failed to load level %d" % level_number)
\t\treturn

\t_hearts = level.hearts
\t_board_state.load_level(level)
\t_board_view.build_board(level, get_viewport_rect().size)
\t_board_view.set_input_enabled(true)
\t_update_hud()


func _on_arrow_tapped(arrow_id: int) -> void:
\tif _board_view.is_arrow_busy(arrow_id):
\t\treturn

\tif _board_state.try_remove_arrow(arrow_id):
\t\t_board_view.play_arrow_escape(arrow_id)
\t\tInput.vibrate_handheld(GameConfig.HAPTIC_ESCAPE_MS)
\t\tif _board_state.is_cleared():
\t\t\t_handle_level_cleared()
\telse:
\t\t_board_view.play_arrow_bump(arrow_id)
\t\t_hearts = maxi(0, _hearts - 1)
\t\t_update_hud()
\t\tInput.vibrate_handheld(GameConfig.HAPTIC_BLOCKED_MS)
\t\tif _hearts <= 0:
\t\t\t_handle_game_over()


func _handle_level_cleared() -> void:
\t_board_view.set_input_enabled(false)
\tawait get_tree().create_timer(GameConfig.LEVEL_CLEAR_DELAY).timeout
\t_show_popup(
\t\tGameConfig.TEXT_CLEARED_FMT % _current_level,
\t\tGameConfig.TEXT_BTN_NEXT,
\t\tPopupAction.NEXT_LEVEL
\t)


func _handle_game_over() -> void:
\t_board_view.set_input_enabled(false)
\tawait get_tree().create_timer(GameConfig.GAME_OVER_DELAY).timeout
\t_show_popup(
\t\tGameConfig.TEXT_OUT_OF_HEARTS,
\t\tGameConfig.TEXT_BTN_RETRY,
\t\tPopupAction.RETRY_LEVEL
\t)


func _update_hud() -> void:
\t_level_label.text = GameConfig.TEXT_LEVEL_FMT % _current_level
\tvar heart_unit: String = GameConfig.HEART_GLYPH + " "
\t_hearts_label.text = heart_unit.repeat(_hearts).strip_edges()


func _show_popup(message: String, button_text: String, action: PopupAction) -> void:
\t_pending_action = action
\t_status_label.text = message
\t_action_button.text = button_text
\t_result_popup.visible = true


func _hide_popup() -> void:
\t_pending_action = PopupAction.NONE
\t_result_popup.visible = false


func _on_action_button_pressed() -> void:
\tmatch _pending_action:
\t\tPopupAction.NEXT_LEVEL:
\t\t\t_load_level(_current_level + 1)
\t\tPopupAction.RETRY_LEVEL:
\t\t\t_load_level(_current_level)
\t\tPopupAction.REPLAY_FROM_START:
\t\t\t_load_level(1)
\t\tPopupAction.NONE:
\t\t\tpass
""",
    "tools/generate_levels.py": r'''# Offline reverse-placement level generator for ArrowEscape.
# Generates verified solvable levels into data/levels/level_001.json ... level_020.json.

from __future__ import annotations

import json
import random
from pathlib import Path

DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]


def escape_ray(head: tuple[int, int], d: tuple[int, int], w: int, h: int) -> set[tuple[int, int]]:
    ray: set[tuple[int, int]] = set()
    x, y = head[0] + d[0], head[1] + d[1]
    while 0 <= x < w and 0 <= y < h:
        ray.add((x, y))
        x += d[0]
        y += d[1]
    return ray


def build_candidate(
    w: int, h: int, occupied: set[tuple[int, int]], max_len: int, rng: random.Random
) -> tuple[list[tuple[int, int]], tuple[int, int], set[tuple[int, int]]] | None:
    head = (rng.randrange(w), rng.randrange(h))
    if head in occupied:
        return None

    d = rng.choice(DIRS)
    ray = escape_ray(head, d, w, h)
    if ray & occupied:
        return None

    neck = (head[0] - d[0], head[1] - d[1])
    if not (0 <= neck[0] < w and 0 <= neck[1] < h) or neck in occupied:
        return None

    walk = [head, neck]
    target_len = rng.randint(2, max_len)
    for _ in range(target_len - 2):
        curr = walk[-1]
        prev = walk[-2]
        blocked = occupied | ray | set(walk)

        options = [
            (curr[0] + ox, curr[1] + oy)
            for ox, oy in DIRS
            if 0 <= curr[0] + ox < w
            and 0 <= curr[1] + oy < h
            and (curr[0] + ox, curr[1] + oy) not in blocked
        ]
        if not options:
            break

        straight = (curr[0] + (curr[0] - prev[0]), curr[1] + (curr[1] - prev[1]))
        if straight in options and rng.random() < 0.55:
            nxt = straight
        else:
            nxt = rng.choice(options)
        walk.append(nxt)

    walk.reverse()
    return walk, d, ray


def verify_solvable(w: int, h: int, arrows: list[dict]) -> tuple[bool, int]:
    remaining = list(arrows)
    occ = {tuple(c) for a in remaining for c in a["cells"]}
    initial_free = 0
    first_pass = True

    while remaining:
        removable = []
        for a in remaining:
            head = tuple(a["cells"][-1])
            d = tuple(a["dir"])
            if not (escape_ray(head, d, w, h) & occ):
                removable.append(a)
        if first_pass:
            initial_free = len(removable)
            first_pass = False
        if not removable:
            return False, initial_free
        for a in removable:
            remaining.remove(a)
            for c in a["cells"]:
                occ.discard(tuple(c))
    return True, initial_free


def generate_level(level_num: int, w: int, h: int, max_len: int, seed: int) -> dict:
    rng = random.Random(seed)
    occupied: set[tuple[int, int]] = set()
    existing_rays: list[set[tuple[int, int]]] = []
    arrows: list[dict] = []

    target_fill = int(w * h * 0.78)
    stall = 0

    while len(occupied) < target_fill and stall < 60:
        best = None
        best_score = -1

        for _ in range(25):
            cand = build_candidate(w, h, occupied, max_len, rng)
            if cand is None:
                continue
            cells, d, ray = cand
            cell_set = set(cells)
            block_score = sum(1 for r in existing_rays if cell_set & r)
            score = block_score * 3 + len(cells)
            if score > best_score:
                best_score = score
                best = (cells, d, ray)

        if best is None:
            stall += 1
            continue

        stall = 0
        cells, d, ray = best
        arrows.append({
            "id": len(arrows),
            "dir": [d[0], d[1]],
            "cells": [[x, y] for x, y in cells],
        })
        occupied.update(cells)
        existing_rays.append(ray)

    ok, free_start = verify_solvable(w, h, arrows)
    if not ok:
        raise RuntimeError(f"Level {level_num} failed solvability check")

    print(
        f"  Level {level_num:03d} | {w}x{h} | arrows={len(arrows):2d} "
        f"| fill={len(occupied):2d}/{w * h:2d} | open_at_start={free_start}"
    )
    return {
        "level": level_num,
        "width": w,
        "height": h,
        "hearts": 3,
        "arrows": arrows,
    }


def generate_all(project_root: Path, count: int = 20) -> None:
    out_dir = project_root / "data" / "levels"
    out_dir.mkdir(parents=True, exist_ok=True)

    for lvl in range(1, count + 1):
        if lvl <= 3:
            w, h, max_len = 5, 5, 3
        elif lvl <= 8:
            w, h, max_len = 6, 6, 4
        elif lvl <= 14:
            w, h, max_len = 7, 7, 5
        else:
            w, h, max_len = 8, 8, 6

        data = generate_level(lvl, w, h, max_len, seed=1000 + lvl)
        (out_dir / f"level_{lvl:03d}.json").write_text(
            json.dumps(data, indent=2) + "\n", encoding="utf-8", newline="\n"
        )


def main() -> None:
    project_root = Path(__file__).resolve().parent.parent
    generate_all(project_root, count=20)


if __name__ == "__main__":
    main()
''',
}

SCRIPT_ATTACHMENTS = [
    ("Main", "res://src/features/game/game_controller.gd", "script_game_ctrl"),
    ("BoardRoot", "res://src/features/board/board_view.gd", "script_board_view"),
]


def write_source_files(root: Path) -> None:
    for rel_path, content in FILES.items():
        target = root / rel_path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8", newline="\n")
        print(f"[OK] Wrote {rel_path}")


def attach_scripts_to_main_scene(root: Path) -> None:
    scene_path = root / "src" / "features" / "game" / "main.tscn"
    if not scene_path.exists():
        print("[WARN] src/features/game/main.tscn not found; attach scripts manually in Godot.")
        return

    lines = scene_path.read_text(encoding="utf-8").splitlines()
    full_text = "\n".join(lines)

    ext_res_lines: list[str] = []
    node_to_ext_id: dict[str, str] = {}

    for node_name, res_path, default_id in SCRIPT_ATTACHMENTS:
        existing = re.search(
            rf'^\[ext_resource[^\]]*path="{re.escape(res_path)}"[^\]]*id="([^"]+)"',
            full_text,
            flags=re.MULTILINE,
        )
        if existing:
            node_to_ext_id[node_name] = existing.group(1)
        else:
            ext_res_lines.append(
                f'[ext_resource type="Script" path="{res_path}" id="{default_id}"]'
            )
            node_to_ext_id[node_name] = default_id

    if ext_res_lines:
        insert_idx = 1
        while insert_idx < len(lines) and lines[insert_idx].strip() == "":
            insert_idx += 1
        lines[insert_idx:insert_idx] = ext_res_lines + [""]

    node_header_re = re.compile(r'^\[node\s+name="([^"]+)"')
    out: list[str] = []
    i = 0
    attached: list[str] = []

    while i < len(lines):
        line = lines[i]
        match = node_header_re.match(line)
        if not match or match.group(1) not in node_to_ext_id:
            out.append(line)
            i += 1
            continue

        node_name = match.group(1)
        ext_id = node_to_ext_id[node_name]
        block = [line]
        i += 1
        while i < len(lines) and not lines[i].startswith("["):
            block.append(lines[i])
            i += 1

        script_line = f'script = ExtResource("{ext_id}")'
        replaced = False
        for idx in range(1, len(block)):
            if block[idx].strip().startswith("script ="):
                block[idx] = script_line
                replaced = True
                break
        if not replaced:
            block.insert(1, script_line)

        attached.append(node_name)
        out.extend(block)

    ext_count = sum(1 for ln in out if ln.startswith("[ext_resource "))
    sub_count = sum(1 for ln in out if ln.startswith("[sub_resource "))
    load_steps = ext_count + sub_count + 1

    if out and out[0].startswith("[gd_scene "):
        if "load_steps=" in out[0]:
            out[0] = re.sub(r"load_steps=\d+", f"load_steps={load_steps}", out[0])
        else:
            out[0] = out[0].replace("[gd_scene ", f"[gd_scene load_steps={load_steps} ", 1)

    scene_path.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
    print(f"[OK] Attached scripts in main.tscn to: {', '.join(attached)}")


def run_level_generator(root: Path) -> None:
    print("\nGenerating 20 verified solvable levels into data/levels/...")
    sys.path.insert(0, str(root / "tools"))
    import generate_levels  # type: ignore

    generate_levels.generate_all(root, count=20)
    print("[OK] Generated data/levels/level_001.json through level_020.json.")


def tidy_root_setup_script(root: Path) -> None:
    legacy = root / "setup_project.py"
    dest = root / "tools" / "setup_project.py"
    if legacy.exists() and not dest.exists():
        shutil.move(str(legacy), str(dest))
        print("[OK] Moved setup_project.py -> tools/setup_project.py")


def main() -> int:
    root = Path.cwd()
    if not (root / "project.godot").exists():
        print("[ERROR] Run this script from your ArrowEscape root (where project.godot lives).")
        return 1

    write_source_files(root)
    attach_scripts_to_main_scene(root)
    run_level_generator(root)
    tidy_root_setup_script(root)

    print("\nAll done! Reopen ArrowEscape in Godot 4.8 and press F5 to play Level 1–20.")
    return 0


if __name__ == "__main__":
    sys.exit(main())