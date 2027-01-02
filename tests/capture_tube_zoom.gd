extends Node2D
## Zoomed proof for the tube themes: each theme drawn large, once full to the top
## with four distinct layers and once with a single layer, so the base curve and
## the wall edge can be judged at a glance.
##   xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --resolution 720x1280 \
##     res://tests/capture_tube_zoom.tscn -- /tmp/tubezoom

var _out: String = "/tmp/colorpour-tubezoom"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("set_setting"):
		sm.call("set_setting", "reduced_motion", true)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.12, 0.13, 0.18)
	bg.size = Vector2(720, 1280)
	add_child(bg)
	var y: float = 60.0
	for key: String in TubeTheme.keys():
		var full: TubeNode = _tube(key, ["berry", "mango", "mint", "sky"])
		full.position = Vector2(90.0, y)
		add_child(full)
		var low: TubeNode = _tube(key, ["grape"])
		low.position = Vector2(400.0, y)
		add_child(low)
		y += 400.0
	await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/tube_zoom.png" % _out)
	print("ZOOM DONE: %s" % _out)
	get_tree().quit(0)


func _tube(key: String, layers: Array) -> TubeNode:
	var t: TubeNode = TubeNode.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size = Vector2(230.0, 340.0)
	t.size = Vector2(230.0, 340.0)
	t.capacity = 4
	t.skin = "default"
	t.tube_theme = key
	t.set_display(layers)
	return t
