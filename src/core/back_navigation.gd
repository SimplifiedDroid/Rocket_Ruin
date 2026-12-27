class_name BackNavigation
extends RefCounted

enum BackAction {
	NONE,
	CLOSE_QUIT_POPUP,
	CLOSE_SETTINGS_MODAL,
	CLOSE_LEVELS_MODAL,
	DISMISS_RESULT_POPUP_TO_ORIGIN,
	CANCEL_GENERATION_TO_ORIGIN,
	RETURN_GAMEPLAY_TO_ORIGIN,
	RETURN_SUBMENU_TO_HOME,
	OPEN_QUIT_POPUP,
}


static func resolve_back_action(
	quit_visible: bool,
	settings_visible: bool,
	levels_visible: bool,
	result_visible: bool,
	loading_visible: bool,
	in_gameplay: bool,
	in_submenu: bool,
	in_home: bool
) -> BackAction:
	if quit_visible:
		return BackAction.CLOSE_QUIT_POPUP
	if settings_visible:
		return BackAction.CLOSE_SETTINGS_MODAL
	if levels_visible:
		return BackAction.CLOSE_LEVELS_MODAL
	if result_visible:
		return BackAction.DISMISS_RESULT_POPUP_TO_ORIGIN
	if loading_visible:
		return BackAction.CANCEL_GENERATION_TO_ORIGIN
	if in_gameplay:
		return BackAction.RETURN_GAMEPLAY_TO_ORIGIN
	if in_submenu:
		return BackAction.RETURN_SUBMENU_TO_HOME
	if in_home:
		return BackAction.OPEN_QUIT_POPUP
	return BackAction.NONE
