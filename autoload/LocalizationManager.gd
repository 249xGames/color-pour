extends Node
## EN/AR string tables, language selection and RTL layout direction.

signal language_changed(lang: String)

const EN: Dictionary = {
	"play": "Play",
	"level": "Level",
	"level_num": "Level %d",
	"endless_toast": "Endless rounds: every level from here is generated for you.",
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
	"purchase_failed": "Purchase failed. Please try again.",
	"sound": "Sound",
	"music": "Music",
	"haptics": "Haptics",
	"reduced_motion": "Reduced Motion",
	"notifications": "Notifications",
	"notifications_desc": "New levels, events and offers",
	"language": "Language",
	"skin": "Skin",
	"tube_theme": "Tube",
	"theme_classic": "Classic",
	"theme_lab": "Lab tube",
	"theme_round": "Round jar",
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
	"toast_tube_used": "Tube already added this level",
	"toast_not_now": "Not right now",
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
	"studio_desc": "249X Games is the game studio of SmartTeam — one team crafting light, fast mobile and PC games players love on the go. Visit us:",
	"studio_bio": "SmartTeam is a software company founded in Khartoum in 2015, working today across Saudi Arabia and the UAE. We build the business systems, mobile apps and financial platforms companies rely on every day. 249X Games is our game studio — the same team turning small, delightful ideas into polished games: brain puzzles, chess, merge-and-casual titles and reflex arcade, with six games already on Google Play and bigger adventures in development. Color Pour is our latest little joy — pour the colors, grow the sculpt.",
	"studio_since": "Since 2015",
	"studio_games": "6 games on Google Play",
	"studio_games_title": "Our Games",
	"studio_team_line": "249X Games — our game studio",
	"choose_language": "Choose your language",
	"recommended": "Recommended",
	"choose_age": "How old are you?",
	"age_placeholder": "Age",
	"age_invalid": "Please enter an age between 3 and 120",
	"buy_coins": "Buy · %d",
	"not_enough_coins": "Not enough coins",
	"tut_welcome_t": "Welcome!",
	"tut_welcome": "I'm Dotty! Let's learn to pour colors and build beautiful sculpts.",
	"tut_select_t": "Pick a tube",
	"tut_select": "Tap a tube to select it. Watch it lift up!",
	"tut_pour_t": "Now pour!",
	"tut_pour": "Tap the highlighted tube to pour the top color onto a matching one.",
	"tut_rule_t": "Match the colors",
	"tut_rule": "Colors never mix: you can only pour onto the same color (or an empty tube).",
	"tut_goal_t": "Your goal",
	"tut_goal": "Sort every tube into a single pure color to finish the level and grow your sculpt.",
	"tut_boost_t": "Boosters",
	"tut_boost": "Undo, +Tube and Clean help when you're stuck — refill with coins or ads.",
	"tut_overflow_t": "Careful: overflow!",
	"tut_overflow": "Pouring onto a full matching tube spills over your tolerance. Too much spill fails the level — use Clean or a second chance!",
	"tut_finish_t": "You're ready!",
	"tut_finish": "That's it — enjoy pouring!",
	"skip_tour": "Skip tour",
}

const AR: Dictionary = {
	"play": "العب",
	"level": "المستوى",
	"level_num": "المستوى %d",
	"endless_toast": "جولات لا نهائية: كل مرحلة من هنا تُبنى لك تلقائيًا.",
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
	"purchase_failed": "فشلت عملية الشراء. حاول مرة أخرى.",
	"sound": "الصوت",
	"music": "الموسيقى",
	"haptics": "الاهتزاز",
	"reduced_motion": "تقليل الحركة",
	"notifications": "الإشعارات",
	"notifications_desc": "مستويات جديدة وفعاليات وعروض",
	"language": "اللغة",
	"skin": "المظهر",
	"tube_theme": "شكل الأنبوبة",
	"theme_classic": "كلاسيكي",
	"theme_lab": "أنبوبة معمل",
	"theme_round": "برطمان دائري",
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
	"toast_tube_used": "أضفت أنبوبًا في هذه المرحلة بالفعل",
	"toast_not_now": "ليس الآن",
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
	"studio_desc": "\u200f249X Games هو استوديو الألعاب التابع لشركة SmartTeam — فريقٌ واحد يصنع ألعاب جوال وكمبيوتر خفيفة وسريعة يحبها اللاعبون أينما كانوا. زورونا:",
	"studio_bio": "سمارت تيم شركة برمجيات تأسست في الخرطوم عام 2015، وتعمل اليوم في السعودية والإمارات. نبني أنظمة الأعمال وتطبيقات الجوال والمنصات المالية التي تعتمد عليها الشركات كل يوم. أما 249X Games فهو استوديو الألعاب لدينا — الفريق نفسه يحوّل الأفكار الصغيرة الممتعة إلى ألعاب مصقولة: ألغاز ذهنية وشطرنج ودمج وكاجوال وأركيد سرعة، بست ألعاب منشورة على Google Play ومشاريع أكبر قيد التطوير. ولعبة Color Pour هي فرحتنا الصغيرة الأحدث — اسكب الألوان وابنِ المجسّم.",
	"studio_since": "منذ 2015",
	"studio_games": "6 ألعاب على Google Play",
	"studio_games_title": "ألعابنا",
	"studio_team_line": "\u200f249X Games — استوديو الألعاب لدينا",
	"choose_language": "اختر لغتك",
	"recommended": "موصى به",
	"choose_age": "كم عمرك؟",
	"age_placeholder": "العمر",
	"age_invalid": "يرجى إدخال عمر بين 3 و120",
	"buy_coins": "شراء · %d",
	"not_enough_coins": "لا توجد عملات كافية",
	"tut_welcome_t": "مرحبًا!",
	"tut_welcome": "أنا نقطتي! هيا نتعلم سكب الألوان وبناء مجسّمات جميلة.",
	"tut_select_t": "اختر أنبوبًا",
	"tut_select": "المس أي أنبوب لاختياره — شاهد كيف يرتفع!",
	"tut_pour_t": "الآن اسكب!",
	"tut_pour": "المس الأنبوب المظلل لسكب اللون العلوي فوق لون مطابق.",
	"tut_rule_t": "طابِق الألوان",
	"tut_rule": "الألوان لا تمتزج أبدًا: لا يمكنك السكب إلا فوق لون مطابق (أو أنبوب فارغ).",
	"tut_goal_t": "هدفك",
	"tut_goal": "رتّب كل أنبوب بلون نقي واحد لإنهاء المرحلة وتنمية مجسّمك.",
	"tut_boost_t": "المعززات",
	"tut_boost": "التراجع وإضافة أنبوب وتنظيف تساعدك عند التعطل — أعد شحنها بالعملات أو الإعلانات.",
	"tut_overflow_t": "انتبه: الفيض!",
	"tut_overflow": "السكب في أنبوب ممتلئ مطابق يفيض فوق حد التحمل، والفيض الزائد يُفشل المرحلة — استخدم التنظيف أو الفرصة الثانية!",
	"tut_finish_t": "جاهز!",
	"tut_finish": "هذا كل شيء — استمتع بالسكب!",
	"skip_tour": "تخطي الجولة",
}

var _lang: String = "en"
var _es: Dictionary = LocES.STRINGS
var _zh: Dictionary = LocZH.STRINGS
var _hi: Dictionary = LocHI.STRINGS

const SUPPORTED: Array[String] = ["ar", "en", "es", "zh", "hi"]


func _ready() -> void:
	var saved: String = ""
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("get_setting"):
		saved = str(sm.call("get_setting", "language", ""))
	if SUPPORTED.has(saved):
		_lang = saved
	else:
		_lang = "en"
		for code_v in SUPPORTED:
			if OS.get_locale().begins_with(code_v):
				_lang = code_v
				break


func lang() -> String:
	return _lang


func is_rtl() -> bool:
	return _lang == "ar"


func t(key: String) -> String:
	var dict: Dictionary = EN
	match _lang:
		"ar":
			dict = AR
		"es":
			dict = _es
		"zh":
			dict = _zh
		"hi":
			dict = _hi
	if dict.has(key):
		return str(dict[key])
	if EN.has(key):
		return str(EN[key])
	return key


func set_language(l: String) -> void:
	_lang = l if SUPPORTED.has(l) else "en"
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
