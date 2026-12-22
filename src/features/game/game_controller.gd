class_name GameController
extends Node2D

enum PopupAction {
	NONE,
	NEXT_LEVEL,
	RETRY_LEVEL,
	REPLAY_FROM_START,
}

@onready var _board_view: BoardView = %BoardRoot as BoardView
@onready var _level_label: Label = %LevelLabel as Label
@onready var _hearts_label: Label = %HeartsLabel as Label
@onready var _result_popup: ColorRect = %ResultPopup as ColorRect
@onready var _status_label: Label = %StatusLabel as Label
@onready var _action_button: Button = %ActionButton as Button

var _board_state: BoardState = BoardState.new()
var _current_level: int = 1
var _hearts: int = GameConfig.DEFAULT_HEARTS
var _pending_action: PopupAction = PopupAction.NONE


func _ready() -> void:
	_board_view.arrow_tapped.connect(_on_arrow_tapped)
	_action_button.pressed.connect(_on_action_button_pressed)
	_load_level(_current_level)


func _load_level(level_number: int) -> void:
	_current_level = level_number
	_hide_popup()

	if not LevelLoader.level_exists(level_number):
		_board_view.set_input_enabled(false)
		_board_view.clear_board()
		_show_popup(
			GameConfig.TEXT_ALL_CLEARED,
			GameConfig.TEXT_BTN_REPLAY,
			PopupAction.REPLAY_FROM_START
		)
		return

	var level: LevelData = LevelLoader.load_level(level_number)
	if level == null:
		_board_view.set_input_enabled(false)
		push_error("GameController: failed to load level %d" % level_number)
		return

	_hearts = level.hearts
	_board_state.load_level(level)
	_board_view.build_board(level, get_viewport_rect().size)
	_board_view.set_input_enabled(true)
	_update_hud()


func _on_arrow_tapped(arrow_id: int) -> void:
	if _board_view.is_arrow_busy(arrow_id):
		return

	if _board_state.try_remove_arrow(arrow_id):
		_board_view.play_arrow_escape(arrow_id)
		Input.vibrate_handheld(GameConfig.HAPTIC_ESCAPE_MS)
		if _board_state.is_cleared():
			_handle_level_cleared()
	else:
		_board_view.play_arrow_bump(arrow_id)
		_hearts = maxi(0, _hearts - 1)
		_update_hud()
		Input.vibrate_handheld(GameConfig.HAPTIC_BLOCKED_MS)
		if _hearts <= 0:
			_handle_game_over()


func _handle_level_cleared() -> void:
	_board_view.set_input_enabled(false)
	await get_tree().create_timer(GameConfig.LEVEL_CLEAR_DELAY).timeout
	_show_popup(
		GameConfig.TEXT_CLEARED_FMT % _current_level,
		GameConfig.TEXT_BTN_NEXT,
		PopupAction.NEXT_LEVEL
	)


func _handle_game_over() -> void:
	_board_view.set_input_enabled(false)
	await get_tree().create_timer(GameConfig.GAME_OVER_DELAY).timeout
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


func _on_action_button_pressed() -> void:
	match _pending_action:
		PopupAction.NEXT_LEVEL:
			_load_level(_current_level + 1)
		PopupAction.RETRY_LEVEL:
			_load_level(_current_level)
		PopupAction.REPLAY_FROM_START:
			_load_level(1)
		PopupAction.NONE:
			pass
