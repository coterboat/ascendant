extends SceneTree
## 12-30: the light on the Candlewake's wax, in seconds and without a game: a menu, a card and three buttons (the first under the
## pointer) over a picture of the map. Dev tool only.
##   godot --path . --rendering-driver opengl3 -s res://tools/shots/wax_light_shot.gd -- --out=FILE.png [--back=PICTURE] [--frames=N]
## --frames=N writes FILE_00.png .. as the look's own clock runs on, a tenth of a second apart: the candle's flicker.
class Source extends Node:
	func skin_faction() -> String:
		return "candlewake"

var out := "wax.png"
var back := ""
var frames := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--back="):
			back = a.trim_prefix("--back=")
		elif a.begins_with("--frames="):
			frames = int(a.trim_prefix("--frames="))
	GameSettings.default_path = out.get_basename() + "_settings.cfg"
	root.size = Vector2i(1600, 900)
	_run()


func _panel(at: Vector2, size: Vector2, title: String, words: Array) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style(22))
	panel.position = at
	panel.custom_minimum_size = size
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override("font_size", 30)
	box.add_child(head)
	for w in words:
		var l := Label.new()
		l.text = w
		box.add_child(l)
	root.add_child(panel)
	return box


func _run() -> void:
	await process_frame
	var behind := TextureRect.new()
	if not back.is_empty():
		behind.texture = ImageTexture.create_from_image(Image.load_from_file(back))
	behind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(behind)
	var source := Source.new()
	root.add_child(source)
	if FactionSkin.current == null:
		root.add_child(FactionSkin.new())
	FactionSkin.set_source(source)
	var menu := _panel(Vector2(620, 170), Vector2(420, 440), "Game menu", [])
	var first: Button = null
	for word in ["Resume", "Save game", "Load game", "Settings", "Leave game"]:
		var b := Button.new()
		b.text = word
		b.custom_minimum_size = Vector2(0, 48)
		menu.add_child(b)
		first = b if first == null else first
	_panel(Vector2(90, 220), Vector2(330, 260), "Vigilmere", ["Owner: Candlewake", "Terrain: Hills", "Income: 14 gold per turn", "Fort: Citadel"])
	_panel(Vector2(1180, 90), Vector2(300, 70), "Turn 4", [])
	SkinBox.clock_override = 1000
	for i in 4:
		await process_frame
	first.mouse_entered.emit()
	Input.warp_mouse(first.get_global_rect().get_center())
	var move := InputEventMouseMotion.new()
	move.position = first.get_global_rect().get_center()
	move.global_position = move.position
	Input.parse_input_event(move)
	for n in maxi(1, frames):
		SkinBox.clock_override = 3000 + n * 100
		for p in root.find_children("*", "Control", true, false):
			(p as Control).queue_redraw()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out if frames == 0 else "%s_%02d.png" % [out.get_basename(), n])
	print("shot ", out)
	quit()
