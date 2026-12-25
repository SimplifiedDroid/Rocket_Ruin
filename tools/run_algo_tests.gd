extends SceneTree

const ESCAPE_BENCH_ITERATIONS: int = 100000

var _tests_run: int = 0
var _tests_passed: int = 0
var _tests_failed: int = 0
var _assertions: int = 0
var _current_test_failed: bool = false


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Rocket Ruin Core Algorithm & Benchmark Runner ===")

	_run_test("BoardState: chunk boundary parity (x/y = 0, 31, 32, 63)", _test_chunk_boundary_parity)
	_run_test("BoardState: brute-force raycast parity (5x5..64x64)", _test_bruteforce_parity_random_boards)
	_run_test("BoardState: 64x64 >254 arrows, get_hint_arrow_id & Void=Open-Air", _test_large_board_and_shapes_parity)
	_run_test("LevelGenerator: determinism & 100%% solvability (Infinite 1..40 & Shapes)", _test_determinism_and_solvability)
	_run_test("Benchmark: generation, peel & escape checks/sec (9x9..64x64)", _test_benchmarks)

	await process_frame
	print(
		"=== Algo Summary: %d/%d tests passed (%d assertions, %d failed) ==="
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
		printerr("  Assertion failed: test executed zero assertions")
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


func _bruteforce_can_escape(level: LevelData, removed_ids: Dictionary[int, bool], arrow_id: int) -> bool:
	var occ: PackedInt32Array = PackedInt32Array()
	occ.resize(level.width * level.height)
	occ.fill(-1)
	var target: ArrowData = null
	for arrow: ArrowData in level.arrows:
		if removed_ids.has(arrow.id):
			continue
		if arrow.id == arrow_id:
			target = arrow
		for cell: Vector2i in arrow.cells:
			if cell.x >= 0 and cell.y >= 0 and cell.x < level.width and cell.y < level.height:
				occ[cell.y * level.width + cell.x] = arrow.id
	if target == null:
		return false
	var cursor: Vector2i = target.get_head() + target.direction
	while cursor.x >= 0 and cursor.y >= 0 and cursor.x < level.width and cursor.y < level.height:
		if occ[cursor.y * level.width + cursor.x] != -1:
			return false
		cursor += target.direction
	return true


func _test_chunk_boundary_parity() -> void:
	# Explicitly test 32-bit chunk boundaries at indices 0, 31, 32, 63 across all 4 cardinal dirs.
	var arrows: Array[ArrowData] = [
		# Row 5: arrow at (30,5)->(31,5) RIGHT blocked by blocker at (32,5) escaping UP
		ArrowData.new(1, Vector2i.RIGHT, [Vector2i(30, 5), Vector2i(31, 5)]),
		ArrowData.new(2, Vector2i.UP, [Vector2i(32, 6), Vector2i(32, 5)]),
		# Row 10: arrow at (33,10)->(32,10) LEFT blocked by blocker at (31,10) escaping DOWN
		ArrowData.new(3, Vector2i.LEFT, [Vector2i(33, 10), Vector2i(32, 10)]),
		ArrowData.new(4, Vector2i.DOWN, [Vector2i(31, 9), Vector2i(31, 10)]),
		# Row 20: arrow at (62,20)->(63,20) RIGHT at extreme x=63 (clear)
		ArrowData.new(5, Vector2i.RIGHT, [Vector2i(62, 20), Vector2i(63, 20)]),
		# Row 21: arrow at (1,21)->(0,21) LEFT at extreme x=0 (clear), and (4,21)->(3,21) LEFT blocked by (0,21)
		ArrowData.new(6, Vector2i.LEFT, [Vector2i(1, 21), Vector2i(0, 21)]),
		ArrowData.new(7, Vector2i.LEFT, [Vector2i(4, 21), Vector2i(3, 21)]),
		# Col 40: DOWN across y=31->32 blocked by (40,32) escaping LEFT
		ArrowData.new(8, Vector2i.DOWN, [Vector2i(40, 30), Vector2i(40, 31)]),
		ArrowData.new(9, Vector2i.LEFT, [Vector2i(41, 32), Vector2i(40, 32)]),
		# Col 41: DOWN at extreme y=63 (clear)
		ArrowData.new(10, Vector2i.DOWN, [Vector2i(41, 62), Vector2i(41, 63)]),
		# Col 42: UP across y=32->31 blocked by (42,31) escaping RIGHT
		ArrowData.new(11, Vector2i.UP, [Vector2i(42, 33), Vector2i(42, 32)]),
		ArrowData.new(12, Vector2i.RIGHT, [Vector2i(41, 31), Vector2i(42, 31)]),
		# Col 44: UP at extreme y=0 (clear)
		ArrowData.new(13, Vector2i.UP, [Vector2i(44, 1), Vector2i(44, 0)]),
		# Edge blocker at x=63 escaping DOWN, blocking x=1 RIGHT across both lo and hi chunks
		ArrowData.new(14, Vector2i.RIGHT, [Vector2i(0, 50), Vector2i(1, 50)]),
		ArrowData.new(15, Vector2i.DOWN, [Vector2i(63, 49), Vector2i(63, 50)]),
		# Edge blocker at y=63 escaping RIGHT, blocking y=1 DOWN across both lo and hi chunks
		ArrowData.new(16, Vector2i.DOWN, [Vector2i(55, 0), Vector2i(55, 1)]),
		ArrowData.new(17, Vector2i.RIGHT, [Vector2i(54, 63), Vector2i(55, 63)]),
	]

	var level: LevelData = LevelData.new(1, 64, 64, 3, arrows)
	var board: BoardState = BoardState.new()
	board.load_level(level)

	var removed: Dictionary[int, bool] = {}
	for arrow: ArrowData in arrows:
		_assert_eq_bool(
			board.can_arrow_escape(arrow.id),
			_bruteforce_can_escape(level, removed, arrow.id),
			"initial parity arrow %d" % arrow.id
		)

	# Remove blockers and re-verify parity at every step
	for blocker_id: int in [2, 4, 6, 9, 12, 15, 17]:
		_assert_eq_bool(board.try_remove_arrow(blocker_id), true, "remove blocker %d" % blocker_id)
		removed[blocker_id] = true
		for arrow: ArrowData in arrows:
			if not removed.has(arrow.id):
				_assert_eq_bool(
					board.can_arrow_escape(arrow.id),
					_bruteforce_can_escape(level, removed, arrow.id),
					"post-remove %d parity arrow %d" % [blocker_id, arrow.id]
				)


func _test_bruteforce_parity_random_boards() -> void:
	var gen: LevelGenerator = LevelGenerator.new()
	var test_dims: Array[Vector2i] = [
		Vector2i(5, 5),
		Vector2i(9, 9),
		Vector2i(12, 48),
		Vector2i(31, 31),
		Vector2i(32, 32),
		Vector2i(33, 33),
		Vector2i(48, 48),
		Vector2i(63, 63),
		Vector2i(64, 10),
		Vector2i(64, 64),
	]

	for dims: Vector2i in test_dims:
		var level: LevelData = gen.generate_grid_level(dims.x, dims.y, 1)
		var board: BoardState = BoardState.new()
		board.load_level(level)

		var removed: Dictionary[int, bool] = {}
		var step_count: int = 0
		# Check full parity at start, mid-peel, and near-end
		while not board.is_cleared():
			if step_count % maxi(1, level.arrows.size() / 4) == 0 or board.get_remaining_count() <= 4:
				for arrow: ArrowData in level.arrows:
					if removed.has(arrow.id):
						continue
					var fast_ok: bool = board.can_arrow_escape(arrow.id)
					var ref_ok: bool = _bruteforce_can_escape(level, removed, arrow.id)
					if fast_ok != ref_ok:
						_assert_eq_bool(fast_ok, ref_ok, "%dx%d step %d arrow %d parity" % [dims.x, dims.y, step_count, arrow.id])
						return
			var hint_id: int = board.get_hint_arrow_id()
			_assert_true(hint_id != BoardState.EMPTY_CELL, "%dx%d hint valid at step %d" % [dims.x, dims.y, step_count])
			if hint_id == BoardState.EMPTY_CELL:
				return
			_assert_eq_bool(board.try_remove_arrow(hint_id), true, "%dx%d remove %d" % [dims.x, dims.y, hint_id])
			removed[hint_id] = true
			step_count += 1
		_assert_eq_bool(board.is_cleared(), true, "%dx%d cleared" % [dims.x, dims.y])


func _test_large_board_and_shapes_parity() -> void:
	var gen: LevelGenerator = LevelGenerator.new()
	var lvl_64: LevelData = gen.generate_grid_level(64, 64, 1)
	_assert_true(lvl_64.arrows.size() > 254, "64x64 board holds >254 arrows (%d)" % lvl_64.arrows.size())

	var board: BoardState = BoardState.new()
	board.load_level(lvl_64)
	_assert_eq_int(board.get_remaining_count(), lvl_64.arrows.size(), "all >254 arrows loaded cleanly")

	for shape: ShapeDefinition in BoardShapes.get_all_shapes():
		var s_lvl: LevelData = gen.generate_shape_level(shape, 1)
		var s_board: BoardState = BoardState.new()
		s_board.load_level(s_lvl)
		while not s_board.is_cleared():
			var hid: int = s_board.get_hint_arrow_id()
			_assert_true(hid != BoardState.EMPTY_CELL, "shape %s hint valid" % shape.id)
			if hid == BoardState.EMPTY_CELL:
				break
			_assert_eq_bool(s_board.try_remove_arrow(hid), true, "shape %s remove %d" % [shape.id, hid])
		_assert_eq_bool(s_board.is_cleared(), true, "shape %s cleared" % shape.id)


func _test_determinism_and_solvability() -> void:
	var gen_a: LevelGenerator = LevelGenerator.new()
	var gen_b: LevelGenerator = LevelGenerator.new()

	for lvl_num: int in [1, 10, 25, 40]:
		var a: LevelData = gen_a.generate_infinite_level(lvl_num)
		var b: LevelData = gen_b.generate_infinite_level(lvl_num)
		_assert_eq_int(a.arrows.size(), b.arrows.size(), "infinite %d deterministic arrow count" % lvl_num)
		if a.arrows.size() == b.arrows.size() and not a.arrows.is_empty():
			_assert_eq_bool(a.arrows[0].cells == b.arrows[0].cells, true, "infinite %d deterministic first arrow" % lvl_num)

	for lvl_idx: int in range(1, 41):
		var level: LevelData = gen_a.generate_infinite_level(lvl_idx)
		var board: BoardState = BoardState.new()
		board.load_level(level)
		while not board.is_cleared():
			var hid: int = board.get_hint_arrow_id()
			if hid == BoardState.EMPTY_CELL or not board.try_remove_arrow(hid):
				break
		_assert_eq_bool(board.is_cleared(), true, "infinite %d solvable" % lvl_idx)


func _test_benchmarks() -> void:
	var gen: LevelGenerator = LevelGenerator.new()
	var sizes: Array[int] = [9, 16, 32, 48, 64]
	var level_64: LevelData = null

	for sz: int in sizes:
		var t0: int = Time.get_ticks_usec()
		var lvl: LevelData = gen.generate_grid_level(sz, sz, 1)
		var gen_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		if sz == 64:
			level_64 = lvl

		var board: BoardState = BoardState.new()
		board.load_level(lvl)
		var t1: int = Time.get_ticks_usec()
		while not board.is_cleared():
			var hid: int = board.get_hint_arrow_id()
			if hid == BoardState.EMPTY_CELL or not board.try_remove_arrow(hid):
				break
		var peel_ms: float = float(Time.get_ticks_usec() - t1) / 1000.0
		_assert_eq_bool(board.is_cleared(), true, "benchmark %dx%d cleared" % [sz, sz])
		print("  [ALGO BENCH] %dx%d: gen=%.2f ms | hint_peel=%.2f ms | arrows=%d" % [
			sz,
			sz,
			gen_ms,
			peel_ms,
			lvl.arrows.size(),
		])

	if level_64 != null and not level_64.arrows.is_empty():
		var bench_board: BoardState = BoardState.new()
		bench_board.load_level(level_64)
		var arrow_count: int = level_64.arrows.size()
		var ids: Array[int] = []
		for arrow: ArrowData in level_64.arrows:
			ids.append(arrow.id)

		var t_esc0: int = Time.get_ticks_usec()
		var ok_hits: int = 0
		for iter: int in range(ESCAPE_BENCH_ITERATIONS):
			if bench_board.can_arrow_escape(ids[iter % arrow_count]):
				ok_hits += 1
		var esc_us: int = maxi(1, Time.get_ticks_usec() - t_esc0)
		var checks_per_sec: float = float(ESCAPE_BENCH_ITERATIONS) * 1000000.0 / float(esc_us)
		print("  [ALGO BENCH] 64x64 can_arrow_escape: %d checks in %.2f ms (%.0f checks/sec, open_hits=%d)" % [
			ESCAPE_BENCH_ITERATIONS,
			float(esc_us) / 1000.0,
			checks_per_sec,
			ok_hits,
		])
		_assert_true(ok_hits > 0, "64x64 escape throughput check ran")
