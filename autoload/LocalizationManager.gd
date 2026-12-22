extends Node
## EN/AR string tables, language selection and RTL layout direction.

signal language_changed(lang: String)

const EN: Dictionary = {
	"play": "Play",
	"level": "Level",
	"level_num": "Level %d",
	"next": "Next",
	"retry": "Retry",
	"menu": "Menu",
	"undo": "Undo",
	"add_tube": "Add Tube",
	"clean": "Clean",
	"second_chance": "Second Chance",
	"second_chance_free": "Free Second Chance",
	"win_title": "Level Complete!",
	"fail_title": "Level Failed",
	"overflow_title": "Overflow!",
	"paused": "Paused",
	"resume": "Resume",
	"restart": "Restart",
	"settings": "Settings",
	"shop": "Shop",
	"gallery": "Gallery",
	"coins": "Coins",
	"no_ads": "Remove Ads",
	"no_ads_desc": "Play without any interstitial ads.",
	"restore": "Restore Purchases",
	"purchases_restored": "Purchases restored",
	"sound": "Sound",
	"music": "Music",
	"haptics": "Haptics",
	"reduced_motion": "Reduced Motion",
	"language": "Language",
	"skin": "Skin",
	"skin_default": "Default",
	"skin_pastel": "Pastel",
	"skin_neon": "Neon",
	"skin_crystal": "Crystal",
	"buy": "Buy",
	"owned": "Owned",
	"select": "Select",
	"selected": "Selected",
	"locked": "Locked",
	"in_progress": "In Progress",
	"completed": "Completed",
	"reset_save": "Reset Save",
	"reset_confirm": "Tap again to confirm",
	"version": "Version",
	"double_reward": "Double Reward",
	"reward_coins": "+%d",
	"sculpt_progress": "%d%%",
	"reason_ok": "All good",
	"reason_overflow": "Tube overflowed!",
	"reason_same_tube": "Source and target are the same tube",
	"reason_out_of_range": "Invalid tube",
	"reason_source_empty": "Source tube is empty",
	"reason_source_locked": "Source tube is locked",
	"reason_target_locked": "Target tube is locked",
	"reason_color_mismatch": "Colors do not match",
	"toast_empty_tube": "That tube is empty",
	"toast_nothing_undo": "Nothing to undo",
	"toast_no_spill": "No spill here",
	"toast_tube_full": "Tube is full",
	"second_chance_done": "Second chance used",
	"app_subtitle": "Pour colors, complete the sculpt!",
	"close": "Close",
	"back": "Back",
	"level_complete": "Level Complete",
	"sculpt_complete": "Sculpt Complete!",
	"continue_": "Continue",
	"sculpt_of": "Sculpt %s",
	"sculpt_mug": "Mug",
	"sculpt_rocket": "Rocket",
	"sculpt_flower": "Flower",
	"sculpt_cat": "Cat",
	"rotate": "Rotate",
	"active": "Active",
	"tap_to_view": "Tap to view",
	"how_to_play": "How to Play",
}

const AR: Dictionary = {
	"play": "العب",
	"level": "المستوى",
	"level_num": "المستوى %d",
	"next": "التالي",
	"retry": "إعادة المحاولة",
	"menu": "القائمة",
	"undo": "تراجع",
	"add_tube": "أضف أنبوبًا",
	"clean": "تنظيف",
	"second_chance": "فرصة ثانية",
	"second_chance_free": "فرصة ثانية مجانية",
	"win_title": "أكملت المستوى!",
	"fail_title": "فشل المستوى",
	"overflow_title": "فيضان!",
	"paused": "إيقاف مؤقت",
	"resume": "استئناف",
	"restart": "إعادة البدء",
	"settings": "الإعدادات",
	"shop": "المتجر",
	"gallery": "المعرض",
	"coins": "العملات",
	"no_ads": "إزالة الإعلانات",
	"no_ads_desc": "العب دون أي إعلانات بينية.",
	"restore": "استعادة المشتريات",
	"purchases_restored": "تمت استعادة المشتريات",
	"sound": "الصوت",
	"music": "الموسيقى",
	"haptics": "الاهتزاز",
	"reduced_motion": "تقليل الحركة",
	"language": "اللغة",
	"skin": "المظهر",
	"skin_default": "الافتراضي",
	"skin_pastel": "الباستيل",
	"skin_neon": "النيون",
	"skin_crystal": "الكريستال",
	"buy": "شراء",
	"owned": "مملوك",
	"select": "اختيار",
	"selected": "محدد",
	"locked": "مقفل",
	"in_progress": "قيد التقدم",
	"completed": "مكتمل",
	"reset_save": "مسح التقدم المحفوظ",
	"reset_confirm": "انقر مرة أخرى للتأكيد",
	"version": "الإصدار",
	"double_reward": "مكافأة مضاعفة",
	"reward_coins": "+%d",
	"sculpt_progress": "%d%%",
	"reason_ok": "كل شيء على ما يرام",
	"reason_overflow": "فاض الأنبوب!",
	"reason_same_tube": "المصدر والهدف الأنبوب نفسه",
	"reason_out_of_range": "أنبوب غير صالح",
	"reason_source_empty": "الأنبوب المصدر فارغ",
	"reason_source_locked": "الأنبوب المصدر مقفل",
	"reason_target_locked": "الأنبوب الهدف مقفل",
	"reason_color_mismatch": "لا تتطابق الألوان",
	"toast_empty_tube": "ذلك الأنبوب فارغ",
	"toast_nothing_undo": "لا يوجد ما يمكن التراجع عنه",
	"toast_no_spill": "لا يوجد انسكاب هنا",
	"toast_tube_full": "الأنبوب ممتلئ",
	"second_chance_done": "تم استخدام الفرصة الثانية",
	"app_subtitle": "اسكب الألوان لإكمال المجسّم!",
	"close": "إغلاق",
	"back": "رجوع",
	"level_complete": "اكتمل المستوى",
	"sculpt_complete": "اكتمل المجسّم!",
	"continue_": "متابعة",
	"sculpt_of": "المجسّم %s",
	"sculpt_mug": "الكوب",
	"sculpt_rocket": "الصاروخ",
	"sculpt_flower": "الزهرة",
	"sculpt_cat": "القطة",
	"rotate": "تدوير",
	"active": "نشط",
	"tap_to_view": "انقر للعرض",
	"how_to_play": "طريقة اللعب",
}

var _lang: String = "en"


func _ready() -> void:
	var saved: String = ""
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		saved = str(sm.call("get_setting", "language", ""))
	if saved == "ar" or saved == "en":
		_lang = saved
	elif OS.get_locale().begins_with("ar"):
		_lang = "ar"
	else:
		_lang = "en"


func lang() -> String:
	return _lang


func is_rtl() -> bool:
	return _lang == "ar"


func t(key: String) -> String:
	var dict: Dictionary = AR if _lang == "ar" else EN
	if dict.has(key):
		return str(dict[key])
	if EN.has(key):
		return str(EN[key])
	return key


func set_language(l: String) -> void:
	_lang = "ar" if l == "ar" else "en"
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "language", _lang)
	language_changed.emit(_lang)


func apply_direction(root: Control) -> void:
	_apply(root)


func _apply(node: Node) -> void:
	if node.has_meta("no_rtl"):
		return
	if node is Control:
		var c: Control = node as Control
		c.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_rtl() else Control.LAYOUT_DIRECTION_LTR
	for child in node.get_children():
		_apply(child)
