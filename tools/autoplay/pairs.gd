extends SceneTree
## Runs the pair-keyed balance matrix (tools/autoplay/pair_matrix.gd; cwbal, design/CANDLEWAKE.md §9) and prints its report.
##
##   godot --headless --path . -s tools/autoplay/pairs.gd -- --seed 1 --games 30
##
## Options (all optional):
##   --seed S          first seed (default 1); the seeds are S .. S+N-1
##   --games N         seeds per cell (default 30)
##   --only TEXT       play only the cells whose id ("kingdom>candlewake": seat 1 > seat 2) contains TEXT; several with commas
##   --turn-cap T      turns before a game counts as unfinished (default 60)
##   --save PATH       also write the games' slim results to PATH, to judge later with --merge
##   --merge A,B,...   play nothing: judge the results saved by earlier runs (run the cells in separate processes, then merge)
##   --out PATH        also write the report to PATH
## One process plays its games one after another: run cells side by side as separate processes (--only, --save) and --merge them.
## Exit code: 0 when every game ran with no invariant violation, session or script error (the bands are reported, not gated).

const Simulator := preload("res://tools/autoplay/simulator.gd")
const PairMatrix := preload("res://tools/autoplay/pair_matrix.gd")


class ErrorCatcher extends Logger:
	var _mutex := Mutex.new()
	var _errors: PackedStringArray = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtrace: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_errors.append("%s (%s:%d in %s)" % [rationale if not rationale.is_empty() else code, file, line, function])
		_mutex.unlock()

	func take() -> PackedStringArray:
		_mutex.lock()
		var out := _errors
		_errors = PackedStringArray()
		_mutex.unlock()
		return out


func _initialize() -> void:
	var opts := {"seed": 1, "games": 30, "only": "", "turn_cap": Simulator.TURN_CAP, "save": "", "merge": "", "out": ""}
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var key := args[i]
		if i + 1 >= args.size():
			printerr("pairs: %s needs a value" % key)
			quit(2)
			return
		var value := args[i + 1]
		i += 2
		match key:
			"--seed": opts.seed = value.to_int()
			"--games": opts.games = maxi(1, value.to_int())
			"--only": opts.only = value
			"--turn-cap": opts.turn_cap = maxi(1, value.to_int())
			"--save": opts.save = value
			"--merge": opts.merge = value
			"--out": opts.out = value
			_:
				printerr("pairs: unknown option %s" % key)
				quit(2)
				return
	var started := Time.get_ticks_msec()
	var results := []
	var stray := PackedStringArray()
	if not str(opts.merge).is_empty():
		for path in str(opts.merge).split(",", false):
			var data = str_to_var(FileAccess.get_file_as_string(path))
			if not (data is Array):
				printerr("pairs: %s holds no saved results" % path)
				quit(2)
				return
			results.append_array(data)
	else:
		var catcher := ErrorCatcher.new()
		OS.add_logger(catcher)
		var seeds := range(int(opts.seed), int(opts.seed) + int(opts.games))
		var wanted := str(opts.only).split(",", false)
		for cell in PairMatrix.plan():
			if not wanted.is_empty() and not Array(wanted).any(func(w): return str(cell.id).contains(w)):
				continue
			results.append_array(PairMatrix.play_cell(cell, seeds, opts.turn_cap, catcher.take))
		stray = catcher.take()
		OS.remove_logger(catcher)
		if not str(opts.save).is_empty():
			var f := FileAccess.open(opts.save, FileAccess.WRITE)
			if f != null:
				f.store_string(var_to_str(results))
				f.close()
	var j := PairMatrix.judge(results)
	var seed_list: Array = results.map(func(r): return int(r.seed))
	seed_list.sort()
	var seeds_text := "%d-%d" % [seed_list.front(), seed_list.back()] if not seed_list.is_empty() else ""
	var md := PairMatrix.to_markdown(j, seeds_text)
	if not stray.is_empty():
		md += "\n- **Script errors outside games:** %d. First: %s" % [stray.size(), stray[0]]
	md += "\n- **Run:** %d games, %.1f s." % [results.size(), (Time.get_ticks_msec() - started) / 1000.0]
	print(md)
	if not str(opts.out).is_empty():
		var f := FileAccess.open(opts.out, FileAccess.WRITE)
		if f != null:
			f.store_string(md + "\n")
			f.close()
	quit(0 if int(j.problems) == 0 and stray.is_empty() else 1)
