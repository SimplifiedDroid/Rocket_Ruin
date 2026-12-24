extends SceneTree

const SaveManagerScript = preload("res://src/autoload/save_manager.gd")
const AudioManagerScript = preload("res://src/autoload/audio_manager.gd")

const TEST_SAVE_PATH: String = "user://test_save_2_1.cfg"
const CARDINAL_DIRS: Array[Vector2i] = [
	Vector2i.RIGHT,
	Vector2i.LEFT,
	Vector2i.DOWN,
	Vector2i.UP,
]

var _tests_run: int = 0
var _tests_passed: int = 0
var _tests_failed: int = 0
var _assertions: int = 0
var _current_test_failed: bool = false


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	print("=== Rocket Ruin Headless Test Runner ===")

	_run_test("BoardState: escape rays in all 4 directions", _test_board_state_four_directions)
	_run_test("BoardState: blocked ray & occupancy clearing", _test_board_state_blocked_and_clear)
	_run_test("BoardState: hint empty, deadlock & lowest-ID order", _test_board_state_hint_empty_and_deterministic)
	_run_test("BoardState: hint solves all shipped levels", _test_board_state_hint_solves_all_levels)
	_run_test("LevelLoader: all shipped levels valid & solvable", _test_level_loader_all_levels)
	_run_test("SaveManager: missing & corrupt file fallback", _test_save_manager_fallbacks)
	_run_test("SaveManager: round-trip, best_hearts max & reset", _test_save_manager_round_trip)
	_run_test("BoardView: safe-area viewport inset conversion", _test_safe_area_conversion)
	_run_test("BoardView: multi-touch guard, hint & tap tolerance", _test_board_view_touch_guard_and_ergonomics)
	_run_test("AudioManager: pool size, streak pitch cap, reset & mute", _test_audio_manager)
	_run_test("HeartsView: clamping, active/lost counts & loss animation", _test_hearts_view)
	_run_test("UIStyles & Sparks: StyleBoxFlat tokens and reduced_motion sparks", _test_ui_styles_and_sparks)

	_cleanup_test_save()

	await process_frame
	print(
		"=== Summary: %d/%d tests passed (%d assertions, %d failed) ==="
		% [_tests_passed, _tests_run, _assertions, _tests_failed]
	)
	quit(0 if _tests_failed == 0 else 1)


func _run_test(test_name: String, test_fn: Callable) -> void:
	_tests_run += 1
	_current_test_failed = false
	var before_assertions: int = _assertions
	test_fn.call()
	if _assertions == before_assertions:
		_current_test_failed = true
		printerr("  Assertion failed: test executed zero assertions (possible runtime error)")
	if _current_test_failed:
		_tests_failed += 1
		printerr("[FAIL] %s" % test_name)
	else:
		_tests_passed += 1
		print("[PASS] %s" % test_name)


func _assert_true(condition: bool, message: String) -> void:
	_assertions += 1
	if not condition:
		_current_test_failed = true
		printerr("  Assertion failed: %s" % message)


func _assert_eq_int(actual: int, expected: int, message: String) -> void:
	_assertions += 1
	if actual != expected:
		_current_test_failed = true
		printerr("  Assertion failed (%s): expected %d, got %d" % [message, expected, actual])


func _assert_eq_bool(actual: bool, expected: bool, message: String) -> void:
	_assertions += 1
	if actual != expected:
		_current_test_failed = true
		printerr("  Assertion failed (%s): expected %s, got %s" % [message, str(expected), str(actual)])


func _assert_eq_float(actual: float, expected: float, message: String, eps: float = 0.001) -> void:
	_assertions += 1
	if absf(actual - expected) > eps:
		_current_test_failed = true
		printerr("  Assertion failed (%s): expected %.4f, got %.4f" % [message, expected, actual])


func _test_board_state_four_directions() -> void:
	var clean_arrows: Array[ArrowData] = [
		ArrowData.new(0, Vector2i.RIGHT, [Vector2i(4, 0), Vector2i(5, 0)]),
		ArrowData.new(1, Vector2i.LEFT, [Vector2i(1, 1), Vector2i(0, 1)]),
		ArrowData.new(2, Vector2i.DOWN, [Vector2i(2, 4), Vector2i(2, 5)]),
		ArrowData.new(3, Vector2i.UP, [Vector2i(3, 1), Vector2i(3, 0)]),
	]
	var level: LevelData = LevelData.new(1, 6, 6, 3, clean_arrows)
	var board: BoardState = BoardState.new()
	board.load_level(level)

	_assert_eq_bool(board.is_cleared(), false, "board should not start cleared")
	for aid: int in range(4):
		_assert_eq_bool(board.can_arrow_escape(aid), true, "arrow %d should escape" % aid)

	for aid: int in range(4):
		_assert_eq_bool(board.try_remove_arrow(aid), true, "arrow %d removal should succeed" % aid)
		_assert_eq_bool(board.has_arrow(aid), false, "arrow %d should be removed" % aid)

	_assert_eq_bool(board.is_cleared(), true, "board should be cleared after removing all 4 arrows")


func _test_board_state_blocked_and_clear() -> void:
	var arrows: Array[ArrowData] = [
		ArrowData.new(10, Vector2i.RIGHT, [Vector2i(1, 2), Vector2i(2, 2)]),
		ArrowData.new(20, Vector2i.UP, [Vector2i(4, 2), Vector2i(4, 1)]),
	]
	var level: LevelData = LevelData.new(1, 5, 5, 3, arrows)
	var board: BoardState = BoardState.new()
	board.load_level(level)

	_assert_eq_bool(board.can_arrow_escape(10), false, "arrow 10 should be blocked by arrow 20")
	_assert_eq_bool(board.try_remove_arrow(10), false, "blocked arrow 10 must not be removed")
	_assert_eq_bool(board.has_arrow(10), true, "blocked arrow 10 must remain on board")
	_assert_eq_bool(board.is_cleared(), false, "board must not be cleared")

	_assert_eq_bool(board.can_arrow_escape(20), true, "arrow 20 ray UP should be clear")
	_assert_eq_bool(board.try_remove_arrow(20), true, "arrow 20 removal should succeed")
	_assert_eq_bool(board.has_arrow(20), false, "arrow 20 should no longer exist")

	_assert_eq_bool(
		board.can_arrow_escape(10),
		true,
		"arrow 10 should escape after blocker occupancy cleared"
	)
	_assert_eq_bool(board.try_remove_arrow(10), true, "arrow 10 removal should now succeed")
	_assert_eq_bool(board.is_cleared(), true, "board should be cleared")

	_assert_eq_bool(board.can_arrow_escape(-999), false, "unknown arrow cannot escape")
	_assert_eq_bool(board.try_remove_arrow(-999), false, "unknown arrow cannot be removed")
	_assert_true(board.get_arrow(-999) == null, "unknown arrow returns null")


func _test_board_state_hint_empty_and_deterministic() -> void:
	var empty_board: BoardState = BoardState.new()
	_assert_eq_int(
		empty_board.get_hint_arrow_id(),
		BoardState.EMPTY_CELL,
		"unloaded board hint returns -1"
	)

	var zero_level: LevelData = LevelData.new(1, 5, 5, 3, [])
	empty_board.load_level(zero_level)
	_assert_eq_int(
		empty_board.get_hint_arrow_id(),
		BoardState.EMPTY_CELL,
		"empty level hint returns -1"
	)

	var deadlock_arrows: Array[ArrowData] = [
		ArrowData.new(1, Vector2i.RIGHT, [Vector2i(0, 2), Vector2i(1, 2)]),
		ArrowData.new(2, Vector2i.LEFT, [Vector2i(4, 2), Vector2i(3, 2)]),
	]
	var deadlock_board: BoardState = BoardState.new()
	deadlock_board.load_level(LevelData.new(1, 5, 5, 3, deadlock_arrows))
	_assert_eq_int(
		deadlock_board.get_hint_arrow_id(),
		BoardState.EMPTY_CELL,
		"deadlocked board hint returns -1"
	)

	# Insert out of ID order: 15 is blocked by 7, while both 7 and 3 can escape.
	var unordered_arrows: Array[ArrowData] = [
		ArrowData.new(15, Vector2i.RIGHT, [Vector2i(0, 1), Vector2i(1, 1)]),
		ArrowData.new(7, Vector2i.UP, [Vector2i(3, 2), Vector2i(3, 1)]),
		ArrowData.new(3, Vector2i.LEFT, [Vector2i(2, 4), Vector2i(1, 4)]),
	]
	var board: BoardState = BoardState.new()
	board.load_level(LevelData.new(1, 5, 5, 3, unordered_arrows))

	_assert_eq_int(board.get_hint_arrow_id(), 3, "hint returns lowest escapable ID (3)")
	_assert_eq_bool(board.try_remove_arrow(3), true, "remove lowest hinted arrow 3")
	_assert_eq_int(board.get_hint_arrow_id(), 7, "next hint returns escapable ID 7")
	_assert_eq_bool(board.try_remove_arrow(7), true, "remove hinted arrow 7")
	_assert_eq_int(board.get_hint_arrow_id(), 15, "unblocked arrow 15 becomes hinted")
	_assert_eq_bool(board.try_remove_arrow(15), true, "remove final hinted arrow 15")
	_assert_eq_bool(board.is_cleared(), true, "board cleared after hinted removals")
	_assert_eq_int(
		board.get_hint_arrow_id(),
		BoardState.EMPTY_CELL,
		"cleared board hint returns -1"
	)


func _test_board_state_hint_solves_all_levels() -> void:
	var max_level: int = LevelLoader.get_max_level()
	_assert_true(max_level >= 20, "expected >= 20 levels for hint walk, found %d" % max_level)

	for lvl_num: int in range(1, max_level + 1):
		var level: LevelData = LevelLoader.load_level(lvl_num)
		_assert_true(level != null, "hint test level %d must load" % lvl_num)
		if level == null:
			continue

		var board: BoardState = BoardState.new()
		board.load_level(level)
		var steps: int = 0
		var max_steps: int = level.arrows.size()
		while not board.is_cleared() and steps <= max_steps:
			var hint_id: int = board.get_hint_arrow_id()
			_assert_true(
				hint_id != BoardState.EMPTY_CELL,
				"level %d step %d hint must not be -1 before clear" % [lvl_num, steps]
			)
			if hint_id == BoardState.EMPTY_CELL:
				break
			_assert_eq_bool(
				board.can_arrow_escape(hint_id),
				true,
				"level %d hinted arrow %d must be escapable" % [lvl_num, hint_id]
			)
			_assert_eq_bool(
				board.try_remove_arrow(hint_id),
				true,
				"level %d hinted arrow %d must remove cleanly" % [lvl_num, hint_id]
			)
			steps += 1

		_assert_eq_bool(
			board.is_cleared(),
			true,
			"level %d must clear completely via hints" % lvl_num
		)
		_assert_eq_int(
			board.get_hint_arrow_id(),
			BoardState.EMPTY_CELL,
			"level %d cleared hint must return -1" % lvl_num
		)


func _test_level_loader_all_levels() -> void:
	var dir: DirAccess = DirAccess.open("res://data/levels")
	_assert_true(dir != null, "res://data/levels directory must be readable")
	if dir == null:
		return

	var json_files: Array[String] = []
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir() and file_name.begins_with("level_") and file_name.ends_with(".json"):
			json_files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()

	var max_level: int = LevelLoader.get_max_level()
	_assert_true(max_level >= 20, "expected at least 20 sequential levels, found %d" % max_level)
	_assert_eq_int(max_level, json_files.size(), "sequential level count must match JSON file count")

	for lvl_num: int in range(1, max_level + 1):
		_assert_eq_bool(LevelLoader.level_exists(lvl_num), true, "level %d must exist" % lvl_num)
		var level: LevelData = LevelLoader.load_level(lvl_num)
		_assert_true(level != null, "level %d must parse cleanly" % lvl_num)
		if level == null:
			continue

		_assert_true(level.width >= 5 and level.height >= 5, "level %d dimensions >= 5" % lvl_num)
		_assert_true(level.hearts >= 1, "level %d hearts >= 1" % lvl_num)
		_assert_true(not level.arrows.is_empty(), "level %d must contain arrows" % lvl_num)

		var seen_ids: Dictionary[int, bool] = {}
		var occupied: Dictionary[Vector2i, int] = {}
		for arrow: ArrowData in level.arrows:
			_assert_true(
				not seen_ids.has(arrow.id),
				"level %d duplicate arrow id %d" % [lvl_num, arrow.id]
			)
			seen_ids[arrow.id] = true
			_assert_true(
				CARDINAL_DIRS.has(arrow.direction),
				"level %d arrow %d invalid direction %s" % [lvl_num, arrow.id, str(arrow.direction)]
			)
			_assert_true(
				arrow.cells.size() >= 2,
				"level %d arrow %d must have >= 2 cells" % [lvl_num, arrow.id]
			)
			for i: int in range(arrow.cells.size()):
				var cell: Vector2i = arrow.cells[i]
				_assert_true(
					cell.x >= 0 and cell.y >= 0 and cell.x < level.width and cell.y < level.height,
					"level %d arrow %d cell %s out of bounds" % [lvl_num, arrow.id, str(cell)]
				)
				_assert_true(
					not occupied.has(cell),
					"level %d overlapping cell %s" % [lvl_num, str(cell)]
				)
				occupied[cell] = arrow.id
				if i > 0:
					var prev: Vector2i = arrow.cells[i - 1]
					var manhattan: int = absi(cell.x - prev.x) + absi(cell.y - prev.y)
					_assert_eq_int(
						manhattan,
						1,
						"level %d arrow %d non-adjacent cells" % [lvl_num, arrow.id]
					)

		var board: BoardState = BoardState.new()
		board.load_level(level)
		var remaining_ids: Array[int] = []
		for arrow: ArrowData in level.arrows:
			remaining_ids.append(arrow.id)

		while not remaining_ids.is_empty():
			var removed_any: bool = false
			for idx: int in range(remaining_ids.size() - 1, -1, -1):
				var aid: int = remaining_ids[idx]
				if board.try_remove_arrow(aid):
					remaining_ids.remove_at(idx)
					removed_any = true
			if not removed_any:
				break

		_assert_eq_bool(
			board.is_cleared(),
			true,
			"level %d must be deterministically solvable (%d stuck)" % [lvl_num, remaining_ids.size()]
		)


func _test_save_manager_fallbacks() -> void:
	_cleanup_test_save()

	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_int(mgr.schema_version, 1, "default schema_version")
	_assert_eq_int(mgr.current_level, 1, "default current_level")
	_assert_eq_int(mgr.highest_unlocked_level, 1, "default highest_unlocked_level")
	_assert_eq_int(mgr.get_best_hearts(1), 0, "default best_hearts for level 1")
	_assert_eq_bool(mgr.sound_enabled, true, "default sound_enabled")
	_assert_eq_bool(mgr.haptics_enabled, true, "default haptics_enabled")
	_assert_eq_bool(mgr.reduced_motion, false, "default reduced_motion")
	mgr.free()

	var corrupt_file: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	_assert_true(corrupt_file != null, "must be able to write corrupt test save file")
	if corrupt_file != null:
		corrupt_file.store_string("this is not valid config syntax [[[\n= broken")
		corrupt_file.close()

	var mgr_corrupt: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr_corrupt.load_save()
	_assert_eq_int(mgr_corrupt.current_level, 1, "corrupt save falls back current_level=1")
	_assert_eq_bool(mgr_corrupt.sound_enabled, true, "corrupt save falls back sound_enabled=true")
	_assert_eq_bool(mgr_corrupt.haptics_enabled, true, "corrupt save falls back haptics_enabled=true")
	mgr_corrupt.free()

	_cleanup_test_save()


func _test_save_manager_round_trip() -> void:
	_cleanup_test_save()

	var writer: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	writer.load_save()

	writer.record_level_clear(1, 2, 2)
	_assert_eq_int(writer.get_best_hearts(1), 2, "best_hearts after 2-heart clear")
	_assert_eq_int(writer.current_level, 2, "current_level advances to 2")
	_assert_eq_int(writer.highest_unlocked_level, 2, "highest_unlocked_level advances to 2")

	writer.record_level_clear(1, 3, 2)
	_assert_eq_int(writer.get_best_hearts(1), 3, "best_hearts upgrades from 2 to 3")

	writer.record_level_clear(1, 1, 2)
	_assert_eq_int(writer.get_best_hearts(1), 3, "best_hearts retains max 3 over lower 1")

	writer.record_level_clear(2, 2, 3)
	writer.set_current_level(4)
	writer.set_sound_enabled(false)
	writer.set_haptics_enabled(false)
	writer.set_reduced_motion(true)
	writer.free()

	_assert_eq_bool(
		FileAccess.file_exists(TEST_SAVE_PATH),
		true,
		"temp save file must exist after saving"
	)

	var reader: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reader.load_save()
	_assert_eq_int(reader.schema_version, 1, "reloaded schema_version")
	_assert_eq_int(reader.current_level, 4, "reloaded current_level")
	_assert_eq_int(reader.highest_unlocked_level, 4, "reloaded highest_unlocked_level")
	_assert_eq_int(reader.get_best_hearts(1), 3, "reloaded best_hearts level 1")
	_assert_eq_int(reader.get_best_hearts(2), 2, "reloaded best_hearts level 2")
	_assert_eq_bool(reader.sound_enabled, false, "reloaded sound_enabled=false")
	_assert_eq_bool(reader.haptics_enabled, false, "reloaded haptics_enabled=false")
	_assert_eq_bool(reader.reduced_motion, true, "reloaded reduced_motion=true")

	reader.reset_progress()
	reader.free()

	var after_reset: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	after_reset.load_save()
	_assert_eq_int(after_reset.current_level, 1, "reset_progress resets current_level to 1")
	_assert_eq_int(after_reset.highest_unlocked_level, 1, "reset_progress resets highest_unlocked_level")
	_assert_eq_int(after_reset.get_best_hearts(1), 0, "reset_progress clears best_hearts")
	_assert_eq_bool(after_reset.sound_enabled, false, "reset_progress preserves sound_enabled")
	_assert_eq_bool(after_reset.haptics_enabled, false, "reset_progress preserves haptics_enabled")
	_assert_eq_bool(after_reset.reduced_motion, true, "reset_progress preserves reduced_motion")
	after_reset.free()

	_cleanup_test_save()
	_assert_eq_bool(
		FileAccess.file_exists(TEST_SAVE_PATH),
		false,
		"temp save file must be removed in teardown"
	)


func _test_safe_area_conversion() -> void:
	var desktop_insets: Vector4 = BoardView.compute_safe_insets(
		Rect2i(0, 0, 1920, 1020),
		Rect2i(600, 0, 720, 1055),
		Vector2(720.0, 1055.0),
		false
	)
	_assert_eq_float(desktop_insets.x, 0.0, "desktop left inset")
	_assert_eq_float(desktop_insets.y, 0.0, "desktop top inset")
	_assert_eq_float(desktop_insets.z, 0.0, "desktop right inset")
	_assert_eq_float(desktop_insets.w, 0.0, "desktop bottom inset")

	var mobile_insets: Vector4 = BoardView.compute_safe_insets(
		Rect2i(0, 96, 1080, 2232),
		Rect2i(0, 0, 1080, 2400),
		Vector2(720.0, 1600.0),
		true
	)
	_assert_eq_float(mobile_insets.x, 0.0, "mobile left inset")
	_assert_eq_float(mobile_insets.y, 64.0, "mobile top inset")
	_assert_eq_float(mobile_insets.z, 0.0, "mobile right inset")
	_assert_eq_float(mobile_insets.w, 48.0, "mobile bottom inset")

	var headless_insets: Vector4 = BoardView.compute_safe_insets(
		Rect2i(0, 0, 0, 0),
		Rect2i(0, 0, 720, 1280),
		Vector2(720.0, 1280.0),
		false
	)
	_assert_eq_float(headless_insets.y, 0.0, "headless zero safe area")


func _test_board_view_touch_guard_and_ergonomics() -> void:
	var board_view: BoardView = BoardView.new()
	root.add_child(board_view)

	var arrows: Array[ArrowData] = [
		ArrowData.new(0, Vector2i.RIGHT, [Vector2i(1, 2), Vector2i(2, 2)]),
		ArrowData.new(1, Vector2i.LEFT, [Vector2i(2, 3), Vector2i(1, 3)]),
	]
	var level: LevelData = LevelData.new(20, 8, 8, 3, arrows)
	board_view.build_board(level, Vector2(720.0, 1280.0))

	# Exact cell hit priority: inside cell (2, 3) close to (2, 2) still hits arrow 1.
	var near_border_in_b: Vector2 = board_view.to_global(Vector2(2.5, 3.05) * board_view._cell_size)
	_assert_eq_int(
		board_view._pick_arrow_at(near_border_in_b),
		1,
		"exact cell tap prioritizes occupying neighbor arrow"
	)

	# Near-miss into empty cell (2, 1) within TAP_TOLERANCE_CELLS (0.65) hits arrow 0.
	var near_miss_above_a: Vector2 = board_view.to_global(Vector2(2.5, 1.90) * board_view._cell_size)
	_assert_eq_int(
		board_view._pick_arrow_at(near_miss_above_a),
		0,
		"near-miss 0.10 cells outside arrow 0 hits arrow 0"
	)

	# Tap in center of empty cell (2, 1) (1.00 cells from centerline) misses cleanly.
	var empty_center: Vector2 = board_view.to_global(Vector2(2.5, 1.50) * board_view._cell_size)
	_assert_eq_int(
		board_view._pick_arrow_at(empty_center),
		-1,
		"empty cell center tap returns -1"
	)

	# Hint highlight works with both reduced_motion=true and false and clears cleanly.
	board_view.show_hint(0, true)
	board_view.show_hint(1, false)
	board_view.clear_hint()

	# Multi-touch and emulated-mouse guard.
	var tapped_ids: Array[int] = []
	board_view.arrow_tapped.connect(func(aid: int) -> void: tapped_ids.append(aid))
	board_view.set_input_enabled(true)

	var screen_a: Vector2 = board_view.get_canvas_transform() * board_view.to_global(
		Vector2(1.5, 2.5) * board_view._cell_size
	)
	var screen_b: Vector2 = board_view.get_canvas_transform() * board_view.to_global(
		Vector2(1.5, 3.5) * board_view._cell_size
	)

	var touch0_down: InputEventScreenTouch = InputEventScreenTouch.new()
	touch0_down.index = 0
	touch0_down.pressed = true
	touch0_down.position = screen_a
	board_view._unhandled_input(touch0_down)
	_assert_eq_int(tapped_ids.size(), 1, "primary touch emits once")

	var touch1_down: InputEventScreenTouch = InputEventScreenTouch.new()
	touch1_down.index = 1
	touch1_down.pressed = true
	touch1_down.position = screen_b
	board_view._unhandled_input(touch1_down)
	_assert_eq_int(tapped_ids.size(), 1, "secondary simultaneous touch must be ignored")

	var emulated_mouse: InputEventMouseButton = InputEventMouseButton.new()
	emulated_mouse.device = InputEvent.DEVICE_ID_EMULATION
	emulated_mouse.button_index = MOUSE_BUTTON_LEFT
	emulated_mouse.pressed = true
	emulated_mouse.position = screen_b
	board_view._unhandled_input(emulated_mouse)
	_assert_eq_int(tapped_ids.size(), 1, "emulated mouse event must be ignored")

	var touch1_up: InputEventScreenTouch = InputEventScreenTouch.new()
	touch1_up.index = 1
	touch1_up.pressed = false
	touch1_up.position = screen_b
	board_view._unhandled_input(touch1_up)

	var touch2_down: InputEventScreenTouch = InputEventScreenTouch.new()
	touch2_down.index = 2
	touch2_down.pressed = true
	touch2_down.position = screen_b
	board_view._unhandled_input(touch2_down)
	_assert_eq_int(tapped_ids.size(), 1, "secondary release must not clear primary lock")

	var touch0_up: InputEventScreenTouch = InputEventScreenTouch.new()
	touch0_up.index = 0
	touch0_up.pressed = false
	touch0_up.position = screen_a
	board_view._unhandled_input(touch0_up)

	board_view._unhandled_input(touch1_down)
	_assert_eq_int(tapped_ids.size(), 2, "touch works normally after primary finger releases")
	_assert_eq_int(tapped_ids[1], 1, "second sequential tap hits arrow 1")

	board_view.set_input_enabled(false)
	board_view._unhandled_input(touch0_down)
	_assert_eq_int(tapped_ids.size(), 2, "disabled board ignores taps")

	board_view.clear_board()
	root.remove_child(board_view)
	board_view.free()


func _test_audio_manager() -> void:
	_cleanup_test_save()

	var save_mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	save_mgr.load_save()

	var audio: AudioManagerScript = AudioManagerScript.new()
	audio.set_save_manager_for_test(save_mgr)
	root.add_child(audio)

	_assert_eq_int(audio.get_pool_size(), 6, "audio pool initializes 6 AudioStreamPlayers")
	_assert_eq_int(audio.get_streak_count(), 0, "initial streak count is 0")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "initial escape pitch is 1.0")

	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 1, "first escape increments streak to 1")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "first escape pitch is 1.00")

	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 2, "second escape increments streak to 2")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.06, "second escape pitch steps to 1.06")

	audio.play_escape()
	_assert_eq_float(audio.get_current_escape_pitch(), 1.12, "third escape pitch steps to 1.12")

	for _i: int in range(8):
		audio.play_escape()
	_assert_eq_float(audio.get_current_escape_pitch(), 1.36, "escape pitch caps at 1.36")

	audio.play_blocked()
	_assert_eq_int(audio.get_streak_count(), 0, "play_blocked resets streak count")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "play_blocked resets escape pitch")

	audio.play_escape()
	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 2, "streak builds again after blocked")
	audio.set_last_escape_age_ms_for_test(1900)
	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 1, "streak auto-resets after > 1.8s timeout")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "post-timeout escape pitch restarts at 1.0")

	audio.reset_streak()
	_assert_eq_int(audio.get_streak_count(), 0, "reset_streak clears streak")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "reset_streak restores base pitch")

	for child: Node in audio.get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()

	save_mgr.set_sound_enabled(false)
	audio.play_escape()
	audio.play_blocked()
	audio.play_level_clear()
	audio.play_game_over()
	audio.play_ui_click()
	_assert_eq_bool(audio.is_any_playing(), false, "muted AudioManager starts no playback")

	root.remove_child(audio)
	audio.free()
	save_mgr.free()
	_cleanup_test_save()


func _test_hearts_view() -> void:
	_cleanup_test_save()
	var save_mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	save_mgr.load_save()

	var hearts_view: HeartsView = HeartsView.new()
	hearts_view.set_save_manager_for_test(save_mgr)
	# Safe even before entering SceneTree.
	hearts_view.set_hearts(5, 3, false)
	_assert_eq_int(hearts_view.get_current_hearts(), 3, "clamps current above max_hearts")
	_assert_eq_int(hearts_view.get_max_hearts(), 3, "keeps max_hearts 3")
	_assert_eq_int(hearts_view.get_lost_hearts(), 0, "lost hearts is 0 at full health")

	hearts_view.set_hearts(-2, 0, true)
	_assert_eq_int(hearts_view.get_max_hearts(), 1, "clamps max_hearts >= 1")
	_assert_eq_int(hearts_view.get_current_hearts(), 0, "clamps current >= 0")
	_assert_eq_int(hearts_view.get_lost_hearts(), 1, "lost hearts matches max - current")

	root.add_child(hearts_view)
	hearts_view.set_hearts(3, 3, false)
	save_mgr.set_reduced_motion(false)
	hearts_view.set_hearts(2, 3, true)
	_assert_eq_int(hearts_view.get_current_hearts(), 2, "animating loss tracks 2 active hearts")
	_assert_eq_int(hearts_view.get_lost_hearts(), 1, "animating loss tracks 1 lost heart")

	save_mgr.set_reduced_motion(true)
	hearts_view.set_hearts(1, 3, true)
	_assert_eq_int(hearts_view.get_current_hearts(), 1, "reduced_motion loss tracks 1 active heart")
	_assert_eq_int(hearts_view.get_lost_hearts(), 2, "reduced_motion loss tracks 2 lost hearts")

	hearts_view.set_hearts(0, 3, true)
	_assert_eq_int(hearts_view.get_current_hearts(), 0, "zero hearts tracks 0 active")
	_assert_eq_int(hearts_view.get_lost_hearts(), 3, "zero hearts tracks 3 lost")

	root.remove_child(hearts_view)
	hearts_view.free()
	save_mgr.free()
	_cleanup_test_save()


func _test_ui_styles_and_sparks() -> void:
	var card_style: StyleBoxFlat = UIStyles.create_popup_panel_style()
	_assert_true(card_style.bg_color.is_equal_approx(GameConfig.SURFACE_PANEL), "popup card uses SURFACE_PANEL")
	_assert_eq_int(card_style.corner_radius_top_left, 16, "popup card corner radius is 16")

	var btn: Button = Button.new()
	UIStyles.apply_button_style(btn, UIStyles.ButtonVariant.PRIMARY)
	_assert_true(btn.has_theme_stylebox_override(&"normal"), "button has normal style")
	_assert_true(btn.has_theme_stylebox_override(&"hover"), "button has hover style")
	_assert_true(btn.has_theme_stylebox_override(&"pressed"), "button has pressed style")
	_assert_true(btn.has_theme_stylebox_override(&"disabled"), "button has disabled style")
	_assert_true(btn.has_theme_stylebox_override(&"focus"), "button has focus style")
	btn.free()

	var board_view: BoardView = BoardView.new()
	root.add_child(board_view)
	var arrows: Array[ArrowData] = [
		ArrowData.new(0, Vector2i.RIGHT, [Vector2i(1, 0), Vector2i(2, 0)]),
		ArrowData.new(1, Vector2i.LEFT, [Vector2i(2, 2), Vector2i(1, 2)]),
	]
	board_view.build_board(LevelData.new(1, 5, 5, 3, arrows), Vector2(720.0, 1280.0))

	board_view.play_arrow_escape(0, 0)
	var spark_count_motion: int = 0
	for child: Node in board_view.get_children():
		if child is CPUParticles2D and not child.is_queued_for_deletion():
			spark_count_motion += 1
	_assert_eq_int(spark_count_motion, 1, "escape spawns CPUParticles2D sparks when reduced_motion=false")

	board_view.clear_board()
	board_view.build_board(LevelData.new(1, 5, 5, 3, arrows), Vector2(720.0, 1280.0))
	board_view.play_arrow_escape(0, 1)
	var spark_count_reduced: int = 0
	for child: Node in board_view.get_children():
		if child is CPUParticles2D and not child.is_queued_for_deletion():
			spark_count_reduced += 1
	_assert_eq_int(spark_count_reduced, 0, "escape skips CPUParticles2D sparks when reduced_motion=true")

	board_view.clear_board()
	root.remove_child(board_view)
	board_view.queue_free()


func _cleanup_test_save() -> void:
	if FileAccess.file_exists(TEST_SAVE_PATH):
		var abs_path: String = ProjectSettings.globalize_path(TEST_SAVE_PATH)
		DirAccess.remove_absolute(abs_path)
