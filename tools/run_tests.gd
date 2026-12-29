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
var _random_shapes_signal_count: int = 0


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
	_run_test("ShapeMasks: vector rasterization preserves sharp tips", _test_shape_mask_vector_helpers)
	_run_test("LevelGenerator: 8-connected masked-shape border masks", _test_shape_border_masks)
	_run_test("Random Shapes: vector masks, sharp tips & 93% fill", _test_random_shapes_silhouette_generation)
	_run_test("LevelGenerator: determinism & 100% solvability (Infinite 1..40 & Shapes)", _test_level_generator_determinism_and_solvability)
	_run_test("LevelLoader: all shipped levels valid & solvable", _test_level_loader_all_levels)
	_run_test("SaveManager: missing & corrupt file fallback", _test_save_manager_fallbacks)
	_run_test("SaveManager: round-trip, best_hearts max & reset", _test_save_manager_round_trip)
	_run_test("SaveManager: shape progress round-trip & reset", _test_save_manager_shape_progress)
	_run_test("BoardView: safe-area viewport inset conversion", _test_safe_area_conversion)
	_run_test("BoardView: multi-touch guard, hint & tap tolerance", _test_board_view_touch_guard_and_ergonomics)
	_run_test("GameConfig & ArrowView: matte length colors and blocked impact flash", _test_arrow_tier_colors_and_blocked_flash)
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
	_run_test("Android Back: quit_on_go_back=false, single handler & strict priority stack", _test_android_back_navigation)
	_run_test("InfiniteMapLayout & SaveManager infinite_level_stars", _test_infinite_map_layout_and_stars)
	_run_test("InfiniteMap ANR & zero-size regression", _test_infinite_map_anr_and_zero_size)
	_run_test("InfiniteMap full-rect layout & bottom Play button", _test_infinite_map_real_layout)
	_run_test("InfiniteMap kinetic physics & velocity ring buffer", _test_infinite_map_kinetic_physics)
	_run_test("Grids feature flag, Shapes title & hidden card subtitles", _test_grids_feature_flag_and_home_cleanup)
	_run_test("InfiniteMap milestone banner zero-overlap geometry", _test_infinite_map_milestone_clearance)
	_run_test("Shapes 4 random difficulties (Easy, Hard, Extreme, God)", _test_shapes_four_difficulties)
	_run_test("Story mode: chamber math, chamber-safe gen, SaveManager & Home UI", _test_story_mode)
	_run_test("Economy: win rewards, SaveManager assets & MonetizationService stub", _test_economy_and_monetization)
	_run_test("Infinite Mode MAX_LEVEL=200 cap & pagination bounds", _test_infinite_cap_200)
	_run_test("ThemePalette: All Black / All White contrast & SaveManager persistence", _test_global_themes)
	_run_test("AppColors: centralized dark/light tokens, contrast & HomeView light fix", _test_app_colors_and_light_contrast)
	_run_test("TutorialScript: 4x4 micro-board, step machine, SaveManager migration & zero-hex guard", _test_tutorial_and_jit_tips)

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


func _test_arrow_tier_colors_and_blocked_flash() -> void:
	_assert_true(
		GameConfig.SHAPE_BOARD_BG.is_equal_approx(Color("#FAFAFA")),
		"Shapes board uses a crisp white canvas"
	)
	_assert_true(
		GameConfig.SHAPE_BOARD_BORDER.is_equal_approx(Color("#D8DEE9")),
		"Shapes board uses the paper border token"
	)
	_assert_true(
		GameConfig.SHAPE_ARROW_COLOR.is_equal_approx(Color("#1A202C")),
		"Shapes arrows use dark ink"
	)
	_assert_true(
		GameConfig.SHAPE_DOT_COLOR.is_equal_approx(Color("#94A3B8")),
		"Shapes grid dots use the muted slate token"
	)
	_assert_eq_float(GameConfig.SHAPE_DOT_ALPHA, 0.16, "Shapes grid dots remain subtle")
	_assert_true(
		GameConfig.SHAPE_HINT_COLOR.is_equal_approx(Color("#2563EB")),
		"Shapes hint uses high-contrast cobalt"
	)
	_assert_true(
		GameConfig.SHAPE_BLOCKED_COLOR.is_equal_approx(Color("#DC2626")),
		"Shapes blocked feedback uses the dark-canvas red token"
	)
	var monochrome_lengths: Array[int] = [2, 5, 10, 18, 30]
	var expected_matte_colors: Array[Color] = [
		Color("#74B3CE"),
		Color("#76BA8E"),
		Color("#DEC06E"),
		Color("#DF8B4D"),
		Color("#E06366"),
	]
	var matte_colors: Array[Color] = []
	for i: int in range(monochrome_lengths.size()):
		var cell_count: int = monochrome_lengths[i]
		_assert_true(
			GameConfig.get_arrow_color(cell_count, true).is_equal_approx(GameConfig.SHAPE_ARROW_COLOR),
			"Shapes arrow length %d always uses dark ink" % cell_count
		)
		var matte_color: Color = GameConfig.get_arrow_color(cell_count, false)
		matte_colors.append(matte_color)
		_assert_true(
			matte_color.is_equal_approx(expected_matte_colors[i]),
			"unmasked arrow length %d keeps its existing matte tier color" % cell_count
		)
	for i: int in range(matte_colors.size()):
		for j: int in range(i + 1, matte_colors.size()):
			_assert_true(
				not matte_colors[i].is_equal_approx(matte_colors[j]),
				"Infinite/Grids retains five distinct matte tier colors"
			)
	_assert_true(
		GameConfig.get_hint_color(true).is_equal_approx(GameConfig.SHAPE_HINT_COLOR),
		"Shapes hint helper returns cobalt"
	)
	_assert_true(
		not GameConfig.get_hint_color(true).is_equal_approx(GameConfig.SHAPE_BOARD_BG)
		and not GameConfig.get_hint_color(true).is_equal_approx(GameConfig.SHAPE_ARROW_COLOR),
		"Shapes hint remains visible against both paper and ink"
	)
	_assert_true(
		GameConfig.get_hint_color(false).is_equal_approx(GameConfig.HINT_COLOR),
		"unmasked-board hint remains soft white"
	)
	_assert_true(
		GameConfig.get_blocked_color(true).is_equal_approx(GameConfig.SHAPE_BLOCKED_COLOR),
		"Shapes blocked helper returns crimson"
	)
	_assert_true(
		GameConfig.get_blocked_color(false).is_equal_approx(GameConfig.ERROR_COLOR),
		"unmasked-board blocked helper remains bright red"
	)

	_assert_eq_float(GameConfig.BOARD_CELL_GAP, 0.0, "maze row and column gap is zero")
	_assert_true(
		GameConfig.ARROW_STROKE_RATIO >= 0.18 and GameConfig.ARROW_STROKE_RATIO <= 0.26,
		"arrow track thickness stays in the fine-line range"
	)
	_assert_true(
		GameConfig.ARROW_STROKE_RATIO < 0.50,
		"parallel tracks retain positive clearance"
	)
	_assert_true(
		GameConfig.ARROW_HEAD_REACH_RATIO < 0.48,
		"arrowhead tip stays inside its own cell"
	)
	_assert_true(
		GameConfig.ARROW_TAIL_EXTEND_RATIO + 0.5 * GameConfig.ARROW_STROKE_RATIO < 0.48,
		"tail cap stays inside its own cell"
	)
	_assert_true(
		GameConfig.ARROW_STROKE_RATIO * GameConfig.HINT_WIDTH_SCALE < 0.50,
		"hint pulse keeps parallel tracks separated"
	)
	_assert_eq_float(GameConfig.GRID_DOT_ALPHA, 0.18, "regular grid dots are subtle")
	_assert_eq_float(GameConfig.SILHOUETTE_DOT_ALPHA, 0.08, "silhouette grid dots remain ultra-faint")
	_assert_eq_float(GameConfig.BOARD_CARD_PADDING_RATIO, 0.35, "board frame padding is centralized")

	var expected_colors: Array[Color] = [
		Color("#74B3CE"),
		Color("#76BA8E"),
		Color("#DEC06E"),
		Color("#DF8B4D"),
		Color("#E06366"),
	]
	var lengths: Array[int] = [2, 4, 7, 13, 23]
	var arrows: Array[ArrowData] = []
	for i: int in range(lengths.size()):
		var cells: Array[Vector2i] = []
		for x: int in range(lengths[i]):
			cells.append(Vector2i(x, i))
		arrows.append(ArrowData.new(i + 1, Vector2i.RIGHT, cells))

	var board_view: BoardView = BoardView.new()
	root.add_child(board_view)
	board_view.build_board(LevelData.new(1, 24, 5, 3, arrows), Vector2(720.0, 1280.0))
	_assert_true(not board_view.is_shape_board, "unmasked board remains in the Infinite/Grids visual theme")
	var dark_board_style: StyleBoxFlat = board_view._get_board_style()
	_assert_true(
		dark_board_style.bg_color.is_equal_approx(GameConfig.BOARD_SURFACE)
		and dark_board_style.border_color.is_equal_approx(GameConfig.BOARD_BORDER),
		"unmasked board retains its original dark card and border"
	)
	var first_arrow: ArrowView = board_view._arrow_views[1]
	var cell_size: float = board_view._cell_size
	_assert_eq_float(
		first_arrow._line.width,
		cell_size * GameConfig.ARROW_STROKE_RATIO,
		"ArrowView uses the centralized maze stroke width"
	)
	_assert_eq_int(
		first_arrow._line.get_point_count(),
		first_arrow.cells.size() + 3,
		"ArrowView preallocates line points including the tail elbow"
	)
	_assert_true(
		first_arrow._line.get_point_position(0).is_equal_approx(
			Vector2((0.5 - GameConfig.ARROW_TAIL_EXTEND_RATIO) * cell_size, 0.5 * cell_size)
		),
		"tail extends backward along the first segment"
	)
	var line_end: Vector2 = first_arrow._line.get_point_position(
		first_arrow._line.get_point_count() - 1
	)
	var expected_base_x: float = (
		1.5 + GameConfig.ARROW_HEAD_REACH_RATIO - GameConfig.ARROW_HEAD_LENGTH_RATIO
	) * cell_size
	_assert_true(
		line_end.is_equal_approx(Vector2(expected_base_x, 0.5 * cell_size)),
		"shaft terminates at the arrowhead base"
	)
	_assert_eq_int(first_arrow._head.polygon.size(), 3, "arrowhead is a crisp triangle")
	_assert_eq_float(
		first_arrow._head.polygon[0].x,
		GameConfig.ARROW_HEAD_REACH_RATIO * cell_size,
		"arrowhead tip uses the configured reach"
	)
	_assert_eq_float(
		first_arrow._head.polygon[1].x,
		(GameConfig.ARROW_HEAD_REACH_RATIO - GameConfig.ARROW_HEAD_LENGTH_RATIO) * cell_size,
		"arrowhead base meets the shaft endpoint"
	)
	_assert_eq_float(
		first_arrow._head.polygon[1].y,
		-GameConfig.ARROW_HEAD_WIDTH_RATIO * cell_size * 0.5,
		"arrowhead base width uses its configured ratio"
	)
	var second_arrow: ArrowView = board_view._arrow_views[2]
	_assert_eq_float(
		second_arrow._line.get_point_position(0).y - first_arrow._line.get_point_position(0).y,
		cell_size,
		"parallel arrow rows use a gapless cell stride"
	)
	for i: int in range(lengths.size()):
		_assert_true(
			GameConfig.get_arrow_tier_color(lengths[i]).is_equal_approx(expected_colors[i]),
			"length %d maps to its specified matte tier color" % lengths[i]
		)
		var arrow_view: ArrowView = board_view._arrow_views[i + 1]
		_assert_true(
			arrow_view.get_base_color().is_equal_approx(expected_colors[i]),
			"BoardView assigns the tier color for length %d" % lengths[i]
		)

	_assert_true(GameConfig.ERROR_COLOR.is_equal_approx(Color("#FF3B3B")), "blocked color is high-contrast red")
	_assert_true(
		GameConfig.BLOCKED_IMPACT_COLOR.is_equal_approx(Color("#FFE4E4")),
		"blocked impact starts at pale red peak"
	)
	_assert_true(GameConfig.HINT_COLOR.is_equal_approx(Color("#F8FAFC")), "hint color is near-white")

	board_view.play_arrow_bump(1)
	var bumped_view: ArrowView = board_view._arrow_views[1]
	_assert_true(
		bumped_view._line.default_color.is_equal_approx(Color("#FFE4E4")),
		"blocked bump starts with the impact peak"
	)
	_assert_true(
		bumped_view._head.color.is_equal_approx(Color("#FFE4E4")),
		"blocked arrow head starts with the impact peak"
	)
	board_view.clear_board()
	root.remove_child(board_view)
	board_view.queue_free()

	var shape_mask: PackedByteArray = PackedByteArray()
	shape_mask.resize(25)
	shape_mask.fill(1)
	var shape_arrows: Array[ArrowData] = [
		ArrowData.new(1, Vector2i.RIGHT, [Vector2i(1, 1), Vector2i(2, 1)])
	]
	var shape_level: LevelData = LevelData.new(
		1,
		5,
		5,
		3,
		shape_arrows,
		shape_mask,
		"shape",
		"heart"
	)
	var shape_view: BoardView = BoardView.new()
	root.add_child(shape_view)
	shape_view.build_board(shape_level, Vector2(720.0, 1280.0))
	_assert_true(shape_view.is_shape_board, "a nonempty active mask selects the Shapes visual theme")
	var shape_arrow_view: ArrowView = shape_view._arrow_views[1]
	_assert_true(
		shape_arrow_view.get_base_color().is_equal_approx(GameConfig.SHAPE_ARROW_COLOR),
		"masked arrows render in uniform dark ink"
	)
	var shape_board_style: StyleBoxFlat = shape_view._get_board_style()
	_assert_true(
		shape_board_style.bg_color.is_equal_approx(GameConfig.SHAPE_BOARD_BG),
		"masked board card uses the white paper surface"
	)
	_assert_true(
		shape_board_style.border_color.is_equal_approx(GameConfig.SHAPE_BOARD_BORDER),
		"masked board card uses the paper border"
	)
	shape_view.show_hint(1, true)
	_assert_true(
		shape_arrow_view._line.default_color.is_equal_approx(GameConfig.SHAPE_HINT_COLOR),
		"masked arrow hint is visible cobalt"
	)
	shape_view.clear_hint()
	shape_view.play_arrow_bump(1)
	_assert_true(
		shape_arrow_view._line.default_color.is_equal_approx(GameConfig.SHAPE_BLOCKED_COLOR),
		"masked blocked feedback starts in crimson instead of pale red"
	)
	shape_view.clear_board()
	shape_view.build_board(shape_level, Vector2(720.0, 1280.0))
	var save_manager: Node = root.get_node_or_null("SaveManager")
	var saved_reduced_motion: bool = false
	if save_manager != null:
		saved_reduced_motion = bool(save_manager.get("reduced_motion"))
		save_manager.set("reduced_motion", false)
	shape_view.play_arrow_escape(1)
	var shape_sparks: EscapeSparksPool = shape_view.get_sparks_pool()
	_assert_true(
		shape_sparks._pool[0].color.is_equal_approx(GameConfig.SHAPE_ARROW_COLOR),
		"masked escape sparks use the monochrome arrow ink"
	)
	if save_manager != null:
		save_manager.set("reduced_motion", saved_reduced_motion)
	shape_view.clear_board()
	root.remove_child(shape_view)
	shape_view.queue_free()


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


func _test_shape_mask_vector_helpers() -> void:
	var square: PackedVector2Array = PackedVector2Array([
		Vector2(0.1, 0.1),
		Vector2(0.9, 0.1),
		Vector2(0.9, 0.9),
		Vector2(0.1, 0.9),
	])
	_assert_true(
		ShapeMasks.point_in_polygon(Vector2(0.5, 0.5), square),
		"even-odd polygon test includes an interior point"
	)
	_assert_true(
		not ShapeMasks.point_in_polygon(Vector2(0.95, 0.5), square),
		"even-odd polygon test excludes an exterior point"
	)
	var include_polys: Array[PackedVector2Array] = [square]
	var rasterized: PackedByteArray = ShapeMasks.rasterize_shape(4, 4, include_polys)
	_assert_eq_int(ShapeMasks.count_active_cells(rasterized), 16, "normalized cell centers rasterize within polygon")

	var with_tips: PackedByteArray = PackedByteArray([
		1, 1, 0, 0,
		0, 0, 0, 0,
		0, 0, 0, 0,
		0, 0, 0, 1,
	])
	var pruned: PackedByteArray = ShapeMasks.prune_isolated_cells(with_tips, 4, 4)
	_assert_eq_int(pruned[0], 1, "degree-one tip is preserved")
	_assert_eq_int(pruned[1], 1, "degree-one tip neighbor is preserved")
	_assert_eq_int(pruned[15], 0, "zero-neighbor orphan is removed")
	var orthogonal_line: PackedVector2Array = ArrowView.simplify_polyline(
		PackedVector2Array([Vector2.ZERO, Vector2(1.0, 1.0), Vector2(1.0, 2.0)])
	)
	for i: int in range(1, orthogonal_line.size()):
		var delta: Vector2 = orthogonal_line[i] - orthogonal_line[i - 1]
		_assert_true(
			absf(delta.x) < 0.001 or absf(delta.y) < 0.001,
			"polyline simplification orthogonalizes diagonal inputs"
		)


func _test_shape_border_masks() -> void:
		var staircase_mask: PackedByteArray = PackedByteArray()
		staircase_mask.resize(25)
		staircase_mask.fill(1)
		staircase_mask[0] = 0
		var staircase_border: PackedByteArray = LevelGenerator.compute_border_mask(
			staircase_mask,
			5,
			5
		)
		_assert_eq_int(staircase_border.size(), 25, "8-connected border mask matches its dimensions")
		_assert_eq_int(staircase_border[6], 1, "diagonal staircase neighbor marks the adjacent active cell as border")
		_assert_eq_int(staircase_border[12], 0, "deep interior cell stays outside the border")

		var found_shapes: Dictionary[String, bool] = {}
		for shape: Dictionary in ShapeMasks.get_random_shape_pool():
			var shape_id: String = str(shape["id"])
			if shape_id != "star" and shape_id != "heart" and shape_id != "knight":
				continue
			var width: int = int(shape["width"])
			var height: int = int(shape["height"])
			var mask: PackedByteArray = shape["mask"]
			var border: PackedByteArray = LevelGenerator.compute_border_mask(mask, width, height)
			var has_deep_interior: bool = false
			for cell_idx: int in range(mask.size()):
				if mask[cell_idx] != 0 and border[cell_idx] == 0:
					has_deep_interior = true
					break
			_assert_true(has_deep_interior, "%s has active deep-interior cells" % shape_id)
			found_shapes[shape_id] = true
		for shape_id: String in ["star", "heart", "knight"]:
			_assert_true(found_shapes.has(shape_id), "%s border mask was checked" % shape_id)


func _test_random_shapes_silhouette_generation() -> void:
	var pool: Array[Dictionary] = ShapeMasks.get_random_shape_pool()
	_assert_eq_int(pool.size(), 10, "Random Shapes pool contains 10 silhouettes")
	var actual_ids: PackedStringArray = PackedStringArray()
	for shape: Dictionary in pool:
		actual_ids.append(str(shape["id"]))
	var expected_ids: PackedStringArray = PackedStringArray([
		"star",
		"heart",
		"crown",
		"sword",
		"lightning",
		"rocket",
		"shield",
		"rook",
		"knight",
		"cat",
	])
	for expected_id: String in expected_ids:
		_assert_true(actual_ids.has(expected_id), "Random Shapes contains '%s'" % expected_id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 246813579
	var previous_id: String = ""
	for pick_idx: int in range(50):
		var picked: Dictionary = ShapeMasks.pick_random_shape(rng, previous_id)
		var picked_id: String = str(picked.get("id", ""))
		_assert_true(not picked_id.is_empty(), "random picker returns a silhouette")
		_assert_true(picked_id != previous_id, "random picker avoids the immediately previous silhouette")
		previous_id = picked_id

	var gen: LevelGenerator = LevelGenerator.new()
	for shape: Dictionary in pool:
		var shape_id: String = str(shape["id"])
		var label: String = str(shape["label"])
		var width: int = int(shape["width"])
		var height: int = int(shape["height"])
		var mask: PackedByteArray = shape["mask"]
		var active_cells: int = ShapeMasks.count_active_cells(mask)
		_assert_true(width >= 30 and width <= 36, "%s width is 30..36" % label)
		_assert_true(height >= 30 and height <= 36, "%s height is 30..36" % label)
		_assert_eq_int(mask.size(), width * height, "%s mask is rectangular" % label)
		_assert_true(active_cells >= 95, "%s has at least 95 active cells" % label)
		_assert_eq_bool(bool(shape["is_silhouette_pool"]), true, "%s is marked as a silhouette" % label)
		var isolated_count: int = 0
		for cell_idx: int in range(mask.size()):
			if mask[cell_idx] != 0 and _count_mask_neighbors(
				mask,
				width,
				height,
				cell_idx % width,
				cell_idx / width
			) == 0:
				isolated_count += 1
		_assert_eq_int(isolated_count, 0, "%s has no zero-neighbor orphan cells" % label)

		var components: Dictionary = _get_mask_components(mask, width, height)
		var component_ids: PackedInt32Array = components["ids"]
		var component_sizes: Array[int] = components["sizes"]
		for component_size: int in component_sizes:
			_assert_true(component_size >= 4, "%s has no tiny orphan regions" % label)
		if shape_id == "knight" or shape_id == "rook" or shape_id == "paw":
			_assert_true(component_sizes.size() >= 2, "%s has disconnected silhouette regions" % label)
		if shape_id == "knight" or shape_id == "rook":
			var pedestal_idx: int = int(floor(0.90 * float(height))) * width + int(floor(0.50 * float(width)))
			_assert_eq_int(mask[pedestal_idx], 1, "%s pedestal is active at its lower center" % label)
			var pedestal_component: int = component_ids[pedestal_idx]
			var pedestal_rows: int = 0
			for y: int in range(height):
				var has_pedestal_cell: bool = false
				for x: int in range(width):
					var cell_idx: int = y * width + x
					if component_ids[cell_idx] == pedestal_component:
						has_pedestal_cell = true
						break
				if has_pedestal_cell:
					pedestal_rows += 1
			_assert_true(pedestal_rows >= 3, "%s disconnected pedestal spans at least 3 rows" % label)
		if shape_id == "knight":
			var has_concave_throat: bool = false
			for y: int in range(int(floor(0.39 * float(height))), int(floor(0.47 * float(height)))):
				for x: int in range(int(floor(0.10 * float(width))), int(floor(0.30 * float(width)))):
					var overhang_idx: int = y * width + x
					var throat_idx: int = (y + 1) * width + x
					if mask[overhang_idx] != 0 and mask[throat_idx] == 0:
						has_concave_throat = true
						break
				if has_concave_throat:
					break
			_assert_true(has_concave_throat, "knight snout overhangs its empty concave throat")
		if shape_id == "cat":
			var left_cells: int = 0
			var right_cells: int = 0
			for y: int in range(height):
				for x: int in range(width):
					if mask[y * width + x] == 0:
						continue
					if x < width / 2:
						left_cells += 1
					else:
						right_cells += 1
			_assert_eq_int(left_cells, right_cells, "cat mask has balanced left/right active cells")
			var left_eye_idx: int = int(floor(0.46 * float(height))) * width + int(floor(0.34 * float(width)))
			var right_eye_idx: int = int(floor(0.46 * float(height))) * width + int(floor(0.66 * float(width)))
			_assert_eq_int(mask[left_eye_idx], 0, "cat left eye center is a void")
			_assert_eq_int(mask[right_eye_idx], 0, "cat right eye center is a void")

		var started_ms: int = Time.get_ticks_msec()
		var level: LevelData = gen.generate_random_shape_level(shape_id, width, height, mask, 1)
		var duration_ms: int = Time.get_ticks_msec() - started_ms
		var duplicate_level: LevelData = gen.generate_random_shape_level(shape_id, width, height, mask, 1)
		_assert_eq_bool(level.mode == "random_shapes", true, "%s generation preserves its mode" % label)
		_assert_eq_bool(level.shape_id == shape_id, true, "%s generation preserves its ID" % label)
		_assert_true(not level.arrows.is_empty(), "%s generated board contains arrows" % label)
		_assert_eq_bool(_serialize_arrows(level.arrows) == _serialize_arrows(duplicate_level.arrows), true, "%s generation is deterministic" % label)
		var border_coverage: float = _assert_masked_border_generation(
			level,
			mask,
			"%s seed 1" % label
		)

		var covered_components: PackedByteArray = PackedByteArray()
		covered_components.resize(component_sizes.size())
		covered_components.fill(0)
		var occupied: PackedByteArray = PackedByteArray()
		occupied.resize(width * height)
		occupied.fill(0)
		var short_count: int = 0
		var medium_count: int = 0
		var very_short_count: int = 0
		var long_count: int = 0
		var very_long_count: int = 0
		var large_cells: int = 0
		var filled_cells: int = 0
		var arrow_head_cells: PackedByteArray = PackedByteArray()
		arrow_head_cells.resize(width * height)
		arrow_head_cells.fill(0)
		var board: BoardState = BoardState.new()
		board.load_level(level)
		for arrow: ArrowData in level.arrows:
			_assert_arrow_polyline_orthogonal(arrow, "%s arrow %d" % [label, arrow.id])
			_assert_true(arrow.cells.size() >= 2, "%s arrows have at least two cells" % label)
			for cell: Vector2i in arrow.cells:
				var cell_is_in_bounds: bool = (
					cell.x >= 0
					and cell.y >= 0
					and cell.x < width
					and cell.y < height
				)
				_assert_eq_bool(cell_is_in_bounds, true, "%s arrow cell is in bounds" % label)
				if not cell_is_in_bounds:
					continue
				var cell_idx: int = cell.y * width + cell.x
				_assert_eq_int(mask[cell_idx], 1, "%s arrow cell remains on the active mask" % label)
				_assert_eq_int(occupied[cell_idx], 0, "%s arrow placement has no overlap" % label)
				occupied[cell_idx] = 1
				filled_cells += 1
				var component_id: int = component_ids[cell_idx]
				if component_id >= 0:
					covered_components[component_id] = 1
			if not arrow.cells.is_empty():
				var head_cell: Vector2i = arrow.cells[arrow.cells.size() - 1]
				arrow_head_cells[head_cell.y * width + head_cell.x] = 1
			var tier: int = LevelGenerator.classify_length_tier(arrow.cells.size(), true)
			_assert_true(tier >= 0, "%s arrow length belongs to one of the five tiers" % label)
			match tier:
				LevelGenerator.LengthTier.VERY_SHORT:
					very_short_count += 1
				LevelGenerator.LengthTier.SHORT:
					short_count += 1
				LevelGenerator.LengthTier.MEDIUM:
					medium_count += 1
				LevelGenerator.LengthTier.LONG:
					long_count += 1
					large_cells += arrow.cells.size()
				LevelGenerator.LengthTier.VERY_LONG:
					very_long_count += 1
					large_cells += arrow.cells.size()
		for component_idx: int in range(covered_components.size()):
			_assert_eq_int(covered_components[component_idx], 1, "%s island %d contains an arrow" % [label, component_idx])
		if shape_id == "star":
			var top_tip_idx: int = -1
			var top_tip_y: int = height
			var min_active_x: int = width
			var max_active_x: int = -1
			var left_cells: int = 0
			var right_cells: int = 0
			for y: int in range(height):
				for x: int in range(width):
					var cell_idx: int = y * width + x
					if mask[cell_idx] == 0:
						continue
					if x < width / 2:
						left_cells += 1
					elif x >= width / 2:
						right_cells += 1
					min_active_x = mini(min_active_x, x)
					max_active_x = maxi(max_active_x, x)
					if y < top_tip_y:
						top_tip_y = y
						top_tip_idx = cell_idx
			_assert_eq_int(left_cells, right_cells, "star mask has balanced left/right active cells")
			_assert_true(top_tip_idx >= 0, "star has an active top tip")
			if top_tip_idx >= 0:
				_assert_eq_int(occupied[top_tip_idx], 1, "star top tip is occupied by an arrow")
				var star_view: BoardView = BoardView.new()
				root.add_child(star_view)
				star_view.build_board(level, Vector2(720.0, 1280.0))
				_assert_eq_float(
					star_view._render_min_cell.x,
					float(min_active_x - 1),
					"star frame starts one cell before its active bounds"
				)
				_assert_eq_float(
					star_view._render_size_cells.x,
					float(max_active_x - min_active_x + 3),
					"star frame includes one cell of horizontal breathing room"
				)
				var top_cell: Vector2i = Vector2i(top_tip_idx % width, top_tip_idx / width)
				var top_world: Vector2 = star_view.to_global(
					(Vector2(top_cell) + Vector2(0.5, 0.5)) * star_view._cell_size
				)
				_assert_eq_int(
					star_view._pick_arrow_at(top_world),
					star_view._cell_to_arrow[top_tip_idx],
					"cropped rendering bounds preserve exact mask hit testing"
				)
				star_view.clear_board()
				root.remove_child(star_view)
				star_view.free()
		for tip_idx: int in range(mask.size()):
			if mask[tip_idx] == 0:
				continue
			var tip_x: int = tip_idx % width
			var tip_y: int = tip_idx / width
			if _count_mask_neighbors(mask, width, height, tip_x, tip_y) != 1:
				continue
			_assert_eq_int(arrow_head_cells[tip_idx], 1, "%s sharp tip is an arrowhead" % label)
			for arrow: ArrowData in level.arrows:
				if arrow.cells[arrow.cells.size() - 1] != Vector2i(tip_x, tip_y):
					continue
				for dir: Vector2i in CARDINAL_DIRS:
					var neck: Vector2i = Vector2i(tip_x, tip_y) - dir
					if (
						neck.x >= 0
						and neck.y >= 0
						and neck.x < width
						and neck.y < height
						and mask[neck.y * width + neck.x] != 0
					):
						_assert_eq_bool(
							arrow.direction == dir,
							true,
							"%s sharp tip faces directly outward" % label
						)
						break

		var min_tier_count: int = 2 if active_cells > 36 else 1
		_assert_true(short_count >= min_tier_count, "%s has required SHORT arrows" % label)
		_assert_true(medium_count >= min_tier_count, "%s has required MEDIUM arrows" % label)
		_assert_true(float(large_cells) <= float(active_cells) * 0.42, "%s large-arrow share is capped at 42%%" % label)
		_assert_true(
			float(filled_cells) / float(maxi(1, active_cells)) >= 0.93,
			"%s has at least 93%% active-cell fill" % label
		)
		_assert_true(duration_ms < 150, "%s generation completes in under 150 ms" % label)
		var ordered_board: BoardState = BoardState.new()
		ordered_board.load_level(level)
		for arrow: ArrowData in level.arrows:
			_assert_eq_bool(
				ordered_board.try_remove_arrow(arrow.id),
				true,
				"%s arrows escape in exact peel-construction order" % label
			)
		_assert_eq_bool(ordered_board.is_cleared(), true, "%s exact peel order clears the board" % label)
		var removal_count: int = 0
		while not board.is_cleared() and removal_count < level.arrows.size():
			var hint_id: int = board.get_hint_arrow_id()
			_assert_true(hint_id != BoardState.EMPTY_CELL, "%s has a guaranteed escapable arrow" % label)
			if hint_id == BoardState.EMPTY_CELL:
				break
			_assert_eq_bool(board.try_remove_arrow(hint_id), true, "%s hint arrow escapes" % label)
			removal_count += 1
		_assert_eq_bool(board.is_cleared(), true, "%s is solvable without self-blocking" % label)
		print(
			"[Random Shape] id=%s dims=%dx%d arrows=%d border=%.1f%% filled=%d/%d (%.1f%%) VS/S/M/L/VL=%d/%d/%d/%d/%d ms=%d"
			% [
				shape_id,
				width,
				height,
				level.arrows.size(),
				border_coverage * 100.0,
				filled_cells,
				active_cells,
				float(filled_cells) * 100.0 / float(maxi(1, active_cells)),
				very_short_count,
				short_count,
				medium_count,
				long_count,
				very_long_count,
				duration_ms,
			]
		)
		for seed_index: int in range(2, 6):
			_validate_random_shape_seed(
				gen,
				shape_id,
				label,
				width,
				height,
				mask,
				component_ids,
				component_sizes.size(),
				active_cells,
				seed_index
			)


func _assert_masked_border_generation(
	level: LevelData,
	mask: PackedByteArray,
	context: String
) -> float:
	var border_mask: PackedByteArray = LevelGenerator.compute_border_mask(
		mask,
		level.width,
		level.height
	)
	var border_total: int = 0
	var border_occupied: int = 0
	for cell_idx: int in range(border_mask.size()):
		if border_mask[cell_idx] != 0:
			border_total += 1

	var in_initial_border_phase: bool = true
	var initial_border_arrows: int = 0
	var occupied: PackedByteArray = PackedByteArray()
	occupied.resize(level.width * level.height)
	occupied.fill(0)
	for arrow: ArrowData in level.arrows:
		var entirely_border: bool = true
		for cell: Vector2i in arrow.cells:
			if (
				cell.x < 0
				or cell.y < 0
				or cell.x >= level.width
				or cell.y >= level.height
			):
				entirely_border = false
				continue
			var cell_idx: int = cell.y * level.width + cell.x
			occupied[cell_idx] = 1
			if border_mask[cell_idx] == 0:
				entirely_border = false
		if in_initial_border_phase and entirely_border:
			initial_border_arrows += 1
			for cell: Vector2i in arrow.cells:
				var cell_idx: int = cell.y * level.width + cell.x
				_assert_eq_int(border_mask[cell_idx], 1, "%s initial phase arrow stays on border" % context)
		else:
			in_initial_border_phase = false
	for cell_idx: int in range(border_mask.size()):
		if border_mask[cell_idx] != 0 and occupied[cell_idx] != 0:
			border_occupied += 1

	var coverage: float = float(border_occupied) / float(maxi(1, border_total))
	_assert_true(initial_border_arrows > 0, "%s begins with border-only phase arrows" % context)
	_assert_true(
		coverage >= 0.92,
		"%s occupies at least 92%% of border cells (%.1f%%)" % [context, coverage * 100.0]
	)
	return coverage


func _validate_random_shape_seed(
	gen: LevelGenerator,
	shape_id: String,
	label: String,
	width: int,
	height: int,
	mask: PackedByteArray,
	component_ids: PackedInt32Array,
	component_count: int,
	active_cells: int,
	seed_index: int
) -> void:
	var level: LevelData = gen.generate_random_shape_level(
		shape_id,
		width,
		height,
		mask,
		seed_index
	)
	_assert_true(not level.arrows.is_empty(), "%s seed %d generates arrows" % [label, seed_index])
	_assert_masked_border_generation(level, mask, "%s seed %d" % [label, seed_index])
	var covered_components: PackedByteArray = PackedByteArray()
	covered_components.resize(component_count)
	covered_components.fill(0)
	var occupied: PackedByteArray = PackedByteArray()
	occupied.resize(width * height)
	occupied.fill(0)
	var short_count: int = 0
	var medium_count: int = 0
	var large_cells: int = 0
	var filled_cells: int = 0
	var board: BoardState = BoardState.new()
	board.load_level(level)
	for arrow: ArrowData in level.arrows:
		for cell: Vector2i in arrow.cells:
			var valid_cell: bool = (
				cell.x >= 0
				and cell.y >= 0
				and cell.x < width
				and cell.y < height
			)
			_assert_eq_bool(valid_cell, true, "%s seed %d cell is in bounds" % [label, seed_index])
			if not valid_cell:
				continue
			var cell_idx: int = cell.y * width + cell.x
			_assert_eq_int(mask[cell_idx], 1, "%s seed %d has no void-cell leaks" % [label, seed_index])
			_assert_eq_int(occupied[cell_idx], 0, "%s seed %d arrows do not overlap" % [label, seed_index])
			occupied[cell_idx] = 1
			filled_cells += 1
			var component_id: int = component_ids[cell_idx]
			if component_id >= 0:
				covered_components[component_id] = 1
		var tier: int = LevelGenerator.classify_length_tier(arrow.cells.size(), true)
		if tier == LevelGenerator.LengthTier.SHORT:
			short_count += 1
		elif tier == LevelGenerator.LengthTier.MEDIUM:
			medium_count += 1
		elif tier == LevelGenerator.LengthTier.LONG or tier == LevelGenerator.LengthTier.VERY_LONG:
			large_cells += arrow.cells.size()
	for component_idx: int in range(covered_components.size()):
		_assert_eq_int(covered_components[component_idx], 1, "%s seed %d covers island %d" % [label, seed_index, component_idx])
	var min_tier_count: int = 2 if active_cells > 36 else 1
	_assert_true(short_count >= min_tier_count, "%s seed %d has required SHORT tier" % [label, seed_index])
	_assert_true(medium_count >= min_tier_count, "%s seed %d has required MEDIUM tier" % [label, seed_index])
	_assert_true(float(large_cells) <= float(active_cells) * 0.42, "%s seed %d large-arrow share is capped at 42%%" % [label, seed_index])
	_assert_true(
		float(filled_cells) / float(maxi(1, active_cells)) >= 0.93,
		"%s seed %d reaches 93%% fill" % [label, seed_index]
	)
	var ordered_board: BoardState = BoardState.new()
	ordered_board.load_level(level)
	for arrow: ArrowData in level.arrows:
		_assert_eq_bool(
			ordered_board.try_remove_arrow(arrow.id),
			true,
			"%s seed %d escapes in peel order" % [label, seed_index]
		)
	_assert_eq_bool(ordered_board.is_cleared(), true, "%s seed %d exact order clears" % [label, seed_index])
	var removals: int = 0
	while not board.is_cleared() and removals < level.arrows.size():
		var hint_id: int = board.get_hint_arrow_id()
		_assert_true(hint_id != BoardState.EMPTY_CELL, "%s seed %d remains solvable" % [label, seed_index])
		if hint_id == BoardState.EMPTY_CELL:
			break
		_assert_eq_bool(board.try_remove_arrow(hint_id), true, "%s seed %d escape succeeds" % [label, seed_index])
		removals += 1
	_assert_eq_bool(board.is_cleared(), true, "%s seed %d solves with no self-blocking" % [label, seed_index])


func _count_mask_neighbors(
	mask: PackedByteArray,
	width: int,
	height: int,
	x: int,
	y: int
) -> int:
	var count: int = 0
	if x > 0 and mask[y * width + x - 1] != 0:
		count += 1
	if x + 1 < width and mask[y * width + x + 1] != 0:
		count += 1
	if y > 0 and mask[(y - 1) * width + x] != 0:
		count += 1
	if y + 1 < height and mask[(y + 1) * width + x] != 0:
		count += 1
	return count


func _get_mask_components(mask: PackedByteArray, width: int, height: int) -> Dictionary:
	var ids: PackedInt32Array = PackedInt32Array()
	ids.resize(width * height)
	ids.fill(-1)
	var sizes: Array[int] = []
	var queue: PackedInt32Array = PackedInt32Array()
	queue.resize(width * height)
	for start_idx: int in range(mask.size()):
		if mask[start_idx] == 0 or ids[start_idx] != -1:
			continue
		var component_id: int = sizes.size()
		var read_idx: int = 0
		var write_idx: int = 1
		var component_size: int = 0
		queue[0] = start_idx
		ids[start_idx] = component_id
		while read_idx < write_idx:
			var cell_idx: int = queue[read_idx]
			read_idx += 1
			component_size += 1
			var cell: Vector2i = Vector2i(cell_idx % width, cell_idx / width)
			for dir: Vector2i in CARDINAL_DIRS:
				var next_cell: Vector2i = cell + dir
				if next_cell.x < 0 or next_cell.y < 0 or next_cell.x >= width or next_cell.y >= height:
					continue
				var next_idx: int = next_cell.y * width + next_cell.x
				if mask[next_idx] == 0 or ids[next_idx] != -1:
					continue
				ids[next_idx] = component_id
				queue[write_idx] = next_idx
				write_idx += 1
		sizes.append(component_size)
	return {"ids": ids, "sizes": sizes}


func _serialize_arrows(arrows: Array[ArrowData]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for arrow: ArrowData in arrows:
		var cells: PackedStringArray = PackedStringArray()
		for cell: Vector2i in arrow.cells:
			cells.append("%d,%d" % [cell.x, cell.y])
		parts.append("%d:%d:%s" % [arrow.id, arrow.direction.x * 2 + arrow.direction.y, ",".join(cells)])
	return "|".join(parts)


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
			var shape_started_usec: int = Time.get_ticks_usec()
			var shape_level: LevelData = gen_a.generate_shape_level(shape, idx)
			var shape_elapsed_ms: float = float(Time.get_ticks_usec() - shape_started_usec) / 1000.0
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
			var border_coverage: float = _assert_masked_border_generation(
				shape_level,
				shape.shape_mask,
				"shape %s #%d" % [shape.id, idx]
			)
			if idx == 1:
				print(
					"[Shape] id=%s border=%.1f%% filled=%d/%d (%.1f%%) ms=%.2f"
					% [
						shape.id,
						border_coverage * 100.0,
						occupied_cells,
						shape.get_playable_count(),
						float(occupied_cells) * 100.0 / float(maxi(1, shape.get_playable_count())),
						shape_elapsed_ms,
					]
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
	home_view.random_shapes_selected.connect(_on_random_shapes_signal_for_test)
	home_view.show_shape_picker(shapes, counts, 7)
	_assert_eq_int(home_view.get_shape_card_count(), 6, "Shape picker creates 6 shape cards")
	_assert_true(home_view.get_random_shapes_card_min_height() >= 56.0, "Random Shapes card meets minimum touch height")
	_assert_eq_bool(
		home_view.get_random_shapes_badge_text() == (GameConfig.TEXT_BADGE_CLEARED_FMT % 7),
		true,
		"Random Shapes card displays its live clear count"
	)
	home_view.press_random_shapes_for_test()
	_assert_eq_int(_random_shapes_signal_count, 1, "Random Shapes card emits its selection signal")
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
	var void_cell_center: Vector2 = board_view.to_global(Vector2(4.5, 0.5) * board_view._cell_size)
	_assert_eq_int(board_view._pick_arrow_at(void_cell_center), -1, "masked void tap never selects an arrow")
	board_view.clear_board()
	root.remove_child(board_view)
	board_view.free()


func _on_random_shapes_signal_for_test() -> void:
	_random_shapes_signal_count += 1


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
		if sz == 16:
			for arrow: ArrowData in level.arrows:
				_assert_arrow_polyline_orthogonal(arrow, "16x16 grid arrow %d" % arrow.id)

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


func _assert_arrow_polyline_orthogonal(arrow: ArrowData, label: String) -> void:
	var points: PackedVector2Array = ArrowView.build_simplified_polyline(
		arrow.cells,
		arrow.direction
	)
	_assert_true(points.size() >= 2, "%s builds a trimmed polyline" % label)
	for i: int in range(1, points.size()):
		var delta: Vector2 = points[i] - points[i - 1]
		_assert_true(
			absf(delta.x) < 0.001 or absf(delta.y) < 0.001,
			"%s has strictly axis-aligned segments" % label
		)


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

	for level_number: int in range(2, 26):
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
	_assert_true(panel.bg_color.is_equal_approx(ThemePalette.get_palette("black")["surface"] as Color), "UIStyles.make_panel_surface uses ThemePalette surface")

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
		[1, 4],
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
	mgr.record_shape_clear("random")
	mgr.record_grid_clear("16x16")
	_assert_eq_int(mgr.current_level, 10, "random shape clear does not change Infinite progression")

	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_int(reloaded.get_shape_clear_count("heart"), 1, "record_shape_clear('heart') persists")
	_assert_eq_int(reloaded.get_shape_clear_count("random"), 1, "record_shape_clear('random') persists")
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


func _collect_gd_files(dir_path: String, out_files: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var full_path: String = "%s/%s" % [dir_path, entry]
			if dir.current_is_dir():
				_collect_gd_files(full_path, out_files)
			elif entry.ends_with(".gd"):
				out_files.append(full_path)
		entry = dir.get_next()
	dir.list_dir_end()


func _test_android_back_navigation() -> void:
	# 1. project.godot explicitly disables quit_on_go_back
	var cfg: ConfigFile = ConfigFile.new()
	_assert_eq_int(cfg.load("res://project.godot"), OK, "project.godot loads for Back check")
	_assert_eq_bool(
		bool(cfg.get_value("application", "config/quit_on_go_back", true)),
		false,
		"project.godot sets application/config/quit_on_go_back=false"
	)

	# 2. Exactly 1 script in src/ handles NOTIFICATION_WM_GO_BACK_REQUEST
	var src_files: Array[String] = []
	_collect_gd_files("res://src", src_files)
	var go_back_handlers: Array[String] = []
	for path: String in src_files:
		var text: String = FileAccess.get_file_as_string(path)
		if text.contains("NOTIFICATION_WM_GO_BACK_REQUEST"):
			go_back_handlers.append(path)
	_assert_eq_int(go_back_handlers.size(), 1, "exactly 1 script in src/ handles NOTIFICATION_WM_GO_BACK_REQUEST")
	if not go_back_handlers.is_empty():
		_assert_eq_bool(
			go_back_handlers[0] == "res://src/features/game/game_controller.gd",
			true,
			"GameController is the sole NOTIFICATION_WM_GO_BACK_REQUEST handler"
		)

	# 3. Strict top-down Back priority stack
	_assert_eq_int(
		BackNavigation.resolve_back_action(true, true, true, true, true, true, true, true),
		BackNavigation.BackAction.CLOSE_QUIT_POPUP,
		"priority 1: QuitPopup closes first"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, true, true, true, true, true, true, true),
		BackNavigation.BackAction.CLOSE_SETTINGS_MODAL,
		"priority 2: Settings modal closes"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, false, true, true, true, true, true, true),
		BackNavigation.BackAction.CLOSE_LEVELS_MODAL,
		"priority 3: Levels modal closes"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, false, false, true, true, true, true, true),
		BackNavigation.BackAction.DISMISS_RESULT_POPUP_TO_ORIGIN,
		"priority 4: Result popup returns to origin"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, false, false, false, true, true, true, true),
		BackNavigation.BackAction.CANCEL_GENERATION_TO_ORIGIN,
		"priority 5: Generating overlay cancels to origin"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, false, false, false, false, true, true, true),
		BackNavigation.BackAction.RETURN_GAMEPLAY_TO_ORIGIN,
		"priority 6: Gameplay returns to origin"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, false, false, false, false, false, true, true),
		BackNavigation.BackAction.RETURN_SUBMENU_TO_HOME,
		"priority 7: Submenu returns to Home"
	)
	_assert_eq_int(
		BackNavigation.resolve_back_action(false, false, false, false, false, false, false, true),
		BackNavigation.BackAction.OPEN_QUIT_POPUP,
		"priority 8: Home opens QuitPopup (never direct quit)"
	)


func _test_infinite_map_layout_and_stars() -> void:
	var w: float = 720.0
	var step: float = 128.0
	var top_pad: float = 130.0
	var bot_pad: float = 160.0
	var total: int = InfiniteMapLayout.get_display_level_count(85)
	_assert_eq_int(total, 100, "display count adds 15 lookahead levels")
	_assert_eq_int(InfiniteMapLayout.get_display_level_count(1), 20, "display count minimum is 20")

	var prev_y: float = INF
	for lvl: int in range(1, total + 1):
		var pos: Vector2 = InfiniteMapLayout.get_node_position(lvl, total, w, step, top_pad, bot_pad)
		_assert_true(pos.y < prev_y, "level %d y strictly decreases (climbs upward)" % lvl)
		if lvl > 1:
			_assert_true(prev_y - pos.y >= step - 0.5, "level %d keeps vertical spacing" % lvl)
		_assert_true(pos.x >= 0.15 * w and pos.x <= 0.85 * w, "level %d x within safe horizontal band" % lvl)
		var hit: int = InfiniteMapLayout.hit_test_level(pos, total, w, step, top_pad, bot_pad, 48.0)
		_assert_eq_int(hit, lvl, "hit_test_level hits exact center of level %d" % lvl)
		prev_y = pos.y

	var miss: int = InfiniteMapLayout.hit_test_level(Vector2(10.0, 10.0), total, w, step, top_pad, bot_pad, 48.0)
	_assert_eq_int(miss, 0, "hit_test_level returns 0 in empty space")

	_assert_eq_string_or_val(InfiniteMapLayout.get_tier_milestone_label(1), "5×5 · Ignition", "milestone L1")
	_assert_eq_string_or_val(InfiniteMapLayout.get_tier_milestone_label(4), "6×6 · Orbit", "milestone L4")
	_assert_eq_string_or_val(InfiniteMapLayout.get_tier_milestone_label(9), "7×7 · Nebula", "milestone L9")
	_assert_eq_string_or_val(InfiniteMapLayout.get_tier_milestone_label(16), "8×8 · Deep Space", "milestone L16")
	_assert_eq_string_or_val(InfiniteMapLayout.get_tier_milestone_label(26), "9×9 · Endless", "milestone L26")
	_assert_eq_string_or_val(InfiniteMapLayout.get_tier_milestone_label(5), "", "non-milestone empty")

	# Backwards-compatible migration & best-star retention
	_cleanup_test_save()
	var legacy_cfg: ConfigFile = ConfigFile.new()
	legacy_cfg.set_value("progress", "current_level", 5)
	legacy_cfg.save(TEST_SAVE_PATH)

	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_int(mgr.get_infinite_level_stars(3), 0, "missing infinite_level_stars defaults to 0")
	mgr.record_infinite_clear(3, 3)
	mgr.record_infinite_clear(3, 1)
	_assert_eq_int(mgr.get_infinite_level_stars(3), 3, "retains best star rating (3 over 1)")
	mgr.free()

	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_int(reloaded.get_infinite_level_stars(3), 3, "infinite_level_stars persists across reload")
	reloaded.free()
	_cleanup_test_save()


func _test_infinite_map_anr_and_zero_size() -> void:
	var t0: int = Time.get_ticks_usec()

	# Zero/degenerate inputs must stay finite and bounded
	for highest: int in [1, 500]:
		var total: int = InfiniteMapLayout.get_display_level_count(highest)
		var ch: float = InfiniteMapLayout.get_canvas_height(total, 0.0, 130.0, 160.0)
		_assert_true(is_finite(ch) and ch > 0.0, "canvas height finite for highest=%d" % highest)
		var pos: Vector2 = InfiniteMapLayout.get_node_position(highest, total, 0.0, 0.0, 130.0, 160.0)
		_assert_true(is_finite(pos.x) and is_finite(pos.y), "node position finite for zero size")
		var hit: int = InfiniteMapLayout.hit_test_level(pos, total, 0.0, 0.0, 130.0, 160.0, 48.0)
		_assert_eq_int(hit, highest, "hit_test safe for zero width/step")

	var map_view: InfiniteMapView = InfiniteMapView.new()
	root.add_child(map_view)
	map_view.show_map(1, {}, false)
	_assert_eq_bool(map_view.get_loaded_level_bounds_for_test() == Vector2i(1, 50), true, "highest=1 loads strictly page 0 (1..50)")
	map_view.show_map(73, {}, true)
	_assert_eq_bool(map_view.get_loaded_level_bounds_for_test() == Vector2i(51, 100), true, "highest=73 loads strictly page 1 (51..100)")
	map_view.show_map(500, {3: 3, 250: 2}, true)
	map_view.hide_map()
	root.remove_child(map_view)
	map_view.free()

	# Pagination constants & exact pixel-anchor preservation across page boundaries
	_assert_eq_int(InfiniteMapLayout.PAGE_SIZE, 50, "PAGE_SIZE is 50")
	_assert_eq_bool(InfiniteMapLayout.get_page_bounds(0) == Vector2i(1, 50), true, "page 0 bounds 1..50")
	_assert_eq_bool(InfiniteMapLayout.get_page_bounds(1) == Vector2i(51, 100), true, "page 1 bounds 51..100")

	var pos_10: Vector2 = InfiniteMapLayout.get_node_position_in_window(10, 1, 50, 720.0)
	var no_pag: Dictionary = InfiniteMapLayout.evaluate_pagination(pos_10.y - 400.0, 800.0, 0, 0)
	_assert_eq_bool(bool(no_pag["changed"]), false, "viewing level 10 does not load page 1")

	var pos_26_before: Vector2 = InfiniteMapLayout.get_node_position_in_window(26, 1, 50, 720.0)
	var scroll_26_before: float = pos_26_before.y - 400.0
	var pag_up: Dictionary = InfiniteMapLayout.evaluate_pagination(scroll_26_before, 800.0, 0, 0)
	_assert_eq_bool(bool(pag_up["changed"]), true, "level 26 triggers page 1 prefetch")
	_assert_eq_int(int(pag_up["start_page"]), 0, "keeps page 0 loaded")
	_assert_eq_int(int(pag_up["end_page"]), 1, "loads page 1")
	_assert_eq_float(float(pag_up["scroll_delta_y"]), 50.0 * InfiniteMapLayout.VERTICAL_STEP, "exact scroll_delta_y")
	var pos_26_after: Vector2 = InfiniteMapLayout.get_node_position_in_window(26, 1, 100, 720.0)
	var screen_y_before: float = pos_26_before.y - scroll_26_before
	var screen_y_after: float = pos_26_after.y - (scroll_26_before + float(pag_up["scroll_delta_y"]))
	_assert_true(absf(screen_y_before - screen_y_after) < 0.01, "on-screen pixel Y identical across pagination")

	var pos_76: Vector2 = InfiniteMapLayout.get_node_position_in_window(76, 1, 100, 720.0)
	var pag_trim: Dictionary = InfiniteMapLayout.evaluate_pagination(pos_76.y - 400.0, 800.0, 0, 1)
	_assert_eq_bool(bool(pag_trim["changed"]), true, "level 76 loads page 2")
	_assert_eq_int(int(pag_trim["start_page"]), 1, "trims page 0 to cap MAX_LOADED_PAGES=2")
	_assert_eq_int(int(pag_trim["end_page"]), 2, "loads page 2")

	var pos_70_down: Vector2 = InfiniteMapLayout.get_node_position_in_window(70, 51, 150, 720.0)
	var pag_down: Dictionary = InfiniteMapLayout.evaluate_pagination(pos_70_down.y - 400.0, 800.0, 1, 2)
	_assert_eq_bool(bool(pag_down["changed"]), true, "scrolling down into page 1 reloads page 0")
	_assert_eq_int(int(pag_down["start_page"]), 0, "reloads page 0")
	_assert_eq_int(int(pag_down["end_page"]), 1, "trims page 2")

	var elapsed_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_assert_true(elapsed_ms < 100.0, "InfiniteMap open/resize/cull completes in < 100 ms (got %.2f ms)" % elapsed_ms)


func _test_infinite_map_real_layout() -> void:
	var host: Control = Control.new()
	host.size = Vector2(1080.0, 2400.0)
	root.add_child(host)

	var map_view: InfiniteMapView = InfiniteMapView.new()
	host.add_child(map_view)
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.open_for_frontier(2)

	# Trigger container layout pass in headless tree
	var canvas: InfiniteMapView._InfiniteMapCanvas = map_view._canvas
	canvas.size = Vector2(1080.0, 2200.0)
	canvas._on_canvas_resized()
	var play_btn: Button = map_view._play_frontier_btn
	var back_btn: Button = map_view._back_btn
	var best_pill: Control = map_view._best_pill_label.get_parent() as Control
	var bounds: Vector2i = map_view.get_loaded_level_bounds_for_test()
	var vis: Vector2i = InfiniteMapLayout.get_visible_level_range(
		canvas._scroll_y,
		canvas.size.y,
		bounds.x,
		bounds.y
	)
	_assert_true(vis.x <= 1 and vis.y >= 2, "visible range includes levels 1 and 2")
	var pos_2: Vector2 = InfiniteMapLayout.get_node_position_in_window(2, bounds.x, bounds.y, canvas.size.x)
	var screen_y_2: float = pos_2.y - canvas._scroll_y
	_assert_true(
		screen_y_2 >= 0.0 and screen_y_2 <= canvas.size.y,
		"Level 2 screen Y (%.1f) visible inside viewport" % screen_y_2
	)
	_assert_true(play_btn != null, "Play Level button exists")
	_assert_true(back_btn != null, "Back button exists")
	_assert_true(best_pill != null, "Best pill exists")
	_assert_eq_string_or_val(play_btn.text, "Play Level 2", "Play button shows frontier level 2")

	host.remove_child(map_view)
	map_view.free()
	root.remove_child(host)
	host.free()


func _test_infinite_map_kinetic_physics() -> void:
	# 1. Exponential inertia decay converges monotonically to 0.0 within 2.5s
	for dt: float in [1.0 / 60.0, 1.0 / 30.0]:
		var vel: float = 2400.0
		var steps: int = int(ceil(2.5 / dt))
		var prev_vel: float = vel
		for _i: int in range(steps):
			vel *= exp(-InfiniteMapView.INERTIA_DECAY_RATE * dt)
			_assert_true(is_finite(vel) and vel >= 0.0 and vel <= prev_vel, "inertia decays monotonically")
			prev_vel = vel
			if absf(vel) < InfiniteMapView.MIN_COAST_VELOCITY:
				vel = 0.0
				break
		_assert_eq_float(vel, 0.0, "inertia converges to 0.0 within 2.5s (dt=%.4f)" % dt)

	# 2. Rolling-window velocity estimator (steady drag vs stale pause)
	var map_view: InfiniteMapView = InfiniteMapView.new()
	root.add_child(map_view)
	var canvas: InfiniteMapView._InfiniteMapCanvas = map_view._canvas
	canvas.record_drag_sample(-20.0, 1.00)
	canvas.record_drag_sample(-20.0, 1.02)
	canvas.record_drag_sample(-20.0, 1.04)
	var v_steady: float = canvas.compute_release_velocity(1.05)
	_assert_true(v_steady > 500.0 and v_steady <= InfiniteMapView.MAX_VELOCITY, "steady upward flick velocity positive")
	var v_stale: float = canvas.compute_release_velocity(1.20)
	_assert_eq_float(v_stale, 0.0, "stale pause > 0.08s returns 0.0 velocity")

	root.remove_child(map_view)
	map_view.free()


func _collect_visible_labels(node: Node, out_labels: Array[Label]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Label:
		out_labels.append(node as Label)
	for child: Node in node.get_children():
		_collect_visible_labels(child, out_labels)


func _test_grids_feature_flag_and_home_cleanup() -> void:
	_assert_eq_bool(GameConfig.ENABLE_GRIDS_MODE, false, "ENABLE_GRIDS_MODE is false")
	_assert_eq_bool(GameConfig.TEXT_RANDOM_SHAPES.contains("Random"), false, "TEXT_RANDOM_SHAPES has no 'Random'")
	_assert_eq_bool(GameConfig.TEXT_RANDOM_SHAPE_HUD_FMT.contains("Random"), false, "HUD format has no 'Random'")

	var home: HomeView = HomeView.new()
	root.add_child(home)
	home.show_home(3, 5, 2)
	_assert_eq_bool(home._grids_btn.visible, false, "Grids card is hidden when ENABLE_GRIDS_MODE=false")
	_assert_eq_bool(home._infinite_btn.visible, true, "Infinite card is visible")
	_assert_eq_bool(home._shapes_btn.visible, true, "Shapes card is visible")
	_assert_eq_bool(home._infinite_sub_label.visible, false, "Infinite card subtitle is hidden")
	_assert_eq_bool(home._shapes_sub_label.visible, false, "Shapes card subtitle is hidden")

	var visible_labels: Array[Label] = []
	_collect_visible_labels(home, visible_labels)
	for lbl: Label in visible_labels:
		_assert_eq_bool(lbl.text.contains("Random Shapes"), false, "no visible 'Random Shapes' label")
		_assert_eq_bool(lbl.text.contains("Random ·"), false, "no visible 'Random ·' label")

	root.remove_child(home)
	home.free()


func _test_infinite_map_milestone_clearance() -> void:
	var star_bottom_offset: float = 19.5 # star_y offset (13.0) + outer_r (6.5)
	var radius: float = InfiniteMapView.NODE_RADIUS
	var half_banner: float = 14.0
	for m: int in [1, 4, 9, 16, 26]:
		var node_m: Vector2 = InfiniteMapLayout.get_node_position_in_window(m, 1, 50, 720.0)
		var banner_y: float = InfiniteMapLayout.get_milestone_banner_y(m, 1, 50)
		var gap_above: float = (banner_y - half_banner) - (node_m.y + radius + star_bottom_offset)
		_assert_true(
			gap_above >= 16.0,
			"milestone %d banner top clears level stars by %.1f px (>= 16)" % [m, gap_above]
		)
		if m > 1:
			var node_prev: Vector2 = InfiniteMapLayout.get_node_position_in_window(m - 1, 1, 50, 720.0)
			var gap_below: float = (node_prev.y - radius) - (banner_y + half_banner)
			_assert_true(
				gap_below >= 20.0,
				"milestone %d banner bottom clears level %d circle by %.1f px (>= 20)" % [m, m - 1, gap_below]
			)

	# Hit-test across milestone gaps
	for lvl: int in range(1, 31):
		var pos: Vector2 = InfiniteMapLayout.get_node_position_in_window(lvl, 1, 50, 720.0)
		_assert_eq_int(
			InfiniteMapLayout.hit_test_level_in_window(pos, 1, 50, 720.0, InfiniteMapView.HIT_RADIUS),
			lvl,
			"hit_test exact center across milestone gaps for L%d" % lvl
		)


func _test_shapes_four_difficulties() -> void:
	var diffs: Array[int] = GameConfig.get_all_shape_difficulties()
	_assert_eq_int(diffs.size(), 4, "4 ShapeDifficulty tiers defined")

	var prev_scale: float = 0.0
	for d: int in diffs:
		var spec: Dictionary = GameConfig.get_shape_difficulty_spec(d)
		var sc: float = float(spec["scale"])
		_assert_true(sc > prev_scale, "difficulty %s scale strictly ascending" % str(spec["label"]))
		prev_scale = sc

	# 100 deterministic rolls hit all 4 difficulties and never repeat silhouette back-to-back
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 424242
	var seen_diffs: Dictionary[String, bool] = {}
	var last_id: String = ""
	for _i: int in range(100):
		var ch: Dictionary = ShapeMasks.pick_random_shape_challenge(rng, last_id)
		var cid: String = str(ch["id"])
		_assert_true(cid != last_id, "never repeats silhouette back-to-back")
		last_id = cid
		seen_diffs[str(ch["difficulty_id"])] = true
		_assert_true(int(ch["width"]) >= 20 and int(ch["width"]) <= 62, "scaled width in [20, 62]")
		_assert_true(int(ch["height"]) >= 20 and int(ch["height"]) <= 62, "scaled height in [20, 62]")

	for d_key: String in ["easy", "hard", "extreme", "god"]:
		_assert_true(seen_diffs.has(d_key), "100 rolls cover difficulty '%s'" % d_key)

	# Full 10 shapes x 4 difficulties generation matrix (40 boards)
	var gen: LevelGenerator = LevelGenerator.new()
	var pool: Array[Dictionary] = ShapeMasks.get_random_shape_pool()
	for d: int in diffs:
		var spec: Dictionary = GameConfig.get_shape_difficulty_spec(d)
		var min_fill: float = 1.0
		var sum_fill: float = 0.0
		var sum_arrows: float = 0.0
		var max_ms: float = 0.0
		for entry: Dictionary in pool:
			var sid: String = str(entry["id"])
			var s_info: Dictionary = ShapeMasks.get_shape_for_difficulty(sid, d)
			var w: int = int(s_info["width"])
			var h: int = int(s_info["height"])
			var mask: PackedByteArray = s_info["mask"]
			var active_cells: int = ShapeMasks.count_active_cells(mask)
			var t0: int = Time.get_ticks_usec()
			var lvl: LevelData = gen.generate_random_shape_level(sid, w, h, mask, 1, d)
			var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			if ms > max_ms:
				max_ms = ms
			var filled: int = 0
			for arrow: ArrowData in lvl.arrows:
				filled += arrow.cells.size()
				if d == GameConfig.ShapeDifficulty.EASY:
					_assert_true(
						arrow.cells.size() < LevelGenerator.VERY_LONG_MIN_LENGTH,
						"Easy %s produces 0 VERY_LONG arrows" % sid
					)
				for c: Vector2i in arrow.cells:
					_assert_eq_int(mask[c.y * w + c.x], 1, "%s/%s no void leak" % [sid, str(spec["id"])])
			var fill_ratio: float = float(filled) / float(maxi(1, active_cells))
			if fill_ratio < min_fill:
				min_fill = fill_ratio
			sum_fill += fill_ratio
			sum_arrows += float(lvl.arrows.size())
			_assert_true(fill_ratio >= 0.90, "%s/%s fill %.1f%% >= 90%%" % [sid, str(spec["id"]), fill_ratio * 100.0])
			_assert_eq_bool(_peel_level_solvable(lvl), true, "%s/%s solvable" % [sid, str(spec["id"])])

		print(
			"  [SHAPES-%s] min_fill=%.1f%% avg_fill=%.1f%% avg_arrows=%.1f max_ms=%.1f"
			% [str(spec["label"]).to_upper(), min_fill * 100.0, (sum_fill / float(pool.size())) * 100.0, sum_arrows / float(pool.size()), max_ms]
		)

	# SaveManager backwards-compatible shape_difficulty_clears migration
	_cleanup_test_save()
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("progress", "current_level", 2)
	legacy.save(TEST_SAVE_PATH)
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_int(mgr.get_shape_difficulty_clear_count("god"), 0, "missing shape_difficulty_clears defaults to 0")
	mgr.record_shape_difficulty_clear("god")
	mgr.free()
	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_int(reloaded.get_shape_difficulty_clear_count("god"), 1, "shape_difficulty_clears persists")
	reloaded.free()
	_cleanup_test_save()


func _test_story_mode() -> void:
	# 1. StoryProgression specs for levels 1..20
	for lvl: int in range(1, 21):
		var spec: Dictionary = StoryProgression.get_level_spec(lvl)
		var w: int = int(spec["width"])
		var h: int = int(spec["height"])
		var c: Rect2i = spec["chamber_rect"]
		_assert_true(w <= 62 and h <= 62, "Story L%d dims <= 62" % lvl)
		_assert_true(c.position.x >= 3 and c.position.y >= 3, "Story L%d outer ring >= 3 top/left" % lvl)
		_assert_true(w - (c.position.x + c.size.x) >= 3, "Story L%d outer ring >= 3 right" % lvl)
		_assert_true(h - (c.position.y + c.size.y) >= 3, "Story L%d outer ring >= 3 bottom" % lvl)
		if lvl == 1:
			_assert_eq_int(int(spec["event_type"]), StoryProgression.EventType.FLOOD_RESCUE, "Story L1 is FLOOD_RESCUE")

	# 2. ray_intersects_rect in all 4 directions
	var rect: Rect2i = Rect2i(4, 6, 6, 6)
	_assert_eq_bool(StoryProgression.ray_intersects_rect(Vector2i(2, 8), Vector2i.RIGHT, rect), true, "RIGHT hits rect")
	_assert_eq_bool(StoryProgression.ray_intersects_rect(Vector2i(11, 8), Vector2i.RIGHT, rect), false, "RIGHT past rect misses")
	_assert_eq_bool(StoryProgression.ray_intersects_rect(Vector2i(11, 8), Vector2i.LEFT, rect), true, "LEFT hits rect")
	_assert_eq_bool(StoryProgression.ray_intersects_rect(Vector2i(6, 2), Vector2i.DOWN, rect), true, "DOWN hits rect")
	_assert_eq_bool(StoryProgression.ray_intersects_rect(Vector2i(6, 14), Vector2i.UP, rect), true, "UP hits rect")
	_assert_eq_bool(StoryProgression.ray_intersects_rect(Vector2i(1, 2), Vector2i.DOWN, rect), false, "DOWN beside rect misses")

	# 3. Generate Story levels 1..12
	var gen: LevelGenerator = LevelGenerator.new()
	for lvl: int in range(1, 13):
		var spec: Dictionary = StoryProgression.get_level_spec(lvl)
		var w: int = int(spec["width"])
		var h: int = int(spec["height"])
		var chamber: Rect2i = spec["chamber_rect"]
		var mask: PackedByteArray = StoryProgression.build_chamber_mask(w, h, chamber)
		var active_cells: int = ShapeMasks.count_active_cells(mask)
		var t0: int = Time.get_ticks_usec()
		var level: LevelData = gen.generate_story_level(lvl)
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		var filled: int = 0
		for arrow: ArrowData in level.arrows:
			filled += arrow.cells.size()
			_assert_eq_bool(
				StoryProgression.ray_intersects_rect(arrow.get_head(), arrow.direction, chamber),
				false,
				"Story L%d arrow %d must not point into chamber" % [lvl, arrow.id]
			)
			for cell: Vector2i in arrow.cells:
				_assert_eq_int(mask[cell.y * w + cell.x], 1, "Story L%d no void leak" % lvl)
		var fill_ratio: float = float(filled) / float(maxi(1, active_cells))
		_assert_true(fill_ratio >= 0.93, "Story L%d fill %.1f%% >= 93%%" % [lvl, fill_ratio * 100.0])
		_assert_eq_bool(_peel_level_solvable(level), true, "Story L%d solvable" % lvl)
		print("  [STORY] L%d (%dx%d): fill=%.1f%% arrows=%d time=%.1f ms" % [lvl, w, h, fill_ratio * 100.0, level.arrows.size(), ms])

	# 4. SaveManager backwards-compatible story migration
	_cleanup_test_save()
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("progress", "current_level", 3)
	legacy.save(TEST_SAVE_PATH)
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_int(mgr.story_level_reached, 1, "legacy save defaults story_level_reached=1")
	_assert_eq_int(mgr.story_clears, 0, "legacy save defaults story_clears=0")
	mgr.record_story_clear(1)
	mgr.free()
	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_int(reloaded.story_level_reached, 2, "story_level_reached persists")
	_assert_eq_int(reloaded.story_clears, 1, "story_clears persists")
	reloaded.free()
	_cleanup_test_save()

	# 5. Home UI shows Infinite, Shapes, Story with zero subtitles & Grids hidden
	var home: HomeView = HomeView.new()
	root.add_child(home)
	home.show_home(1, 1, 0)
	_assert_eq_bool(home._infinite_btn.visible, true, "Home Infinite visible")
	_assert_eq_bool(home._shapes_btn.visible, true, "Home Shapes visible")
	_assert_eq_bool(home._story_btn.visible, true, "Home Story visible")
	_assert_eq_bool(home._grids_btn.visible, false, "Home Grids remains hidden")
	root.remove_child(home)
	home.free()

	# 6. Regression: StoryChamberView z-order below ResultPopup & Story Next/Retry routing
	var gc_src: String = FileAccess.get_file_as_string("res://src/features/game/game_controller.gd")
	_assert_true(gc_src.contains("_story_chamber_view.top_level = false"), "StoryChamberView top_level is false")
	_assert_true(gc_src.contains("_board_view.add_child(_story_chamber_view)"), "StoryChamberView parented inside BoardView (below UI CanvasLayer)")
	_assert_true(gc_src.contains("elif _active_mode == \"story\":\n\t\t\t\t_start_story_level(_active_story_level + 1)"), "Story Win -> Next advances to Story Level + 1")
	_assert_true(gc_src.contains("elif _active_mode == \"story\":\n\t\t_start_story_level(_active_story_level)"), "Story Fail/Restart replays active Story level")
	_assert_true(gc_src.contains("_story_chamber_view.hide_chamber()"), "Home/mode switch hides StoryChamberView")


func _test_economy_and_monetization() -> void:
	# 1. Win reward rules
	var r_story: Dictionary = EconomyConfig.get_win_rewards("story", true, 2)
	_assert_eq_int(int(r_story["hints"]), 1, "story hints reward")
	_assert_eq_int(int(r_story["retries"]), 1, "story retries reward")
	var r_inf_first: Dictionary = EconomyConfig.get_win_rewards("infinite", true, 1)
	_assert_eq_int(int(r_inf_first["hints"]), 1, "infinite first clear hints")
	_assert_eq_int(int(r_inf_first["retries"]), 1, "infinite first clear retries")
	var r_inf_replay3: Dictionary = EconomyConfig.get_win_rewards("infinite", false, 3)
	_assert_eq_int(int(r_inf_replay3["hints"]), 0, "infinite 3-heart replay hints")
	_assert_eq_int(int(r_inf_replay3["retries"]), 1, "infinite 3-heart replay retries")
	var r_inf_replay1: Dictionary = EconomyConfig.get_win_rewards("infinite", false, 1)
	_assert_eq_int(int(r_inf_replay1["hints"]), 0, "infinite 1-heart replay hints")
	_assert_eq_int(int(r_inf_replay1["retries"]), 0, "infinite 1-heart replay retries")
	var r_god: Dictionary = EconomyConfig.get_win_rewards("shapes", true, 3, "god")
	_assert_eq_int(int(r_god["hints"]), 2, "shapes god hints")
	_assert_eq_int(int(r_god["retries"]), 1, "shapes god retries")
	var r_easy: Dictionary = EconomyConfig.get_win_rewards("shapes", true, 3, "easy")
	_assert_eq_int(int(r_easy["hints"]), 0, "shapes easy hints")
	_assert_eq_int(int(r_easy["retries"]), 1, "shapes easy retries")

	# 2. SaveManager asset migration, spend, reject-below-zero & clamp
	_cleanup_test_save()
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("progress", "current_level", 4)
	legacy.save(TEST_SAVE_PATH)
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_int(mgr.hint_balance, EconomyConfig.STARTING_HINTS, "migrates missing hint_balance=5")
	_assert_eq_int(mgr.retry_balance, EconomyConfig.STARTING_RETRIES, "migrates missing retry_balance=5")
	_assert_eq_bool(mgr.spend_asset(EconomyConfig.AssetType.HINT, 3), true, "spend 3 hints ok")
	_assert_eq_int(mgr.hint_balance, 2, "2 hints remain")
	_assert_eq_bool(mgr.spend_asset(EconomyConfig.AssetType.HINT, 5), false, "rejects spending past 0")
	_assert_eq_int(mgr.hint_balance, 2, "balance unchanged on rejected spend")
	var granted: Dictionary = mgr.grant_assets(2000, 10)
	_assert_eq_int(mgr.hint_balance, EconomyConfig.MAX_ASSET_BALANCE, "hints clamped to MAX_ASSET_BALANCE")
	_assert_eq_int(int(granted["retries"]), 10, "granted retries exact")
	mgr.free()
	_cleanup_test_save()

	# 3. MonetizationService stub
	var svc: MonetizationService = MonetizationService.new()
	_assert_eq_bool(svc.is_ads_available(), false, "ads disabled by flag")
	_assert_eq_bool(svc.is_iap_available(), false, "iap disabled by flag")
	var reasons: Array[String] = []
	svc.action_unavailable.connect(func(r: String) -> void: reasons.append(r))
	svc.request_rewarded_ad(EconomyConfig.AssetType.HINT)
	svc.request_purchase("pack_starter")
	_assert_eq_int(reasons.size(), 2, "stub emits action_unavailable for ads & iap")


func _test_infinite_cap_200() -> void:
	_assert_eq_int(InfiniteProgression.MAX_LEVEL, 200, "MAX_LEVEL is 200")
	_assert_eq_int(InfiniteMapLayout.get_max_page_index(), 3, "max page index is 3 for 200 levels")
	_assert_eq_bool(InfiniteMapLayout.get_page_bounds(3) == Vector2i(151, 200), true, "page 3 bounds 151..200")
	_assert_eq_bool(InfiniteMapLayout.get_page_bounds(4) == Vector2i(151, 200), true, "page 4 clamps to 151..200")

	var pos_200: Vector2 = InfiniteMapLayout.get_node_position_in_window(200, 151, 200, 720.0)
	var pag_cap: Dictionary = InfiniteMapLayout.evaluate_pagination(pos_200.y - 400.0, 800.0, 2, 3)
	_assert_eq_bool(bool(pag_cap["changed"]), false, "page 3 at level 200 never loads page 4")

	var cap_y: float = InfiniteMapLayout.get_cap_banner_y(151, 200)
	var gap: float = (pos_200.y - InfiniteMapView.NODE_RADIUS) - (cap_y + 17.0)
	_assert_true(gap >= 20.0, "cap banner clears level 200 circle by %.1f px (>= 20)" % gap)

	_cleanup_test_save()
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	mgr.record_infinite_clear(200, 3)
	_assert_eq_int(mgr.highest_level_reached, 201, "clearing level 200 sets highest_level_reached=201")
	_assert_eq_int(mgr.get_infinite_level_stars(200), 3, "level 200 stores 3 stars")
	mgr.free()
	_cleanup_test_save()

	var map_view: InfiniteMapView = InfiniteMapView.new()
	root.add_child(map_view)
	map_view.show_map(201, {200: 3}, true)
	_assert_eq_bool(map_view.get_loaded_level_bounds_for_test() == Vector2i(151, 200), true, "highest=201 opens on final page 151..200")
	root.remove_child(map_view)
	map_view.free()


func _test_global_themes() -> void:
	_assert_eq_bool(ThemePalette.get_palette("black")["bg"] == Color("#000000"), true, "black theme bg is #000000")
	_assert_eq_bool(ThemePalette.get_palette("white")["bg"] == Color("#FFFFFF"), true, "white theme bg is #FFFFFF")
	_assert_eq_string_or_val(ThemePalette.sanitize_theme_id("invalid"), "black", "invalid theme falls back to black")

	for tid: String in ["black", "white"]:
		var p: Dictionary = ThemePalette.get_palette(tid)
		var bg: Color = p["bg"] as Color
		var board_bg: Color = p["board_bg"] as Color
		_assert_true(ThemePalette.contrast_ratio(p["text_primary"] as Color, bg) >= 15.0, "%s text_primary contrast >= 15" % tid)
		_assert_true(ThemePalette.contrast_ratio(p["cta_text"] as Color, p["cta_bg"] as Color) >= 15.0, "%s cta contrast >= 15" % tid)
		_assert_true(ThemePalette.contrast_ratio(p["mono_arrow"] as Color, board_bg) >= 15.0, "%s mono_arrow contrast >= 15" % tid)
		var tier_cols: Array = p["infinite_tier_colors"] as Array
		for col_v: Variant in tier_cols:
			var col: Color = col_v as Color
			_assert_true(ThemePalette.contrast_ratio(col, board_bg) >= 3.5, "%s tier color contrast >= 3.5" % tid)

	_cleanup_test_save()
	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("progress", "current_level", 1)
	legacy.save(TEST_SAVE_PATH)
	var mgr: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	mgr.load_save()
	_assert_eq_string_or_val(mgr.app_theme, "black", "legacy save defaults app_theme=black")
	var emitted: Array[String] = []
	mgr.theme_changed.connect(func(t: String) -> void: emitted.append(t))
	mgr.set_app_theme("white")
	_assert_eq_int(emitted.size(), 1, "theme_changed emitted once")
	_assert_eq_string_or_val(emitted[0], "white", "theme_changed emits 'white'")
	mgr.free()

	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_string_or_val(reloaded.app_theme, "white", "app_theme=white persists across reload")
	reloaded.free()
	_cleanup_test_save()

	# Verify zero hardcoded old navy hex strings remain in src/features/
	var feat_files: Array[String] = []
	_collect_gd_files("res://src/features", feat_files)
	for path: String in feat_files:
		var src: String = FileAccess.get_file_as_string(path)
		_assert_eq_bool(src.contains("0D192B"), false, "%s has no hardcoded #0D192B" % path)
		_assert_eq_bool(src.contains("16243A"), false, "%s has no hardcoded #16243A" % path)

	var gc_src: String = FileAccess.get_file_as_string("res://src/features/game/game_controller.gd")
	_assert_true(gc_src.contains("_build_theme_toggle_row()"), "Settings modal builds Theme toggle row")
	_assert_true(gc_src.contains("SaveManager.set_app_theme(ThemePalette.THEME_BLACK)"), "Black button sets THEME_BLACK")
	_assert_true(gc_src.contains("SaveManager.set_app_theme(ThemePalette.THEME_WHITE)"), "White button sets THEME_WHITE")


func _test_app_colors_and_light_contrast() -> void:
	var dark_c: AppColors = AppColors.dark()
	var light_c: AppColors = AppColors.light()
	_assert_true(dark_c == AppColors.of("black"), "AppColors.of('black') returns cached dark instance")
	_assert_true(light_c == AppColors.of("white"), "AppColors.of('white') returns cached light instance")
	_assert_eq_string_or_val(AppColors.sanitize_theme_id("INVALID"), AppColors.THEME_BLACK, "sanitize_theme_id falls back to black")
	_assert_eq_bool(dark_c.is_dark, true, "dark().is_dark is true")
	_assert_eq_bool(light_c.is_dark, false, "light().is_dark is false")

	for pair: Array in [[dark_c, "dark"], [light_c, "light"]]:
		var c: AppColors = pair[0] as AppColors
		var label: String = pair[1] as String
		_assert_true(AppColors.contrast_ratio(c.text_primary, c.bg) >= 15.0, "%s text_primary/bg >= 15" % label)
		_assert_true(AppColors.contrast_ratio(c.on_accent, c.accent) >= 15.0, "%s on_accent/accent >= 15" % label)
		_assert_true(AppColors.contrast_ratio(c.secondary_btn_text, c.secondary_btn_bg) >= 15.0, "%s secondary_btn_text/bg >= 15" % label)
		_assert_true(AppColors.contrast_ratio(c.mono_arrow, c.board_bg) >= 15.0, "%s mono_arrow/board_bg >= 15" % label)
		for idx: int in range(c.infinite_tier_colors.size()):
			var col: Color = c.infinite_tier_colors[idx]
			_assert_true(AppColors.contrast_ratio(col, c.board_bg) >= 4.5, "%s tier[%d] contrast >= 4.5" % [label, idx])

	# Verify HomeView & GearIcon source wire AppColors and apply_colors cleanly
	var gear_src: String = FileAccess.get_file_as_string("res://src/features/home/gear_icon.gd")
	_assert_true(gear_src.contains("func apply_colors("), "GearIcon exposes apply_colors()")
	var home_src: String = FileAccess.get_file_as_string("res://src/features/home/home_view.gd")
	_assert_true(home_src.contains("AppColors.of("), "HomeView uses AppColors.of()")
	_assert_true(home_src.contains("_gear_icon.apply_colors("), "HomeView updates GearIcon colors in apply_theme()")
	_assert_true(home_src.contains("_home_title_label"), "HomeView tracks _home_title_label for theme recolor")
	_assert_true(home_src.contains("_shapes_title_label"), "HomeView tracks _shapes_title_label for theme recolor")
	_assert_true(home_src.contains("_story_title_label"), "HomeView tracks _story_title_label for theme recolor")


func _test_tutorial_and_jit_tips() -> void:
	# 1. Pure 4x4 tutorial board integrity & solvability in scripted order [1, 3, 2, 4]
	var level: LevelData = TutorialScript.build_tutorial_level()
	_assert_eq_int(level.width, 4, "tutorial width == 4")
	_assert_eq_int(level.height, 4, "tutorial height == 4")
	_assert_eq_int(level.arrows.size(), 4, "tutorial has 4 arrows")

	var occupied: Dictionary = {}
	for arrow: ArrowData in level.arrows:
		_assert_true(arrow.cells.size() >= 2, "arrow %d has >= 2 cells" % arrow.id)
		for i: int in range(arrow.cells.size()):
			var cell: Vector2i = arrow.cells[i]
			_assert_true(cell.x >= 0 and cell.x < 4 and cell.y >= 0 and cell.y < 4, "arrow %d cell in bounds" % arrow.id)
			var key: String = "%d,%d" % [cell.x, cell.y]
			_assert_eq_bool(occupied.has(key), false, "no overlapping cells at %s" % key)
			occupied[key] = arrow.id
			if i > 0:
				var delta: Vector2i = cell - arrow.cells[i - 1]
				_assert_eq_int(absi(delta.x) + absi(delta.y), 1, "arrow %d step orthogonal" % arrow.id)

	var board: BoardState = TutorialScript.build_tutorial_board()
	var script_sm: TutorialScript = TutorialScript.new()

	# Step 0: accepts 1, ignores 2/3/4
	_assert_eq_int(script_sm.get_target_arrow_id(), 1, "step 0 target is 1")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(2)["action"]), "ignore", "step 0 ignores 2")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(3)["action"]), "ignore", "step 0 ignores 3")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(4)["action"]), "ignore", "step 0 ignores 4")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(1)["action"]), "allow_escape", "step 0 allows 1")
	_assert_eq_bool(board.try_remove_arrow(1), true, "board removes arrow 1")

	# Step 1: demo_blocked for 2 without advancing, allow_escape for 3
	_assert_eq_int(script_sm.get_target_arrow_id(), 3, "step 1 target is 3")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(2)["action"]), "demo_blocked", "step 1 demo_blocked on 2")
	_assert_eq_int(script_sm.step_index, 1, "demo_blocked does not advance step")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(3)["action"]), "allow_escape", "step 1 allows 3")
	_assert_eq_bool(board.try_remove_arrow(3), true, "board removes arrow 3")

	# Step 2: accepts 2
	_assert_eq_int(script_sm.get_target_arrow_id(), 2, "step 2 target is 2")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(2)["action"]), "allow_escape", "step 2 allows 2")
	_assert_eq_bool(board.try_remove_arrow(2), true, "board removes arrow 2")

	# Step 3: accepts 4 and completes
	_assert_eq_int(script_sm.get_target_arrow_id(), 4, "step 3 target is 4")
	_assert_eq_string_or_val(str(script_sm.evaluate_tap(4)["action"]), "allow_escape", "step 3 allows 4")
	_assert_eq_bool(board.try_remove_arrow(4), true, "board removes arrow 4")
	_assert_eq_bool(board.is_cleared(), true, "tutorial board cleared after [1,3,2,4]")
	_assert_eq_bool(script_sm.is_complete(), true, "tutorial script is_complete() == true")

	# 2. SaveManager onboarding defaults, returning-player migration & persistence
	_cleanup_test_save()
	var fresh: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	fresh.load_save()
	_assert_eq_bool(fresh.tutorial_completed, false, "fresh save defaults tutorial_completed=false")
	_assert_eq_bool(fresh.story_intro_seen, false, "fresh save defaults story_intro_seen=false")
	_assert_eq_bool(fresh.zoom_tip_seen, false, "fresh save defaults zoom_tip_seen=false")
	fresh.mark_tutorial_completed()
	fresh.mark_story_intro_seen()
	fresh.mark_zoom_tip_seen()
	fresh.free()

	var reloaded: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	reloaded.load_save()
	_assert_eq_bool(reloaded.tutorial_completed, true, "tutorial_completed persists")
	_assert_eq_bool(reloaded.story_intro_seen, true, "story_intro_seen persists")
	_assert_eq_bool(reloaded.zoom_tip_seen, true, "zoom_tip_seen persists")
	reloaded.free()
	_cleanup_test_save()

	var legacy: ConfigFile = ConfigFile.new()
	legacy.set_value("progress", "highest_level_reached", 5)
	legacy.save(TEST_SAVE_PATH)
	var migrated: SaveManagerScript = SaveManagerScript.new(TEST_SAVE_PATH)
	migrated.load_save()
	_assert_eq_bool(migrated.tutorial_completed, true, "legacy save with highest_level_reached=5 migrates tutorial_completed=true")
	migrated.free()
	_cleanup_test_save()

	# 3. Zero hardcoded hex color literals in src/features/tutorial/tutorial_overlay.gd
	var overlay_src: String = FileAccess.get_file_as_string("res://src/features/tutorial/tutorial_overlay.gd")
	_assert_eq_bool(overlay_src.contains("Color(\"#"), false, "TutorialOverlay has zero Color(\"# hex literals")
	_assert_eq_bool(overlay_src.contains("Color(0x"), false, "TutorialOverlay has zero Color(0x hex literals")

	# 4. Single NOTIFICATION_WM_GO_BACK_REQUEST handler across src/
	var src_files: Array[String] = []
	_collect_gd_files("res://src", src_files)
	var back_count: int = 0
	for path: String in src_files:
		if FileAccess.get_file_as_string(path).contains("NOTIFICATION_WM_GO_BACK_REQUEST"):
			back_count += 1
	_assert_eq_int(back_count, 1, "NOTIFICATION_WM_GO_BACK_REQUEST handled in exactly 1 script")

	# 5. GameController Level 1 unification & BottomNavBar checks
	var gc_src: String = FileAccess.get_file_as_string("res://src/features/game/game_controller.gd")
	_assert_true(gc_src.contains("TutorialScript.build_level_one_level()"), "Infinite Level 1 loads TutorialScript 4x4 board")
	_assert_eq_bool(gc_src.contains("Replay Tutorial"), false, "Replay Tutorial button removed from Settings")
	_assert_true(gc_src.contains("SaveManager.mark_tutorial_completed()"), "GameController persists tutorial completion")
	_assert_true(gc_src.contains("BottomNavBar.new()"), "GameController creates BottomNavBar")

	# 6. InfiniteProgression Level 1 == 4x4 & BottomNavBar unlock thresholds
	var spec1: Dictionary = InfiniteProgression.get_level_spec(1)
	_assert_eq_int(int(spec1["width"]), 4, "InfiniteProgression level 1 width == 4")
	_assert_eq_int(int(spec1["height"]), 4, "InfiniteProgression level 1 height == 4")
	_assert_eq_bool(GameConfig.is_challenges_unlocked(29), false, "Challenges locked at Lv 29")
	_assert_eq_bool(GameConfig.is_challenges_unlocked(30), true, "Challenges unlocked at Lv 30")
	_assert_eq_bool(GameConfig.is_cards_unlocked(49), false, "Cards locked at Lv 49")
	_assert_eq_bool(GameConfig.is_cards_unlocked(50), true, "Cards unlocked at Lv 50")

	var nav_src: String = FileAccess.get_file_as_string("res://src/features/ui/bottom_nav_bar.gd")
	_assert_eq_bool(nav_src.contains("Color(\"#"), false, "BottomNavBar has zero Color(\"# hex literals")
	_assert_eq_bool(nav_src.contains("Color(0x"), false, "BottomNavBar has zero Color(0x hex literals")

	var nav: BottomNavBar = BottomNavBar.new()
	root.add_child(nav)
	nav.refresh_unlock_state(1)
	nav.set_active_tab(BottomNavBar.Tab.HOME)
	_assert_eq_int(nav.get_active_tab(), BottomNavBar.Tab.HOME, "BottomNavBar defaults to HOME")
	nav._on_tab_pressed(BottomNavBar.Tab.CARDS)
	_assert_eq_int(nav.get_active_tab(), BottomNavBar.Tab.HOME, "Locked Cards tap keeps HOME active")
	_assert_eq_bool(nav.is_lock_toast_visible(), true, "Locked Cards tap shows toast")
	nav._on_tab_pressed(BottomNavBar.Tab.CHALLENGES)
	_assert_eq_int(nav.get_active_tab(), BottomNavBar.Tab.HOME, "Locked Challenges tap keeps HOME active")
	nav.refresh_unlock_state(30)
	nav._on_tab_pressed(BottomNavBar.Tab.CHALLENGES)
	_assert_eq_int(nav.get_active_tab(), BottomNavBar.Tab.CHALLENGES, "Challenges unlocks at Lv 30")
	nav._on_tab_pressed(BottomNavBar.Tab.CARDS)
	_assert_eq_int(nav.get_active_tab(), BottomNavBar.Tab.CHALLENGES, "Cards still locked at Lv 30")
	nav.refresh_unlock_state(50)
	nav._on_tab_pressed(BottomNavBar.Tab.CARDS)
	_assert_eq_int(nav.get_active_tab(), BottomNavBar.Tab.CARDS, "Cards unlocks at Lv 50")
	root.remove_child(nav)
	nav.free()

	# 7. 1080x2400 full-width BottomNavBar layout geometry check
	var host: Control = Control.new()
	host.size = Vector2(1080.0, 2400.0)
	root.add_child(host)
	var geo_nav: BottomNavBar = BottomNavBar.new()
	host.add_child(geo_nav)
	geo_nav.refresh_unlock_state(1)
	geo_nav._bar_panel.notification(Container.NOTIFICATION_SORT_CHILDREN)
	var geo_hbox: HBoxContainer = geo_nav._bar_panel.get_child(0) as HBoxContainer
	if geo_hbox != null:
		geo_hbox.notification(Container.NOTIFICATION_SORT_CHILDREN)
	_assert_eq_bool(geo_nav.anchor_left == 0.0 and geo_nav.anchor_right == 1.0, true, "BottomNavBar spans full horizontal anchors")
	_assert_true(geo_nav.size.x >= 1040.0, "BottomNavBar floating dock width >= 1040px in 1080x2400 host")
	_assert_true(geo_nav.size.y >= 74.0, "BottomNavBar height >= 74px")
	for btn: Button in geo_nav._tab_buttons:
		_assert_eq_bool((btn.size_flags_horizontal & Control.SIZE_EXPAND_FILL) == Control.SIZE_EXPAND_FILL, true, "BottomNavBar tab uses SIZE_EXPAND_FILL")
		_assert_true(btn.size.x >= 320.0, "BottomNavBar tab width >= 320px (~1/3)")
	root.remove_child(host)
	host.free()

	# 8. Cozy Storybook AppColors contrast & zero-hex guard
	for pair: Array in [[AppColors.dark(), "dark"], [AppColors.light(), "light"]]:
		var ac: AppColors = pair[0] as AppColors
		var lbl: String = pair[1] as String
		_assert_true(AppColors.contrast_ratio(ac.hero_btn_text, ac.hero_btn_fill) >= 4.5, "%s hero_btn contrast >= 4.5" % lbl)
		_assert_true(AppColors.contrast_ratio(ac.arcade_btn_text, ac.arcade_btn_fill) >= 4.5, "%s arcade_btn contrast >= 4.5" % lbl)
		_assert_true(AppColors.contrast_ratio(ac.story_btn_text, ac.story_btn_fill) >= 4.5, "%s story_btn contrast >= 4.5" % lbl)
		_assert_true(AppColors.contrast_ratio(ac.cozy_pill_text, ac.cozy_pill_bg) >= 4.5, "%s cozy_pill contrast >= 4.5" % lbl)
		_assert_true(AppColors.contrast_ratio(ac.emblem_title_top, ac.emblem_stone_fill) >= 4.5, "%s emblem_title_top contrast >= 4.5" % lbl)
		_assert_true(AppColors.contrast_ratio(ac.emblem_tagline_text, ac.emblem_tagline_bg) >= 4.5, "%s emblem_tagline contrast >= 4.5" % lbl)
	for path: String in [
		"res://src/features/ui/arcade_mode_button.gd",
		"res://src/features/ui/home_hero_emblem.gd",
		"res://src/features/ui/home_backdrop.gd",
	]:
		var src: String = FileAccess.get_file_as_string(path)
		_assert_eq_bool(src.contains("Color(\"#"), false, "%s has zero Color(\"# hex literals" % path)
		_assert_eq_bool(src.contains("Color(0x"), false, "%s has zero Color(0x hex literals" % path)
