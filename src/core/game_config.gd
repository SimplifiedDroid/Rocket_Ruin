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
const BOARD_TILE_BG: Color = Color("#223656")
const BOARD_TILE_BORDER: Color = Color("#314C75")
const SHAPE_PREVIEW_TILE: Color = Color("#42DFFF")
const SHAPE_PREVIEW_VOID: Color = Color(0.08, 0.14, 0.23, 0.45)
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
