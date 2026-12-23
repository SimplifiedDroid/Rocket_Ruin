class_name GameController
extends Node2D

enum GameState {
	INITIALIZING,
	LOADING_LEVEL,
	READY,
	LEVEL_CLEARED,
	GAME_OVER,
	OVERLAY_OPEN,
}

enum PopupAction {
	NONE,
	NEXT_LEVEL,
	RETRY_LEVEL,
	REPLAY_FROM_START,
}

@onready var _board_view: BoardView = %BoardRoot as BoardView
@onready var _top_bar: HBoxContainer = %TopBar as HBoxContainer
@onready var _level_label: Label = %LevelLabel as Label
@onready var _hearts_label: Label = %HeartsLabel as Label
@onready var _result_popup: ColorRect = %ResultPopup as ColorRect
@onready var _status_label: Label = %StatusLabel as Label
@onready var _action_button: Button = %ActionButton as Button
@onready var _quit_popup: ColorRect = %QuitPopup as ColorRect
@onready var _quit_label: Label = %QuitLabel as Label
@onready var _quit_cancel_button: Button = %QuitCancelButton as Button
@onready var _quit_confirm_button: Button = %QuitConfirmButton as Button

var _board_state: BoardState = BoardState.new()
var _state: GameState = GameState.INITIALIZING
var _current_level: int = 1
var _hearts: int = GameConfig.DEFAULT_HEARTS
var _pending_action: PopupAction = PopupAction.NONE

var _base_top_bar_top: float = 48.0
var _base_top_bar_height: float = 64.0
var _base_top_bar_left: float = 28.0
var _base_top_bar_right: float = -28.0


func _ready() -> void:
	_set_state(GameState.INITIALIZING)
	get_tree().set_auto_accept_quit(false)

	_base_top_bar_top = _top_bar.offset_top
	_base_top_bar_height = maxf(1.0, _top_bar.offset_bottom - _top_bar.offset_top)
	_base_top_bar_left = _top_bar.offset_left
	_base_top_bar_right = _top_bar.offset_right

	_quit_label.text = GameConfig.TEXT_QUIT_PROMPT
	_quit_cancel_button.text = GameConfig.TEXT_BTN_CANCEL
	_quit_confirm_button.text = GameConfig.TEXT_BTN_EXIT

	_board_view.arrow_tapped.connect(_on_arrow_tapped)
	_action_button.pressed.connect(_on_action_button_pressed)
	_quit_cancel_button.pressed.connect(_on_quit_cancel_pressed)
	_quit_confirm_button.pressed.connect(_on_quit_confirm_pressed)
	get_viewport().size_changed.connect(_on_viewport_size_changed)

	_apply_safe_area()

	var startup_level: int = _resolve_startup_level(SaveManager.current_level)
	if startup_level != SaveManager.current_level:
		SaveManager.set_current_level(startup_level)
	_load_level(startup_level)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_inside_tree():
			get_tree().quit()


func _set_state(new_state: GameState) -> void:
	_state = new_state
	if _board_view != null:
		_board_view.set_input_enabled(_state == GameState.READY)


func _resolve_startup_level(saved_level: int) -> int:
	var max_level: int = LevelLoader.get_max_level()
	if max_level <= 0:
		return 1
	var clamped: int = clampi(saved_level, 1, max_level)
	if LevelLoader.level_exists(clamped):
		return clamped
	return 1


func _load_level(level_number: int) -> void:
	_set_state(GameState.LOADING_LEVEL)
	_current_level = level_number
	_hide_popup()
	_hide_quit_popup()

	if not LevelLoader.level_exists(level_number):
		_board_view.clear_board()
		_show_popup(
			GameConfig.TEXT_ALL_CLEARED,
			GameConfig.TEXT_BTN_REPLAY,
			PopupAction.REPLAY_FROM_START
		)
		_set_state(GameState.OVERLAY_OPEN)
		return

	var level: LevelData = LevelLoader.load_level(level_number)
	if level == null:
		push_error("GameController: failed to load level %d" % level_number)
		return

	_hearts = level.hearts
	_board_state.load_level(level)
	_apply_safe_area()
	_board_view.build_board(level, get_viewport_rect().size)
	_update_hud()
	_set_state(GameState.READY)


func _on_arrow_tapped(arrow_id: int) -> void:
	if _state != GameState.READY:
		return
	if _board_view.is_arrow_busy(arrow_id):
		return

	if _board_state.try_remove_arrow(arrow_id):
		_board_view.play_arrow_escape(arrow_id)
		_vibrate(GameConfig.HAPTIC_ESCAPE_MS)
		if _board_state.is_cleared():
			_handle_level_cleared()
	else:
		_board_view.play_arrow_bump(arrow_id)
		_hearts = maxi(0, _hearts - 1)
		_update_hud()
		_vibrate(GameConfig.HAPTIC_BLOCKED_MS)
		if _hearts <= 0:
			_handle_game_over()


func _handle_level_cleared() -> void:
	_set_state(GameState.LEVEL_CLEARED)
	SaveManager.record_level_clear(_current_level, _hearts, _current_level + 1)
	await get_tree().create_timer(GameConfig.LEVEL_CLEAR_DELAY).timeout
	if not is_inside_tree() or _state != GameState.LEVEL_CLEARED:
		return
	_show_popup(
		GameConfig.TEXT_CLEARED_FMT % _current_level,
		GameConfig.TEXT_BTN_NEXT,
		PopupAction.NEXT_LEVEL
	)


func _handle_game_over() -> void:
	_set_state(GameState.GAME_OVER)
	await get_tree().create_timer(GameConfig.GAME_OVER_DELAY).timeout
	if not is_inside_tree() or _state != GameState.GAME_OVER:
		return
	_show_popup(
		GameConfig.TEXT_OUT_OF_HEARTS,
		GameConfig.TEXT_BTN_RETRY,
		PopupAction.RETRY_LEVEL
	)


func _update_hud() -> void:
	_level_label.text = GameConfig.TEXT_LEVEL_FMT % _current_level
	var heart_unit: String = GameConfig.HEART_GLYPH + " "
	_hearts_label.text = heart_unit.repeat(_hearts).strip_edges()


func _show_popup(message: String, button_text: String, action: PopupAction) -> void:
	_pending_action = action
	_status_label.text = message
	_action_button.text = button_text
	_result_popup.visible = true


func _hide_popup() -> void:
	_pending_action = PopupAction.NONE
	_result_popup.visible = false


func _open_quit_popup() -> void:
	_quit_popup.visible = true
	_set_state(GameState.OVERLAY_OPEN)


func _hide_quit_popup() -> void:
	if _quit_popup != null:
		_quit_popup.visible = false


func _dismiss_quit_popup() -> void:
	_hide_quit_popup()
	_set_state(GameState.READY)


func _handle_back_request() -> void:
	if _quit_popup != null and _quit_popup.visible:
		_dismiss_quit_popup()
		return

	if _state == GameState.READY:
		_open_quit_popup()


func _on_quit_cancel_pressed() -> void:
	_dismiss_quit_popup()


func _on_quit_confirm_pressed() -> void:
	if is_inside_tree():
		get_tree().quit()


func _on_action_button_pressed() -> void:
	match _pending_action:
		PopupAction.NEXT_LEVEL:
			_load_level(_current_level + 1)
		PopupAction.RETRY_LEVEL:
			_load_level(_current_level)
		PopupAction.REPLAY_FROM_START:
			SaveManager.set_current_level(1)
			_load_level(1)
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

	var board_top_inset: float = maxf(
		GameConfig.BOARD_TOP_INSET,
		_top_bar.offset_bottom + GameConfig.BOARD_HUD_GAP
	)
	var board_bottom_inset: float = maxf(
		GameConfig.BOARD_BOTTOM_INSET,
		bottom_safe_vp + GameConfig.BOARD_BOTTOM_SAFE_GAP
	)
	var board_horizontal_inset: float = maxf(
		GameConfig.BOARD_MARGIN_X,
		left_safe_vp + right_safe_vp + GameConfig.BOARD_MARGIN_X
	)

	_board_view.set_safe_insets(board_top_inset, board_bottom_inset, board_horizontal_inset)
	_board_view.update_layout(viewport_size)


func _vibrate(duration_ms: int) -> void:
	if SaveManager.haptics_enabled:
		Input.vibrate_handheld(duration_ms)
