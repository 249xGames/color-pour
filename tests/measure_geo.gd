extends Node
func _ready() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "tutorial_done", true)
	var packed: PackedScene = load("res://scenes/game/gameplay.tscn") as PackedScene
	var game: Node = packed.instantiate()
	add_child(game)
	if game is Control:
		(game as Control).set_anchors_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	for lv: int in [19, 120]:
		game.call("start_level", lv)
		await get_tree().create_timer(0.8).timeout
		var host: Control = game.get("_board_host") as Control
		print("level %d viewport=%s host_rect=%s" % [lv, str(get_viewport().get_visible_rect()), str(host.get_global_rect())])
		var nodes: Array = game.get("_tube_nodes")
		print("  tubes=%d size=%s" % [nodes.size(), str((nodes[0] as Control).size)])
		for i in range(mini(nodes.size(), 12)):
			print("   %2d %s" % [i, str((nodes[i] as Control).get_global_rect())])
	get_tree().quit(0)
