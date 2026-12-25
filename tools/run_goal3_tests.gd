extends SceneTree

const AudioManagerScript = preload("res://src/autoload/audio_manager.gd")

var _tests_run: int = 0
var _tests_passed: int = 0
var _tests_failed: int = 0
var _assertions: int = 0
var _current_test_failed: bool = false


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	print("=== Rocket Ruin Goal 3 Standalone Test Runner ===")

	_run_test("AudioManager: pool, WAV synthesis, streak pitch, reset & mute", _test_audio_manager)
	_run_test("HeartsView: clamping, active/lost counts & reduced motion", _test_hearts_view)
	_run_test("EscapeSparksPool: 8-slot ring buffer & reduced motion", _test_escape_sparks_pool)
	_run_test("UIStyles: Rocket Ruin tokens, button states & apply_button_theme", _test_ui_styles)

	await process_frame
	print(
		"=== Goal 3 Summary: %d/%d tests passed (%d assertions, %d failed) ==="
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


func _assert_eq_float(actual: float, expected: float, message: String, eps: float = 0.001) -> void:
	_assertions += 1
	if absf(actual - expected) > eps:
		_current_test_failed = true
		printerr("  Assertion failed (%s): expected %.4f, got %.4f" % [message, expected, actual])


func _test_audio_manager() -> void:
	var audio: AudioManagerScript = AudioManagerScript.new()
	root.add_child(audio)

	_assert_eq_int(audio.get_pool_size(), 6, "AudioManager pre-allocates 6 AudioStreamPlayers")
	_assert_eq_int(audio.get_streak_count(), 0, "initial streak is 0")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "initial escape pitch is 1.0")

	var streams: Array[AudioStreamWAV] = audio.get_streams()
	_assert_eq_int(streams.size(), 5, "synthesizes 5 WAV clips")
	for idx: int in range(streams.size()):
		var wav: AudioStreamWAV = streams[idx]
		_assert_true(wav != null, "stream %d is non-null" % idx)
		_assert_eq_int(wav.format, AudioStreamWAV.FORMAT_16_BITS, "stream %d is 16-bit PCM" % idx)
		_assert_eq_int(wav.mix_rate, 22050, "stream %d mix_rate is 22050" % idx)
		_assert_eq_bool(wav.stereo, false, "stream %d is mono" % idx)
		_assert_true(wav.data.size() > 0 and (wav.data.size() % 2) == 0, "stream %d has valid 16-bit PCM buffer" % idx)

	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 1, "first escape streak is 1")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "first escape pitch is 1.0")

	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 2, "second escape streak is 2")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.06, "second escape pitch is 1.06")

	audio.play_escape()
	_assert_eq_float(audio.get_current_escape_pitch(), 1.12, "third escape pitch is 1.12")

	for _i: int in range(10):
		audio.play_escape()
	_assert_eq_float(audio.get_current_escape_pitch(), 1.36, "escape pitch caps at 1.36")

	audio.play_blocked()
	_assert_eq_int(audio.get_streak_count(), 0, "play_blocked resets streak to 0")
	_assert_eq_float(audio.get_current_escape_pitch(), 1.0, "play_blocked resets pitch to 1.0")

	audio.play_escape()
	audio.play_escape()
	audio.set_last_escape_age_ms_for_test(1900)
	audio.play_escape()
	_assert_eq_int(audio.get_streak_count(), 1, "streak auto-resets after > 1.8s")

	audio.reset_streak()
	_assert_eq_int(audio.get_streak_count(), 0, "reset_streak clears streak")

	audio.stop_all()
	audio.set_sound_enabled_override(false)
	audio.play_escape()
	audio.play_blocked()
	audio.play_level_clear()
	audio.play_game_over()
	audio.play_ui_click()
	_assert_eq_bool(audio.is_any_playing(), false, "override mute suppresses playback")

	audio.clear_sound_enabled_override()
	audio.is_sound_enabled_callable = func() -> bool: return false
	audio.play_ui_click()
	_assert_eq_bool(audio.is_any_playing(), false, "callable mute suppresses playback")

	root.remove_child(audio)
	audio.free()


func _test_hearts_view() -> void:
	var hearts: HeartsView = HeartsView.new()

	hearts.set_hearts(99, 3, false)
	_assert_eq_int(hearts.get_current_hearts(), 3, "clamps current <= max")
	_assert_eq_int(hearts.get_max_hearts(), 3, "keeps max_hearts 3")
	_assert_eq_int(hearts.get_lost_hearts(), 0, "0 lost hearts at full health")

	hearts.set_hearts(-2, 0, true)
	_assert_eq_int(hearts.get_max_hearts(), 1, "clamps max_hearts >= 1")
	_assert_eq_int(hearts.get_current_hearts(), 0, "clamps current >= 0")
	_assert_eq_int(hearts.get_lost_hearts(), 1, "lost hearts is 1")

	root.add_child(hearts)
	hearts.set_reduced_motion(false)
	hearts.set_hearts(3, 3, false)
	hearts.set_hearts(2, 3, true)
	_assert_eq_int(hearts.get_current_hearts(), 2, "loss with motion keeps 2 active hearts")
	_assert_eq_int(hearts.get_lost_hearts(), 1, "loss with motion tracks 1 lost heart")

	hearts.set_reduced_motion(true)
	hearts.set_hearts(1, 3, true)
	_assert_eq_int(hearts.get_current_hearts(), 1, "loss with reduced_motion keeps 1 active heart")
	_assert_eq_int(hearts.get_lost_hearts(), 2, "loss with reduced_motion tracks 2 lost hearts")

	root.remove_child(hearts)
	hearts.free()


func _test_escape_sparks_pool() -> void:
	var sparks: EscapeSparksPool = EscapeSparksPool.new()
	root.add_child(sparks)

	_assert_eq_int(sparks.get_pool_size(), 8, "EscapeSparksPool pre-allocates 8 slots")
	_assert_eq_int(sparks.get_child_count(), 8, "EscapeSparksPool has 8 CPUParticles2D children")

	for child: Node in sparks.get_children():
		_assert_true(child is CPUParticles2D, "child is CPUParticles2D")
		var p: CPUParticles2D = child as CPUParticles2D
		_assert_eq_bool(p.one_shot, true, "particle is one_shot")
		_assert_eq_float(p.explosiveness, 1.0, "particle explosiveness is 1.0")
		_assert_eq_int(p.amount, 12, "particle amount is 12")
		_assert_eq_float(p.lifetime, 0.35, "particle lifetime is 0.35")
		_assert_eq_bool(p.emitting, false, "particle starts not emitting")

	sparks.burst_at(Vector2(100.0, 200.0), GameConfig.RUNE_CYAN, true)
	for child: Node in sparks.get_children():
		var p: CPUParticles2D = child as CPUParticles2D
		_assert_eq_bool(p.emitting, false, "reduced_motion=true emits no particles")

	for i: int in range(25):
		sparks.burst_at(Vector2(float(i) * 10.0, 120.0), GameConfig.PALETTE[i % GameConfig.PALETTE.size()], false)

	_assert_eq_int(sparks.get_child_count(), 8, "25 bursts allocate zero extra children")
	_assert_eq_int(sparks.get_pool_size(), 8, "pool size remains 8 after >20 bursts")

	root.remove_child(sparks)
	sparks.free()


func _test_ui_styles() -> void:
	var card: StyleBoxFlat = UIStyles.make_popup_card()
	_assert_true(card is StyleBoxFlat, "make_popup_card returns StyleBoxFlat")
	_assert_true(card.bg_color.is_equal_approx(GameConfig.SURFACE_PANEL), "popup card uses SURFACE_PANEL")
	_assert_eq_int(card.corner_radius_top_left, 16, "popup card has 16px rounded corners")

	var panel: StyleBoxFlat = UIStyles.make_panel_surface()
	_assert_true(panel is StyleBoxFlat, "make_panel_surface returns StyleBoxFlat")
	_assert_true(panel.bg_color.is_equal_approx(GameConfig.SURFACE_PANEL), "panel surface uses SURFACE_PANEL")

	var btn_styles: Dictionary = UIStyles.make_button_styles(GameConfig.RUNE_CYAN)
	var expected_keys: Array[String] = ["normal", "hover", "pressed", "disabled", "focus"]
	for key: String in expected_keys:
		_assert_true(btn_styles.has(key), "button styles has key '%s'" % key)
		_assert_true(btn_styles[key] is StyleBoxFlat, "button style '%s' is StyleBoxFlat" % key)

	var btn: Button = Button.new()
	UIStyles.apply_button_theme(btn, GameConfig.RUNE_CYAN)
	for key: String in expected_keys:
		_assert_true(btn.has_theme_stylebox_override(StringName(key)), "button has '%s' override" % key)
	btn.free()
