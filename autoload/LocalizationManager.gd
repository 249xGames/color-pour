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
	"locked_hint": "Complete the previous chapter to unlock",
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
	"sculpt_mug_story": "Warm steam, first sips, and a mug that finally feels like home.",
	"sculpt_rocket_story": "Somewhere past the clouds, a little rocket waits for its first launch.",
	"sculpt_flower_story": "Every petal you pour is a reason for spring to stay.",
	"sculpt_cat_story": "Nine lives, one favorite windowsill.",
	"chapter_num": "Chapter %d",
	"companion_idle": "Let's make something beautiful.",
	"companion_pour": "Nice pour!",
	"companion_spill": "Careful... it's bubbling over!",
	"companion_burst": "Look at it sparkle!",
	"companion_win": "We did it!",
	"rotate": "Rotate",
	"active": "Active",
	"tap_to_view": "Tap to view",
	"how_to_play": "How to Play",
	"sculpt_crown": "Crown",
	"sculpt_cake": "Cake",
	"sculpt_crown_story": "Heavy is the head that pours every color in its rightful place.",
	"sculpt_cake_story": "One more layer, one more reason to celebrate.",
	"studio_title": "Studio",
	"studio_desc": "Color Pour is crafted by 249X Games and Smart — two studios, one love for juicy color puzzles. Visit us:",
	"choose_language": "Choose your language",
	"recommended": "Recommended",
	"choose_age": "How old are you?",
	"age_placeholder": "Age",
	"age_invalid": "Please enter an age between 3 and 120",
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
	"locked_hint": "أكمل الفصل السابق للفتح",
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
	"sculpt_mug_story": "بخار دافئ، رشفات أولى، وكوب يشبه البيت أخيرًا.",
	"sculpt_rocket_story": "في مكان ما فوق السحاب، ينتظر صاروخ صغير إطلاقه الأول.",
	"sculpt_flower_story": "كل بتلة تسكبها سببٌ لربيعٍ لا يرحل.",
	"sculpt_cat_story": "تسعة أرواح، ومكانها المفضل على حافة النافذة.",
	"chapter_num": "الفصل %d",
	"companion_idle": "لنصنع شيئًا جميلًا.",
	"companion_pour": "سكبة رائعة!",
	"companion_spill": "انتبه... إنه يفيض!",
	"companion_burst": "انظر إلى اللمعان!",
	"companion_win": "فعلناها!",
	"rotate": "تدوير",
	"active": "نشط",
	"tap_to_view": "انقر للعرض",
	"how_to_play": "طريقة اللعب",
	"sculpt_crown": "التاج",
	"sculpt_cake": "الكعكة",
	"sculpt_crown_story": "ثقيلٌ هو الرأس الذي يسكب كل لونٍ في مكانه الصحيح.",
	"sculpt_cake_story": "طبقة أخرى، وسببٌ آخر للاحتفال.",
	"studio_title": "الاستوديو",
	"studio_desc": "لعبة Color Pour من إنتاج 249X Games وSmart — فريقان وشغفٌ واحد بألغاز الألوان الممتعة. زورونا:",
	"choose_language": "اختر لغتك",
	"recommended": "موصى به",
	"choose_age": "كم عمرك؟",
	"age_placeholder": "العمر",
	"age_invalid": "يرجى إدخال عمر بين 3 و120",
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
