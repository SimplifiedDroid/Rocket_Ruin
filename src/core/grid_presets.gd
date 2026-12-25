class_name GridPresets
extends RefCounted

const MIN_GRID_SIZE: int = 5
const MAX_GRID_SIZE: int = 64

const _PRESETS: Array[Dictionary] = [
	{
		"id": "easy",
		"width": 9,
		"height": 9,
		"difficulty": "Easy",
	},
	{
		"id": "hard",
		"width": 16,
		"height": 16,
		"difficulty": "Hard",
	},
	{
		"id": "pro",
		"width": 32,
		"height": 32,
		"difficulty": "Pro",
	},
	{
		"id": "extreme",
		"width": 48,
		"height": 48,
		"difficulty": "Extreme",
	},
	{
		"id": "god",
		"width": 64,
		"height": 64,
		"difficulty": "God",
	},
]


static func get_presets() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for preset: Dictionary in _PRESETS:
		result.append(preset.duplicate())
	return result


static func get_preset_by_id(preset_id: String) -> Dictionary:
	for preset: Dictionary in _PRESETS:
		if str(preset.get("id", "")) == preset_id:
			return preset.duplicate()
	return {}


static func clamp_grid_size(value: int) -> int:
	return clampi(value, MIN_GRID_SIZE, MAX_GRID_SIZE)


static func validate_custom_dimensions(width_text: String, height_text: String) -> Dictionary:
	var w_str: String = width_text.strip_edges()
	var h_str: String = height_text.strip_edges()

	if not w_str.is_valid_int() or not h_str.is_valid_int():
		return {
			"valid": false,
			"width": MIN_GRID_SIZE,
			"height": MIN_GRID_SIZE,
			"error": GameConfig.TEXT_GRID_ERR_NON_NUMERIC,
		}

	var parsed_w: int = int(w_str)
	var parsed_h: int = int(h_str)
	var clamped_w: int = clamp_grid_size(parsed_w)
	var clamped_h: int = clamp_grid_size(parsed_h)

	if parsed_w != clamped_w or parsed_h != clamped_h:
		return {
			"valid": false,
			"width": clamped_w,
			"height": clamped_h,
			"error": GameConfig.TEXT_GRID_ERR_RANGE,
		}

	return {
		"valid": true,
		"width": parsed_w,
		"height": parsed_h,
		"error": "",
	}
