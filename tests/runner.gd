extends SceneTree
## Headless test runner.
##   godot --headless --path . -s tests/runner.gd
## Finds every `test_*.gd` under res://tests/, runs each `test_*` method on a
## fresh instance, prints PASS/FAIL per test, and exits 1 on any failure.
## Engine or script errors raised while a test runs also fail that test.
## Saves and settings go to a temporary folder for the run (SaveStore.default_root and
## GameSettings.default_path), so no test ever touches the player's user://saves or settings.cfg.
## `-- --only=<a>,<b>` runs only the test files whose path contains one of those texts (a quick local loop).
## `-- --perf` (or ASCENDANT_PERF=1) turns on wall-clock checks (time budgets, overhead ratios: see
## test_case.gd's assert_perf). They are off by default because a loaded machine fails them at random;
## without the flag those tests still do their work and check their results, and print "perf skipped".

const TEST_ROOT := "res://tests"
const TestCase := preload("res://tests/test_case.gd")


class ErrorCatcher extends Logger:
	var _mutex := Mutex.new()
	var _errors: PackedStringArray = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		var text := rationale if not rationale.is_empty() else code
		_mutex.lock()
		_errors.append("%s (%s:%d in %s)" % [text, file, line, function])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var out := _errors
		_errors = PackedStringArray()
		_mutex.unlock()
		return out


func _initialize() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	var perf_skipped := 0
	var perf := TestCase.perf_enabled()
	print("wall-clock perf checks: %s" % ("ON (--perf)" if perf else "off (run with -- --perf, or ASCENDANT_PERF=1, on a quiet machine)"))

	var scratch := "user://test_run_%d" % OS.get_process_id()
	SaveStore.default_root = scratch.path_join("saves")
	GameSettings.default_path = scratch.path_join("settings.cfg")
	GameScreen.asks_empty_turn = false  # "End the turn with no orders?" (its own test turns it on)
	# UX-6: a fresh install opens the Chronicle on important turns, but the suite's older tests read today's full report at the start of
	# a turn, so the run asks for it ("report"); the Chronicle's own tests set the mode they mean.
	ChronicleSettings.default_auto_open = "report"
	HeraldSettings.default_mode = "off"  # 12-22: the announcement panels stay down in every older test; their own tests set the mode
	ChronicleSettings.default_review = "never"  # UX-5: the seal ends the turn at once in every older test; the Plan's tests set it

	var files := _find_test_files(TEST_ROOT)
	files.sort()
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",", false)
	for path in files:
		if not only.is_empty() and not Array(only).any(func(part): return path.contains(part)):
			continue
		catcher.take()
		var script: Script = load(path)
		var load_errors := catcher.take()
		if script == null or not script.can_instantiate() or not load_errors.is_empty():
			failed += 1
			print("FAIL %s (could not load)" % path)
			for e in load_errors:
				print("     %s" % e)
			continue

		var names: Array[String] = []
		for m in script.get_script_method_list():
			var method_name: String = m["name"]
			if method_name.begins_with("test_") and not names.has(method_name):
				names.append(method_name)
		names.sort()

		for method_name in names:
			var instance: Object = script.new()
			if not instance.has_method("get_failures"):
				failed += 1
				print("FAIL %s (does not extend res://tests/test_case.gd)" % path)
				break
			catcher.take()
			instance.call(method_name)
			var problems: PackedStringArray = instance.get_failures()
			problems.append_array(catcher.take())
			var notes: PackedStringArray = instance.get_notes()
			var label := "%s::%s" % [path.trim_prefix(TEST_ROOT + "/"), method_name]
			if problems.is_empty():
				passed += 1
				print("PASS %s" % label)
			else:
				failed += 1
				print("FAIL %s" % label)
				for p in problems:
					print("     %s" % p)
			for n in notes:
				print("     note: %s" % n)
				if n.begins_with(TestCase.PERF_SKIPPED):
					perf_skipped += 1

	OS.remove_logger(catcher)
	_remove_tree(scratch)
	if perf_skipped > 0:
		print("\n%d wall-clock perf checks skipped (run with -- --perf on a quiet machine to check them)" % perf_skipped)
	print("\n%d passed, %d failed" % [passed, failed])
	if passed + failed == 0:
		print("no tests found under %s" % TEST_ROOT)
		quit(1)
		return
	quit(1 if failed > 0 else 0)


func _find_test_files(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			out.append_array(_find_test_files(dir_path.path_join(sub)))
	for file in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".gd") and file != "test_case.gd":
			out.append(dir_path.path_join(file))
	return out


## Deletes a folder and everything in it (the run's temporary saves and settings).
func _remove_tree(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for sub in DirAccess.get_directories_at(dir_path):
		_remove_tree(dir_path.path_join(sub))
	for file in DirAccess.get_files_at(dir_path):
		DirAccess.remove_absolute(dir_path.path_join(file))
	DirAccess.remove_absolute(dir_path)
