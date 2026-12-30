class_name FirstGameSetup
## 12-23 (docs/cloud-run-1223-firstgame.md): the guided first games as starts. Pure rules-side code: no nodes.
##
## A guided game is a game like any other, on the one small map no picker offers (data/maps/first_march.gd). Its rows are data
## (FirstGameData.SCENARIOS): who plays, which systems are on, and what stands where on turn 1. Nothing here changes a rule, a price or
## a number of a unit; it only sets the board, before turn 1, and GameState.validate checks the result like any start.
##
##   is_guided(state) -> bool             a game on that map
##   scenario_of(state, humans) -> String the row a running game plays: the one for the faction the person plays ("" for none), so a
##                                        loaded save needs no key of its own
##   config(scenario) -> Dictionary       the GameScreen config that starts it
##   prepare(state, scenario, errors)     sets the board; GameScreen.starting_state calls it


static func is_guided(state: GameState) -> bool:
	return state != null and state.map_id == FirstGameData.MAP


static func scenario_of(state: GameState, humans: Array) -> String:
	if not is_guided(state) or humans.size() != 1:
		return ""
	return FirstGameData.scenario_for(String(humans[0]))


static func config(scenario: String) -> Dictionary:
	var row: Dictionary = FirstGameData.SCENARIOS.get(scenario, {})
	if row.is_empty():
		return {}
	var human := String(row.human)
	var rival := String(row.rival)
	var out := {"players": [rival, human] if row.get("second", false) else [human, rival], "seed": int(row.seed), "ai": {rival: String(row.level)}, "map": FirstGameData.MAP,
		"builds": {human: RulerRules.preset_build(String(row.get("preset", RulerRules.balanced_preset(human)))), rival: RulerRules.preset_build(RulerRules.balanced_preset(rival))},
		"healing": MendData.default_rules()}
	for key in row.systems:
		out[key] = true
	out["deep_research"] = true  # 12-30 (Alex: "the older magic trees" in the tutorial): the guided games teach the trees a new game plays
	out["oath_track"] = true
	if out.get("sieges", false) and not LivelihoodRules.DEFAULT.is_empty():
		out["livelihoods"] = LivelihoodRules.DEFAULT  # 12-30: and the economy a new game plays
	out["led_march"] = true  # 12-30 (Alex): units march only when led, here as in a new game
	return out


## The scenario a config starts: its map, and the one seat a person plays. "" for every other config.
static func scenario_of_config(game_config: Dictionary) -> String:
	if String(game_config.get("map", "")) != FirstGameData.MAP:
		return ""
	var ai: Dictionary = game_config.get("ai", {}) if game_config.get("ai") is Dictionary else {}
	var humans := Array(game_config.get("players", [])).filter(func(f): return not ai.has(f))
	return FirstGameData.scenario_for(String(humans[0])) if humans.size() == 1 else ""


## Sets the board of `scenario` on a fresh state (turn 0). False, with plain reasons in `errors`, when the state can't take it.
static func prepare(state: GameState, scenario: String, errors = null) -> bool:
	var row: Dictionary = FirstGameData.SCENARIOS.get(scenario, {})
	if state == null or row.is_empty() or state.current_turn != 0:
		if errors is Array:
			errors.append("This guided game can't be set up.")
		return false
	for fid in row.sides:
		var side: Dictionary = row.sides[fid]
		var f := state.find_faction(String(fid))
		if f == null:
			continue
		f.gold = int(side.gold)
		for pid in side.get("lands", []):
			state.find_province(String(pid)).owner = f.id
			state.armies.assign(state.armies.filter(func(a): return a.location != String(pid)))
		_seat_armies(state, f, side.armies)
		if side.has("ruler_at"):
			RulerRules.ruler_army(state, f.id).location = String(side.ruler_at)
	for pid in row.get("incomes", {}):
		state.find_province(String(pid)).income = int(row.incomes[pid])  # a poor rival: it recruits slowly
	for pid in row.get("forts", {}):
		var p := state.find_province(String(pid))
		p.fort_level = int(row.forts[pid])
		p.walls = SiegeRules.walls_max(p.fort_level)
		p.has_fort = p.fort_level > 0
	for pid in row.get("garrisons", {}):
		var g := state.garrison_at(String(pid))
		if g != null:
			g.units = _units(state, IndependentData.FACTION_ID, row.garrisons[pid])
			g.commander = null
	return state.validate(errors)


## Replaces every army of `f` but its ruler's with the rows' armies. The first row keeps the start army's id and commander.
static func _seat_armies(state: GameState, f: Faction, rows: Array) -> void:
	var first: Army = null
	for a in state.armies:
		if a.owner == f.id and a.ruler == null:
			first = a
			break
	for i in rows.size():
		var r: Dictionary = rows[i]
		var a := first
		if i > 0 or a == null:
			a = Army.new()
			a.id = state.new_army_id(f.id)
			a.owner = f.id
			state.armies.append(a)
		a.location = f.capital if String(r.get("at", "")).is_empty() else String(r.at)
		a.units = _units(state, f.id, r.units)
		for u in a.units:
			u.current_hp = maxi(1, PortableMath.round_i(u.type.hp * (1.0 - float(r.get("hurt", 0.0)))))
		if not r.get("led", false):
			a.commander = null
		var kind := OfficerRules.kind(f, String(r.get("leader", "")))
		if kind != null and OfficerRules.led_march_on(state):  # 12-30: a second army the guide marches needs somebody to lead it
			a.commander = Unit.new(kind, f.id)
			a.commander.given_name = OfficerRules.next_name(state, f, kind)
		if a != first:
			a.flame = first.flame if first != null else -1  # a faction that keeps a flame: every host starts alike, so a merge costs none


static func _units(state: GameState, fid: String, type_ids: Array) -> Array[Unit]:
	var out: Array[Unit] = []
	var f := state.find_faction(fid)
	for id in type_ids:
		for ut in f.unit_types:
			if ut.id == String(id):
				out.append(Unit.new(ut, fid))
	return out
