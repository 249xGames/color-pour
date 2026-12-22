extends Node
## AdsManager (Autoload) — Poing Studios AdMob (addons/admob v5.1.0) behind
## one project-owned interface. Screens never call the SDK directly.
##
## REWARD RULE (blocking): a reward is granted ONLY when the ad is truly
## completed. show_rewarded() resolves true exclusively after the SDK's
## OnUserEarnedRewardListener fires (real) or the mock watch finishes
## (editor/desktop). Closing early, load/show failure, or a concurrent
## call all resolve false — callers must not grant anything on false.
## The No-Ads entitlement only shortcuts the "second_chance" placement.
##
## Age policy (from the onboarding age): under 13 / unknown -> G-rated,
## child-directed, under-age-of-consent tags and NO automatic
## interstitials; 13..17 -> PG + under-age tags; 18+ -> T. Opt-in rewarded
## placements stay available in every band. RequestConfiguration is
## applied BEFORE MobileAds.initialize().
##
## Dev builds use Google's published test units. Production unit ids live
## in res://data/monetization/ad_units.json (keys "rewarded",
## "interstitial") and load only in release builds. The AdMob App ID is
## the Poing plugin setting admob/general/android/app_id in project.godot.

signal rewarded_completed(placement: String)
signal rewarded_failed(placement: String, reason: String)
signal rewarded_progress(placement: String, fraction: float)
signal interstitial_shown
signal interstitial_closed

signal _reward_flow_done(earned: bool)
signal _interstitial_flow_done

const TEST_REWARDED_UNIT_ID: String = "ca-app-pub-3940256099942544/5224354917"
const TEST_INTERSTITIAL_UNIT_ID: String = "ca-app-pub-3940256099942544/1033173712"
const AD_UNITS_CONFIG_PATH: String = "res://data/monetization/ad_units.json"
const USE_PRODUCTION_ADS_IN_DEBUG: bool = false
const TAG_FALSE: int = 0
const TAG_TRUE: int = 1
const AGE_CHILD_MAX: int = 12
const AGE_TEEN_MAX: int = 17

var provider_name: String = "mock"
var rounds_since_interstitial: int = 0
var last_interstitial_msec: int = 0
## Set by gameplay while any animation/pour is active; blocks interstitials.
var block_interstitial: bool = false
## Mock-only test hooks (editor/desktop): force the next mocked rewarded
## ad to close early (no reward) or fail to load.
var mock_early_close_next: bool = false
var mock_fail_next: bool = false

var _initialized: bool = false
var _initializing: bool = false
var _age: int = 0
var _request_config: Dictionary = {}
var _rewarded_unit_id: String = TEST_REWARDED_UNIT_ID
var _interstitial_unit_id: String = TEST_INTERSTITIAL_UNIT_ID

var _rewarded_busy: bool = false
var _rewarded_ad: Variant = null
var _rewarded_loading: bool = false
var _rewarded_loader: Variant = null
var _reward_listener: Variant = null
var _rewarded_content_callback: Variant = null
var _pending_placement: String = ""
var _active_placement: String = ""
var _reward_emitted_this_show: bool = false
var _flow_active: bool = false
var _flow_token: int = 0

var _interstitial_ad: Variant = null
var _interstitial_loading: bool = false
var _interstitial_loader: Variant = null
var _showing_interstitial_ad: Variant = null
var _interstitial_content_callback: Variant = null
var _interstitial_active: bool = false
var _interstitial_token: int = 0


func _ready() -> void:
	_load_unit_ids()
	_age = _stored_age()
	provider_name = "poing-admob" if is_sdk_available() else "mock"
	configure_for_age(_age)
	initialize_ads()


func _stored_age() -> int:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		return maxi(0, int(sm.call("get_setting", "age", 0)))
	return 0


func _load_unit_ids() -> void:
	if OS.is_debug_build() and not USE_PRODUCTION_ADS_IN_DEBUG:
		return
	if not FileAccess.file_exists(AD_UNITS_CONFIG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(AD_UNITS_CONFIG_PATH))
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed as Dictionary
	var rewarded: String = str(data.get("rewarded", "")).strip_edges()
	var interstitial: String = str(data.get("interstitial", "")).strip_edges()
	if not rewarded.is_empty():
		_rewarded_unit_id = rewarded
	if not interstitial.is_empty():
		_interstitial_unit_id = interstitial


## True only on a device runtime where the native plugin was bundled.
## Desktop/headless/editor runs use the mock provider below.
func is_sdk_available() -> bool:
	return (OS.get_name() == "Android" or OS.get_name() == "iOS") and Engine.has_singleton("PoingGodotAdMob")


func is_initialized() -> bool:
	return _initialized


## Pure age -> RequestConfiguration mapping (safe defaults for unknown age).
static func request_config_for_age(age: int) -> Dictionary:
	if age <= 0 or age <= AGE_CHILD_MAX:
		return {
			"max_ad_content_rating": "G",
			"tag_for_child_directed_treatment": TAG_TRUE,
			"tag_for_under_age_of_consent": TAG_TRUE,
		}
	if age <= AGE_TEEN_MAX:
		return {
			"max_ad_content_rating": "PG",
			"tag_for_child_directed_treatment": TAG_FALSE,
			"tag_for_under_age_of_consent": TAG_TRUE,
		}
	return {
		"max_ad_content_rating": "T",
		"tag_for_child_directed_treatment": TAG_FALSE,
		"tag_for_under_age_of_consent": TAG_FALSE,
	}


static func age_band(age: int) -> String:
	if age <= 0:
		return "unknown"
	if age <= AGE_CHILD_MAX:
		return "child"
	if age <= AGE_TEEN_MAX:
		return "teen"
	return "adult"


## Automatic interstitials: teen/adult bands only (child/unknown excluded).
static func allows_interstitial_for_age(age: int) -> bool:
	var band: String = age_band(age)
	return band == "teen" or band == "adult"


## Age band used for analytics targeting payloads (child-safe default).
func age_group() -> String:
	var band: String = age_band(_age)
	return "child" if band == "unknown" else band


func configure_for_age(age: int) -> Dictionary:
	var previous_config: Dictionary = _request_config.duplicate()
	_age = maxi(age, 0)
	_request_config = request_config_for_age(_age)
	if is_sdk_available():
		var config := RequestConfiguration.new()
		config.max_ad_content_rating = str(_request_config["max_ad_content_rating"])
		config.tag_for_child_directed_treatment = int(_request_config["tag_for_child_directed_treatment"])
		config.tag_for_under_age_of_consent = int(_request_config["tag_for_under_age_of_consent"])
		MobileAds.set_request_configuration(config)
	if _initialized and previous_config != _request_config:
		_reload_ads_for_policy()
	return _request_config.duplicate()


func get_age_band() -> String:
	return age_band(_age)


func initialize_ads() -> void:
	if _initialized or _initializing:
		return
	if not is_sdk_available():
		return
	_initializing = true
	if _request_config.is_empty():
		configure_for_age(_age)
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_on_sdk_initialized()
	MobileAds.initialize(listener)


func _on_sdk_initialized() -> void:
	_initializing = false
	_initialized = true
	_load_rewarded_ad()
	if allows_interstitial_for_age(_age) and not _no_ads():
		_load_interstitial_ad()


func _reload_ads_for_policy() -> void:
	if _flow_active:
		return
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null
	_pending_placement = ""
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null
	_load_rewarded_ad()
	if allows_interstitial_for_age(_age) and not _no_ads():
		_load_interstitial_ad()


func _track(kind: String, data: Dictionary) -> void:
	var bus: Node = get_node_or_null("/root/EventBus")
	if bus != null and bus.has_method("track"):
		bus.call("track", kind, data)


func _no_ads() -> bool:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("has_no_ads"):
		return bool(sm.call("has_no_ads"))
	return false


func _targeting() -> Dictionary:
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	var lang: String = "en"
	if lm != null and lm.has_method("lang"):
		lang = str(lm.call("lang"))
	return {"age_group": age_group(), "lang": lang}


# ------------------------------------------------------------------ rewarded

## Shows a rewarded ad for a placement. Resolves true ONLY after the ad
## was truly completed (earned-reward callback / mock watch finished).
## Early close, load/show failure, or a concurrent call resolve false.
func show_rewarded(placement: String) -> bool:
	if placement.is_empty():
		return false
	if _rewarded_busy:
		rewarded_failed.emit(placement, "busy")
		return false
	if placement == "second_chance" and _no_ads():
		rewarded_completed.emit(placement)
		_track("ad_rewarded_completed", {"placement": placement, "skipped_no_ads": true, "age_group": age_group()})
		return true
	_rewarded_busy = true
	var earned: bool = false
	if is_sdk_available() and _initialized:
		earned = await _show_rewarded_real(placement)
	else:
		earned = await _show_rewarded_mock(placement)
	_rewarded_busy = false
	return earned


func _show_rewarded_mock(placement: String) -> bool:
	if not is_inside_tree():
		return false
	if mock_fail_next:
		mock_fail_next = false
		await get_tree().create_timer(0.3).timeout
		rewarded_failed.emit(placement, "load_failed")
		_track("ad_rewarded_failed", {"placement": placement, "reason": "load_failed", "age_group": age_group()})
		return false
	await get_tree().create_timer(0.35).timeout
	for step in range(1, 11):
		await get_tree().create_timer(0.12).timeout
		rewarded_progress.emit(placement, float(step) / 10.0)
		if mock_early_close_next and step == 4:
			mock_early_close_next = false
			rewarded_failed.emit(placement, "closed_early")
			_track("ad_rewarded_failed", {"placement": placement, "reason": "closed_early", "age_group": age_group()})
			return false
	rewarded_completed.emit(placement)
	var data: Dictionary = {"placement": placement}
	data.merge(_targeting())
	_track("ad_rewarded_completed", data)
	return true


func _show_rewarded_real(placement: String) -> bool:
	_flow_active = true
	_flow_token += 1
	var my_token: int = _flow_token
	if _rewarded_ad != null:
		_active_placement = placement
		_show_loaded_rewarded(my_token)
	else:
		_pending_placement = placement
		_load_rewarded_ad()
	var earned: bool = await _reward_flow_done
	return earned


func _finish_reward_flow(earned: bool) -> void:
	if not _flow_active:
		return
	_flow_active = false
	_reward_flow_done.emit(earned)


func _load_rewarded_ad() -> void:
	if not _initialized or _rewarded_ad != null or _rewarded_loading:
		return
	if not is_sdk_available():
		return
	_rewarded_loading = true
	_rewarded_loader = RewardedAdLoader.new()
	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = _on_rewarded_loaded
	callback.on_ad_failed_to_load = _on_rewarded_failed_to_load
	_rewarded_loader.load(_rewarded_unit_id, AdRequest.new(), callback)


func _on_rewarded_loaded(ad: RewardedAd) -> void:
	_rewarded_loading = false
	if ad == null:
		_fail_reward_flow("load_failed")
		return
	_rewarded_ad = ad
	_rewarded_content_callback = _build_rewarded_content_callback()
	ad.full_screen_content_callback = _rewarded_content_callback
	if not _pending_placement.is_empty():
		_active_placement = _pending_placement
		_pending_placement = ""
		_show_loaded_rewarded(_flow_token)


func _on_rewarded_failed_to_load(_error: LoadAdError) -> void:
	_rewarded_loading = false
	_fail_reward_flow("load_failed")


func _fail_reward_flow(reason: String) -> void:
	var placement: String = _active_placement if not _active_placement.is_empty() else _pending_placement
	_pending_placement = ""
	_active_placement = ""
	if placement != "":
		rewarded_failed.emit(placement, reason)
		_track("ad_rewarded_failed", {"placement": placement, "reason": reason, "age_group": age_group()})
	_finish_reward_flow(false)


func _build_rewarded_content_callback() -> FullScreenContentCallback:
	var callback := FullScreenContentCallback.new()
	callback.on_ad_dismissed_full_screen_content = func() -> void:
		var earned: bool = _reward_emitted_this_show
		_cleanup_rewarded_ad()
		_finish_reward_flow(earned)
		_load_rewarded_ad()
	callback.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		_cleanup_rewarded_ad()
		_fail_reward_flow("show_failed")
		_load_rewarded_ad()
	return callback


func _show_loaded_rewarded(token: int) -> void:
	if _rewarded_ad == null:
		return
	_reward_emitted_this_show = false
	_reward_listener = OnUserEarnedRewardListener.new()
	_reward_listener.on_user_earned_reward = _on_user_earned_reward
	_rewarded_ad.show(_reward_listener)
	get_tree().create_timer(45.0).timeout.connect(func() -> void:
		if _flow_active and _flow_token == token:
			_cleanup_rewarded_ad()
			_fail_reward_flow("timeout")
			_load_rewarded_ad()
	)


## The ONLY place a real reward is granted (SDK earned-reward callback).
func _on_user_earned_reward(_item: RewardedItem) -> void:
	if _active_placement.is_empty() or _reward_emitted_this_show:
		return
	_reward_emitted_this_show = true
	var placement: String = _active_placement
	_active_placement = ""
	rewarded_completed.emit(placement)
	var data: Dictionary = {"placement": placement}
	data.merge(_targeting())
	_track("ad_rewarded_completed", data)


func _cleanup_rewarded_ad() -> void:
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null
	_reward_listener = null


# -------------------------------------------------------------- interstitial

func record_level_finished() -> void:
	rounds_since_interstitial += 1


func can_show_interstitial() -> bool:
	if block_interstitial:
		return false
	if _no_ads():
		return false
	if not allows_interstitial_for_age(_age):
		return false
	if rounds_since_interstitial < 3:
		return false
	return Time.get_ticks_msec() - last_interstitial_msec >= 60000


## Shows an interstitial when due (3 finished rounds + 60 s cooldown,
## never during animations). Resolves true only if one was actually shown
## to completion of its display; callers must not depend on the value
## beyond flow control. Mock provider simulates the same gating.
func maybe_show_interstitial() -> bool:
	if not can_show_interstitial():
		return false
	if is_sdk_available() and _initialized:
		return await _show_interstitial_real()
	if _interstitial_ad != null or _interstitial_loading:
		return false
	# Mock path (editor/desktop): simulated impression with the same gates.
	if is_inside_tree():
		await get_tree().create_timer(0.4).timeout
	rounds_since_interstitial = 0
	last_interstitial_msec = Time.get_ticks_msec()
	interstitial_shown.emit()
	_track("ad_interstitial_shown", {"age_group": age_group()})
	return true


func _show_interstitial_real() -> bool:
	if _interstitial_ad == null:
		if not _interstitial_loading:
			_load_interstitial_ad()
		return false
	_interstitial_active = true
	_interstitial_token += 1
	var my_token: int = _interstitial_token
	_showing_interstitial_ad = _interstitial_ad
	_interstitial_ad = null
	_interstitial_content_callback = _build_interstitial_content_callback()
	_showing_interstitial_ad.full_screen_content_callback = _interstitial_content_callback
	_showing_interstitial_ad.show()
	get_tree().create_timer(30.0).timeout.connect(func() -> void:
		if _interstitial_active and _interstitial_token == my_token:
			_finish_interstitial_flow()
	)
	await _interstitial_flow_done
	return true


func _finish_interstitial_flow() -> void:
	if not _interstitial_active:
		return
	_interstitial_active = false
	_interstitial_flow_done.emit()


func _load_interstitial_ad() -> void:
	if not _initialized or _no_ads() or _interstitial_ad != null or _interstitial_loading:
		return
	if not is_sdk_available() or not allows_interstitial_for_age(_age):
		return
	_interstitial_loading = true
	_interstitial_loader = InterstitialAdLoader.new()
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = _on_interstitial_loaded
	callback.on_ad_failed_to_load = _on_interstitial_failed_to_load
	_interstitial_loader.load(_interstitial_unit_id, AdRequest.new(), callback)


func _on_interstitial_loaded(ad: InterstitialAd) -> void:
	_interstitial_loading = false
	if ad == null:
		return
	if _no_ads() or not allows_interstitial_for_age(_age):
		ad.destroy()
		return
	_interstitial_ad = ad


func _on_interstitial_failed_to_load(_error: LoadAdError) -> void:
	_interstitial_loading = false


func _build_interstitial_content_callback() -> FullScreenContentCallback:
	var callback := FullScreenContentCallback.new()
	callback.on_ad_dismissed_full_screen_content = func() -> void:
		_cleanup_interstitial_ad()
		rounds_since_interstitial = 0
		last_interstitial_msec = Time.get_ticks_msec()
		interstitial_shown.emit()
		_track("ad_interstitial_shown", {"age_group": age_group()})
		interstitial_closed.emit()
		_finish_interstitial_flow()
		_load_interstitial_ad()
	callback.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		_cleanup_interstitial_ad()
		interstitial_closed.emit()
		_finish_interstitial_flow()
		_load_interstitial_ad()
	return callback


func _cleanup_interstitial_ad() -> void:
	if _showing_interstitial_ad != null:
		_showing_interstitial_ad.destroy()
		_showing_interstitial_ad = null
