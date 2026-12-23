extends SceneTree
## 12-22 (docs/cloud-run-1222-commanders.md): Alex's test of the command rule. The same twelve Crown Spearmen and Crossbowmen fight the
## same Clans host (four Tuskers, three Fangthrowers, a War Bear, a Warchief) three ways: as one great stack under one Knight Captain, as two armies of six each under its own Captain, and as
## one stack nobody leads; each with the command rule on and off. Prints how often the Crown wins of `--seeds` battles (default 200).
##   godot --headless --path . -s tools/balance/command_duel.gd -- --seeds 200
const CROWN := "kingdom"
const CLANS := "beasts"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[args.find("--seeds") + 1]) if args.has("--seeds") else 200
	for groups in [2, 3]:
		print("| the Crown's %d units | command rule on | off |" % (groups * 6))
		print("|---|---|---|")
		for shape in ["one stack, one Knight Captain", "armies of six, a Captain each", "one stack, no leader"]:
			var row := []
			for limit in [true, false]:
				OfficerRules.command_limit = limit
				var won := 0
				for i in seeds:
					won += int(_fight(i + 1, shape, groups))
				row.append("%d%%" % roundi(100.0 * won / seeds))
			print("| %s | %s | %s |" % [shape, row[0], row[1]])
		print("")
	OfficerRules.command_limit = true
	quit(0)


func _army(s: GameState, fid: String, at: String, types: Array, led: bool) -> Army:
	var a := Army.new()
	a.id = s.new_army_id(fid)
	a.owner = fid
	a.location = at
	var f := s.find_faction(fid)
	for t in types:
		a.units.append(Unit.new(TurnResolver.recruitable_type(f, String(t)), fid))
	if led:
		a.commander = Unit.new(f.commander_type, fid)
	s.armies.append(a)
	return a


## Whether the Crown holds its ground on game seed `n` with its twelve in `shape`.
func _fight(n: int, shape: String, groups: int = 2) -> bool:
	var s := GameState.create(n, [CROWN, CLANS], {"officers": true})
	s.armies.clear()
	var here := "crownkeep"
	var from: String = s.find_province(here).neighbors[0]
	var six := ["spearmen", "spearmen", "spearmen", "spearmen", "crossbowmen", "crossbowmen"]
	var all := []
	for g in groups:
		all.append_array(six)
	if shape.begins_with("armies"):
		for g in groups:
			_army(s, CROWN, here, six, true)
	else:
		_army(s, CROWN, here, all, not shape.ends_with("no leader"))
	# the foe: Clans warbands of five under a Warchief each (inside their own command, so only the Crown's shape is on trial),
	# one fewer than the Crown has groups of six plus a lone War Bear band, which makes the stack's battle a close one
	var band := ["tuskers", "tuskers", "fangthrowers", "fangthrowers", "war_bear"]
	var foes := []
	for g in groups - 1:
		foes.append(_army(s, CLANS, from, band, true))
	foes.append(_army(s, CLANS, from, ["tuskers", "tuskers", "war_bear"], false))
	var r := TurnResolver.resolve(s, {CLANS: foes.map(func(a): return MoveOrder.new(a.id, here))}, TurnResolver.seed_for_turn(s))
	for e in r.events:
		if String(e.type) == "battle":
			return String(e.numbers.winner) == CROWN
	return false
