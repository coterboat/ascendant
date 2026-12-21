class_name PlaytestNotes
extends Node
## Playtest Notes (the same in all of the owner's games; the autoload is "Playtest"). F2 on any screen keeps a picture of what was on
## screen, pauses the game and asks one line: "What just happened?" Enter saves it, Esc throws it away. Notes and a light session log go
## to user://playtest/<UTC start time>/ (PlaytestLog); tools/playtest/read.py turns such a folder into a page. Nothing is sent anywhere.
##
## It watches from outside: it listens to the window's input and reads the game through PlaytestProbe, draws no dice, and never writes a
## save or a setting, so a game with it and a game without it are the same game (tests/test_playtest_notes.gd).
##
## It runs only for a person at a window: never headless, in the editor or in a `-s script` run (tests, tools, screenshot walks), unless
## the run asks with `-- --playtest-notes`; `-- --no-playtest-notes` turns it off (should_run).

const KEY := KEY_F2
const KEY_NAME := "F2"
const QUESTION := "What just happened?"
const HELP := "Enter saves it with a picture of the screen. Esc throws it away. The words can be left empty."
const TITLE_LINE := KEY_NAME + " on any screen: note what just happened, with a picture"
const ROOT := "user://playtest"
const BUILD_FILE := "res://build_info.json"  # written by tools/export_windows.py; a run from the source reads .git instead
const FLAG_ON := "--playtest-notes"
const FLAG_OFF := "--no-playtest-notes"
const KEEP_ACTIONS := 20
const PAUSE_S := 20.0
const CLICK_WAIT_S := 0.6  # how long a click has to show something before it counts as one that did nothing
const WATCH_EVERY_S := 0.25
const LAYER := 128


class Errors extends Logger:
	var _mutex := Mutex.new()
	var _texts := PackedStringArray()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		if _texts.size() < 50:
			_texts.append("%s (%s:%d in %s)" % [rationale if not rationale.is_empty() else code, file, line, function])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var out := _texts
		_texts = PackedStringArray()
		_mutex.unlock()
		return out


static var current: PlaytestNotes = null  # the running one, or null

var log := PlaytestLog.new()
var probe := PlaytestProbe.new()
var actions: Array = []  # the last KEEP_ACTIONS things the player did: {"t", "did"}
var layer: CanvasLayer
var box: Control
var edit: LineEdit
var saved_label: Label

var _errors: Errors = null
var _screen := ""
var _picture: Image = null
var _note := {}  # what the open note will carry
var _was_paused := false
var _focus_before: Control = null
var _key_down := false
var _since_watch := 0.0
var _last_input_ms := 0
var _away := false  # the window lost the focus since the last input
var _click := {}  # the click being judged: {"at", "target", "look", "wait"}
var _how_quit := "from the game"
var _saved_until := 0


## Whether a run with these arguments keeps notes. `args` are the engine's (OS.get_cmdline_args), `user_args` those after `--`.
static func should_run(args: PackedStringArray, user_args: PackedStringArray, headless: bool, editor: bool) -> bool:
	if user_args.has(FLAG_OFF) or editor:
		return false
	if user_args.has(FLAG_ON):
		return true
	return not headless and not args.has("-s") and not args.has("--script")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if should_run(OS.get_cmdline_args(), OS.get_cmdline_user_args(), DisplayServer.get_name() == "headless", Engine.is_editor_hint()):
		var why := begin(ROOT, int(Time.get_unix_time_from_system()))
		if not why.is_empty():
			push_warning("Playtest Notes are off: " + why)
	set_process(current == self)
	set_process_input(current == self)


## Starts the session's folder under `root` and starts listening. Returns "" or why it could not.
func begin(root: String, unix_time: int) -> String:
	var why := log.open(root, unix_time)
	if not why.is_empty():
		return why
	current = self
	_last_input_ms = Time.get_ticks_msec()
	log.line("session_started", {"utc": Time.get_datetime_string_from_unix_time(unix_time) + "Z", "build": build(),
		"system": OS.get_name(), "renderer": RenderingServer.get_current_rendering_method()})
	_errors = Errors.new()
	OS.add_logger(_errors)
	_build_box()
	if is_inside_tree():
		get_window().window_input.connect(watch_input)
	return ""


func _exit_tree() -> void:
	finish()


## Ends the session: an open note with words in it is kept, and the quit is written with the game it left, if any.
func finish() -> void:
	if current != self:
		return
	current = null
	if is_open() and not edit.text.strip_edges().is_empty():
		save_note(edit.text)
	_note_pause()
	OS.remove_logger(_errors)
	_take_errors()
	log.repeats()
	log.line("quit", {"screen": _screen, "how": _how_quit, "unfinished_game": probe.leaving()})
	log.close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_how_quit = "window closed"
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true


# --- the note --------------------------------------------------------------------------------------------

func is_open() -> bool:
	return box != null and box.visible


## F2: the picture first (the last frame drawn, before the box is on it), then the pause, then the question.
func open_note() -> void:
	if is_open():
		return
	_picture = null
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		_picture = get_viewport().get_texture().get_image()
	var scene := _scene()
	_note = {"seconds": log.seconds(), "utc": Time.get_datetime_string_from_system(true) + "Z", "build": build(),
		"screen": PlaytestProbe.screen_name(scene), "scene": scene.scene_file_path if scene != null else "",
		"last_actions": actions.duplicate(true), "game": PlaytestProbe.game_state(scene)}
	_note_pause()
	_click = {}
	if is_inside_tree():
		_was_paused = get_tree().paused
		get_tree().paused = true
		_focus_before = get_viewport().gui_get_focus_owner()
		for w in get_viewport().get_embedded_subwindows():
			w.hide()  # an open list or tooltip would sit over the box and take the keys
	edit.text = ""
	saved_label.visible = false
	box.visible = true
	_focus_edit()


## Enter: saves the picture, the words (none is fine) and the rest. Returns {"number", "error"}.
func save_note(words: String) -> Dictionary:
	var result := log.save_note(words.strip_edges(), _picture, _note)
	saved_label.text = "Note %d saved" % result.number if result.error.is_empty() else String(result.error)
	saved_label.visible = true
	_saved_until = Time.get_ticks_msec() + 2500
	_close()
	return result


## Esc: nothing is kept but a line in the log.
func discard_note() -> void:
	log.line("note_discarded", {"screen": _note.get("screen", "")})
	_close()


func _close() -> void:
	box.visible = false
	_picture = null
	_note = {}
	_last_input_ms = Time.get_ticks_msec()
	if is_inside_tree():
		get_tree().paused = _was_paused
		edit.release_focus()
		if _focus_before != null and is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
			_focus_before.grab_focus()
	_focus_before = null


func _focus_edit() -> void:
	if is_inside_tree() and is_open() and not (edit.has_focus() and edit.is_editing()):
		edit.grab_focus()
		edit.edit()
		edit.caret_column = edit.text.length()


## Esc belongs to the box while it is open (the rest of the game is paused and hears nothing).
func _input(event: InputEvent) -> void:
	if is_open() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		discard_note()
		get_viewport().set_input_as_handled()


# --- what the player does --------------------------------------------------------------------------------

## Every event of the window, before the game sees it.
func watch_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY and not is_open():
		_key_down = true
		_note_pause()
		open_note()  # now, not next frame: whatever is typed right after the key belongs to the box
		return
	if is_open():
		return
	if key != null or event is InputEventMouse:
		_note_pause()
	if key != null and key.pressed and not key.echo:
		_note_key(key)
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not button.double_click:
		_note_click(button)
	elif button != null and not button.pressed and _click.get("held", false):
		_click.held = false
		if button.position.distance_to(_click.at) > 8.0:
			_click = {}  # a drag


func did(what: String) -> void:
	actions.append({"t": log.seconds(), "did": what})
	if actions.size() > KEEP_ACTIONS:
		actions.pop_front()


func _note_key(key: InputEventKey) -> void:
	var focus := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focus is LineEdit or focus is TextEdit:
		if actions.is_empty() or actions.back().did != "typed in " + focus.name:
			did("typed in " + focus.name)  # never what was typed
		return
	did("pressed " + OS.get_keycode_string(key.keycode))


func _note_click(button: InputEventMouseButton) -> void:
	var target: Control = get_viewport().gui_get_hovered_control() if is_inside_tree() else null
	var side := "clicked" if button.button_index == MOUSE_BUTTON_LEFT else "right-clicked"
	var what := describe(target)
	did("%s %s" % [side, what])
	_click = {}
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	if target is BaseButton and (target as BaseButton).disabled:
		_dead_click(what + " (greyed out)", button.position)
	elif not (target is BaseButton or target is LineEdit or target is TextEdit or target is Range):
		_click = {"at": button.position, "target": what, "look": _look(), "wait": CLICK_WAIT_S, "held": true}


func _dead_click(what: String, at: Vector2) -> void:
	log.line("click_did_nothing", {"on": what, "screen": _screen, "at": [roundi(at.x), roundi(at.y)]})


## A control in words: the text on it and its name.
static func describe(control: Control) -> String:
	if control == null:
		return "the board or empty space"
	var text := ""
	for property in ["text", "title"]:
		if property in control and control.get(property) is String and not String(control.get(property)).strip_edges().is_empty():
			text = String(control.get(property)).strip_edges().replace("\n", " ").left(60)
			break
	var where := String(control.name)
	if where.begins_with("@"):
		var up := control.get_parent()
		while up != null and String(up.name).begins_with("@"):
			up = up.get_parent()
		where = "%s in %s" % [control.get_class(), up.name if up != null else "?"]
	return "\"%s\" (%s)" % [text, where] if not text.is_empty() else where


## What the player can see change: the probe's fingerprint and every visible text.
func _look() -> int:
	var scene := _scene()
	var seen := [PlaytestProbe.fingerprint(scene)]
	if scene != null:
		_visible_texts(scene, seen)
	return hash(seen)


func _visible_texts(node: Node, seen: Array) -> void:
	if (node is CanvasItem or node is CanvasLayer) and not node.visible:
		return
	if node is Label or node is Button or node is RichTextLabel:
		seen.append(node.text)
	for child in node.get_children():
		_visible_texts(child, seen)


## Writes the pause that ends now, if it was a long one in a game. "away" when the window was not the one in front.
func _note_pause() -> void:
	var now := Time.get_ticks_msec()
	var idle := (now - _last_input_ms) / 1000.0
	if idle >= PAUSE_S and PlaytestProbe.in_play(_scene()):
		log.line("pause", {"seconds": roundi(idle), "screen": _screen, "away": _away})
	_last_input_ms = now
	_away = false


# --- the watch -------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if saved_label.visible and Time.get_ticks_msec() > _saved_until:
		saved_label.visible = false
	var down := Input.is_key_pressed(KEY)
	if down and not _key_down and not is_open():
		open_note()  # a list or dialog of its own window can keep the key from the main window
	_key_down = down
	if is_open():
		_focus_edit()
		return
	if not _click.is_empty() and not _click.held:
		_click.wait -= delta
		if _click.wait <= 0.0:
			if _click.look == _look():
				_dead_click(_click.target, _click.at)
			_click = {}
	_since_watch += delta
	if _since_watch >= WATCH_EVERY_S:
		_since_watch = 0.0
		watch()


## Looks at the game once: the screen, its turns, the errors.
func watch() -> void:
	var scene := _scene()
	var screen := PlaytestProbe.screen_name(scene)
	if screen != _screen:
		if not _screen.is_empty():
			log.line("screen_left", {"screen": _screen})
		log.line("screen_entered", {"screen": screen})
		_screen = screen
	for entry in probe.watch(scene, did):
		log.line(entry[0], entry[1])
	_take_errors()


func _take_errors() -> void:
	for text in _errors.take():
		log.error(text)


func _scene() -> Node:
	var scene := get_tree().current_scene if is_inside_tree() else null
	return scene if is_instance_valid(scene) and not scene.is_queued_for_deletion() else null


# --- the build -------------------------------------------------------------------------------------------

## {"version", "commit"}: the title screen's version, and the commit of an exported build (BUILD_FILE) or of the source it runs from.
static func build() -> Dictionary:
	var out := {"version": TitleScreen.VERSION_TEXT, "commit": "unknown"}
	if FileAccess.file_exists(BUILD_FILE):
		var info = JSON.parse_string(FileAccess.get_file_as_string(BUILD_FILE))
		if info is Dictionary:
			out.commit = String(info.get("commit", "unknown"))
	if not OS.has_feature("template"):
		var head := git_head(ProjectSettings.globalize_path("res://.git"))
		if not head.is_empty():
			out.commit = head
	return out


## The commit a checkout's .git (a folder, or a worktree's file) is on; "" when it can't be read.
static func git_head(git: String) -> String:
	if FileAccess.file_exists(git):
		git = FileAccess.get_file_as_string(git).strip_edges().trim_prefix("gitdir: ")
	if not FileAccess.file_exists(git.path_join("HEAD")):
		return ""
	var head := FileAccess.get_file_as_string(git.path_join("HEAD")).strip_edges()
	if not head.begins_with("ref: "):
		return head
	var ref := head.trim_prefix("ref: ")
	var common := git
	if FileAccess.file_exists(git.path_join("commondir")):
		common = git.path_join(FileAccess.get_file_as_string(git.path_join("commondir")).strip_edges())
	if FileAccess.file_exists(common.path_join(ref)):
		return FileAccess.get_file_as_string(common.path_join(ref)).strip_edges()
	if FileAccess.file_exists(common.path_join("packed-refs")):
		for row in FileAccess.get_file_as_string(common.path_join("packed-refs")).split("\n"):
			if row.ends_with(" " + ref):
				return row.get_slice(" ", 0)
	return ""


# --- the box ---------------------------------------------------------------------------------------------

func _build_box() -> void:
	layer = CanvasLayer.new()
	layer.name = "PlaytestNoteLayer"
	layer.layer = LAYER
	add_child(layer)
	box = ColorRect.new()
	box.name = "PlaytestNote"
	(box as ColorRect).color = Color(0, 0, 0, 0.55)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.visible = false
	layer.add_child(box)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style())
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	panel.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	margin.add_child(rows)
	rows.add_child(_text(QUESTION, UiPalette.TYPE_NAME, UiPalette.GILT))
	edit = LineEdit.new()
	edit.name = "PlaytestNoteEdit"
	edit.custom_minimum_size = Vector2(760, 44)
	edit.add_theme_font_size_override("font_size", UiPalette.TYPE_NAME)
	edit.focus_next = NodePath(".")  # Tab stays in the box
	edit.focus_previous = NodePath(".")
	edit.text_submitted.connect(func(words: String): save_note(words))
	rows.add_child(edit)
	rows.add_child(_text(HELP, UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY))
	saved_label = _text("", UiPalette.TYPE_BODY, UiPalette.GILT)
	saved_label.name = "PlaytestNoteSaved"
	saved_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	saved_label.offset_top = 14.0
	saved_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	saved_label.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
	saved_label.add_theme_constant_override("outline_size", 6)
	saved_label.visible = false
	layer.add_child(saved_label)


static func _text(words: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
