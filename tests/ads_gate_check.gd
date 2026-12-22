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
		var ps: Variant = iap.call("purchase", "colorpour.skin_neon")
		var r5: bool = await iap.call("purchase", "colorpour.skin_pastel")
		print("iap concurrent second -> ", r5, " expected false")
		if r5:
			fails += 1
		var r6: bool = await ps
		print("iap first -> ", r6, " expected true")
		if not r6:
			fails += 1
	print("ADS GATE SUMMARY fails=", fails)
	get_tree().quit(0 if fails == 0 else 1)
