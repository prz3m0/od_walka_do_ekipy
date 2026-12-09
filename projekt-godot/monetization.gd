extends RefCounted
## Offline debug provider only: no network, ads, Google calls or real charges.
## Replace this provider for store builds, keeping storefront state out of the game save.
signal entitlement_changed(enabled: bool)
const PRODUCT_ID = "remove_ads"
const DEMO_PATH = "user://shop_demo_v1.cfg"
var no_ads: bool = false

func restore_debug() -> bool:
	var config := ConfigFile.new()
	if config.load(DEMO_PATH) != OK: return false
	no_ads = bool(config.get_value("demo","remove_ads",false))
	return no_ads

func purchase_debug() -> Error:
	var config := ConfigFile.new()
	config.set_value("demo","remove_ads",true)
	var result := config.save(DEMO_PATH)
	if result == OK:
		no_ads = true
		entitlement_changed.emit(no_ads)
	return result

func between_jobs_slot() -> bool:
	return false # Intentionally disabled until a production ads provider exists.
