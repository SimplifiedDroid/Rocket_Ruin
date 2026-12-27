class_name StoryProgression
extends RefCounted

enum EventType {
	FLOOD_RESCUE,
	CORE_MELTDOWN,
	AIRLOCK_SEAL,
}

const EVENT_CYCLE: Array[int] = [
	EventType.FLOOD_RESCUE,
	EventType.CORE_MELTDOWN,
	EventType.AIRLOCK_SEAL,
]


static func get_event_meta(event_type: int) -> Dictionary:
	match event_type:
		EventType.CORE_MELTDOWN:
			return {
				"id": "core_meltdown",
				"label": "Core Meltdown",
				"accent_color": Color("#F97316"),
				"hazard_label": "Core Meltdown",
			}
		EventType.AIRLOCK_SEAL:
			return {
				"id": "airlock_seal",
				"label": "Airlock Seal",
				"accent_color": Color("#42DFFF"),
				"hazard_label": "Airlock Breached",
			}
		_:
			return {
				"id": "flood_rescue",
				"label": "Flood Rescue",
				"accent_color": Color("#0EA5E9"),
				"hazard_label": "Rescue Failed",
			}


static func get_level_spec(story_level: int) -> Dictionary:
	var safe_lvl: int = maxi(1, story_level)
	var event_type: int = EVENT_CYCLE[(safe_lvl - 1) % EVENT_CYCLE.size()]
	var width: int = 14
	var height: int = 18
	var chamber: Rect2i = Rect2i(4, 6, 6, 6)
	var duration_sec: float = 65.0

	if safe_lvl <= 3:
		width = 14
		height = 18
		chamber = Rect2i(4, 6, 6, 6)
		duration_sec = 65.0
	elif safe_lvl <= 8:
		width = 16
		height = 22
		chamber = Rect2i(4, 7, 8, 8)
		duration_sec = 75.0
	elif safe_lvl <= 15:
		width = 20
		height = 26
		chamber = Rect2i(6, 8, 8, 10)
		duration_sec = 85.0
	else:
		width = 22
		height = 28
		chamber = Rect2i(6, 9, 10, 10)
		duration_sec = 95.0

	var seed_val: int = (9001001 + safe_lvl * 2654435761) & 0x7FFFFFFF
	return {
		"story_level": safe_lvl,
		"event_type": event_type,
		"width": width,
		"height": height,
		"chamber_rect": chamber,
		"hazard_duration_sec": duration_sec,
		"mistake_penalty_ratio": 0.14,
		"clear_relief_ratio": 0.025,
		"seed": seed_val,
	}


static func build_chamber_mask(width: int, height: int, chamber_rect: Rect2i) -> PackedByteArray:
	var mask: PackedByteArray = PackedByteArray()
	if width <= 0 or height <= 0:
		return mask
	mask.resize(width * height)
	mask.fill(1)
	var x0: int = clampi(chamber_rect.position.x, 0, width)
	var y0: int = clampi(chamber_rect.position.y, 0, height)
	var x1: int = clampi(chamber_rect.position.x + chamber_rect.size.x, 0, width)
	var y1: int = clampi(chamber_rect.position.y + chamber_rect.size.y, 0, height)
	for y: int in range(y0, y1):
		var row_base: int = y * width
		for x: int in range(x0, x1):
			mask[row_base + x] = 0
	return mask


static func ray_intersects_rect(head: Vector2i, dir: Vector2i, rect: Rect2i) -> bool:
	if not rect.has_area():
		return false
	var rx0: int = rect.position.x
	var ry0: int = rect.position.y
	var rx1: int = rect.position.x + rect.size.x - 1
	var ry1: int = rect.position.y + rect.size.y - 1
	if dir.x > 0:
		return head.y >= ry0 and head.y <= ry1 and head.x < rx0
	if dir.x < 0:
		return head.y >= ry0 and head.y <= ry1 and head.x > rx1
	if dir.y > 0:
		return head.x >= rx0 and head.x <= rx1 and head.y < ry0
	if dir.y < 0:
		return head.x >= rx0 and head.x <= rx1 and head.y > ry1
	return false
