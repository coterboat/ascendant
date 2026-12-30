extends SceneTree
## Plays a theme with its layers through GameAudio, a battle from 6 s to 12 s and a great one from 16 s, and quits at 22 s. The folder D
## holds theme, drums, low and high .ogg (battle_layers.py's build()). Record it, then compare: tools/music/sync_check.py D
##   godot --path . --resolution 64x36 --write-movie D/out.png --fixed-fps 20 -s res://tools/music/sync_check.gd -- D
var D: String = OS.get_cmdline_user_args()[0].path_join("")
var a: GameAudio
var t := 0.0
var step := 0
func _ogg(n: String) -> AudioStream:
	var s := AudioStreamOggVorbis.load_from_file(D + n + ".ogg")
	s.loop = true
	return s
func _initialize() -> void:
	a = GameAudio.current if GameAudio.current != null else GameAudio.new()
	if a.get_parent() == null:
		root.add_child(a)
	_go.call_deferred()
func _go() -> void:
	await process_frame
	await process_frame
	a._loaded = true
	a._dummy_driver = false
	a.events = {"music_map_kingdom": {"file": "x", "path": "x", "bus": "Music", "volume_db": 0, "battle_layers": [{"from": 0}, {"from": 80}, {"from": 200}]},
		"amb_battle": {"file": "y", "path": "y", "bus": "Ambiance", "volume_db": -80}}
	var s := AudioStreamSynchronized.new()
	s.stream_count = 4
	for i in 4:
		s.set_sync_stream(i, _ogg(["theme", "drums", "low", "high"][i]))
		s.set_sync_stream_volume(i, 0.0 if i == 0 else -80.0)
	a._streams = {"music_map_kingdom": s, "amb_battle": null}
	for b in AudioServer.bus_count:
		AudioServer.set_bus_volume_db(b, 0.0)
		AudioServer.set_bus_mute(b, false)
	GameAudio.set_people("kingdom")
	GameAudio.music("music_map")
	a.play_music("music_map_kingdom")
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 5.9 and t < 5.96:
		print("playing %s, layered %s" % [a.music_name, a.has_layers(a.music_name)])
	for w in [[6.0, true, 100.0], [12.0, false, 0.0], [16.0, true, 900.0]]:
		if step < 3 and [6.0, 12.0, 16.0][step] == w[0] and t >= w[0]:
			GameAudio.battle(w[1], w[2])
			step += 1
	return t > 22.0
