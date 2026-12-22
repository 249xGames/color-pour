extends Node
## Mock IAP layer. TODO: swap purchase()/restore_purchases() bodies for real
## Play Billing / StoreKit calls behind this same API.

signal purchase_completed(sku: String)
signal purchase_failed(sku: String, reason: String)
signal purchases_restored(owned: Array)

const SKU_NO_ADS := "colorpour.no_ads"
const SKU_SKIN_PASTEL := "colorpour.skin_pastel"
const SKU_SKIN_NEON := "colorpour.skin_neon"
const SKU_SKIN_CRYSTAL := "colorpour.skin_crystal"
const PRICES: Dictionary = {
	"colorpour.no_ads": "$4.99",
	"colorpour.skin_pastel": "$1.99",
	"colorpour.skin_neon": "$2.99",
	"colorpour.skin_crystal": "$2.99",
}


func price_text(sku: String) -> String:
	return str(PRICES.get(sku, ""))


func is_owned(sku: String) -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("owns_sku"):
		return bool(sm.call("owns_sku", sku))
	return false


var _busy: bool = false


func purchase(sku: String) -> bool:
	if _busy:
		purchase_failed.emit(sku, "busy")
		return false
	if is_owned(sku):
		purchase_completed.emit(sku)
		return true
	_busy = true
	# TODO: real store purchase flow; on failure emit purchase_failed.
	if is_inside_tree():
		await get_tree().create_timer(0.5).timeout
	_busy = false
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("grant_sku"):
		sm.call("grant_sku", sku)
	purchase_completed.emit(sku)
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_method("track"):
		bus.call("track", "iap_purchased", {"sku": sku})
	return true


func restore_purchases() -> Array:
	var owned: Array = []
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("owned_sku_list"):
		var v: Variant = sm.call("owned_sku_list")
		if v is Array:
			owned = (v as Array).duplicate()
	purchases_restored.emit(owned)
	return owned
