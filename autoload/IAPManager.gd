extends Node
## IAPManager (Autoload) — Google Play Billing behind one project-owned
## interface, using the official GodotGooglePlayBilling plugin
## (addons/GodotGooglePlayBilling, billing-ktx 9.1.0). Screens never talk
## to the billing plugin directly. (Same proven pattern as Bazaar Stories.)
##
## PRICE RULE (blocking): NO prices in code. Localized prices come only
## from Play product details at runtime (price_text() is empty until the
## store answers). No payment data is ever stored by the game.
##
## GRANT RULE (blocking): an entitlement is granted ONLY from
## purchase_completed, emitted after Play reports the purchase PURCHASED,
## the purchase has been acknowledged, and the purchase token has never
## been granted before (tokens cached in user://iap_state.json). Buying
## never grants by itself: purchase() only STARTS the Play flow and
## returns whether the flow launched. Cancelling, pending, launch
## failure, or store-unavailable never grant anything.
##
## Ownership of non-consumables is re-derived from the store on every
## launch/restore (query_purchases): a store SKU that disappears from
## the query (refund) is revoked from SaveManager, while coin-granted
## SKUs in owned_skus are untouched (tracked separately in
## store_owned_skus).
##
## Providers: real BillingClient on Android when the plugin singleton is
## bundled; MockProvider with the same signal/method surface everywhere
## else (editor/desktop/headless/tests) for development only — on
## Android the mock is never selected, so a build without the store
## simply fails purchases as "store_unavailable" instead of granting.
##
## Play Console setup (owner, one-time): create these NON-CONSUMABLE
## in-app products with the exact IDs below and set prices, then test
## with license testers on a real device / Play-track build:
##   colorpour.no_ads, colorpour.skin_pastel,
##   colorpour.skin_neon, colorpour.skin_crystal
## Until the products exist in Play Console, product queries return
## nothing and purchases fail as "product_unavailable" (no grants).
## Android presets must use Gradle Build (Debug/AAB already do).

signal purchase_completed(sku: String)
signal purchase_failed(sku: String, reason: String)
signal purchases_restored(owned: Array)
## Emitted when product details (prices) finish refreshing or fail to.
signal products_updated

const PLUGIN_NAME := "GodotGooglePlayBilling"
const STATE_PATH: String = "user://iap_state.json"
const STATE_VERSION: int = 1
const MAX_PROCESSED_TOKENS: int = 200

const SKU_NO_ADS := "colorpour.no_ads"
const SKU_SKIN_PASTEL := "colorpour.skin_pastel"
const SKU_SKIN_NEON := "colorpour.skin_neon"
const SKU_SKIN_CRYSTAL := "colorpour.skin_crystal"
const ALL_SKUS: Array[String] = [
	"colorpour.no_ads",
	"colorpour.skin_pastel",
	"colorpour.skin_neon",
	"colorpour.skin_crystal",
]
## Every Color Pour product is a non-consumable INAPP product.
const NON_CONSUMABLE_IDS: Array[String] = [
	"colorpour.no_ads",
	"colorpour.skin_pastel",
	"colorpour.skin_neon",
	"colorpour.skin_crystal",
]


class MockProvider extends RefCounted:
	## Same surface as BillingClient (signals + methods below) so tests
	## and the editor can drive the full manager flow offline. Outcomes
	## are controllable: mock_outcome "success" | "cancel" | "fail" |
	## "pending" | "hold" (hold = emit nothing until
	## complete_held_purchase()).
	signal connected
	signal disconnected
	signal connect_error(response_code: int, debug_message: String)
	signal query_product_details_response(response: Dictionary)
	signal query_purchases_response(response: Dictionary)
	signal on_purchase_updated(response: Dictionary)
	signal consume_purchase_response(response: Dictionary)
	signal acknowledge_purchase_response(response: Dictionary)

	var mock_outcome: String = "success"
	var mock_launch_ok: bool = true
	var mock_ack_ok: bool = true
	var mock_prices: Dictionary = {
		"colorpour.no_ads": "$4.99",
		"colorpour.skin_pastel": "$1.99",
		"colorpour.skin_neon": "$2.99",
		"colorpour.skin_crystal": "$2.99",
	}
	var mock_owned: Array[String] = []
	var purchases_launched: Array[String] = []

	var _token_counter: int = 0
	var _held_purchase: Dictionary = {}

	func _purchase_dict(sku: String, token: String, state: int = 1, acknowledged: bool = false) -> Dictionary:
		return {
			"product_ids": [sku],
			"purchase_state": state,
			"purchase_token": token,
			"is_acknowledged": acknowledged,
			"order_id": "mock-order",
		}

	func start_connection() -> void:
		connected.emit()

	func end_connection() -> void:
		disconnected.emit()

	func is_ready() -> bool:
		return true

	func query_product_details(product_list: PackedStringArray, _product_type: int) -> void:
		var details: Array = []
		for pid_v in product_list:
			var pid: String = str(pid_v)
			details.append({
				"product_id": pid,
				"title": pid,
				"name": pid,
				"description": "",
				"one_time_purchase_offer_details_list": [{
					"formatted_price": str(mock_prices.get(pid, "")),
					"purchase_option_id": "mock-option-" + pid,
				}],
			})
		query_product_details_response.emit({"response_code": 0, "product_details": details})

	func query_purchases(_product_type: int, _include_suspended: bool = false) -> void:
		var purchases: Array = []
		for sku in mock_owned:
			purchases.append(_purchase_dict(sku, "mock-token-" + sku + "-restore", 1, true))
		query_purchases_response.emit({"response_code": 0, "purchases": purchases})

	func purchase(product_id: String, _purchase_option_id: String = "", _offer_id: String = "", _personalized: bool = false) -> Dictionary:
		purchases_launched.append(product_id)
		if not mock_launch_ok:
			return {"response_code": 5}
		_token_counter += 1
		var token: String = "mock-token-%s-%d" % [product_id, _token_counter]
		match mock_outcome:
			"success":
				on_purchase_updated.emit({"response_code": 0, "purchases": [_purchase_dict(product_id, token)]})
			"cancel":
				on_purchase_updated.emit({"response_code": 1, "purchases": []})
			"fail":
				on_purchase_updated.emit({"response_code": 6, "purchases": []})
			"pending":
				on_purchase_updated.emit({"response_code": 0, "purchases": [_purchase_dict(product_id, token, 2)]})
			"hold":
				_held_purchase = _purchase_dict(product_id, token)
		return {"response_code": 0}

	func complete_held_purchase(outcome: String = "success") -> void:
		if _held_purchase.is_empty():
			return
		var held: Dictionary = _held_purchase
		_held_purchase = {}
		if outcome == "success":
			on_purchase_updated.emit({"response_code": 0, "purchases": [held]})
		elif outcome == "cancel":
			on_purchase_updated.emit({"response_code": 1, "purchases": []})
		else:
			on_purchase_updated.emit({"response_code": 6, "purchases": []})

	func acknowledge_purchase(purchase_token: String) -> void:
		acknowledge_purchase_response.emit({
			"response_code": 0 if mock_ack_ok else 6,
			"token": purchase_token,
		})

	func consume_purchase(purchase_token: String) -> void:
		consume_purchase_response.emit({
			"response_code": 0,
			"token": purchase_token,
		})


var provider_name: String = "mock"
var provider: Variant = null

var _provider_ready: bool = false
var _connecting: bool = false
var _store_connected: bool = false
var _purchase_inflight: bool = false
var _last_purchase_request_id: String = ""
var _state_loaded: bool = false

## sku -> {product_id, title, name, description, formatted_price, purchase_option_id}
var _product_details: Dictionary = {}
## Store-owned non-consumable SKUs (re-derived from Play queries).
var _owned: Dictionary = {}
## purchase_token -> sku for tokens already granted once.
var _processed_tokens: Dictionary = {}
var _pending_ack: Dictionary = {}


func _ready() -> void:
	_load_state()
	configure()
	initialize_store()


## Idempotent provider setup. Tests call configure(mock_provider) on a
## fresh instance (autoloads are unavailable in --script mode; SaveManager
## may then be absent and ownership falls back to the in-memory set).
func configure(provider_override: Variant = null) -> void:
	if _provider_ready:
		return
	if provider_override != null:
		provider = provider_override
		provider_name = "mock"
	elif OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_NAME):
		provider = BillingClient.new()
		add_child(provider as Node)
		provider_name = "google-play-billing"
	else:
		provider = MockProvider.new()
		provider_name = "mock"
	_provider_ready = true
	_connect_provider_signals()
	_seed_owned_from_save()
	if OS.is_debug_build():
		print("[IAP] provider=%s" % provider_name)


func _connect_provider_signals() -> void:
	if provider == null:
		return
	var pairs: Array = [
		["connected", Callable(self, "_on_connected")],
		["disconnected", Callable(self, "_on_disconnected")],
		["connect_error", Callable(self, "_on_connect_error")],
		["query_product_details_response", Callable(self, "_on_query_product_details_response")],
		["query_purchases_response", Callable(self, "_on_query_purchases_response")],
		["on_purchase_updated", Callable(self, "_on_purchase_updated")],
		["consume_purchase_response", Callable(self, "_on_consume_purchase_response")],
		["acknowledge_purchase_response", Callable(self, "_on_acknowledge_purchase_response")],
	]
	for pair_v in pairs:
		var pair: Array = pair_v as Array
		var sig := StringName(str(pair[0]))
		var cb: Callable = pair[1] as Callable
		if provider.has_signal(sig) and not provider.is_connected(sig, cb):
			provider.connect(sig, cb)


func _save() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/SaveManager")


func _seed_owned_from_save() -> void:
	var sm: Node = _save()
	if sm != null and sm.has_method("store_owned_sku_list"):
		for sku_v in (sm.call("store_owned_sku_list") as Array):
			_owned[str(sku_v)] = true


func _track(kind: String, data: Dictionary = {}) -> void:
	if not is_inside_tree():
		return
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_method("track"):
		bus.call("track", kind, data)


# ------------------------------------------------------------------- state --

static func is_known_product(product_id: String) -> bool:
	return product_id in ALL_SKUS


static func is_non_consumable(product_id: String) -> bool:
	return product_id in NON_CONSUMABLE_IDS


## Pure token guard used before every grant (testable without the SDK).
static func should_grant_token(processed_tokens: Dictionary, token: String) -> bool:
	return not token.is_empty() and not processed_tokens.has(token)


func is_store_available() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_NAME)


## True only after the billing client connected and Play answered.
func is_configured() -> bool:
	return _store_connected


func initialize_store() -> void:
	if provider == null or _connecting or _store_connected:
		return
	_connecting = true
	provider.call("start_connection")


## Asks Play again for product prices and owned non-consumables.
func refresh_store() -> void:
	if provider == null or not _store_connected:
		return
	_query_products()
	_query_purchases()


func is_owned(sku: String) -> bool:
	if _owned.has(sku):
		return true
	var sm: Node = _save()
	if sm != null and sm.has_method("owns_sku"):
		return bool(sm.call("owns_sku", sku))
	return false


func get_owned_non_consumables() -> Array[String]:
	var ids: Array[String] = []
	for product_id in NON_CONSUMABLE_IDS:
		if _owned.has(product_id):
			ids.append(product_id)
	return ids


## Store-localized price for a SKU, or "" until Play has answered.
func price_text(sku: String) -> String:
	var details: Dictionary = _product_details.get(sku, {})
	return str(details.get("formatted_price", ""))


func get_product_details(sku: String) -> Dictionary:
	var details: Variant = _product_details.get(sku, null)
	if details is Dictionary:
		return (details as Dictionary).duplicate(true)
	return {}


# ---------------------------------------------------------------- purchase --

## Starts the Play billing flow for a Console-defined SKU. Returns
## whether the flow LAUNCHED — never a grant: entitlements are granted
## only from purchase_completed (see header grant rule).
func purchase(sku: String) -> bool:
	if not is_known_product(sku):
		purchase_failed.emit(sku, "unknown_product")
		return false
	if _purchase_inflight:
		purchase_failed.emit(sku, "busy")
		return false
	if provider == null or not _store_connected:
		purchase_failed.emit(sku, "store_unavailable")
		return false
	if is_owned(sku):
		purchase_failed.emit(sku, "already_owned")
		return false
	if not _product_details.has(sku):
		purchase_failed.emit(sku, "product_unavailable")
		return false
	var option_id: String = str((_product_details[sku] as Dictionary).get("purchase_option_id", ""))
	_purchase_inflight = true
	_last_purchase_request_id = sku
	var result: Dictionary = provider.call("purchase", sku, option_id)
	if int(result.get("response_code", -1)) != BillingClient.BillingResponseCode.OK:
		_purchase_inflight = false
		_last_purchase_request_id = ""
		purchase_failed.emit(sku, "launch_failed")
		return false
	return true


## Asks the store for owned purchases and re-derives ownership. Returns
## whether the query was started; results arrive via purchases_restored.
func restore_purchases() -> bool:
	if provider == null or not _store_connected:
		return false
	_query_purchases()
	return true


# ------------------------------------------------------- provider signals --

func _on_connected() -> void:
	_connecting = false
	_store_connected = true
	_query_products()
	_query_purchases()


func _on_disconnected() -> void:
	_store_connected = false


func _on_connect_error(_response_code: int, debug_message: String) -> void:
	_connecting = false
	push_warning("IAPManager: billing connection failed (%s)." % debug_message)
	products_updated.emit()


func _query_products() -> void:
	if provider == null or not _store_connected:
		return
	provider.call("query_product_details", PackedStringArray(ALL_SKUS), BillingClient.ProductType.INAPP)


func _query_purchases() -> void:
	if provider == null or not _store_connected:
		return
	provider.call("query_purchases", BillingClient.ProductType.INAPP, false)


func _on_query_product_details_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	if code == BillingClient.BillingResponseCode.OK:
		var details_list: Variant = response.get("product_details", [])
		if details_list is Array:
			for raw in details_list:
				if raw is Dictionary:
					_store_product_details(raw)
	else:
		push_warning("IAPManager: product details query failed (code %d)." % code)
	products_updated.emit()


func _store_product_details(raw: Dictionary) -> void:
	var product_id: String = str(raw.get("product_id", ""))
	if product_id.is_empty() or not is_known_product(product_id):
		return
	var price: String = ""
	var option_id: String = ""
	var offers: Variant = raw.get("one_time_purchase_offer_details_list", null)
	if offers is Array and not (offers as Array).is_empty():
		var first: Variant = (offers as Array)[0]
		if first is Dictionary:
			price = str((first as Dictionary).get("formatted_price", ""))
			option_id = str((first as Dictionary).get("purchase_option_id", ""))
	_product_details[product_id] = {
		"product_id": product_id,
		"title": str(raw.get("title", "")),
		"name": str(raw.get("name", "")),
		"description": str(raw.get("description", "")),
		"formatted_price": price,
		"purchase_option_id": option_id,
	}


func _on_query_purchases_response(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	var restored: Array = []
	if code == BillingClient.BillingResponseCode.OK:
		var previous_owned: Dictionary = _owned.duplicate()
		var current_owned: Dictionary = {}
		var purchases: Variant = response.get("purchases", [])
		if purchases is Array:
			for raw in purchases:
				if raw is Dictionary:
					var sku: String = _reconcile_purchase(raw)
					if not sku.is_empty():
						current_owned[sku] = true
		# Revoke store SKUs Play no longer reports (refunds). Coin-granted
		# SKUs live only in SaveManager.owned_skus and are untouched.
		for sku_v in previous_owned.keys():
			var sku: String = str(sku_v)
			if not current_owned.has(sku):
				_owned.erase(sku)
				_revoke_store_sku(sku)
		for product_id in get_owned_non_consumables():
			restored.append(product_id)
	else:
		push_warning("IAPManager: purchases query failed (code %d)." % code)
		for product_id in get_owned_non_consumables():
			restored.append(product_id)
	purchases_restored.emit(restored)


## Returns the reconciled SKU, or "" when the purchase is irrelevant.
func _reconcile_purchase(purchase: Dictionary) -> String:
	if int(purchase.get("purchase_state", -1)) != BillingClient.PurchaseState.PURCHASED:
		return ""
	var product_ids: Variant = purchase.get("product_ids", [])
	if not (product_ids is Array) or (product_ids as Array).is_empty():
		return ""
	var product_id: String = str((product_ids as Array)[0])
	if not is_known_product(product_id):
		return ""
	var token: String = str(purchase.get("purchase_token", ""))
	if token.is_empty():
		return ""
	_owned[product_id] = true
	var already_processed: bool = not should_grant_token(_processed_tokens, token)
	if not bool(purchase.get("is_acknowledged", false)):
		_queue_acknowledge(purchase, product_id, not already_processed)
	elif not already_processed:
		_grant_token(token, product_id, false)
	return product_id


func _on_purchase_updated(response: Dictionary) -> void:
	var code: int = int(response.get("response_code", -1))
	if code != BillingClient.BillingResponseCode.OK:
		var failed_id: String = _last_purchase_request_id
		_purchase_inflight = false
		_last_purchase_request_id = ""
		if not failed_id.is_empty():
			var reason: String = "cancelled" if code == BillingClient.BillingResponseCode.USER_CANCELED else "failed"
			purchase_failed.emit(failed_id, reason)
		return
	var purchases: Variant = response.get("purchases", [])
	if purchases is Array:
		for raw in purchases:
			if raw is Dictionary:
				_handle_live_purchase(raw)


func _handle_live_purchase(purchase: Dictionary) -> void:
	var state: int = int(purchase.get("purchase_state", -1))
	var product_ids: Variant = purchase.get("product_ids", [])
	var product_id: String = ""
	if product_ids is Array and not (product_ids as Array).is_empty():
		product_id = str((product_ids as Array)[0])
	if state == BillingClient.PurchaseState.PENDING:
		_purchase_inflight = false
		_last_purchase_request_id = ""
		if not product_id.is_empty():
			purchase_failed.emit(product_id, "pending")
		return
	if state != BillingClient.PurchaseState.PURCHASED:
		return
	if not is_known_product(product_id):
		_purchase_inflight = false
		_last_purchase_request_id = ""
		purchase_failed.emit(product_id, "unknown_product")
		return
	var token: String = str(purchase.get("purchase_token", ""))
	if not should_grant_token(_processed_tokens, token):
		_purchase_inflight = false
		_last_purchase_request_id = ""
		return
	_owned[product_id] = true
	if not bool(purchase.get("is_acknowledged", false)):
		_queue_acknowledge(purchase, product_id, true)
	else:
		_grant_token(token, product_id, true)


func _queue_acknowledge(purchase: Dictionary, product_id: String, grant: bool) -> void:
	var token: String = str(purchase.get("purchase_token", ""))
	if token.is_empty() or provider == null or _pending_ack.has(token):
		return
	_pending_ack[token] = {"product_id": product_id, "grant": grant}
	provider.call("acknowledge_purchase", token)


func _on_acknowledge_purchase_response(response: Dictionary) -> void:
	var token: String = str(response.get("token", ""))
	var pending: Variant = _pending_ack.get(token, null)
	_pending_ack.erase(token)
	var code: int = int(response.get("response_code", -1))
	if code != BillingClient.BillingResponseCode.OK:
		push_warning("IAPManager: acknowledge failed (code %d)." % code)
		if pending is Dictionary and bool((pending as Dictionary).get("grant", false)):
			_purchase_inflight = false
			_last_purchase_request_id = ""
			purchase_failed.emit(str((pending as Dictionary).get("product_id", "")), "ack_failed")
		return
	if pending is Dictionary:
		var product_id: String = str((pending as Dictionary).get("product_id", ""))
		if bool((pending as Dictionary).get("grant", false)):
			_grant_token(token, product_id, true)
		else:
			_record_token(token, product_id)


func _on_consume_purchase_response(_response: Dictionary) -> void:
	# No consumable products in Color Pour; acknowledged non-consumables
	# are the only completion path. Kept for BillingClient surface parity.
	pass


## Records the token first (so a relaunch can never double-grant), then
## grants the entitlement in SaveManager and emits purchase_completed
## exactly once per purchase token. `live` purchases also clear the
## in-flight purchase guard; restore-driven grants do not touch it.
func _grant_token(token: String, product_id: String, live: bool) -> void:
	if not should_grant_token(_processed_tokens, token) or product_id.is_empty():
		return
	_record_token(token, product_id)
	_owned[product_id] = true
	var sm: Node = _save()
	if sm != null:
		if sm.has_method("grant_sku"):
			sm.call("grant_sku", product_id)
		if sm.has_method("grant_store_sku"):
			sm.call("grant_store_sku", product_id)
	if live:
		_purchase_inflight = false
		_last_purchase_request_id = ""
	purchase_completed.emit(product_id)
	_track("iap_purchased", {"sku": product_id, "provider": provider_name})


func _revoke_store_sku(sku: String) -> void:
	var sm: Node = _save()
	if sm != null:
		if sm.has_method("revoke_store_sku"):
			sm.call("revoke_store_sku", sku)
		if sm.has_method("revoke_sku"):
			sm.call("revoke_sku", sku)


func _record_token(token: String, product_id: String) -> void:
	if token.is_empty():
		return
	_processed_tokens[token] = product_id
	while _processed_tokens.size() > MAX_PROCESSED_TOKENS:
		var oldest_key: Variant = _processed_tokens.keys()[0]
		_processed_tokens.erase(oldest_key)
	_save_state()


# ------------------------------------------------------------ local state --

func _load_state() -> void:
	if _state_loaded:
		return
	_state_loaded = true
	_processed_tokens = {}
	if not FileAccess.file_exists(STATE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STATE_PATH))
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	var tokens: Variant = data.get("processed_tokens", {})
	if tokens is Dictionary:
		for key in (tokens as Dictionary).keys():
			_processed_tokens[str(key)] = str((tokens as Dictionary)[key])


func _save_state() -> void:
	var data: Dictionary = {
		"version": STATE_VERSION,
		"processed_tokens": _processed_tokens,
	}
	var file: FileAccess = FileAccess.open(STATE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data))
	file.close()
