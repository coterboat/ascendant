extends SceneTree
## Shots of the research panel in a game that plays Research: Deep (docs/design-notes/tech-trees-1222.md): the panel alone, over
## a staged game (the Crown with a road opened; then sworn to it). Staged for the picture, not a game as played. Dev tool only.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 -s res://tools/shots/deep_research_shots.gd -- --out=/abs/dir

const CROWN := "kingdom"

var out := "user://shots"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _id(name: String) -> String:
	for nid in DeepResearch.node_ids(CROWN):
		if String(DeepResearch.node(nid).name) == name:
			return nid
	return ""


func _run() -> void:
	var errors := []
	var s := GameState.create(11, [CROWN, "beasts"], {"rulers": true, "paths": true, "magic": true, "sieges": true, "pace": "standard",
		"deep_research": true}, {}, errors)
	PaceData.shown = s.pace
	s.find_faction(CROWN).research_points = 14
	var bg := ColorRect.new()
	bg.color = Color("#20242b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var panel := ResearchPanel.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var opened := AscensionRules.with_nodes(s, CROWN, [_id("Field Surgeons"), _id("Remount Stables"), _id("Wardens of Law")])
	AscensionRules.set_target(opened, CROWN, _id("Oath of the Forge"))
	panel.show_for(opened, CROWN, [], true)
	await _shot("1_deep_unsworn")
	panel.show_magic()  # 12-30: the Magic tab of the same game
	await _shot("1b_deep_magic")
	if OS.get_cmdline_user_args().has("--magic"):
		quit()
		return
	panel.show_for(opened, CROWN, [], true)
	var sworn := AscensionRules.with_nodes(opened, CROWN, [_id("Oath of the Forge"), _id("Living Iron"), _id("Market Charters")])
	AscensionRules.set_target(sworn, CROWN, _id("Siege Foundry"))
	panel.show_for(sworn, CROWN, [], true)
	await _shot("2_deep_iron_crown")
	# Research: Two tracks. The Oath track's strip, a faction at a time: a road opened and its Oath chosen, some of the price held.
	var stage := {CROWN: ["Remount Stables", "Oath of the Forge", 6], "beasts": ["", "", 4], "candlewake": ["", "", 7]}
	for fid in stage:
		var t := GameState.create(11, [fid, "beasts" if fid != "beasts" else CROWN], {"rulers": true, "paths": true, "magic": true,
			"sieges": true, "pace": "standard", "deep_research": true, "oath_track": true}, {}, errors)
		var road: Dictionary = DeepResearch.tree(fid).roads[1]
		var opening := DeepResearch.road_node(fid, String(road.id), DeepPathData.OPENING)
		var oath := DeepResearch.road_node(fid, String(road.id), DeepPathData.OATH)
		t = AscensionRules.with_nodes(t, fid, [opening])
		t.find_faction(fid).renown = int(stage[fid][2])
		t.find_faction(fid).research_points = 9
		t.current_turn = 5
		AscensionRules.set_target(t, fid, oath)
		panel.show_for(t, fid, [], true)
		await _shot("3_tracks_%s" % fid)
	quit(0)
