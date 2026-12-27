class_name GameController
extends Node2D

const BACK_DEBOUNCE_MSEC: int = 150

enum GameState {
	HOME,
	INFINITE_MAP,
	SHAPE_SELECT,
	GRID_SELECT,
	LOADING_LEVEL,
	READY,
	LEVEL_CLEARED,
	GAME_OVER,
	OVERLAY_OPEN,
}


class _AsyncGenResult extends RefCounted:
	var request_id: int = 0
	var level: LevelData = null

enum PopupAction {
	NONE,
	NEXT_LEVEL,
	RETRY_LEVEL,
	REPLAY_FROM_START,
}

@onready var _background: ColorRect = %Background as ColorRect
@onready var _board_view: BoardView = %BoardRoot as BoardView
@onready var _top_hud_bg: ColorRect = %TopHudBg as ColorRect
@onready var _bottom_hud_bg: ColorRect = %BottomHudBg as ColorRect
@onready var _top_bar: HBoxContainer = %TopBar as HBoxContainer
@onready var _home_button: Button = %HomeButton as Button
@onready var _level_label: Label = %LevelLabel as Label
@onready var _hearts_view: HeartsView = %HeartsView as HeartsView
@onready var _bottom_bar: HBoxContainer = %BottomBar as HBoxContainer
@onready var _restart_button: Button = %RestartButton as Button
@onready var _hint_button: Button = %HintButton as Button
@onready var _reset_view_button: Button = %ResetViewButton as Button
@onready var _home_view: HomeView = %HomeView as HomeView
@onready var _result_popup: ColorRect = %ResultPopup as ColorRect
@onready var _result_card: PanelContainer = %ResultCard as PanelContainer
@onready var _status_label: Label = %StatusLabel as Label
@onready var _action_button: Button = %ActionButton as Button
@onready var _quit_popup: ColorRect = %QuitPopup as ColorRect
@onready var _quit_card: PanelContainer = %QuitCard as PanelContainer
@onready var _quit_label: Label = %QuitLabel as Label
@onready var _quit_cancel_button: Button = %QuitCancelButton as Button
@onready var _quit_confirm_button: Button = %QuitConfirmButton as Button
@onready var _settings_popup: ColorRect = %SettingsPopup as ColorRect
@onready var _settings_card: PanelContainer = %SettingsCard as PanelContainer
@onready var _settings_title: Label = %SettingsTitle as Label
@onready var _sound_label: Label = %SoundLabel as Label
@onready var _sound_toggle_button: Button = %SoundToggleButton as Button
@onready var _vibration_label: Label = %VibrationLabel as Label
@onready var _vibration_toggle_button: Button = %VibrationToggleButton as Button
@onready var _reduced_motion_label: Label = %ReducedMotionLabel as Label
@onready var _reduced_motion_toggle_button: Button = %ReducedMotionToggleButton as Button
@onready var _settings_close_button: Button = %SettingsCloseButton as Button
@onready var _settings_version_label: Label = %SettingsVersionLabel as Label
@onready var _levels_popup: ColorRect = %LevelsPopup as ColorRect
@onready var _levels_card: PanelContainer = %LevelsCard as PanelContainer
@onready var _levels_title: Label = %LevelsTitle as Label
@onready var _levels_close_button: Button = %LevelsCloseButton as Button
@onready var _levels_grid: GridContainer = %LevelsGrid as GridContainer
@onready var _loading_overlay: ColorRect = %LoadingOverlay as ColorRect
@onready var _loading_card: PanelContainer = %LoadingCard as PanelContainer
@onready var _loading_label: Label = %LoadingLabel as Label

var _board_state: BoardState = BoardState.new()
var _level_generator: LevelGenerator = LevelGenerator.new()
var _monetization_service: MonetizationService = MonetizationService.new()
var _asset_store_modal: AssetStoreModal = null
var _infinite_map_view: InfiniteMapView = null
var _story_chamber_view: StoryChamberView = null
var _active_story_level: int = 1
var _active_story_event: int = StoryProgression.EventType.FLOOD_RESCUE
var _hazard_progress: float = 0.0
var _hazard_duration_sec: float = 65.0
var _hazard_mistake_penalty: float = 0.14
var _hazard_clear_relief: float = 0.025
var _hazard_active: bool = false
var _state: GameState = GameState.HOME
var _state_before_overlay: GameState = GameState.HOME
var _active_mode: String = "infinite"
var _active_shape_id: String = ""
var _active_random_shape_id: String = ""
var _active_random_shape_label: String = ""
var _active_random_shape_mask: PackedByteArray = PackedByteArray()
var _active_random_shape_width: int = 0
var _active_random_shape_height: int = 0
var _active_random_difficulty: int = GameConfig.ShapeDifficulty.HARD
var _active_random_difficulty_id: String = "hard"
var _active_random_difficulty_label: String = "Hard"
var _previous_random_shape_id: String = ""
var _random_shape_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _active_grid_size: Vector2i = Vector2i(9, 9)
var _current_level: int = 1
var _current_level_data: LevelData = null
var _hearts: int = GameConfig.DEFAULT_HEARTS
var _max_hearts: int = GameConfig.DEFAULT_HEARTS
var _pending_action: PopupAction = PopupAction.NONE
var _transition_token: int = 0
var _generation_request_id: int = 0
var _last_back_msec: int = -1000
var _syncing_settings: bool = false
var _active_gen_task_id: int = -1
var _active_gen_holder: _AsyncGenResult = null

var _base_top_bar_top: float = 48.0
var _base_top_bar_height: float = 64.0
var _base_top_bar_left: float = 28.0
var _base_top_bar_right: float = -28.0

var _base_bottom_bar_bottom: float = -24.0
var _base_bottom_bar_height: float = 72.0
var _base_bottom_bar_left: float = 48.0
var _base_bottom_bar_right: float = -48.0


func _ready() -> void:
	set_process(false)
	get_tree().set_quit_on_go_back(false)

	_base_top_bar_top = _top_bar.offset_top
	_base_top_bar_height = maxf(1.0, _top_bar.offset_bottom - _top_bar.offset_top)
	_base_top_bar_left = _top_bar.offset_left
	_base_top_bar_right = _top_bar.offset_right

	_base_bottom_bar_bottom = _bottom_bar.offset_bottom
	_base_bottom_bar_height = maxf(1.0, _bottom_bar.offset_bottom - _bottom_bar.offset_top)
	_base_bottom_bar_left = _bottom_bar.offset_left
	_base_bottom_bar_right = _bottom_bar.offset_right

	_home_button.text = GameConfig.TEXT_BTN_HOME
	_restart_button.text = GameConfig.TEXT_BTN_RESTART
	_hint_button.text = GameConfig.TEXT_BTN_HINT
	_reset_view_button.text = GameConfig.TEXT_BTN_RESET_VIEW
	_quit_label.text = GameConfig.TEXT_QUIT_PROMPT
	_quit_cancel_button.text = GameConfig.TEXT_BTN_CANCEL
	_quit_confirm_button.text = GameConfig.TEXT_BTN_EXIT
	_settings_title.text = GameConfig.TEXT_SETTINGS_TITLE
	_sound_label.text = GameConfig.TEXT_SETTINGS_SOUND
	_vibration_label.text = GameConfig.TEXT_SETTINGS_VIBRATION
	_reduced_motion_label.text = GameConfig.TEXT_SETTINGS_REDUCED_MOTION
	_settings_close_button.text = GameConfig.TEXT_BTN_CLOSE
	var app_version: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	if app_version.is_empty():
		app_version = "1.0.0"
	_settings_version_label.text = GameConfig.TEXT_SETTINGS_VERSION_FMT % app_version
	_levels_title.text = GameConfig.TEXT_LEVELS_MODAL_TITLE
	_levels_close_button.text = GameConfig.TEXT_BTN_CLOSE

	_apply_theme()
	_random_shape_rng.randomize()

	_board_view.arrow_tapped.connect(_on_arrow_tapped)
	_board_view.zoom_changed.connect(_on_board_zoom_changed)
	_home_button.pressed.connect(_on_home_button_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_hint_button.pressed.connect(_on_hint_pressed)
	_reset_view_button.pressed.connect(_on_reset_view_pressed)
	_action_button.pressed.connect(_on_action_button_pressed)
	_quit_cancel_button.pressed.connect(_on_quit_cancel_pressed)
	_quit_confirm_button.pressed.connect(_on_quit_confirm_pressed)
	_sound_toggle_button.toggled.connect(_on_sound_toggled)
	_vibration_toggle_button.toggled.connect(_on_vibration_toggled)
	_reduced_motion_toggle_button.toggled.connect(_on_reduced_motion_toggled)
	_settings_close_button.pressed.connect(_on_settings_close_pressed)
	_levels_close_button.pressed.connect(_on_levels_close_pressed)
	_home_view.infinite_selected.connect(_on_home_infinite_selected)
	_home_view.levels_menu_requested.connect(_on_home_levels_requested)
	_home_view.shapes_menu_requested.connect(_on_home_shapes_menu_requested)
	_home_view.shape_selected.connect(_on_home_shape_selected)
	_home_view.random_shapes_selected.connect(_on_home_random_shapes_selected)
	_home_view.grids_menu_requested.connect(_on_home_grids_menu_requested)
	_home_view.grid_selected.connect(_on_home_grid_selected)
	_home_view.settings_requested.connect(_on_home_settings_requested)
	_home_view.back_to_home_requested.connect(_on_home_back_requested)
	_home_view.story_selected.connect(_on_home_story_selected)
	_infinite_map_view = InfiniteMapView.new()
	_home_view.get_parent().add_child(_infinite_map_view)
	_infinite_map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_infinite_map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_infinite_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_infinite_map_view.level_selected.connect(_on_infinite_map_level_selected)
	_infinite_map_view.back_requested.connect(_on_infinite_map_back_requested)
	_story_chamber_view = StoryChamberView.new()
	_story_chamber_view.top_level = false
	_story_chamber_view.z_index = 0
	_board_view.add_child(_story_chamber_view)
	_asset_store_modal = AssetStoreModal.new()
	_asset_store_modal.set_service(_monetization_service)
	_asset_store_modal.closed.connect(_on_asset_store_closed)
	_home_view.get_parent().add_child(_asset_store_modal)
	get_viewport().size_changed.connect(_on_viewport_size_changed)

	_apply_safe_area()
	_show_home()


func _exit_tree() -> void:
	if _active_gen_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_active_gen_task_id)
		_active_gen_task_id = -1
		_active_gen_holder = null
	set_process(false)


func _process(delta: float) -> void:
	if _active_gen_task_id != -1:
		if not WorkerThreadPool.is_task_completed(_active_gen_task_id):
			return
		var completed_task: int = _active_gen_task_id
		var holder: _AsyncGenResult = _active_gen_holder
		_active_gen_task_id = -1
		_active_gen_holder = null
		WorkerThreadPool.wait_for_task_completion(completed_task)
		if not _hazard_active:
			set_process(false)
		if not is_inside_tree() or holder == null or holder.request_id != _generation_request_id:
			return
		_loading_overlay.visible = false
		_load_generated_level(holder.level)
		return

	if _hazard_active and _state == GameState.READY:
		var dt: float = minf(delta, 0.05)
		_hazard_progress = clampf(_hazard_progress + dt / maxf(1.0, _hazard_duration_sec), 0.0, 1.0)
		if _story_chamber_view != null:
			var r: Rect2 = _board_view.get_chamber_local_rect()
			if r.has_area():
				_story_chamber_view.position = r.position
				_story_chamber_view.size = r.size
			_story_chamber_view.set_hazard_progress(_hazard_progress)
		if _hazard_progress >= 1.0:
			_hazard_active = false
			set_process(false)
			_handle_game_over()
		return

	set_process(false)


func _cancel_pending_generation() -> void:
	_generation_request_id += 1
	_loading_overlay.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		SaveManager.flush_if_dirty()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.flush_if_dirty()
		if is_inside_tree():
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		handle_back_request()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			handle_back_request()
			if is_inside_tree():
				get_viewport().set_input_as_handled()


func _apply_theme() -> void:
	_background.color = GameConfig.BG_COLOR
	_top_hud_bg.color = Color(GameConfig.BG_COLOR, 0.96)
	_bottom_hud_bg.color = Color(GameConfig.BG_COLOR, 0.96)
	_result_popup.color = GameConfig.SCRIM_COLOR
	_quit_popup.color = GameConfig.SCRIM_COLOR
	_settings_popup.color = GameConfig.SCRIM_COLOR
	_levels_popup.color = GameConfig.SCRIM_COLOR
	_loading_overlay.color = GameConfig.SCRIM_COLOR

	_level_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_status_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_quit_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_settings_title.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_levels_title.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_sound_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_vibration_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_reduced_motion_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)
	_settings_version_label.add_theme_color_override(&"font_color", GameConfig.TEXT_MUTED)
	_loading_label.add_theme_color_override(&"font_color", GameConfig.TEXT_PRIMARY)

	UIStyles.apply_popup_card(_result_card)
	UIStyles.apply_popup_card(_quit_card)
	UIStyles.apply_popup_card(_settings_card)
	UIStyles.apply_popup_card(_levels_card)
	UIStyles.apply_popup_card(_loading_card)
	UIStyles.apply_button_style(_home_button, UIStyles.ButtonVariant.SECONDARY)
	UIStyles.apply_button_style(_restart_button, UIStyles.ButtonVariant.SECONDARY)
	UIStyles.apply_button_style(_hint_button, UIStyles.ButtonVariant.SECONDARY)
	UIStyles.apply_button_style(_reset_view_button, UIStyles.ButtonVariant.SECONDARY)
	UIStyles.apply_button_style(_action_button, UIStyles.ButtonVariant.PRIMARY)
	UIStyles.apply_button_style(_quit_cancel_button, UIStyles.ButtonVariant.SECONDARY)
	UIStyles.apply_button_style(_quit_confirm_button, UIStyles.ButtonVariant.DANGER)
	UIStyles.apply_button_style(_settings_close_button, UIStyles.ButtonVariant.SECONDARY)
	UIStyles.apply_button_style(_levels_close_button, UIStyles.ButtonVariant.SECONDARY)
	_sync_settings_ui()


func _set_state(new_state: GameState) -> void:
	_state = new_state
	var is_ready: bool = _state == GameState.READY
	if _board_view != null:
		_board_view.set_input_enabled(is_ready)
	if _restart_button != null:
		_restart_button.disabled = not is_ready
	if _hint_button != null:
		_hint_button.disabled = not is_ready
	if _reset_view_button != null:
		_reset_view_button.disabled = not is_ready
	if _home_button != null:
		_home_button.disabled = (_state == GameState.LOADING_LEVEL or _state == GameState.OVERLAY_OPEN)


func _set_gameplay_chrome_visible(visible_flag: bool) -> void:
	_top_hud_bg.visible = visible_flag
	_bottom_hud_bg.visible = visible_flag
	_top_bar.visible = visible_flag
	_bottom_bar.visible = visible_flag


func _show_home() -> void:
	_transition_token += 1
	_cancel_pending_generation()
	AudioManager.reset_streak()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	if _infinite_map_view != null:
		_infinite_map_view.hide_map()
	_hazard_active = false
	if _story_chamber_view != null:
		_story_chamber_view.hide_chamber()
	_loading_overlay.visible = false
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)
	_home_view.show_home(
		SaveManager.current_level,
		SaveManager.highest_level_reached,
		SaveManager.get_shape_clear_count("random")
	)
	_set_state(GameState.HOME)


func _show_infinite_map() -> void:
	if _state == GameState.INFINITE_MAP:
		return
	_transition_token += 1
	_cancel_pending_generation()
	AudioManager.reset_streak()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	_home_view.hide_view()
	_loading_overlay.visible = false
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)
	if _infinite_map_view != null:
		_infinite_map_view.show_map(
			SaveManager.highest_level_reached,
			SaveManager.infinite_level_stars,
			SaveManager.reduced_motion
		)
	_set_state(GameState.INFINITE_MAP)


func _on_infinite_map_level_selected(level_number: int) -> void:
	if _state != GameState.INFINITE_MAP:
		return
	AudioManager.play_ui_click()
	if _infinite_map_view != null:
		_infinite_map_view.hide_map()
	_start_infinite_level(level_number)


func _on_infinite_map_back_requested() -> void:
	if _state != GameState.INFINITE_MAP:
		return
	AudioManager.play_ui_click()
	_show_home()


func _show_shape_picker() -> void:
	_transition_token += 1
	_cancel_pending_generation()
	AudioManager.reset_streak()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	_loading_overlay.visible = false
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)
	var shapes: Array[ShapeDefinition] = BoardShapes.get_all_shapes()
	var cleared_counts: Dictionary[String, int] = {}
	for shape: ShapeDefinition in shapes:
		cleared_counts[shape.id] = SaveManager.get_shape_clear_count(shape.id)
	_home_view.show_shape_picker(
		shapes,
		cleared_counts,
		SaveManager.get_shape_clear_count("random")
	)
	_set_state(GameState.SHAPE_SELECT)


func _show_grids_picker() -> void:
	if not GameConfig.ENABLE_GRIDS_MODE:
		return
	_transition_token += 1
	_cancel_pending_generation()
	AudioManager.reset_streak()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	_loading_overlay.visible = false
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)
	_home_view.show_grids_picker(SaveManager.grids_cleared)
	_set_state(GameState.GRID_SELECT)


func _start_infinite_level(level_number: int) -> void:
	_active_mode = "infinite"
	_active_shape_id = ""
	_current_level = InfiniteProgression.clamp_level(level_number)
	var level: LevelData = _level_generator.generate_infinite_level(_current_level)
	_load_generated_level(level)


func _start_shape_level(shape_id: String, puzzle_index: int = -1) -> void:
	var shape: ShapeDefinition = BoardShapes.get_shape_by_id(shape_id)
	if shape == null:
		_show_shape_picker()
		return
	_active_mode = "shape"
	_active_shape_id = shape.id
	_current_level = puzzle_index if puzzle_index >= 1 else SaveManager.get_shape_level(shape.id)
	var level: LevelData = _level_generator.generate_shape_level(shape, _current_level)
	_load_generated_level(level)


func _start_random_shapes() -> void:
	var shape: Dictionary = ShapeMasks.pick_random_shape_challenge(
		_random_shape_rng,
		_previous_random_shape_id
	)
	if shape.is_empty():
		push_error("GameController: Shapes silhouette pool is empty.")
		_show_home()
		return
	_active_random_shape_id = str(shape["id"])
	_active_random_shape_label = str(shape["label"])
	_active_random_shape_mask = shape["mask"]
	_active_random_shape_width = int(shape["width"])
	_active_random_shape_height = int(shape["height"])
	_active_random_difficulty = int(shape["difficulty"])
	_active_random_difficulty_id = str(shape["difficulty_id"])
	_active_random_difficulty_label = str(shape["difficulty_label"])
	_previous_random_shape_id = _active_random_shape_id
	_current_level = SaveManager.get_shape_level("random")
	_start_random_shape_level(_current_level)


func _start_random_shape_level(puzzle_index: int) -> void:
	if _active_random_shape_id.is_empty() or _active_random_shape_mask.is_empty():
		push_error("GameController: no Random Shapes silhouette is active.")
		_show_shape_picker()
		return
	_active_mode = "random_shapes"
	_active_shape_id = ""
	_current_level = maxi(1, puzzle_index)
	_start_random_shape_level_async(
		_active_random_shape_id,
		_active_random_shape_mask,
		_current_level
	)


func _start_grid_level(grid_w: int, grid_h: int, puzzle_index: int = 1) -> void:
	if not GameConfig.ENABLE_GRIDS_MODE:
		return
	var safe_w: int = GridPresets.clamp_grid_size(grid_w)
	var safe_h: int = GridPresets.clamp_grid_size(grid_h)
	_active_mode = "grid"
	_active_shape_id = ""
	_active_grid_size = Vector2i(safe_w, safe_h)
	_current_level = maxi(1, puzzle_index)

	if safe_w * safe_h >= GameConfig.ASYNC_GENERATION_THRESHOLD_CELLS:
		_start_grid_level_async(safe_w, safe_h, _current_level)
		return

	var level: LevelData = _level_generator.generate_grid_level(safe_w, safe_h, _current_level)
	_load_generated_level(level)


func _start_grid_level_async(grid_w: int, grid_h: int, seed_index: int) -> void:
	_transition_token += 1
	_generation_request_id += 1
	var req_id: int = _generation_request_id
	if _active_gen_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_active_gen_task_id)
		_active_gen_task_id = -1
		_active_gen_holder = null

	_set_state(GameState.LOADING_LEVEL)
	AudioManager.reset_streak()
	_home_view.hide_view()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)

	_loading_label.text = GameConfig.TEXT_GENERATING_FMT % [grid_w, grid_h]
	_loading_overlay.visible = true

	var holder: _AsyncGenResult = _AsyncGenResult.new()
	holder.request_id = req_id
	_active_gen_holder = holder
	_active_gen_task_id = WorkerThreadPool.add_task(func() -> void:
		var gen: LevelGenerator = LevelGenerator.new()
		holder.level = gen.generate_grid_level(grid_w, grid_h, seed_index)
	)
	set_process(true)


func _start_random_shape_level_async(
	shape_id: String,
	shape_mask: PackedByteArray,
	seed_index: int
) -> void:
	var grid_w: int = _active_random_shape_width if _active_random_shape_width >= 20 else 32
	var grid_h: int = _active_random_shape_height if _active_random_shape_height >= 20 else 32
	var diff: int = _active_random_difficulty
	_transition_token += 1
	_generation_request_id += 1
	var req_id: int = _generation_request_id
	if _active_gen_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_active_gen_task_id)
		_active_gen_task_id = -1
		_active_gen_holder = null

	_set_state(GameState.LOADING_LEVEL)
	AudioManager.reset_streak()
	_home_view.hide_view()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)
	_loading_label.text = GameConfig.TEXT_GENERATING_FMT % [grid_w, grid_h]
	_loading_overlay.visible = true

	var holder: _AsyncGenResult = _AsyncGenResult.new()
	holder.request_id = req_id
	_active_gen_holder = holder
	_active_gen_task_id = WorkerThreadPool.add_task(func() -> void:
		var gen: LevelGenerator = LevelGenerator.new()
		holder.level = gen.generate_random_shape_level(
			shape_id,
			grid_w,
			grid_h,
			shape_mask,
			seed_index,
			diff
		)
	)
	set_process(true)


func _reload_active_level() -> void:
	if _active_mode == "shape":
		_start_shape_level(_active_shape_id, _current_level)
	elif _active_mode == "random_shapes":
		_start_random_shape_level(_current_level)
	elif _active_mode == "grid":
		_start_grid_level(_active_grid_size.x, _active_grid_size.y, _current_level)
	elif _active_mode == "story":
		_start_story_level(_active_story_level)
	else:
		_start_infinite_level(_current_level)


func _load_generated_level(level: LevelData) -> void:
	_transition_token += 1
	_set_state(GameState.LOADING_LEVEL)
	AudioManager.reset_streak()
	_home_view.hide_view()
	if _infinite_map_view != null:
		_infinite_map_view.hide_map()
	_loading_overlay.visible = false
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	_set_gameplay_chrome_visible(true)

	if level == null:
		push_error("GameController: generated level is null.")
		_show_home()
		return

	_current_level_data = level
	_max_hearts = maxi(1, level.hearts)
	_hearts = _max_hearts
	_board_state.load_level(level)
	_apply_safe_area()
	_board_view.build_board(level, get_viewport_rect().size)
	if _active_mode == "story":
		var spec: Dictionary = StoryProgression.get_level_spec(_active_story_level)
		_board_view.story_chamber_rect = spec["chamber_rect"]
		if _story_chamber_view != null:
			var r: Rect2 = _board_view.get_chamber_local_rect()
			_story_chamber_view.position = r.position
			_story_chamber_view.size = r.size
			_story_chamber_view.configure_event(_active_story_event, SaveManager.reduced_motion)
		_hazard_progress = 0.0
		_hazard_active = true
		set_process(true)
	else:
		_board_view.story_chamber_rect = Rect2i()
		_hazard_active = false
		if _story_chamber_view != null:
			_story_chamber_view.hide_chamber()
	_update_hud(false)
	_set_state(GameState.READY)


func _on_arrow_tapped(arrow_id: int) -> void:
	if _state != GameState.READY:
		return
	if _board_view.is_arrow_busy(arrow_id):
		return

	_board_view.clear_hint()
	if _board_state.try_remove_arrow(arrow_id):
		_board_view.play_arrow_escape(arrow_id)
		AudioManager.play_escape()
		if _active_mode == "story" and _hazard_active:
			_hazard_progress = maxf(0.0, _hazard_progress - _hazard_clear_relief)
			if _story_chamber_view != null:
				_story_chamber_view.set_hazard_progress(_hazard_progress)
				_story_chamber_view.trigger_relief_pulse()
		if _board_state.is_cleared():
			_handle_level_cleared()
	else:
		_board_view.play_arrow_bump(arrow_id)
		AudioManager.play_blocked()
		_hearts = maxi(0, _hearts - 1)
		if _active_mode == "story" and _hazard_active:
			_hazard_progress = minf(1.0, _hazard_progress + _hazard_mistake_penalty)
			if _story_chamber_view != null:
				_story_chamber_view.set_hazard_progress(_hazard_progress)
		_update_hud(true)
		_vibrate_heart_loss()
		if _hearts <= 0 or (_active_mode == "story" and _hazard_progress >= 1.0):
			_handle_game_over()


func _on_home_button_pressed() -> void:
	if _state == GameState.LOADING_LEVEL or _state == GameState.OVERLAY_OPEN:
		return
	AudioManager.play_ui_click()
	_return_to_mode_origin()


func _on_home_story_selected() -> void:
	if _state != GameState.HOME:
		return
	AudioManager.play_ui_click()
	_start_story_level(SaveManager.story_level_reached)


func _start_story_level(story_level: int) -> void:
	_active_mode = "story"
	_active_story_level = maxi(1, story_level)
	_current_level = _active_story_level
	var spec: Dictionary = StoryProgression.get_level_spec(_active_story_level)
	_active_story_event = int(spec["event_type"])
	_hazard_duration_sec = float(spec["hazard_duration_sec"])
	_hazard_mistake_penalty = float(spec["mistake_penalty_ratio"])
	_hazard_clear_relief = float(spec["clear_relief_ratio"])
	_hazard_progress = 0.0
	_hazard_active = false

	var grid_w: int = int(spec["width"])
	var grid_h: int = int(spec["height"])
	_transition_token += 1
	_generation_request_id += 1
	var req_id: int = _generation_request_id
	if _active_gen_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_active_gen_task_id)
		_active_gen_task_id = -1
		_active_gen_holder = null

	_set_state(GameState.LOADING_LEVEL)
	AudioManager.reset_streak()
	_home_view.hide_view()
	_hide_popup()
	_hide_quit_popup()
	_hide_settings_popup()
	_hide_levels_popup()
	if _story_chamber_view != null:
		_story_chamber_view.hide_chamber()
	_board_view.clear_board()
	_set_gameplay_chrome_visible(false)
	_loading_label.text = GameConfig.TEXT_GENERATING_FMT % [grid_w, grid_h]
	_loading_overlay.visible = true

	var lvl_to_gen: int = _active_story_level
	var holder: _AsyncGenResult = _AsyncGenResult.new()
	holder.request_id = req_id
	_active_gen_holder = holder
	_active_gen_task_id = WorkerThreadPool.add_task(func() -> void:
		var gen: LevelGenerator = LevelGenerator.new()
		holder.level = gen.generate_story_level(lvl_to_gen)
	)
	set_process(true)


func _on_home_infinite_selected() -> void:
	if _state != GameState.HOME:
		return
	AudioManager.play_ui_click()
	_show_infinite_map()


func _on_home_levels_requested() -> void:
	if _state != GameState.HOME:
		return
	AudioManager.play_ui_click()
	_show_infinite_map()


func _on_home_shapes_menu_requested() -> void:
	if _state != GameState.HOME:
		return
	AudioManager.play_ui_click()
	_show_shape_picker()


func _on_home_shape_selected(shape_id: String) -> void:
	if _state != GameState.SHAPE_SELECT:
		return
	AudioManager.play_ui_click()
	_start_shape_level(shape_id)


func _on_home_random_shapes_selected() -> void:
	if _state != GameState.HOME and _state != GameState.SHAPE_SELECT:
		return
	AudioManager.play_ui_click()
	_start_random_shapes()


func _on_home_grids_menu_requested() -> void:
	if not GameConfig.ENABLE_GRIDS_MODE or _state != GameState.HOME:
		return
	AudioManager.play_ui_click()
	_show_grids_picker()


func _on_home_grid_selected(grid_w: int, grid_h: int) -> void:
	if not GameConfig.ENABLE_GRIDS_MODE or _state != GameState.GRID_SELECT:
		return
	AudioManager.play_ui_click()
	_start_grid_level(grid_w, grid_h, 1)


func _on_home_settings_requested() -> void:
	if _state != GameState.HOME:
		return
	AudioManager.play_ui_click()
	_open_settings_popup()


func _on_home_back_requested() -> void:
	if _state != GameState.SHAPE_SELECT and _state != GameState.GRID_SELECT:
		return
	AudioManager.play_ui_click()
	_show_home()


func _on_restart_pressed() -> void:
	if _state != GameState.READY:
		return
	AudioManager.play_ui_click()
	if _is_board_untouched():
		_reload_active_level()
		return
	if SaveManager.spend_asset(EconomyConfig.AssetType.RETRY, 1):
		_refresh_asset_hud()
		_reload_active_level()
	else:
		_open_asset_store(EconomyConfig.AssetType.RETRY)


func _on_hint_pressed() -> void:
	if _state != GameState.READY:
		return
	AudioManager.play_ui_click()
	var hint_id: int = _board_state.get_hint_arrow_id()
	if hint_id == BoardState.EMPTY_CELL:
		return
	if _board_view._hinted_arrow_id != -1:
		_board_view.show_hint(hint_id, SaveManager.reduced_motion)
		return
	if SaveManager.spend_asset(EconomyConfig.AssetType.HINT, 1):
		_refresh_asset_hud()
		_board_view.show_hint(hint_id, SaveManager.reduced_motion)
	else:
		_open_asset_store(EconomyConfig.AssetType.HINT)


func _is_board_untouched() -> bool:
	if _current_level_data == null:
		return true
	var untouched_arrows: bool = _board_state.get_remaining_count() == _current_level_data.arrows.size()
	var full_hearts: bool = _hearts >= _max_hearts
	var low_hazard: bool = _active_mode != "story" or _hazard_progress < 0.02
	return untouched_arrows and full_hearts and low_hazard


func _refresh_asset_hud() -> void:
	if _hint_button != null:
		_hint_button.text = "%s · %d" % [GameConfig.TEXT_BTN_HINT, SaveManager.get_asset_balance(EconomyConfig.AssetType.HINT)]
	if _restart_button != null:
		_restart_button.text = "%s · %d" % [GameConfig.TEXT_BTN_RESTART, SaveManager.get_asset_balance(EconomyConfig.AssetType.RETRY)]


func _open_asset_store(asset_type: int) -> void:
	if _asset_store_modal == null:
		return
	_hazard_active = false if _active_mode != "story" else _hazard_active
	if _story_chamber_view != null:
		_story_chamber_view.set_paused(true)
	_state_before_overlay = _state
	_asset_store_modal.open_for_asset(
		asset_type,
		SaveManager.get_asset_balance(EconomyConfig.AssetType.HINT),
		SaveManager.get_asset_balance(EconomyConfig.AssetType.RETRY)
	)
	_set_state(GameState.OVERLAY_OPEN)


func _on_asset_store_closed() -> void:
	if _story_chamber_view != null and _active_mode == "story" and _hazard_active:
		_story_chamber_view.set_paused(false)
	_set_state(_state_before_overlay)
	_refresh_asset_hud()


func _on_reset_view_pressed() -> void:
	if _state != GameState.READY:
		return
	AudioManager.play_ui_click()
	_board_view.reset_view()


func _on_board_zoom_changed(new_zoom: float) -> void:
	if _reset_view_button != null:
		_reset_view_button.visible = new_zoom > 1.05


func _handle_level_cleared() -> void:
	if _state != GameState.READY:
		return
	_set_state(GameState.LEVEL_CLEARED)
	var token: int = _transition_token
	var is_first_clear: bool = _current_level >= SaveManager.highest_level_reached
	var rewards: Dictionary = EconomyConfig.get_win_rewards(
		_active_mode,
		is_first_clear,
		_hearts,
		_active_random_difficulty_id
	)
	var granted: Dictionary = SaveManager.grant_assets(int(rewards["hints"]), int(rewards["retries"]))
	if _active_mode == "shape":
		SaveManager.record_shape_clear(_active_shape_id, _hearts)
	elif _active_mode == "random_shapes":
		SaveManager.record_shape_clear("random", _hearts)
		SaveManager.record_shape_difficulty_clear(_active_random_difficulty_id)
	elif _active_mode == "grid":
		var grid_key: String = GridPresets.get_preset_key(_active_grid_size.x, _active_grid_size.y)
		SaveManager.record_grid_clear(grid_key)
	elif _active_mode == "story":
		_hazard_active = false
		if _story_chamber_view != null:
			_story_chamber_view.trigger_rescue_win()
		SaveManager.record_story_clear(_active_story_level)
	elif _active_mode == "infinite":
		SaveManager.record_infinite_clear(_current_level, _hearts)
	_refresh_asset_hud()
	var reward_note: String = ""
	if int(granted["hints"]) > 0 or int(granted["retries"]) > 0:
		reward_note = "\n+%d Hint · +%d Retry" % [int(granted["hints"]), int(granted["retries"])]
	await get_tree().create_timer(GameConfig.LEVEL_CLEAR_DELAY).timeout
	if not is_inside_tree() or token != _transition_token or _state != GameState.LEVEL_CLEARED:
		return
	AudioManager.play_level_clear()
	if _active_mode == "shape":
		var shape_name: String = _get_active_shape_display_name()
		_show_popup(
			(GameConfig.TEXT_SHAPE_CLEARED_TITLE_FMT % [shape_name, _current_level]) + reward_note,
			GameConfig.TEXT_BTN_NEXT_PUZZLE,
			PopupAction.NEXT_LEVEL
		)
	elif _active_mode == "random_shapes":
		_show_popup(
			(GameConfig.TEXT_RANDOM_SHAPE_CLEARED_FMT % [
				_active_random_shape_label,
				_current_level,
			]) + reward_note,
			GameConfig.TEXT_BTN_NEXT_PUZZLE,
			PopupAction.NEXT_LEVEL
		)
	elif _active_mode == "grid":
		_show_popup(
			(GameConfig.TEXT_GRID_CLEARED_TITLE_FMT % [_active_grid_size.x, _active_grid_size.y]) + reward_note,
			GameConfig.TEXT_BTN_NEXT_GRID,
			PopupAction.NEXT_LEVEL
		)
	elif _active_mode == "infinite" and InfiniteProgression.is_max_level(_current_level):
		_show_popup(
			("All %d Levels Cleared! More coming in a future update." % InfiniteProgression.MAX_LEVEL) + reward_note,
			"Back to Map",
			PopupAction.REPLAY_FROM_START
		)
	else:
		_show_popup(
			(GameConfig.TEXT_CLEARED_FMT % _current_level) + reward_note,
			GameConfig.TEXT_BTN_NEXT,
			PopupAction.NEXT_LEVEL
		)


func _handle_game_over() -> void:
	_set_state(GameState.GAME_OVER)
	var token: int = _transition_token
	await get_tree().create_timer(GameConfig.GAME_OVER_DELAY).timeout
	if not is_inside_tree() or token != _transition_token or _state != GameState.GAME_OVER:
		return
	AudioManager.play_game_over()
	_show_popup(
		GameConfig.TEXT_OUT_OF_HEARTS,
		GameConfig.TEXT_BTN_RETRY,
		PopupAction.RETRY_LEVEL
	)


func _get_active_shape_display_name() -> String:
	if _active_mode == "random_shapes":
		return _active_random_shape_label
	var shape: ShapeDefinition = BoardShapes.get_shape_by_id(_active_shape_id)
	if shape != null:
		return shape.display_name
	return _active_shape_id.capitalize()


func _update_hud(animate_heart_loss: bool = false) -> void:
	if _active_mode == "shape":
		_level_label.text = GameConfig.TEXT_SHAPE_HUD_FMT % [
			_get_active_shape_display_name(),
			_current_level,
		]
	elif _active_mode == "random_shapes":
		_level_label.text = "Shapes · %s · %s" % [
			_active_random_shape_label,
			_active_random_difficulty_label,
		]
	elif _active_mode == "grid":
		_level_label.text = GameConfig.TEXT_GRID_HUD_FMT % [
			_active_grid_size.x,
			_active_grid_size.y,
			_current_level,
		]
	elif _active_mode == "story":
		var meta: Dictionary = StoryProgression.get_event_meta(_active_story_event)
		_level_label.text = "Story · Lv %d · %s" % [_active_story_level, str(meta["label"])]
	else:
		_level_label.text = GameConfig.TEXT_LEVEL_FMT % _current_level
	_hearts_view.set_reduced_motion(SaveManager.reduced_motion)
	_hearts_view.set_hearts(_hearts, _max_hearts, animate_heart_loss)
	_refresh_asset_hud()


func _show_popup(message: String, button_text: String, action: PopupAction) -> void:
	_pending_action = action
	_status_label.text = message
	_action_button.text = button_text
	_result_popup.visible = true


func _hide_popup() -> void:
	_pending_action = PopupAction.NONE
	_result_popup.visible = false


func _open_quit_popup() -> void:
	_state_before_overlay = _state
	_quit_popup.visible = true
	_set_state(GameState.OVERLAY_OPEN)


func _hide_quit_popup() -> void:
	if _quit_popup != null:
		_quit_popup.visible = false


func _dismiss_quit_popup() -> void:
	_hide_quit_popup()
	_set_state(_state_before_overlay)


func _open_settings_popup() -> void:
	_state_before_overlay = _state
	_sync_settings_ui()
	_settings_popup.visible = true
	_set_state(GameState.OVERLAY_OPEN)


func _hide_settings_popup() -> void:
	if _settings_popup != null:
		_settings_popup.visible = false


func _dismiss_settings_popup() -> void:
	_hide_settings_popup()
	_set_state(_state_before_overlay)


func _sync_settings_ui() -> void:
	_syncing_settings = true
	if _sound_toggle_button != null:
		_sound_toggle_button.button_pressed = SaveManager.sound_enabled
		_update_toggle_button_visual(_sound_toggle_button, SaveManager.sound_enabled)
	if _vibration_toggle_button != null:
		_vibration_toggle_button.button_pressed = SaveManager.haptics_enabled
		_update_toggle_button_visual(_vibration_toggle_button, SaveManager.haptics_enabled)
	if _reduced_motion_toggle_button != null:
		_reduced_motion_toggle_button.button_pressed = SaveManager.reduced_motion
		_update_toggle_button_visual(_reduced_motion_toggle_button, SaveManager.reduced_motion)
	_syncing_settings = false


func _update_toggle_button_visual(button: Button, enabled: bool) -> void:
	if button == null:
		return
	button.text = GameConfig.TEXT_TOGGLE_ON if enabled else GameConfig.TEXT_TOGGLE_OFF
	UIStyles.apply_button_style(
		button,
		UIStyles.ButtonVariant.PRIMARY if enabled else UIStyles.ButtonVariant.SECONDARY
	)


func _on_sound_toggled(enabled: bool) -> void:
	if _syncing_settings:
		return
	SaveManager.set_sound_enabled(enabled)
	_update_toggle_button_visual(_sound_toggle_button, enabled)
	if enabled:
		AudioManager.play_ui_click()
	else:
		AudioManager.stop_all()


func _on_vibration_toggled(enabled: bool) -> void:
	if _syncing_settings:
		return
	SaveManager.set_haptics_enabled(enabled)
	_update_toggle_button_visual(_vibration_toggle_button, enabled)
	AudioManager.play_ui_click()


func _on_reduced_motion_toggled(enabled: bool) -> void:
	if _syncing_settings:
		return
	SaveManager.set_reduced_motion(enabled)
	_update_toggle_button_visual(_reduced_motion_toggle_button, enabled)
	if _hearts_view != null:
		_hearts_view.set_reduced_motion(enabled)
	AudioManager.play_ui_click()


func _on_settings_close_pressed() -> void:
	AudioManager.play_ui_click()
	_dismiss_settings_popup()


func _open_levels_popup() -> void:
	_state_before_overlay = _state
	_rebuild_levels_grid()
	_levels_popup.visible = true
	_set_state(GameState.OVERLAY_OPEN)


func _hide_levels_popup() -> void:
	if _levels_popup != null:
		_levels_popup.visible = false


func _dismiss_levels_popup() -> void:
	_hide_levels_popup()
	_set_state(_state_before_overlay)


func _rebuild_levels_grid() -> void:
	if _levels_grid == null:
		return
	for child: Node in _levels_grid.get_children():
		_levels_grid.remove_child(child)
		child.queue_free()

	var frontier: int = maxi(1, SaveManager.highest_level_reached)
	for lvl: int in range(1, frontier + 1):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(96.0, 72.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 22)
		if lvl == frontier:
			btn.text = str(lvl)
			UIStyles.apply_button_style(btn, UIStyles.ButtonVariant.PRIMARY)
		else:
			btn.text = "%d ✓" % lvl
			UIStyles.apply_button_style(btn, UIStyles.ButtonVariant.SECONDARY)
		btn.pressed.connect(_on_level_tile_pressed.bind(lvl))
		_levels_grid.add_child(btn)


func _on_level_tile_pressed(level_number: int) -> void:
	if _state != GameState.OVERLAY_OPEN or not _levels_popup.visible:
		return
	AudioManager.play_ui_click()
	_hide_levels_popup()
	_start_infinite_level(level_number)


func _on_levels_close_pressed() -> void:
	AudioManager.play_ui_click()
	_dismiss_levels_popup()


func handle_back_request() -> void:
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_back_msec < BACK_DEBOUNCE_MSEC:
		return
	_last_back_msec = now_msec

	if _asset_store_modal != null and _asset_store_modal.visible:
		AudioManager.play_ui_click()
		_asset_store_modal.close_modal()
		_on_asset_store_closed()
		return

	var quit_visible: bool = _quit_popup != null and _quit_popup.visible
	var settings_visible: bool = _settings_popup != null and _settings_popup.visible
	var levels_visible: bool = _levels_popup != null and _levels_popup.visible
	var result_visible: bool = _result_popup != null and _result_popup.visible
	var loading_visible: bool = _loading_overlay != null and _loading_overlay.visible
	var in_gameplay: bool = (
		_state == GameState.READY
		or _state == GameState.LEVEL_CLEARED
		or _state == GameState.GAME_OVER
		or _state == GameState.LOADING_LEVEL
	)
	var in_submenu: bool = (
		_state == GameState.INFINITE_MAP
		or _state == GameState.SHAPE_SELECT
		or _state == GameState.GRID_SELECT
	)
	var in_home: bool = _state == GameState.HOME

	var action: BackNavigation.BackAction = BackNavigation.resolve_back_action(
		quit_visible,
		settings_visible,
		levels_visible,
		result_visible,
		loading_visible,
		in_gameplay,
		in_submenu,
		in_home
	)
	if action == BackNavigation.BackAction.NONE:
		return

	AudioManager.play_ui_click()
	match action:
		BackNavigation.BackAction.CLOSE_QUIT_POPUP:
			_dismiss_quit_popup()
		BackNavigation.BackAction.CLOSE_SETTINGS_MODAL:
			_dismiss_settings_popup()
		BackNavigation.BackAction.CLOSE_LEVELS_MODAL:
			_dismiss_levels_popup()
		BackNavigation.BackAction.DISMISS_RESULT_POPUP_TO_ORIGIN:
			_hide_popup()
			_return_to_mode_origin()
		BackNavigation.BackAction.CANCEL_GENERATION_TO_ORIGIN:
			_cancel_pending_generation()
			_return_to_mode_origin()
		BackNavigation.BackAction.RETURN_GAMEPLAY_TO_ORIGIN:
			_return_to_mode_origin()
		BackNavigation.BackAction.RETURN_SUBMENU_TO_HOME:
			_show_home()
		BackNavigation.BackAction.OPEN_QUIT_POPUP:
			_open_quit_popup()


func _return_to_mode_origin() -> void:
	if _active_mode == "infinite":
		_show_infinite_map()
	elif _active_mode == "shape" or _active_mode == "random_shapes":
		_show_home()
	elif _active_mode == "grid":
		_show_grids_picker()
	else:
		_show_home()


func _on_quit_cancel_pressed() -> void:
	AudioManager.play_ui_click()
	_dismiss_quit_popup()


func _on_quit_confirm_pressed() -> void:
	AudioManager.play_ui_click()
	SaveManager.flush_if_dirty()
	if is_inside_tree():
		get_tree().quit()


func _on_action_button_pressed() -> void:
	if _pending_action == PopupAction.NONE or not _result_popup.visible:
		return
	var action: PopupAction = _pending_action
	_hide_popup()
	AudioManager.play_ui_click()
	match action:
		PopupAction.NEXT_LEVEL:
			if _active_mode == "shape":
				_start_shape_level(_active_shape_id, SaveManager.get_shape_level(_active_shape_id))
			elif _active_mode == "random_shapes":
				_start_random_shapes()
			elif _active_mode == "grid":
				_start_grid_level(_active_grid_size.x, _active_grid_size.y, _current_level + 1)
			elif _active_mode == "story":
				_start_story_level(_active_story_level + 1)
			else:
				_start_infinite_level(_current_level + 1)
		PopupAction.RETRY_LEVEL:
			_reload_active_level()
		PopupAction.REPLAY_FROM_START:
			_show_infinite_map()
		PopupAction.NONE:
			pass


func _on_viewport_size_changed() -> void:
	_apply_safe_area()


func _apply_safe_area() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	var window_rect: Rect2i = Rect2i(
		DisplayServer.window_get_position(),
		DisplayServer.window_get_size()
	)
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var is_mobile: bool = OS.has_feature("mobile")
	var insets: Vector4 = BoardView.compute_safe_insets(
		safe_area,
		window_rect,
		viewport_size,
		is_mobile
	)

	var left_safe_vp: float = insets.x
	var top_safe_vp: float = insets.y
	var right_safe_vp: float = insets.z
	var bottom_safe_vp: float = insets.w

	var hud_top: float = maxf(_base_top_bar_top, top_safe_vp + GameConfig.SAFE_AREA_HUD_GAP)
	_top_bar.offset_top = hud_top
	_top_bar.offset_bottom = hud_top + _base_top_bar_height
	_top_bar.offset_left = _base_top_bar_left + left_safe_vp
	_top_bar.offset_right = _base_top_bar_right - right_safe_vp

	var bottom_margin: float = maxf(
		absf(_base_bottom_bar_bottom),
		bottom_safe_vp + GameConfig.SAFE_AREA_HUD_GAP
	)
	_bottom_bar.offset_bottom = -bottom_margin
	_bottom_bar.offset_top = -(bottom_margin + _base_bottom_bar_height)
	_bottom_bar.offset_left = _base_bottom_bar_left + left_safe_vp
	_bottom_bar.offset_right = _base_bottom_bar_right - right_safe_vp

	_top_hud_bg.offset_top = 0.0
	_top_hud_bg.offset_bottom = _top_bar.offset_bottom + 12.0
	_bottom_hud_bg.offset_top = _bottom_bar.offset_top - 12.0
	_bottom_hud_bg.offset_bottom = 0.0

	var board_top_inset: float = maxf(
		GameConfig.BOARD_TOP_INSET,
		_top_bar.offset_bottom + GameConfig.BOARD_HUD_GAP
	)
	var board_bottom_inset: float = maxf(
		GameConfig.BOARD_BOTTOM_INSET,
		absf(_bottom_bar.offset_top) + GameConfig.BOARD_HUD_GAP
	)
	var board_horizontal_inset: float = maxf(
		GameConfig.BOARD_MARGIN_X,
		left_safe_vp + right_safe_vp + GameConfig.BOARD_MARGIN_X
	)

	if _home_view != null:
		_home_view.apply_safe_insets(insets)
	if _infinite_map_view != null:
		_infinite_map_view.apply_safe_insets(insets)

	_board_view.set_safe_insets(board_top_inset, board_bottom_inset, board_horizontal_inset)
	_board_view.update_layout(viewport_size)


func _vibrate_heart_loss() -> void:
	if SaveManager.haptics_enabled:
		Input.vibrate_handheld(GameConfig.HAPTIC_BLOCKED_MS)
