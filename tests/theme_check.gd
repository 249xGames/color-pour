extends Node
## Checks the tube themes: each one draws on a real board, the glass stays inside
## the tube's own rect at the smallest board the layout produces, the themes have
## different lip insets (so the pour is actually told something), and the shop
## offers all of them.
##   godot --headless --path . res://tests/theme_check.tscn

var _fails: int = 0


func _collect_button_texts(node: Node, out: Array[String]) -> void:
	if node is Button:
		out.append((node as Button).text)
	for child: Node in node.get_children():
		_collect_button_texts(child, out)


func _ready() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tutorial_done", true)
		sm.call("set_setting", "reduced_motion", true)
	var lips: Array[float] = []
	for key: String in TubeTheme.keys():
		var lip: float = TubeTheme.lip_inset(key)
		lips.append(lip)
		if sm != null and sm.has_method("set_setting"):
			sm.call("set_setting", "tube_theme", key)
		var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
		var game: Node = packed.instantiate()
		add_child(game)
		if game is Control:
			(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
		await get_tree().process_frame
		# 12 tubes: the densest grid the generator produces, so the smallest cells.
		game.call("start_level", 120)
		await get_tree().create_timer(0.7).timeout
		var nodes: Array = game.get("_tube_nodes")
		var host: Control = game.get("_board_host") as Control
		var host_rect: Rect2 = host.get_global_rect()
		for i: int in range(nodes.size()):
			var node: Control = nodes[i] as Control
			if node == null or not is_instance_valid(node):
				continue
			if str(node.tube_theme) != key:
				_fails += 1
				printerr("FAIL: tube %d did not take the %s theme" % [i, key])
			var p: Dictionary = TubeTheme.params(key)
			var rim: float = float(p.get("rim", 0.0))
			var glass_top: float = node.global_position.y + 6.0 - rim
			if glass_top < host_rect.position.y - 0.5:
				_fails += 1
				printerr("FAIL: %s tube %d draws above the board (%.1f < %.1f)" % [key, i, glass_top, host_rect.position.y])
			var r: Rect2 = node.get_global_rect()
			if r.position.y < host_rect.position.y - 0.5 or r.end.y > host_rect.end.y + 0.5:
				_fails += 1
				printerr("FAIL: %s tube %d leaves the board" % [key, i])
		game.queue_free()
		await get_tree().process_frame
	if lips.size() >= 2:
		var same: bool = true
		for i: int in range(1, lips.size()):
			if not is_equal_approx(lips[i], lips[0]):
				same = false
		if same:
			_fails += 1
			printerr("FAIL: every theme reports the same lip inset, the pour is not being told the shape")
	# The shop must show a coin price for a theme the player does not own, or the
	# unlock is invisible and someone will complain they were charged blind.
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "owned_themes", ["classic"])
		sm.call("set_setting", "tube_theme", "classic")
	var shop_scene: PackedScene = load("res://scenes/ui/shop.tscn") as PackedScene
	if shop_scene != null:
		var shop: Node = shop_scene.instantiate()
		add_child(shop)
		if shop is Control:
			(shop as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
		await get_tree().create_timer(0.6).timeout
		var texts: Array[String] = []
		_collect_button_texts(shop, texts)
		for key: String in ["lab", "round"]:
			var price: int = TubeTheme.coin_price(key)
			var found: bool = false
			for t2: String in texts:
				if t2.contains(str(price)):
					found = true
					break
			if not found:
				_fails += 1
				printerr("FAIL: shop shows no %d coin price for the %s theme" % [price, key])
		shop.queue_free()
		await get_tree().process_frame
	print("THEME CHECK: %d themes, lip insets=%s, fails=%d" % [TubeTheme.keys().size(), str(lips), _fails])
	get_tree().quit(0 if _fails == 0 else 1)
