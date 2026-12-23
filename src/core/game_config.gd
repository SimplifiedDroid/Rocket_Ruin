class_name GameConfig
extends RefCounted

const LEVEL_PATH_TEMPLATE: String = "res://data/levels/level_%03d.json"
const DEFAULT_HEARTS: int = 3

const PALETTE: Array[Color] = [
	Color("#243447"), # Slate Navy
	Color("#2B6E6B"), # Deep Teal
	Color("#C96A3B"), # Terracotta
	Color("#5B4E77"), # Muted Plum
	Color("#3C6E47"), # Forest
]

const DOT_COLOR: Color = Color("#CFC6B6")
const ERROR_COLOR: Color = Color("#D94A4A")

const BOARD_MARGIN_X: float = 72.0
const BOARD_TOP_INSET: float = 150.0
const BOARD_BOTTOM_INSET: float = 90.0
const SAFE_AREA_HUD_GAP: float = 16.0
const BOARD_HUD_GAP: float = 28.0
const BOARD_BOTTOM_SAFE_GAP: float = 32.0

const LINE_WIDTH_RATIO: float = 0.22
const DOT_RADIUS_RATIO: float = 0.045
const TAP_TOLERANCE_CELLS: float = 0.45
const BUMP_DISTANCE_CELLS: float = 0.28

const ESCAPE_STEP_DURATION: float = 0.055
const ESCAPE_MIN_DURATION: float = 0.30
const ESCAPE_MAX_DURATION: float = 0.70
const BUMP_OUT_DURATION: float = 0.09
const BUMP_BACK_DURATION: float = 0.12
const LEVEL_CLEAR_DELAY: float = 0.45
const GAME_OVER_DELAY: float = 0.30

const HAPTIC_ESCAPE_MS: int = 15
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
const HEART_GLYPH: String = "♥"
