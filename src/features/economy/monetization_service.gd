class_name MonetizationService
extends RefCounted

signal rewarded_ad_completed(asset_type: int, amount: int)
signal purchase_completed(pack_id: String, hints: int, retries: int)
signal action_unavailable(reason: String)


func is_ads_available() -> bool:
	return EconomyConfig.ADS_ENABLED


func is_iap_available() -> bool:
	return EconomyConfig.IAP_ENABLED


func request_rewarded_ad(asset_type: int) -> void:
	if not is_ads_available():
		action_unavailable.emit("Ad rewards coming soon — win levels to earn free assets!")
		return
	var amount: int = (
		EconomyConfig.AD_REWARD_HINTS
		if asset_type == EconomyConfig.AssetType.HINT
		else EconomyConfig.AD_REWARD_RETRIES
	)
	rewarded_ad_completed.emit(asset_type, amount)


func request_purchase(pack_id: String) -> void:
	if not is_iap_available():
		action_unavailable.emit("Store purchases coming soon — win levels to earn free assets!")
		return
	for pack: Dictionary in EconomyConfig.get_store_packs():
		if str(pack["id"]) == pack_id:
			purchase_completed.emit(pack_id, int(pack["hints"]), int(pack["retries"]))
			return
	action_unavailable.emit("Pack unavailable.")
