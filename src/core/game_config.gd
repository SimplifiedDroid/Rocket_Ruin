class_name GameConfig
extends RefCounted

const LEVEL_PATH_TEMPLATE: String = "res://data/levels/level_%03d.json"
const DEFAULT_HEARTS: int = 3
const ENABLE_GRIDS_MODE: bool = false
const STORY_ARROW_STROKE_RATIO: float = 0.28
const TEXT_MODE_STORY: String = "Story"
const BOTTOM_TAB_LEFT_TITLE: String = "Cards"
const BOTTOM_TAB_CENTER_TITLE: String = "Home"
const BOTTOM_TAB_RIGHT_TITLE: String = "Challenges"
const CARDS_UNLOCK_LEVEL: int = 50
const CHALLENGES_UNLOCK_LEVEL: int = 30


static func is_cards_unlocked(highest_level_reached: int) -> bool:
	return highest_level_reached >= CARDS_UNLOCK_LEVEL


static func is_challenges_unlocked(highest_level_reached: int) -> bool:
	return highest_level_reached >= CHALLENGES_UNLOCK_LEVEL

enum ShapeDifficulty {
	EASY,
	HARD,
	EXTREME,
	GOD,
}


static func get_all_shape_difficulties() -> Array[int]:
	return [
		ShapeDifficulty.EASY,
		ShapeDifficulty.HARD,
		ShapeDifficulty.EXTREME,
		ShapeDifficulty.GOD,
	]


static func get_shape_difficulty_spec(difficulty: int) -> Dictionary:
	match difficulty:
		ShapeDifficulty.EASY:
			return {
				"id": "easy",
				"label": "Easy",
				"scale": 0.75,
				"badge_color": Color("#76BA8E"),
				"border_max_len": 8,
				"max_large_area_share": 0.12,
				"allow_very_long": false,
				"tier_weights": [0.35, 0.40, 0.20, 0.05, 0.0],
			}
		ShapeDifficulty.EXTREME:
			return {
				"id": "extreme",
				"label": "Extreme",
				"scale": 1.35,
				"badge_color": Color("#DF8B4D"),
				"border_max_len": 24,
				"max_large_area_share": 0.45,
				"allow_very_long": true,
				"tier_weights": [0.08, 0.22, 0.34, 0.26, 0.10],
			}
		ShapeDifficulty.GOD:
			return {
				"id": "god",
				"label": "God",
				"scale": 1.70,
				"badge_color": Color("#E06366"),
				"border_max_len": 32,
				"max_large_area_share": 0.52,
				"allow_very_long": true,
				"tier_weights": [0.05, 0.15, 0.28, 0.32, 0.20],
			}
		_:
			return {
				"id": "hard",
				"label": "Hard",
				"scale": 1.00,
				"badge_color": Color("#DEC06E"),
				"border_max_len": 18,
				"max_large_area_share": 0.35,
				"allow_very_long": true,
				"tier_weights": [0.16, 0.28, 0.30, 0.18, 0.08],
			}

# Rocket Ruin Brand Palette Tokens
const BG_COLOR: Color = Color("#0D192B")
const SURFACE_PANEL: Color = Color("#16243A")
const SURFACE_BORDER: Color = Color("#2A4063")
const BOARD_SURFACE: Color = Color("#1B2B44")
const BOARD_BORDER: Color = Color("#2B4060")
const BOARD_TILE_BG: Color = Color("#223656")
const BOARD_TILE_BORDER: Color = Color("#314C75")
const SHAPE_BOARD_BG: Color = Color("#FAFAFA")
const SHAPE_BOARD_BORDER: Color = Color("#D8DEE9")
const SHAPE_ARROW_COLOR: Color = Color("#1A202C")
const SHAPE_DOT_COLOR: Color = Color("#94A3B8")
const SHAPE_DOT_ALPHA: float = 0.16
const SHAPE_HINT_COLOR: Color = Color("#2563EB")
const SHAPE_BLOCKED_COLOR: Color = Color("#DC2626")
const SHAPE_PREVIEW_TILE: Color = Color("#42DFFF")
const SHAPE_PREVIEW_VOID: Color = Color(0.08, 0.14, 0.23, 0.45)
const RUNE_CYAN: Color = Color("#42DFFF")
const TEXT_PRIMARY: Color = Color("#F3F6FC")
const TEXT_MUTED: Color = Color("#8FA4C4")

enum LengthTier {
	VERY_SHORT,
	SHORT,
	MEDIUM,
	LONG,
	VERY_LONG,
}

const ARROW_VERY_SHORT_COLOR: Color = Color("#74B3CE")
const ARROW_SHORT_COLOR: Color = Color("#76BA8E")
const ARROW_MEDIUM_COLOR: Color = Color("#DEC06E")
const ARROW_LONG_COLOR: Color = Color("#DF8B4D")
const ARROW_VERY_LONG_COLOR: Color = Color("#E06366")
const ARROW_TIER_COLORS: Array[Color] = [
	ARROW_VERY_SHORT_COLOR,
	ARROW_SHORT_COLOR,
	ARROW_MEDIUM_COLOR,
	ARROW_LONG_COLOR,
	ARROW_VERY_LONG_COLOR,
]

const PALETTE: Array[Color] = [
	Color("#2B9E98"), # Teal
	Color("#E0713C"), # Terracotta
	Color("#F2B84B"), # Gold
	Color("#8E74C9"), # Plum
	Color("#4CAF6E"), # Emerald
]

const DOT_COLOR: Color = Color(0.25882354, 0.8745098, 1.0, 0.22)
const DOT_CORE_COLOR: Color = Color(0.25882354, 0.8745098, 1.0, 0.42)
const ERROR_COLOR: Color = Color("#FF3B3B")
const BLOCKED_IMPACT_COLOR: Color = Color("#FFE4E4")
const HINT_COLOR: Color = Color("#F8FAFC")

const HEART_ACTIVE_HIGHLIGHT: Color = Color(1.0, 0.65, 0.65, 0.55)
const HEART_ACTIVE_BORDER: Color = Color("#B53538")
const HEART_LOST_FILL: Color = Color("#16243A")
const HEART_LOST_OUTLINE: Color = Color("#2B3E5C")

const SCRIM_COLOR: Color = Color(0.024, 0.055, 0.102, 0.72)
const SHADOW_COLOR: Color = Color(0.012, 0.031, 0.067, 0.55)

const BTN_PRIMARY_BG: Color = Color("#227E7A")
const BTN_PRIMARY_HOVER: Color = Color("#2B9E98")
const BTN_PRIMARY_PRESSED: Color = Color("#185C59")
const BTN_PRIMARY_BORDER: Color = Color("#42DFFF")

const BTN_SECONDARY_BG: Color = Color("#1D304D")
const BTN_SECONDARY_HOVER: Color = Color("#263F63")
const BTN_SECONDARY_PRESSED: Color = Color("#142238")
const BTN_SECONDARY_DISABLED: Color = Color("#121E32")
const BTN_SECONDARY_BORDER: Color = Color("#2A4063")

const BTN_DANGER_BG: Color = Color("#9B3439")
const BTN_DANGER_HOVER: Color = Color("#BD3F45")
const BTN_DANGER_PRESSED: Color = Color("#762428")
const BTN_DANGER_BORDER: Color = ERROR_COLOR

const BOARD_MARGIN_X: float = 72.0
const BOARD_TOP_INSET: float = 150.0
const BOARD_BOTTOM_INSET: float = 90.0
const SAFE_AREA_HUD_GAP: float = 16.0
const BOARD_HUD_GAP: float = 28.0
const BOARD_BOTTOM_SAFE_GAP: float = 32.0
const BOARD_CORNER_RADIUS: int = 18
const BOARD_CELL_GAP: float = 0.0
const BOARD_CARD_PADDING_RATIO: float = 0.35
const ARROW_STROKE_RATIO: float = 0.22
const ARROW_TAIL_EXTEND_RATIO: float = 0.24
const ARROW_HEAD_REACH_RATIO: float = 0.38
const ARROW_HEAD_WIDTH_RATIO: float = 0.62
const ARROW_HEAD_LENGTH_RATIO: float = 0.40
const SILHOUETTE_DOT_ALPHA: float = 0.08
const GRID_DOT_ALPHA: float = 0.18

const LINE_WIDTH_RATIO: float = ARROW_STROKE_RATIO
const DOT_RADIUS_RATIO: float = 0.048
const TAP_TOLERANCE_CELLS: float = 0.65
const BUMP_DISTANCE_CELLS: float = 0.28
const HINT_WIDTH_SCALE: float = 1.32
const HINT_HEAD_SCALE: float = 1.24
const MIN_COMFORTABLE_CELL_SIZE: float = 46.0
const MIN_NAVIGABLE_GRID_DIM: int = 15
const MAX_ZOOM_CELL_SIZE: float = 84.0
const PAN_DEADZONE_PX: float = 14.0
const ZOOM_STEP_FACTOR: float = 1.15
const ASYNC_GENERATION_THRESHOLD_CELLS: int = 257

const ESCAPE_STEP_DURATION: float = 0.022
const ESCAPE_MIN_DURATION: float = 0.28
const ESCAPE_MAX_DURATION: float = 0.48
const BUMP_OUT_DURATION: float = 0.09
const BUMP_BACK_DURATION: float = 0.12
const HINT_PULSE_HALF_DURATION: float = 0.45
const HEART_LOSS_DURATION: float = 0.24
const LEVEL_CLEAR_DELAY: float = 0.45
const GAME_OVER_DELAY: float = 0.30

const SPARK_PARTICLE_COUNT: int = 12
const SPARK_LIFETIME: float = 0.35

const HAPTIC_BLOCKED_MS: int = 45

const TEXT_LEVEL_FMT: String = "Level %d"
const TEXT_CLEARED_FMT: String = "Level %d Cleared!"
const TEXT_ALL_CLEARED: String = "All Levels Cleared!"
const TEXT_OUT_OF_HEARTS: String = "Out of Hearts"
const TEXT_BTN_NEXT: String = "Next Level"
const TEXT_BTN_RETRY: String = "Retry"
const TEXT_BTN_REPLAY: String = "Replay Level 1"
const TEXT_QUIT_PROMPT: String = "Exit Rocket Ruin?"
const TEXT_BTN_CANCEL: String = "Cancel"
const TEXT_BTN_EXIT: String = "Exit"
const TEXT_BTN_RESTART: String = "Restart"
const TEXT_BTN_HINT: String = "Hint"
const TEXT_BTN_RESET_VIEW: String = "Reset View"
const TEXT_BTN_HOME: String = "Home"
const TEXT_BTN_BACK: String = "Back"
const TEXT_BTN_NEXT_PUZZLE: String = "Next Puzzle"

const TEXT_HOME_TITLE: String = "Rocket Ruin"
const TEXT_HOME_TAGLINE: String = "Clear the path. Launch the ruins."
const TEXT_MODE_INFINITE: String = "Infinite"
const TEXT_MODE_INFINITE_FMT: String = "Current: Level %d"
const TEXT_MODE_INFINITE_PROGRESS_FMT: String = "Level %d · Best %d"
const TEXT_BTN_LEVELS: String = "Levels"
const TEXT_LEVELS_MODAL_TITLE: String = "Infinite Levels"
const TEXT_BADGE_CLEARED_FMT: String = "Cleared ×%d"
const TEXT_MODE_SHAPES: String = "Shapes (10×10)"
const TEXT_MODE_SHAPES_SUB: String = "6 carved ruin silhouettes"
const TEXT_MODE_GRIDS: String = "Grids"
const TEXT_MODE_GRIDS_SUB: String = "9×9 to 64×64 presets & custom"
const TEXT_SHAPE_PICKER_TITLE: String = "Shapes (10×10)"
const TEXT_SHAPE_CLEARED_FMT: String = "Cleared: %d"
const TEXT_SHAPE_HUD_FMT: String = "%s #%d"
const TEXT_SHAPE_CLEARED_TITLE_FMT: String = "%s #%d Cleared!"
const TEXT_RANDOM_SHAPES: String = "Shapes"
const TEXT_RANDOM_SHAPES_SUB: String = ""
const TEXT_RANDOM_SHAPE_HUD_FMT: String = "Shapes · %s #%d"
const TEXT_RANDOM_SHAPE_CLEARED_FMT: String = "Shapes · %s #%d Cleared!"

const TEXT_GRIDS_TITLE: String = "Grids"
const TEXT_GRID_PRESET_FMT: String = "%d×%d — %s"
const TEXT_GRID_CUSTOM_TITLE: String = "Custom"
const TEXT_GRID_WIDTH_LABEL: String = "Width"
const TEXT_GRID_HEIGHT_LABEL: String = "Height"
const TEXT_GRID_PLACEHOLDER: String = "5-64"
const TEXT_GRID_PLAY: String = "Play"
const TEXT_GRID_ERR_NON_NUMERIC: String = "Enter whole numbers from 5 to 64."
const TEXT_GRID_ERR_RANGE: String = "Width and Height must be between 5 and 64."
const TEXT_GRID_HUD_FMT: String = "%d×%d #%d"
const TEXT_GRID_CLEARED_TITLE_FMT: String = "%d×%d Cleared!"
const TEXT_BTN_NEXT_GRID: String = "Next Grid"
const TEXT_GENERATING_FMT: String = "Generating %d×%d..."

const TEXT_SETTINGS_TITLE: String = "Settings"
const TEXT_SETTINGS_SOUND: String = "Sound"
const TEXT_SETTINGS_VIBRATION: String = "Vibration"
const TEXT_SETTINGS_REDUCED_MOTION: String = "Reduced Motion"
const TEXT_SETTINGS_VERSION_FMT: String = "Rocket Ruin v%s"
const TEXT_TOGGLE_ON: String = "ON"
const TEXT_TOGGLE_OFF: String = "OFF"
const TEXT_BTN_CLOSE: String = "Close"


static func get_arrow_tier_color(cell_count: int) -> Color:
	return get_color_for_length(cell_count)


static func get_color_for_length(cell_count: int) -> Color:
	if cell_count <= 3:
		return ARROW_TIER_COLORS[LengthTier.VERY_SHORT]
	if cell_count <= 6:
		return ARROW_TIER_COLORS[LengthTier.SHORT]
	if cell_count <= 12:
		return ARROW_TIER_COLORS[LengthTier.MEDIUM]
	if cell_count <= 22:
		return ARROW_TIER_COLORS[LengthTier.LONG]
	return ARROW_TIER_COLORS[LengthTier.VERY_LONG]


static func get_arrow_color(cell_count: int, is_shape_board: bool) -> Color:
	if is_shape_board:
		return SHAPE_ARROW_COLOR
	return get_color_for_length(cell_count)


static func get_hint_color(is_shape_board: bool) -> Color:
	return SHAPE_HINT_COLOR if is_shape_board else HINT_COLOR


static func get_blocked_color(is_shape_board: bool) -> Color:
	return SHAPE_BLOCKED_COLOR if is_shape_board else ERROR_COLOR
