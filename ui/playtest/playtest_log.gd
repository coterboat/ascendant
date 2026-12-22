class_name PlaytestLog
extends RefCounted
## One play session's folder: `<root>/<UTC start time>/` with session.jsonl (one JSON object a line), and NNN.png + NNN.json for each
## note. Files only: no nodes, and nothing of the game is read here (PlaytestProbe does that). Every line is flushed as it is written, so
## a crash keeps everything before it. scrub() takes the player's home folder and user name out of any text that goes in a file.

const FILE := "session.jsonl"
const MAX_ERRORS := 200  # a runaway error must not fill the disk

var folder := ""
var notes := 0
var _started_ms := 0
var _file: FileAccess = null
var _errors := {}  # text -> times seen


static func stamp(unix_time: int) -> String:
	return Time.get_datetime_string_from_unix_time(unix_time).replace(":", "-") + "Z"  # no ":" in a Windows file name


## Opens the session's folder under `root`; "" or why it could not be made. A second session in the same second gets "-2".
func open(root: String, unix_time: int) -> String:
	var path := root.path_join(stamp(unix_time))
	var n := 1
	folder = path
	while DirAccess.dir_exists_absolute(folder):
		n += 1
		folder = "%s-%d" % [path, n]
	var made := DirAccess.make_dir_recursive_absolute(folder)
	if made != OK:
		return "The playtest folder could not be made (error %d)." % made
	_file = FileAccess.open(folder.path_join(FILE), FileAccess.WRITE)
	_started_ms = Time.get_ticks_msec()
	return "" if _file != null else "The session log could not be opened (error %d)." % FileAccess.get_open_error()


## Seconds since the session began, to a tenth.
func seconds() -> float:
	return snappedf((Time.get_ticks_msec() - _started_ms) / 1000.0, 0.1)


func line(event: String, data: Dictionary = {}) -> void:
	if _file == null:
		return
	var row := {"t": seconds(), "event": event}
	row.merge(data)
	_file.store_line(scrub(JSON.stringify(row)))
	_file.flush()


## An engine or script error: the first of each text at once; the repeats are counted and written by repeats().
func error(text: String) -> void:
	_errors[text] = int(_errors.get(text, 0)) + 1
	if _errors[text] == 1 and _errors.size() <= MAX_ERRORS:
		line("error", {"text": text})


## Saves note `words` with its picture (null: none, as headless). Returns {"number", "error"}.
func save_note(words: String, picture: Image, data: Dictionary) -> Dictionary:
	notes += 1
	var stem := "%03d" % notes
	var row := {"note": notes, "words": words, "picture": ""}
	if picture != null and not picture.is_empty() and picture.save_png(folder.path_join(stem + ".png")) == OK:
		row.picture = stem + ".png"
	row.merge(data)
	var file := FileAccess.open(folder.path_join(stem + ".json"), FileAccess.WRITE)
	if file == null:
		return {"number": notes, "error": "The note could not be saved (error %d)." % FileAccess.get_open_error()}
	file.store_string(scrub(JSON.stringify(row, "\t")))
	file.close()
	line("note", {"note": notes, "words": words, "screen": data.get("screen", "")})
	return {"number": notes, "error": ""}


## How often each error came back, at the end.
func repeats() -> void:
	for text in _errors:
		if int(_errors[text]) > 1:
			line("error_repeats", {"text": text, "times": _errors[text]})


func close() -> void:
	if _file != null:
		_file.close()
	_file = null


## `text` without this computer's home folder (either slash, and as JSON writes it).
static func scrub(text: String) -> String:
	for variable in ["USERPROFILE", "HOME"]:
		var home := OS.get_environment(variable)
		if home.length() < 4:
			continue
		for form in [home, home.replace("\\", "/"), home.replace("/", "\\"), home.replace("\\", "\\\\")]:
			text = text.replace(form, "<home>")
	return text
