class_name EconomyConfig
extends RefCounted

enum AssetType {
	HINT,
	RETRY,
}

const STARTING_HINTS: int = 5
const STARTING_RETRIES: int = 5
const MAX_ASSET_BALANCE: int = 999
const ADS_ENABLED: bool = false
const IAP_ENABLED: bool = false
const AD_REWARD_HINTS: int = 2
const AD_REWARD_RETRIES: int = 2


static func get_win_rewards(
	mode: String,
	is_first_clear: bool,
	hearts_remaining: int,
	shape_difficulty_id: String = ""
) -> Dictionary:
	match mode:
		"story":
			return {"hints": 1, "retries": 1}
		"infinite":
			if is_first_clear:
				return {"hints": 1, "retries": 1}
			if hearts_remaining >= 3:
				return {"hints": 0, "retries": 1}
			return {"hints": 0, "retries": 0}
		"shapes", "random_shapes", "shape":
			match shape_difficulty_id:
				"easy":
					return {"hints": 0, "retries": 1}
				"hard":
					return {"hints": 1, "retries": 1}
				"extreme", "god":
					return {"hints": 2, "retries": 1}
			return {"hints": 1, "retries": 1}
		"grids", "grid":
			return {"hints": 1, "retries": 1}
	return {"hints": 1, "retries": 1}


static func get_store_packs() -> Array[Dictionary]:
	return [
		{
			"id": "pack_starter",
			"title": "Starter Pack",
			"hints": 10,
			"retries": 10,
			"status_label": "Coming Soon",
		},
		{
			"id": "pack_pro",
			"title": "Pro Pack",
			"hints": 35,
			"retries": 35,
			"status_label": "Coming Soon",
		},
	]
