class_name InfiniteProgression
extends RefCounted

const MAX_LEVEL: int = 200


static func clamp_level(level_number: int) -> int:
	return clampi(level_number, 1, MAX_LEVEL)


static func is_max_level(level_number: int) -> bool:
	return level_number >= MAX_LEVEL


static func get_level_spec(level_number: int) -> Dictionary:
	var safe_level: int = clamp_level(level_number)
	var width: int = 5
	var height: int = 5
	var min_len: int = 2
	var max_len: int = 3
	var target_coverage: float = 0.72
	var min_coverage: float = 0.62
	var tier: String = "Onboarding"

	if safe_level == 1:
		width = 4
		height = 4
		min_len = 2
		max_len = 3
		target_coverage = 0.625
		min_coverage = 0.625
		tier = "Onboarding"
	elif safe_level <= 3:
		width = 5
		height = 5
		min_len = 2
		max_len = 7
		target_coverage = 0.80
		min_coverage = 0.65
		tier = "Onboarding"
	elif safe_level <= 8:
		width = 6
		height = 6
		min_len = 3
		max_len = 10
		target_coverage = 0.85
		min_coverage = 0.70
		tier = "Warmup"
	elif safe_level <= 15:
		width = 7
		height = 7
		min_len = 3
		max_len = 16
		target_coverage = 0.88
		min_coverage = 0.76
		tier = "Standard"
	elif safe_level <= 25:
		width = 8
		height = 8
		min_len = 3
		max_len = 22
		target_coverage = 0.90
		min_coverage = 0.78
		tier = "Challenging"
	else:
		width = 9
		height = 9
		min_len = 3
		var step_var: int = (safe_level - 26) % 25
		max_len = 26 if ((safe_level - 26) / 25) % 2 == 0 else 30
		target_coverage = minf(0.94, 0.90 + float(step_var) * 0.0016)
		min_coverage = 0.78
		tier = "Master"

	var seed_val: int = (1337001 + safe_level * 2654435761) & 0x7FFFFFFF
	return {
		"level_number": safe_level,
		"width": width,
		"height": height,
		"min_len": min_len,
		"max_len": max_len,
		"target_coverage": target_coverage,
		"min_coverage": min_coverage,
		"tier": tier,
		"seed": seed_val,
	}
