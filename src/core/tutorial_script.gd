class_name TutorialScript
extends RefCounted

const GRID_WIDTH: int = 4
const GRID_HEIGHT: int = 4
const TOTAL_STEPS: int = 4

const PROMPT_STEP_0: String = "Tap an arrow with a clear path."
const PROMPT_STEP_1: String = "Blocked? Clear the arrow in its way first."
const PROMPT_STEP_1_BLOCKED: String = "Blocked! Tap the highlighted arrow to clear its path."
const PROMPT_STEP_2: String = "Path open! Now tap the freed arrow."
const PROMPT_STEP_3: String = "Clear the last arrow to launch!"

var step_index: int = 0


static func build_level_one_level() -> LevelData:
	var arrows: Array[ArrowData] = [
		ArrowData.new(1, Vector2i(1, 0), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]),
		ArrowData.new(2, Vector2i(1, 0), [Vector2i(1, 1), Vector2i(2, 1)]),
		ArrowData.new(3, Vector2i(0, 1), [Vector2i(3, 1), Vector2i(3, 2)]),
		ArrowData.new(4, Vector2i(0, -1), [Vector2i(0, 3), Vector2i(1, 3), Vector2i(1, 2)]),
	]
	return LevelData.new(1, GRID_WIDTH, GRID_HEIGHT, GameConfig.DEFAULT_HEARTS, arrows, PackedByteArray(), "infinite", "")


static func build_level_one_board() -> BoardState:
	var state: BoardState = BoardState.new()
	state.load_level(build_level_one_level())
	return state


static func build_tutorial_level() -> LevelData:
	return build_level_one_level()


static func build_tutorial_board() -> BoardState:
	return build_level_one_board()


func reset() -> void:
	step_index = 0


func is_complete() -> bool:
	return step_index >= TOTAL_STEPS


func get_target_arrow_id() -> int:
	match step_index:
		0:
			return 1
		1:
			return 3
		2:
			return 2
		3:
			return 4
		_:
			return -1


func get_demo_blocked_arrow_id() -> int:
	if step_index == 1:
		return 2
	return -1


func get_prompt_text() -> String:
	match step_index:
		0:
			return PROMPT_STEP_0
		1:
			return PROMPT_STEP_1
		2:
			return PROMPT_STEP_2
		3:
			return PROMPT_STEP_3
		_:
			return ""


func evaluate_tap(arrow_id: int) -> Dictionary:
	if is_complete():
		return {"action": "ignore", "feedback": ""}
	var target_id: int = get_target_arrow_id()
	if arrow_id == target_id:
		step_index += 1
		return {"action": "allow_escape", "feedback": get_prompt_text()}
	if step_index == 1 and arrow_id == 2:
		return {"action": "demo_blocked", "feedback": PROMPT_STEP_1_BLOCKED}
	return {"action": "ignore", "feedback": ""}
