extends Node

const POOL_SIZE: int = 6
const MIX_RATE: int = 22050

const STREAK_PITCH_BASE: float = 1.0
const STREAK_PITCH_STEP: float = 0.06
const STREAK_PITCH_MAX: float = 1.36
const STREAK_TIMEOUT_MS: int = 1800

var _initialized: bool = false
var _players: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _streak_count: int = 0
var _last_escape_msec: int = 0
var _has_last_escape: bool = false
var _save_manager_override: Node = null
var _has_sound_enabled_override: bool = false
var _sound_enabled_override: bool = true
var is_sound_enabled_callable: Callable = Callable()

var _stream_escape: AudioStreamWAV = null
var _stream_blocked: AudioStreamWAV = null
var _stream_level_clear: AudioStreamWAV = null
var _stream_game_over: AudioStreamWAV = null
var _stream_ui_click: AudioStreamWAV = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_initialized()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null


func play_escape() -> void:
	_ensure_initialized()
	var now_msec: int = Time.get_ticks_msec()
	if _has_last_escape and (now_msec - _last_escape_msec) > STREAK_TIMEOUT_MS:
		_streak_count = 0

	_streak_count += 1
	_last_escape_msec = now_msec
	_has_last_escape = true
	_play_stream(_stream_escape, get_current_escape_pitch())


func play_blocked() -> void:
	_ensure_initialized()
	reset_streak()
	_play_stream(_stream_blocked, 1.0)


func play_level_clear() -> void:
	_ensure_initialized()
	_play_stream(_stream_level_clear, 1.0)


func play_game_over() -> void:
	_ensure_initialized()
	reset_streak()
	_play_stream(_stream_game_over, 1.0)


func play_ui_click() -> void:
	_ensure_initialized()
	_play_stream(_stream_ui_click, 1.0)


func reset_streak() -> void:
	_streak_count = 0
	_last_escape_msec = 0
	_has_last_escape = false


func stop_all() -> void:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player) and player.playing:
			player.stop()


func get_streak_count() -> int:
	return _streak_count


func get_current_escape_pitch() -> float:
	if _streak_count <= 1:
		return STREAK_PITCH_BASE
	return minf(
		STREAK_PITCH_MAX,
		STREAK_PITCH_BASE + float(_streak_count - 1) * STREAK_PITCH_STEP
	)


func get_pool_size() -> int:
	_ensure_initialized()
	return _players.size()


func is_any_playing() -> bool:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player) and player.playing:
			return true
	return false


func set_last_escape_age_ms_for_test(age_ms: int) -> void:
	_last_escape_msec = Time.get_ticks_msec() - maxi(0, age_ms)
	_has_last_escape = true


func set_save_manager_for_test(mgr: Node) -> void:
	_save_manager_override = mgr


func set_sound_enabled_override(enabled: bool) -> void:
	_has_sound_enabled_override = true
	_sound_enabled_override = enabled


func clear_sound_enabled_override() -> void:
	_has_sound_enabled_override = false


func get_streams() -> Array[AudioStreamWAV]:
	_ensure_initialized()
	return [
		_stream_escape,
		_stream_blocked,
		_stream_level_clear,
		_stream_game_over,
		_stream_ui_click,
	]


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_players.append(player)
	_build_streams()


func _is_sound_enabled() -> bool:
	if _has_sound_enabled_override:
		return _sound_enabled_override
	if is_sound_enabled_callable.is_valid():
		return bool(is_sound_enabled_callable.call())
	if is_instance_valid(_save_manager_override):
		return bool(_save_manager_override.get("sound_enabled"))
	if is_inside_tree():
		var save_mgr: Node = get_node_or_null("/root/SaveManager")
		if save_mgr != null:
			return bool(save_mgr.get("sound_enabled"))
	return true


func _play_stream(stream: AudioStreamWAV, pitch_scale: float) -> void:
	if not _is_sound_enabled() or stream == null or _players.is_empty():
		return

	var chosen: AudioStreamPlayer = null
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player) and not player.playing:
			chosen = player
			break

	if chosen == null:
		chosen = _players[_pool_cursor]
		_pool_cursor = (_pool_cursor + 1) % _players.size()

	chosen.stream = stream
	chosen.pitch_scale = pitch_scale
	chosen.play()


func _build_streams() -> void:
	_stream_escape = _gen_sweep_tone(0.11, 440.0, 740.0, 0.34, 24.0, 0.18)
	_stream_blocked = _gen_sweep_tone(0.13, 185.0, 82.0, 0.38, 22.0, 0.25)
	_stream_level_clear = _gen_chime([523.25, 659.25, 783.99, 1046.5], 0.085, 0.19)
	_stream_game_over = _gen_chime([329.63, 246.94], 0.145, 0.20)
	_stream_ui_click = _gen_sweep_tone(0.045, 780.0, 520.0, 0.26, 60.0, 0.0)


func _gen_sweep_tone(
	duration: float,
	freq_start: float,
	freq_end: float,
	gain: float,
	decay_rate: float,
	second_harmonic: float
) -> AudioStreamWAV:
	var count: int = maxi(1, int(round(duration * float(MIX_RATE))))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)

	var phase: float = 0.0
	var attack_samples: float = maxf(1.0, 0.004 * float(MIX_RATE))
	var tail_samples: float = maxf(1.0, 0.012 * float(MIX_RATE))

	for i: int in range(count):
		var progress: float = float(i) / float(maxi(1, count - 1))
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = lerpf(freq_start, freq_end, progress)
		phase += TAU * freq / float(MIX_RATE)

		var wave: float = sin(phase) + second_harmonic * sin(phase * 2.0)
		var attack: float = minf(1.0, float(i) / attack_samples)
		var tail: float = minf(1.0, float(count - 1 - i) / tail_samples)
		var env: float = attack * tail * exp(-t * decay_rate)
		var sample: float = clampf(wave * env * gain, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(sample * 32767.0)))

	return _wrap_wav(data)


func _gen_chime(notes: Array[float], step_sec: float, note_tail_sec: float) -> AudioStreamWAV:
	var total_sec: float = float(maxi(0, notes.size() - 1)) * step_sec + note_tail_sec
	var count: int = maxi(1, int(round(total_sec * float(MIX_RATE))))
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)

	var attack_sec: float = 0.006
	for i: int in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var mix: float = 0.0
		for n_idx: int in range(notes.size()):
			var note_start: float = float(n_idx) * step_sec
			var local_t: float = t - note_start
			if local_t < 0.0 or local_t > note_tail_sec:
				continue
			var freq: float = notes[n_idx]
			var env: float = minf(1.0, local_t / attack_sec) * exp(-local_t * 14.0)
			var tail: float = minf(1.0, (note_tail_sec - local_t) / 0.015)
			var tone: float = sin(TAU * freq * local_t) + 0.22 * sin(TAU * freq * 2.0 * local_t)
			mix += tone * env * tail * 0.22
		var sample: float = clampf(mix, -1.0, 1.0)
		data.encode_s16(i * 2, int(round(sample * 32767.0)))

	return _wrap_wav(data)


func _wrap_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
