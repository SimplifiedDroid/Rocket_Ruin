extends Node

signal theme_changed(theme_id: String)

const DEFAULT_SAVE_PATH: String = "user://save.cfg"
const SCHEMA_VERSION: int = 1

const SECTION_META: String = "meta"
const SECTION_PROGRESS: String = "progress"
const SECTION_SHAPES: String = "shapes"
const SECTION_GRIDS: String = "grids"
const SECTION_SETTINGS: String = "settings"
const SECTION_ONBOARDING: String = "onboarding"

var schema_version: int = SCHEMA_VERSION
var current_level: int = 1
var highest_unlocked_level: int = 1
var highest_level_reached: int = 1
var infinite_clears: int = 0
var best_hearts: Dictionary[int, int] = {}
var infinite_level_stars: Dictionary[int, int] = {}

var shape_level_by_id: Dictionary[String, int] = {}
var shape_cleared_count_by_id: Dictionary[String, int] = {}
var shapes_cleared: Dictionary[String, int] = {}
var shape_best_hearts_by_id: Dictionary[String, int] = {}
var shape_difficulty_clears: Dictionary[String, int] = {}
var story_level_reached: int = 1
var story_clears: int = 0
var hint_balance: int = EconomyConfig.STARTING_HINTS
var retry_balance: int = EconomyConfig.STARTING_RETRIES
var grids_cleared: Dictionary[String, int] = {}

var sound_enabled: bool = true
var haptics_enabled: bool = true
var reduced_motion: bool = false
var app_theme: String = ThemePalette.THEME_BLACK
var tutorial_completed: bool = false
var story_intro_seen: bool = false
var zoom_tip_seen: bool = false

var _save_path: String = DEFAULT_SAVE_PATH
var _dirty: bool = false


func _init(p_save_path: String = DEFAULT_SAVE_PATH) -> void:
	if not p_save_path.is_empty():
		_save_path = p_save_path


func _ready() -> void:
	load_save()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT
		or what == NOTIFICATION_WM_CLOSE_REQUEST
	):
		flush_if_dirty()


func is_dirty() -> bool:
	return _dirty


func flush_if_dirty() -> bool:
	if not _dirty:
		return false
	save()
	return true


func load_save(p_path: String = "") -> void:
	if not p_path.is_empty():
		_save_path = p_path

	_apply_defaults()
	_dirty = false
	if not FileAccess.file_exists(_save_path):
		return

	var read_file: FileAccess = FileAccess.open(_save_path, FileAccess.READ)
	if read_file == null:
		push_warning("SaveManager: cannot open '%s' (err=%d); falling back to defaults." % [_save_path, FileAccess.get_open_error()])
		_apply_defaults()
		return
	var raw_text: String = read_file.get_as_text()
	read_file.close()
	if raw_text.strip_edges().is_empty():
		_apply_defaults()
		return

	var config: ConfigFile = ConfigFile.new()
	var err: Error = config.parse(raw_text)
	if err != OK:
		push_warning("SaveManager: failed to load '%s' (err=%d); falling back to defaults." % [_save_path, err])
		_apply_defaults()
		return

	var raw_version: Variant = config.get_value(SECTION_META, "schema_version", SCHEMA_VERSION)
	schema_version = maxi(1, _parse_int_value(raw_version, SCHEMA_VERSION))

	var raw_current: Variant = config.get_value(SECTION_PROGRESS, "current_level", 1)
	current_level = maxi(1, _parse_int_value(raw_current, 1))

	var raw_highest: Variant = config.get_value(SECTION_PROGRESS, "highest_unlocked_level", current_level)
	highest_unlocked_level = maxi(current_level, _parse_int_value(raw_highest, current_level))

	var raw_reached: Variant = config.get_value(SECTION_PROGRESS, "highest_level_reached", highest_unlocked_level)
	highest_level_reached = maxi(highest_unlocked_level, _parse_int_value(raw_reached, highest_unlocked_level))
	highest_unlocked_level = highest_level_reached

	var raw_inf_clears: Variant = config.get_value(SECTION_PROGRESS, "infinite_clears", 0)
	infinite_clears = maxi(0, _parse_int_value(raw_inf_clears, 0))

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

	var raw_stars: Variant = config.get_value(SECTION_PROGRESS, "infinite_level_stars", {})
	if raw_stars is Dictionary:
		var stars_dict: Dictionary = raw_stars
		for raw_key: Variant in stars_dict.keys():
			var level_num: int = _parse_int_key(raw_key)
			if level_num < 1:
				continue
			var raw_val: Variant = stars_dict[raw_key]
			if raw_val is int or raw_val is float:
				infinite_level_stars[level_num] = clampi(int(raw_val), 1, 3)

	var raw_shape_levels: Variant = config.get_value(SECTION_SHAPES, "shape_level_by_id", {})
	if raw_shape_levels is Dictionary:
		var level_dict: Dictionary = raw_shape_levels
		for raw_key: Variant in level_dict.keys():
			var shape_key: String = str(raw_key).strip_edges()
			if shape_key.is_empty():
				continue
			var raw_val: Variant = level_dict[raw_key]
			if raw_val is int or raw_val is float:
				shape_level_by_id[shape_key] = maxi(1, int(raw_val))

	var raw_shape_cleared: Variant = config.get_value(SECTION_SHAPES, "shape_cleared_count_by_id", {})
	if raw_shape_cleared is Dictionary:
		var cleared_dict: Dictionary = raw_shape_cleared
		for raw_key: Variant in cleared_dict.keys():
			var shape_key: String = str(raw_key).strip_edges()
			if shape_key.is_empty():
				continue
			var raw_val: Variant = cleared_dict[raw_key]
			if raw_val is int or raw_val is float:
				var c_val: int = maxi(0, int(raw_val))
				shape_cleared_count_by_id[shape_key] = c_val
				shapes_cleared[shape_key] = c_val

	var raw_shapes_cleared: Variant = config.get_value(SECTION_SHAPES, "shapes_cleared", {})
	if raw_shapes_cleared is Dictionary:
		var sc_dict: Dictionary = raw_shapes_cleared
		for raw_key: Variant in sc_dict.keys():
			var shape_key: String = str(raw_key).strip_edges()
			if shape_key.is_empty():
				continue
			var raw_val: Variant = sc_dict[raw_key]
			if raw_val is int or raw_val is float:
				var c_val: int = maxi(0, int(raw_val))
				shapes_cleared[shape_key] = maxi(int(shapes_cleared.get(shape_key, 0)), c_val)
				shape_cleared_count_by_id[shape_key] = shapes_cleared[shape_key]

	var raw_story_lvl: Variant = config.get_value("story", "story_level_reached", 1)
	story_level_reached = maxi(1, _parse_int_value(raw_story_lvl, 1))
	var raw_story_clears: Variant = config.get_value("story", "story_clears", 0)
	story_clears = maxi(0, _parse_int_value(raw_story_clears, 0))

	var raw_hints: Variant = config.get_value("economy", "hint_balance", EconomyConfig.STARTING_HINTS)
	hint_balance = clampi(_parse_int_value(raw_hints, EconomyConfig.STARTING_HINTS), 0, EconomyConfig.MAX_ASSET_BALANCE)
	var raw_retries: Variant = config.get_value("economy", "retry_balance", EconomyConfig.STARTING_RETRIES)
	retry_balance = clampi(_parse_int_value(raw_retries, EconomyConfig.STARTING_RETRIES), 0, EconomyConfig.MAX_ASSET_BALANCE)

	var raw_grids_cleared: Variant = config.get_value(SECTION_GRIDS, "grids_cleared", {})
	if raw_grids_cleared is Dictionary:
		var gc_dict: Dictionary = raw_grids_cleared
		for raw_key: Variant in gc_dict.keys():
			var grid_key: String = str(raw_key).strip_edges()
			if grid_key.is_empty():
				continue
			var raw_val: Variant = gc_dict[raw_key]
			if raw_val is int or raw_val is float:
				grids_cleared[grid_key] = maxi(0, int(raw_val))

	var raw_shape_hearts: Variant = config.get_value(SECTION_SHAPES, "shape_best_hearts_by_id", {})
	if raw_shape_hearts is Dictionary:
		var shape_hearts_dict: Dictionary = raw_shape_hearts
		for raw_key: Variant in shape_hearts_dict.keys():
			var shape_key: String = str(raw_key).strip_edges()
			if shape_key.is_empty():
				continue
			var raw_val: Variant = shape_hearts_dict[raw_key]
			if raw_val is int or raw_val is float:
				shape_best_hearts_by_id[shape_key] = maxi(0, int(raw_val))

	var raw_diff_clears: Variant = config.get_value(SECTION_SHAPES, "shape_difficulty_clears", {})
	if raw_diff_clears is Dictionary:
		var dc_dict: Dictionary = raw_diff_clears
		for raw_key: Variant in dc_dict.keys():
			var diff_key: String = str(raw_key).strip_edges()
			if diff_key.is_empty():
				continue
			var raw_val: Variant = dc_dict[raw_key]
			if raw_val is int or raw_val is float:
				shape_difficulty_clears[diff_key] = maxi(0, int(raw_val))

	var raw_sound: Variant = config.get_value(SECTION_SETTINGS, "sound_enabled", true)
	if raw_sound is bool:
		sound_enabled = raw_sound

	var raw_haptics: Variant = config.get_value(SECTION_SETTINGS, "haptics_enabled", true)
	if raw_haptics is bool:
		haptics_enabled = raw_haptics

	var raw_reduced: Variant = config.get_value(SECTION_SETTINGS, "reduced_motion", false)
	if raw_reduced is bool:
		reduced_motion = raw_reduced

	var raw_theme: Variant = config.get_value(SECTION_SETTINGS, "app_theme", ThemePalette.THEME_BLACK)
	if raw_theme is String:
		app_theme = ThemePalette.sanitize_theme_id(raw_theme)
	else:
		app_theme = ThemePalette.THEME_BLACK

	if config.has_section_key(SECTION_ONBOARDING, "tutorial_completed"):
		var raw_tut: Variant = config.get_value(SECTION_ONBOARDING, "tutorial_completed", false)
		tutorial_completed = raw_tut if raw_tut is bool else false
	else:
		# Returning-player migration: never force existing players into the tutorial.
		tutorial_completed = highest_level_reached > 1 or story_clears > 0 or get_shape_clear_count("random") > 0

	var raw_story_intro: Variant = config.get_value(SECTION_ONBOARDING, "story_intro_seen", false)
	story_intro_seen = raw_story_intro if raw_story_intro is bool else false

	var raw_zoom_tip: Variant = config.get_value(SECTION_ONBOARDING, "zoom_tip_seen", false)
	zoom_tip_seen = raw_zoom_tip if raw_zoom_tip is bool else false


func save(p_path: String = "") -> void:
	var target_path: String = _save_path if p_path.is_empty() else p_path
	var config: ConfigFile = ConfigFile.new()

	config.set_value(SECTION_META, "schema_version", schema_version)
	config.set_value(SECTION_PROGRESS, "current_level", current_level)
	config.set_value(SECTION_PROGRESS, "highest_unlocked_level", highest_unlocked_level)
	config.set_value(SECTION_PROGRESS, "highest_level_reached", highest_level_reached)
	config.set_value(SECTION_PROGRESS, "infinite_clears", infinite_clears)

	var serialized_hearts: Dictionary = {}
	for level_num: int in best_hearts:
		serialized_hearts[level_num] = best_hearts[level_num]
	config.set_value(SECTION_PROGRESS, "best_hearts", serialized_hearts)

	var serialized_stars: Dictionary = {}
	for level_num: int in infinite_level_stars:
		serialized_stars[str(level_num)] = infinite_level_stars[level_num]
	config.set_value(SECTION_PROGRESS, "infinite_level_stars", serialized_stars)

	var serialized_shape_levels: Dictionary = {}
	for shape_key: String in shape_level_by_id:
		serialized_shape_levels[shape_key] = shape_level_by_id[shape_key]
	config.set_value(SECTION_SHAPES, "shape_level_by_id", serialized_shape_levels)

	var serialized_shape_cleared: Dictionary = {}
	for shape_key: String in shapes_cleared:
		serialized_shape_cleared[shape_key] = shapes_cleared[shape_key]
	config.set_value(SECTION_SHAPES, "shape_cleared_count_by_id", serialized_shape_cleared)
	config.set_value(SECTION_SHAPES, "shapes_cleared", serialized_shape_cleared)

	config.set_value("story", "story_level_reached", story_level_reached)
	config.set_value("story", "story_clears", story_clears)
	config.set_value("economy", "hint_balance", hint_balance)
	config.set_value("economy", "retry_balance", retry_balance)

	var serialized_grids_cleared: Dictionary = {}
	for grid_key: String in grids_cleared:
		serialized_grids_cleared[grid_key] = grids_cleared[grid_key]
	config.set_value(SECTION_GRIDS, "grids_cleared", serialized_grids_cleared)

	var serialized_shape_hearts: Dictionary = {}
	for shape_key: String in shape_best_hearts_by_id:
		serialized_shape_hearts[shape_key] = shape_best_hearts_by_id[shape_key]
	config.set_value(SECTION_SHAPES, "shape_best_hearts_by_id", serialized_shape_hearts)

	var serialized_diff_clears: Dictionary = {}
	for diff_key: String in shape_difficulty_clears:
		serialized_diff_clears[diff_key] = shape_difficulty_clears[diff_key]
	config.set_value(SECTION_SHAPES, "shape_difficulty_clears", serialized_diff_clears)

	config.set_value(SECTION_SETTINGS, "sound_enabled", sound_enabled)
	config.set_value(SECTION_SETTINGS, "haptics_enabled", haptics_enabled)
	config.set_value(SECTION_SETTINGS, "reduced_motion", reduced_motion)
	config.set_value(SECTION_SETTINGS, "app_theme", app_theme)
	config.set_value(SECTION_ONBOARDING, "tutorial_completed", tutorial_completed)
	config.set_value(SECTION_ONBOARDING, "story_intro_seen", story_intro_seen)
	config.set_value(SECTION_ONBOARDING, "zoom_tip_seen", zoom_tip_seen)

	var encoded: String = config.encode_to_text()
	var tmp_path: String = target_path + ".tmp"
	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file != null and FileAccess.get_open_error() == OK:
		tmp_file.store_string(encoded)
		tmp_file.flush()
		tmp_file.close()
		var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
		var abs_target: String = ProjectSettings.globalize_path(target_path)
		var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_target)
		if rename_err == OK:
			_dirty = false
			return
		DirAccess.remove_absolute(abs_tmp)

	var err: Error = config.save(target_path)
	if err != OK:
		push_warning("SaveManager: failed to save '%s' (err=%d)." % [target_path, err])
	else:
		_dirty = false


func set_current_level(level: int) -> void:
	current_level = maxi(1, level)
	highest_unlocked_level = maxi(highest_unlocked_level, current_level)
	highest_level_reached = maxi(highest_level_reached, highest_unlocked_level)
	save()


func record_infinite_clear(level_number: int, remaining_hearts: int = GameConfig.DEFAULT_HEARTS) -> void:
	var cleared_level: int = maxi(1, level_number)
	var hearts_left: int = clampi(remaining_hearts, 0, GameConfig.DEFAULT_HEARTS)
	best_hearts[cleared_level] = maxi(get_best_hearts(cleared_level), hearts_left)
	var star_rating: int = clampi(remaining_hearts, 1, 3)
	infinite_level_stars[cleared_level] = maxi(get_infinite_level_stars(cleared_level), star_rating)
	infinite_clears += 1

	var next_level: int = cleared_level + 1
	var is_at_frontier: bool = cleared_level >= highest_level_reached or cleared_level >= current_level
	highest_level_reached = maxi(highest_level_reached, next_level)
	highest_unlocked_level = highest_level_reached
	if is_at_frontier:
		current_level = next_level
	save()


func get_infinite_level_stars(level_number: int) -> int:
	if infinite_level_stars.has(level_number):
		return infinite_level_stars[level_number]
	return 0


func record_level_clear(level: int, remaining_hearts: int, next_level: int) -> void:
	var cleared_level: int = maxi(1, level)
	var hearts_left: int = maxi(0, remaining_hearts)
	var prev_best: int = get_best_hearts(cleared_level)
	best_hearts[cleared_level] = maxi(prev_best, hearts_left)
	infinite_clears += 1

	var target_next: int = maxi(1, next_level)
	current_level = target_next
	highest_unlocked_level = maxi(highest_unlocked_level, maxi(cleared_level, target_next))
	highest_level_reached = maxi(highest_level_reached, highest_unlocked_level)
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


func set_app_theme(theme_id: String) -> void:
	var sanitized: String = ThemePalette.sanitize_theme_id(theme_id)
	if sanitized == app_theme:
		return
	app_theme = sanitized
	save()
	theme_changed.emit(app_theme)


func mark_tutorial_completed() -> void:
	if tutorial_completed:
		return
	tutorial_completed = true
	save()


func mark_story_intro_seen() -> void:
	if story_intro_seen:
		return
	story_intro_seen = true
	save()


func mark_zoom_tip_seen() -> void:
	if zoom_tip_seen:
		return
	zoom_tip_seen = true
	save()


func get_shape_level(shape_id: String) -> int:
	if shape_id.is_empty():
		return 1
	return maxi(1, int(shape_level_by_id.get(shape_id, 1)))


func get_shape_cleared_count(shape_id: String) -> int:
	if shape_id.is_empty():
		return 0
	return maxi(0, int(shapes_cleared.get(shape_id, 0)))


func get_shape_clear_count(shape_id: String) -> int:
	return get_shape_cleared_count(shape_id)


func get_shape_best_hearts(shape_id: String) -> int:
	if shape_id.is_empty():
		return 0
	return maxi(0, int(shape_best_hearts_by_id.get(shape_id, 0)))


func record_shape_clear(shape_id: String, remaining_hearts: int = GameConfig.DEFAULT_HEARTS) -> void:
	if shape_id.is_empty():
		return
	var current_idx: int = get_shape_level(shape_id)
	var next_count: int = get_shape_cleared_count(shape_id) + 1
	shape_level_by_id[shape_id] = current_idx + 1
	shape_cleared_count_by_id[shape_id] = next_count
	shapes_cleared[shape_id] = next_count
	var clamped_hearts: int = clampi(remaining_hearts, 0, GameConfig.DEFAULT_HEARTS)
	shape_best_hearts_by_id[shape_id] = maxi(get_shape_best_hearts(shape_id), clamped_hearts)
	save()


func get_shape_difficulty_clear_count(difficulty_id: String) -> int:
	if difficulty_id.is_empty():
		return 0
	return maxi(0, int(shape_difficulty_clears.get(difficulty_id, 0)))


func record_shape_difficulty_clear(difficulty_id: String) -> void:
	if difficulty_id.is_empty():
		return
	shape_difficulty_clears[difficulty_id] = get_shape_difficulty_clear_count(difficulty_id) + 1
	save()


func record_story_clear(story_level: int) -> void:
	var cleared_lvl: int = maxi(1, story_level)
	story_clears += 1
	story_level_reached = maxi(story_level_reached, cleared_lvl + 1)
	save()


func get_asset_balance(asset_type: int) -> int:
	if asset_type == EconomyConfig.AssetType.HINT:
		return hint_balance
	if asset_type == EconomyConfig.AssetType.RETRY:
		return retry_balance
	return 0


func can_spend_asset(asset_type: int, amount: int = 1) -> bool:
	return amount > 0 and get_asset_balance(asset_type) >= amount


func spend_asset(asset_type: int, amount: int = 1) -> bool:
	if not can_spend_asset(asset_type, amount):
		return false
	if asset_type == EconomyConfig.AssetType.HINT:
		hint_balance -= amount
	elif asset_type == EconomyConfig.AssetType.RETRY:
		retry_balance -= amount
	save()
	return true


func grant_assets(hints: int, retries: int) -> Dictionary:
	var old_h: int = hint_balance
	var old_r: int = retry_balance
	hint_balance = clampi(hint_balance + maxi(0, hints), 0, EconomyConfig.MAX_ASSET_BALANCE)
	retry_balance = clampi(retry_balance + maxi(0, retries), 0, EconomyConfig.MAX_ASSET_BALANCE)
	var granted_h: int = hint_balance - old_h
	var granted_r: int = retry_balance - old_r
	if granted_h > 0 or granted_r > 0:
		save()
	return {"hints": granted_h, "retries": granted_r}


func get_grid_clear_count(grid_key: String) -> int:
	if grid_key.is_empty():
		return 0
	return maxi(0, int(grids_cleared.get(grid_key, 0)))


func record_grid_clear(grid_key: String) -> void:
	if grid_key.is_empty():
		return
	grids_cleared[grid_key] = get_grid_clear_count(grid_key) + 1
	save()


func reset_progress() -> void:
	current_level = 1
	highest_unlocked_level = 1
	highest_level_reached = 1
	infinite_clears = 0
	best_hearts.clear()
	infinite_level_stars.clear()
	shape_level_by_id.clear()
	shape_cleared_count_by_id.clear()
	shapes_cleared.clear()
	shape_best_hearts_by_id.clear()
	shape_difficulty_clears.clear()
	story_level_reached = 1
	story_clears = 0
	hint_balance = EconomyConfig.STARTING_HINTS
	retry_balance = EconomyConfig.STARTING_RETRIES
	grids_cleared.clear()
	save()


func _apply_defaults() -> void:
	schema_version = SCHEMA_VERSION
	current_level = 1
	highest_unlocked_level = 1
	highest_level_reached = 1
	infinite_clears = 0
	best_hearts.clear()
	infinite_level_stars.clear()
	shape_level_by_id.clear()
	shape_cleared_count_by_id.clear()
	shapes_cleared.clear()
	shape_best_hearts_by_id.clear()
	shape_difficulty_clears.clear()
	story_level_reached = 1
	story_clears = 0
	hint_balance = EconomyConfig.STARTING_HINTS
	retry_balance = EconomyConfig.STARTING_RETRIES
	grids_cleared.clear()
	sound_enabled = true
	haptics_enabled = true
	reduced_motion = false
	app_theme = ThemePalette.THEME_BLACK
	tutorial_completed = false
	story_intro_seen = false
	zoom_tip_seen = false


func _parse_int_key(raw_key: Variant) -> int:
	if raw_key is int:
		return raw_key
	if raw_key is String:
		var text_key: String = raw_key
		if text_key.is_valid_int():
			return int(text_key)
	return -1


func _parse_int_value(raw_val: Variant, fallback: int) -> int:
	if raw_val is int or raw_val is float:
		return int(raw_val)
	return fallback
