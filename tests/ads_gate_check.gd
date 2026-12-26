extends Node
## Ads/IAP gating check: rewards happen ONLY after a completed watch;
## early close / load failure / concurrent calls must never grant.
## Run: godot --headless --path . res://tests/ads_gate_check.tscn


func _ready() -> void:
	var ads: Node = get_node_or_null("/root/AdsManager")
	var iap: Node = get_node_or_null("/root/IAPManager")
	var fails: int = 0
	if ads == null:
		printerr("ADS GATE FAIL: AdsManager missing")
		get_tree().quit(1)
		return
	ads.set("mock_early_close_next", true)
	var r1: bool = await ads.call("show_rewarded", "win_double")
	print("early_close -> ", r1, " expected false")
	if r1:
		fails += 1
	ads.set("mock_fail_next", true)
	var r2: bool = await ads.call("show_rewarded", "win_double")
	print("load_fail -> ", r2, " expected false")
	if r2:
		fails += 1
	var state: Variant = ads.call("show_rewarded", "win_double")
	var r3: bool = await ads.call("show_rewarded", "undo")
	print("concurrent second -> ", r3, " expected false")
	if r3:
		fails += 1
	var r4: bool = await state
	print("first completes -> ", r4, " expected true")
	if not r4:
		fails += 1
	if iap != null:
		# Normalize state this test may have polluted in earlier runs:
		# clear processed mock tokens and revoke the test SKUs locally.
		iap.set("_processed_tokens", {})
		iap.set("_owned", {})
		iap.call("_save_state")
		var sm: Node = get_node_or_null("/root/SaveManager")
		if sm != null:
			for sku in ["colorpour.skin_neon", "colorpour.skin_pastel", "colorpour.skin_crystal", "colorpour.no_ads"]:
				if sm.has_method("revoke_sku"):
					sm.call("revoke_sku", sku)
				if sm.has_method("revoke_store_sku"):
					sm.call("revoke_store_sku", sku)
		var done: Array = []
		var faileds: Array = []
		if iap.has_signal("purchase_completed"):
			iap.connect("purchase_completed", func(sku: String) -> void: done.append(sku))
		if iap.has_signal("purchase_failed"):
			iap.connect("purchase_failed", func(sku: String, reason: String) -> void: faileds.append([sku, reason]))
		var mock: Variant = iap.get("provider")
		if mock != null:
			mock.set("mock_outcome", "hold")
		var launched: bool = bool(iap.call("purchase", "colorpour.skin_pastel"))
		print("iap first launches -> ", launched, " expected true")
		if not launched:
			fails += 1
		var r5: bool = bool(iap.call("purchase", "colorpour.skin_neon"))
		print("iap concurrent second -> ", r5, " expected false")
		if r5:
			fails += 1
		if mock != null:
			mock.set("mock_outcome", "success")
			mock.call("complete_held_purchase")
		print("iap grants after completion -> ", done, " expected [pastel]")
		if done.size() != 1 or String(done[0]) != "colorpour.skin_pastel":
			fails += 1
		# Cancelled purchase: launches, reports cancelled, grants nothing.
		if mock != null:
			mock.set("mock_outcome", "cancel")
		var launched2: bool = bool(iap.call("purchase", "colorpour.skin_neon"))
		print("iap cancel launches -> ", launched2, " expected true")
		if not launched2:
			fails += 1
		print("iap cancel grants -> ", done, " expected still only [pastel]")
		if done.size() != 1:
			fails += 1
		var saw_cancel: bool = false
		for f_v in faileds:
			var f: Array = f_v
			if str(f[0]) == "colorpour.skin_neon" and str(f[1]) == "cancelled":
				saw_cancel = true
		print("iap cancel reported -> ", saw_cancel, " expected true")
		if not saw_cancel:
			fails += 1
		if bool(iap.call("is_owned", "colorpour.skin_neon")):
			print("iap cancelled must not be owned")
			fails += 1
		# Shop wiring: Buy press alone grants nothing; the failure shows
		# a status, and only purchase_completed selects the bought skin.
		var shop_packed: PackedScene = load("res://scenes/ui/shop.tscn") as PackedScene
		if shop_packed == null:
			print("shop scene missing")
			fails += 1
		else:
			var shop: Node = shop_packed.instantiate()
			add_child(shop)
			await get_tree().process_frame
			var status_label: Label = shop.get("_restore_label") as Label
			if mock != null:
				mock.set("mock_outcome", "cancel")
			shop.call("_on_buy_skin", "colorpour.skin_neon", "neon")
			await get_tree().process_frame
			print("shop cancel status visible=", status_label.visible, " text=", status_label.text)
			if not status_label.visible or status_label.text == "":
				fails += 1
			var sm2: Node = get_node_or_null("/root/SaveManager")
			if sm2 != null and str(sm2.call("get_setting", "skin", "default")) == "neon":
				print("shop cancel must not select skin")
				fails += 1
			if mock != null:
				mock.set("mock_outcome", "success")
			shop.call("_on_buy_skin", "colorpour.skin_crystal", "crystal")
			await get_tree().process_frame
			print("shop success skin=", str(sm2.call("get_setting", "skin", "default")) if sm2 != null else "?")
			if sm2 == null or str(sm2.call("get_setting", "skin", "default")) != "crystal":
				fails += 1
			if status_label.visible:
				print("shop success must hide failure status")
				fails += 1
			shop.queue_free()
			await get_tree().process_frame
	print("ADS GATE SUMMARY fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)
