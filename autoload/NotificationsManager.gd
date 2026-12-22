extends Node
## NotificationsManager (Autoload) — Firebase Cloud Messaging behind one
## project-owned interface. Screens never call the native plugin directly.
##
## Flow (Android):
## 1. On first launch after onboarding, the Android 13+ POST_NOTIFICATIONS
##    permission is requested automatically.
## 2. When permission is granted, the device token is fetched and the app
##    subscribes to the 4 topics in all_topics():
##      colorpour_all, colorpour_new_levels, colorpour_events,
##      colorpour_lang_<en|ar|es|zh|hi>  (the player's language)
## 3. Every later launch re-checks permission and re-subscribes only to
##    topics missing from the saved list (FCM subscriptions are per-token,
##    so a token refresh/reinstall re-subscribes here).
## 4. Settings toggle off -> unsubscribe from everything + FCM auto-init off.
##    Toggle on -> request permission (if needed) and subscribe again.
## 5. Language change swaps the colorpour_lang_* subscription.
##
## Providers: the native ColorPourNotifications Godot plugin
## (addons/colorpour_notifications) on Android; a MockProvider with the same
## signals/methods everywhere else (editor/desktop/headless/tests), mirroring
## AdsManager. The mock never auto-runs: tests drive it via configure().

signal permission_granted
signal permission_denied
signal subscribed(topic: String)
signal unsubscribed(topic: String)
signal subscribe_failed(topic: String, error: String)
signal token_received(token: String)
signal message_received(title: String, body: String, data: Dictionary)
signal enabled_changed(enabled: bool)

const PLUGIN_NAME := "ColorPourNotifications"

## FCM topics. Valid chars: [a-zA-Z0-9-_.~%]; keep in sync with the README in
## addons/colorpour_notifications (owner sends to these from Firebase Console).
const TOPIC_ALL := "colorpour_all"
const TOPIC_NEW_LEVELS := "colorpour_new_levels"
const TOPIC_EVENTS := "colorpour_events"
const TOPIC_LANG_PREFIX := "colorpour_lang_"
const SUPPORTED_LANGUAGES: Array[String] = ["en", "ar", "es", "zh", "hi"]

const KEY_ENABLED := "notifications_enabled"
const KEY_ASKED := "notifications_asked"
const KEY_PERMISSION := "notifications_permission"
const KEY_TOPICS := "notification_topics"
const KEY_TOKEN := "fcm_token"


class MockProvider extends RefCounted:
	signal permission_result(granted: bool)
	signal token_received(token: String)
	signal topic_result(topic: String, ok: bool, error: String)
	signal message_received(title: String, body: String, data_json: String)

	var mock_permission_granted: bool = false
	var mock_grant_on_request: bool = true
	var mock_token: String = "mock-fcm-token-0001"
	var subscribed_topics: Array[String] = []
	var auto_init_enabled: bool = true
	var permission_requests: int = 0

	func initialize() -> void:
		pass

	func has_notification_permission() -> bool:
		return mock_permission_granted

	func request_notification_permission() -> void:
		permission_requests += 1
		mock_permission_granted = mock_grant_on_request
		permission_result.emit(mock_permission_granted)

	func get_token() -> void:
		token_received.emit(mock_token)

	func subscribe_to_topic(topic: String) -> void:
		if not subscribed_topics.has(topic):
			subscribed_topics.append(topic)
		topic_result.emit(topic, true, "")

	func unsubscribe_from_topic(topic: String) -> void:
		subscribed_topics.erase(topic)
		topic_result.emit(topic, true, "")

	func set_auto_init_enabled(enabled: bool) -> void:
		auto_init_enabled = enabled


var provider_name: String = "mock"
var provider: Variant = null
var fcm_token: String = ""

var _configured: bool = false
var _waiting_onboarding: bool = false
var _local_settings: Dictionary = {}
var _pending_topic_ops: Dictionary = {}


func _ready() -> void:
	configure()


## Idempotent provider setup. Tests call configure(mock_provider) on a fresh
## instance (autoloads are unavailable in --script mode; settings then fall
## back to an in-memory dictionary).
func configure(provider_override: Variant = null) -> void:
	if _configured:
		return
	if provider_override != null:
		provider = provider_override
		provider_name = "mock"
	elif OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_NAME):
		provider = Engine.get_singleton(PLUGIN_NAME)
		provider_name = "firebase-fcm"
	else:
		provider = MockProvider.new()
		provider_name = "mock"
	_configured = true
	_connect_provider_signals()
	var loc: Node = _node("/root/LocalizationManager")
	if loc != null and loc.has_signal("language_changed"):
		var cb := Callable(self, "_on_language_changed")
		if not loc.is_connected("language_changed", cb):
			loc.connect("language_changed", cb)
	if provider_name == "firebase-fcm":
		provider.call("initialize")
		call_deferred("_auto_setup")
	if OS.is_debug_build():
		print("[Notifications] provider=%s" % provider_name)
		var names: Array[String] = []
		for m in provider.get_method_list():
			var n: String = str((m as Dictionary).get("name", ""))
			if n.contains("permission") or n.contains("token") or n.contains("subscribe") or n.contains("init"):
				names.append(n)
		print("[Notifications] provider methods: %s" % [names])


func _connect_provider_signals() -> void:
	var pairs: Array = [
		["permission_result", Callable(self, "_on_permission_result")],
		["token_received", Callable(self, "_on_token_received")],
		["topic_result", Callable(self, "_on_topic_result")],
		["message_received", Callable(self, "_on_message_received")],
	]
	for pair_v in pairs:
		var pair: Array = pair_v as Array
		var sig := StringName(str(pair[0]))
		var cb: Callable = pair[1] as Callable
		if provider.has_signal(sig) and not provider.is_connected(sig, cb):
			provider.connect(sig, cb)


# ---------------------------------------------------------------- settings --

func _node(path: String) -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null(path)


func _save() -> Node:
	return _node("/root/SaveManager")


func _get_setting(key: String, default_value: Variant) -> Variant:
	var sm: Node = _save()
	if sm != null and sm.has_method("get_setting"):
		return sm.call("get_setting", key, default_value)
	return _local_settings.get(key, default_value)


func _set_setting(key: String, value: Variant) -> void:
	var sm: Node = _save()
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", key, value)
	else:
		_local_settings[key] = value


func _track(kind: String, data: Dictionary = {}) -> void:
	var bus: Node = _node("/root/EventBus")
	if bus != null and bus.has_method("track"):
		bus.call("track", kind, data)


# ------------------------------------------------------------------- state --

func is_enabled() -> bool:
	return bool(_get_setting(KEY_ENABLED, true))


## NOTE: never gate native-plugin calls on has_method() — Android plugin
## singletons do not report their methods via Object.has_method() (verified
## on device: provider=firebase-fcm yet has_method("has_notification_permission")
## was false). Both providers (native + mock) implement the full surface,
## so calls go direct, Poing-AdMob style.
func has_permission() -> bool:
	if provider == null:
		return false
	var granted: bool = bool(provider.call("has_notification_permission"))
	if OS.is_debug_build():
		print("[Notifications] has_permission=%s (provider=%s)" % [granted, provider_name])
	return granted


func was_asked() -> bool:
	return bool(_get_setting(KEY_ASKED, false))


func permission_state() -> String:
	return str(_get_setting(KEY_PERMISSION, "unknown"))


func subscribed_topics() -> Array[String]:
	var out: Array[String] = []
	for v in (_get_setting(KEY_TOPICS, []) as Array):
		out.append(str(v))
	return out


func is_subscribed_to(topic: String) -> bool:
	return subscribed_topics().has(topic)


func current_language() -> String:
	var l: String = str(_get_setting("language", "")).to_lower()
	if l == "":
		var loc: Node = _node("/root/LocalizationManager")
		if loc != null and loc.has_method("lang"):
			l = str(loc.call("lang")).to_lower()
	if l == "":
		l = OS.get_locale().get_slice("_", 0).to_lower()
	if not SUPPORTED_LANGUAGES.has(l):
		l = "en"
	return l


static func lang_topic(lang: String) -> String:
	var code: String = lang.to_lower()
	if not SUPPORTED_LANGUAGES.has(code):
		code = "en"
	return TOPIC_LANG_PREFIX + code


## The 4 topics every permitted, enabled device subscribes to.
func all_topics() -> Array[String]:
	return [TOPIC_ALL, TOPIC_NEW_LEVELS, TOPIC_EVENTS, lang_topic(current_language())]


# -------------------------------------------------------------------- flow --

func _onboarding_done() -> bool:
	return bool(_get_setting("onboarding_done", false))


func _auto_setup() -> void:
	if OS.is_debug_build():
		print("[Notifications] auto_setup enabled=%s onboarding_done=%s has_permission=%s asked=%s" % [
			is_enabled(), _onboarding_done(), has_permission(), was_asked()])
	if not is_enabled():
		return
	if not _onboarding_done():
		# First install: wait until onboarding completes, then ask once.
		_waiting_onboarding = true
		var sm: Node = _save()
		if sm != null and sm.has_signal("settings_changed"):
			var cb := Callable(self, "_on_settings_changed")
			if not sm.is_connected("settings_changed", cb):
				sm.connect("settings_changed", cb)
		return
	ensure_permission_and_subscribe(false)


func _on_settings_changed() -> void:
	if _waiting_onboarding and _onboarding_done():
		_waiting_onboarding = false
		_auto_setup()


## Subscribe when permission is held; otherwise ask (once, unless forced).
func ensure_permission_and_subscribe(force_request: bool) -> void:
	if not is_enabled():
		return
	if has_permission():
		# Held already (granted earlier, or Android < 13): record the truth
		# even though no dialog was shown by this build.
		_set_setting(KEY_ASKED, true)
		_set_setting(KEY_PERMISSION, "granted")
		subscribe_all_topics()
		_fetch_token()
	elif force_request or not was_asked():
		request_permission()


func request_permission() -> void:
	if provider != null:
		provider.call("request_notification_permission")


## Subscribes to every topic in all_topics() that is not already recorded.
## No-op without permission. Returns the wanted topic list.
func subscribe_all_topics() -> Array[String]:
	var want: Array[String] = all_topics()
	if not has_permission():
		return want
	var have: Array[String] = subscribed_topics()
	for topic in want:
		if not have.has(topic):
			_subscribe_topic(topic)
	return want


func _subscribe_topic(topic: String) -> void:
	_pending_topic_ops[topic] = "sub"
	if provider != null:
		provider.call("subscribe_to_topic", topic)


func _unsubscribe_topic(topic: String) -> void:
	_pending_topic_ops[topic] = "unsub"
	if provider != null:
		provider.call("unsubscribe_from_topic", topic)


func _fetch_token() -> void:
	# Always refresh: tokens rotate, and onNewToken keeps us in sync too.
	if provider != null:
		provider.call("get_token")


## Settings toggle (also used by tests). Saves the setting itself.
func set_enabled(enabled: bool) -> void:
	_set_setting(KEY_ENABLED, enabled)
	enabled_changed.emit(enabled)
	if enabled:
		if provider != null:
			provider.call("set_auto_init_enabled", true)
		ensure_permission_and_subscribe(true)
	else:
		for topic in subscribed_topics():
			_unsubscribe_topic(topic)
		if provider != null:
			provider.call("set_auto_init_enabled", false)
		_track("notifications_disabled", {"provider": provider_name})


func _on_language_changed(lang: String) -> void:
	if not is_enabled() or not has_permission():
		return
	var new_topic: String = lang_topic(lang)
	var old_topic: String = ""
	for topic in subscribed_topics():
		if topic.begins_with(TOPIC_LANG_PREFIX):
			old_topic = topic
	if old_topic == new_topic:
		return
	if old_topic != "":
		_unsubscribe_topic(old_topic)
	_subscribe_topic(new_topic)


# --------------------------------------------------------- provider signals --

func _on_permission_result(granted: bool) -> void:
	_set_setting(KEY_ASKED, true)
	_set_setting(KEY_PERMISSION, "granted" if granted else "denied")
	if granted:
		permission_granted.emit()
		_track("notifications_permission_granted", {"provider": provider_name})
		if is_enabled():
			subscribe_all_topics()
			_fetch_token()
	else:
		permission_denied.emit()
		_track("notifications_permission_denied", {"provider": provider_name})


func _on_token_received(token: String) -> void:
	if token == "":
		return
	fcm_token = token
	_set_setting(KEY_TOKEN, token)
	token_received.emit(token)


func _on_topic_result(topic: String, ok: bool, error: String) -> void:
	var op: String = str(_pending_topic_ops.get(topic, "sub"))
	_pending_topic_ops.erase(topic)
	var list: Array[String] = subscribed_topics()
	if ok and op == "sub":
		if not list.has(topic):
			list.append(topic)
			_set_setting(KEY_TOPICS, list)
		subscribed.emit(topic)
	elif ok and op == "unsub":
		if list.has(topic):
			list.erase(topic)
			_set_setting(KEY_TOPICS, list)
		unsubscribed.emit(topic)
	else:
		subscribe_failed.emit(topic, error)
		if OS.is_debug_build():
			print("[Notifications] topic %s failed op=%s err=%s" % [topic, op, error])


func _on_message_received(title: String, body: String, data_json: String) -> void:
	var data: Dictionary = {}
	if data_json != "":
		var parsed: Variant = JSON.parse_string(data_json)
		if parsed is Dictionary:
			data = parsed as Dictionary
	message_received.emit(title, body, data)
	_track("notification_received", {"title": title})


# ------------------------------------------------------------------- tests --

## Test hook (no-op when SaveManager is present): clears the in-memory
## settings fallback so standalone --script tests start from defaults.
func reset_local_state_for_tests() -> void:
	if _save() != null:
		return
	_local_settings.clear()
	_pending_topic_ops.clear()
	_waiting_onboarding = false
	fcm_token = ""
