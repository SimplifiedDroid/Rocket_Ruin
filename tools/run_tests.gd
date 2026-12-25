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
	_run_test("BoardState: bitmasks, void=open-air & non-playable rejection", _test_board_state_bitmask_and_void_open_air)
	_run_test("BoardState: hint empty, deadlock & lowest-ID order", _test_board_state_hint_empty_and_deterministic)
	_run_test("BoardState: hint solves all shipped levels", _test_board_state_hint_solves_all_levels)
	_run_test("BoardShapes: 6 10x10 silhouettes & zero orphans", _test_board_shapes_library)
	_run_test("ShapeMasks: 6 masks >= 40 cells & ring void-passthrough", _test_shape_masks_and_ring_void_passthrough)
	_run_test("LevelGenerator: determinism & 100% solvability (Infinite 1..40 & Shapes)", _test_level_generator_determinism_and_solvability)
	_run_test("LevelLoader: all shipped levels valid & solvable", _test_level_loader_all_levels)
	_run_test("SaveManager: missing & corrupt file fallback", _test_save_manager_fallbacks)
	_run_test("SaveManager: round-trip, best_hearts max & reset", _test_save_manager_round_trip)
	_run_test("SaveManager: shape progress round-trip & reset", _test_save_manager_shape_progress)
	_run_test("BoardView: safe-area viewport inset conversion", _test_safe_area_conversion)
	_run_test("BoardView: multi-touch guard, hint & tap tolerance", _test_board_view_touch_guard_and_ergonomics)
	_run_test("AudioManager: pool size, streak pitch cap, reset & mute", _test_audio_manager)
	_run_test("HeartsView: clamping, active/lost counts & loss animation", _test_hearts_view)
	_run_test("UIStyles & Sparks: StyleBoxFlat tokens and reduced_motion sparks", _test_ui_styles_and_sparks)
	_run_test("HomeView & BoardView: mode switch, 6 shape cards & masked layout", _test_home_view_and_masked_board)
	_run_test("GridPresets: 5 presets & custom validation/clamping (5..64)", _test_grid_presets_and_custom_validation)
	_run_test("SaveManager: sound & vibration toggle persistence + heart-loss-only haptics", _test_save_manager_sound_and_vibration)
	_run_test("LevelGenerator: 9x9..64x64 Grids solvability & generation timing", _test_level_generator_grids_and_benchmark)
	_run_test("LevelGenerator: five-tier distribution, caps & seed variety", _test_level_generator_length_distribution)
	_run_test("BoardView & HomeView: pinch/pan navigation, deadzone & Grids UI validation", _test_board_view_navigation_and_grids_ui)
	_run_test("Goal 4 Integration: AudioManager autoload, HeartsView, EscapeSparksPool & UIStyles", _test_goal4_autoload_and_fx_wiring)
	_run_test("Goal 6: InfiniteProgression tiers, SaveManager migration & per-mode clears", _test_infinite_progression_and_save_migration)
	_run_test("Goal 8: Save corruption resilience, SafeAreaHelper & release hardening", _test_goal8_release_hardening)
	_run_test("Goal 7: Reduced Motion persistence, SafeAreaHelper & 60 FPS config", _test_goal7_reduced_motion_safe_area_and_config)
	_run_test("Goal 9: Serpentine Maze Arrows (length, density, zero self-block & escape speed)", _test_goal9_serpentine_maze_arrows)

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


func _test_board_shapes_library() -> void:
	var shapes: Array[ShapeDefinition] = BoardShapes.get_all_shapes()
	_assert_eq_int(shapes.size(), 6, "BoardShapes provides 6 curated shapes")

	var expected_ids: Array[String] = ["heart", "rocket", "diamond", "cross", "ring", "hourglass"]
	var found_ids: Dictionary[String, bool] = {}
	for shape: ShapeDefinition in shapes:
		found_ids[shape.id] = true
		_assert_eq_int(shape.width, 10, "shape %s width is 10" % shape.id)
		_assert_eq_int(shape.height, 10, "shape %s height is 10" % shape.id)
		_assert_eq_int(shape.shape_mask.size(), 100, "shape %s mask size is 100" % shape.id)
		var playable: int = shape.get_playable_count()
		_assert_true(playable > 0 and playable < 100, "shape %s has both playable and void cells" % shape.id)
		_assert_eq_bool(shape.has_isolated_cells(), false, "shape %s has zero isolated 1-cell orphans" % shape.id)

	for expected_id: String in expected_ids:
		_assert_true(found_ids.has(expected_id), "shape '%s' present in BoardShapes" % expected_id)

	var ring: ShapeDefinition = BoardShapes.get_shape_by_id("ring")
	_assert_true(ring != null, "get_shape_by_id('ring') returns ShapeDefinition")
	if ring != null:
		_assert_eq_bool(ring.is_cell_playable(Vector2i(4, 4)), false, "ring center (4,4) is void")
		_assert_eq_bool(ring.is_cell_playable(Vector2i(5, 5)), false, "ring center (5,5) is void")

	var heart: ShapeDefinition = BoardShapes.get_shape_by_id("heart")
	if heart != null:
		_assert_eq_bool(heart.is_cell_playable(Vector2i(4, 0)), false, "heart notch (4,0) is void")
		_assert_eq_bool(heart.is_cell_playable(Vector2i(5, 0)), false, "heart notch (5,0) is void")

	_assert_true(BoardShapes.get_shape_by_id("nonexistent_shape") == null, "unknown shape returns null")

	var custom: ShapeDefinition = BoardShapes.parse_ascii("mini", "Mini", PackedStringArray([
		"##.#",
		"####",
		".##.",
	]))
	_assert_eq_int(custom.width, 4, "parse_ascii preserves custom width")
	_assert_eq_int(custom.height, 3, "parse_ascii preserves custom height")
	_assert_eq_bool(custom.is_cell_playable(Vector2i(2, 0)), false, "parse_ascii marks '.' as void")
	_assert_eq_bool(custom.is_cell_playable(Vector2i(3, 0)), true, "parse_ascii marks '#' as playable")


func _test_shape_masks_and_ring_void_passthrough() -> void:
	var shapes: Array[Dictionary] = ShapeMasks.get_all_shapes()
	_assert_eq_int(shapes.size(), 6, "ShapeMasks returns 6 shapes")

	var expected_ids: Array[String] = ["heart", "rocket", "diamond", "cross", "ring", "hourglass"]
	for shape_id: String in expected_ids:
		var mask: PackedByteArray = ShapeMasks.get_mask(shape_id)
		_assert_eq_int(mask.size(), 100, "ShapeMasks '%s' has 100 bytes" % shape_id)
		var active: int = ShapeMasks.count_active_cells(mask)
		_assert_true(active >= 40, "ShapeMasks '%s' has >= 40 active cells (%d)" % [shape_id, active])

	var ring_mask: PackedByteArray = ShapeMasks.get_mask("ring")
	_assert_eq_bool(ShapeMasks.is_cell_active(ring_mask, 10, 4, 4), false, "ring center (4,4) is void")
	_assert_eq_bool(ShapeMasks.is_cell_active(ring_mask, 10, 5, 5), false, "ring center (5,5) is void")

	# Void-passthrough raycast: left rim arrow facing RIGHT across empty ring center escapes,
	# and is blocked only when an arrow occupies the opposite rim.
	var clear_ring_arrows: Array[ArrowData] = [
		ArrowData.new(0, Vector2i.RIGHT, [Vector2i(1, 4), Vector2i(2, 4)]),
	]
	var clear_ring_level: LevelData = LevelData.new(1, 10, 10, 3, clear_ring_arrows, ring_mask, "shape", "ring")
	var board: BoardState = BoardState.new()
	board.load_level(clear_ring_level)
	_assert_eq_bool(board.can_arrow_escape(0), true, "arrow escapes across ring void center when opposite rim is empty")

	var blocked_ring_arrows: Array[ArrowData] = [
		ArrowData.new(0, Vector2i.RIGHT, [Vector2i(1, 4), Vector2i(2, 4)]),
		ArrowData.new(1, Vector2i.DOWN, [Vector2i(8, 4), Vector2i(8, 5)]),
	]
	var blocked_ring_level: LevelData = LevelData.new(1, 10, 10, 3, blocked_ring_arrows, ring_mask, "shape", "ring")
	board.load_level(blocked_ring_level)
	_assert_eq_bool(board.can_arrow_escape(0), false, "arrow across ring void center is blocked by opposite rim arrow")
	_assert_eq_bool(board.try_remove_arrow(1), true, "opposite rim arrow escapes downward")
	_assert_eq_bool(board.can_arrow_escape(0), true, "left rim arrow escapes once opposite rim is cleared")


func _test_board_state_bitmask_and_void_open_air() -> void:
	var heart: ShapeDefinition = BoardShapes.get_shape_by_id("heart")
	_assert_true(heart != null, "heart shape exists for bitmask test")
	if heart == null:
		return

	var arrows: Array[ArrowData] = [
		# Left lobe pointing right across void notch (4,0)-(5,0) toward right lobe (6,0)
		ArrowData.new(1, Vector2i.RIGHT, [Vector2i(2, 0), Vector2i(3, 0)]),
		# Right lobe occupying (6,0) and pointing UP to escape off top edge
		ArrowData.new(2, Vector2i.UP, [Vector2i(6, 1), Vector2i(6, 0)]),
		# Invalid arrow sitting on void notch cells (4,0)-(5,0) - must be rejected by load_level
		ArrowData.new(3, Vector2i.UP, [Vector2i(4, 0), Vector2i(5, 0)]),
	]
	var level: LevelData = LevelData.new(1, heart.width, heart.height, 3, arrows, heart.shape_mask, "shape", "heart")
	var board: BoardState = BoardState.new()
	board.load_level(level)

	_assert_eq_bool(board.is_using_bitmasks(), true, "10x10 heart enables PackedInt64Array bitmasks")
	_assert_eq_bool(board.has_arrow(3), false, "load_level rejects arrow placed on void cells")
	_assert_eq_int(board.get_remaining_count(), 2, "only valid playable arrows remain loaded")
	_assert_eq_int(board.get_row_mask(0) & ((1 << 4) | (1 << 5)), 0, "void notch bits stay 0 in row_masks")
	_assert_eq_bool(board.can_arrow_escape(1), false, "left lobe arrow is blocked across void by right lobe arrow")
	_assert_eq_bool(board.can_arrow_escape(2), true, "right lobe arrow pointing UP can escape")
	_assert_eq_bool(board.try_remove_arrow(2), true, "removing right lobe arrow succeeds")
	_assert_eq_bool(board.can_arrow_escape(1), true, "left lobe arrow now escapes across void open air")
	_assert_eq_bool(board.try_remove_arrow(1), true, "removing left lobe arrow succeeds")
	_assert_eq_bool(board.is_cleared(), true, "board is cleared after both lobes escape")

	# Verify linear fallback when grid exceeds 63 cells on an axis
	var wide_arrows: Array[ArrowData] = [
		ArrowData.new(10, Vector2i.RIGHT, [Vector2i(0, 0), Vector2i(1, 0)]),
		ArrowData.new(11, Vector2i.DOWN, [Vector2i(63, 0), Vector2i(63, 1)]),
	]
	var wide_level: LevelData = LevelData.new(1, 64, 2, 3, wide_arrows)
	var wide_board: BoardState = BoardState.new()
	wide_board.load_level(wide_level)
	_assert_eq_bool(wide_board.is_using_bitmasks(), false, "64-wide grid falls back cleanly to linear scan")
	_assert_eq_bool(wide_board.can_arrow_escape(10), false, "linear fallback detects block at x=63")
	_assert_eq_bool(wide_board.try_remove_arrow(11), true, "linear fallback removes blocker at x=63")
	_assert_eq_bool(wide_board.can_arrow_escape(10), true, "linear fallback allows escape after blocker removed")


func _test_level_generator_determinism_and_solvability() -> void:
	var gen_a: LevelGenerator = LevelGenerator.new()
	var gen_b: LevelGenerator = LevelGenerator.new()

	# Determinism check across representative infinite & shape seeds
	for lvl_num: int in [1, 15, 20, 35]:
		var a: LevelData = gen_a.generate_infinite_level(lvl_num)
		var b: LevelData = gen_b.generate_infinite_level(lvl_num)
		_assert_level_equal(a, b, "infinite level %d deterministic" % lvl_num)

	var heart: ShapeDefinition = BoardShapes.get_shape_by_id("heart")
	if heart != null:
		for p_idx: int in [1, 2]:
			var sa: LevelData = gen_a.generate_shape_level(heart, p_idx)
			var sb: LevelData = gen_b.generate_shape_level(heart, p_idx)
			_assert_level_equal(sa, sb, "shape heart #%d deterministic" % p_idx)

	# 100% solvability across Infinite Levels 1..40
	var seen_dims: Dictionary[Vector2i, bool] = {}
	for lvl: int in range(1, 41):
		var level: LevelData = gen_a.generate_infinite_level(lvl)
		seen_dims[Vector2i(level.width, level.height)] = true
		_assert_true(level.width <= 10 and level.height <= 10, "infinite %d dims within 10x10" % lvl)
		_assert_true(level.arrows.size() >= 2, "infinite %d has >= 2 arrows" % lvl)
		_assert_eq_bool(_peel_level_solvable(level), true, "infinite %d is 100%% solvable via hints" % lvl)

	_assert_true(seen_dims.has(Vector2i(5, 5)), "infinite progression includes 5x5")
	_assert_true(seen_dims.has(Vector2i(6, 6)), "infinite progression includes 6x6")
	_assert_true(seen_dims.has(Vector2i(7, 7)), "infinite progression includes 7x7")
	_assert_true(seen_dims.has(Vector2i(8, 8)), "infinite progression includes 8x8")
	_assert_true(seen_dims.has(Vector2i(9, 9)), "infinite progression includes 9x9")

	# 100% solvability & >= 65% coverage across all 6 10x10 shapes x 3 puzzle indices
	for shape: ShapeDefinition in BoardShapes.get_all_shapes():
		var min_cells_required: int = int(floor(float(shape.get_playable_count()) * 0.65))
		for idx: int in range(1, 4):
			var shape_level: LevelData = gen_a.generate_shape_level(shape, idx)
			_assert_eq_int(shape_level.width, 10, "shape %s #%d width 10" % [shape.id, idx])
			_assert_eq_int(shape_level.height, 10, "shape %s #%d height 10" % [shape.id, idx])
			var occupied_cells: int = 0
			for arrow: ArrowData in shape_level.arrows:
				_assert_true(arrow.cells.size() >= 2, "shape %s #%d arrow %d has >= 2 cells" % [shape.id, idx, arrow.id])
				var neck_dir: Vector2i = arrow.cells[arrow.cells.size() - 1] - arrow.cells[arrow.cells.size() - 2]
				_assert_eq_bool(neck_dir == arrow.direction, true, "shape %s #%d arrow %d neck matches dir" % [shape.id, idx, arrow.id])
				for cell: Vector2i in arrow.cells:
					_assert_eq_bool(shape.is_cell_playable(cell), true, "shape %s #%d cell inside mask" % [shape.id, idx])
				occupied_cells += arrow.cells.size()
			_assert_true(
				occupied_cells >= min_cells_required,
				"shape %s #%d coverage %d >= %d" % [shape.id, idx, occupied_cells, min_cells_required]
			)
			_assert_eq_bool(_peel_level_solvable(shape_level), true, "shape %s #%d solvable via hints" % [shape.id, idx])


func _peel_level_solvable(level: LevelData) -> bool:
	var board: BoardState = BoardState.new()
	board.load_level(level)
	if board.get_remaining_count() != level.arrows.size():
		return false
	while not board.is_cleared():
		var hint_id: int = board.get_hint_arrow_id()
		if hint_id == BoardState.EMPTY_CELL:
			return false
		if not board.try_remove_arrow(hint_id):
			return false
	return true


func _assert_level_equal(a: LevelData, b: LevelData, context: String) -> void:
	_assert_eq_int(a.width, b.width, "%s width" % context)
	_assert_eq_int(a.height, b.height, "%s height" % context)
	_assert_eq_int(a.arrows.size(), b.arrows.size(), "%s arrow count" % context)
	if a.arrows.size() != b.arrows.size():
		return
	for i: int in range(a.arrows.size()):
		var aa: ArrowData = a.arrows[i]
		var ab: ArrowData = b.arrows[i]
		_assert_eq_int(aa.id, ab.id, "%s arrow %d id" % [context, i])
		_assert_eq_bool(aa.direction == ab.direction, true, "%s arrow %d dir" % [context, i])
		_assert_eq_bool(aa.cells == ab.cells, true, "%s arrow %d cells" % [context, i])


func _test_save_manager_shape_progress() -> void:
	_cleanup_test_save()
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()

	_assert_eq_int(mgr.get_shape_level("heart"), 1, "default shape level is 1")
	_assert_eq_int(mgr.get_shape_cleared_count("heart"), 0, "default shape cleared count is 0")
	_assert_eq_int(mgr.get_shape_best_hearts("heart"), 0, "default shape best hearts is 0")

	mgr.record_shape_clear("heart", 2)
	mgr.record_shape_clear("heart", 3)
	mgr.record_shape_clear("heart", 1)
	mgr.record_shape_clear("ring", 1)

	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_int(reloaded.get_shape_level("heart"), 4, "shape level persisted after 3 clears")
	_assert_eq_int(reloaded.get_shape_cleared_count("heart"), 3, "shape cleared count persisted")
	_assert_eq_int(reloaded.get_shape_best_hearts("heart"), 3, "shape best_hearts keeps max")
	_assert_eq_int(reloaded.get_shape_level("ring"), 2, "ring shape level persisted")
	_assert_eq_int(reloaded.get_shape_cleared_count("ring"), 1, "ring shape cleared count persisted")
	_assert_eq_int(reloaded.get_shape_best_hearts("ring"), 1, "ring best_hearts persisted")

	reloaded.reset_progress()
	var after_reset: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	after_reset.load_save()
	_assert_eq_int(after_reset.get_shape_level("heart"), 1, "reset_progress resets shape levels")
	_assert_eq_int(after_reset.get_shape_cleared_count("heart"), 0, "reset_progress resets shape cleared count")
	_assert_eq_int(after_reset.get_shape_best_hearts("heart"), 0, "reset_progress resets shape best hearts")

	mgr.free()
	reloaded.free()
	after_reset.free()
	_cleanup_test_save()


func _test_home_view_and_masked_board() -> void:
	var home_view: HomeView = HomeView.new()
	root.add_child(home_view)
	home_view.apply_safe_insets(Vector4(0.0, 40.0, 0.0, 32.0))
	home_view.show_home(12)
	_assert_eq_bool(home_view.visible, true, "HomeView becomes visible on show_home")

	var shapes: Array[ShapeDefinition] = BoardShapes.get_all_shapes()
	var counts: Dictionary[String, int] = {"heart": 3, "ring": 1}
	home_view.show_shape_picker(shapes, counts)
	_assert_eq_int(home_view.get_shape_card_count(), 6, "Shape picker creates 6 shape cards")
	home_view.hide_view()
	_assert_eq_bool(home_view.visible, false, "hide_view hides HomeView")
	root.remove_child(home_view)
	home_view.free()

	var gen: LevelGenerator = LevelGenerator.new()
	var heart: ShapeDefinition = BoardShapes.get_shape_by_id("heart")
	var level: LevelData = gen.generate_shape_level(heart, 1)
	var board_view: BoardView = BoardView.new()
	root.add_child(board_view)
	board_view.build_board(level, Vector2(1080.0, 1920.0))
	_assert_eq_bool(board_view.is_cell_playable(Vector2i(4, 0)), false, "BoardView mask keeps heart notch void")
	_assert_eq_bool(board_view.is_cell_playable(Vector2i(3, 0)), true, "BoardView mask marks left lobe playable")
	board_view.clear_board()
	root.remove_child(board_view)
	board_view.free()


func _test_grid_presets_and_custom_validation() -> void:
	var presets: Array[Dictionary] = GridPresets.get_presets()
	_assert_eq_int(presets.size(), 5, "GridPresets defines 5 fixed presets")

	var expected_sizes: Array[int] = [9, 16, 32, 48, 64]
	var expected_labels: Array[String] = ["Easy", "Hard", "Pro", "Extreme", "God"]
	for i: int in range(expected_sizes.size()):
		if i < presets.size():
			_assert_eq_int(int(presets[i]["width"]), expected_sizes[i], "preset %d width" % i)
			_assert_eq_int(int(presets[i]["height"]), expected_sizes[i], "preset %d height" % i)
			_assert_eq_bool(str(presets[i]["difficulty"]) == expected_labels[i], true, "preset %d label" % i)

	_assert_eq_int(GridPresets.clamp_grid_size(-5), 5, "clamp below min (-5 -> 5)")
	_assert_eq_int(GridPresets.clamp_grid_size(4), 5, "clamp below min (4 -> 5)")
	_assert_eq_int(GridPresets.clamp_grid_size(5), 5, "clamp exact min (5 -> 5)")
	_assert_eq_int(GridPresets.clamp_grid_size(27), 27, "clamp valid middle (27 -> 27)")
	_assert_eq_int(GridPresets.clamp_grid_size(64), 64, "clamp exact max (64 -> 64)")
	_assert_eq_int(GridPresets.clamp_grid_size(65), 64, "clamp above max (65 -> 64)")
	_assert_eq_int(GridPresets.clamp_grid_size(256), 64, "clamp far above max (256 -> 64)")

	var ok_res: Dictionary = GridPresets.validate_custom_dimensions(" 16 ", " 64 ")
	_assert_eq_bool(bool(ok_res["valid"]), true, "valid 16x64 custom accepted")
	_assert_eq_int(int(ok_res["width"]), 16, "valid width parsed")
	_assert_eq_int(int(ok_res["height"]), 64, "valid height parsed")

	var low_res: Dictionary = GridPresets.validate_custom_dimensions("4", "10")
	_assert_eq_bool(bool(low_res["valid"]), false, "width < 5 rejected")
	_assert_eq_int(int(low_res["width"]), 5, "out-of-range width clamped to 5")
	_assert_true(not str(low_res["error"]).is_empty(), "low width provides error text")

	var high_res: Dictionary = GridPresets.validate_custom_dimensions("12", "65")
	_assert_eq_bool(bool(high_res["valid"]), false, "height > 64 rejected")
	_assert_eq_int(int(high_res["height"]), 64, "out-of-range height clamped to 64")
	_assert_true(not str(high_res["error"]).is_empty(), "high height provides error text")

	var alpha_res: Dictionary = GridPresets.validate_custom_dimensions("abc", "12")
	_assert_eq_bool(bool(alpha_res["valid"]), false, "non-numeric width rejected")
	_assert_true(not str(alpha_res["error"]).is_empty(), "non-numeric width provides error text")

	var float_res: Dictionary = GridPresets.validate_custom_dimensions("12.5", "12")
	_assert_eq_bool(bool(float_res["valid"]), false, "decimal input rejected")

	var int_4: Dictionary = GridPresets.validate_custom_grid(4, 12)
	_assert_eq_bool(bool(int_4["valid"]), false, "validate_custom_grid rejects width=4")
	var int_0: Dictionary = GridPresets.validate_custom_grid(0, 12)
	_assert_eq_bool(bool(int_0["valid"]), false, "validate_custom_grid rejects width=0")
	var int_neg: Dictionary = GridPresets.validate_custom_grid(-1, 12)
	_assert_eq_bool(bool(int_neg["valid"]), false, "validate_custom_grid rejects width=-1")
	var int_5: Dictionary = GridPresets.validate_custom_grid(5, 5)
	_assert_eq_bool(bool(int_5["valid"]), true, "validate_custom_grid accepts 5x5")
	var int_32: Dictionary = GridPresets.validate_custom_grid(32, 32)
	_assert_eq_bool(bool(int_32["valid"]), true, "validate_custom_grid accepts 32x32")
	var int_64: Dictionary = GridPresets.validate_custom_grid(64, 64)
	_assert_eq_bool(bool(int_64["valid"]), true, "validate_custom_grid accepts 64x64")
	var int_65: Dictionary = GridPresets.validate_custom_grid(12, 65)
	_assert_eq_bool(bool(int_65["valid"]), false, "validate_custom_grid rejects height=65")
	var int_rect: Dictionary = GridPresets.validate_custom_grid(12, 24)
	_assert_eq_bool(bool(int_rect["valid"]), true, "validate_custom_grid accepts 12x24")


func _test_save_manager_sound_and_vibration() -> void:
	_cleanup_test_save()
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_bool(mgr.sound_enabled, true, "sound_enabled defaults to true")
	_assert_eq_bool(mgr.haptics_enabled, true, "haptics_enabled defaults to true")

	mgr.set_sound_enabled(false)
	mgr.set_haptics_enabled(false)

	var reloaded_off: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded_off.load_save()
	_assert_eq_bool(reloaded_off.sound_enabled, false, "sound_enabled=false persisted")
	_assert_eq_bool(reloaded_off.haptics_enabled, false, "haptics_enabled=false persisted")

	var audio: AudioManagerScript = AudioManagerScript.new()
	root.add_child(audio)
	audio.set_save_manager_for_test(reloaded_off)
	audio.play_ui_click()
	_assert_eq_bool(audio.is_any_playing(), false, "AudioManager stays silent when sound_enabled=false")

	reloaded_off.set_sound_enabled(true)
	reloaded_off.set_haptics_enabled(true)
	var reloaded_on: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded_on.load_save()
	_assert_eq_bool(reloaded_on.sound_enabled, true, "sound_enabled=true persisted")
	_assert_eq_bool(reloaded_on.haptics_enabled, true, "haptics_enabled=true persisted")

	var config_inst: GameConfig = GameConfig.new()
	_assert_true(not ("HAPTIC_ESCAPE_MS" in config_inst), "HAPTIC_ESCAPE_MS removed (heart-loss-only vibration)")
	_assert_eq_int(GameConfig.HAPTIC_BLOCKED_MS, 45, "HAPTIC_BLOCKED_MS remains active")

	root.remove_child(audio)
	audio.free()
	mgr.free()
	reloaded_off.free()
	reloaded_on.free()
	_cleanup_test_save()


func _test_level_generator_grids_and_benchmark() -> void:
	var gen_a: LevelGenerator = LevelGenerator.new()
	var gen_b: LevelGenerator = LevelGenerator.new()
	var grid_sizes: Array[int] = [9, 16, 32, 48, 64]

	for sz: int in grid_sizes:
		var t_gen_start: int = Time.get_ticks_usec()
		var level: LevelData = gen_a.generate_grid_level(sz, sz, 1)
		var gen_ms: float = float(Time.get_ticks_usec() - t_gen_start) / 1000.0

		_assert_eq_int(level.width, sz, "grid %dx%d width" % [sz, sz])
		_assert_eq_int(level.height, sz, "grid %dx%d height" % [sz, sz])
		_assert_eq_bool(level.mode == "grid", true, "grid %dx%d mode is grid" % [sz, sz])
		_assert_true(level.arrows.size() >= 2, "grid %dx%d generated >= 2 arrows" % [sz, sz])

		var t_peel_start: int = Time.get_ticks_usec()
		var solvable: bool = _peel_level_solvable(level)
		var peel_ms: float = float(Time.get_ticks_usec() - t_peel_start) / 1000.0
		_assert_eq_bool(solvable, true, "grid %dx%d is 100%% solvable via BoardState" % [sz, sz])

		print("  [BENCH] %dx%d: gen=%.2f ms, peel=%.2f ms, arrows=%d" % [
			sz,
			sz,
			gen_ms,
			peel_ms,
			level.arrows.size(),
		])

	var cmp_a: LevelData = gen_a.generate_grid_level(16, 16, 2)
	var cmp_b: LevelData = gen_b.generate_grid_level(16, 16, 2)
	_assert_level_equal(cmp_a, cmp_b, "grid 16x16 #2 deterministic")

	var t_rect_start: int = Time.get_ticks_usec()
	var rect_lvl: LevelData = gen_a.generate_grid_level(10, 20, 1)
	var rect_ms: float = float(Time.get_ticks_usec() - t_rect_start) / 1000.0
	_assert_eq_int(rect_lvl.width, 10, "custom 10x20 width")
	_assert_eq_int(rect_lvl.height, 20, "custom 10x20 height")
	_assert_eq_bool(_peel_level_solvable(rect_lvl), true, "custom 10x20 is 100%% solvable via BoardState")
	print("  [BENCH] 10x20 custom: gen=%.2f ms, arrows=%d" % [rect_ms, rect_lvl.arrows.size()])


func _test_level_generator_length_distribution() -> void:
	var gen_a: LevelGenerator = LevelGenerator.new()
	var gen_b: LevelGenerator = LevelGenerator.new()
	var saw_9x9_large_arrow: bool = false
	var saw_9x9_without_very_long: bool = false
	_assert_eq_int(
		LevelGenerator.classify_length_tier(3),
		LevelGenerator.LengthTier.VERY_SHORT,
		"length 3 classifies Very Short"
	)
	_assert_eq_int(LevelGenerator.classify_length_tier(4), LevelGenerator.LengthTier.SHORT, "length 4 classifies Short")
	_assert_eq_int(LevelGenerator.classify_length_tier(7), LevelGenerator.LengthTier.MEDIUM, "length 7 classifies Medium")
	_assert_eq_int(LevelGenerator.classify_length_tier(13), LevelGenerator.LengthTier.LONG, "length 13 classifies Long")
	_assert_eq_int(LevelGenerator.classify_length_tier(23), LevelGenerator.LengthTier.VERY_LONG, "length 23 classifies Very Long")
	_assert_eq_int(LevelGenerator.classify_length_tier(30, true), LevelGenerator.LengthTier.LONG, "large-grid length 30 classifies Long")
	_assert_eq_int(LevelGenerator.classify_length_tier(60, true), LevelGenerator.LengthTier.VERY_LONG, "large-grid length 60 classifies Very Long")

	for sz: int in [5, 6, 7, 8]:
		for seed_index: int in range(1, 21):
			var start_usec: int = Time.get_ticks_usec()
			var level_a: LevelData = gen_a.generate_grid_level(sz, sz, seed_index)
			var elapsed_ms: float = float(Time.get_ticks_usec() - start_usec) / 1000.0
			var level_b: LevelData = gen_b.generate_grid_level(sz, sz, seed_index)
			_assert_level_equal(level_a, level_b, "grid %dx%d seed %d deterministic" % [sz, sz, seed_index])
			var stats: Dictionary = _assert_generated_distribution(
				level_a,
				"grid %dx%d seed %d" % [sz, sz, seed_index]
			)
			if sz == 5 and seed_index == 1:
				_print_length_distribution("5x5", stats, elapsed_ms)

	for level_number: int in range(1, 26):
		var infinite_a: LevelData = gen_a.generate_infinite_level(level_number)
		var infinite_b: LevelData = gen_b.generate_infinite_level(level_number)
		_assert_level_equal(infinite_a, infinite_b, "Infinite level %d deterministic" % level_number)
		_assert_generated_distribution(infinite_a, "Infinite level %d" % level_number)

	for level_number: int in range(26, 46):
		var start_usec: int = Time.get_ticks_usec()
		var infinite_a: LevelData = gen_a.generate_infinite_level(level_number)
		var elapsed_ms: float = float(Time.get_ticks_usec() - start_usec) / 1000.0
		var infinite_b: LevelData = gen_b.generate_infinite_level(level_number)
		_assert_level_equal(infinite_a, infinite_b, "9x9 Infinite seed %d deterministic" % level_number)
		var stats: Dictionary = _assert_generated_distribution(
			infinite_a,
			"9x9 Infinite seed %d" % level_number
		)
		var counts: Array[int] = stats["tier_counts"]
		if counts[LevelGenerator.LengthTier.LONG] > 0 or counts[LevelGenerator.LengthTier.VERY_LONG] > 0:
			saw_9x9_large_arrow = true
		if counts[LevelGenerator.LengthTier.VERY_LONG] == 0:
			saw_9x9_without_very_long = true
		if level_number == 26:
			_print_length_distribution("9x9", stats, elapsed_ms)

	for shape: ShapeDefinition in BoardShapes.get_all_shapes():
		for puzzle_index: int in range(1, 21):
			var start_usec: int = Time.get_ticks_usec()
			var shape_a: LevelData = gen_a.generate_shape_level(shape, puzzle_index)
			var elapsed_ms: float = float(Time.get_ticks_usec() - start_usec) / 1000.0
			var shape_b: LevelData = gen_b.generate_shape_level(shape, puzzle_index)
			_assert_level_equal(
				shape_a,
				shape_b,
				"Shape %s seed %d deterministic" % [shape.id, puzzle_index]
			)
			var stats: Dictionary = _assert_generated_distribution(
				shape_a,
				"Shape %s seed %d" % [shape.id, puzzle_index]
			)
			if shape.id == "heart" and puzzle_index == 1:
				_print_length_distribution("Heart (10x10)", stats, elapsed_ms)

	for sz: int in [16, 32, 48, 64]:
		for seed_index: int in range(1, 21):
			var start_usec: int = Time.get_ticks_usec()
			var grid_a: LevelData = gen_a.generate_grid_level(sz, sz, seed_index)
			var elapsed_ms: float = float(Time.get_ticks_usec() - start_usec) / 1000.0
			var grid_b: LevelData = gen_b.generate_grid_level(sz, sz, seed_index)
			_assert_level_equal(grid_a, grid_b, "grid %dx%d seed %d deterministic" % [sz, sz, seed_index])
			var stats: Dictionary = _assert_generated_distribution(
				grid_a,
				"grid %dx%d seed %d" % [sz, sz, seed_index]
			)
			if seed_index == 1 and (sz == 16 or sz == 32 or sz == 64):
				_print_length_distribution("%dx%d" % [sz, sz], stats, elapsed_ms)

	_assert_eq_bool(saw_9x9_large_arrow, true, "20 consecutive 9x9 seeds include optional large arrows")
	_assert_eq_bool(saw_9x9_without_very_long, true, "9x9 seeds do not force a Very Long arrow on every board")


func _assert_generated_distribution(level: LevelData, context: String) -> Dictionary:
	var active_cells: int = level.shape_mask.size()
	if level.shape_mask.is_empty():
		active_cells = level.width * level.height
	else:
		active_cells = ShapeMasks.count_active_cells(level.shape_mask)
	var tier_counts: Array[int] = [0, 0, 0, 0, 0]
	var large_cells: int = 0
	var is_large_grid: bool = level.width >= 32 or level.height >= 32
	var hero_cap_ratio: float = 0.15 if level.width >= 16 and level.height >= 16 else 0.28
	for arrow: ArrowData in level.arrows:
		var tier: int = LevelGenerator.classify_length_tier(arrow.cells.size(), is_large_grid)
		_assert_true(tier >= 0, "%s arrow %d belongs to one of the five length tiers" % [context, arrow.id])
		if tier < 0:
			continue
		tier_counts[tier] += 1
		if tier == LevelGenerator.LengthTier.LONG or tier == LevelGenerator.LengthTier.VERY_LONG:
			large_cells += arrow.cells.size()
		if tier == LevelGenerator.LengthTier.VERY_LONG:
			_assert_true(
				float(arrow.cells.size()) <= float(active_cells) * hero_cap_ratio,
				"%s arrow %d stays under the Very Long hero cap" % [context, arrow.id]
			)
		for cell: Vector2i in arrow.cells:
			_assert_eq_bool(level.is_cell_playable(cell), true, "%s arrow %d never leaks into void" % [context, arrow.id])

	var min_required: int = 2 if active_cells > 36 else 1
	_assert_true(
		tier_counts[LevelGenerator.LengthTier.SHORT] >= min_required,
		"%s has at least %d Short arrows" % [context, min_required]
	)
	_assert_true(
		tier_counts[LevelGenerator.LengthTier.MEDIUM] >= min_required,
		"%s has at least %d Medium arrows" % [context, min_required]
	)
	_assert_true(
		float(large_cells) <= float(active_cells) * 0.42,
		"%s Long + Very Long arrows stay within the 42%% placement budget" % context
	)
	_assert_true(
		float(large_cells) <= float(active_cells) * 0.50,
		"%s large arrows consume at most 50%% of active cells" % context
	)
	if level.width <= 6 and level.height <= 6:
		_assert_eq_int(
			tier_counts[LevelGenerator.LengthTier.LONG] + tier_counts[LevelGenerator.LengthTier.VERY_LONG],
			0,
			"%s onboarding board has no large arrows" % context
		)
	elif level.width <= 8 and level.height <= 8:
		_assert_eq_int(
			tier_counts[LevelGenerator.LengthTier.VERY_LONG],
			0,
			"%s 7x7-8x8 board has no Very Long arrows" % context
		)
		_assert_true(
			tier_counts[LevelGenerator.LengthTier.LONG] <= 2,
			"%s 7x7-8x8 board has at most two Long arrows" % context
		)
	elif level.width >= 9 and level.height >= 9 and level.width < 16 and level.height < 16:
		_assert_true(
			tier_counts[LevelGenerator.LengthTier.LONG] <= 2,
			"%s master-size board has at most two Long arrows" % context
		)
		_assert_true(
			tier_counts[LevelGenerator.LengthTier.VERY_LONG] <= 1,
			"%s master-size board has at most one Very Long arrow" % context
		)
	elif level.width >= 16 and level.height >= 16:
		_assert_true(
			tier_counts[LevelGenerator.LengthTier.VERY_LONG] <= 4,
			"%s large grid has at most four Very Long hero arrows" % context
		)

	var board: BoardState = BoardState.new()
	board.load_level(level)
	_assert_eq_int(board.get_remaining_count(), level.arrows.size(), "%s has no invalid or void-leaking arrows" % context)
	_assert_no_self_blocking(level, context)
	_assert_eq_bool(_peel_level_solvable(level), true, "%s remains solvable via BoardState" % context)

	return {
		"tier_counts": tier_counts,
		"fill": float(_measure_level_stats(level, active_cells)["fill"]),
	}


func _print_length_distribution(
	label: String,
	stats: Dictionary,
	elapsed_ms: float
) -> void:
	var counts: Array[int] = stats["tier_counts"]
	print(
		"  [DIST] %s VS/S/M/L/VL=%d/%d/%d/%d/%d fill=%.1f%% time=%.2f ms"
		% [
			label,
			counts[LevelGenerator.LengthTier.VERY_SHORT],
			counts[LevelGenerator.LengthTier.SHORT],
			counts[LevelGenerator.LengthTier.MEDIUM],
			counts[LevelGenerator.LengthTier.LONG],
			counts[LevelGenerator.LengthTier.VERY_LONG],
			float(stats["fill"]) * 100.0,
			elapsed_ms,
		]
	)


func _test_board_view_navigation_and_grids_ui() -> void:
	var gen: LevelGenerator = LevelGenerator.new()
	var level_32: LevelData = gen.generate_grid_level(32, 32, 1)
	var board_view: BoardView = BoardView.new()
	root.add_child(board_view)
	board_view.build_board(level_32, Vector2(720.0, 1280.0))
	board_view.set_input_enabled(true)

	_assert_eq_bool(board_view.is_navigation_enabled(), true, "32x32 enables zoom/pan navigation")
	_assert_eq_float(board_view.get_zoom(), 1.0, "32x32 starts at zoom 1.0")

	var tapped_ids: Array[int] = []
	board_view.arrow_tapped.connect(func(aid: int) -> void: tapped_ids.append(aid))

	# Zoom in to test panning + deadzone cleanly
	board_view.set_zoom_at_screen_pos(2.5, Vector2(360.0, 640.0))
	_assert_eq_float(board_view.get_zoom(), 2.5, "zooms smoothly to 2.5")

	# Single-finger drag past deadzone pans without emitting tap
	var pan_before: Vector2 = board_view.get_pan_offset()
	var p_down: InputEventScreenTouch = InputEventScreenTouch.new()
	p_down.index = 0
	p_down.pressed = true
	p_down.position = Vector2(300.0, 500.0)
	board_view._unhandled_input(p_down)

	var p_drag: InputEventScreenDrag = InputEventScreenDrag.new()
	p_drag.index = 0
	p_drag.position = Vector2(360.0, 550.0)
	board_view._unhandled_input(p_drag)

	var p_up: InputEventScreenTouch = InputEventScreenTouch.new()
	p_up.index = 0
	p_up.pressed = false
	p_up.position = Vector2(360.0, 550.0)
	board_view._unhandled_input(p_up)

	_assert_eq_int(tapped_ids.size(), 0, "drag past deadzone never triggers tap")
	_assert_true(board_view.get_pan_offset().distance_to(pan_before) > 10.0, "single-finger drag pans zoomed board")

	# Multi-touch pinch changes zoom and never triggers blocked taps on release
	var target_arrow: ArrowData = level_32.arrows[0]
	var target_screen: Vector2 = board_view.get_canvas_transform() * board_view.to_global(
		(Vector2(target_arrow.cells[0]) + Vector2(0.5, 0.5)) * board_view._cell_size
	)
	var zoom_before_pinch: float = board_view.get_zoom()

	var f0_down: InputEventScreenTouch = InputEventScreenTouch.new()
	f0_down.index = 0
	f0_down.pressed = true
	f0_down.position = target_screen
	board_view._unhandled_input(f0_down)

	var f1_down: InputEventScreenTouch = InputEventScreenTouch.new()
	f1_down.index = 1
	f1_down.pressed = true
	f1_down.position = target_screen + Vector2(80.0, 0.0)
	board_view._unhandled_input(f1_down)

	var f1_drag: InputEventScreenDrag = InputEventScreenDrag.new()
	f1_drag.index = 1
	f1_drag.position = target_screen + Vector2(140.0, 0.0)
	board_view._unhandled_input(f1_drag)

	var f1_up: InputEventScreenTouch = InputEventScreenTouch.new()
	f1_up.index = 1
	f1_up.pressed = false
	f1_up.position = target_screen + Vector2(140.0, 0.0)
	board_view._unhandled_input(f1_up)

	var f0_up: InputEventScreenTouch = InputEventScreenTouch.new()
	f0_up.index = 0
	f0_up.pressed = false
	f0_up.position = target_screen
	board_view._unhandled_input(f0_up)

	_assert_eq_int(tapped_ids.size(), 0, "multi-touch pinch never triggers tap on release")
	_assert_true(board_view.get_zoom() > zoom_before_pinch, "pinch outward zooms board in")

	# Clean single-finger tap within deadzone hits target arrow cleanly
	var clean_screen: Vector2 = board_view.get_canvas_transform() * board_view.to_global(
		(Vector2(target_arrow.cells[0]) + Vector2(0.5, 0.5)) * board_view._cell_size
	)
	var t_down: InputEventScreenTouch = InputEventScreenTouch.new()
	t_down.index = 0
	t_down.pressed = true
	t_down.position = clean_screen
	board_view._unhandled_input(t_down)

	var t_jitter: InputEventScreenDrag = InputEventScreenDrag.new()
	t_jitter.index = 0
	t_jitter.position = clean_screen + Vector2(3.0, -2.0)
	board_view._unhandled_input(t_jitter)

	var t_up: InputEventScreenTouch = InputEventScreenTouch.new()
	t_up.index = 0
	t_up.pressed = false
	t_up.position = clean_screen + Vector2(3.0, -2.0)
	board_view._unhandled_input(t_up)

	_assert_eq_int(tapped_ids.size(), 1, "clean release within deadzone emits tap")
	if not tapped_ids.is_empty():
		_assert_eq_int(tapped_ids[0], target_arrow.id, "tap after pan/pinch hits exact target arrow")

	var emitted_zooms: Array[float] = []
	board_view.zoom_changed.connect(func(z: float) -> void: emitted_zooms.append(z))
	board_view.reset_view()
	_assert_eq_float(board_view.get_zoom(), 1.0, "reset_view snaps zoom back to 1.0")
	_assert_eq_float(board_view.get_pan_offset().length(), 0.0, "reset_view centers pan back to zero")
	_assert_true(not emitted_zooms.is_empty(), "reset_view emits zoom_changed signal")

	board_view.clear_board()
	root.remove_child(board_view)
	board_view.free()

	# Verify HomeView Grids picker + custom validation inline feedback
	var home: HomeView = HomeView.new()
	root.add_child(home)
	home.show_grids_picker()
	_assert_eq_int(home.get_grid_preset_count(), 5, "HomeView Grids page shows 5 preset buttons")

	var launched_grids: Array[Vector2i] = []
	home.grid_selected.connect(func(w: int, h: int) -> void: launched_grids.append(Vector2i(w, h)))

	home.set_custom_inputs_for_test("4", "65")
	home.submit_custom_grid_for_test()
	_assert_eq_int(launched_grids.size(), 0, "invalid custom size 4x65 must not launch")
	_assert_true(not home.get_custom_error_text().is_empty(), "invalid custom size displays inline feedback")

	home.set_custom_inputs_for_test("12", "20")
	home.submit_custom_grid_for_test()
	_assert_eq_int(launched_grids.size(), 1, "valid custom size 12x20 launches cleanly")
	if not launched_grids.is_empty():
		_assert_eq_bool(launched_grids[0] == Vector2i(12, 20), true, "emits exact custom dimensions")
	_assert_eq_bool(home.get_custom_error_text().is_empty(), true, "valid launch clears error feedback")

	root.remove_child(home)
	home.free()


func _test_goal4_autoload_and_fx_wiring() -> void:
	var project_cfg: ConfigFile = ConfigFile.new()
	_assert_eq_int(project_cfg.load("res://project.godot"), OK, "project.godot loads cleanly")
	var audio_autoload: String = str(project_cfg.get_value("autoload", "AudioManager", ""))
	_assert_eq_bool(audio_autoload == "*res://src/autoload/audio_manager.gd", true, "project.godot registers AudioManager autoload")

	var audio_src: String = FileAccess.get_file_as_string("res://src/autoload/audio_manager.gd")
	_assert_eq_bool(audio_src.contains("class_name AudioManager"), false, "audio_manager.gd has no conflicting class_name")

	var audio: AudioManagerScript = AudioManagerScript.new()
	root.add_child(audio)
	_assert_eq_int(audio.process_mode, Node.PROCESS_MODE_ALWAYS, "AudioManager uses PROCESS_MODE_ALWAYS")
	_assert_eq_int(audio.get_pool_size(), 6, "AudioManager pool size is 6")

	var board_view: BoardView = BoardView.new()
	root.add_child(board_view)
	var pool: EscapeSparksPool = board_view.get_sparks_pool()
	_assert_true(pool != null, "BoardView exposes EscapeSparksPool")
	if pool != null:
		_assert_eq_int(pool.get_pool_size(), 8, "BoardView EscapeSparksPool has 8 slots")

	var arrows: Array[ArrowData] = [
		ArrowData.new(1, Vector2i.RIGHT, [Vector2i(1, 1), Vector2i(2, 1)]),
	]
	board_view.build_board(LevelData.new(1, 5, 5, 3, arrows), Vector2(720.0, 1280.0))
	board_view.play_arrow_escape(1)
	if pool != null:
		_assert_eq_int(pool.get_child_count(), 8, "pooled escape burst adds zero extra particle nodes")

	var hearts: HeartsView = HeartsView.new()
	root.add_child(hearts)
	hearts.set_reduced_motion(true)
	hearts.set_hearts(2, 3, true)
	_assert_eq_int(hearts.get_current_hearts(), 2, "HeartsView tracks remaining hearts with reduced_motion")

	var card: StyleBoxFlat = UIStyles.make_popup_card()
	var panel: StyleBoxFlat = UIStyles.make_panel_surface()
	_assert_true(card.bg_color.is_equal_approx(GameConfig.SURFACE_PANEL), "UIStyles.make_popup_card uses SURFACE_PANEL")
	_assert_true(panel.bg_color.is_equal_approx(GameConfig.SURFACE_PANEL), "UIStyles.make_panel_surface uses SURFACE_PANEL")

	root.remove_child(hearts)
	hearts.free()
	board_view.clear_board()
	root.remove_child(board_view)
	board_view.free()
	root.remove_child(audio)
	audio.free()


func _test_goal7_reduced_motion_safe_area_and_config() -> void:
	_cleanup_test_save()

	# 1. SaveManager.reduced_motion defaults to false and persists across reload
	var save_a: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	save_a.load_save()
	_assert_eq_bool(save_a.reduced_motion, false, "reduced_motion defaults to false on fresh save")
	save_a.set_reduced_motion(true)
	save_a.free()

	var save_b: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	save_b.load_save()
	_assert_eq_bool(save_b.reduced_motion, true, "reduced_motion=true persists across save/reload")
	save_b.free()
	_cleanup_test_save()

	# 2. SafeAreaHelper.compute_margins across desktop, punch-hole, gesture pill & tall 20:9 notch
	var desktop: Dictionary = SafeAreaHelper.compute_margins(
		Vector2i(720, 1280),
		Rect2i(0, 0, 720, 1280),
		1.0
	)
	_assert_eq_float(float(desktop["left"]), 0.0, "desktop zero left margin")
	_assert_eq_float(float(desktop["top"]), 0.0, "desktop zero top margin")
	_assert_eq_float(float(desktop["right"]), 0.0, "desktop zero right margin")
	_assert_eq_float(float(desktop["bottom"]), 0.0, "desktop zero bottom margin")

	var punch_hole: Dictionary = SafeAreaHelper.compute_margins(
		Vector2i(1080, 2400),
		Rect2i(0, 96, 1080, 2304),
		0.5
	)
	_assert_eq_float(float(punch_hole["top"]), 48.0, "top punch-hole cutout scales cleanly")
	_assert_eq_float(float(punch_hole["bottom"]), 0.0, "top punch-hole leaves bottom 0")

	var gesture_pill: Dictionary = SafeAreaHelper.compute_margins(
		Vector2i(1080, 2400),
		Rect2i(0, 0, 1080, 2310),
		1.0
	)
	_assert_eq_float(float(gesture_pill["bottom"]), 90.0, "bottom gesture pill inset computed")

	var tall_notch: Dictionary = SafeAreaHelper.compute_margins(
		Vector2i(1080, 2400),
		Rect2i(12, 110, 1056, 2200),
		1.0
	)
	_assert_eq_float(float(tall_notch["left"]), 12.0, "tall notch left margin")
	_assert_eq_float(float(tall_notch["top"]), 110.0, "tall notch top margin")
	_assert_eq_float(float(tall_notch["right"]), 12.0, "tall notch right margin")
	_assert_eq_float(float(tall_notch["bottom"]), 90.0, "tall notch bottom margin")
	for key: String in ["left", "top", "right", "bottom"]:
		_assert_true(float(tall_notch[key]) >= 0.0, "margin '%s' is never negative" % key)

	# 3. project.godot keeps gl_compatibility mobile renderer and 60 FPS cap
	var cfg: ConfigFile = ConfigFile.new()
	_assert_eq_int(cfg.load("res://project.godot"), OK, "project.godot loads for Goal 7 check")
	_assert_eq_string_or_val(str(cfg.get_value("rendering", "renderer/rendering_method.mobile", "")), "gl_compatibility", "mobile renderer stays gl_compatibility")
	_assert_eq_int(int(cfg.get_value("application", "run/max_fps", 0)), 60, "application/run/max_fps is 60")


func _assert_eq_string_or_val(actual: String, expected: String, message: String) -> void:
	_assertions += 1
	if actual != expected:
		_current_test_failed = true
		printerr("  Assertion failed (%s): expected '%s', got '%s'" % [message, expected, actual])


func _test_infinite_progression_and_save_migration() -> void:
	var expected_tiers: Array[Array] = [
		[1, 5],
		[3, 5],
		[4, 6],
		[9, 7],
		[16, 8],
		[26, 9],
		[100, 9],
		[500, 9],
	]
	var gen: LevelGenerator = LevelGenerator.new()
	for entry: Array in expected_tiers:
		var lvl_num: int = int(entry[0])
		var expected_sz: int = int(entry[1])
		var spec: Dictionary = InfiniteProgression.get_level_spec(lvl_num)
		_assert_eq_int(int(spec["width"]), expected_sz, "InfiniteProgression L%d width" % lvl_num)
		_assert_eq_int(int(spec["height"]), expected_sz, "InfiniteProgression L%d height" % lvl_num)

		var level_a: LevelData = gen.generate_infinite_level(lvl_num)
		var level_b: LevelData = gen.generate_infinite_level(lvl_num)
		_assert_level_equal(level_a, level_b, "InfiniteProgression L%d deterministic" % lvl_num)
		_assert_eq_bool(_peel_level_solvable(level_a), true, "InfiniteProgression L%d solvable" % lvl_num)

	# Backwards-compatible migration from legacy save file
	_cleanup_test_save()
	var legacy_cfg: ConfigFile = ConfigFile.new()
	legacy_cfg.set_value("progress", "current_level", 7)
	legacy_cfg.set_value("settings", "sound_enabled", false)
	legacy_cfg.set_value("settings", "haptics_enabled", true)
	_assert_eq_int(legacy_cfg.save(TEST_SAVE_PATH), OK, "writes legacy save fixture")

	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_int(mgr.current_level, 7, "legacy current_level preserved")
	_assert_eq_bool(mgr.sound_enabled, false, "legacy sound_enabled preserved")
	_assert_eq_bool(mgr.haptics_enabled, true, "legacy haptics_enabled preserved")
	_assert_eq_int(mgr.highest_level_reached, 7, "legacy highest_level_reached defaults to current_level")
	_assert_eq_int(mgr.shapes_cleared.size(), 0, "legacy shapes_cleared defaults empty")
	_assert_eq_int(mgr.grids_cleared.size(), 0, "legacy grids_cleared defaults empty")

	# Replaying an earlier level must never regress highest_level_reached
	mgr.set_current_level(10)
	mgr.record_infinite_clear(3)
	_assert_eq_int(mgr.highest_level_reached, 10, "replaying earlier level 3 keeps highest_level_reached=10")
	_assert_eq_int(mgr.current_level, 10, "replaying earlier level 3 keeps frontier current_level=10")
	_assert_eq_int(mgr.infinite_clears, 1, "replaying earlier level increments infinite_clears")

	mgr.record_shape_clear("heart")
	mgr.record_grid_clear("16x16")

	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_int(reloaded.get_shape_clear_count("heart"), 1, "record_shape_clear('heart') persists")
	_assert_eq_int(reloaded.get_grid_clear_count("16x16"), 1, "record_grid_clear('16x16') persists")
	_assert_eq_int(reloaded.highest_level_reached, 10, "highest_level_reached persists across reload")

	mgr.free()
	reloaded.free()
	_cleanup_test_save()


func _test_goal8_release_hardening() -> void:
	# 1. Empty, malformed, and wrong-type save resilience
	_cleanup_test_save()
	var empty_f: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if empty_f != null:
		empty_f.store_string("")
		empty_f.close()
	var mgr_empty: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr_empty.load_save()
	_assert_eq_int(mgr_empty.current_level, 1, "empty save recovers current_level=1")
	_assert_eq_bool(mgr_empty.is_dirty(), false, "fresh load is not dirty")
	_assert_eq_bool(mgr_empty.flush_if_dirty(), false, "clean SaveManager skips redundant flush")

	var bad_cfg: ConfigFile = ConfigFile.new()
	bad_cfg.set_value("progress", "current_level", "not_an_int")
	bad_cfg.set_value("progress", "highest_level_reached", -99)
	bad_cfg.set_value("progress", "infinite_clears", "bad")
	bad_cfg.set_value("shapes", "shapes_cleared", "not_a_dict")
	bad_cfg.set_value("grids", "grids_cleared", [1, 2, 3])
	bad_cfg.set_value("settings", "sound_enabled", "yes")
	bad_cfg.set_value("settings", "haptics_enabled", 42)
	bad_cfg.save(TEST_SAVE_PATH)

	mgr_empty.load_save()
	_assert_eq_int(mgr_empty.current_level, 1, "wrong-type current_level clamped to 1")
	_assert_eq_int(mgr_empty.highest_level_reached, 1, "negative highest_level_reached clamped to 1")
	_assert_eq_int(mgr_empty.infinite_clears, 0, "wrong-type infinite_clears defaults to 0")
	_assert_eq_int(mgr_empty.shapes_cleared.size(), 0, "wrong-type shapes_cleared defaults empty")
	_assert_eq_int(mgr_empty.grids_cleared.size(), 0, "wrong-type grids_cleared defaults empty")
	_assert_eq_bool(mgr_empty.sound_enabled, true, "wrong-type sound_enabled keeps default true")
	_assert_eq_bool(mgr_empty.haptics_enabled, true, "wrong-type haptics_enabled keeps default true")

	mgr_empty.set_current_level(4)
	_assert_eq_bool(mgr_empty.is_dirty(), false, "set_current_level flushes and clears dirty flag")
	mgr_empty.free()
	_cleanup_test_save()

	# 2. SafeAreaHelper margin & window-inset parity
	var margins: Dictionary = SafeAreaHelper.compute_margins(Vector2i(1080, 2400), Rect2i(0, 96, 1080, 2232), 0.5)
	_assert_eq_float(float(margins["top"]), 48.0, "SafeAreaHelper scaled top margin")
	_assert_eq_float(float(margins["bottom"]), 36.0, "SafeAreaHelper scaled bottom margin")
	var desktop_vec: Vector4 = SafeAreaHelper.compute_insets_from_window(
		Rect2i(0, 0, 1920, 1080),
		Rect2i(200, 100, 720, 1280),
		Vector2(720.0, 1280.0),
		false
	)
	_assert_eq_float(desktop_vec.y, 0.0, "SafeAreaHelper ignores monitor-wide safe area on desktop")

	# 3. Dynamic version setting check (falls back cleanly when project.godot version is empty)
	var raw_ver: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var resolved_ver: String = "1.0.0" if raw_ver.is_empty() else raw_ver
	var formatted_ver: String = GameConfig.TEXT_SETTINGS_VERSION_FMT % resolved_ver
	_assert_true(formatted_ver.begins_with("Rocket Ruin v"), "Settings version footer formats dynamically")


func _assert_no_self_blocking(level: LevelData, context: String) -> void:
	for arrow: ArrowData in level.arrows:
		var head: Vector2i = arrow.get_head()
		var d: Vector2i = arrow.direction
		for i: int in range(arrow.cells.size() - 1):
			var cell: Vector2i = arrow.cells[i]
			var delta: Vector2i = cell - head
			var on_ray: bool = (
				(d.x > 0 and delta.y == 0 and delta.x > 0)
				or (d.x < 0 and delta.y == 0 and delta.x < 0)
				or (d.y > 0 and delta.x == 0 and delta.y > 0)
				or (d.y < 0 and delta.x == 0 and delta.y < 0)
			)
			_assert_eq_bool(on_ray, false, "%s arrow %d body cell %s must not lie on forward ray" % [context, arrow.id, str(cell)])


func _measure_level_stats(level: LevelData, total_playable: int) -> Dictionary:
	var max_len: int = 0
	var total_cells: int = 0
	for arrow: ArrowData in level.arrows:
		var sz: int = arrow.cells.size()
		if sz > max_len:
			max_len = sz
		total_cells += sz
	var avg_len: float = float(total_cells) / float(maxi(1, level.arrows.size()))
	var fill_pct: float = float(total_cells) / float(maxi(1, total_playable))
	return {
		"max_len": max_len,
		"avg_len": avg_len,
		"fill": fill_pct,
	}


func _test_goal9_serpentine_maze_arrows() -> void:
	var gen: LevelGenerator = LevelGenerator.new()

	# 1. 9x9 Infinite Level 26 length, density, zero self-blocking & solvability
	var t_inf_start: int = Time.get_ticks_usec()
	var inf_26: LevelData = gen.generate_infinite_level(26)
	var inf_ms: float = float(Time.get_ticks_usec() - t_inf_start) / 1000.0
	var inf_stats: Dictionary = _measure_level_stats(inf_26, inf_26.width * inf_26.height)
	_assert_true(float(inf_stats["fill"]) >= 0.78, "9x9 Infinite L26 fill >= 78%% (got %.1f%%)" % (float(inf_stats["fill"]) * 100.0))
	_assert_generated_distribution(inf_26, "9x9 Infinite L26")
	_assert_no_self_blocking(inf_26, "9x9 Infinite L26")
	_assert_eq_bool(_peel_level_solvable(inf_26), true, "9x9 Infinite L26 solvable")
	print("  [SERP] Infinite L26 (9x9): max_len=%d, avg=%.2f, fill=%.1f%%, time=%.2f ms" % [
		int(inf_stats["max_len"]),
		float(inf_stats["avg_len"]),
		float(inf_stats["fill"]) * 100.0,
		inf_ms,
	])

	# 2. All 6 10x10 Shapes: zero self-blocking, zero void leaks, solvability
	for shape: ShapeDefinition in BoardShapes.get_all_shapes():
		var s_lvl: LevelData = gen.generate_shape_level(shape, 1)
		_assert_no_self_blocking(s_lvl, "Shape %s" % shape.id)
		_assert_eq_bool(_peel_level_solvable(s_lvl), true, "Shape %s solvable" % shape.id)

	# 3. Grids 9x9, 16x16, 32x32, 48x48, 64x64: serpentine lengths, fill, zero self-blocking & timings
	for sz: int in [9, 16, 32, 48, 64]:
		var t_g: int = Time.get_ticks_usec()
		var g_lvl: LevelData = gen.generate_grid_level(sz, sz, 1)
		var g_ms: float = float(Time.get_ticks_usec() - t_g) / 1000.0
		var g_stats: Dictionary = _measure_level_stats(g_lvl, sz * sz)
		if sz == 9:
			_assert_true(float(g_stats["fill"]) >= 0.78, "Grid 9x9 fill >= 78%% (got %.1f%%)" % (float(g_stats["fill"]) * 100.0))
		_assert_generated_distribution(g_lvl, "Grid %dx%d" % [sz, sz])
		_assert_no_self_blocking(g_lvl, "Grid %dx%d" % [sz, sz])
		_assert_eq_bool(_peel_level_solvable(g_lvl), true, "Grid %dx%d solvable" % [sz, sz])
		print("  [SERP] Grid %dx%d: max_len=%d, avg=%.2f, fill=%.1f%%, time=%.2f ms" % [
			sz,
			sz,
			int(g_stats["max_len"]),
			float(g_stats["avg_len"]),
			float(g_stats["fill"]) * 100.0,
			g_ms,
		])

	# 4. Length-normalized escape duration stays snappy (0.28s..0.48s)
	var short_dur: float = clampf(0.24 + sqrt(10.0) * GameConfig.ESCAPE_STEP_DURATION, GameConfig.ESCAPE_MIN_DURATION, GameConfig.ESCAPE_MAX_DURATION)
	var mega_dur: float = clampf(0.24 + sqrt(140.0) * GameConfig.ESCAPE_STEP_DURATION, GameConfig.ESCAPE_MIN_DURATION, GameConfig.ESCAPE_MAX_DURATION)
	_assert_true(short_dur >= 0.28 and short_dur <= 0.48, "short arrow escape duration in [0.28, 0.48]")
	_assert_true(mega_dur >= 0.28 and mega_dur <= 0.48, "75-cell mega arrow escape duration in [0.28, 0.48]")
