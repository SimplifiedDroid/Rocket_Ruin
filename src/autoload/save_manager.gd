extends Node

const DEFAULT_SAVE_PATH: String = "user://save.cfg"
const SCHEMA_VERSION: int = 1

const SECTION_META: String = "meta"
const SECTION_PROGRESS: String = "progress"
const SECTION_SETTINGS: String = "settings"

var schema_version: int = SCHEMA_VERSION
var current_level: int = 1
var highest_unlocked_level: int = 1
var best_hearts: Dictionary[int, int] = {}

var sound_enabled: bool = true
var haptics_enabled: bool = true
var reduced_motion: bool = false

var _save_path: String = DEFAULT_SAVE_PATH


func _init(p_save_path: String = DEFAULT_SAVE_PATH) -> void:
	if not p_save_path.is_empty():
		_save_path = p_save_path


func _ready() -> void:
	load_save()


func load_save(p_path: String = "") -> void:
	if not p_path.is_empty():
		_save_path = p_path

	_apply_defaults()
	if not FileAccess.file_exists(_save_path):
		return

	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.load(_save_path)
	if err != OK:
		push_warning("SaveManager: failed to load '%s' (err=%d); falling back to defaults." % [_save_path, err])
		_apply_defaults()
		return

	var raw_version: Variant = config.get_value(SECTION_META, "schema_version", SCHEMA_VERSION)
	if raw_version is int or raw_version is float:
		schema_version = maxi(1, int(raw_version))

	var raw_current: Variant = config.get_value(SECTION_PROGRESS, "current_level", 1)
	if raw_current is int or raw_current is float:
		current_level = maxi(1, int(raw_current))

	var raw_highest: Variant = config.get_value(SECTION_PROGRESS, "highest_unlocked_level", current_level)
	if raw_highest is int or raw_highest is float:
		highest_unlocked_level = maxi(current_level, int(raw_highest))
	else:
		highest_unlocked_level = maxi(1, current_level)

	var raw_best: Variant = config.get_value(SECTION_PROGRESS, "best_hearts", {})
	if raw_best is Dictionary:
		var best_dict: Dictionary = raw_best
		for raw_key: Variant in best_dict.keys():
			var level_num: int = _parse_int_key(raw_key)
			if level_num < 1:
				continue
			var raw_val: Variant = best_dict[raw_key]
			if raw_val is int or raw_val is float:
				best_hearts[level_num] = maxi(0, int(raw_val))

	var raw_sound: Variant = config.get_value(SECTION_SETTINGS, "sound_enabled", true)
	if raw_sound is bool:
		sound_enabled = raw_sound

	var raw_haptics: Variant = config.get_value(SECTION_SETTINGS, "haptics_enabled", true)
	if raw_haptics is bool:
		haptics_enabled = raw_haptics

	var raw_reduced: Variant = config.get_value(SECTION_SETTINGS, "reduced_motion", false)
	if raw_reduced is bool:
		reduced_motion = raw_reduced


func save(p_path: String = "") -> void:
	var target_path: String = _save_path if p_path.is_empty() else p_path
	var config: ConfigFile = ConfigFile.new()

	config.set_value(SECTION_META, "schema_version", schema_version)
	config.set_value(SECTION_PROGRESS, "current_level", current_level)
	config.set_value(SECTION_PROGRESS, "highest_unlocked_level", highest_unlocked_level)

	var serialized_hearts: Dictionary = {}
	for level_num: int in best_hearts:
		serialized_hearts[level_num] = best_hearts[level_num]
	config.set_value(SECTION_PROGRESS, "best_hearts", serialized_hearts)

	config.set_value(SECTION_SETTINGS, "sound_enabled", sound_enabled)
	config.set_value(SECTION_SETTINGS, "haptics_enabled", haptics_enabled)
	config.set_value(SECTION_SETTINGS, "reduced_motion", reduced_motion)

	var err: Error = config.save(target_path)
	if err != OK:
		push_warning("SaveManager: failed to save '%s' (err=%d)." % [target_path, err])


func set_current_level(level: int) -> void:
	current_level = maxi(1, level)
	highest_unlocked_level = maxi(highest_unlocked_level, current_level)
	save()


func record_level_clear(level: int, remaining_hearts: int, next_level: int) -> void:
	var cleared_level: int = maxi(1, level)
	var hearts_left: int = maxi(0, remaining_hearts)
	var prev_best: int = get_best_hearts(cleared_level)
	best_hearts[cleared_level] = maxi(prev_best, hearts_left)

	var target_next: int = maxi(1, next_level)
	current_level = target_next
	highest_unlocked_level = maxi(highest_unlocked_level, maxi(cleared_level, target_next))
	save()


func get_best_hearts(level: int) -> int:
	if best_hearts.has(level):
		return best_hearts[level]
	return 0


func set_sound_enabled(enabled: bool) -> void:
	sound_enabled = enabled
	save()


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	save()


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	save()


func reset_progress() -> void:
	current_level = 1
	highest_unlocked_level = 1
	best_hearts.clear()
	save()


func _apply_defaults() -> void:
	schema_version = SCHEMA_VERSION
	current_level = 1
	highest_unlocked_level = 1
	best_hearts.clear()
	sound_enabled = true
	haptics_enabled = true
	reduced_motion = false


func _parse_int_key(raw_key: Variant) -> int:
	if raw_key is int:
		return raw_key
	if raw_key is String:
		var text_key: String = raw_key
		if text_key.is_valid_int():
			return int(text_key)
	return -1
