extends Control
## Level screen: board layout, pour/boosters flow, win/fail modals. No class_name.

signal exit_requested
signal level_completed(level_id: int)

const WIN_SCENE: String = "res://scenes/ui/win_modal.tscn"
const FAIL_SCENE: String = "res://scenes/ui/fail_modal.tscn"
## Hard cap for booster-added tubes: keeps the grid within 3 layout rows.
const MAX_TUBES: int = 12

var board: BoardState = null
var level_data: Dictionary = {}
var selected: int = -1
var busy: bool = false
var charges: Dictionary = {"undo": 3, "tube": 1, "clean": 1}
var temp_tubes_used: int = 0
var win_handled: bool = false
var current_level_id: int = 0
var skin: String = "default"

var _paused_flag: bool = false
var _level_gen: int = 0
var _initial_tube_count: int = 0
var _nav_busy: bool = false
var _double_busy: bool = false
var _double_granted: bool = false
var _last_reward: int = 0
var _last_sculpt_id: String = ""
var _last_progress: float = 0.0
var _last_fail_reason: String = "overflow"
var _toast_tween: Tween = null

var _level_label: Label = null
var _coins_label: Label = null
var _coins_pill: PanelContainer = null
var _sculpt_bar: ProgressBar = null
var _sculpt_label: Label = null
var _toast_label: Label = null
var _placeholder_label: Label = null
var _board_host: Control = null
var _pause_btn: Button = null
var _undo_btn: Button = null
var _tube_btn: Button = null
var _clean_btn: Button = null
var _booster_buttons: Dictionary = {}
var _stream: PourStream = null
var _companion: Companion = null
var _tutorial: TutorialTour = null
var _pause_panel: PanelContainer = null
var _preview_host: CenterContainer = null
var _preview: SculptPreview = null
var _pause_overlay: CenterContainer = null
var _resume_btn: Button = null
var _restart_btn: Button = null
var _pause_menu_btn: Button = null
var _modal_host: Control = null
var _tube_nodes: Array[TubeNode] = []

var _win_modal: Control = null
var _fail_modal: Control = null
var _fallback_win: CenterContainer = null
var _fallback_win_reward: Label = null
var _fallback_win_progress: Label = null
var _fallback_win_double_btn: Button = null
var _fallback_fail: CenterContainer = null
var _fallback_fail_reason: Label = null
var _fallback_second_btn: Button = null


func _ready() -> void:
	_build_ui()
	_connect_autoload_signals()
	_board_host.resized.connect(Callable(self, "_layout_tubes"))
	_refresh_texts()
	_refresh_hud()


# ---------------------------------------------------------------- UI building

func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	# Top bar.
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	vbox.add_child(top_bar)

	_pause_btn = UITheme.small_button("☰")
	_pause_btn.custom_minimum_size = Vector2(56.0, 56.0)
	_pause_btn.add_theme_font_size_override("font_size", 26)
	_pause_btn.pressed.connect(Callable(self, "_show_pause"))
	top_bar.add_child(_pause_btn)

	_level_label = UITheme.title_label("Color Pour")
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(_level_label)

	_coins_pill = UITheme.coins_pill("● 0")
	_coins_pill.custom_minimum_size = Vector2(118.0, 48.0)
	top_bar.add_child(_coins_pill)

	# Sculpt progress row below the top bar (keeps the top bar to 3 elements).
	var sculpt_row: HBoxContainer = HBoxContainer.new()
	sculpt_row.add_theme_constant_override("separation", 10)
	vbox.add_child(sculpt_row)
	_sculpt_label = UITheme.label("0%", 16, Color(0.25, 0.27, 0.35))
	_sculpt_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sculpt_row.add_child(_sculpt_label)
	_sculpt_bar = ProgressBar.new()
	_sculpt_bar.min_value = 0.0
	_sculpt_bar.max_value = 100.0
	_sculpt_bar.value = 0.0
	_sculpt_bar.show_percentage = false
	_sculpt_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_sculpt_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sculpt_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sculpt_bar.add_theme_stylebox_override("background", UITheme.flat_style(Color(0.82, 0.85, 0.91), 6))
	_sculpt_bar.add_theme_stylebox_override("fill", UITheme.flat_style(PourColorPalette.color_of("berry"), 6))
	sculpt_row.add_child(_sculpt_bar)

	# Board host (never mirrored: Localization apply must skip it).
	_board_host = Control.new()
	_board_host.name = "BoardHost"
	_board_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_host.set_meta("no_rtl", true)
	vbox.add_child(_board_host)

	_placeholder_label = UITheme.title_label("Color Pour")
	_placeholder_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_placeholder_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placeholder_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_placeholder_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board_host.add_child(_placeholder_label)

	# Toast.
	_toast_label = UITheme.label("", 16, Color(0.30, 0.24, 0.45))
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_label.custom_minimum_size = Vector2(0.0, 36.0)
	_toast_label.modulate.a = 0.0
	vbox.add_child(_toast_label)

	# Booster bar: three equal-width chips (width stable as charges change).
	var booster_bar: HBoxContainer = HBoxContainer.new()
	booster_bar.add_theme_constant_override("separation", 12)
	vbox.add_child(booster_bar)
	_undo_btn = UITheme.chip_button("Undo")
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.pressed.connect(Callable(self, "_on_undo_pressed"))
	booster_bar.add_child(_undo_btn)
	_tube_btn = UITheme.chip_button("+ Tube")
	_tube_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tube_btn.pressed.connect(Callable(self, "_on_tube_booster_pressed"))
	booster_bar.add_child(_tube_btn)
	_clean_btn = UITheme.chip_button("Clean")
	_clean_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clean_btn.pressed.connect(Callable(self, "_on_clean_pressed"))
	booster_bar.add_child(_clean_btn)
	_booster_buttons = {"undo": _undo_btn, "tube": _tube_btn, "clean": _clean_btn}

	# Full-rect overlays, in draw order.
	_stream = PourStream.new()
	_stream.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_stream)
	_companion = Companion.new()
	_companion.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_companion.offset_left = 6.0
	_companion.offset_top = -262.0
	_companion.offset_right = 156.0
	_companion.offset_bottom = -92.0
	add_child(_companion)
	_tutorial = TutorialTour.new()
	_tutorial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tutorial.visible = false
	add_child(_tutorial)

	_preview_host = CenterContainer.new()
	_preview_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_host.visible = false
	add_child(_preview_host)

	_build_pause_overlay()

	_modal_host = Control.new()
	_modal_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_host)


func _make_center_panel() -> Dictionary:
	var root: CenterContainer = CenterContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(500.0, 0.0)
	panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.99, 0.99, 1.0, 0.97), 24))
	root.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)
	return {"root": root, "vbox": vbox, "panel": panel}


func _build_pause_overlay() -> void:
	var parts: Dictionary = _make_center_panel()
	_pause_overlay = parts["root"] as CenterContainer
	_pause_panel = parts.get("panel") as PanelContainer
	var vbox: VBoxContainer = parts["vbox"] as VBoxContainer
	add_child(_pause_overlay)
	var title: Label = UITheme.title_label(_loc_or("paused", "Paused"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	_resume_btn = UITheme.primary_button(_loc_or("resume", "Resume"))
	_resume_btn.pressed.connect(Callable(self, "_hide_pause"))
	vbox.add_child(_resume_btn)
	_restart_btn = UITheme.secondary_button(_loc_or("restart", "Restart"))
	_restart_btn.pressed.connect(Callable(self, "_on_pause_restart"))
	vbox.add_child(_restart_btn)
	_pause_menu_btn = UITheme.ghost_button(_loc_or("menu", "Menu"))
	_pause_menu_btn.pressed.connect(Callable(self, "_on_pause_menu"))
	vbox.add_child(_pause_menu_btn)


func _connect_companion_signals() -> void:
	if EventBus.has_signal("pour_started"):
		var cbp: Callable = Callable(self, "_companion_pour")
		if not EventBus.is_connected("pour_started", cbp):
			EventBus.connect("pour_started", cbp)
	if EventBus.has_signal("spill_warning"):
		var cbw: Callable = Callable(self, "_companion_spill_warn")
		if not EventBus.is_connected("spill_warning", cbw):
			EventBus.connect("spill_warning", cbw)
	if EventBus.has_signal("spilled"):
		var cbs: Callable = Callable(self, "_companion_spilled")
		if not EventBus.is_connected("spilled", cbs):
			EventBus.connect("spilled", cbs)
	if EventBus.has_signal("sculpt_burst"):
		var cbb: Callable = Callable(self, "_companion_burst")
		if not EventBus.is_connected("sculpt_burst", cbb):
			EventBus.connect("sculpt_burst", cbb)
	if EventBus.has_signal("level_won"):
		var cbwin: Callable = Callable(self, "_companion_win")
		if not EventBus.is_connected("level_won", cbwin):
			EventBus.connect("level_won", cbwin)


func _companion_react(kind: String) -> void:
	if _companion != null:
		_companion.react(kind)


func _companion_pour(_src: int, _dest: int) -> void:
	_companion_react("pour")


func _companion_spill_warn(_tube: int) -> void:
	_companion_react("spill")


func _companion_spilled(_level: int, _tube: int) -> void:
	_companion_react("spill")


func _companion_burst(_sculpt_id: String) -> void:
	_companion_react("burst")


func _companion_win(_level: int) -> void:
	_companion_react("win")


func _connect_autoload_signals() -> void:
	if LocalizationManager.has_signal("language_changed"):
		var cb: Callable = Callable(self, "_on_language_changed")
		if not LocalizationManager.is_connected("language_changed", cb):
			LocalizationManager.connect("language_changed", cb)
	if EventBus.has_signal("save_changed"):
		var cb2: Callable = Callable(self, "_on_save_changed")
		if not EventBus.is_connected("save_changed", cb2):
			EventBus.connect("save_changed", cb2)
	if SaveManager.has_signal("save_changed"):
		var cb3: Callable = Callable(self, "_on_save_changed")
		if not SaveManager.is_connected("save_changed", cb3):
			SaveManager.connect("save_changed", cb3)
	if EventBus.has_signal("settings_changed"):
		var cb4: Callable = Callable(self, "_on_settings_changed")
		if not EventBus.is_connected("settings_changed", cb4):
			EventBus.connect("settings_changed", cb4)
	if SaveManager.has_signal("settings_changed"):
		var cb5: Callable = Callable(self, "_on_settings_changed")
		if not SaveManager.is_connected("settings_changed", cb5):
			SaveManager.connect("settings_changed", cb5)
	_connect_companion_signals()


# ---------------------------------------------------------------- level flow

func start_level(level_id: int) -> void:
	var data: Dictionary = LevelLoader.load_level(level_id)
	if data.is_empty():
		_toast(_loc_or("toast_no_level", "Level not found"))
		return
	level_data = data
	board = BoardState.from_level(data)
	if board == null:
		_toast(_loc_or("toast_no_level", "Level not found"))
		return
	_level_gen += 1
	current_level_id = level_id
	charges = {"undo": 3, "tube": 1, "clean": 1}
	temp_tubes_used = 0
	selected = -1
	busy = false
	win_handled = false
	_nav_busy = false
	_double_busy = false
	_double_granted = false
	_paused_flag = false
	_initial_tube_count = board.tubes.size()
	skin = str(SaveManager.get_setting("skin", "default"))
	if _companion != null:
		_companion.set_skin(skin)
	if _placeholder_label != null:
		_placeholder_label.visible = false
	_hide_pause()
	_hide_modals()
	_clear_preview()
	_rebuild_tube_nodes()
	EventBus.track("level_start", {"level": level_id})
	AudioManager.play_pop()
	_layout_tubes()
	for i in _tube_nodes.size():
		var n: TubeNode = _tube_nodes[i] as TubeNode
		if is_instance_valid(n):
			n.intro_drop(float(i) * 0.06)
	if _tutorial != null and level_id == 1 and not bool(SaveManager.get_setting("tutorial_done", false)):
		_tutorial.start_tour(self)
	if level_id == LevelLoader.last_authored_id() + 1:
		# First generated level: tell the player the run continues for good.
		_toast(_loc_or("endless_toast", "Endless rounds: every level from here is generated for you."))
	_refresh_texts()
	_refresh_hud()


func _rebuild_tube_nodes() -> void:
	# Free old nodes immediately (not queue_free): deferred freeing left
	# dying tubes drawn over the new ones for a frame, and any caller that
	# forgot to re-layout showed new nodes stacked at (0,0) — see _do_undo.
	for child in _board_host.get_children():
		if child is TubeNode:
			_board_host.remove_child(child)
			child.free()
	_tube_nodes.clear()
	if board == null:
		return
	for i in board.tubes.size():
		var node: TubeNode = _make_tube_node(i)
		_tube_nodes.append(node)
		_sync_node(node, i)
	if _placeholder_label != null:
		_placeholder_label.visible = false
	# Every rebuild must end laid out (callers previously had to remember;
	# _do_undo forgot, leaving all tubes at (0,0) sized 90x260). If the
	# host has no size yet, the resized signal re-runs this when it does.
	_layout_tubes()


func _make_tube_node(i: int) -> TubeNode:
	var t: TubeState = board.tubes[i] as TubeState
	var node: TubeNode = TubeNode.new()
	_board_host.add_child(node)
	node.setup(t.id, i, board.capacity, skin)
	node.tapped.connect(Callable(self, "_on_tube_tapped"))
	return node


func _sync_node(node: TubeNode, i: int) -> void:
	if board == null or i < 0 or i >= board.tubes.size():
		return
	node.skin = skin
	node.refresh_from_state(board.tubes[i] as TubeState, _locked_for(i))
	node.set_selected(i == selected)


func _locked_for(i: int) -> bool:
	if board == null or i < 0 or i >= board.tubes.size():
		return false
	var t: TubeState = board.tubes[i] as TubeState
	if t.lock.is_empty():
		return false
	return not PourRules.lock_satisfied(board.tubes, i)


func _update_all_locks() -> void:
	for i in _tube_nodes.size():
		var node: TubeNode = _tube_nodes[i]
		if is_instance_valid(node):
			node.is_locked_now = _locked_for(i)
			node.queue_redraw()


func _refresh_tube(i: int) -> void:
	var node: TubeNode = _tube_node_at(i)
	if node != null:
		_sync_node(node, i)


func _refresh_all_tubes() -> void:
	for i in _tube_nodes.size():
		_refresh_tube(i)


func _tube_node_at(i: int) -> TubeNode:
	if i < 0 or i >= _tube_nodes.size():
		return null
	var node: TubeNode = _tube_nodes[i]
	return node if is_instance_valid(node) else null


func _layout_tubes() -> void:
	if _board_host == null or _tube_nodes.is_empty():
		return
	var area: Vector2 = _board_host.size
	if area.x < 10.0 or area.y < 10.0:
		return
	var n: int = _tube_nodes.size()
	var per_row: int = 4 if n > 4 else maxi(1, n)
	var rows: int = int(ceil(float(n) / float(per_row)))
	var gap_x: float = 24.0
	var gap_y: float = 28.0
	# Fit-to-host sizing only: no forced minimum tube size. The old
	# clampf(..., 62/240 floors) forced tubes larger than their cell on
	# short/narrow hosts (split-screen), spilling the last row over the
	# HUD. The grid must always fit inside the board area.
	var cell_w: float = maxf(10.0, (area.x - gap_x * float(per_row - 1) - 24.0) / float(per_row))
	var cell_h: float = maxf(10.0, (area.y - gap_y * float(maxi(0, rows - 1)) - 16.0) / float(rows))
	var tube_w: float = minf(180.0, cell_w)
	var tube_h: float = minf(tube_w * 2.55, cell_h)
	var grid_h: float = float(rows) * tube_h + float(rows - 1) * gap_y
	var start_y: float = maxf(0.0, (area.y - grid_h) * 0.5)
	for i in n:
		var node: TubeNode = _tube_nodes[i]
		if not is_instance_valid(node):
			continue
		node.cancel_position_tweens()
		var col: int = i % per_row
		var row: int = i / per_row
		var row_n: int = per_row if row < rows - 1 else n - (rows - 1) * per_row
		var row_w: float = float(row_n) * tube_w + float(row_n - 1) * gap_x
		var row_x: float = maxf(0.0, (area.x - row_w) * 0.5)
		node.position = Vector2(row_x + float(col) * (tube_w + gap_x), start_y + float(row) * (tube_h + gap_y))
		# Minimum size first: setting size before lowering the minimum clamps
		# to the old height when rows increase (tubes overlap the new row).
		node.custom_minimum_size = Vector2(tube_w, tube_h)
		node.size = Vector2(tube_w, tube_h)


# ---------------------------------------------------------------- input / pour

func _on_tube_tapped(i: int) -> void:
	if _tutorial != null and _tutorial.is_active() and _tutorial.handle_board_tap(i):
		return
	if busy or _paused_flag or win_handled or board == null or board.failed:
		return
	if i < 0 or i >= board.tubes.size():
		return
	_haptic(10)
	if selected == -1:
		var t: TubeState = board.tubes[i] as TubeState
		if t.is_empty():
			_toast(_loc("toast_empty_tube"))
			AudioManager.play_error()
			return
		if not PourRules.can_use_as_source(board.tubes, i):
			_toast(_loc("reason_" + _source_block_reason(i)))
			_shake_tube(i)
			AudioManager.play_error()
			return
		selected = i
		_sync_selection_visuals()
		AudioManager.play_click()
	elif selected == i:
		selected = -1
		_sync_selection_visuals()
		AudioManager.play_click()
	else:
		_attempt_pour(selected, i)


func _source_block_reason(i: int) -> String:
	var t: TubeState = board.tubes[i] as TubeState
	if not t.lock.is_empty() and not PourRules.lock_satisfied(board.tubes, i):
		return "source_locked"
	return "color_mismatch"


func _attempt_pour(src: int, dest: int) -> void:
	if busy or board == null or board.failed:
		return
	busy = true
	AdsManager.block_interstitial = true
	var gen: int = _level_gen
	var res: Dictionary = board.pour(src, dest)
	if not bool(res.get("ok", false)):
		var reason: String = str(res.get("reason", "color_mismatch"))
		_shake_tube(dest)
		AudioManager.play_error()
		_toast(_loc_or("reason_" + reason, _loc("reason_overflow")))
		# A wrong target is not a wrong source: keep the pour source selected so
		# the player can pick another tube instead of tapping it again. Only
		# drop the selection when the source itself cannot pour.
		if reason != "color_mismatch" and reason != "target_locked":
			selected = -1
			_sync_selection_visuals()
		AdsManager.block_interstitial = false
		return
	var amount: int = int(res.get("amount", 0))
	var overflow_flag: bool = bool(res.get("overflow", false))
	var failed_flag: bool = bool(res.get("failed", false)) or board.failed
	SaveManager.record_pour()
	EventBus.track("pour_executed", {
		"src": src, "dest": dest, "amount": amount, "overflow": overflow_flag
	})
	EventBus.track("pour_started", {"src": src, "dest": dest})
	var color_id: String = ""
	if dest >= 0 and dest < board.tubes.size():
		color_id = (board.tubes[dest] as TubeState).top_color()
	if color_id.is_empty() and src >= 0 and src < board.tubes.size():
		color_id = (board.tubes[src] as TubeState).top_color()

	var src_node: TubeNode = _tube_node_at(src)
	var dest_node: TubeNode = _tube_node_at(dest)
	var dest_top_local: Vector2 = Vector2.ZERO
	if src_node != null and dest_node != null and not color_id.is_empty():
		dest_node.set_selected(false)
		dest_top_local = _global_to_local(_top_global(dest_node))
		await _play_pour_animation(src_node, dest_node, color_id, amount, gen)
		if gen != _level_gen:
			return
	elif overflow_flag and dest_node != null:
		dest_top_local = _global_to_local(_top_global(dest_node))

	selected = -1
	_refresh_tube(src)
	_refresh_tube(dest)
	_update_all_locks()
	if dest_node != null and is_instance_valid(dest_node):
		dest_node.bounce()
	if overflow_flag:
		if not failed_flag:
			EventBus.track("spill_warning", {"tube": dest})
		DropParticle.burst(self, dest_top_local, Color(1.0, 0.45, 0.15), 12)
		AudioManager.play_pop()
	elif dest >= 0 and dest < board.tubes.size():
		var dtube: TubeState = board.tubes[dest] as TubeState
		if dtube.is_pure() and dtube.size() == board.capacity:
			DropParticle.burst(self, dest_top_local, PourColorPalette.color_of(color_id, skin), 8)
	_haptic(18)
	selected = -1
	_sync_selection_visuals()
	busy = false
	AdsManager.block_interstitial = false
	_refresh_hud()
	_refresh_booster_texts()
	if failed_flag or board.failed:
		AudioManager.play_fail()
		SaveManager.record_fail()
		EventBus.track("spill_triggered", {"level": current_level_id, "tube": dest})
		_show_fail(str(res.get("reason", "overflow")))
	elif board.is_won() and not win_handled:
		_on_win()


## The pour: the source tube lifts out of its cell, crosses above the board to
## the target's column, comes down to the target's mouth, tips its mouth toward
## it, pours, rights itself and settles back into its own cell. The lift and the
## descent are clamped to the board's own glass where it can be, the tube always
## lands on its exact cell, and the stream runs from the tilted lip down into the
## mouth. The board has already applied the move, so this is decoration: every
## await re-checks the level generation and the node, the display is resynced
## from the board afterwards, and `busy` spans the whole animation so a fast
## second tap cannot double-apply.
func _play_pour_animation(src_node: TubeNode, dest_node: TubeNode, color_id: String, amount: int, gen: int) -> void:
	var reduced: bool = _reduced()
	var size: Vector2 = src_node.size
	var cell: Vector2 = src_node.position
	var dest_cell: Vector2 = dest_node.position
	var mouth: Vector2 = _host_local(_top_global(dest_node))
	var tilt: float = 0.16
	var tilt_time: float = 0.12
	var stream_time: float = 0.28
	var dir: float = signf(dest_cell.x - cell.x)
	if is_zero_approx(dir):
		dir = 1.0
	var dest_before: Array = []
	dest_before.append_array(dest_node.display_layers)

	src_node.set_selected(false)
	src_node.z_index = 10
	src_node.set_pouring(true)
	src_node.pivot_offset = Vector2(size.x * 0.5, size.y)

	# The lane above the top row: the only place on this board a whole tube fits
	# without sitting on another tube's glass.
	var lane: float = _pour_lane_y(size)
	# Hover directly over the target's mouth, as low as the glass allows.
	var hover: Vector2 = Vector2(dest_cell.x, _pour_hover_y(dest_cell.x, size, dir * tilt, lane, mouth.y))

	if not reduced:
		await _move_tube(src_node, Vector2(cell.x, lane), 0.20)
		if gen != _level_gen or not is_instance_valid(src_node):
			return
		await _move_tube(src_node, Vector2(hover.x, lane), 0.24)
		if gen != _level_gen or not is_instance_valid(src_node):
			return
		if not hover.is_equal_approx(Vector2(hover.x, lane)):
			await _move_tube(src_node, hover, 0.16)
			if gen != _level_gen or not is_instance_valid(src_node):
				return
		var tip: Tween = create_tween()
		tip.tween_property(src_node, "rotation", dir * tilt, tilt_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await tip.finished
		if gen != _level_gen or not is_instance_valid(src_node) or not is_instance_valid(dest_node):
			return
	else:
		src_node.rotation = dir * tilt

	# The lip is the mouth's edge on the side facing the target, in global
	# space, so the stream starts where the liquid would actually leave.
	var lip: Vector2 = src_node.get_global_transform() * Vector2(
		size.x * 0.5 + dir * (size.x * 0.5 - 8.0), 6.0
	)
	var to_global: Vector2 = _top_global(dest_node)
	var control_g: Vector2 = _stream_control(lip, to_global, src_node, dest_node)
	if _stream != null:
		_stream.skin = skin
		_stream.z_index = 20
		_stream.play(
			_global_to_stream_local(lip),
			_global_to_stream_local(to_global),
			color_id,
			reduced,
			_global_to_stream_local(control_g)
		)
		AudioManager.play_pour(amount, color_id)

	var stream_len: float = 0.08 if reduced else stream_time
	var step: float = stream_len / float(maxi(1, amount))
	for k: int in range(1, maxi(1, amount) + 1):
		await get_tree().create_timer(step).timeout
		if gen != _level_gen or not is_instance_valid(src_node) or not is_instance_valid(dest_node):
			return
		var left: Array[String] = []
		left.append_array(src_node.display_layers)
		if not left.is_empty():
			left.remove_at(left.size() - 1)
		src_node.set_display(left)
		var filled: Array = []
		filled.append_array(dest_before)
		for i: int in range(k):
			filled.append(color_id)
		dest_node.set_display(filled)

	src_node.set_pouring(false)
	if reduced:
		src_node.rotation = 0.0
		src_node.position = cell
	else:
		var right: Tween = create_tween()
		right.tween_property(src_node, "rotation", 0.0, tilt_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await right.finished
		if gen != _level_gen or not is_instance_valid(src_node):
			return
		# Back the way it came, then down into its own cell.
		if not src_node.position.is_equal_approx(Vector2(src_node.position.x, lane)):
			await _move_tube(src_node, Vector2(src_node.position.x, lane), 0.18)
			if gen != _level_gen or not is_instance_valid(src_node):
				return
		await _move_tube(src_node, Vector2(cell.x, lane), 0.24)
		if gen != _level_gen or not is_instance_valid(src_node):
			return
		await _move_tube(src_node, cell, 0.18)
	if is_instance_valid(src_node):
		src_node.z_index = 0
	_layout_tubes()


## One leg of the carry: a single eased tween on the tube's position.
func _move_tube(node: TubeNode, to: Vector2, secs: float) -> void:
	if not is_instance_valid(node):
		return
	var tw: Tween = create_tween()
	tw.tween_property(node, "position", to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


## Y of the lane a carried tube crosses in: above the top row by its own height,
## so the whole tube clears every other tube's glass on the way across.
func _pour_lane_y(size: Vector2) -> float:
	var top: float = INF
	for i: int in _tube_nodes.size():
		var node: TubeNode = _tube_nodes[i]
		if node == null or not is_instance_valid(node):
			continue
		top = minf(top, node.position.y)
	if not is_finite(top):
		return 0.0
	# The board fills the screen, so a lane fully above the top row is off the
	# top of the frame. Keep the carry on screen instead: it crosses in front of
	# the top row, which is the only place a whole tube fits in view.
	return maxf(6.0, top - size.y - 10.0)


## How far down the tube may come at `x` before its tilted glass would touch
## another tube's glass: starts at the lane and steps down until it is clear,
## stopping just above the target's mouth. Returns the lane when even the lane
## is the lowest clear place (a column packed to the top row).
func _pour_hover_y(x: float, size: Vector2, rot: float, lane: float, mouth_y: float) -> float:
	var floor_y: float = maxf(6.0, mouth_y - size.y - 10.0)
	if floor_y <= lane:
		return lane
	var y: float = lane
	while y <= floor_y:
		if _pour_slot_clear(x, y, size, rot):
			return y
		y += 2.0
	return floor_y


func _pour_slot_clear(x: float, y: float, size: Vector2, rot: float) -> bool:
	var box: Rect2 = _tilted_rect(Vector2(x, y), size, rot)
	for i: int in _tube_nodes.size():
		var node: TubeNode = _tube_nodes[i]
		if node == null or not is_instance_valid(node):
			continue
		if node.position.is_equal_approx(Vector2(x, y)):
			continue
		if box.grow(2.0).intersects(node.get_rect()):
			return false
	return true


## The axis-aligned box a tube occupies when it is rotated about its bottom
## centre pivot, in its parent's space.
func _tilted_rect(pos: Vector2, size: Vector2, rot: float) -> Rect2:
	var pivot: Vector2 = pos + Vector2(size.x * 0.5, size.y)
	var corners: Array[Vector2] = [
		pos,
		pos + Vector2(size.x, 0.0),
		pos + Vector2(0.0, size.y),
		pos + size,
	]
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for c: Vector2 in corners:
		var p: Vector2 = pivot + (c - pivot).rotated(rot)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	return Rect2(lo, hi - lo)


## Global to the board host's own space, where the tube positions live.
func _host_local(global_pos: Vector2) -> Vector2:
	if _board_host == null:
		return _global_to_local(global_pos)
	return _board_host.get_global_transform().affine_inverse() * global_pos


## Control point for the stream: above the tallest tube whose column sits
## between the lip and the target's mouth, so the liquid passes over glass
## instead of across it.
func _stream_control(from_g: Vector2, to_g: Vector2, src_node: TubeNode, dest_node: TubeNode) -> Vector2:
	var lo: float = minf(from_g.x, to_g.x)
	var hi: float = maxf(from_g.x, to_g.x)
	var top: float = minf(from_g.y, to_g.y) - 40.0
	for i: int in _tube_nodes.size():
		var node: TubeNode = _tube_nodes[i]
		if node == null or not is_instance_valid(node) or node == src_node or node == dest_node:
			continue
		var r: Rect2 = node.get_global_rect()
		if r.position.x + r.size.x < lo or r.position.x > hi:
			continue
		top = minf(top, r.position.y - 34.0)
	return Vector2((from_g.x + to_g.x) * 0.5, top)


func _top_global(node: TubeNode) -> Vector2:
	var r: Rect2 = node.get_global_rect()
	return r.position + Vector2(r.size.x * 0.5, 14.0)


func _global_to_local(global_pos: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * global_pos


func _global_to_stream_local(global_pos: Vector2) -> Vector2:
	if _stream == null:
		return _global_to_local(global_pos)
	return _stream.get_global_transform().affine_inverse() * global_pos


func _sync_selection_visuals() -> void:
	for i in _tube_nodes.size():
		var node: TubeNode = _tube_nodes[i]
		if is_instance_valid(node):
			node.set_selected(i == selected)


func _shake_tube(i: int) -> void:
	var node: TubeNode = _tube_node_at(i)
	if node != null:
		node.shake()


# ---------------------------------------------------------------- win / fail

func _on_win() -> void:
	win_handled = true
	var gen: int = _level_gen
	# Capped so endless levels cannot inflate the coin economy without limit.
	var reward: int = 50 + mini(current_level_id, 30) * 10
	_last_reward = reward
	var sculpt_id: String = ""
	var add: float = 0.0
	var st: Variant = level_data.get("sculpt_target", {})
	if st is Dictionary:
		var std: Dictionary = st as Dictionary
		sculpt_id = str(std.get("id", ""))
		add = float(std.get("add_progress", 0.0))
	_last_sculpt_id = sculpt_id
	var result: Dictionary = SaveManager.mark_level_completed(current_level_id, sculpt_id, add)
	_last_progress = float(result.get("progress", 0.0))
	SaveManager.add_coins(reward)
	_double_granted = false
	AudioManager.play_win()
	EventBus.track("level_win", {"level": current_level_id, "reward": reward})
	EventBus.track("sculpt_burst", {"sculpt": sculpt_id})
	SaveManager.record_burst()
	level_completed.emit(current_level_id)

	for i in board.tubes.size():
		var t: TubeState = board.tubes[i] as TubeState
		if t.is_pure() and not t.top_color().is_empty():
			var node: TubeNode = _tube_node_at(i)
			if node != null:
				DropParticle.burst(
					self,
					_global_to_local(_top_global(node)),
					PourColorPalette.color_of(t.top_color(), skin),
					9
				)
				node.bounce(float(i) * 0.07)
	if _board_host != null:
		var center: Vector2 = _global_to_local(_board_host.get_global_rect().get_center())
		DropParticle.burst(self, center, PourColorPalette.color_of("berry", skin), 14)

	_clear_preview()
	_preview = SculptPreview.new()
	_preview.custom_minimum_size = Vector2(260.0, 260.0)
	_preview.set_skin(skin)
	_preview_host.add_child(_preview)
	_preview_host.visible = true
	_preview.set_sculpt(sculpt_id, _last_progress)
	_preview.burst()
	_preview.set_fake_rotation(true)
	await get_tree().create_timer(0.15 if _reduced() else 0.9).timeout
	if gen != _level_gen:
		return
	_clear_preview()
	_show_win(reward, sculpt_id, _last_progress)
	_refresh_hud()


func _clear_preview() -> void:
	if _preview_host != null:
		for child in _preview_host.get_children():
			child.queue_free()
		_preview_host.visible = false
	_preview = null


func _show_win(reward: int, sculpt_id: String, progress: float) -> void:
	_hide_fail()
	_last_reward = reward
	_last_sculpt_id = sculpt_id
	_last_progress = progress
	_double_granted = false
	if _ensure_win_modal():
		if _win_modal.has_method("setup"):
			_win_modal.call("setup", reward, sculpt_id, progress)
		if _win_modal.has_method("set_reward_amount"):
			_win_modal.call("set_reward_amount", reward)
		if _win_modal.has_method("set_double_enabled"):
			_win_modal.call("set_double_enabled", true)
		if _win_modal.has_method("show_modal"):
			_win_modal.call("show_modal")
		_win_modal.visible = true
		_refresh_hud()
		return
	_show_win_fallback(reward, sculpt_id, progress)


func _show_fail(reason_key: String) -> void:
	_hide_win()
	_last_fail_reason = reason_key
	if _ensure_fail_modal():
		if _fail_modal.has_method("setup"):
			_fail_modal.call("setup", reason_key)
		if _fail_modal.has_method("set_second_chance_free"):
			_fail_modal.call("set_second_chance_free", bool(SaveManager.has_no_ads()))
		if _fail_modal.has_method("show_modal"):
			_fail_modal.call("show_modal")
		_fail_modal.visible = true
		return
	_show_fail_fallback(reason_key)


func _on_second_chance() -> void:
	if board == null or _nav_busy:
		return
	var gen: int = _level_gen
	_hide_fail()
	var granted: bool = await _rewarded_or_free("second_chance")
	if gen != _level_gen:
		return
	if granted and board.second_chance():
		selected = -1
		_refresh_all_tubes()
		_sync_selection_visuals()
		_update_all_locks()
		_toast(_loc("second_chance_done"))
		AudioManager.play_pop()
		EventBus.track("booster_used", {"kind": "second_chance"})
		busy = false
	else:
		_show_fail(_last_fail_reason)
	_refresh_hud()


func _on_win_double_pressed() -> void:
	if _double_granted or _double_busy:
		return
	_double_busy = true
	var granted: bool = await _rewarded_or_free("win_double")
	_double_busy = false
	if not granted:
		return
	_double_granted = true
	SaveManager.add_coins(_last_reward)
	AudioManager.play_coin()
	EventBus.track("booster_used", {"kind": "win_double"})
	if _win_modal != null and is_instance_valid(_win_modal) and _win_modal.has_method("set_reward_amount"):
		_win_modal.call("set_reward_amount", _last_reward * 2)
	if _win_modal != null and is_instance_valid(_win_modal) and _win_modal.has_method("set_double_enabled"):
		_win_modal.call("set_double_enabled", false)
	if _fallback_win_reward != null:
		_fallback_win_reward.text = "+%d %s" % [_last_reward * 2, _loc("coins")]
	if _fallback_win_double_btn != null:
		_fallback_win_double_btn.disabled = true
	_refresh_hud()


func _on_win_next_pressed() -> void:
	if _nav_busy:
		return
	_nav_busy = true
	_hide_win()
	AdsManager.record_level_finished()
	var _ignored: bool = await AdsManager.maybe_show_interstitial()
	_nav_busy = false
	var next_data: Dictionary = LevelLoader.load_level(current_level_id + 1)
	if not next_data.is_empty():
		start_level(current_level_id + 1)
	else:
		exit_requested.emit()


func _on_win_menu_pressed() -> void:
	_finish_to_menu()


func _on_fail_retry_pressed() -> void:
	_hide_fail()
	if current_level_id > 0:
		start_level(current_level_id)


func _on_fail_menu_pressed() -> void:
	_finish_to_menu()


func _finish_to_menu() -> void:
	if _nav_busy:
		return
	_nav_busy = true
	_hide_modals()
	_hide_pause()
	AdsManager.record_level_finished()
	var _ignored: bool = await AdsManager.maybe_show_interstitial()
	_nav_busy = false
	exit_requested.emit()


func _rewarded_or_free(placement: String) -> bool:
	if bool(SaveManager.has_no_ads()):
		return true
	var ok: bool = await AdsManager.show_rewarded(placement)
	return ok


## Booster refill: spend coins when affordable (Undo 150 / Clean 300 / +Tube 500), else rewarded ad.
func _booster_grant(placement: String, cost: int) -> bool:
	if bool(SaveManager.has_no_ads()):
		return true
	if cost > 0 and SaveManager.has_method("spend_coins") and bool(SaveManager.spend_coins(cost)):
		_refresh_hud()
		return true
	var ok: bool = await AdsManager.show_rewarded(placement)
	if not ok:
		_toast(_loc_or("not_enough_coins", "Not enough coins"))
	return ok


# ---------------------------------------------------------------- modals

func _ensure_win_modal() -> bool:
	if _win_modal != null and is_instance_valid(_win_modal):
		return true
	if not ResourceLoader.exists(WIN_SCENE):
		return false
	var packed: PackedScene = load(WIN_SCENE) as PackedScene
	if packed == null:
		return false
	var inst: Node = packed.instantiate()
	if inst == null:
		return false
	_win_modal = inst as Control
	if _win_modal == null:
		inst.queue_free()
		return false
	_modal_host.add_child(_win_modal)
	_win_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_win_modal.visible = false
	_connect_modal_signal(_win_modal, "next_pressed", "_on_win_next_pressed")
	_connect_modal_signal(_win_modal, "menu_pressed", "_on_win_menu_pressed")
	_connect_modal_signal(_win_modal, "double_pressed", "_on_win_double_pressed")
	return true


func _ensure_fail_modal() -> bool:
	if _fail_modal != null and is_instance_valid(_fail_modal):
		return true
	if not ResourceLoader.exists(FAIL_SCENE):
		return false
	var packed: PackedScene = load(FAIL_SCENE) as PackedScene
	if packed == null:
		return false
	var inst: Node = packed.instantiate()
	if inst == null:
		return false
	_fail_modal = inst as Control
	if _fail_modal == null:
		inst.queue_free()
		return false
	_modal_host.add_child(_fail_modal)
	_fail_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fail_modal.visible = false
	_connect_modal_signal(_fail_modal, "second_chance_pressed", "_on_second_chance")
	_connect_modal_signal(_fail_modal, "retry_pressed", "_on_fail_retry_pressed")
	_connect_modal_signal(_fail_modal, "menu_pressed", "_on_fail_menu_pressed")
	return true


func _connect_modal_signal(target: Object, sig_name: String, method: String) -> void:
	if not target.has_signal(sig_name):
		return
	var cb: Callable = Callable(self, method)
	if not target.is_connected(sig_name, cb):
		target.connect(sig_name, cb)


func _hide_win() -> void:
	if _win_modal != null and is_instance_valid(_win_modal):
		if _win_modal.has_method("hide_modal"):
			_win_modal.call("hide_modal")
		_win_modal.visible = false
	if _fallback_win != null and is_instance_valid(_fallback_win):
		_fallback_win.visible = false


func _hide_fail() -> void:
	if _fail_modal != null and is_instance_valid(_fail_modal):
		if _fail_modal.has_method("hide_modal"):
			_fail_modal.call("hide_modal")
		_fail_modal.visible = false
	if _fallback_fail != null and is_instance_valid(_fallback_fail):
		_fallback_fail.visible = false


func _hide_modals() -> void:
	_hide_win()
	_hide_fail()


func _build_fallback_win() -> void:
	if _fallback_win != null and is_instance_valid(_fallback_win):
		return
	var parts: Dictionary = _make_center_panel()
	_fallback_win = parts["root"] as CenterContainer
	var vbox: VBoxContainer = parts["vbox"] as VBoxContainer
	_modal_host.add_child(_fallback_win)
	var title: Label = UITheme.title_label(_loc_or("level_complete", "Level Complete!"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	_fallback_win_reward = UITheme.label("", 18, Color(0.25, 0.27, 0.35))
	_fallback_win_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_fallback_win_reward)
	_fallback_win_progress = UITheme.label("", 16, Color(0.45, 0.47, 0.55))
	_fallback_win_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_fallback_win_progress)
	var next_btn: Button = UITheme.primary_button(_loc_or("next", "Next ▶"))
	next_btn.pressed.connect(Callable(self, "_on_win_next_pressed"))
	vbox.add_child(next_btn)
	_fallback_win_double_btn = UITheme.gold_button(_loc_or("double_reward", "Double Reward ▶"))
	_fallback_win_double_btn.pressed.connect(Callable(self, "_on_win_double_pressed"))
	vbox.add_child(_fallback_win_double_btn)
	var menu_btn: Button = UITheme.ghost_button(_loc_or("menu", "Menu"))
	menu_btn.pressed.connect(Callable(self, "_on_win_menu_pressed"))
	vbox.add_child(menu_btn)


func _show_win_fallback(reward: int, sculpt_id: String, progress: float) -> void:
	_build_fallback_win()
	_fallback_win_reward.text = "+%d %s" % [reward, _loc("coins")]
	_fallback_win_progress.text = _loc("sculpt_progress") % int(roundf(progress * 100.0))
	_fallback_win_double_btn.disabled = false
	_fallback_win.visible = true
	_refresh_hud()


func _build_fallback_fail() -> void:
	if _fallback_fail != null and is_instance_valid(_fallback_fail):
		return
	var parts: Dictionary = _make_center_panel()
	_fallback_fail = parts["root"] as CenterContainer
	var vbox: VBoxContainer = parts["vbox"] as VBoxContainer
	_modal_host.add_child(_fallback_fail)
	var title: Label = UITheme.title_label(_loc_or("level_failed", "Out of Space!"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	_fallback_fail_reason = UITheme.label("", 16, Color(0.45, 0.30, 0.30))
	_fallback_fail_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_fallback_fail_reason)
	_fallback_second_btn = UITheme.primary_button(_loc_or("second_chance", "Second Chance"))
	_fallback_second_btn.pressed.connect(Callable(self, "_on_second_chance"))
	vbox.add_child(_fallback_second_btn)
	var retry_btn: Button = UITheme.secondary_button(_loc_or("retry", "Retry"))
	retry_btn.pressed.connect(Callable(self, "_on_fail_retry_pressed"))
	vbox.add_child(retry_btn)
	var menu_btn: Button = UITheme.ghost_button(_loc_or("menu", "Menu"))
	menu_btn.pressed.connect(Callable(self, "_on_fail_menu_pressed"))
	vbox.add_child(menu_btn)


func _show_fail_fallback(reason_key: String) -> void:
	_build_fallback_fail()
	var key: String = reason_key if reason_key.begins_with("reason_") else "reason_" + reason_key
	_fallback_fail_reason.text = _loc(key)
	var free: bool = bool(SaveManager.has_no_ads())
	var base: String = _loc_or("second_chance", "Second Chance")
	_fallback_second_btn.text = base if free else base + " ▶"
	_fallback_fail.visible = true


# ---------------------------------------------------------------- boosters

func _on_undo_pressed() -> void:
	if busy or _paused_flag or board == null or board.failed:
		return
	if not board.can_undo():
		_toast(_loc("toast_nothing_undo"))
		AudioManager.play_error()
		return
	if int(charges.get("undo", 0)) <= 0:
		var granted: bool = await _booster_grant("undo", 150)
		if not granted:
			_toast(_loc_or("toast_reward_failed", "Reward unavailable"))
			AudioManager.play_error()
			return
		charges["undo"] = int(charges.get("undo", 0)) + 1
	if _do_undo():
		charges["undo"] = int(charges.get("undo", 0)) - 1
		_refresh_texts()
	else:
		_toast(_loc("toast_nothing_undo"))
		AudioManager.play_error()
	_refresh_hud()


func _do_undo() -> bool:
	if busy or board == null:
		return false
	busy = true
	var ok: bool = board.undo()
	busy = false
	if not ok:
		return false
	selected = -1
	temp_tubes_used = clampi(board.tubes.size() - _initial_tube_count, 0, 1)
	if _tube_nodes.size() != board.tubes.size():
		_rebuild_tube_nodes()
	else:
		_refresh_all_tubes()
		_sync_selection_visuals()
	# Undoing add_temp_tube pops a tube, so the count changes and the
	# rebuild branch runs; it lays out internally now, but layout again
	# unconditionally so a count-mismatch can never leave tubes stacked
	# at the origin (the reported "undo makes all tubes vanish" bug).
	_layout_tubes()
	_update_all_locks()
	AudioManager.play_pop()
	EventBus.track("booster_used", {"kind": "undo"})
	_haptic(12)
	_refresh_hud()
	return true


func _on_tube_booster_pressed() -> void:
	if busy or _paused_flag or board == null or board.failed:
		return
	if temp_tubes_used >= 1:
		_toast(_loc_or("toast_tube_full", "Tube already added"))
		AudioManager.play_error()
		return
	if board.tubes.size() >= MAX_TUBES:
		_toast(_loc_or("toast_tube_full", "Tube already added"))
		AudioManager.play_error()
		return
	if int(charges.get("tube", 0)) <= 0:
		var granted: bool = await _booster_grant("extra_tube", 500)
		if not granted:
			_toast(_loc_or("toast_reward_failed", "Reward unavailable"))
			AudioManager.play_error()
			return
		charges["tube"] = int(charges.get("tube", 0)) + 1
	charges["tube"] = int(charges.get("tube", 0)) - 1
	if not _apply_extra_tube():
		charges["tube"] = int(charges.get("tube", 0)) + 1
	_refresh_texts()
	_refresh_hud()


func _apply_extra_tube() -> bool:
	if board == null:
		return false
	if board.tubes.size() >= MAX_TUBES:
		return false
	var idx: int = int(board.add_temp_tube())
	if idx < 0:
		_toast(_loc_or("toast_tube_full", "Tube already added"))
		return false
	temp_tubes_used += 1
	if idx == _tube_nodes.size():
		var node: TubeNode = _make_tube_node(idx)
		_tube_nodes.append(node)
		_sync_node(node, idx)
	else:
		_rebuild_tube_nodes()
	_layout_tubes()
	AudioManager.play_pop()
	EventBus.track("booster_used", {"kind": "extra_tube"})
	_haptic(12)
	return true


func _on_clean_pressed() -> void:
	if busy or _paused_flag or board == null or board.failed:
		return
	var target: int = _spill_target()
	if target == -1:
		_toast(_loc("toast_no_spill"))
		AudioManager.play_error()
		return
	if int(charges.get("clean", 0)) <= 0:
		var granted: bool = await _booster_grant("clean_spill", 300)
		if not granted:
			_toast(_loc_or("toast_reward_failed", "Reward unavailable"))
			AudioManager.play_error()
			return
		charges["clean"] = int(charges.get("clean", 0)) + 1
	charges["clean"] = int(charges.get("clean", 0)) - 1
	if not board.clear_spill(target):
		charges["clean"] = int(charges.get("clean", 0)) + 1
		_toast(_loc("toast_no_spill"))
		AudioManager.play_error()
		_refresh_texts()
		_refresh_hud()
		return
	_refresh_tube(target)
	var node: TubeNode = _tube_node_at(target)
	if node != null:
		var col_id: String = (board.tubes[target] as TubeState).top_color()
		var col: Color = Color(1.0, 0.45, 0.15)
		if not col_id.is_empty():
			col = PourColorPalette.color_of(col_id, skin)
		DropParticle.burst(self, _global_to_local(_top_global(node)), col, 10)
	selected = -1
	_sync_selection_visuals()
	_update_all_locks()
	AudioManager.play_pop()
	EventBus.track("booster_used", {"kind": "clean_spill"})
	_haptic(12)
	_refresh_texts()
	_refresh_hud()


# ---------------------------------------------------------------- pause

func _animate_panel(panel: Control) -> void:
	if panel == null or _reduced():
		return
	await get_tree().process_frame
	if not is_instance_valid(panel):
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)


func _show_pause() -> void:
	if _paused_flag:
		return
	_paused_flag = true
	if _pause_overlay != null:
		_pause_overlay.visible = true
		_animate_panel(_pause_panel)
	AudioManager.play_click()


func _hide_pause() -> void:
	_paused_flag = false
	if _pause_overlay != null:
		_pause_overlay.visible = false


func _on_pause_restart() -> void:
	_hide_pause()
	if current_level_id > 0:
		start_level(current_level_id)


func _on_pause_menu() -> void:
	_hide_pause()
	exit_requested.emit()


# ---------------------------------------------------------------- HUD / text

func _refresh_hud() -> void:
	if _coins_pill != null:
		UITheme.set_coins_pill(_coins_pill, "● %d" % int(SaveManager.coins()))
	var sculpt_id: String = _current_sculpt_id()
	var prog: float = 0.0
	if not sculpt_id.is_empty():
		prog = float(SaveManager.sculpt_progress(sculpt_id))
	if _sculpt_bar != null:
		_sculpt_bar.value = prog * 100.0
	if _sculpt_label != null:
		_sculpt_label.text = "%d%%" % int(roundf(prog * 100.0))
	_refresh_booster_texts()


func _current_sculpt_id() -> String:
	var st: Variant = level_data.get("sculpt_target", {})
	if st is Dictionary:
		var std: Dictionary = st as Dictionary
		var sid: String = str(std.get("id", ""))
		if not sid.is_empty():
			return sid
	return str(SaveManager.current_sculpt_id())


func _refresh_texts() -> void:
	if _level_label != null:
		if current_level_id > 0:
			var suffix: String = " ∞" if LevelLoader.is_generated(current_level_id) else ""
			_level_label.text = _loc("level") + " " + str(current_level_id) + suffix
		else:
			_level_label.text = "Color Pour"
	if _placeholder_label != null:
		_placeholder_label.text = "Color Pour"
	if _pause_btn != null:
		_pause_btn.tooltip_text = _loc_or("menu", "Menu")
	if _resume_btn != null:
		_resume_btn.text = _loc_or("resume", "Resume")
	if _restart_btn != null:
		_restart_btn.text = _loc_or("restart", "Restart")
	if _pause_menu_btn != null:
		_pause_menu_btn.text = _loc_or("menu", "Menu")
	_refresh_booster_texts()


## Coin price of a refill once the free charges for the level are spent.
const BOOSTER_COST: Dictionary = {"undo": 150, "tube": 500, "clean": 300}


## What a booster is allowed to do right now. The button state is driven from
## this, so a booster that is used up for the level, or has nothing to act on,
## is not tappable instead of silently doing nothing when tapped.
func booster_state(kind: String) -> Dictionary:
	var cost: int = int(BOOSTER_COST.get(kind, 0))
	var allowed: bool = false
	var reason: String = ""
	if board == null or board.failed or win_handled:
		reason = "toast_not_now"
	else:
		match kind:
			"undo":
				allowed = board.can_undo()
				reason = "toast_nothing_undo"
			"tube":
				if temp_tubes_used >= 1 or board.tubes.size() >= MAX_TUBES:
					reason = "toast_tube_used"
				else:
					allowed = true
			"clean":
				allowed = _spill_target() >= 0
				reason = "toast_no_spill"
	var free_left: int = int(charges.get(kind, 0))
	var affordable: bool = SaveManager.coins() >= cost
	return {
		"enabled": allowed,
		"reason": reason,
		"cost": cost,
		"free": free_left,
		"affordable": affordable,
	}


func _refresh_booster_texts() -> void:
	_apply_booster(_undo_btn, "undo", _loc_or("undo", "Undo"))
	_apply_booster(_tube_btn, "tube", _loc_or("add_tube", "+ Tube"))
	_apply_booster(_clean_btn, "clean", _loc_or("clean", "Clean"))
	if not _booster_buttons.is_empty():
		_booster_buttons["undo"] = _undo_btn
		_booster_buttons["tube"] = _tube_btn
		_booster_buttons["clean"] = _clean_btn


func _apply_booster(btn: Button, kind: String, base: String) -> void:
	if btn == null:
		return
	var st: Dictionary = booster_state(kind)
	# A booster that cannot act shows its plain name: quoting a count or a price
	# next to it would promise something the level does not allow.
	if bool(st["enabled"]):
		btn.text = _charge_text(base, int(st["free"]), int(st["cost"]), bool(st["affordable"]))
	else:
		btn.text = base
	btn.disabled = not bool(st["enabled"])
	var why: String = ""
	if not bool(st["enabled"]):
		why = _loc_or(str(st["reason"]), "")
	btn.tooltip_text = why


## Free charges show as a count, then the coin price, then the rewarded-ad
## route when the player cannot afford the coins.
func _charge_text(base: String, count: int, cost: int, affordable: bool) -> String:
	if count > 0:
		return "%s ·%d" % [base, count]
	if cost > 0 and affordable:
		return "%s ●%d" % [base, cost]
	return base + " ▶"


func _spill_target() -> int:
	if board == null:
		return -1
	if selected >= 0 and selected < board.tubes.size():
		if (board.tubes[selected] as TubeState).size() > board.capacity:
			return selected
	for i: int in board.tubes.size():
		if (board.tubes[i] as TubeState).size() > board.capacity:
			return i
	return -1


func _toast(msg: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- autoload events

func _on_language_changed(_lang: Variant = null) -> void:
	_refresh_texts()
	_refresh_hud()


func _on_save_changed(_arg: Variant = null) -> void:
	_refresh_hud()


func _on_settings_changed(_arg: Variant = null) -> void:
	skin = str(SaveManager.get_setting("skin", "default"))
	if _companion != null:
		_companion.set_skin(skin)
	for node in _tube_nodes:
		if is_instance_valid(node):
			node.skin = skin
	_refresh_all_tubes()
	_refresh_hud()


# ---------------------------------------------------------------- helpers

func _loc(key: String) -> String:
	return str(LocalizationManager.t(key))


func _loc_or(key: String, fallback: String) -> String:
	var v: String = str(LocalizationManager.t(key))
	if v == key or v.is_empty():
		return fallback
	return v


func _haptic(ms: int) -> void:
	if bool(SaveManager.get_setting("haptics", true)):
		Input.vibrate_handheld(ms)


func _reduced() -> bool:
	return bool(SaveManager.get_setting("reduced_motion", false))
