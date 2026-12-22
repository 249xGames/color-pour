extends Node
## Mock ads layer. TODO(poing): replace mock bodies with Poing Studios AdMob
## rewarded / interstitial load+show; on failure emit rewarded_failed.

signal rewarded_completed(placement: String)
signal rewarded_failed(placement: String, reason: String)
signal interstitial_shown

var provider_name: String = "mock"
var rounds_since_interstitial: int = 0
var last_interstitial_msec: int = 0
## Set by gameplay while any animation/pour is active; blocks interstitials.
var block_interstitial: bool = false


func _track(kind: String, data: Dictionary) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_method("track"):
		bus.call("track", kind, data)


func _no_ads() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("has_no_ads"):
		return bool(sm.call("has_no_ads"))
	return false


## Age-based ad treatment signal for the real SDK (TODO(poing)):
## under 13 -> child-safe, non-personalized ads; 13-17 -> teen-safe;
## 18+ -> standard (personalized only with consent handled by the SDK).
## The stored age itself never leaves the device; only the group is used.
func age_group() -> String:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var age: int = 0
	if sm != null and sm.has_method("get_setting"):
		age = int(sm.call("get_setting", "age", 0))
	if age > 0 and age < 13:
		return "child"
	if age >= 13 and age < 18:
		return "teen"
	return "adult"


func _targeting() -> Dictionary:
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	var lang: String = "en"
	if lm != null and lm.has_method("lang"):
		lang = str(lm.call("lang"))
	return {"age_group": age_group(), "lang": lang}


func show_rewarded(placement: String) -> bool:
	if placement == "second_chance" and _no_ads():
		rewarded_completed.emit(placement)
		_track("ad_rewarded_completed", {"placement": placement, "skipped_no_ads": true, "age_group": age_group()})
		return true
	# TODO(poing): real rewarded load/show here; failures emit rewarded_failed.
	if is_inside_tree():
		await get_tree().create_timer(0.6).timeout
	rewarded_completed.emit(placement)
	_track("ad_rewarded_completed", {"placement": placement, "age_group": age_group(), "lang": _targeting().get("lang", "en")})
	return true


func record_level_finished() -> void:
	rounds_since_interstitial += 1


func can_show_interstitial() -> bool:
	if block_interstitial:
		return false
	if _no_ads():
		return false
	if rounds_since_interstitial < 3:
		return false
	return Time.get_ticks_msec() - last_interstitial_msec >= 60000


func maybe_show_interstitial() -> bool:
	if not can_show_interstitial():
		return false
	# TODO(poing): real interstitial show here. Never called during a pour;
	# gameplay calls this only after a level ends.
	if is_inside_tree():
		await get_tree().create_timer(0.4).timeout
	rounds_since_interstitial = 0
	last_interstitial_msec = Time.get_ticks_msec()
	interstitial_shown.emit()
	_track("ad_interstitial_shown", {"age_group": age_group()})
	return true
