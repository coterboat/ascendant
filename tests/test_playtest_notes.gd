extends "res://tests/test_case.gd"
## Playtest Notes (ui/playtest/): what a note and the log hold, that they stay out of scripted runs, and above all that a game with them
## is the same game, record for record, as one without.

const ROOT := "user://playtest_test"
const FACTIONS := {"players": ["kingdom", "beasts"], "seed": 71, "ai": {"beasts": "normal"}, "rulers": true, "paths": true,
	"sieges": true, "magic": true, "fog": true, "independents": true}


func _begin() -> PlaytestNotes:
	var notes := PlaytestNotes.new()
	assert_eq(notes.begin(ROOT.path_join(str(Time.get_ticks_usec())), 1766357000), "", "the session folder opens")
	return notes


func _game() -> GameScreen:
	var game := load(GameScreen.SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game(FACTIONS)
	return game


func _rows(notes: PlaytestNotes) -> Array:
	var rows := []
	for text in FileAccess.get_file_as_string(notes.log.folder.path_join(PlaytestLog.FILE)).split("\n", false):
		rows.append(JSON.parse_string(text))
	return rows


func _events(notes: PlaytestNotes, event: String) -> Array:
	return _rows(notes).filter(func(r): return r.event == event)


func test_it_runs_only_for_a_person_at_a_window() -> void:
	var none := PackedStringArray()
	assert_true(PlaytestNotes.should_run(none, none, false, false), "a person's window")
	assert_true(PlaytestNotes.should_run(PackedStringArray(["--path", "."]), none, false, false))
	assert_false(PlaytestNotes.should_run(none, none, true, false), "headless")
	assert_false(PlaytestNotes.should_run(PackedStringArray(["-s", "x.gd"]), none, false, false), "a scripted window")
	assert_false(PlaytestNotes.should_run(PackedStringArray(["--script", "x.gd"]), none, false, false))
	assert_false(PlaytestNotes.should_run(none, none, false, true), "the editor")
	assert_true(PlaytestNotes.should_run(PackedStringArray(["-s", "x.gd"]), PackedStringArray([PlaytestNotes.FLAG_ON]), true, false), "asked for")
	assert_false(PlaytestNotes.should_run(none, PackedStringArray([PlaytestNotes.FLAG_OFF]), false, false), "asked not to")
	assert_true(PlaytestNotes.current == null, "this test run has none")


func test_the_title_names_the_key_only_while_notes_are_on() -> void:
	var title := SceneFlow.make_title(true)
	assert_true(title.get_node_or_null("PlaytestLine") == null, "a scripted run shows nothing")
	title.free()
	var notes := _begin()
	title = SceneFlow.make_title(true)
	var line := title.get_node_or_null("PlaytestLine") as Label
	assert_true(line != null and line.text.contains("F2"), "the line names the key")
	assert_true(ControlsHelp.text().contains("F2"), "and so does the ? panel")
	title.free()
	notes.finish()
	notes.free()
	assert_false(ControlsHelp.text().contains("F2"))


func test_a_note_holds_the_words_the_place_the_save_and_the_last_actions() -> void:
	var notes := _begin()
	var game := _game()
	for i in 25:
		notes.did("step %d" % i)
	notes._note = {"seconds": 1.0, "utc": "", "build": PlaytestNotes.build(), "screen": PlaytestProbe.screen_name(game), "scene": GameScreen.SCENE,
		"last_actions": notes.actions.duplicate(true), "game": PlaytestProbe.game_state(game)}
	var picture := Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	notes._picture = picture
	notes.edit.text = "the \"wolves\" came from nowhere; café"
	notes.edit.text_submitted.emit(notes.edit.text)  # Enter
	var note = JSON.parse_string(FileAccess.get_file_as_string(notes.log.folder.path_join("001.json")))
	assert_eq(note.words, "the \"wolves\" came from nowhere; café", "every character is kept")
	assert_eq(note.picture, "001.png")
	assert_eq(Image.load_from_file(notes.log.folder.path_join("001.png")).get_size(), Vector2i(8, 8))
	assert_eq(note.last_actions.size(), 20, "the last twenty things")
	assert_eq(note.last_actions[19].did, "step 24")
	assert_true(String(note.screen).begins_with("Game"), note.screen)
	assert_eq(int(note.game.turn), 1)
	var restored := SaveGame.restore(note.game.save, AutoBattleResolver.new())
	assert_true(restored.errors.is_empty(), "the note's save loads: %s" % str(restored.errors))
	assert_eq(JSON.stringify(restored.session.record()), JSON.stringify(game.session.record()), "and is this game")
	assert_true(String(note.build.commit).length() > 6, "the build: %s" % note.build.commit)
	assert_eq(_events(notes, "note").size(), 1)
	game.free()
	notes.finish()
	notes.free()


func test_an_empty_note_is_saved_and_a_discarded_one_is_not() -> void:
	var notes := _begin()
	notes.open_note()
	assert_true(notes.is_open())
	notes.edit.text_submitted.emit("")
	assert_false(notes.is_open())
	assert_true(FileAccess.file_exists(notes.log.folder.path_join("001.json")), "no words is a note")
	notes.open_note()
	notes.edit.text = "never mind"
	notes.discard_note()
	assert_false(notes.is_open())
	assert_false(FileAccess.file_exists(notes.log.folder.path_join("002.json")), "Esc keeps nothing")
	assert_eq(_events(notes, "note_discarded").size(), 1)
	notes.open_note()
	notes.edit.text = "closed on me"
	notes.finish()
	assert_true(FileAccess.get_file_as_string(notes.log.folder.path_join("002.json")).contains("closed on me"), "words in an open box survive the window closing")
	notes.free()


func test_the_same_game_with_and_without_notes() -> void:
	var records := []
	for with_notes in [false, true]:
		var notes: PlaytestNotes = _begin() if with_notes else null
		var game := _game()
		for turn in 3:
			if with_notes:
				for entry in notes.probe.watch(game, notes.did):
					notes.log.line(entry[0], entry[1])
				PlaytestProbe.fingerprint(game)
				PlaytestProbe.game_state(game)
				notes.open_note()
				notes.save_note("turn %d" % turn)
			var state := game.session.state()
			var army: Army = state.armies.filter(func(a): return a.owner == "kingdom")[0]
			game.map.orders.queue_move(army.id, state.find_province(army.location).neighbors[0])
			if with_notes:
				notes.probe.watch(game, notes.did)
			assert_eq(game.end_turn(), "")
		records.append(JSON.stringify([game.session.record(), game.session.state().to_dict(), game.computer.rng_state()]).sha256_text())
		if with_notes:
			for entry in notes.probe.watch(game, notes.did):
				notes.log.line(entry[0], entry[1])
			assert_true(_events(notes, "turn_resolved").size() >= 2, "the log saw the turns")
			assert_true(notes.actions.any(func(a): return String(a.did).begins_with("ordered: ")), "and the orders")
		game.free()
		if notes != null:
			notes.finish()
			notes.free()
	assert_eq(records[0], records[1], "the record, the state and the computer's dice are the same")


func test_settings_and_saves_are_not_touched() -> void:
	var before := [_files(SaveStore.default_root), FileAccess.get_file_as_string(GameSettings.default_path)]
	var notes := _begin()
	var game := _game()
	notes.open_note()
	notes.save_note("x")
	game.free()
	notes.finish()
	notes.free()
	assert_eq([_files(SaveStore.default_root), FileAccess.get_file_as_string(GameSettings.default_path)], before)


func _files(folder: String) -> PackedStringArray:
	return DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()


func test_the_log_names_the_quit_the_unfinished_game_and_each_error_once() -> void:
	var notes := _begin()
	var game := _game()
	notes.probe.watch(game, notes.did)
	for i in 3:
		notes.log.error("boom (res://x.gd:1 in f)")
	var folder := notes.log.folder
	notes.finish()
	var rows := []
	for text in FileAccess.get_file_as_string(folder.path_join(PlaytestLog.FILE)).split("\n", false):
		rows.append(JSON.parse_string(text))
	assert_eq(rows.filter(func(r): return r.event == "error").size(), 1)
	assert_eq(int(rows.filter(func(r): return r.event == "error_repeats")[0].times), 3)
	assert_eq(rows[-1].event, "quit")
	assert_eq(int(rows[-1].unfinished_game.turn), 1)
	assert_eq(rows[0].event, "session_started")
	game.free()
	notes.finish()
	notes.free()


func test_no_home_folder_in_a_file() -> void:
	var home := OS.get_environment("HOME") if not OS.get_environment("HOME").is_empty() else OS.get_environment("USERPROFILE")
	if home.length() < 4:
		return
	assert_eq(PlaytestLog.scrub("at %s/games/x.gd" % home), "at <home>/games/x.gd")
	assert_false(PlaytestLog.stamp(1766357000).contains(":"), "a folder name Windows takes")


func test_the_reader_turns_a_session_into_a_page() -> void:
	var out := []
	if OS.execute("python3", ["--version"], out) != 0:
		return  # no Python here: the reader is run by hand
	var notes := _begin()
	var game := _game()
	notes.probe.watch(game, notes.did)
	notes.log.line("click_did_nothing", {"on": "the sea", "screen": "Game: map", "at": [1, 2]})
	notes.log.line("pause", {"seconds": 42, "screen": "Game: map", "away": false})
	notes.log.line("error", {"text": "boom"})
	notes._note = {"seconds": 61.0, "screen": "Game: map", "last_actions": [{"t": 1.0, "did": "pressed F"}], "game": PlaytestProbe.game_state(game)}
	notes._picture = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
	notes.save_note("why did\nI lose?")
	notes.finish()
	var folder := ProjectSettings.globalize_path(notes.log.folder)
	FileAccess.open(notes.log.folder.path_join("002.json"), FileAccess.WRITE).store_string("{ broken")
	out = []
	assert_eq(OS.execute("python3", [ProjectSettings.globalize_path("res://tools/playtest/read.py"), folder], out, true), 0, str(out))
	var page := FileAccess.get_file_as_string(notes.log.folder.path_join("session.md"))
	for words in ["> why did I lose?", "![Note 1](001.png)", "### Note 1 at 1:01", "pressed F", "1x the sea", "42 s without touching anything", "boom",
			"with a game running on turn 1", "002: could not be read"]:
		assert_true(page.contains(words), "the page says %s" % words)
	game.free()
	notes.free()


func test_zz_clean_up() -> void:
	_remove(ROOT)
	assert_false(DirAccess.dir_exists_absolute(ROOT))


func _remove(folder: String) -> void:
	for sub in DirAccess.get_directories_at(folder):
		_remove(folder.path_join(sub))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
