class_name HeraldSettings
extends RefCounted
## 12-22 announcement panels: the one setting, "Announcements": All / Major only / Off (Herald.MODES), kept in the [herald] section of
## the player's settings file (GameSettings.default_path), beside the Chronicle's. A fresh install shows them all. tests/runner.gd sets
## default_mode to "off", so every older test starts its turns as it always did; the panels' own tests set the mode they mean.

const SECTION := "herald"

static var default_mode := "all"

var path := ""
var mode := ""


func _init(file_path: String = "") -> void:
	path = file_path if not file_path.is_empty() else GameSettings.default_path
	mode = default_mode


static func load_from(file_path: String = "") -> HeraldSettings:
	var s := HeraldSettings.new(file_path)
	var cfg := ConfigFile.new()
	if cfg.load(s.path) != OK:
		return s
	var value = cfg.get_value(SECTION, "mode", s.mode)
	if value is String and Herald.MODES.has(value):
		s.mode = value
	return s


func set_mode(value: String) -> bool:
	if not Herald.MODES.has(value):
		return false
	mode = value
	return true


## Writes the setting, keeping the file's other sections. Returns "" or why it could not be saved.
func save() -> String:
	var cfg := ConfigFile.new()
	var existed := FileAccess.file_exists(path)
	if existed:
		cfg.load(path)
	GameSettings.stamp_new_file(cfg, existed)
	cfg.set_value(SECTION, "mode", mode)
	var folder := path.get_base_dir()
	if not folder.is_empty() and not DirAccess.dir_exists_absolute(folder):
		DirAccess.make_dir_recursive_absolute(folder)
	return "" if cfg.save(path) == OK else "Your settings could not be saved."
