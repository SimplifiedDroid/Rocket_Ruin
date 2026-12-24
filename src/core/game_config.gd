class_name GameConfig
extends RefCounted

const LEVEL_PATH_TEMPLATE: String = "res://data/levels/level_%03d.json"
const DEFAULT_HEARTS: int = 3

# Rocket Ruin Brand Palette Tokens
const BG_COLOR: Color = Color("#0D192B")
const SURFACE_PANEL: Color = Color("#16243A")
const SURFACE_BORDER: Color = Color("#2A4063")
const BOARD_SURFACE: Color = Color("#1B2B44")
const BOARD_BORDER: Color = Color("#2B4060")
const RUNE_CYAN: Color = Color("#42DFFF")
const TEXT_PRIMARY: Color = Color("#F3F6FC")
const TEXT_MUTED: Color = Color("#8FA4C4")

const PALETTE: Array[Color] = [
	Color("#2B9E98"), # Teal
	Color("#E0713C"), # Terracotta
	Color("#F2B84B"), # Gold
	Color("#8E74C9"), # Plum
	Color("#4CAF6E"), # Emerald
]

const DOT_COLOR: Color = Color(0.25882354, 0.8745098, 1.0, 0.22)
const DOT_CORE_COLOR: Color = Color(0.25882354, 0.8745098, 1.0, 0.42)
const ERROR_COLOR: Color = Color("#E55353")
const HINT_COLOR: Color = RUNE_CYAN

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
const BTN_DANGER_BORDER: Color = Color("#E55353")

const BOARD_MARGIN_X: float = 72.0
const BOARD_TOP_INSET: float = 150.0
const BOARD_BOTTOM_INSET: float = 90.0
const SAFE_AREA_HUD_GAP: float = 16.0
const BOARD_HUD_GAP: float = 28.0
const BOARD_BOTTOM_SAFE_GAP: float = 32.0
const BOARD_CORNER_RADIUS: int = 18

const LINE_WIDTH_RATIO: float = 0.22
const DOT_RADIUS_RATIO: float = 0.048
const TAP_TOLERANCE_CELLS: float = 0.65
const BUMP_DISTANCE_CELLS: float = 0.28
const HINT_WIDTH_SCALE: float = 1.32
const HINT_HEAD_SCALE: float = 1.24

const ESCAPE_STEP_DURATION: float = 0.055
const ESCAPE_MIN_DURATION: float = 0.30
const ESCAPE_MAX_DURATION: float = 0.70
const BUMP_OUT_DURATION: float = 0.09
const BUMP_BACK_DURATION: float = 0.12
const HINT_PULSE_HALF_DURATION: float = 0.45
const HEART_LOSS_DURATION: float = 0.24
const LEVEL_CLEAR_DELAY: float = 0.45
const GAME_OVER_DELAY: float = 0.30

const SPARK_PARTICLE_COUNT: int = 12
const SPARK_LIFETIME: float = 0.35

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
const TEXT_BTN_RESTART: String = "Restart"
const TEXT_BTN_HINT: String = "Hint"
