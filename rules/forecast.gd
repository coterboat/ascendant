class_name Forecast
## Forecasts the orders UI shows before a player commits. Every number comes from the same
## TurnResolver functions the turn resolution uses, so a forecast can't disagree with the result
## except where it depends on what the other player does (called out in the text).


## Where and when a move arrives, or why it can't be given.
## `other_orders` are that faction's orders already given this turn (to catch a second move).
## Returns {"ok", "reason", "code", "from", "to", "via", "arrival_turn", "enemy_present", "would_capture",
## "text"}. `arrival_turn` is 1-based like every turn number players see (GameSession.turn_number()):
## an order given on turn current_turn + 1 resolves at its end, so the army is there at the start of
## turn current_turn + 2. A road move (King's Roads, `via` set) arrives in the same turn: "moves by the
## King's Roads through Highcrag and is at Westwatch at the start of turn N" (§2.3).
static func move(state: GameState, faction_id: String, order: MoveOrder, other_orders: Array = []) -> Dictionary:
	var ordered := {}
	for o in other_orders:
		if o is MoveOrder:
			ordered[o.army_id] = true
	var check := TurnResolver.check_move(state, faction_id, order, ordered)
	if check.is_empty():  # 12-30, the led march: beside the marches already ordered (a ruler with none yet goes along, OrdersController.rider)
		check = OfficerRules.march_refusal(state, state.find_army(order.army_id), order.to, other_orders)
	if not check.is_empty():
		return {"ok": false, "code": check.code, "reason": check.reason, "text": check.reason}
	var army := state.find_army(order.army_id)
	var here := state.find_province(army.location)
	var dest := state.find_province(order.to)
	var enemies := []
	var remembered := []  # M5-2: in a fog view, rivals only remembered there (ghosts): not there now, as far as you know
	for a in state.armies:
		if a.location == dest.id and a.owner != faction_id and not enemies.has(a.owner):
			if String(a.seen.get("level", "")) == FogData.MEMORY:
				if not remembered.has(a.owner):
					remembered.append(a.owner)
				continue
			enemies.append(a.owner)
	enemies.sort()
	var fog := is_fog_view(state)
	var veiled := fog and String(FogRules.sight(state, faction_id).get(dest.id, FogRules.VEILED)) == FogRules.VEILED
	var arrival := state.current_turn + 2
	# The army as the map and the turn report name it (TurnReportText.army_title), from where it stands.
	var label := RulerRules._cap(TurnReportText.army_title(state, army, false))
	var text := "%s moves from %s to %s and is there at the start of turn %d." % [label, here.name, dest.name, arrival]
	if order.is_road_move() and TurnResolver.road_rule(state, faction_id, order) == "forest_stride":
		# M4-2, Forest Stride (§4.8): a road move through a forest you own into another forest.
		text = "%s moves through the forest of %s (Forest Stride) and is at %s at the start of turn %d. On the way it never stops and never fights on a border; if an enemy army moves into %s too, you fight it there." % [
			label, state.find_province(order.via).name, dest.name, arrival, dest.name]
	elif order.is_road_move():
		text = "%s moves by the King's Roads through %s and is at %s at the start of turn %d. On the road it never stops and never fights on a border; if an enemy army moves into %s too, you fight it there." % [
			label, state.find_province(order.via).name, dest.name, arrival, dest.name]
	if army.ruler != null and not RiteRules.rite_of(state, faction_id).is_empty():  # 12-23
		text = "This breaks %s: your ruler has to stay at %s until it is done, and you could not begin again for %d turns. %s" % [
			RiteRules.rite_name(faction_id), here.name, RiteData.REST, text]
	var would_capture := false
	if state.sieges and dest.fort_level > 0:
		return _with_sight(state, faction_id, order, army,  # M3c: which row of §3.9
			_fort_move(state, faction_id, order, other_orders, army, here, dest, text, arrival), other_orders)
	var garrison := state.garrison_at(dest.id)
	var levy_line := DefenseRules.forecast_line(state, dest, faction_id, FogData.MEMORY)  # 12-22: "" where no levy would meet you
	var levy_said := false
	if garrison != null and enemies == [IndependentData.FACTION_ID]:
		# IND-1 (#142): a garrison never moves, so there is no border meeting to warn about.
		text += " %s holds it for the %s: a garrison never moves, so you fight a battle there and it defends (%s). Win, and %s is yours with %d gold per turn. Lose, and your army is destroyed while the garrison keeps its wounds: a garrison never heals, so a second attack meets fewer." % [
			RulerRules._cap(TurnReportText.army_name(state, garrison.id)), IndependentData.FACTION_NAME, defender_ground(dest), dest.name, dest.income]
	elif fog and not enemies.is_empty():
		text += " " + _fog_enemies_text(state, faction_id, dest, enemies, order.is_road_move())  # M5-2: what you can see there
	elif veiled:
		text += " " + _veiled_move_text(state, faction_id, dest, remembered)  # M5-2: out of sight: it may hold anything
	elif not enemies.is_empty():
		var names := []
		for fid in enemies:
			names.append(state.find_faction(fid).faction_name)
		if order.is_road_move():
			text += " %s has an army there: if it stays, you fight a battle and it defends (%s)." % [" and ".join(names), defender_ground(dest)]
		else:
			text += " %s has an army there: if it stays, you fight a battle and it defends (%s). If it moves toward you instead, you meet on the border, where nobody gets terrain." % [
				" and ".join(names), defender_ground(dest)]
	elif dest.owner != faction_id and not levy_line.is_empty():
		# 12-22 (province defense): no army, but its levy holds the ground.
		levy_said = true
		text += " No army holds %s, but %s It holds the ground (%s)." % [
			dest.name, levy_line.left(1).to_lower() + levy_line.substr(1), defender_ground(dest)]
		var delay := DefenseRules.delay_line(state, dest)
		text += " " + (delay if not delay.is_empty() else "Win, and %s is yours with %d gold per turn." % [dest.name, dest.income])
	elif dest.owner != faction_id:
		would_capture = true
		text += " %s is undefended: if no enemy army arrives too, you capture it and gain %d gold per turn." % [dest.name, dest.income]
		var raid := AscensionRules.capture_gold(state, faction_id, dest)  # M4-2: Raiding Parties
		if int(raid.gold) > 0:
			text = text.trim_suffix(".") + ", and %d gold at once (%s: %s)." % [int(raid.gold),
				AscensionRules.node_name(String(raid.node)), AscensionRules.times_text(int(raid.times))]
		text = _plunder_said(state, faction_id, dest, text)  # 12-30
	if not levy_line.is_empty() and not levy_said:
		text += " " + levy_line.replace("defends it", "fights beside them")  # 12-22: beside the armies there
	return _with_sight(state, faction_id, order, army, {"ok": true, "code": "", "reason": "", "from": here.id, "to": dest.id,
		"via": order.via, "arrival_turn": arrival, "enemy_present": not enemies.is_empty() or not levy_line.is_empty(),
		"would_capture": would_capture, "text": text}, other_orders)


## M3c (§9.2): the move forecast into a fort in a game with sieges says which row of §3.9 it will be, if the other
## side holds: a siege (and how fast the walls drop), a storm (with a storm order queued), the battle through the
## breach, a relief, an empty fort taken whole, your own fort, or (IND-1) a neutral fort whose Free Holds garrison holds
## the ground in the open. The odds come from battle_odds (the same plan).
## The result adds "siege_row": "besiege" | "storm" | "breach" | "relief" | "empty" | "own" | "holds".
static func _fort_move(state: GameState, fid: String, order: MoveOrder, others: Array, army: Army, here: Province, dest: Province,
		text: String, arrival: int) -> Dictionary:
	var out := {"ok": true, "code": "", "reason": "", "from": here.id, "to": dest.id, "via": order.via, "arrival_turn": arrival,
		"enemy_present": false, "would_capture": false, "text": text, "siege_row": ""}
	var garrison := SiegeRules.garrison(state, dest.id)
	var enemies := SiegeRules.besiegers(state, dest.id).filter(func(a): return a.owner != fid)
	if dest.owner == fid:
		if not enemies.is_empty():
			out.enemy_present = true
			out.siege_row = "relief"
			out.text += " It arrives outside the walls as a relief: it meets the %s siege lines there in the open, where nobody gets walls or ground, and it gets no cover." % \
				RulerRules._possessive(_faction_name(state, enemies[0].owner))
			if dest.walls > 0 and not garrison.is_empty():  # ticket 15: the whole garrison comes out beside it (SiegeRules.next_battle)
				out.text += " " + GARRISON_JOINS % [_count(garrison.size(), "army", "armies"), FortData.COVER_DEFENSE]
		else:
			out.siege_row = "own"
			out.text += " If an enemy army arrives there this turn too, you meet outside the walls, where nobody gets walls or ground."
			if dest.walls > 0 and not garrison.is_empty():
				out.text += " " + GARRISON_JOINS % [_count(garrison.size(), "army", "armies"), FortData.COVER_DEFENSE]
		return out
	var holds := state.garrison_at(dest.id)  # IND-1 (#142): a neutral fort's Free Holds garrison is not an owner's garrison
	if holds != null and dest.owner.is_empty():
		# MVP-3 (#177): SiegeRules.next_battle meets you in the open, and the garrison holds the ground: its terrain, no walls, no cover.
		out.enemy_present = true
		out.siege_row = "holds"
		out.text += " %s holds it for the %s: a garrison never moves, so you fight a battle there, in the open before the %s, and it defends (%s). Win, and %s is yours with %d gold per turn, and you can recruit there from turn %d. Lose, and your army is destroyed while the garrison keeps its wounds: a garrison never heals, so a second attack meets fewer." % [
			RulerRules._cap(TurnReportText.army_name(state, holds.id)), IndependentData.FACTION_NAME, SiegeRules.level_word(dest.fort_level),
			neutral_fort_ground(dest), dest.name, dest.income, arrival + FortData.CAPTURE_WAIT]
		return out
	if not garrison.is_empty() and dest.walls <= 0:
		out.enemy_present = true
		out.siege_row = "breach"
		out.text += " Its walls are down: you fight its garrison there at once, through the breach, in the open, where nobody gets the ground and the garrison keeps +%d cover." % \
			FortData.COVER_DEFENSE
		return out
	if not garrison.is_empty():
		out.enemy_present = true
		var storm := false
		for o in others:
			if o is SiegeOrder and o.is_storm() and o.province == dest.id:
				storm = true
		if storm:
			out.siege_row = "storm"
			out.text += " With your storm order it attacks the walls at once: the garrison defends with its walls (%d of %d: +%d defense) and its ground." % [
				dest.walls, SiegeRules.walls_max(dest.fort_level), SiegeRules.walls_defense(dest.walls)]
			return out
		out.siege_row = "besiege"
		var fc := siege(state, fid, dest.id, others + [order])
		out.text += " It doesn't fight there: it besieges %s. %s" % [dest.name, String(fc.text)]
		if order.via.is_empty() and not border_rivals(state, fid, dest.id).is_empty():
			# Newcomer round 3 (t13, t14): no battle at the walls, but an army inside may march out toward you (a swap, TurnResolver).
			out.text += " If an army inside marches out toward you instead, you meet on the border, where nobody gets walls or ground."
		return out
	var levy_line := DefenseRules.forecast_line(state, dest, fid, FogData.MEMORY)  # 12-22: an empty fort's levy meets you in the open
	if not levy_line.is_empty():
		out.siege_row = "levy"
		out.enemy_present = true
		out.text += " No army is inside, but %s You fight it in the open before the %s, where it holds the ground (%s) and gets no walls. Win, and you take the %s (walls %d of %d)." % [
			levy_line.left(1).to_lower() + levy_line.substr(1), SiegeRules.level_word(dest.fort_level), neutral_fort_ground(dest),
			SiegeRules.level_word(dest.fort_level), dest.walls, SiegeRules.walls_max(dest.fort_level)]
		return out
	out.siege_row = "empty"
	out.would_capture = true
	out.text += " Nobody is inside: you take the %s at %s unopposed (walls %d of %d), unless an enemy army arrives there too, and you can recruit there from turn %d." % [
		SiegeRules.level_word(dest.fort_level), dest.name, dest.walls, SiegeRules.walls_max(dest.fort_level), arrival + FortData.CAPTURE_WAIT]
	var raid := AscensionRules.capture_gold(state, fid, dest)  # M4-2: Raiding Parties
	if int(raid.gold) > 0:
		out.text += " Raiding Parties take %d gold at once." % int(raid.gold)
	out.text = _plunder_said(state, fid, dest, out.text)  # 12-30
	return out


## `text` with what the Clans would plunder at `dest` (LivelihoodRules), unchanged for everybody else.
static func _plunder_said(state: GameState, fid: String, dest: Province, text: String) -> String:
	var line := LivelihoodRules.forecast_text(state, fid, dest)
	return text if line.is_empty() else "%s %s" % [text, line]


## Sworn Vassals (§2.3): the neutral province that joins `faction_id` at the end of this turn, from the
## same RulerRules.vassal_picks the capture phase uses. The board is taken as it will stand if the
## moves in `orders` (the viewer's queued orders) all arrive and every other army holds: armies
## capture the empty provinces they move into, and every province with an army in it is out. `viewer`
## is who reads the text ("you" when it is `faction_id`). Returns {"ok", "province" (id or ""),
## "income", "contested_with" ([faction ids]), "text"}; "ok" is false without the mandate.
static func vassal(state: GameState, faction_id: String, orders: Array = [], viewer: String = "") -> Dictionary:
	var f := state.find_faction(faction_id)
	var law := LeaderRules.vassal_mandate(state, faction_id)  # 12-31: Sworn Vassals, or Fealty by Law
	var title := RulerRules.mandate_name(law)
	if f == null or not RulerRules.has_mandate(state, faction_id, law):
		return {"ok": false, "province": "", "income": 0, "contested_with": [], "text": "%s does not have Sworn Vassals." % (
			f.faction_name if f else "That faction")}
	var who := "you" if viewer.is_empty() or viewer == faction_id else f.faction_name
	if not LeaderRules.takes_vassals(state, faction_id):
		return {"ok": true, "province": "", "income": 0, "contested_with": [], "text":
			"%s: nobody swears fealty to %s this turn. It is every other turn, so the next is turn %d." % [title, who, state.current_turn + 2]}
	var board := projected_board(state, orders)
	var picks := RulerRules.vassal_picks(state, board.owners, board.occupied)
	if not picks.picks.has(faction_id):
		return {"ok": true, "province": "", "income": 0, "contested_with": [], "text":
			title + ": nobody swears fealty to %s this turn. No neutral province next to %s land can: %s." % [
				who, "your" if who == "you" else RulerRules._possessive(f.faction_name), _why_no_vassal(state, faction_id, board)]}
	var p := state.find_province(picks.picks[faction_id])
	var contested: Array = picks.contested.get(p.id, [])
	var others := []
	for fid in contested:
		if fid != faction_id:
			others.append(fid)
	if not others.is_empty():
		var names := []
		for fid in others:
			names.append(state.find_faction(fid).faction_name)
		return {"ok": true, "province": p.id, "income": p.income, "contested_with": others, "text":
			title + ": %s (%d gold) would swear fealty to %s, but the %s Sworn Vassals seeks it too, so it joins nobody this turn unless that changes." % [
				p.name, p.income, who, " and ".join(names.map(func(n): return RulerRules._possessive(n)))]}
	var unless := "unless an army ends the turn there"
	if is_fog_view(state):
		unless = "unless an army ends the turn there, or one you can't see stands there now"  # M5-2 (§2.10): it picks on the truth
	return {"ok": true, "province": p.id, "income": p.income, "contested_with": [], "text":
		title + ": %s (%d gold) swears fealty to %s at the end of this turn, %s." % [p.name, p.income, who, unless]}


## Why no neutral next to `fid`'s land would swear (vassal, above): there is none left, a faction's army stands there, or its holder is of
## the strongest kind, which never does. Players, round 2 (Clans): "Vassals has given me nothing since T6", and nothing told them why.
static func _why_no_vassal(state: GameState, fid: String, board: Dictionary) -> String:
	var proud := 0
	var taken := 0
	var sites := 0  # 12-31: Fealty by Law
	for p in state.provinces:
		if not str(board.owners.get(p.id, "")).is_empty() or not p.neighbors.any(func(n): return str(board.owners.get(n, "")) == fid):
			continue
		if board.occupied.has(p.id):
			taken += 1
		elif NeutralRules.never_swears(state, p):
			proud += 1
		elif not LeaderRules.may_swear(state, fid, p):
			sites += 1
	var parts := []
	if proud > 0:
		parts.append("%d %s held by a strong guard, which never swears" % [proud, "is" if proud == 1 else "are"])
	if sites > 0:
		parts.append("%d %s a fort, a landmark or a prize" % [sites, "has" if sites == 1 else "have"])
	if taken > 0:
		parts.append("%d %s an army in it" % [taken, "has" if taken == 1 else "have"])
	return ", and ".join(parts) if not parts.is_empty() else "none is left"


## The board after this turn's captures if the moves in `orders` arrive and every other army holds
## (the vassal forecast's assumption): {"owners": {province id: owner}, "occupied": {id: true}}. A
## province whose armies all belong to one faction becomes that faction's, as in the capture phase.
static func projected_board(state: GameState, orders: Array = []) -> Dictionary:
	var dest := {}
	for o in orders:
		if o is MoveOrder and state.find_army(o.army_id) != null:
			dest[o.army_id] = o.to
	var owners := {}
	for p in state.provinces:
		owners[p.id] = p.owner
	var factions_at := {}  # province id -> {faction id: true} after the projected moves
	for a in state.armies:
		if a.owner == IndependentData.FACTION_ID:
			continue  # IND-1: a garrison neither takes its province nor keeps a vassal out
		var at: String = dest.get(a.id, a.location)
		if not factions_at.has(at):
			factions_at[at] = {}
		factions_at[at][a.owner] = true
	var occupied := {}
	for pid in factions_at:
		occupied[pid] = true
		if factions_at[pid].size() == 1:
			owners[pid] = factions_at[pid].keys()[0]
	return {"owners": owners, "occupied": occupied}


## What holding `province` gives its defender in battle (RulesCodex "battle_terrain"), from the same
## AutoBattleResolver numbers the battle uses: "the forest gives it +2 defense".
static func defender_ground(province: Province) -> String:
	if province.fort_level > 0:
		return _fort_ground(province)  # M3c: walls instead of the flat fort bonus
	var bonus: Dictionary = AutoBattleResolver.TERRAIN.get(province.terrain, {})
	var defense: int = bonus.get("defense", 0)
	var attack: int = bonus.get("attack", 0)
	var parts := []
	if defense > 0:
		parts.append("+%d defense" % defense)
	if attack > 0:
		parts.append("+%d attack" % attack)
	var fort := "its fort gives +%d defense" % AutoBattleResolver.FORT_DEFENSE
	if parts.is_empty():
		var open := "open %s give no terrain bonus" % province.terrain
		return "%s, but %s" % [open, fort] if province.has_fort else open
	var verb := "give" if province.terrain.ends_with("s") else "gives"
	var ground := "the %s %s it %s" % [province.terrain, verb, " and ".join(parts)]
	return "%s, and %s" % [ground, fort] if province.has_fort else ground


## MVP-3 (#177): what the ground gives a neutral fort's Free Holds garrison in a game with sieges: its terrain, and
## nothing from the fort ("the hills give it +1 defense and +1 attack, but its keep gives it nothing: no walls, no cover").
static func neutral_fort_ground(province: Province) -> String:
	var bonus: Dictionary = AutoBattleResolver.TERRAIN.get(province.terrain, {})
	var parts := []
	if int(bonus.get("defense", 0)) > 0:
		parts.append("+%d defense" % int(bonus.defense))
	if int(bonus.get("attack", 0)) > 0:
		parts.append("+%d attack" % int(bonus.attack))
	var level := SiegeRules.level_word(province.fort_level)
	if parts.is_empty():
		return "open %s give no terrain bonus, and its %s gives it nothing: no walls, no cover" % [province.terrain, level]
	return "the %s %s it %s, but its %s gives it nothing: no walls, no cover" % [province.terrain,
		"give" if province.terrain.ends_with("s") else "gives", " and ".join(parts), level]


## M3c (§4.1): what a fort's ground gives in a game with sieges: its terrain and walls only to a stormed garrison.
## "the hills give it +1 defense and +1 attack, and its walls (6 of 6) +4 defense, but only if stormed".
static func _fort_ground(province: Province) -> String:
	var bonus: Dictionary = AutoBattleResolver.TERRAIN.get(province.terrain, {})
	var parts := []
	if int(bonus.get("defense", 0)) > 0:
		parts.append("+%d defense" % int(bonus.defense))
	if int(bonus.get("attack", 0)) > 0:
		parts.append("+%d attack" % int(bonus.attack))
	var top := SiegeRules.walls_max(province.fort_level)
	var walls := "its walls (%d of %d) +%d defense" % [province.walls, top, SiegeRules.walls_defense(province.walls)] if province.walls > 0 \
		else "its walls are down"
	if parts.is_empty():
		return "open %s give no terrain bonus, and %s, but only if stormed" % [province.terrain, walls] if province.walls > 0 \
			else "open %s give no terrain bonus, and %s" % [province.terrain, walls]
	var verb := "give" if province.terrain.ends_with("s") else "gives"
	if province.walls <= 0:
		return "the %s %s it %s only in a storm, and %s" % [province.terrain, verb, " and ".join(parts), walls]
	return "the %s %s it %s, and %s, but only if stormed" % [province.terrain, verb, " and ".join(parts), walls]


## Odds of `faction_id` attacking `province_id` with the armies `army_ids` (RulesCodex "battle_odds"):
## the real AutoBattleResolver fought on fixed internal seeds against the enemy armies there now,
## which defend and get the terrain. Returns {"ok", "text", and when ok: "win_rate", "wins",
## "samples", "label" ("likely win" | "close" | "likely loss"), "reasons"}.
## In a game with rulers (M2-2) the battle reads `state`, so every side's mandates count, a ruler's army
## among `army_ids` (or among the defenders) fights in its rank, and the Great Thornmane's Dread works:
## the sacrifice preview (sacrifice) fights its queued attacks again on the state after the sacrifice.
## M3c (S-2): at a fort in a game with sieges the odds fight SiegeRules.next_battle's plan (_plan_odds), so they
## read the walls and the open-battle rule; where no battle happens (the armies would besiege) "ok" is false and
## "code" is "siege".
static func battle_odds(state: GameState, faction_id: String, army_ids: Array, province_id: String,
		samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var province := state.find_province(province_id)
	if province == null:
		return {"ok": false, "text": "That is not a province on the map."}
	var by_faction := {faction_id: []}
	for id in army_ids:
		var a := state.find_army(id)
		if a != null and a.owner == faction_id:
			by_faction[faction_id].append(a)
	if by_faction[faction_id].is_empty():
		return {"ok": false, "text": "None of those armies can attack."}
	var defenders := []
	for a in state.armies:
		if a.location == province_id and a.owner != faction_id:
			if not by_faction.has(a.owner):
				by_faction[a.owner] = []
				defenders.append(a.owner)
			by_faction[a.owner].append(a)
	# 12-22 (province defense): the province's levy fights on its owner's side and holds the ground; at a fort only when the
	# owner has no army there, and then in the open (TurnResolver._levy_battle).
	var levy := DefenseRules.levy_against(state, province_id, faction_id, FogData.MEMORY)
	if levy != null and DefenseRules.at_fort(state, province) and not defenders.is_empty():
		levy = null  # other armies meet at the empty fort first (SiegeRules.next_battle); not forecast with the levy
	if levy != null:
		if not by_faction.has(levy.owner):
			by_faction[levy.owner] = []
			defenders.append(levy.owner)
		by_faction[levy.owner].append(levy)
	if defenders.is_empty():
		return {"ok": false, "text": "No enemy army is in %s, so there is no battle to forecast." % province.name}
	if state.sieges and province.fort_level > 0 and levy == null:
		# M3c (§9.2): at a fort the battle is whatever SiegeRules.next_battle plans, fought as a chain on each seed.
		var moves := []
		for a in by_faction[faction_id]:
			if a.location != province_id:
				moves.append(MoveOrder.new(a.id, province_id))
		var odds := _plan_odds(state, faction_id, province_id, moves, {"storms": {}, "sallies": {}}, -1, samples)
		if not odds.ok and odds.get("siege", false):
			odds["code"] = "siege"
			odds["text"] = "No battle this turn: the walls of %s stand and a garrison is inside, so your armies besiege it instead of fighting. Order a storm to attack the walls." % province.name
		return odds
	var fids: Array = by_faction.keys()
	fids.sort()
	var sides := []
	for fid in fids:
		sides.append({"faction": fid, "armies": by_faction[fid]})
	var ctx := {"kind": "province", "defender": defenders[0] if defenders.size() == 1 else "", "province": province,
		"province_ids": [province_id], "state": state}
	if levy != null:
		ctx.defender = levy.owner
	var odds := _estimate(sides, ctx, faction_id, samples)
	odds["ok"] = true
	if levy != null:
		odds["levy"] = levy.units.size()
	return odds


## A raid from the den at `from` on `to` (12-30, DenRules): {"ok", "text", "odds"}, odds {} where nobody you can see would fight it. `with` are armies of the same
## people that march there this turn: they fight beside the raiders, and then take the land and do the eating.
static func raid(state: GameState, faction_id: String, from: String, to: String, with: Array = [], samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var why := DenRules.check_raid(state, faction_id, from, to)
	if not why.is_empty():
		return {"ok": false, "code": why.code, "text": why.reason, "odds": {}}
	var target := state.find_province(to)
	var band := DenRules.band(state, state.find_province(from), to)
	state.armies.append(band)  # for the odds alone, and taken out again
	var odds := battle_odds(state, faction_id, [band.id] + with, to, samples)
	state.armies.erase(band)
	var text := DenRules.raid_text(state, state.find_province(from), target)
	if not with.is_empty():
		text = "%s from %s strike %s beside your army, which takes the land if you win. They come home this turn, and the den is empty while they are out." % [
			DenRules.people(band.units.size()), state.find_province(from).name, target.name]
	if bool(odds.get("ok", false)):
		text += " Somebody is there to stop them: %s." % odds_words(odds)
	elif is_fog_view(state) and FogView.vision_level(state, faction_id, to, {}) == FogRules.VEILED:
		odds = {}
		text += " You can't see who is there."
	else:
		odds = {}
		text += " Nobody is there now to stop them."
	return {"ok": true, "text": text, "odds": odds}


## Newcomer round 3 (t13, t14): "Blackwood: besiege, no battle this turn", and the army inside marched out toward the player and
## the two met on the border. The rivals' armies standing in `to_id` that could march the other way, as `army_ids` (`faction_id`'s
## one-step marches from `from_id` into `to_id`) march in: every army there you can see (a remembered ghost is not there as far as
## you know) and never a Free Holds garrison, which never moves. [] when there are none.
static func border_rivals(state: GameState, faction_id: String, to_id: String) -> Array:
	var out := []
	for a in state.armies:
		if a.location == to_id and a.owner != faction_id and a.owner != IndependentData.FACTION_ID \
				and String(a.seen.get("level", "")) != FogData.MEMORY and may_march(state, a):  # 12-30: units nobody leads don't come
			out.append(a)
	return out


## The odds of the battle on the border between `from_id` and `to_id` if every rival army there (border_rivals) marches toward
## `from_id` while `army_ids` march in: TurnResolver fights a swap as one border battle, where nobody defends and nobody gets
## terrain, walls or cover. battle_odds' shape, plus "border": true; {"ok": false} when nobody there could march toward you.
## Under fog it is fought on what you can see (a rival's unknown spells assumed, as view_odds does), with "top" and "top_count"
## for the top of a glimpsed range.
static func border_odds(state: GameState, faction_id: String, army_ids: Array, from_id: String, to_id: String,
		samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var ours := []
	for id in army_ids:
		var a := state.find_army(String(id))
		if a != null and a.owner == faction_id and a.location == from_id:
			ours.append(a)
	if ours.is_empty() or border_rivals(state, faction_id, to_id).is_empty():
		return {"ok": false, "text": "No army there could march toward you."}
	var fog := is_fog_view(state)
	var seen: GameState = assume_spells(state, faction_id, to_id).state if fog else state
	var odds := _border_fight(seen, faction_id, army_ids, from_id, to_id, samples)
	if fog and String(FogRules.sight(state, faction_id).get(to_id, FogRules.VEILED)) == FogRules.GLIMPSE:
		var top_state := top_of_range(seen, faction_id, to_id)
		if top_state != seen:
			var top := _border_fight(top_state, faction_id, army_ids, from_id, to_id, samples)
			if bool(top.get("ok", false)):
				odds["top"] = top
				var n := 0
				for a in border_rivals(top_state, faction_id, to_id):
					n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
				odds["top_count"] = n
	return odds


static func _border_fight(state: GameState, faction_id: String, army_ids: Array, from_id: String, to_id: String, samples: int) -> Dictionary:
	var by_faction := {faction_id: []}
	for id in army_ids:
		var a := state.find_army(String(id))
		if a != null and a.owner == faction_id and a.location == from_id:
			by_faction[faction_id].append(a)
	for a in border_rivals(state, faction_id, to_id):
		if not by_faction.has(a.owner):
			by_faction[a.owner] = []
		by_faction[a.owner].append(a)
	var fids: Array = by_faction.keys()
	fids.sort()
	var sides := []
	for fid in fids:
		sides.append({"faction": fid, "armies": by_faction[fid]})
	var ends := [from_id, to_id]
	ends.sort()
	var ctx := {"kind": "border", "defender": "", "province": null, "province_ids": ends, "state": state}
	var odds := _estimate(sides, ctx, faction_id, samples)
	odds["ok"] = true
	odds["border"] = true
	return odds


# --- who else can get there (newcomer round 6) ------------------------------------------------------------------
# Newcomer round 6 (t29): "Redfallow: undefended, capture it, +9 gold a turn if no enemy arrives too" while the Clans' ruler and six
# armies stood next door, in sight; the army of 56 died that turn. Likewise a siege at Oakenshaw "likely win 24/24", wiped by a Clans army
# arriving the same turn. A march forecast now names the rival armies one step from where it goes and fights them as if they all came.
# It reads only the board it is given (a fog view: what you see, and the ghosts you remember), so it never says more than you know.

## The rival armies that could march into `to_id` this turn as `faction_id`'s armies do: every army of another faction one step away
## (a neighbouring province), seen or remembered, never a Free Holds garrison (it never moves). Sorted by id. [] for none.
static func arrivals(state: GameState, faction_id: String, to_id: String) -> Array:
	var p := state.find_province(to_id) if state != null else null
	if p == null:
		return []
	var out := []
	for a in state.armies:
		if a.owner == faction_id or a.owner == IndependentData.FACTION_ID or a.location == to_id:
			continue
		if p.neighbors.has(a.location) and may_march(state, a):  # 12-30: units nobody leads don't come
			out.append(a)
	out.sort_custom(func(x, y): return x.id < y.id)
	return out


## The fighters of `a`: its units, its commander and its ruler.
static func fighters_of(a: Army) -> int:
	return a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)


## "the Clans' army (~30)" for one army, "the Clans' ruler (~6)" for a ruler's; for several, the total and how many, "the Clans' ~122 in 2
## armies" (newcomer round 9, t36: "the Clans' ruler (~1) + 1 more" hid an army of about 121 in the "+1 more"; the armies one by one are
## in the hover, arrivals_words), short enough for a glance line. Always rough ("~"): under fog it is what you glimpse or remember, and a
## march can bring more.
static func arrivals_short(state: GameState, rivals: Array) -> String:
	if rivals.is_empty():
		return ""
	if rivals.size() == 1:
		var one: Army = rivals[0]
		return "%s %s (~%d)" % [RulerRules._possessive(TurnReportText.faction_short(state, one.owner)),
			"ruler" if one.ruler != null else "army", fighters_of(one)]
	var n := 0
	var owners := []
	for a in rivals:
		n += fighters_of(a)
		if not owners.has(a.owner):
			owners.append(a.owner)
	var who := RulerRules._possessive(TurnReportText.faction_short(state, String(owners[0]))) if owners.size() == 1 else "rivals'"
	return "%s ~%d in %d armies" % [who, n, rivals.size()]


## What those armies amount to in words, for a paragraph: "the Thornmane Clans' ruler's army at Fangridge (about 30 fighters) and an army
## of the Thornmane Clans at Grimtor (about 12 fighters)"; a remembered one says when you saw it.
static func arrivals_words(state: GameState, rivals: Array) -> String:
	var parts := []
	for a in rivals:
		var at := state.find_province(a.location)
		var fname := _faction_name(state, a.owner)
		var who := ("%s ruler's army" % RulerRules._possessive("the " + fname)) if a.ruler != null else "an army of the %s" % fname
		var seen := ""
		if String(a.seen.get("level", "")) == FogData.MEMORY:
			seen = ", as you last saw it %s" % seen_when(state, int(a.seen.get("turn", 0)))
		elif String(a.seen.get("level", "")) == FogRules.GLIMPSE:
			seen = ", as far as you can see"
		parts.append("%s at %s (about %d %s%s)" % [who, at.name if at != null else "a place nearby", fighters_of(a),
			"fighter" if fighters_of(a) == 1 else "fighters", seen])
	return RulerRules._and_list(parts)


## The battle at `to_id` if every army of arrivals() marched in this turn beside `army_ids` (`faction_id`'s marching armies; yours already
## there join them): rivals standing there now hold and defend it (but a garrison behind standing walls stays inside, so the meeting is
## outside them, where nobody defends); otherwise everyone arrives and nobody defends. battle_odds' shape plus "arrivals" (the army ids)
## and "safe" (true, with no battle fought, when what you bring is so much stronger, DANGER_SAFE_RATIO, that it could not be a loss);
## {"ok": false} when nobody could come. A forecast only: the rivals may march elsewhere, and resolution never reads it.
static func arrival_odds(state: GameState, faction_id: String, army_ids: Array, to_id: String,
		samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var p := state.find_province(to_id) if state != null else null
	var rivals := arrivals(state, faction_id, to_id)
	if p == null or rivals.is_empty():
		return {"ok": false}
	var ours := []
	for id in army_ids:
		var a := state.find_army(String(id))
		if a != null and a.owner == faction_id and not ours.has(a):
			ours.append(a)
	for a in state.armies:
		if a.owner == faction_id and a.location == to_id and not ours.has(a):
			ours.append(a)
	if ours.is_empty():
		return {"ok": false}
	var walls_up := state.sieges and p.fort_level > 0 and p.walls > 0
	var inside: Array = SiegeRules.garrison(state, to_id) if walls_up else []
	# Newcomer round 8 (t14, t16) and ticket 15 (the owner's ruling, 2026-12-11): at your own fort with its walls standing, your armies
	# already there are its garrison, inside the walls, and an army marching in arrives outside them (SiegeRules.next_battle: a relief).
	# Rivals who come meet it there in the open, and the whole garrison comes out to fight beside it, keeping its cover (from_inside).
	var garrison_out := walls_up and p.owner == faction_id and not inside.is_empty()
	var by_faction := {faction_id: ours}
	var holders := []
	for a in state.armies:
		if a.location != to_id or a.owner == faction_id or String(a.seen.get("level", "")) == FogData.MEMORY or inside.has(a):
			continue
		if not by_faction.has(a.owner):
			by_faction[a.owner] = []
		(by_faction[a.owner] as Array).append(a)
		if not holders.has(a.owner) and not (walls_up and p.owner == faction_id):
			holders.append(a.owner)  # besiegers outside your walls hold nothing: the battle there is in the open
	for a in rivals:
		if not by_faction.has(a.owner):
			by_faction[a.owner] = []
		(by_faction[a.owner] as Array).append(a)
	var ids: Array = rivals.map(func(a): return a.id)
	var mine := 0.0
	var theirs := 0.0
	for fid in by_faction:
		for a in by_faction[fid]:
			if fid == faction_id:
				mine += float(ArmyValue.of_army(a, state))
			else:
				theirs += float(ArmyValue.of_army(a, state))
	var inside_n := 0
	for a in inside:
		inside_n += fighters_of(a)
	if theirs <= 0.0 or mine / theirs >= DANGER_SAFE_RATIO:
		return {"ok": true, "safe": true, "arrivals": ids, "garrison_out": garrison_out, "inside": inside_n}
	var fids: Array = by_faction.keys()
	fids.sort()
	var sides := []
	for fid in fids:
		sides.append({"faction": fid, "armies": by_faction[fid]})
	var ctx := {"kind": "province", "defender": holders[0] if holders.size() == 1 else "", "province": p, "province_ids": [to_id],
		"state": state}
	if walls_up and p.owner == faction_id:
		ctx["siege"] = SiegeRules.siege_block(state, p, SiegeRules.OPEN, "relief_sally" if garrison_out else "empty", fids,
			inside if garrison_out else [])
	var odds := _estimate(sides, ctx, faction_id, samples)
	odds["ok"] = true
	odds["safe"] = false
	odds["arrivals"] = ids
	odds["garrison_out"] = garrison_out
	odds["inside"] = inside_n
	var n := 0
	for a in ours:
		n += fighters_of(a)
	odds["fighters"] = n
	return odds


## Newcomer round 8 and ticket 15: what happens to an army marching into its own fort when rivals come (SiegeRules.next_battle, a relief
## with the garrison beside it), for the forecast; the province, its garrison ("14 fighters") and the cover fill it in.
const GARRISON_RULE := "The walls of %s stand and its garrison (%s) is inside, so an army marching in arrives outside the walls as a relief: whoever is there or comes this turn meets it in the open, and the whole garrison comes out to fight beside it, keeping +%d cover from its fort; the arriving army gets none. If they lose, the garrison that came out falls too."

## Ticket 15: the move forecast's sentence for a march into your own walled fort with a garrison inside (_fort_move), filled with the
## garrison's armies ("2 armies") and the cover.
const GARRISON_JOINS := "If an enemy is there or arrives too, the garrison (%s, your ruler's too if inside) comes out to fight beside it, with +%d cover; if they lose, the garrison that came out falls too."


## The paragraph's sentence for arrival_odds: who is next door and what it would be if they all came. "" when nobody could come.
static func arrivals_text(state: GameState, faction_id: String, to_id: String, odds: Dictionary) -> String:
	if not bool(odds.get("ok", false)):
		return ""
	var p := state.find_province(to_id)
	var rivals := arrivals(state, faction_id, to_id)
	if rivals.is_empty() or p == null:
		return ""
	var text := "Next door, %s could march into %s this turn too." % [arrivals_words(state, rivals), p.name]
	if bool(odds.get("garrison_out", false)):
		text += " " + GARRISON_RULE % [p.name, _count(int(odds.get("inside", 0)), "fighter"), FortData.COVER_DEFENSE]
	if bool(odds.get("safe", false)):
		return text + " If they all came, what you bring is far stronger than what you can see of them."
	if bool(odds.get("garrison_out", false)):
		text += " If they all came, your arriving army and the garrison would fight them together: %s." % odds_text(odds)
	else:
		text += " If they all came%s, you would fight them there: %s." % [
			"" if int(odds.get("top_count", 0)) <= 0 else ", and were the most you glimpsed (%d with those already there)" % int(odds.top_count), odds_text(odds)]
	if loss_risky(odds):
		text += " " + LOSS_WARNING
	if is_fog_view(state):
		text += " This counts only the armies you can see or remember."
	return text


## Gold cost of one unit of `unit_type_id` for `faction_id`, or -1 if they can't recruit it.
static func recruit_cost(state: GameState, faction_id: String, unit_type_id: String) -> int:
	return TurnResolver.recruit_cost(state, faction_id, unit_type_id)


## The recruit forecast for one `unit_type_id` (M4-2, §9.4): its price and the hp it arrives with, from the
## same TurnResolver.price_recruits the recruitment phase pays with (Blood Levy: a fifth off the price and
## a fifth of its hp missing). `orders` are the faction's queued orders (a queued sacrifice counts).
## Returns {"ok", "reason", "unit_type", "name", "price", "price_text", "hp", "max_hp", "text"}.
static func recruit(state: GameState, faction_id: String, unit_type_id: String, orders: Array = []) -> Dictionary:
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var f := view.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id) if f else null
	if ut == null:
		return {"ok": false, "reason": "That is not a unit you can recruit.", "text": "That is not a unit you can recruit."}
	var priced := TurnResolver.price_recruits(view, faction_id, [RecruitOrder.new(unit_type_id)])
	var r: Dictionary = priced.results[0]
	var max_hp := int(RulerRules.unit_stats(view, faction_id, unit_type_id).hp)
	var hp := AscensionRules.arrival_hp(view, faction_id, ut, max_hp)
	var text := "%s: %s, arriving with %d of %d hit points." % [ut.name, RulerRules.price_text(view, faction_id, ut), hp, max_hp]
	if hp < max_hp:
		text = "%s: %s. %s" % [ut.name, RulerRules.price_text(view, faction_id, ut),
			AscensionRules.arrival_text(ut, hp, max_hp, AscensionRules.blood_levy_divisor(view, faction_id))]
	return {"ok": bool(r.ok), "reason": String(r.get("reason", "")), "unit_type": ut.id, "name": ut.name,
		"price": RulerRules.recruit_price(view, faction_id, ut), "price_text": RulerRules.price_text(view, faction_id, ut),
		"hp": hp, "max_hp": max_hp, "text": text}


## Gold left after the given recruit orders, paid in order, plus the income expected at the end of
## the turn if no provinces change hands. Rejected recruits are listed with their reasons.
## Prices are the recruitment phase's (Muster Grounds included) and the income is the income phase's
## (Heavy Tithes and Royal Court included). `move_orders` may hold the faction's queued moves: Royal
## Court then counts where the ruler ends the turn (in a province you own now).
## Returns {"gold_now", "spent", "gold_after", "income", "gold_next_turn", "results", "text"}.
static func gold_after_recruits(state: GameState, faction_id: String, recruit_orders: Array, move_orders: Array = [],
		reserved: int = 0) -> Dictionary:
	var priced := TurnResolver.price_recruits(state, faction_id, recruit_orders, null, reserved)
	var joining := 0  # 12-23: the recruits these orders bring count for this turn's upkeep (engines don't)
	for i in recruit_orders.size():
		if recruit_orders[i] is RecruitOrder and i < priced.results.size() and bool(priced.results[i].ok):
			var ut := TurnResolver.recruitable_type(state.find_faction(faction_id), recruit_orders[i].unit_type_id)
			joining += 0 if SiegeRules.is_engine(ut) else UpkeepRules.weight(state, ut)
	var inc := TurnResolver.income_of(state, faction_id, ruler_destination(state, faction_id, move_orders), joining)
	var income: int = inc.total
	var text := "Gold %d, recruits cost %d, leaving %d. Income +%d if no provinces change hands, so %d next turn." % [
		priced.gold_before, priced.spent, priced.gold_after, income, priced.gold_after + income]
	if reserved > 0:
		# M5-6: queued gold-paid rituals are paid first, in the rituals phase, so recruits are priced from what they leave.
		text = "Gold %d; your queued rituals take %d first (rituals resolve before recruits), and recruits cost %d, leaving %d. Income +%d if no provinces change hands, so %d next turn." % [
			priced.gold_before + reserved, reserved, priced.spent, priced.gold_after, income, priced.gold_after + income]
	if state.sieges:
		# M3c (§9.2): the gold forecast names cut-off and besieged provinces, on both sides.
		for part in [TurnResolver.income_modifiers_text(state, faction_id, inc, "ends the turn"), TurnResolver.siege_income_text(state, faction_id, inc)]:
			if not String(part).is_empty():
				text += " %s" % part
	elif not inc.modifiers.is_empty():
		text += " %s" % TurnResolver.income_modifiers_text(state, faction_id, inc, "ends the turn")
	for r in priced.results:
		if not r.ok:
			text += " Not recruited: %s" % r.reason
	return {"gold_now": priced.gold_before + reserved, "rituals": reserved, "spent": priced.spent, "gold_after": priced.gold_after,
		"income": income, "gold_next_turn": priced.gold_after + income, "results": priced.results, "joining": joining, "text": text}


## {faction id: province id} for the faction's ruler when one of `move_orders` moves its army ({}
## otherwise): where the ruler ends the turn, for Royal Court in an income forecast.
static func ruler_destination(state: GameState, faction_id: String, move_orders: Array) -> Dictionary:
	var army := RulerRules.ruler_army(state, faction_id)
	if army == null:
		return {}
	for o in move_orders:
		if o is MoveOrder and o.army_id == army.id:
			return {faction_id: o.to}
	return {}


# --- mid-game sacrifice (M2-6, #34; design/M2_RULER.md §2.4) -----------------------------------------
# The sacrifice dialog's preview. "after" is read from the same copy the sacrifice phase and the order
# checks use (RulerRules.with_sacrifice), so the preview's numbers are the ones the turn resolves with.

## A faction's own numbers this turn on `state`: what the sacrifice preview shows before → after, and
## what its tests compare with the resolved turn. `orders` are the faction's queued orders (Royal Court
## counts where the ruler ends the turn). Returns {"kept_power", "mandates", "ruler_alive", "ruler"
## ({} without a living ruler on the map, otherwise "name", "hp", "max_hp", "attack", "defense",
## "morale", "ability_name", "ability_rank", "ability_value", "ability_effect"), "units" ({unit type id:
## {"name", "hp", "attack", "defense", "cost"}}, the roster and the commander with mandates and prices),
## "unit_hp" ({army id: [current hp of each regular unit]}), "income" (what the income phase pays this
## turn if no provinces change hands), "field_recruits" (Warband Muster's limit)}.
static func faction_numbers(state: GameState, faction_id: String, orders: Array = []) -> Dictionary:
	var f := state.find_faction(faction_id)
	if f == null:
		return {}
	var ruler := {}
	var unit := RulerRules.ruler_unit(state, faction_id)
	if RulerRules.has_living_ruler(state, faction_id) and unit != null:
		var s := RulerRules.ruler_stats(f.ruler_type, f.kept_power, f.ruler_generation)
		ruler = {"name": s.name, "hp": unit.current_hp, "max_hp": unit.type.hp, "attack": unit.type.attack,
			"defense": unit.type.defense, "morale": s.morale, "ability_name": s.ability_name, "ability_rank": s.ability_rank,
			"ability_value": s.ability_value, "ability_effect": RulerRules.ability_effect(f.ruler_type, s.ability_rank)}
	var units := {}
	var types: Array = f.unit_types.duplicate()
	types.append_array(OfficerRules.kinds(f))  # 12-22: hired commanders' kinds
	for ut in types:
		var us := RulerRules.unit_stats(state, faction_id, ut.id)
		units[ut.id] = {"name": us.name, "hp": us.hp, "attack": us.attack, "defense": us.defense, "cost": us.cost}
	var unit_hp := {}
	for a in state.armies:
		if a.owner == faction_id and not a.units.is_empty():
			unit_hp[a.id] = a.units.map(func(u): return u.current_hp)
	var income := TurnResolver.income_of(state, faction_id, ruler_destination(state, faction_id, orders))
	return {"kept_power": f.kept_power if f.has_ruler() else 0, "mandates": f.mandates.duplicate(),
		"ruler_alive": not ruler.is_empty(), "ruler": ruler, "units": units, "unit_hp": unit_hp, "income": int(income.total),
		"field_recruits": RulerRules.field_recruit_limit(state, faction_id)}


## Every mandate on `faction_id`'s list as the sacrifice dialog lists it: [{"mandate", "name", "cost"
## (by sacrifice), "price", "effect", "owned", "ok", "code", "reason"}], in the build screen's order.
## `orders` are the faction's queued orders: a queued Sacrifice order makes every other one wait a turn.
static func sacrifice_options(state: GameState, faction_id: String, orders: Array = []) -> Array:
	var queued := RulerRules.queued_sacrifice(orders)
	var already: String = queued.mandate_id if queued != null else ""
	var out := []
	for mid in RulerRules.available_mandates(faction_id, state):  # M4-2: plus the mandates a transformation opened
		var check := RulerRules.sacrifice_check(state, faction_id, mid, already if mid != already else "")
		if mid == already:
			check = {"code": "queued", "reason": "Queued this turn. Cancel the order in your orders list to choose another mandate."}
		out.append({"mandate": mid, "name": RulerRules.mandate_name(mid), "cost": RulerRules.sacrifice_cost(mid),
			"price": RulerRules.mandate_cost(mid), "effect": String(RulerRules.mandate_data(mid).get("effect", "")),
			"owned": RulerRules.has_mandate(state, faction_id, mid), "ok": check.is_empty(),
			"code": String(check.get("code", "")), "reason": String(check.get("reason", ""))})
	return out


## The sacrifice dialog's preview (§2.4): what sacrificing for `mandate_id` changes in `faction_id`'s own
## numbers this turn, before → after. `orders` are the faction's other queued orders (a queued Sacrifice
## order among them is left out: the preview stands in for it). "before" is faction_numbers on `state`,
## "after" on RulerRules.with_sacrifice, the copy the sacrifice phase and the order checks use, so the
## after numbers are what the turn resolves with. Returns {"ok", "code", "reason", "mandate", "name",
## "cost", "price", "premium", "effect", "before", "after", "rows": [{"key", "label", "before", "after",
## "codex", "breakdown"}], "effects": [plain lines for what has no number], "odds": [{"province", "name",
## "before", "after"}] (every queued attack fought again), "dropped": [queued orders it would remove,
## as plain lines], "text"}. Illegal: "ok" false, with the rules' "code" and "reason".
static func sacrifice(state: GameState, faction_id: String, mandate_id: String, orders: Array = []) -> Dictionary:
	var others := orders.filter(func(o): return not (o is SacrificeOrder))
	var md := RulerRules.mandate_data(mandate_id)
	var out := {"ok": false, "code": "", "reason": "", "mandate": mandate_id, "name": RulerRules.mandate_name(mandate_id),
		"cost": RulerRules.sacrifice_cost(mandate_id), "price": RulerRules.mandate_cost(mandate_id),
		"premium": MandateData.SACRIFICE_PREMIUM, "effect": String(md.get("effect", "")), "before": {}, "after": {},
		"rows": [], "effects": [], "odds": [], "dropped": [], "text": ""}
	var check := RulerRules.sacrifice_check(state, faction_id, mandate_id)
	if not check.is_empty():
		out.code = check.code
		out.reason = check.reason
		out.text = check.reason
		return out
	var after_state := RulerRules.with_sacrifice(state, faction_id, mandate_id)
	var before := faction_numbers(state, faction_id, others)
	var after := faction_numbers(after_state, faction_id, others)
	out.ok = true
	out.before = before
	out.after = after
	out.rows = _sacrifice_rows(after_state, faction_id, mandate_id, before, after)
	out.effects = _sacrifice_effects(after_state, faction_id, mandate_id, others)
	out.odds = _sacrifice_odds(state, after_state, faction_id, others)
	for d in OrderBook.recheck(state, faction_id, others + [SacrificeOrder.new(mandate_id)]).dropped:
		out.dropped.append(String(d.text).replace(" removed: ", " would be removed: "))
	out.text = "%s gives up %d power for %s (%d, +%d for a mid-game sacrifice): kept power %d → %d. It happens first in the turn, so it already counts in this turn's moves, battles, recruits and income." % [
		RulerRules._cap(RulerRules.current_name(state, faction_id)), out.cost, out.name, out.price, out.premium,
		int(before.kept_power), int(after.kept_power)]
	return out


## What a mandate does for `faction_id` right now, in plain words (§7.1: every mandate name says what it
## changes for you), from the rules the turn uses. For a mandate the faction doesn't own yet, pass the
## state after the sacrifice that would buy it. `orders` are its queued orders (Sworn Vassals' forecast);
## `viewer` is who reads it: "you" when it is `faction_id` (or ""), the faction's name otherwise.
static func mandate_now(state: GameState, faction_id: String, mandate_id: String, orders: Array = [], viewer: String = "") -> String:
	var f := state.find_faction(faction_id)
	var md := RulerRules.mandate_data(mandate_id)
	if f == null or md.is_empty():
		return ""
	var own := viewer.is_empty() or viewer == faction_id
	var lead := "For you now" if own else "For the %s now" % f.faction_name
	var their := "your" if own else "its"
	if md.has("units"):
		var parts := []
		for ut in f.unit_types:
			var us := RulerRules.unit_stats(state, faction_id, ut.id)
			var bits := []
			for stat in ["attack", "defense", "hp"]:
				if md.units.has(stat):
					bits.append("%s %d" % [String(RulerRules.UNIT_BONUS_WORDS[stat]), int(us[stat])])
			parts.append("%s %s" % [ut.name, " and ".join(bits)])
		return "%s: %s." % [lead, "; ".join(parts)]
	if md.has("recruit_divisor"):
		var prices := []
		var types: Array = f.unit_types.duplicate()
		if f.commander_type != null:
			types.append(f.commander_type)
		for ut in types:
			prices.append("%s %d" % [ut.name, RulerRules.recruit_price(state, faction_id, ut)])
		return "%s, recruit prices in gold: %s." % [lead, ", ".join(prices)]
	match mandate_id:
		RulerRules.HEAVY_TITHES:
			var owned := 0
			for p in state.provinces:
				if p.owner == faction_id:
					owned += 1
			return "%s: +%d gold per turn, %d from each of %s %s." % [lead, owned * RulerRules.TITHE_GOLD,
				RulerRules.TITHE_GOLD, their, _count(owned, "province")]
		RulerRules.SWORN_VASSALS, "fealty_by_law":
			return vassal(state, faction_id, orders, viewer).text
		RulerRules.KINGS_ROADS:
			var reach := road_reach(state, faction_id)
			if reach.armies == 0:
				return "%s: no army of %s has two of %s provinces in a row ahead of it, so no road move is open this turn." % [
					lead, "yours" if own else "its", their]
			return "%s: %s of %s can reach %s two steps away by road this turn." % [lead,
				_count(reach.armies, "army", "armies"), "yours" if own else "its", _count(reach.provinces, "province")]
		RulerRules.HYMN_OF_DAWN:  # M4-2: the mandates a transformation opens
			var heal := AscensionRules.heal_targets(state, faction_id)
			if heal.is_empty():
				return "%s: it works once %s people have become the Celestial Host." % [lead, their]
			return "%s: Hallowed Land heals %d hit points a turn; this turn %s of %s heal %d in all, if they hold." % [lead,
				int(heal.amount), _count(int(heal.fighters), "wounded fighter"), "yours" if own else "its", int(heal.total)]
		RulerRules.FORGE_TITHE:
			var forts := 0
			var gold := 0
			for p in state.provinces:
				if p.owner == faction_id and RulerRules.forge_tithe_counts(state, p):  # M3c: keeps and citadels with sieges
					forts += 1
					for m in RulerRules.province_income_parts(state, p.id).mods:
						if m.key == RulerRules.FORGE_TITHE:
							gold += int(m.value)
			return "%s: +%d gold per turn from %s %s." % [lead, gold, their, _count(forts, "fort")]
		RulerRules.DEEP_ROOTS:
			var picks := AscensionRules.wild_spread_picks(state, faction_id)
			if picks.is_empty():
				return "%s: no province of %s can grow into forest this turn." % [lead, "yours" if own else "its"]
			return "%s: the Wild Spreads grows %s this turn." % [lead, RulerRules._and_list(picks.map(func(p): return String(p.name)))]
	var now := LeaderRules.now_line(state, faction_id, mandate_id)  # 12-31: a leader's own
	if not now.is_empty():
		return "%s: %s" % [lead, now]
	return "%s: it works in every battle %s fighters are in." % [lead, their]


## King's Roads this turn: how many of `faction_id`'s armies can make a road move, and to how many
## provinces in all: {"armies", "provinces"} (RulerRules.road_destinations for each army).
static func road_reach(state: GameState, faction_id: String) -> Dictionary:
	var armies := 0
	var provinces := {}
	for a in state.armies:
		if a.owner != faction_id:
			continue
		var dests := RulerRules.road_destinations(state, faction_id, a.id)
		if not dests.is_empty():
			armies += 1
			for pid in dests:
				provinces[pid] = true
	return {"armies": armies, "provinces": provinces.size()}


## The preview's rows: the ruler (always), then every unit stat, existing units' hit points, price,
## income and Warband Muster limit the sacrifice changes. Each row carries the after-state's breakdown,
## the numbers behind its texts ("before_value", "after_value") and whether higher is better for you.
static func _sacrifice_rows(after_state: GameState, faction_id: String, mandate_id: String, before: Dictionary, after: Dictionary) -> Array:
	var rows := []
	var entry := String(RulerRules.mandate_data(mandate_id).get("codex", "mandates"))  # the mandate's codex entry
	rows.append(_row("kept_power", "Kept power", str(before.kept_power), str(after.kept_power), "kept_power",
		Breakdown.kept_power(after_state, faction_id), before.kept_power, after.kept_power))
	var rb: Dictionary = before.ruler
	var ra: Dictionary = after.ruler
	rows.append(_row("ruler_hp", "Hit points", "%d of %d" % [rb.hp, rb.max_hp], "%d of %d" % [ra.hp, ra.max_hp], "ruler_power",
		Breakdown.ruler_stat(after_state, faction_id, "hp"), rb.max_hp, ra.max_hp))
	rows.append(_row("ruler_attack", "Attack", str(rb.attack), str(ra.attack), "ruler_power",
		Breakdown.ruler_stat(after_state, faction_id, "attack"), rb.attack, ra.attack))
	rows.append(_row("ruler_defense", "Defense", str(rb.defense), str(ra.defense), "ruler_power",
		Breakdown.ruler_stat(after_state, faction_id, "defense"), rb.defense, ra.defense))
	rows.append(_row("ability", String(ra.ability_name), "rank %d (%s)" % [rb.ability_rank, rb.ability_effect],
		"rank %d (%s)" % [ra.ability_rank, ra.ability_effect], "ability_rank", Breakdown.ability_rank(after_state, faction_id),
		rb.ability_rank, ra.ability_rank))
	var ids: Array = before.units.keys()
	for tid in ids:
		var ub: Dictionary = before.units[tid]
		var ua: Dictionary = after.units.get(tid, ub)
		var was := []
		var now := []
		var first := ""
		var sum_before := 0
		var sum_after := 0
		for stat in ["hp", "attack", "defense"]:
			if int(ub[stat]) != int(ua[stat]):
				was.append("%s %d" % [String(RulerRules.UNIT_BONUS_WORDS[stat]), int(ub[stat])])
				now.append("%s %d" % [String(RulerRules.UNIT_BONUS_WORDS[stat]), int(ua[stat])])
				sum_before += int(ub[stat])
				sum_after += int(ua[stat])
				if first.is_empty():
					first = stat
		if not was.is_empty():
			rows.append(_row("unit_" + String(tid), String(ua.name), ", ".join(was), ", ".join(now), entry,
				Breakdown.unit_stat(after_state, faction_id, String(tid), first), sum_before, sum_after))
	var hp_before := 0
	var hp_after := 0
	var count := 0
	for aid in before.unit_hp:
		for hp in before.unit_hp[aid]:
			hp_before += int(hp)
			count += 1
		for hp in after.unit_hp.get(aid, []):
			hp_after += int(hp)
	if hp_after != hp_before:
		rows.append(_row("unit_hit_points", "Hit points of your %s on the map" % _count(count, "regular unit"),
			"%d in all" % hp_before, "%d in all" % hp_after, entry,
			Breakdown.sacrifice_unit_hp(RulerRules.mandate_name(mandate_id), hp_before, hp_after, count), hp_before, hp_after))
	for tid in ids:
		var cb := int(before.units[tid].cost)
		var ca := int(after.units.get(tid, before.units[tid]).cost)
		if cb != ca:
			rows.append(_row("price_" + String(tid), "Price of %s" % String(before.units[tid].name), "%d gold" % cb, "%d gold" % ca,
				entry, Breakdown.unit_stat(after_state, faction_id, String(tid), "cost"), cb, ca, false))
	if int(before.income) != int(after.income):
		rows.append(_row("income", "Income this turn", "+%d gold" % int(before.income), "+%d gold" % int(after.income), "income",
			Breakdown.income(after_state, faction_id), before.income, after.income))
	if int(before.field_recruits) != int(after.field_recruits):
		rows.append(_row("field_recruits", "Recruits with %s" % String(ra.name),
			"%s per turn" % _count(int(before.field_recruits), "unit"),
			"%s per turn" % _count(int(after.field_recruits), "unit"), "field_recruit",
			Breakdown.ability_rank(after_state, faction_id), before.field_recruits, after.field_recruits))
	return rows


## Lines for what the mandate changes that has no number on its own: road moves, the vassal that will
## join, battle effects, and the two rules every sacrifice follows.
static func _sacrifice_effects(after_state: GameState, faction_id: String, mandate_id: String, orders: Array) -> Array:
	var name := RulerRules.mandate_name(mandate_id)
	var area := String(RulerRules.mandate_data(mandate_id).get("area", ""))
	var out := []
	match mandate_id:
		RulerRules.KINGS_ROADS:
			var reach := road_reach(after_state, faction_id)
			if reach.armies == 0:
				out.append("%s works from this turn on, but right now no army of yours has two of your provinces in a row ahead of it." % name)
			else:
				out.append("%s opens road moves at once: %s of yours can reach %s two steps away this turn." % [name,
					_count(reach.armies, "army", "armies"), _count(reach.provinces, "province")])
		RulerRules.SWORN_VASSALS, "fealty_by_law":
			out.append(vassal(after_state, faction_id, orders).text)
		_ when not LeaderRules.now_line(after_state, faction_id, mandate_id).is_empty():
			out.append("%s: %s" % [name, LeaderRules.now_line(after_state, faction_id, mandate_id)])  # 12-31
		_:
			if area == "battle":
				out.append("%s counts in this turn's battles too: %s" % [name, String(RulerRules.mandate_data(mandate_id).get("effect", ""))])
	out.append("The ruler's current hit points drop by as much as its maximum, never below 1, and its ability works at the new rank from this turn on.")
	out.append("%s stays for good, even if the ruler dies." % name)
	return out


## Every queued attack (a move into a province with an enemy army in it now), fought again with the
## sacrifice: [{"province", "name", "before", "after", "before_rate", "after_rate"}], by province id.
static func _sacrifice_odds(state: GameState, after_state: GameState, faction_id: String, orders: Array) -> Array:
	var by_dest := {}
	for o in orders:
		if o is MoveOrder and state.find_army(o.army_id) != null:
			if not by_dest.has(o.to):
				by_dest[o.to] = []
			by_dest[o.to].append(o.army_id)
	var dests: Array = by_dest.keys()
	dests.sort()
	var out := []
	for pid in dests:
		var ids: Array = by_dest[pid]
		ids.sort()
		var b := battle_odds(state, faction_id, ids, pid)
		if not b.get("ok", false):
			continue
		var a := battle_odds(after_state, faction_id, ids, pid)
		out.append({"province": pid, "name": state.find_province(pid).name,
			"before": "%s (won %d of %d)" % [b.label, b.wins, b.samples],
			"after": "%s (won %d of %d)" % [a.get("label", ""), a.get("wins", 0), a.get("samples", 0)],
			"before_rate": b.win_rate, "after_rate": a.get("win_rate", 0.0)})
	return out


# --- research (M4-1, #66; design/M4_ASCENSION.md §2.3) ---------------------------------------------

## 12-22 research queue: when each node of the faction's plan (AscensionRules.plan: the target, then the queue) is done, at
## today's pace: [{"node", "name", "cost", "eta" (turns from now, this one counting as 1; -1 for never), "done_turn"}]. The
## same arithmetic as the research phase: gain, pay, at most one node a turn, the pool left over saving toward the next.
## "About" beyond the first: the pace changes with every province won or lost. Own screens only (the plan is private).
static func research_plan(state: GameState, faction_id: String, orders: Array = []) -> Array:
	var out := []
	if state.find_faction(faction_id) == null or not AscensionRules.has_paths(state):
		return out
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var rate := int(AscensionRules.research_rate(view, faction_id).rate)
	var pool := AscensionRules.research_points(view, faction_id)
	var turns := 0
	for nid in AscensionRules.plan(view, faction_id, orders):
		var cost := AscensionRules.price(view, faction_id, String(nid))
		var n := AscensionRules.eta(cost, pool, rate)
		if n < 0 or turns < 0:
			turns = -1
		else:
			turns += n
			pool += rate * n - cost
		out.append({"node": String(nid), "name": AscensionRules.node_name(String(nid)), "cost": cost, "eta": turns,
			"done_turn": view.current_turn + turns if turns > 0 else -1})
	return out


## The research forecast: when a node is done, from the same AscensionRules functions the research phase
## uses. The node is `node_id` ("if researched next", for every card of the panel) or, without it, the
## target the queued ResearchOrder in `orders` sets, or else the faction's current target. Returns {"ok",
## "code", "reason", "rate", "rate_parts", "rate_text", "pool", "target", "name", "cost", "eta" (turns,
## this one counting as 1; -1 if never at this rate), "done_turn" (the 1-based turn it is done at the end
## of; it works from the next), "carry" (research left over then), "then" (for an Oath: {"node", "name",
## "cost", "eta", "done_turn"} of its transformation, "about", because the rate can change), "text"}.
## With no target, "ok" is true, "target" "" and "text" says what is waiting (or "Path complete").
## Forecast equals result: when no province changes hands, the node is done at the end of done_turn.
## The target is private (§3.3): only show this to its own faction.
static func research(state: GameState, faction_id: String, orders: Array = [], node_id: String = "") -> Dictionary:
	var out := {"ok": false, "code": "", "reason": "", "rate": 0, "rate_parts": [], "rate_text": "", "pool": 0, "target": "",
		"name": "", "cost": 0, "eta": 0, "done_turn": 0, "carry": 0, "then": {}, "text": ""}
	var f := state.find_faction(faction_id)
	if f == null or not AscensionRules.has_paths(state):
		var no := AscensionRules.node_state(state, faction_id, node_id)
		out.code = no.code
		out.reason = no.reason
		out.text = no.reason
		return out
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var rate := AscensionRules.research_rate(view, faction_id)
	var pool := AscensionRules.research_points(view, faction_id)
	var per_turn := int(rate.rate)
	out.rate = per_turn
	out.rate_parts = rate.parts.duplicate(true)
	out.rate_text = rate.text
	out.pool = pool
	var target := node_id
	if target.is_empty():
		var queued := AscensionRules.queued_research(orders, view, faction_id)
		if queued != null and AscensionRules.check_research(view, faction_id, queued.node_id).is_empty():
			target = queued.node_id
		else:
			target = AscensionRules.research_target(view, faction_id)
	if target.is_empty():
		out.ok = true
		if MagicRules.has_magic(view) and AscensionRules.all_complete(view, faction_id):
			# M5-5 (§4): nothing is left to research in a magic game, so research is sold in the research phase.
			var sold := MagicRules.research_sold(pool + per_turn)
			out.text = "Nothing is left to research: your path and your arcana are researched or closed. At the end of this turn your scholars sell %d research for %d gold (%d research a gold)." % [
				int(sold.research), int(sold.gold), MagicData.RESEARCH_SOLD]
		elif AscensionRules.path_complete(view, faction_id) and MagicRules.has_magic(view):
			out.text = "Path complete. Your arcana are still open: choose a spell in the Magic tab (%d research points saved, %d a turn)." % [pool, per_turn]
		elif AscensionRules.path_complete(view, faction_id):
			out.text = "Path complete: everything on your path is researched or closed. Research keeps saving up (%d now, %d a turn)." % [pool, per_turn]
		else:
			out.text = "Nothing is being researched. %d research points are saved, not lost, and you gain %d a turn (%s): pick what to research next." % [pool, per_turn, rate.short]
		return out
	var check := AscensionRules.check_research(view, faction_id, target)
	out.target = target
	out.name = AscensionRules.node_name(target)
	out.cost = AscensionRules.price(view, faction_id, target)
	if not check.is_empty():
		out.code = check.code
		out.reason = check.reason
		out.text = check.reason
		return out
	var cost := int(out.cost)
	var n := AscensionRules.eta(cost, pool, per_turn)
	out.ok = true
	out.eta = n
	var head := "%s: %d of %d research." % [out.name, pool, cost] if pool < cost \
		else "%s: %d research, and you have %d saved." % [out.name, cost, pool]
	var gain := "You gain %d a turn (%s)" % [per_turn, rate.short]
	if n < 0:
		out.done_turn = -1
		out.text = "%s %s, so at this pace it is never done. Hold or retake your capital to research again." % [head, gain]
		return out
	out.done_turn = view.current_turn + n
	out.carry = pool + per_turn * n - cost
	var when := "this turn" if n == 1 else "turn %d, in %s" % [out.done_turn, _count(n, "turn")]
	out.text = "%s %s, so it is done at the end of %s. From turn %d, %s. Capturing or losing a province changes the pace by %d a turn." % [
		head, gain, when, out.done_turn + 1, AscensionRules.effect_preview(view, faction_id, target), int(PathData.RESEARCH.province)]
	if DeepResearch.step(target) == DeepPathData.OATH:  # 12-22: a deep Oath: what it closes, said before it is chosen
		out.text += " " + DeepResearch.closes_text(faction_id, target) + " Nothing is closed until it is done: until then you can change your research freely."
	elif DeepResearch.breadth_if_opened(view, faction_id, target) > 0:
		out.text += " It opens another road: everything you research after it costs %d more (Breadth)." % DeepResearch.breadth_if_opened(view, faction_id, target)
	if AscensionRules.is_oath(target):
		var side := String(AscensionRules.node_data(target).branch)
		var next := String(AscensionRules.branch_data(side).get("transformation", ""))
		var m := AscensionRules.eta(AscensionRules.node_cost(next, view.pace), int(out.carry), per_turn)
		out.then = {"node": next, "name": AscensionRules.node_name(next), "cost": AscensionRules.node_cost(next, view.pace),
			"eta": n + m if m > 0 else -1, "done_turn": out.done_turn + m if m > 0 else -1}
		var other := AscensionRules.other_branch(faction_id, side)
		out.text += " Swearing it closes %s for the rest of the game, but nothing is closed until it is done: until then you can change your research freely." % AscensionRules.branch_ref(other)
		if m > 0:
			out.text += " %s then needs %d more: about turn %d." % [RulerRules._cap(AscensionRules.branch_ref(side)),
				AscensionRules.node_cost(next, view.pace), int(out.then.done_turn)]
	return out


# --- the transformations' province rules (M4-2, #67; design/M4_ASCENSION.md §4.6, §4.7, §9.4) ---------

## What `faction_id`'s province rule does at the end of this turn, from the same AscensionRules functions
## the research phase runs, for the map: the provinces the Wild Spreads will grow, and the armies Hallowed
## Land or the Forges will heal. The board is taken as it stands (every army holds, nobody captures); a
## transformation this turn's research completes counts, but only when `viewer` is the faction itself (it
## reads the private research target; `orders` are its queued orders). Returns {"ok", "rule", "spread":
## [{"province", "name", "grown_from", "text"}], "heal": AscensionRules.heal_targets' info, "by_army":
## {army id: {"fighters", "total", "amount", "province", "text"}}, "text"}. "ok" is false without a rule.
static func province_rules(state: GameState, faction_id: String, orders: Array = [], viewer: String = "") -> Dictionary:
	var out := {"ok": false, "rule": "", "spread": [], "heal": {}, "by_army": {}, "text": ""}
	var f := state.find_faction(faction_id)
	if f == null or not AscensionRules.has_paths(state):
		return out
	var own := viewer.is_empty() or viewer == faction_id
	var view := RulerRules.state_after_orders(state, faction_id, orders) if own else state
	if own:
		view = AscensionRules.after_research(view, faction_id, orders)
	var rule := AscensionRules.province_rule(view, faction_id)
	if rule.is_empty():
		return out
	out.ok = true
	out.rule = String(rule.id)
	var you := "you" if own else "the %s" % f.faction_name
	var lines := []
	for pick in AscensionRules.wild_spread_picks(view, faction_id):
		var names := []
		for pid in pick.grown_from:
			names.append(view.find_province(String(pid)).name)
		var text := "%s turns to forest at the end of this turn (the Wild Spreads), if %s still hold%s it and %s then." % [
			String(pick.name), you, "" if own else "s", RulerRules._or_list(names)]
		out.spread.append({"province": pick.province, "name": pick.name, "grown_from": pick.grown_from.duplicate(), "text": text})
		lines.append(text)
	var heal := AscensionRules.heal_targets(view, faction_id)
	out.heal = heal
	if not heal.is_empty():
		for h in heal.healed:
			var a: Dictionary = out.by_army.get(h.army, {"fighters": 0, "total": 0, "amount": heal.amount, "province": h.province})
			a.fighters = int(a.fighters) + 1
			a.total = int(a.total) + int(h.after) - int(h.before)
			out.by_army[h.army] = a
		for army_id in out.by_army:
			var a: Dictionary = out.by_army[army_id]
			var each := "to full" if int(heal.amount) <= 0 else "+%d hp each, up to their maximum" % int(heal.amount)
			a.text = "%s: %s heal %d hit points at the end of this turn (%s), if this army ends the turn at %s and %s still hold%s it." % [
				RulerRules._cap(String(heal.name)), _count(int(a.fighters), "wounded fighter"), int(a.total), each,
				view.find_province(String(a.province)).name, you, "" if own else "s"]
			lines.append(a.text)
	out.text = " ".join(lines)
	return out


# --- forts and sieges (M3c, #98; design/M3C_SIEGES.md §9.2) -----------------------------------------
# Every number comes from SiegeRules and TurnResolver.price_recruits, the functions the turn resolves with. The
# odds lines (storm, sally, relief, breach) are S-2's; these say what the walls, the siege damage, the cut-off,
# the gold and the recruit limits will do. Turn numbers follow §9.2: relative and absolute ("in 3 turns (turn
# 11)"), and a breach turn always carries its condition ("if you stay as you are").

## The siege forecast for `faction_id` at the fort `province_id` (§9.2), from its side: the besieger's (its
## armies there, plus those its queued moves in `orders` march in) or the garrison's (it owns the fort).
## Returns {"ok", "code", "reason", "province", "side" ("besieger" | "garrison"), "walls", "walls_max",
## "walls_defense", "besieged" (a siege stands or starts this turn), "starts" (it starts this turn), "damage"
## (SiegeRules.siege_damage's result), "turns_to_breach", "breach_turn" (the turn at whose end the walls reach 0
## if the besiegers stay as they are; -1 without a siege), "cut_off" (now), "cut_off_from" (the first turn it
## is cut off; 0 when it won't be), "pickets", "besieger", "empty" (no garrison: walking in takes it),
## "reach" ([army ids of the other side that can reach the fort this turn]), "text"}.
## Forecast equals result: when no army enters or leaves the province, the walls reach 0 at the end of
## breach_turn and the fort is cut off from cut_off_from.
## M3c S-2: `with_odds` adds the odds lines (they fight the real rules on every test seed, so ask only when they are
## shown): for the besiegers "storm_odds" (storming now), "breach_odds" (against the garrison with its cover, as in a
## sally or at the breach) and "relief_storm_odds" (storming with every army of theirs next door arriving too; "relief_short" the glance of it); for the
## garrison "storm_odds" (if they storm: the garrison's odds), "sally_odds" (every garrison army but the ruler's
## sallies) and "relief_odds" (your nearest army relieves, with that sally). Each is a storm_odds-shaped result.
static func siege(state: GameState, faction_id: String, province_id: String, orders: Array = [], with_odds: bool = false) -> Dictionary:
	var out := {"ok": false, "code": "", "reason": "", "province": province_id, "side": "", "walls": 0, "walls_max": 0,
		"walls_defense": 0, "besieged": false, "starts": false, "damage": {}, "turns_to_breach": 0, "breach_turn": -1,
		"cut_off": false, "cut_off_from": 0, "pickets": false, "besieger": "", "empty": false, "reach": [], "text": ""}
	var p := state.find_province(province_id)
	if not state.sieges or p == null or p.fort_level <= 0:
		out.code = "no_fort"
		out.reason = "This game is played without forts and sieges." if not state.sieges else "%s has no fort." % (p.name if p else "That place")
		out.text = out.reason
		return out
	var turn := state.current_turn + 1
	out.ok = true
	out.walls = p.walls
	out.walls_max = SiegeRules.walls_max(p.fort_level)
	out.walls_defense = SiegeRules.walls_defense(p.walls)
	if p.owner == faction_id:
		out = _siege_garrison(state, faction_id, p, turn, out)
		if with_odds and out.besieged and p.walls > 0:
			_garrison_odds(state, faction_id, p, out, orders)
		return out
	out = _siege_besieger(state, faction_id, p, turn, orders, out)
	if with_odds and out.besieged:
		_besieger_odds(state, faction_id, p, orders, out)
	return out


## The besiegers' odds lines (§9.2): storming now, the garrison with its cover (a sally or the breach), and storming
## with their relief arriving too.
static func _besieger_odds(state: GameState, fid: String, p: Province, orders: Array, out: Dictionary) -> void:
	var storm := storm_odds(state, fid, p.id, orders)
	out["storm_odds"] = storm
	if storm.ok:
		out.text += " Storming now: %s%s." % [_odds_words(storm), "; a lost storm destroys every army of yours there" if loss_risky(storm) else ""]
	var breach := breach_odds(state, fid, p.id, orders)
	out["breach_odds"] = breach
	if breach.ok:
		out.text += " Against their garrison with its +%d cover, as in a sally or at the breach: %s." % [FortData.COVER_DEFENSE, _odds_words(breach)]
	if not Array(out.reach).is_empty():
		var with_relief := storm_odds(state, fid, p.id, orders, out.reach)
		out["relief_storm_odds"] = with_relief
		out["relief_short"] = relief_short(state, storm, with_relief, out.reach)
		if with_relief.ok:
			out.text += " Storming with %s arriving too: %s." % [relief_from(state, out.reach), _odds_words(with_relief)]


## "their army from Stonegate", "their 2 armies from Stonegate and Blackwood": the relief a storm is counted with (_besieger_odds).
static func relief_from(state: GameState, ids: Array) -> String:
	var places := []
	for id in ids:
		var at := state.find_province(state.find_army(String(id)).location).name
		if not places.has(at):
			places.append(at)
	return "their %s from %s" % ["army" if ids.size() == 1 else "%d armies" % ids.size(), RulerRules._and_list(places)]


## Players, round 2 (Candlewake, t9): "Storming: likely win 24/24" on the board; the Clans next door relieved the fort and all 16 fighters
## were lost. What a glance adds where their relief makes the storm worse: "likely loss if the Clans' army (~10) comes". "" where it doesn't.
static func relief_short(state: GameState, storm: Dictionary, with_relief: Dictionary, ids: Array) -> String:
	const ORDER := ["likely loss", "close", "likely win"]
	if not bool(storm.get("ok", false)) or not bool(with_relief.get("ok", false)) or not storm.has("label") or not with_relief.has("label"):
		return ""
	if ORDER.find(String(with_relief.label)) >= ORDER.find(String(storm.label)):
		return ""
	return "%s if %s %s" % [String(with_relief.label), arrivals_short(state, ids.map(func(id): return state.find_army(String(id)))),
		"comes" if ids.size() == 1 else "come"]


## A storm's odds for a glance, and what their relief would make of them: "likely win 24/24 · none fall", or, where an army of theirs next door
## makes it worse, that first: "risky: 24/24 alone, likely loss if the Clans' army (~14) comes" (the director, 12-24: the big label is never the
## comforting half). `fc` is siege()'s with its odds. "" where there are none.
static func storm_glance(fc: Dictionary) -> String:
	var storm: Dictionary = fc.get("storm_odds", {})
	if not bool(storm.get("ok", false)) or not storm.has("label"):
		return ""
	var relief := String(fc.get("relief_short", ""))
	if relief.is_empty():
		return odds_tight(storm)
	return "risky: %d/%d alone, %s" % [int(storm.wins), int(storm.get("samples", AutoBattleResolver.ODDS_SAMPLES)), relief]


## The garrison's odds lines (§9.2): if they storm, sallying now, and relief with a sally.
static func _garrison_odds(state: GameState, fid: String, p: Province, out: Dictionary, orders: Array = []) -> void:
	var besieger := String(out.besieger)
	var storm := storm_odds(state, besieger, p.id, [], [], fid)
	out["storm_odds"] = storm
	if storm.ok:
		out.text += " If they storm this turn, your odds of holding: %s." % _odds_words(storm)
	var coming := _own_moves(state, fid, orders).filter(func(m): return m.to == p.id and state.find_army(m.army_id).location != p.id)
	var garrison := SiegeRules.garrison(state, p.id).filter(func(a): return a.ruler == null).map(func(a): return a.id)
	if not garrison.is_empty():
		var sally := sally_odds(state, fid, garrison)
		out["sally_odds"] = sally
		if sally.ok and coming.is_empty():
			out.text += " Sallying now with %s: %s." % [_count(garrison.size(), "army", "armies"), _odds_words(sally)]
	# Players, round 2 (Candlewake, t14): "If you sally out: likely loss, 2/24" left the ruler out without a word; with him it was 23/24.
	var all := SiegeRules.garrison(state, p.id).map(func(a): return a.id)
	if all.size() > garrison.size():
		out["sally_ruler_odds"] = sally_odds(state, fid, all)
	# A relief already ordered is the battle there will be: every army marching in and the whole garrison on one side. The fort panel went on
	# with one army of the three ("won 14 of 24", all of them 24 of 24), and the Plan with a sally alone ("likely loss, won 0 of 24") under a
	# march that read "likely win" (players, round 6, the besieged Clans, t7).
	out["relief_ordered"] = coming.size()
	var move: MoveOrder = null
	if not coming.is_empty():
		move = coming[0]
	elif not Array(out.reach).is_empty():
		move = MoveOrder.new(String(out.reach[0]), p.id)
	if move != null:
		var relief := relief_odds(state, fid, move, garrison, coming)
		out["relief_odds"] = relief
		out["relief_words"] = relief_words(state, move, coming.size(), Array(out.reach).size(), not garrison.is_empty())
		if relief.ok:
			out.text += " %s: %s." % [out.relief_words, _odds_words(relief)]


## Whose relief the garrison's odds are for: "Relief from Westwatch with that sally" (the one army next door), "Relief by one of your 3 armies
## next door, from Westwatch, with that sally", "Your relief, 3 armies, with the garrison" once it is ordered.
static func relief_words(state: GameState, move: MoveOrder, ordered: int, near: int, sally: bool) -> String:
	if ordered > 0:
		return "Your relief, %s, with the garrison" % _count(ordered, "army", "armies")
	var from := state.find_province(state.find_army(move.army_id).location).name
	return "%s%s" % ["Relief from %s" % from if near <= 1 else "Relief by one of your %d armies next door, from %s," % [near, from], " with that sally" if sally else ""]


static func _siege_besieger(state: GameState, fid: String, p: Province, turn: int, orders: Array, out: Dictionary) -> Dictionary:
	out.side = "besieger"
	var ours := []
	for a in SiegeRules.besiegers(state, p.id):
		if a.owner == fid:
			ours.append(a)
	var arriving := []
	for o in orders:
		if o is MoveOrder and o.to == p.id:
			var a := state.find_army(o.army_id)
			if a != null and a.owner == fid and not ours.has(a):
				arriving.append(a)
	var armies: Array = ours + arriving
	var inside := SiegeRules.garrison(state, p.id)
	var name := p.name
	if armies.is_empty():
		out.text = "You have no army at %s and none marching there this turn. %s" % [name, SiegeRules.walls_text(state, p.id)]
		return out
	if inside.is_empty():
		out.empty = true
		out.text = "You take the %s at %s unopposed (%d of %d walls), unless an enemy army arrives there too. You can recruit there from turn %d." % [
			SiegeRules.level_word(p.fort_level), name, p.walls, int(out.walls_max), turn + FortData.CAPTURE_WAIT + 1]
		return out
	if p.walls <= 0:
		out.text = "%s's walls are down: you fight its garrison there this turn, in the open, with no siege." % name
		return out
	var dmg := SiegeRules.siege_damage(SiegeRules.troops(armies), SiegeRules.engines_of(armies), SiegeRules.engine_plural(fid))
	out.damage = dmg
	out.besieged = true
	out.starts = p.siege_since <= 0
	out.besieger = fid
	out.turns_to_breach = SiegeRules.turns_to_breach(p.walls, int(dmg.total))
	out.breach_turn = SiegeRules.breach_turn(p.walls, int(dmg.total), turn)
	var need := ceili(float(SiegeRules.troops(inside)) / 2.0)
	out.pickets = SiegeRules.troops(armies) < need
	if not out.pickets:
		out.cut_off_from = turn + 1 if out.starts else p.siege_since + 1
		out.cut_off = not out.starts
	var when := SiegeRules.in_turns_text(int(out.breach_turn), turn, true)
	if int(out.breach_turn) > turn:
		when = "at the end of turn %d, in %s" % [int(out.breach_turn), _count(int(out.turns_to_breach), "turn")]
	var text := "%s's walls (%d of %d: +%d if stormed) drop by %d a turn (%s) and reach 0 %s, if you stay as you are." % [name, p.walls,
		int(out.walls_max), int(out.walls_defense), int(dmg.total), SiegeRules.damage_text(dmg), when]
	text += " Storming now meets the walls as they stand (+%d defense for the garrison)." % int(out.walls_defense)
	if out.pickets:
		text += " Your %d troops outside are only pickets, fewer than half the garrison's %d (%d), so %s is not cut off." % [
			SiegeRules.troops(armies), SiegeRules.troops(inside), need, name]
	elif out.starts:
		text += " From next turn (%d) %s is cut off, and its %d gold a turn comes to you." % [turn + 1, name, p.income]
	else:
		text += " %s is cut off: its %d gold a turn comes to you." % [name, p.income]
	var reach := _who_can_reach(state, p, p.owner)
	out.reach = reach
	if not reach.is_empty():
		text += " %s can reach %s this turn." % [_armies_phrase(state, reach, "Their"), name]
	out.text = text
	return out


static func _siege_garrison(state: GameState, fid: String, p: Province, turn: int, out: Dictionary) -> Dictionary:
	out.side = "garrison"
	var theirs := SiegeRules.besiegers(state, p.id)
	var name := p.name
	var reach := _who_can_reach(state, p, fid)
	out.reach = reach
	if theirs.is_empty():
		out.text = "%s is not besieged. %s Walls repair %d a turn while no enemy army is there." % [name,
			SiegeRules.walls_text(state, p.id), SiegeRules.repair_amount(p.fort_level)]
		return out
	out.besieged = true
	out.besieger = SiegeRules.besieging_faction(state, p.id)
	var dmg := SiegeRules.siege_damage(SiegeRules.troops(theirs), SiegeRules.engines_of(theirs), SiegeRules.engine_plural(String(out.besieger)))
	out.damage = dmg
	var cut := SiegeRules.cut_off_info(state, p.id, turn)
	out.cut_off = cut.cut_off
	out.pickets = cut.pickets
	out.cut_off_from = p.siege_since + 1 if not bool(cut.pickets) else 0
	if p.walls <= 0:
		out.text = "Your walls at %s are down: the battle there comes this turn, on its own, in the open, unless one side leaves." % name
		return out
	out.turns_to_breach = SiegeRules.turns_to_breach(p.walls, int(dmg.total))
	out.breach_turn = SiegeRules.breach_turn(p.walls, int(dmg.total), turn)
	var after := maxi(0, p.walls - int(dmg.total))
	var text := "Your walls at %s (%d of %d: +%d if stormed) drop to %d at the end of this turn (%d)" % [name, p.walls, int(out.walls_max),
		int(out.walls_defense), after, turn]
	if int(out.breach_turn) > turn:
		text += " and to 0 at the end of turn %d" % int(out.breach_turn)
	text += " if the besiegers stay as they are (siege damage %d: %s)." % [int(dmg.total), SiegeRules.damage_text(dmg)]
	text += " If they storm this turn, they meet the walls as they stand (+%d defense for your garrison)." % int(out.walls_defense)
	if out.cut_off:
		text += " %s is cut off: nobody can recruit there, and its %d gold goes to the %s." % [name, p.income,
			_faction_name(state, String(out.besieger))]
	elif out.pickets:
		text += " The %d troops outside are only pickets (half of your %d is %d), so %s is not cut off." % [int(cut.besieger_troops),
			int(cut.garrison_troops), int(cut.need), name]
	if not reach.is_empty():
		text += " %s can reach %s this turn: a relief, and your garrison can sally to join it." % [_armies_phrase(state, reach, "Your"), name]
	out.text = text
	return out


## Armies of `owner_fid` next to `p` that can reach it this turn by a one-step move (army ids, in id order).
static func _who_can_reach(state: GameState, p: Province, owner_fid: String) -> Array:
	var out := []
	for a in state.armies:
		if a.owner == owner_fid and a.location != p.id and p.neighbors.has(a.location):
			out.append(a.id)
	out.sort()
	return out


## "Your army at Westwatch", "Their armies at Highcrag and Westwatch".
static func _armies_phrase(state: GameState, ids: Array, whose: String) -> String:
	var places := []
	for id in ids:
		var a := state.find_army(String(id))
		var name := state.find_province(a.location).name
		if not places.has(name):
			places.append(name)
	return "%s %s at %s" % [whose, "army" if ids.size() == 1 else "armies", RulerRules._and_list(places)]


# --- odds at forts (M3c S-2, #100; design/M3C_SIEGES.md §9.2) -----------------------------------------
# Every battle at a fort goes through SiegeRules.next_battle, the function the turn resolves with, so the odds
# fight the same plan: the battle outside the walls first, then the storm if the stormers won it, or the battle
# through the breach. On each of AutoBattleResolver's ODDS_SAMPLES seeds the whole chain is fought with the real
# rules (one SeededRNG per seed, as one turn's battles share one), on copies of the armies, the losers removed
# between battles. A plan of one battle gives exactly AutoBattleResolver.estimate's numbers on the same sides. The
# other side's orders are unknown: it holds, unless a function says otherwise.
#
# The API S-3's panels call (stable):
#   storm_odds(state, faction_id, province_id, orders = [], relief = [], viewer = "")
#       `faction_id` storms the fort at `province_id` with its armies there and those its queued moves in `orders`
#       march in; `relief` = ids of the fort owner's armies imagined marching in this turn (the "their army at
#       Highcrag can reach it" line: the battle outside the walls comes first). A win: the fort is taken.
#   sally_odds(state, faction_id, army_ids, orders = [])
#       the armies `army_ids` of `faction_id`'s besieged garrison sally; a move of its own into the fort in `orders`
#       is a relief they sally with. A win: no besieger is left.
#   relief_odds(state, faction_id, move, sally_ids = [], orders = [])
#       the MoveOrder `move` brings a relief into `faction_id`'s own besieged fort, and `sally_ids` sally to join
#       it. A win: no besieger is left.
#   breach_odds(state, faction_id, province_id, orders = [])
#       the battle through the breach if both sides stay as they are (the walls taken as 0): what a sally meets
#       too, since both are open battles where the garrison keeps its cover. A win: the other side is gone.
# Each returns battle_odds' shape: {"ok", "code", "reason", "text", and when ok "win_rate", "wins", "samples",
# "label", "reasons", "battles" (the kinds fought in the first test, in order), "chained" (some test fought more
# than one battle)}. `viewer` (storm_odds) counts the odds for another faction, the garrison's ("you likely hold").

static func storm_odds(state: GameState, faction_id: String, province_id: String, orders: Array = [], relief: Array = [],
		viewer: String = "", samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var p := state.find_province(province_id)
	var moves := _own_moves(state, faction_id, orders)
	var check := SiegeRules.check_siege_order(state, faction_id, SiegeOrder.storm(province_id), moves)
	if not check.is_empty():
		return {"ok": false, "code": String(check.code), "reason": String(check.reason), "text": String(check.reason)}
	for id in relief:
		var a := state.find_army(String(id))
		if a != null and a.owner == p.owner and a.location != province_id:
			moves.append(MoveOrder.new(a.id, province_id))
	var orders_at := {"storms": {province_id: {faction_id: true}}, "sallies": {}}
	return _plan_odds(state, viewer if not viewer.is_empty() else faction_id, province_id, moves, orders_at, -1, samples)


static func sally_odds(state: GameState, faction_id: String, army_ids: Array, orders: Array = []) -> Dictionary:
	if army_ids.is_empty():
		return {"ok": false, "code": "no_army", "reason": "No army is sallying.", "text": "No army is sallying."}
	var moves := _own_moves(state, faction_id, orders)
	var first := state.find_army(String(army_ids[0]))
	var pid := first.location if first != null else ""
	var relief := ""
	for m in moves:
		if m.to == pid:
			relief = m.army_id
	var orders_at := {"storms": {}, "sallies": {}}
	var given := []
	for id in army_ids:
		var order := SiegeOrder.sally(String(id), relief)
		var check := SiegeRules.check_siege_order(state, faction_id, order, moves, given)
		if not check.is_empty():
			return {"ok": false, "code": String(check.code), "reason": String(check.reason), "text": String(check.reason)}
		given.append(order)
		orders_at.sallies[String(id)] = {"faction": faction_id, "with": relief, "from": ""}
	return _plan_odds(state, faction_id, pid, moves, orders_at)


static func relief_odds(state: GameState, faction_id: String, move: MoveOrder, sally_ids: Array = [], orders: Array = [],
		samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var check := TurnResolver.check_move(state, faction_id, move)
	if not check.is_empty():
		return {"ok": false, "code": String(check.code), "reason": String(check.reason), "text": String(check.reason)}
	var moves := _own_moves(state, faction_id, orders).filter(func(m): return m.army_id != move.army_id)
	moves.append(move)
	var orders_at := {"storms": {}, "sallies": {}}
	var given := []
	for id in sally_ids:
		var order := SiegeOrder.sally(String(id), move.army_id)
		var sally_check := SiegeRules.check_siege_order(state, faction_id, order, moves, given)
		if not sally_check.is_empty():
			return {"ok": false, "code": String(sally_check.code), "reason": String(sally_check.reason), "text": String(sally_check.reason)}
		given.append(order)
		orders_at.sallies[String(id)] = {"faction": faction_id, "with": move.army_id, "from": ""}
	return _plan_odds(state, faction_id, move.to, moves, orders_at, -1, samples)


static func breach_odds(state: GameState, faction_id: String, province_id: String, orders: Array = []) -> Dictionary:
	var p := state.find_province(province_id)
	if not state.sieges or p == null or p.fort_level <= 0:
		return {"ok": false, "code": "no_fort", "reason": "There is no fort there.", "text": "There is no fort there."}
	return _plan_odds(state, faction_id, province_id, _own_moves(state, faction_id, orders), {"storms": {}, "sallies": {}}, 0)


## `faction_id`'s move orders in `orders` whose army is on the map and its own.
static func _own_moves(state: GameState, faction_id: String, orders: Array) -> Array:
	var out := []
	for o in orders:
		if o is MoveOrder:
			var a := state.find_army(o.army_id)
			if a != null and a.owner == faction_id:
				out.append(o)
	return out


## The odds of `perspective` at the fort `province_id` when `moves` happen and `siege_orders` are given, the walls
## taken as `walls` when it isn't -1 (see the block comment above).
static func _plan_odds(state: GameState, perspective: String, province_id: String, moves: Array, siege_orders: Dictionary,
		walls: int = -1, samples: int = AutoBattleResolver.ODDS_SAMPLES) -> Dictionary:
	var copy := state.deep_copy([])
	if copy == null:
		return {"ok": false, "code": "bad_state", "reason": "The game can't be copied to test this battle.", "text": "The game can't be copied to test this battle."}
	var p := copy.find_province(province_id)
	var moved := {}
	for m in moves:
		var a := copy.find_army(m.army_id)
		if a != null and a.location != m.to:
			a.location = m.to
			moved[a.id] = true
	if walls >= 0:
		p.walls = walls
	var originals: Array[Army] = copy.armies.duplicate()
	var broke := 0  # newcomer round 9: the test chains in which the perspective's side broke
	var costs := []  # newcomer round 4: what each won chain cost (AutoBattleResolver.add_cost)
	var wins := 0
	var scores := {}
	var briefs := {}
	var first := []
	var chained := false
	for i in samples:
		var armies: Array[Army] = []
		for a in originals:
			armies.append(_clone_army(a))
		copy.armies = armies
		var rng := SeededRNG.new(AutoBattleResolver.odds_seed(i))
		var fought := []
		var sample_broke := false
		while true:
			var plan := SiegeRules.next_battle(copy, province_id, moved, siege_orders, fought)
			if plan.is_empty():
				break
			var fids: Array = plan.sides.keys()
			fids.sort()
			var sides_in := []
			for fid in fids:
				sides_in.append({"faction": fid, "armies": plan.sides[fid]})
			var ctx := {"kind": "province", "defender": String(plan.defender), "province": p, "province_ids": [province_id],
				"state": copy, "siege": plan.siege}
			var r := AutoBattleResolver.fight(sides_in, ctx, rng)
			sample_broke = sample_broke or AutoBattleResolver.side_broke(r.result.report, perspective)
			AutoBattleResolver.add_odds_factors(r.result.report, perspective, scores, briefs)
			AutoBattleResolver._apply_losses(r.sides, r.result.winner)
			_remove_losers(copy, sides_in, String(r.result.winner))
			fought.append(String(plan.kind))
		if i == 0:
			first = fought.duplicate()
			if fought.is_empty():
				break
		chained = chained or fought.size() > 1
		broke += 1 if sample_broke else 0
		if _holds(copy, province_id, perspective):
			wins += 1
			costs.append(_chain_cost(originals, copy.armies, province_id, perspective))
	copy.armies = originals
	if first.is_empty():
		var why := "No battle happens at %s this turn as things stand: an army that arrives at a fort with standing walls and a garrison inside besieges it." % p.name
		return {"ok": false, "code": "no_battle", "reason": why, "text": why, "siege": true}
	var out := AutoBattleResolver.odds_summary(wins, scores, briefs, perspective, copy, {}, samples)
	AutoBattleResolver.add_cost(out, costs)
	mark_hidden_build(out, copy, originals.filter(func(a): return a.location == province_id).map(func(a): return a.owner))
	out["ok"] = true
	out["code"] = ""
	out["reason"] = ""
	out["battles"] = first
	out["chained"] = chained
	out["broke"] = broke
	return out


## Newcomer round 4: what a won chain of test battles at a fort cost `perspective`, in AutoBattleResolver.win_cost's shape: its armies at
## `province_id` in `start` (the untouched armies, the fighters it brought) against the same armies in `armies` after the chain, as the
## battles left them (the fallen gone, the wounded keep their wounds).
static func _chain_cost(start: Array, armies: Array, province_id: String, perspective: String) -> Dictionary:
	var ids := {}
	var hp0 := 0
	var n0 := 0
	for a in start:
		if a.owner == perspective and a.location == province_id:
			ids[a.id] = true
			for u in _fighters_of(a):
				hp0 += u.current_hp
				n0 += 1
	var hp1 := 0
	var n1 := 0
	for a in armies:
		if ids.has(a.id):
			for u in _fighters_of(a):
				hp1 += u.current_hp
				n1 += 1
	return {"hp0": hp0, "hp1": mini(hp1, hp0), "fighters": n0, "fell": n0 - n1}


static func _fighters_of(a: Army) -> Array:
	var out: Array = a.units.duplicate()
	if a.commander != null:
		out.append(a.commander)
	if a.ruler != null:
		out.append(a.ruler)
	return out


## A copy of `a` (its units at their hit points) that a test battle can wound and destroy.
static func _clone_army(a: Army) -> Army:
	var c := Army.new()
	c.id = a.id
	c.owner = a.owner
	c.location = a.location
	c.engines = a.engines
	for u in a.units:
		c.units.append(_clone_unit(u))
	if a.commander != null:
		c.commander = _clone_unit(a.commander)
	if a.ruler != null:
		c.ruler = _clone_unit(a.ruler)
	return c


static func _clone_unit(u: Unit) -> Unit:
	var c := Unit.new(u.type, u.owner)
	c.current_hp = u.current_hp
	c.statuses = u.statuses.duplicate(true)  # ARM-1: a test battle counts the blessing per fighter, as the real one does
	return c


## After a test battle, as TurnResolver._fight does: every army of a losing side goes, and so does a winning army
## whose every fighter fell.
static func _remove_losers(state: GameState, sides_in: Array, winner: String) -> void:
	var gone := {}
	for side in sides_in:
		for a in side.armies:
			if side.faction != winner or (a.units.is_empty() and a.commander == null and a.ruler == null):
				gone[a.id] = true
	var kept: Array[Army] = []
	for a in state.armies:
		if not gone.has(a.id):
			kept.append(a)
	state.armies = kept


## True when `fid` has an army at `province_id` and no other faction has.
static func _holds(state: GameState, province_id: String, fid: String) -> bool:
	var mine := false
	for a in state.armies:
		if a.location != province_id:
			continue
		if a.owner != fid:
			return false
		mine = true
	return mine


## The one odds format (newcomer round 2: odds_words).
static func _odds_words(odds: Dictionary) -> String:
	return odds_text(odds)


## The Fortify forecast for `province_id` (§9.2): what the next level costs, when it stands, when it takes
## recruits and how long its walls hold. `orders` are the faction's queued orders: their recruits and Fortify
## orders are paid first, in the order given. Returns {"ok", "code", "reason", "province", "level", "cost",
## "gold_left", "stands" (the turn it stands at the end of), "recruit_from", "recruits", "walls", "text"}.
## Forecast equals result: if no enemy army stands there meanwhile, the level stands at the end of `stands`.
static func fortify(state: GameState, faction_id: String, province_id: String, orders: Array = []) -> Dictionary:
	var out := {"ok": false, "code": "", "reason": "", "province": province_id, "level": 0, "cost": 0, "gold_left": 0,
		"stands": 0, "recruit_from": 0, "recruits": 0, "walls": 0, "text": ""}
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var paid := orders.filter(func(o): return o is RecruitOrder or o is FortifyOrder or o is DefendOrder)
	var priced := TurnResolver.price_recruits(view, faction_id, paid + [FortifyOrder.new(province_id)])
	var r: Dictionary = priced.results.back()
	if not r.ok:
		out.code = String(r.code)
		out.reason = String(r.reason)
		out.text = out.reason
		return out
	var p := view.find_province(province_id)
	var to := int(r.to)
	var turn := view.current_turn + 1
	var turns := int(SiegeRules.level_data(to).turns)
	var walls := SiegeRules.walls_max(to)
	var s := FortData.SIEGE
	var big := int(s.per_troops) * int(s.troops_max)  # troops for the most siege damage from troops
	var raid_turns := SiegeRules.turns_to_breach(walls, int(s.camp))
	var army_turns := SiegeRules.turns_to_breach(walls, int(s.camp) + int(s.troops_max))
	out.ok = true
	out.level = to
	out.cost = int(r.cost)
	out.gold_left = int(r.gold_after)
	out.stands = turn + turns
	out.recruit_from = turn + turns + 1
	out.recruits = SiegeRules.recruit_limit_for(view, faction_id, to)
	out.walls = walls
	out.text = "%s at %s: %d gold now (%d left after your recruits). Built at the end of turn %d if no enemy army stands there; you can recruit %d a turn there from turn %d. Walls %d: against a raid they hold %s, against %d or more troops %s, and they give +%d defense only if stormed. You can build one fort at a time." % [
		SiegeRules.level_name(to), p.name, out.cost, out.gold_left, out.stands, out.recruits, out.recruit_from, walls,
		_count(raid_turns, "turn"), big, _count(army_turns, "turn"), SiegeRules.walls_defense(walls)]
	return out


## How many more of `unit_type_id` one recruit row can queue at `at` (RecruitOrder.at: "" for the capital, a fort's id, or AT_RULER),
## after `orders` (newcomer rounds 1 and 2: recruiting was one click per unit, 6-8 clicks a turn; the card's "+5" and "Max" read this).
## It prices `orders` and then up to `upto` more of the unit with the same TurnResolver.price_recruits the recruitment phase pays with,
## so the gold, the fort's recruits a turn, Warband Muster's limit and an engine's carrier all count. Returns {"max": how many in a row
## are accepted, "price": one's price, "gold_before": the gold the first starts from, "gold_after": [the gold left after 1, 2, ... max],
## "count", "limit": the fort's recruits this turn before them and its limit (0 and 0 without sieges or with the ruler),
## "stop_code", "stop_reason": why the next one would be refused ("" when `upto` were all accepted)}. Pure: `state` is never changed.
static func recruit_room(state: GameState, faction_id: String, unit_type_id: String, at: String = "", orders: Array = [], upto: int = 40) -> Dictionary:
	var out := {"max": 0, "price": 0, "gold_before": 0, "gold_after": [], "count": 0, "limit": 0, "stop_code": "", "stop_reason": ""}
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var paid := orders.filter(func(o): return o is RecruitOrder or o is FortifyOrder or o is DefendOrder)
	var more := []
	for i in upto:
		more.append(RecruitOrder.new(unit_type_id, at))
	var priced := TurnResolver.price_recruits(view, faction_id, paid + more, null, MagicRules.queued_gold(view, faction_id, orders),
		TurnResolver.marches_of(orders))
	var results: Array = priced.results.slice(paid.size())
	var before: Array = priced.results.slice(0, paid.size()).filter(func(r): return bool(r.ok))
	out.gold_before = int(before.back().gold_after) if not before.is_empty() and before.back().has("gold_after") else int(priced.gold_before)
	for r in results:
		if not bool(r.ok):
			out.stop_code = String(r.code)
			out.stop_reason = String(r.reason)
			break
		if int(out.max) == 0:
			out.price = int(r.cost)
			out.count = int(r.get("count", 1)) - 1
			out.limit = int(r.get("limit", 0))
		out.max = int(out.max) + 1
		out.gold_after.append(int(r.gold_after))
	return out


## The recruit forecast at a fort (§9.2): "Spearmen at Stonegate (3 of 4 this turn): they join the Aurel Crown
## army there." `at` is where (RecruitOrder.at: "" for the capital, or a fort's id); `orders` the faction's
## queued orders, paid first. For a siege engine it says which army carries it, and what one more engine
## changes at each siege that faction keeps now. Returns {"ok", "code", "reason", "unit_type", "name", "fort",
## "count", "limit", "price", "joins" (the army's id, "" for a new army), "text"}.
## CW-2: `into` is the army the recruit names (RecruitOrder.into): the forecast joins it, or a new army for NEW_PREFIX.
static func recruit_at(state: GameState, faction_id: String, unit_type_id: String, at: String = "", orders: Array = [],
		into: String = "") -> Dictionary:
	var out := {"ok": false, "code": "", "reason": "", "unit_type": unit_type_id, "name": "", "fort": "", "count": 0, "limit": 0,
		"price": 0, "joins": "", "text": ""}
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var f := view.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, view) if f else null
	if ut == null:
		out.code = "unknown_unit_type"
		out.reason = "That is not a unit you can recruit."
		out.text = out.reason
		return out
	out.name = ut.name
	var paid := orders.filter(func(o): return o is RecruitOrder or o is FortifyOrder or o is DefendOrder)
	var priced := TurnResolver.price_recruits(view, faction_id, paid + [RecruitOrder.new(unit_type_id, at)], null, 0,
		TurnResolver.marches_of(orders))
	var r: Dictionary = priced.results.back()
	if not r.ok:
		out.code = String(r.code)
		out.reason = String(r.reason)
		out.text = out.reason
		return out
	out.ok = true
	out.price = int(r.cost)
	var place := String(r.province)
	out.fort = place
	out.count = int(r.get("count", 0))
	out.limit = int(r.get("limit", 0))
	var where := view.find_province(place).name
	var head := "%s at %s (%d of %d this turn)" % [ut.name, where, out.count, out.limit] if view.sieges else "%s at %s" % [ut.name, where]
	var joins: Army = null
	if not into.is_empty() and not SiegeRules.is_engine(ut):
		var why := TurnResolver.check_into(view, faction_id, RecruitOrder.new(unit_type_id, at, into), place)
		if not why.is_empty():
			out.ok = false
			out.code = String(why.code)
			out.reason = String(why.reason)
			out.text = out.reason
			return out
		joins = null if into.begins_with(RecruitOrder.NEW_PREFIX) else view.find_army(into)
	else:
		# Newcomer round 1: marches run before recruits, so the army a recruit joins is one standing there after this turn's marches
		# (TurnResolver._add_recruit picks it from that board), not one that marches out.
		var marches := TurnResolver.marches_of(orders)
		for a in TurnResolver._sorted_armies(view):
			if a.owner != faction_id or String(marches.get(a.id, a.location)) != place or a.ruler != null:
				continue
			if SiegeRules.is_engine(ut) and not SiegeRules.can_carry(a):
				continue
			if ut.is_commander and a.commander != null:
				continue
			joins = a
			break
	out.joins = joins.id if joins != null else ""
	if SiegeRules.is_engine(ut):
		var who := TurnReportText.army_title(view, joins, false) if joins != null else "the army a recruit forms there first"
		out.text = "%s: %d gold; it joins %s. %s" % [head, out.price, who, FortData.ENGINE_RULE]
		for pid in _sieges_of(view, faction_id):
			var p := view.find_province(pid)
			var mine := SiegeRules.besiegers(view, pid).filter(func(a): return a.owner == faction_id)
			var now := SiegeRules.siege_damage(SiegeRules.troops(mine), SiegeRules.engines_of(mine))
			var more := SiegeRules.siege_damage(SiegeRules.troops(mine), SiegeRules.engines_of(mine) + 1)
			var n_now := SiegeRules.turns_to_breach(p.walls, int(now.total))
			var n_more := SiegeRules.turns_to_breach(p.walls, int(more.total))
			if int(more.total) > int(now.total):
				out.text += " Brought to %s, it would raise the siege damage there from %d to %d: the walls would drop to 0 in %s instead of %s." % [
					p.name, int(now.total), int(more.total), _count(n_more, "turn"), _count(n_now, "turn")]
			else:
				out.text += " Brought to %s, it would change nothing there: your %d troops there work at most %d engines, and at most %d count." % [
					p.name, SiegeRules.troops(mine), SiegeRules.troops(mine) / int(FortData.SIEGE.troops_per_engine), int(FortData.SIEGE.engines_max)]
		return out
	if joins != null:
		var verb := "lead" if ut.is_commander else "join"
		out.text = "%s: they %s %s." % [head, verb, TurnReportText.army_title(view, joins, false)]
	else:
		out.text = "%s: they form a new army there.%s" % [head, _why_new_army(view, faction_id, place, orders)]
	out.text += WickRules.recruit_words(view, faction_id, joins, ut)  # CW-2 (§2.5): what joining does to its flame
	return out


## Newcomer round 1 ("recruits never join the ruler's army, so a new small army forms at the capital every turn"): why a recruit at
## `place` forms a new army when armies of yours stand there, and how to gather recruits instead. "" when no army of yours is there.
static func _why_new_army(view: GameState, faction_id: String, place: String, orders: Array) -> String:
	var marches := TurnResolver.marches_of(orders)
	var leaving: Army = null
	var ruler: Army = null
	for a in TurnResolver._sorted_armies(view):
		if a.owner != faction_id or a.location != place:
			continue
		if String(marches.get(a.id, place)) != place:
			if leaving == null:
				leaving = a
		elif a.ruler != null:
			ruler = a
	var name := view.find_province(place).name if view.find_province(place) != null else place
	if leaving != null:
		return " %s marches out first (marches come before recruits), so it can't take them; leave an army at %s to gather them." % [
			RulerRules._cap(TurnReportText.army_title(view, leaving, false)), name]
	if ruler != null:
		return " Your ruler travels alone, so recruits never join the ruler's army: they gather in an army of their own, and later recruits at %s join that army while it stays there." % name
	return ""


## CW-2 (design/CANDLEWAKE.md §2.5): the orders forecast's flame line for every army of `faction_id` that keeps a flame, where it
## ends the turn under `orders` (its move's destination, or where it stands): [{"army", "text"}], in id order. [] for a faction
## that keeps no flame.
static func wick(state: GameState, faction_id: String, orders: Array = []) -> Array:
	var out := []
	if not WickRules.has_wick(faction_id):
		return out
	var ends := {}
	for o in orders:
		if o is MoveOrder:
			ends[o.army_id] = o.to
	var kindled := MagicRules.kindled_flames(state, faction_id, orders)  # CW-5: this turn's Kindle, cast before the battles
	for a in TurnResolver._sorted_armies(state):
		if a.owner == faction_id and a.flame >= 0:
			out.append({"army": a.id, "text": WickRules.forecast_line(state, a, String(ends.get(a.id, a.location)),
				int(kindled.get(a.id, {}).get("to", -1)))})
	return out


## The forts `faction_id` besieges now, in id order.
static func _sieges_of(state: GameState, faction_id: String) -> Array:
	var out := []
	for p in TurnResolver._sorted_provinces(state):
		if p.owner != faction_id and SiegeRules.is_besieged(state, p.id) and SiegeRules.besieging_faction(state, p.id) == faction_id:
			out.append(p.id)
	return out


# --- fog of war (M5-2, #113; design/M5_MAGIC_FOG.md §2.10, §11.1) -------------------------------------------
# Under fog every forecast runs on the viewer's view (FogRules.view_state, GameState.is_view) and says so briefly: the
# short line, with its guesses one hover away (the ⓘ). Nothing here reads a true state, and the numbers come from the
# same battle_odds and check_move as without fog: fog changes what a forecast knows, never how it counts.

## The mark that a forecast's guesses are one hover away (§2.10).
const INFO := "ⓘ"
## Newcomer round 1: "5 of 13 fell", yet the whole army was gone, and nothing had warned of it. There are no retreats (TurnResolver:
## every army of a side that loses a battle is destroyed, the fighters who flee cut down), so a forecast that isn't a likely win says so.
const LOSS_WARNING := "If you lose, every army of yours in the battle is destroyed, not only the fighters who fall: there are no retreats, and those who flee are cut down."


## How often the test battles were lost, "1 in 5" ("" when none was, or there are no odds). Players, round 1: "likely win 23/24" on turn 1 lost
## the whole army and the ruler, and the player read it as safe; whoever marches on a likely win is told what the other times cost.
static func loss_chance(odds: Dictionary) -> String:
	var n := int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES))
	var lost := n - int(odds.get("wins", n))
	if lost <= 0 or not odds.has("label"):
		return ""
	return "1 in %d" % PortableMath.round_i(float(n) / float(lost)) if lost * 2 <= n else "%d in %d" % [lost, n]


## True when `odds` (a battle_odds-shaped result, or a fog view_odds one with its "top" figure) is a real battle that is not a likely win,
## so its forecast warns that losing destroys the whole army (LOSS_WARNING).
static func loss_risky(odds: Dictionary) -> bool:
	if odds.is_empty() or not odds.has("label") or bool(odds.get("no_odds", false)):
		return false
	if String(odds.label) != "likely win":
		return true
	var top: Dictionary = odds.get("top", {})
	return top.has("label") and String(top.label) != "likely win"


# --- the one odds format (newcomer round 2) ------------------------------------------------------------------
# Newcomer round 2 saw "0% (likely loss) · 0% at range top", "likely loss", "close (12 of 24 test battles)" and "Odds against what
# you can see: 100% (likely win)" for battles, and never understood "at range top". Every place that forecasts a battle (the march
# glance, the move and siege paragraphs, the order lines, the fort panel, the danger warnings) words its odds with these, so they
# read the same everywhere: "likely loss · won 3 of 24 test battles", and under fog, only when it changes the verdict, "if they
# have as many as 20: likely loss · won 0 of 24 test battles".

## The one place that marks what a forecast could not know. Players, round 3: "likely win 22/24" lost all 23, and "~2 of 31 fall" cost 12: the
## enemy had fought with mandates fog had hidden, and nothing in the headline said they weren't counted. When fog hides every mandate of a
## rival with a ruler, `odds` carries "unseen": true (and its cost "hidden": true), and every headline says so (verdict,
## fell_count). Words only: the test battles are as they were.
static func mark_hidden_build(odds: Dictionary, state: GameState, factions: Array) -> void:
	if state == null or not state.fog or not state.is_view:
		return
	for fid in factions:
		var f := state.find_faction(String(fid))
		if f != null and f.id != state.view_of and f.has_ruler() and f.mandates.is_empty():
			odds["unseen"] = true
			if odds.has("cost"):
				odds.cost["hidden"] = true


## AutoBattleResolver.estimate for a forecast, marked with what the viewer could not know. The battle code itself never reads fog.
static func _estimate(sides: Array, ctx: Dictionary, perspective: String, samples: int) -> Dictionary:
	var odds := AutoBattleResolver.estimate(sides, ctx, perspective, samples)
	mark_hidden_build(odds, ctx.get("state"), sides.map(func(x): return String(x.faction)))
	return odds


const UNSEEN := "mandates unseen"


## The verdict every headline starts with: "likely win", or "likely win, mandates unseen" when the enemy's are hidden and so not counted
## (mark_hidden_build). A likely loss is one with or without them.
static func verdict(odds: Dictionary) -> String:
	var label := String(odds.get("label", ""))
	return "%s, %s" % [label, UNSEEN] if bool(odds.get("unseen", false)) and not label.is_empty() and label != "likely loss" else label


## The verdict and the test battles, for a glance: "likely win 22/24", or "likely win 22/24, mandates unseen".
static func tally(odds: Dictionary) -> String:
	var label := String(odds.get("label", ""))
	return "%s %d/%d%s" % [label, int(odds.wins), int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES)), verdict(odds).trim_prefix(label)]


## "likely loss · won 3 of 24 test battles" for a battle_odds-shaped result; "" when there are no odds.
static func odds_words(odds: Dictionary) -> String:
	if odds.is_empty() or not odds.has("label") or not odds.has("wins"):
		return ""
	return "%s · won %d of %d test battles" % [verdict(odds), int(odds.wins), int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES))]


## odds_words without its last words, for a glance line that has a lead of its own: "likely win · won 20 of 24"; "" for none.
static func odds_short(odds: Dictionary) -> String:
	return odds_words(odds).trim_suffix(" test battles")


## Under fog, the odds at the top of what you glimpsed, in plain words, only when they change the verdict: "if they have as many as
## 20: likely loss · won 0 of 24 test battles"; "" otherwise (no fog, exact sight, or the same verdict either way).
static func odds_if_more(odds: Dictionary) -> String:
	var top: Dictionary = odds.get("top", {})
	if not top.has("label") or String(top.label) == String(odds.get("label", "")):
		return ""
	return "if they have as many as %d: %s" % [int(odds.get("top_count", 0)), odds_words(top)]


## A danger's odds for a glance. Players, round 2 (Candlewake, t11): a red "Danger here, if they attack you here: likely win · won 6 of 6",
## for it is a danger only if they have the most of what was glimpsed. Then that is what it says: "likely loss if they have as many as 20".
static func danger_short(odds: Dictionary) -> String:
	var top: Dictionary = odds.get("top", {})
	if String(odds.get("label", "")) != "likely win" or not top.has("label") or String(top.label) == "likely win":
		return odds_short(odds)
	return "%s if they have as many as %d" % [String(top.label), int(odds.get("top_count", 0))]


## Newcomer round 5: "likely loss" said nothing of why. The biggest reason the test battles found against you (AutoBattleResolver's
## odds "why"), in a few words: "they have 56 fighters to your 51" for the bigger force, the factor's own brief otherwise ("the walls of
## Crownkeep (9 of 9) give the defending Aurel Crown +6 defense"). Read from the odds alone, so it says only what the forecast was fought
## on (your view under fog). "" unless the odds are a likely loss with a reason.
static func why_words(odds: Dictionary) -> String:
	var why: Dictionary = odds.get("why", {})
	if why.is_empty() or String(odds.get("label", "")) != "likely loss":
		return ""
	if String(why.id) == "numbers" and int(why.get("theirs", 0)) > 0:
		return "they have %d %s to your %d" % [int(why.theirs), "fighter" if int(why.theirs) == 1 else "fighters", int(why.get("ours", 0))]
	if String(why.id) == "round_cap":  # the side that is not broken within the battle's rounds wins: said from your side
		return "you can't break them within the %d rounds a battle lasts" % AutoBattleResolver.ROUND_CAP
	return String(why.get("brief", ""))


## The odds' reasons for a paragraph that follows odds_text: " Main reasons: a; b." as before, or, once odds_text has said the main
## reason of a likely loss (why_words), the others only (" Other reasons: b."), so no reason is said twice. "" for none.
static func more_reasons(odds: Dictionary) -> String:
	var reasons: Array = odds.get("reasons", []) if odds.get("reasons") is Array else []
	if why_words(odds).is_empty():
		return "" if reasons.is_empty() else " Main reasons: %s." % "; ".join(reasons)
	var said := why_words(odds)
	var rest := reasons.filter(func(r): return not said.contains(String(r)))  # only what was said word for word is left out
	return "" if rest.is_empty() else " Other reasons: %s." % "; ".join(rest)


## The longest glance line (a card's forecast line is one line, cut with "…" past about this many characters).
const GLANCE_CHARS := 56
## Newcomer round 8: what the army card's glance shows whole at 1600x900 before its "…" (its lines are narrower than the strip's).
const CARD_CHARS := 44


## why_words for a glance line, where room is short: "56 fighters to your 51"; the brief otherwise. "" for none.
static func why_short(odds: Dictionary) -> String:
	var words := why_words(odds)
	return words.trim_prefix("they have ") if String(odds.get("why", {}).get("id", "")) == "numbers" else words


## The whole verdict: odds_words, then what winning costs (cost_words), the main reason of a likely loss (why_words) and odds_if_more
## when they matter, after semicolons.
static func odds_text(odds: Dictionary) -> String:
	var words := odds_words(odds)
	if words.is_empty():
		return words
	var cost := cost_words(odds)
	if not cost.is_empty():
		words += "; " + cost
	var why := why_words(odds)
	if not why.is_empty():
		words += "; the main reason: " + why
	var more := odds_if_more(odds)
	words = words if more.is_empty() else "%s; %s" % [words, more]
	var breaks := break_words(odds)
	return words if breaks.is_empty() else "%s; %s" % [words, breaks]


# --- breaking (newcomer round 9) ----------------------------------------------------------------------------
# Newcomer round 9 (t6), and round 1 before it: "likely win, won 21 of 24", and the army killed 5 of 6, broke on morale and was cut down
# fleeing to the last fighter. A side that breaks loses, and there are no retreats (TurnResolver: every army of a losing side is destroyed).
# The rule is unchanged; the forecast says it wherever the test battles saw your side break, with how often.

## What breaking means, in plain words (the codex's "battle_rounds" has the rule).
const BREAK_RULE := "if your side breaks, every fighter there is lost (no retreats)"


## "it broke in 3 of 24 test battles: if your side breaks, every fighter there is lost (no retreats)"; "" when it never broke.
static func break_words(odds: Dictionary) -> String:
	var n := int(odds.get("broke", 0))
	if n <= 0:
		return ""
	return "your side broke in %d of %d test battles: %s" % [n, int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES)), BREAK_RULE]


## break_words for a glance line: "breaks 3/24: all lost, no retreats"; "" when it never broke.
static func break_short(odds: Dictionary) -> String:
	var n := int(odds.get("broke", 0))
	if n <= 0:
		return ""
	return "breaks %d/%d: all lost, no retreat" % [n, int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES))]


# --- what winning costs (newcomer round 4) -------------------------------------------------------------------
# Newcomer round 4: a storm at "likely win · won 24 of 24" cost about 40% of the army's hit points, and nothing had said so. The same
# test battles that give the odds measure it (AutoBattleResolver.add_cost: the average of the won ones, as each left the army: the fallen
# gone, the wounded wounded, since wounds stay after a battle). Said wherever the odds are, in the one format; not for a likely loss,
# where the warning that a loss takes every army there (LOSS_WARNING) is the cost that matters.

## Newcomer round 8 (t5): "likely win · lose ~45% hp" read as "everyone comes home bruised", and 4 of 5 fell. A forecast says first how
## many fighters fall, then the hit points. Fighters are everyone who fights: every unit, the commander and the ruler (fighters_of; the
## army card, the plates and the battle report count the same way).

## "if you win, about 9 of your 37 fighters fall (you lose about 45% of your hit points)"; "" without a cost.
static func cost_words(odds: Dictionary) -> String:
	var c: Dictionary = odds.get("cost", {})
	if c.is_empty() or String(odds.get("label", "")) == "likely loss":
		return ""
	var fell := int(c.fell)
	if fell == 0 and int(c.get("most", 0)) > 0:  # players, round 1: "no fighter falls", and one did
		return "if you win, most likely no fighter falls, at worst %d (you lose about %d%% of your hit points; the wounded stay wounded)" % [int(c.most), int(c.hp_pct)]
	if fell == 0:
		return "if you win, no fighter falls (you lose about %d%% of your hit points; the wounded stay wounded)" % int(c.hp_pct)
	if bool(c.get("hidden", false)):
		return "if you win, %d or more of your %d fighters fall (you have seen none of their mandates, and they aren't counted)" % [fell, int(c.fighters)]
	return "if you win, %s (you lose about %d%% of your hit points)" % [fall_words(fell, int(c.fighters)), int(c.hp_pct)]


## "about 4 of your 5 fighters fall", "about 1 of your 8 fighters falls".
static func fall_words(fell: int, fighters: int) -> String:
	return "about %d of your %d %s %s" % [fell, fighters, "fighter" if fighters == 1 else "fighters", "falls" if fell == 1 else "fall"]


## How many fall, for a glance: "~4", or "4+" when fog hides every mandate they fight with.
static func fell_count(cost: Dictionary) -> String:
	return "%d+" % int(cost.fell) if bool(cost.get("hidden", false)) else "~%d" % int(cost.fell)


## cost_words for a glance line, short enough for the card's (about 44 characters with the odds): "~4 of 5 fighters fall", "no fighter
## falls"; "about 4 of your 5 fighters fall" and the hit points are in the hover's paragraph. "" without a cost.
static func cost_short(odds: Dictionary) -> String:
	if cost_words(odds).is_empty():
		return ""
	var fell := int(odds.cost.fell)
	if fell == 0 and int(odds.cost.get("most", 0)) > 0:
		return "0 to %d %s" % [int(odds.cost.most), "falls" if int(odds.cost.most) == 1 else "fall"]
	return "no fighter falls" if fell == 0 else "%s of %d %s %s" % [fell_count(odds.cost), int(odds.cost.fighters),
		"fighter" if int(odds.cost.fighters) == 1 else "fighters", "falls" if fell == 1 else "fall"]


## The odds and their cost on one glance line: "likely win 24/24 · ~4 of 5 fighters fall" (newcomer round 8: the card's line cut "won 24
## of 24 · about 4 of your 5 fi…"); odds_words when there is no cost to say; "" when there are no odds.
static func odds_line(odds: Dictionary) -> String:
	var cost := cost_short(odds)
	var why := why_short(odds)
	if not why.is_empty():
		# Newcomer round 5: a likely loss says its main reason where it fits a glance line ("likely loss · won 0 of 24 · 56 fighters to
		# your 51"); a longer one stays in the paragraph (odds_text).
		var line := "%s · %s" % [odds_short(odds), why]
		if line.length() <= CARD_CHARS:
			return line
		# Newcomer round 8: the card showed "likely loss · won 0 of 24 · 15 fighters to …"; the tight odds keep the reason whole.
		line = "%s %d/%d · %s" % [verdict(odds), int(odds.wins), int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES)), why]
		if line.length() <= GLANCE_CHARS:
			return line
	if cost.is_empty():
		return odds_words(odds)
	return "%s · %s" % [tally(odds), "%s fall" % fell_count(odds.cost) if bool(odds.get("unseen", false)) and int(odds.cost.fell) > 0 else cost]


## The tightest form, for a line with a lead of its own that must fit the march strip (about 40 characters): "likely win 24/24 · ~4 of
## 5 fall" ("Storm: likely win 24/24 · ~4 of 5 fall"); odds_short when there is no cost to say; "" when there are no odds.
static func odds_tight(odds: Dictionary) -> String:
	var cost := cost_short(odds)
	if cost.is_empty():
		return odds_short(odds)
	var fell := int(odds.cost.fell)
	var tight := cost if fell == 0 and int(odds.cost.get("most", 0)) > 0 else "none fall" if fell == 0 else "%s of %d fall" % [fell_count(odds.cost), int(odds.cost.fighters)]
	if bool(odds.get("unseen", false)) and fell > 0:
		tight = "%s fall" % fell_count(odds.cost)  # the words about what is unseen take the room
	return "%s · %s" % [tally(odds), tight]


## The odds of the other side of a battle: `odds` (battle_odds' shape, one side's wins) seen from the side it fought, with its verdict
## worked out again from the same thresholds. A test battle the first side did not win counts as the other side's.
static func flipped(odds: Dictionary) -> Dictionary:
	if odds.is_empty() or not odds.has("wins"):
		return odds
	var samples := int(odds.get("samples", AutoBattleResolver.ODDS_SAMPLES))
	var wins := samples - int(odds.wins)
	var rate := float(wins) / maxf(1.0, float(samples))
	var label := "close"
	if rate >= AutoBattleResolver.LIKELY_WIN:
		label = "likely win"
	elif rate <= AutoBattleResolver.LIKELY_LOSS:
		label = "likely loss"
	var out := {"ok": true, "code": "", "win_rate": rate, "wins": wins, "samples": samples, "label": label, "reasons": [],
		"text": "%s: won %d of %d test battles." % [RulerRules._cap(label), wins, samples]}
	if bool(odds.get("unseen", false)):
		out["unseen"] = true
	if odds.has("why_for"):
		out["why"] = odds.why_for  # newcomer round 5: what most helped the first side is what most hurt this one
	if odds.has("why"):
		out["why_for"] = odds.why
	return out


# --- danger (newcomer round 2) ---------------------------------------------------------------------------------
# Newcomer round 2: the player's capital (22 units and the ruler in a 9/9 citadel) fell in one turn to an army whose quality the
# plates never showed, their ruler died in a fight they didn't know it was in, and an enemy that could reach the besiegers of
# Deepwood was the sixth line behind "More". dangers() is the one place that says when an enemy army you can see could beat your
# armies where they stand, with the odds in the one format; the army card's first line, the capital's "needs you" warning and the
# turn-start notice all read it. Fog-safe: it reads only `state` (the viewer's view under fog), and armies only remembered (ghosts)
# never count.

## The kept results of dangers(): fighting dozens of test battles per enemy, they are kept per board and viewer.
static var _danger_cache := {}


## The enemy armies `viewer` can see that could attack `viewer`'s armies at `province_id` this turn (those next to it, and those already
## besieging it), each rival faction's together, with `viewer`'s odds of coming through, only where that is not a likely win.
## [{"faction", "from" (province ids), "armies" (ids), "who" (what you see of them, with their kinds), "odds" (viewer's, battle_odds'
## shape, with "top" and "top_count" under fog when the top of the range changes the verdict), "kind" ("storm": they storm your walls;
## "relief": they relieve the fort you besiege, its garrison coming out with them; "battle"), "ruler" (your ruler is there),
## "capital" (it is your capital), "text" (one plain sentence)}]. A capital of yours with no army in it is in danger from any enemy next
## to it: odds {} and "kind" "open".
static func dangers(state: GameState, viewer: String, province_id: String) -> Array:
	var p := state.find_province(province_id) if state != null else null
	if p == null or viewer.is_empty():
		return []
	var f := state.find_faction(viewer)
	var capital := f != null and f.capital == province_id and p.owner == viewer
	var mine := state.armies.filter(func(a): return a.owner == viewer and a.location == province_id)
	if mine.is_empty() and not capital:
		return []
	var by_faction := _danger_rivals(state, viewer, p)
	if by_faction.is_empty():
		return []
	var key := _danger_key(state, viewer, p)
	if _danger_cache.has(key):
		return _danger_cache[key]
	var out := []
	var fids: Array = by_faction.keys()
	fids.sort()
	var ruler := mine.any(func(a): return a.ruler != null)
	for fid in fids:
		var armies: Array = by_faction[fid]
		var d := _danger_from(state, viewer, p, String(fid), armies, mine)
		if d.is_empty():
			continue
		d["faction"] = String(fid)
		d["armies"] = armies.map(func(a): return a.id)
		d["ruler"] = ruler
		d["capital"] = capital
		var from := []
		for a in armies:
			if not from.has(a.location):
				from.append(a.location)
		d["from"] = from
		d["who"] = " and ".join(from.map(func(pid): return "%s at %s" % [_foes_short(state, String(fid), String(pid)),
			state.find_province(String(pid)).name]))
		d["who_short"] = " and ".join(from.map(func(pid): return _foes_brief(state, String(fid), String(pid), state.find_province(String(pid)).name)))
		d["text"] = _danger_text(state, viewer, p, d)
		d["text_short"] = _danger_text(state, viewer, p, d, true)  # ticket 07: the army card's line; the kinds are in `text`, on its hover
		out.append(d)
	if _danger_cache.size() > 128:
		_danger_cache.clear()
	_danger_cache[key] = out
	return out


## Ticket 07: the same sighting in a few words, "the Aurel Crown's ~20 at Stonegate" (fog: "~18-22"; no kinds, they are on the hover).
static func _foes_brief(state: GameState, fid: String, pid: String, place: String) -> String:
	var name := TurnReportText.faction_short(state, fid)  # "the Clans"
	var possessive := "%s%s" % [name, "'" if name.ends_with("s") else "'s"]
	var n := 0
	var seen := {}
	var ruler := false
	for a in state.armies:
		if a.owner != fid or a.location != pid:
			continue
		n += a.units.size() + (1 if a.commander != null else 0)
		ruler = ruler or a.ruler != null
		if seen.is_empty():
			seen = a.seen
	if n <= 0:
		return "%s ruler at %s" % [possessive, place]
	var count := str(n)
	if is_fog_view(state) and not seen.is_empty():
		var total: Dictionary = seen.get("total", FogRules.round_count(0))
		count = _range_words(total) if String(seen.get("level", "")) == FogRules.GLIMPSE else str(int(total.get("shown", 0)))
	var led := 0
	for a in state.armies:
		if a.owner == fid and a.location == pid:
			led += (0 if a.commander == null else 1) + (0 if a.ruler == null else 1)
	# "about 10 (8-12)" on the card and "≈13" on the map: the plate counted the three leaders (players, round 4). In clear sight they are in `n`.
	var leaders := "" if led == 0 or not (is_fog_view(state) and String(seen.get("level", "")) == FogRules.GLIMPSE) else " and %s" % ("a leader" if led == 1 else "%d leaders" % led)
	return "%s %s%s%s at %s" % [possessive, "" if count.is_valid_int() == false else "~", count, leaders, place]


## "about 20 (18-22) fighters of the Aurel Crown (Iron Knights, an Iron Colossus and a Knight Captain)": what you see of `fid`'s armies at
## `pid`, with their kinds (newcomer round 2: the plates said only "≈20"); exact without fog.
static func _foes_short(state: GameState, fid: String, pid: String) -> String:
	if is_fog_view(state):
		return _sighting_short(state, fid, pid)
	var n := 0
	var names := []
	for a in state.armies:
		if a.owner != fid or a.location != pid:
			continue
		n += a.units.size() + (1 if a.commander != null else 0)
		for u in a.units:
			if not names.has(u.type.name):
				names.append(u.type.name)
		if a.commander != null:
			names.append("a %s" % a.commander.type.name)
		if a.ruler != null:
			names.append("their ruler")
	names = _count_repeats(names)
	var head := "%d %s of the %s" % [n, "fighter" if n == 1 else "fighters", _faction_name(state, fid)] if n > 0 else "the ruler of the %s" % _faction_name(state, fid)
	return "%s (%s)" % [head, RulerRules._and_list(names)] if n > 0 and not names.is_empty() else head


## Newcomer round 5 (t17, t23): "a Warchief, a Warchief and a Warchief" made the danger line a wall. Repeated "a X" names become one
## "3 Xs", in the place of the first; every other name is kept as it is, in its order.
static func _count_repeats(names: Array) -> Array:
	var n := {}
	for x in names:
		n[x] = int(n.get(x, 0)) + 1
	var out := []
	for x in names:
		var name := String(x)
		if out.has(name) or n[x] <= 0:
			continue
		if int(n[x]) > 1 and name.begins_with("a "):
			out.append("%d %ss" % [int(n[x]), name.trim_prefix("a ")])
			n[x] = 0
		else:
			out.append(name)
	return out


## The rivals' armies `viewer` can see that could attack `viewer` at `p` this turn: {faction id: [armies]} (see dangers()). Cheap.
static func _danger_rivals(state: GameState, viewer: String, p: Province) -> Dictionary:
	var by_faction := {}
	for a in state.armies:
		if a.owner == viewer or a.owner == IndependentData.FACTION_ID or String(a.seen.get("level", "")) == FogData.MEMORY:
			continue
		var next_door := p.neighbors.has(a.location)
		var besieging := a.location == p.id and state.sieges and p.owner == viewer and SiegeRules.besiegers(state, p.id).has(a)
		if not besieging and not (next_door and may_march(state, a)):  # 12-30: units nobody leads don't come
			continue
		if not by_faction.has(a.owner):
			by_faction[a.owner] = []
		by_faction[a.owner].append(a)
	return by_faction


## Fighters a danger check at `province_id` would put in its test battles (yours there and every rival army that could attack): above
## DANGER_QUICK_FIGHTERS a card works it out after it is drawn (ArmyCard), since one test battle of armies that size takes tens of ms.
const DANGER_QUICK_FIGHTERS := 40


static func danger_fighters(state: GameState, viewer: String, province_id: String) -> int:
	var p := state.find_province(province_id) if state != null else null
	if p == null:
		return 0
	var n := 0
	var rivals := _danger_rivals(state, viewer, p)
	if rivals.is_empty():
		return 0
	for a in state.armies:
		if (a.owner == viewer and a.location == province_id) or rivals.get(a.owner, []).has(a):
			n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
	return n


## dangers()' answer when it is already known for this board (or needs no test battle), null when it would have to fight them first.
static func dangers_known(state: GameState, viewer: String, province_id: String) -> Variant:
	var p := state.find_province(province_id) if state != null else null
	if p == null or _danger_rivals(state, viewer, p).is_empty() or danger_fighters(state, viewer, province_id) <= DANGER_QUICK_FIGHTERS:
		return dangers(state, viewer, province_id)
	var key := _danger_key(state, viewer, p)
	return _danger_cache[key] if _danger_cache.has(key) else null


## The board as dangers() reads it at `p`: the turn, the viewer, and every army there and next door (id, owner, place, fighters and
## hit points, and what is seen of it), so a cached answer is never read for a different board.
static func _danger_key(state: GameState, viewer: String, p: Province) -> String:
	var parts := ["%d|%s|%s|%d|%d" % [state.current_turn, viewer, p.id, p.walls, p.fort_level]]
	for a in state.armies:
		if a.location == p.id or p.neighbors.has(a.location):
			var hp := 0
			for u in a.units:
				hp += u.current_hp
			parts.append("%s@%s:%d/%d/%d/%s" % [a.id, a.location, a.units.size(), hp, 1 if a.ruler != null else 0, JSON.stringify(a.seen)] + ("" if not state.led_march else "/led%d" % (1 if a.commander != null else 0)))
	return "|".join(parts)


## Newcomer round 2, the cost (round 1's turn 32: 62 against 70 next door): one 24-battle forecast of armies that size takes about a
## second on the build box, and a turn start or a card can't wait that long for a warning. A danger is judged on the first DANGER_SAMPLES of
## the forecast's own fixed seeds (the same battles, a prefix of the 24, so it is deterministic and says its count: "won 1 of 6 test
## battles"), and not fought at all when what you can see is lopsided your way (DANGER_SAFE_RATIO, a rough strength guess that only ever
## clears a danger, never makes one). Its odds are its own battle's: no other forecast fights the enemy's attack on you.
const DANGER_SAMPLES := 6
## Your rough strength against theirs, with your ground or walls, at which no danger is fought out: far past what the battle rules turn
## into a loss: at 1.6 to 1 in ArmyValue the stronger side won 98 of 100 measured battles.
const DANGER_SAFE_RATIO := 1.8


## One rival's danger at `p` (see dangers()), or {} when it is a likely win for `viewer` there. Under fog it is judged at the top of what
## is glimpsed (the most they could have), and only a danger fights the shown numbers too, for its first figure.
static func _danger_from(state: GameState, viewer: String, p: Province, fid: String, armies: Array, mine: Array) -> Dictionary:
	if mine.is_empty() and DefenseRules.levy_against(state, p.id, fid, FogData.MEMORY) == null:
		return {"kind": "open", "odds": {}}
	var kind := "battle"
	if state.sieges and p.fort_level > 0 and p.owner != viewer and SiegeRules.besiegers(state, p.id).any(func(a): return a.owner == viewer):
		kind = "relief"
	elif state.sieges and p.fort_level > 0 and p.owner == viewer and p.walls > 0:
		kind = "storm"
	var top_state := state
	if is_fog_view(state):
		var from := []
		for a in armies:
			if a.location != p.id and not from.has(a.location):
				from.append(a.location)
		for pid in from:
			top_state = top_of_range(top_state, viewer, String(pid))
	var top_armies := top_state.armies.filter(func(a): return armies.any(func(b): return b.id == a.id)) if top_state != state else armies
	if danger_ratio(top_state, viewer, p, top_armies, kind) >= DANGER_SAFE_RATIO:
		return {}
	var judged := _danger_odds(top_state, viewer, p, fid, top_armies, kind)
	if not bool(judged.get("ok", false)) or not loss_risky(judged):
		return {}
	if top_state == state:
		return {"kind": kind, "odds": judged}
	var odds := _danger_odds(state, viewer, p, fid, armies, kind)
	if not bool(odds.get("ok", false)):
		return {"kind": kind, "odds": judged}
	odds["top"] = judged
	var n := 0
	for a in top_armies:
		n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
	odds["top_count"] = n
	return {"kind": kind, "odds": odds}


## A rough guess of `viewer`'s strength at `p` against `attackers`: each army's value (ArmyValue), yours with the
## ground you hold (a fort's walls when they storm, the terrain otherwise). Only used to skip fighting out a danger that can't be one.
static func danger_ratio(state: GameState, viewer: String, p: Province, attackers: Array, kind: String) -> float:
	var theirs := 0.0
	for a in attackers:
		theirs += float(ArmyValue.of_army(a, state))
	var ours := 0.0
	for a in state.armies:
		if a.owner == viewer and a.location == p.id:
			ours += float(ArmyValue.of_army(a, state))
	if p.owner == viewer and not attackers.is_empty():
		var levy := DefenseRules.levy_against(state, p.id, String(attackers[0].owner), FogData.MEMORY)  # 12-22: the levy counts
		if levy != null:
			ours += float(ArmyValue.of_army(levy, state))
	if kind == "relief":
		for a in SiegeRules.garrison(state, p.id):
			if a.ruler == null and a.owner != viewer:
				theirs += float(ArmyValue.of_army(a, state))
	var ground := 1.0
	if kind == "storm":
		ground = 1.0 + 0.1 * float(SiegeRules.walls_defense(p.walls))
	elif kind == "battle":
		var bonus: Dictionary = AutoBattleResolver.TERRAIN.get(p.terrain, {})
		ground = 1.0 + 0.1 * float(int(bonus.get("defense", 0)) + int(bonus.get("attack", 0)))
	return ours * ground / theirs if theirs > 0.0 else 99.0


## `viewer`'s odds at `p` if `fid`'s `armies` attack this turn, on the board `state`, on the first DANGER_SAMPLES test seeds: they storm your
## walls from the march (and the besiegers already there with them), relieve their fort you besiege (every garrison army but a ruler
## coming out with them), or fight you in the open.
static func _danger_odds(state: GameState, viewer: String, p: Province, fid: String, armies: Array, kind: String) -> Dictionary:
	var moves := []
	for a in armies:
		if a.location != p.id:
			moves.append(MoveOrder.new(a.id, p.id))
	match kind:
		"storm":
			return storm_odds(state, fid, p.id, moves, [], viewer, DANGER_SAMPLES)
		"relief":
			if moves.is_empty():
				return {}
			var sallies := SiegeRules.garrison(state, p.id).filter(func(a): return a.ruler == null and a.owner == fid).map(func(a): return a.id)
			return flipped(relief_odds(state, fid, moves[0], sallies, moves, DANGER_SAMPLES))
	if state.sieges and p.fort_level > 0:
		return _plan_odds(state, viewer, p.id, moves, {"storms": {}, "sallies": {}}, -1, DANGER_SAMPLES)
	return flipped(battle_odds(state, fid, armies.map(func(a): return a.id), p.id, DANGER_SAMPLES))


## Newcomer round 7: the scenario a danger's odds are for, at the head of its line, so it never reads as the march forecast's ("If you
## march there: ..."; MoveGlance.IF_YOU_MARCH).
const IF_ATTACKED := "if they attack you here:"


## One plain sentence for a danger: who, from where, what they could do, and your odds in the one format.
static func _danger_text(state: GameState, viewer: String, p: Province, d: Dictionary, short: bool = false) -> String:
	var where := "%s, your capital," % p.name if bool(d.capital) else p.name
	var who := String(d.who_short) if short and d.has("who_short") else String(d.who)
	# Newcomer round 5: nothing said that losing the capital ends the game, not even the Danger box of the turn it fell.
	var stake := (" " + capital_stake_text(state, viewer)) if bool(d.capital) and String(d.kind) != "relief" else ""
	var odds := danger_short(d.odds) if short else odds_text(d.odds)  # ticket 07: the card's line says the verdict; the hover, the whole of it
	match String(d.kind):
		"open":
			return "Danger: %s could walk into %s this turn: no army of yours holds it.%s" % [who, where, stake]
		"storm":
			# Newcomer round 10 (t14): the scenario first, as the open-field danger says it, and "together" where armies from next door
			# join those at the walls (the fort panel's own "if only those already at ... storm" line counts only the second).
			var together := " together" if (d.get("from", []) as Array).size() > 1 else ""
			if short:
				return "Danger, %s %s. %s could storm %s%s.%s" % [IF_ATTACKED, odds, RulerRules._cap(who), p.name, together, stake]
			return "Danger, %s %s could storm %s this turn%s. Your odds of holding: %s.%s" % [IF_ATTACKED, who, where, together,
				odds, stake]
		"relief":
			if short:
				return "Danger: %s could relieve %s this turn and fight your besiegers in the open. If you wait, your odds: %s." % [who, p.name, odds]
			return "Danger: %s could relieve %s this turn, its garrison coming out with them, and fight your besiegers in the open. If you wait, your odds: %s." % [
				who, p.name, odds]
	# Newcomer round 7 (t29: this card's "likely loss" read as contradicting the march forecast's "likely win" beside it): the scenario first
	if DefenseRules.any_levies(state) and not state.armies.any(func(a): return a.owner == viewer and a.location == p.id):
		# 12-22: only the levy stands there
		return "Danger, %s %s. %s could attack %s, held only by its %s.%s" % [IF_ATTACKED, odds, RulerRules._cap(who), where,
			DefenseData.levy_name(viewer), stake]
	if short:
		return "Danger, %s %s. %s could attack here.%s" % [IF_ATTACKED, odds, RulerRules._cap(who), stake]
	return "Danger, %s %s. %s could attack your armies at %s this turn.%s" % [IF_ATTACKED, odds, RulerRules._cap(who), where, stake]


## The land win's notice at the start of `viewer`'s turn, from its own view (fog-safe): {"title", "text", "stage" ("count" or "close"),
## "faction", "mine"}, or {} while nobody is near the share. The count itself is LandWin.countdown; this adds where to act: your land that
## is exposed when you are holding on, a rival's land your armies stand next to when it is the one to stop.
static func land_alert(view: GameState, viewer: String) -> Dictionary:
	if not LandWin.in_play(view) or view.find_faction(viewer) == null:
		return {}
	var c := LandWin.countdown(view, viewer)
	if not c.is_empty():
		var more := land_threats_text(view, viewer) if bool(c.mine) else land_reach_text(view, viewer, String(c.faction))
		return {"title": String(c.title), "text": String(c.text) + (" " + more if not more.is_empty() else ""), "stage": "count",
			"faction": String(c.faction), "mine": bool(c.mine)}
	if not LandWin.winner(view).is_empty():
		return {}
	var best := ""
	for f in view.factions:
		var n := LandWin.land(view, f.id)
		if f.out_turn == 0 and n >= LandWin.need(view) - LandWin.NEAR and (best.is_empty() or n > LandWin.land(view, best)):
			best = f.id
	if best.is_empty():
		return {}
	var held := "%d of the %d provinces" % [LandWin.land(view, best), view.provinces.size()]
	var rule := "%d at the end of %d turns in a row" % [LandWin.need(view), LandWin.HOLD]
	if best == viewer:
		return {"title": "You are close to a win by land", "stage": "close", "faction": best, "mine": true,
			"text": "You hold %s. Hold %s and you win the game. A rival who gets there first wins the same way, and your rivals are told how close you are." % [held, rule]}
	var who := Serial.cap(EliminationRules.the_name(view, best))
	return {"title": "%s are close to a win by land" % who, "stage": "close", "faction": best, "mine": false,
		"text": "They hold %s. If they hold %s, they win the game. %s" % [held, rule, land_reach_text(view, viewer, best)]}


## `viewer`'s own provinces a rival army it can see now stands next to, and whose, in words ("" for none). What is only remembered
## under fog is left out.
static func land_threats_text(view: GameState, viewer: String) -> String:
	var parts := []
	for p in view.provinces:
		if p.owner != viewer:
			continue
		var whose := []
		for a in view.armies:
			if a.owner == viewer or a.owner == IndependentData.FACTION_ID or String(a.seen.get("level", "")) == FogData.MEMORY:
				continue
			if (p.neighbors.has(a.location) or a.location == p.id) and not whose.has(a.owner):
				whose.append(a.owner)
		if not whose.is_empty():
			whose.sort()
			parts.append("%s (%s)" % [p.name, RulerRules._and_list(whose.map(func(f): return TurnReportText.faction_short(view, f)))])
	if parts.is_empty():
		return ""
	parts.sort()
	return "Rival armies you can see could march on %s of yours this turn: %s." % ["1 province" if parts.size() == 1 else "%d provinces" % parts.size(),
		RulerRules._and_list(parts)]


## `rival`'s provinces next to `viewer`'s armies, in words, so the warning says where to start.
static func land_reach_text(view: GameState, viewer: String, rival: String) -> String:
	var names := []
	for p in view.provinces:
		if p.owner == rival and view.armies.any(func(a): return a.owner == viewer and (p.neighbors.has(a.location) or a.location == p.id)):
			names.append(p.name)
	names.sort()
	if names.is_empty():
		return "None of your armies stands next to their land."
	return "Your armies can reach %s of theirs: %s." % ["1 province" if names.size() == 1 else "%d provinces" % names.size(), RulerRules._and_list(names)]


## What is at stake at `viewer`'s capital, from VictoryCheck's rule (a player whose capital another faction owns has lost; the game has
## two seats, so it is over then, a draw only if both capitals fall in the same turn): "If Crownkeep falls, you lose the game." "" when
## `viewer` has no capital on the map or no longer holds it. In a three-seat game a fallen capital puts you out and the others play on
## (EliminationRules): "If Crownkeep falls, you are out of the game."
static func capital_stake_text(state: GameState, viewer: String) -> String:
	var f := state.find_faction(viewer) if state != null else null
	var capital := state.find_province(f.capital) if f != null else null
	if capital == null or capital.owner != viewer:
		return ""
	return "If %s falls, %s." % [capital.name, EliminationRules.stake_words(state)]  # three seats: "you are out of the game"


## What losing `viewer`'s ruler costs, from the ruler rules, for a forecast where the ruler fights and it is not a likely win: "If the
## battle is lost, the Great Thornmane is lost with it. Until a successor comes you have no ruler ability, no ruler in battle and no
## sacrifice; mandates stay. God: ...". "" without a living ruler.
static func ruler_loss_text(state: GameState, viewer: String) -> String:
	var f := state.find_faction(viewer) if state != null else null
	if f == null or not RulerRules.has_living_ruler(state, viewer):
		return ""
	var name := RulerRules.current_name(state, viewer)
	var capital := state.find_province(f.capital)
	return "Your ruler, %s, fights here: if the battle is lost, %s is lost with it. Until a successor comes you have no ruler ability, no ruler in battle and no sacrifice; mandates stay. %s" % [
		name, name, RulerRules.succession_text(f.ruler_type, f.kept_power, f.ruler_generation, capital.name if capital else "your capital")]


## ruler_loss_text's first two sentences, for a notice or a card line (the succession is one hover or one Ruler panel away).
static func ruler_loss_short(state: GameState, viewer: String) -> String:
	var text := ruler_loss_text(state, viewer)
	var cut := text.find("; mandates stay.")
	return text.substr(0, cut) + "." if cut >= 0 else text


## True when `state` is one player's view of a fog game (§2.7): its forecasts carry the fog text.
static func is_fog_view(state: GameState) -> bool:
	return state != null and state.fog and state.is_view


## The battle forecast as a fog game shows it (§2.10): battle_odds on the view, plus {"fog", "level" (the target's sight
## level), "no_odds", "short" (the line the hover preview shows), "assumptions" (the ⓘ lines: the sighting with its
## ranges, the mandates and path you know, the kept power you know or assume, "they may have more"), "top" (glimpsed
## only: battle_odds with every glimpsed type at the top of its range)}. Out of sight there are no odds: "ok" false,
## "no_odds" true, "code" "out_of_sight". `memory` and `intel` are the viewer's (GameSession.memory, intel): they say when
## a province was last seen and whether a kept power is known. On a state that is not a fog view this is battle_odds,
## with "fog" false.
static func view_odds(state: GameState, faction_id: String, army_ids: Array, province_id: String, memory: Dictionary = {},
		intel: Dictionary = {}) -> Dictionary:
	if not is_fog_view(state):
		var plain := battle_odds(state, faction_id, army_ids, province_id)
		plain["fog"] = false
		return plain
	var p := state.find_province(province_id)
	if p == null:
		return {"ok": false, "fog": true, "no_odds": true, "level": "", "short": "That is not a province on the map.",
			"text": "That is not a province on the map.", "assumptions": []}
	var level := String(FogRules.sight(state, faction_id).get(province_id, FogRules.VEILED))
	if level == FogRules.VEILED:
		var line := out_of_sight_text(state, faction_id, province_id, memory)
		return {"ok": false, "fog": true, "no_odds": true, "code": "out_of_sight", "level": level, "short": line, "text": line,
			"assumptions": []}
	var asm := assume_spells(state, faction_id, province_id)  # M5-8: a rival's mages with no spell you know cast their first
	var assumed_view: GameState = asm.state
	var odds := battle_odds(assumed_view, faction_id, army_ids, province_id)
	odds["fog"] = true
	odds["level"] = level
	odds["no_odds"] = false
	odds["assumptions"] = []
	odds["assumed_spells"] = asm.assumed
	if not bool(odds.get("ok", false)):
		odds["short"] = String(odds.get("text", ""))
		return odds
	var top_state: GameState = top_of_range(assumed_view, faction_id, province_id) if level == FogRules.GLIMPSE else assumed_view
	if top_state != assumed_view:  # the top of the range adds fighters: the second odds (a "1-2" is at its top already)
		var top := battle_odds(top_state, faction_id, army_ids, province_id)
		if bool(top.get("ok", false)):
			odds["top"] = top
			var n := 0
			for a in top_state.armies:
				if a.location == province_id and a.owner != faction_id:
					n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
			odds["top_count"] = n
	# Newcomer round 2: the one format (odds_text), the top of the range said in plain words only when it changes the verdict.
	odds["short"] = "Odds against what you can see: %s %s" % [odds_text(odds), INFO]
	odds["assumptions"] = fog_assumptions(state, faction_id, province_id, intel, asm.assumed)
	return odds


## The view with every glimpsed rival type at `province_id` at the top of its range (§2.4: the second odds). Each type's
## missing fighters join that rival's first stand-in there at full hit points; commanders and rulers are exact already.
## `state` itself when the top adds no one (every type is at the top of its range already).
static func top_of_range(state: GameState, faction_id: String, province_id: String) -> GameState:
	var d := state.to_dict()
	var done := {}
	var added := {}  # army index -> the index of its first added unit
	for i in d.armies.size():
		var ad: Dictionary = d.armies[i]
		var note: Dictionary = ad.get("seen", {})
		var fid := String(ad.owner)
		if fid == faction_id or String(ad.location) != province_id or String(note.get("level", "")) != FogRules.GLIMPSE \
				or done.has(fid) or ad.has("ruler"):
			continue
		done[fid] = true
		added[i] = ad.units.size()
		var counts: Dictionary = note.get("counts", {})
		for type_id in counts:
			for k in maxi(0, int(counts[type_id].high) - int(counts[type_id].shown)):
				ad.units.append({"type_id": String(type_id), "current_hp": 1, "owner": fid})
		if ad.units.size() == int(added[i]):
			added.erase(i)
	if added.is_empty():
		return state
	var errors := []
	var out := GameState.from_dict(d, errors)
	if out == null:
		return state
	for i in added:
		var units: Array = out.armies[i].units
		for k in range(int(added[i]), units.size()):
			units[k].current_hp = RulerRules.unit_max_hp(out, units[k])
	return out


## The ⓘ lines of a fog forecast at `province_id` (§2.10): for each rival there, what you see of it with its ranges,
## the mandates and path nodes you know, its ruler's kept power (known, with the turn, or assumed at the most it could
## be), and that they may have more.
static func fog_assumptions(state: GameState, faction_id: String, province_id: String, intel: Dictionary = {}, assumed: Dictionary = {}) -> Array:
	var out := []
	var rivals := []
	for a in state.armies:
		if a.location == province_id and a.owner != faction_id and not rivals.has(a.owner):
			rivals.append(a.owner)
	rivals.sort()
	for fid in rivals:
		out.append(sighting_text(state, faction_id, fid, province_id))
		var f := state.find_faction(fid)
		if f.has_ruler():
			var names := f.mandates.map(func(mid): return RulerRules.mandate_name(String(mid)))
			out.append("Mandates you know of: %s." % RulerRules._and_list(names) if not names.is_empty() else "You know none of their mandates.")
			var k: Dictionary = intel.get(fid, {})
			if int(k.get("kept_power", -1)) >= 0:
				out.append("Their ruler's kept power: %d, seen on turn %d." % [f.kept_power, int(k.get("kept_turn", 0))])
			else:
				out.append("Their ruler's kept power: assumed %d, the most it could be with the mandates you know." % f.kept_power)
		if state.paths:
			var nodes := AscensionRules.researched(state, fid).map(func(nid): return AscensionRules.node_name(String(nid)))
			if not nodes.is_empty():
				out.append("Path you know of: %s." % RulerRules._and_list(nodes))
	for fid in assumed:  # M5-8: the spells the odds assume (§11.2)
		var sid := String(assumed[fid])
		var who := _faction_name(state, String(fid))
		out.append("Spells assumed: the %s mages cast %s, the first spell of %s. You haven't seen what they know: a fight, or Far Sight on their capital, shows it." % [
			who + ("'" if who.ends_with("s") else "'s"), MagicRules.spell_name(sid), MagicRules.school_ref(String(MagicRules.spell_data(sid).school))])
	var more := "They may have more you haven't seen."
	if state.magic:
		more = "They may have more you haven't seen, and they may summon creatures or raise a fort there this turn."
	out.append(more)
	return out


## What `viewer` sees of `fid`'s armies at `province_id`, with the ranges (§2.4): "Their armies there: about 20 (18-22)
## fighters of the Thornmane Clans: about 15 Tuskers (13-17) and about 5 Fangthrowers (3-7), led by a Warchief." Exact
## in clear sight; a remembered army says when it was seen.
static func sighting_text(state: GameState, viewer: String, fid: String, province_id: String) -> String:
	var note := {}
	var commanders := []
	var ruler := ""
	for a in state.armies:
		if a.owner != fid or a.location != province_id:
			continue
		if a.ruler != null:
			ruler = a.ruler.type.name
			continue
		if note.is_empty():
			note = a.seen
		if a.commander != null:
			commanders.append(a.commander.type.name)
	var who := _faction_name(state, fid)
	var level := String(note.get("level", ""))
	var types := []
	var counts: Dictionary = note.get("counts", {})
	for type_id in counts:
		var c: Dictionary = counts[type_id]
		var name := FogRules.type_name(state, fid, String(type_id))
		if level == FogRules.GLIMPSE:
			types.append("about %d %s (%d-%d)" % [int(c.shown), name, int(c.low), int(c.high)] if int(c.low) != int(c.high) else "%d %s" % [int(c.shown), name])
		else:
			types.append("%d %s" % [int(c.shown), name])
	var total: Dictionary = note.get("total", FogRules.round_count(0))
	var text := ""
	match level:
		FogRules.GLIMPSE:
			text = "Their armies there: %s fighters of the %s, at full health as far as you know" % [_range_words(total), who]
		FogRules.CLEAR:
			text = "Their armies there: exactly %d fighters of the %s, with the wounds you see" % [int(total.shown), who]
		FogData.MEMORY:
			text = "Remembered there: %s fighters of the %s, %s" % [String(total.text), who, seen_when(state, int(note.get("turn", 0)))]
		_:
			text = "Their ruler is there"
	if not types.is_empty():
		text += ": %s" % RulerRules._and_list(types)
	if not commanders.is_empty():
		text += ", led by %s" % RulerRules._and_list(commanders.map(func(n): return "a %s" % n))
	if not ruler.is_empty():
		text += ", with their ruler, %s (shown at full hit points)" % ruler
	return text + "."


## A glimpsed total as players read it: "about 20 (18-22)", or "1-2" (its own range).
static func _range_words(rc: Dictionary) -> String:
	if String(rc.get("text", "")) == FogData.FEW_TEXT or int(rc.get("low", 0)) == int(rc.get("high", 0)):
		return String(rc.get("text", ""))
	return "%s (%d-%d)" % [String(rc.text), int(rc.low), int(rc.high)]


## "2 turns ago, at the end of turn 5", or "at the start of the game": when a sighting taken after `turn` resolved turns
## was taken, read on the turn `state` is at (the turn being ordered is state.current_turn + 1).
static func seen_when(state: GameState, turn: int) -> String:
	if turn <= 0:
		return "at the start of the game"
	var ago := state.current_turn + 1 - turn
	return "%s, at the end of turn %d" % ["1 turn ago" if ago == 1 else "%d turns ago" % ago, turn]


## The forecast's line for a province out of sight (§2.10): "You can't see Wildmoor (last seen empty 3 turns ago, at the
## end of turn 6 / never seen): any army there will be a surprise. No odds." A remembered army there is named, "if it is
## still there". `memory` (the viewer's) says when it was last seen; without it only a remembered army is named.
static func out_of_sight_text(state: GameState, faction_id: String, province_id: String, memory: Dictionary = {}) -> String:
	var p := state.find_province(province_id)
	var name := p.name if p != null else province_id
	var ghosts := []
	for a in state.armies:
		if a.location == province_id and a.owner != faction_id and String(a.seen.get("level", "")) == FogData.MEMORY and a.ruler == null \
				and not ghosts.has(a.owner):
			ghosts.append(a.owner)
	var entry: Dictionary = memory.get("provinces", {}).get(province_id, {})
	var seen_turn := int(entry.get("seen_turn", -1))
	if not ghosts.is_empty():
		var who := sighting_text(state, faction_id, String(ghosts[0]), province_id).trim_prefix("Remembered there: ").trim_suffix(".")
		return "You can't see %s (last seen with %s): if they are still there you fight them there, and any other army there will be a surprise. No odds." % [name, who]
	if seen_turn >= 0:
		return "You can't see %s (last seen empty %s): any army there will be a surprise. No odds." % [name, seen_when(state, seen_turn)]
	if not memory.is_empty():
		return "You can't see %s (never seen): any army there will be a surprise. No odds." % name
	return "You can't see %s: any army there will be a surprise. No odds." % name


## The move forecast's sentence about a destination with rival armies you can see (§2.10).
static func _fog_enemies_text(state: GameState, faction_id: String, dest: Province, enemies: Array, road: bool) -> String:
	var parts := []
	for fid in enemies:
		parts.append(_sighting_short(state, String(fid), dest.id))
	var text := "At %s you see %s: if they stay, you fight a battle and they defend (%s)." % [dest.name, " and ".join(parts), defender_ground(dest)]
	if not road:
		text += " If they move toward you instead, you meet on the border, where nobody gets terrain."
	return text


## "about 20 (18-22) fighters of the Thornmane Clans (Tuskers, Fangthrowers and a Warchief)": a sighting in a move line.
static func _sighting_short(state: GameState, fid: String, pid: String) -> String:
	var note := {}
	var names := []
	for a in state.armies:
		if a.owner != fid or a.location != pid:
			continue
		if a.ruler != null:
			names.append("their ruler")
			continue
		if note.is_empty():
			note = a.seen
		for u in a.units:
			if not names.has(u.type.name):
				names.append(u.type.name)
		if a.commander != null:
			names.append("a %s" % a.commander.type.name)
	names = _count_repeats(names)
	var total: Dictionary = note.get("total", FogRules.round_count(0))
	var count := _range_words(total) if String(note.get("level", "")) == FogRules.GLIMPSE else str(int(total.get("shown", 0)))
	var head := "%s fighters of the %s" % [count, _faction_name(state, fid)] if not note.is_empty() else "the ruler of the %s" % _faction_name(state, fid)
	return "%s (%s)" % [head, RulerRules._and_list(names)] if not names.is_empty() and not note.is_empty() else head


## The move forecast's sentence about a destination out of sight (§2.10).
static func _veiled_move_text(state: GameState, faction_id: String, dest: Province, remembered: Array) -> String:
	var last := ""
	if not remembered.is_empty():
		last = " (you last saw %s there)" % sighting_text(state, faction_id, String(remembered[0]), dest.id).trim_prefix("Remembered there: ").trim_suffix(".")
	return "You can't see %s%s: if nobody is there, you capture it, but any army there will be a surprise." % [dest.name, last]


## Sight in `move` (§2.10, §11.1): adds to a fog move forecast "sees" (the provinces it will see next turn that are out
## of your sight now, by id), "sight_range" and the sentence. Unchanged without fog, or when the move can't be given.
## CW-2/CW-5: first its flame line, counting a Kindle among `other_orders` (cast before the battles).
static func _with_sight(state: GameState, faction_id: String, order: MoveOrder, army: Army, out: Dictionary, other_orders: Array = []) -> Dictionary:
	if bool(out.get("ok", false)) and army.flame >= 0:
		var kindled := int(MagicRules.kindled_flames(state, faction_id, other_orders).get(army.id, {}).get("to", -1))
		out["text"] = "%s %s" % [String(out.text), WickRules.forecast_line(state, army, order.to, kindled)]  # CW-2 (§2.5): its flame
	if not is_fog_view(state) or not bool(out.get("ok", false)):
		return out
	var s := FogRules.army_sight(army)
	var now := FogRules.sight(state, faction_id)
	var sees := []
	for pid in FogRules.distances(state, order.to, int(s.range)):
		if String(now.get(pid, FogRules.VEILED)) == FogRules.VEILED:
			sees.append(String(pid))
	sees.sort()
	out["sees"] = sees
	out["sight_range"] = int(s.range)
	out["text"] = "%s %s" % [String(out.text), sight_text(state, s, order.to, sees)]
	return out


## "Next turn this army will see Wildmoor and Fangridge, out of your sight now (it has Knights: range 2)." or "From
## Thornvale it sees nothing new (range 1): everything that close is in your sight already."
static func sight_text(state: GameState, army_sight: Dictionary, to: String, sees: Array) -> String:
	var why := "an army sees the provinces next to it"
	match String(army_sight.get("why", "")):
		"scout":
			why = "it has %s" % String(army_sight.scout)
		"commander":
			why = "it has a commander"
		"ruler":
			why = "your ruler is with it"
	var r := int(army_sight.get("range", 1))
	if sees.is_empty():
		return "From %s it sees nothing new (%s: range %d): everything that close is in your sight already." % [
			TurnResolver._province_name(state, to), why, r]
	var names := sees.map(func(pid): return TurnResolver._province_name(state, String(pid)))
	return "Next turn this army will see %s, out of your sight now (%s: range %d)." % [RulerRules._and_list(names), why, r]


static func _faction_name(state: GameState, fid: String) -> String:
	var f := state.find_faction(fid)
	return f.faction_name if f else ""


static func _row(key: String, label: String, before: String, after: String, codex: String, breakdown: Dictionary,
		before_value: int = 0, after_value: int = 0, higher_is_better: bool = true) -> Dictionary:
	return {"key": key, "label": label, "before": before, "after": after, "codex": codex, "breakdown": breakdown,
		"before_value": before_value, "after_value": after_value, "higher_is_better": higher_is_better}


## "1 unit", "3 units": a count with its noun in the right number.
static func _count(n: int, singular: String, plural: String = "") -> String:
	return "%d %s" % [n, singular if n == 1 else (plural if not plural.is_empty() else singular + "s")]


# --- magic (M5-8, #119; design/M5_MAGIC_FOG.md §4, §5.1, §11.2) --------------------------------------------------
# The magic lines of the forecasts. The cast step is previewed by fighting the real resolver (AutoBattleResolver.fight
# on a fixed seed, recording its log) and reading the cast events of the first rounds, so a preview is what a battle
# with those armies will do: the same spreading rule, the same skips, the same targets. Nothing here does rules math
# of its own; the numbers come from AscensionRules, MagicRules and AutoBattleResolver.

## The stand-in force a preview fights when no real one is named (the Magic tab's spellbook, a card's hover): the first
## STAND_IN_TYPES regular, non-mage unit types of the first rival in roster order, STAND_IN_EACH of each, so every rule
## that wants a front rank, a biggest creature or a most numerous type has one.
const STAND_IN_TYPES := 3
const STAND_IN_EACH := 8
## The mages a spell's card imagines casting it (§11.2: "1 Shaman snares every round; a second ...").
const OUTLOOK_MAGES := 2


## What researching arcana node `node_id` first does to the road to your transformation (§4, §11.2: "Researching this
## first delays your transformation by about 1 turn (ETA 9 → 10)"), from the same AscensionRules.eta the research forecast
## uses. The road is the sworn side's or, before the Oath, the open side with the least research to go; the node counts
## with the arcana it still needs. Returns {"applies" (false when it isn't a card to research, or no road is left),
## "delay" (turns, 0 when the slack absorbs it), "before", "after" (the turn it is done at the end of, now and with the
## node first), "extra" (research added), "side", "chain" ([node ids researched first, the node last]), "text",
## "breakdown"}. The forecast is private to its own faction.
static func arcana_delay(state: GameState, faction_id: String, node_id: String, orders: Array = []) -> Dictionary:
	var out := {"applies": false, "delay": 0, "before": 0, "after": 0, "extra": 0, "side": "", "chain": [], "text": "", "breakdown": {}}
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	if not MagicRules.has_magic(view) or not AscensionRules.is_arcana(node_id):
		return out
	var st := String(AscensionRules.node_state(view, faction_id, node_id).state)
	if st == AscensionRules.RESEARCHED or st == AscensionRules.CLOSED:
		return out
	var sworn := AscensionRules.branch(view, faction_id)
	var road := {}
	var side := ""
	for key in AscensionRules.branches_for(faction_id):  # CW-4: the Candlewake's sides too
		if not sworn.is_empty() and String(key) != sworn:
			continue
		var r := AscensionRules.road_need(view, faction_id, String(key))
		if not r.is_empty() and (road.is_empty() or int(r.need) < int(road.need)):
			road = r
			side = String(key)
	if road.is_empty():
		return out  # transformed already, or both sides closed: nothing to delay
	var chain := MagicRules.reach_chain(view, faction_id, node_id)
	var extra := 0
	for nid in chain:
		extra += AscensionRules.node_cost(String(nid), view.pace)
	var pool := AscensionRules.research_points(view, faction_id)
	var rate := int(AscensionRules.research_rate(view, faction_id).rate)
	var was := AscensionRules.eta(int(road.need), pool, rate)
	var now := AscensionRules.eta(int(road.need) + extra, pool, rate)
	if was < 0 or now < 0:
		return out
	var before := view.current_turn + was
	var after := view.current_turn + now
	var delay := after - before
	out.applies = true
	out.delay = delay
	out.before = before
	out.after = after
	out.extra = extra
	out.side = side
	out.chain = chain
	if delay > 0:
		out.text = "Researching this first delays your transformation by about %s (ETA turn %d → %d)." % [_count(delay, "turn"), before, after]
	else:
		out.text = "Researching this first doesn't move your transformation: it is still due at the end of turn %d." % before
	var lines := []
	for nid in chain:
		lines.append({"label": AscensionRules.node_name(String(nid)), "value": AscensionRules.node_cost(String(nid), view.pace),
			"note": "this card" if String(nid) == node_id else "needed first"})
	var desc := "The road to %s still needs %d research, which at %d a turn (with %d saved) is done at the end of turn %d. Put this first and it needs %d: turn %d. %s" % [
		AscensionRules.branch_ref(side), int(road.need), rate, pool, before, int(road.need) + extra, after, RulesCodex.text("arcana")]
	out.breakdown = {"title": "What %s adds to your road" % AscensionRules.node_name(node_id), "description": desc, "lines": lines,
		"total_label": "Research added before your transformation", "total": extra, "codex": "arcana"}
	return out


# --- the cast step, previewed from the real resolver ------------------------------------------------------------

## The first rival of `faction_id` that fields an army (the stand-in foe's faction), or "". Independents never count.
static func rival_of(state: GameState, faction_id: String) -> String:
	for f in state.factions:
		if f.id != faction_id and f.id != IndependentData.FACTION_ID and not f.unit_types.is_empty() and f.out_turn == 0:  # never one that is out
			return String(f.id)
	return ""


## An army of `faction_id` made for a preview and never part of any state: `types` is [[unit type id, count], ...], each
## unit at its full maximum hit points (mandates and path parts included).
static func preview_army(state: GameState, faction_id: String, id: String, location: String, types: Array) -> Army:
	var a := Army.new()
	a.id = id
	a.owner = faction_id
	a.location = location
	var f := state.find_faction(faction_id)
	for t in types:
		var ut: UnitType = TurnResolver.recruitable_type(f, String(t[0])) if f != null else null
		if ut == null:
			continue
		for _i in int(t[1]):
			var u := Unit.new(ut, faction_id)
			u.current_hp = RulerRules.unit_max_hp(state, u)
			a.units.append(u)
	return a


## The regular unit types of `faction_id` a preview force is made of, in roster order: no commanders, rulers, mages or
## summoned creatures, and the units that fight in the front rank first (a second-rank unit only to fill the count, or
## not at all with `front_only`).
static func regular_types(state: GameState, faction_id: String, count: int, front_only: bool = false) -> Array:
	var f := state.find_faction(faction_id)
	var front := []
	var back := []
	if f == null:
		return front
	for ut in f.unit_types:
		if ut.is_commander or ut.is_ruler or ut.summoned or MagicRules.is_mage(ut):
			continue
		if ut.trait_id == AutoBattleResolver.VOLLEY:
			back.append(String(ut.id))
		else:
			front.append(String(ut.id))
	return (front if front_only else front + back).slice(0, count)


## The stand-in foe for `faction_id`'s previews: one army of its first rival (see STAND_IN_TYPES).
static func stand_in_foe(state: GameState, faction_id: String, where: String) -> Array:
	var rival := rival_of(state, faction_id)
	if rival.is_empty():
		return []
	var types := regular_types(state, rival, STAND_IN_TYPES).map(func(t): return [t, STAND_IN_EACH])
	return [preview_army(state, rival, "%s-preview" % rival, where, types)]


## The state `faction_id`'s orders are checked against with its queued SpellbookOrder applied (this turn's battles use
## it, §5.1): the board after a queued sacrifice when none is queued.
static func with_queued_spellbook(state: GameState, faction_id: String, orders: Array = []) -> GameState:
	var board := RulerRules.state_after_orders(state, faction_id, orders)
	for i in range(orders.size() - 1, -1, -1):
		if orders[i] is SpellbookOrder:
			var copy := board.deep_copy([])
			if copy == null:
				return board
			MagicRules.set_spellbook(copy, faction_id, orders[i])
			return copy
	return board


## The cast step of a battle in `where` between `mine` (armies of `faction_id`) and `foes`, read from the real resolver
## (the odds' first fixed seed, recording the log): `defender` is the faction that holds the province ("" when everyone
## arrived: nobody gets terrain or a fort). Returns {"ok", "casts" ([{"round", "faction", "side", "caster", "ruler",
## "spell", "name", "kind", "targets" (how many), "damage", "part", "why", "skipped" ([{"spell", "reason"}])}], in the
## order they were cast in the first `rounds` rounds), "casters" ({faction: [caster names]}: who can cast on each side),
## "skips" ([{"faction", "spell", "reason"}], each once)}.
static func casts(state: GameState, faction_id: String, mine: Array, foes: Array, where: String, defender: String = "",
		rounds: int = 1) -> Dictionary:
	var out := {"ok": false, "casts": [], "casters": {}, "skips": []}
	var province := state.find_province(where)
	if not MagicRules.has_magic(state) or mine.is_empty() or province == null:
		return out
	var by_faction := {}
	for a in mine:
		if not by_faction.has(a.owner):
			by_faction[a.owner] = []
		by_faction[a.owner].append(a)
	for a in foes:
		if not by_faction.has(a.owner):
			by_faction[a.owner] = []
		by_faction[a.owner].append(a)
	var fids: Array = by_faction.keys()
	fids.sort()
	var sides := []
	for fid in fids:
		sides.append({"faction": fid, "armies": by_faction[fid]})
	var ctx := {"kind": "province", "defender": defender, "province": province, "province_ids": [where], "state": state,
		"max_events": 800}
	var r := AutoBattleResolver.fight(sides, ctx, SeededRNG.new(AutoBattleResolver.odds_seed(0)), true)
	var battle_log: Dictionary = r.get("log", {})
	if battle_log.is_empty():
		return out
	out.ok = true
	var fighters := {}
	for f in battle_log.fighters:
		fighters[int(f.id)] = f
	for si in battle_log.sides.size():
		var side: Dictionary = battle_log.sides[si]
		var names := []
		for fid in side.get("casters", []):
			names.append(String(fighters[int(fid)].name))
		out.casters[String(side.faction)] = names
	var skipped := {}
	for e in battle_log.events:
		if String(e.t) != "cast":
			continue
		if int(e.n) > rounds:
			break
		var f: Dictionary = fighters[int(e.by)]
		var fid := String(battle_log.sides[int(f.side)].faction)
		out.casts.append({"round": int(e.n), "faction": fid, "side": int(f.side), "caster": String(f.name), "ruler": String(f.role) == "ruler",
			"spell": String(e.spell), "name": MagicRules.spell_name(String(e.spell)), "kind": String(e.kind), "targets": Array(e.targets).size(),
			"damage": int(e.get("damage", 0)), "part": e.get("part", {}), "why": String(e.get("why", "")), "skipped": Array(e.get("skipped", []))})
		for s in e.get("skipped", []):
			var key := "%s|%s" % [fid, s.spell]
			if not skipped.has(key):
				skipped[key] = true
				out.skips.append({"faction": fid, "spell": String(s.spell), "reason": String(s.reason)})
	return out


## The casts of `faction_id` in a cast result as words (§5.1's example): "Ever-Regent: Sunlance; Sunstone Adept: Shield of
## Law; Sunstone Adept: Sunlance", in the order they cast. "" when it casts nothing.
static func casts_words(result: Dictionary, faction_id: String) -> String:
	var bits := []
	for c in result.get("casts", []):
		if String(c.faction) == faction_id:
			bits.append("%s: %s" % [_one_of(String(c.caster), bool(c.ruler)), String(c.name)])
	return "; ".join(bits)


## "Sunstone Adepts" -> "Adept" (a mage's name is a plural: the last word, in the singular); a ruler's name without its "the".
static func _one_of(name: String, ruler: bool) -> String:
	if ruler:
		return name.trim_prefix("the ")
	var last := name.get_slice(" ", name.get_slice_count(" ") - 1)
	return last.trim_suffix("s") if last.ends_with("s") else last


## The sentences about `faction_id`'s casts in a result: its casters' casts, what it skipped and why, and that its casters
## attack when none had a useful spell. `who` is "Your" or "Their". "" for a side without a caster.
static func casts_sentences(result: Dictionary, faction_id: String, who: String, assumed: String = "") -> String:
	var casters: Array = result.get("casters", {}).get(faction_id, [])
	if casters.is_empty():
		return ""
	var head := "%s casters in round 1%s" % [who, " (assumed: %s)" % assumed if not assumed.is_empty() else ""]
	var words := casts_words(result, faction_id)
	var text := "%s: %s." % [head, words] if not words.is_empty() \
		else "%s: none has a useful spell, so they attack." % head
	var skips := _skip_words(result, faction_id)
	if not skips.is_empty():
		text += " %s." % skips
	return text


## "Shield of Law is skipped: the Spearmen have the fort's +2 defense, ...", one clause for each spell `faction_id` skipped.
static func _skip_words(result: Dictionary, faction_id: String) -> String:
	var skips := []
	for s in result.get("skips", []):
		if String(s.faction) == faction_id:
			skips.append("%s is skipped: %s" % [MagicRules.spell_name(String(s.spell)), String(s.reason)])
	return "; ".join(skips)


## A province's caster armies: [{"province", "armies" (ids), "names" ("the Ever-Regent", "2 Sunstone Adepts")}], one per
## province where `faction_id` has an army with a caster that casts in battle, in province id order.
static func caster_provinces(state: GameState, faction_id: String) -> Array:
	var by_province := {}
	var order := []
	for a in state.armies:
		if a.owner != faction_id:
			continue
		var battle := MagicRules.casters(state, a).filter(func(c): return c.battle == true)
		if battle.is_empty():
			continue
		if not by_province.has(a.location):
			by_province[a.location] = []
			order.append(a.location)
		by_province[a.location].append(a)
	order.sort()
	var out := []
	for pid in order:
		var counts := {}
		var kinds := []
		for a in by_province[pid]:
			for c in MagicRules.casters(state, a):
				if c.battle != true:
					continue
				var nm := String(c.name)
				if not counts.has(nm):
					counts[nm] = {"n": 0, "ruler": String(c.kind) == MagicRules.RULER}
					kinds.append(nm)
				counts[nm].n += 1
		var names := []
		for nm in kinds:
			if counts[nm].ruler:
				names.append(nm)
			else:
				names.append("%d %s" % [counts[nm].n, nm] if counts[nm].n > 1 else "1 %s" % _singular(nm))
		out.append({"province": pid, "armies": by_province[pid].map(func(a): return String(a.id)), "names": names})
	return out


## The battle spellbook previewed for each of `faction_id`'s caster armies (§5.1, §11.2), from the real cast step: for each
## province where it has casters, what they cast in round 1 against a stand-in force, fighting out of the province in the
## open and defending it (its terrain and fort), with the skips. Your queued SpellbookOrder counts. Returns [{"province",
## "name", "armies", "names", "title", "open" (a casts() result), "defend" (a casts() result, or {} when the province gives
## no bonus), "differs" (the two lists of casts are not the same), "lines" (the sentences), "text"}].
static func spellbook_preview(state: GameState, faction_id: String, orders: Array = []) -> Array:
	var out := []
	var board := with_queued_spellbook(state, faction_id, orders)
	if not MagicRules.has_magic(board):
		return out
	for row in caster_provinces(board, faction_id):
		var p := board.find_province(String(row.province))
		var mine := board.armies.filter(func(a): return a.owner == faction_id and a.location == p.id)
		var foes := stand_in_foe(board, faction_id, p.id)
		var title := "%s: %s" % [p.name, RulerRules._and_list(row.names)]
		var open := casts(board, faction_id, mine, foes, p.id, "")
		var lines := ["In the open: %s" % _preview_sentence(open, faction_id)]
		var defend := {}
		var differs := false
		if defender_has_ground(board, p):
			defend = casts(board, faction_id, mine, foes, p.id, faction_id)
			differs = casts_words(defend, faction_id) != casts_words(open, faction_id)
			var same := not differs and _skip_words(defend, faction_id) == _skip_words(open, faction_id)
			lines.append("Defending %s (%s): %s" % [p.name, defender_ground(p), "the same." if same else _preview_sentence(defend, faction_id)])
		out.append({"province": p.id, "name": p.name, "armies": row.armies, "names": row.names, "title": title, "open": open,
			"defend": defend, "differs": differs, "lines": lines, "text": "%s. %s" % [title, " ".join(lines)]})
	return out


## Whether defending `p` gives a terrain or fort bonus (a battle there can differ from one in the open).
static func defender_has_ground(state: GameState, p: Province) -> bool:
	return int(AutoBattleResolver.TERRAIN.get(p.terrain, {}).get("defense", 0)) > 0 or p.has_fort


## "Ever-Regent: Sunlance; Sunstone Adept: Shield of Law." and the skips, for one side of a preview.
static func _preview_sentence(result: Dictionary, faction_id: String) -> String:
	var words := casts_words(result, faction_id)
	var text := "%s." % words if not words.is_empty() else "your casters attack: none has a useful spell here."
	var skips := _skip_words(result, faction_id)
	if not skips.is_empty():
		text += " %s." % skips
	return text


## What a battle spell does once researched (§11.2: "Once researched, with your spellbook as it is: 1 Shaman snares every
## round; a second casts Bloodbolt if you know it, otherwise it snares 6 more"): for 1 and OUTLOOK_MAGES of your mages in
## the open against the stand-in foe, with `spell_id` known, from the real cast step. Returns {"ok", "rows": [{"mages",
## "casts" (casts() entries), "words"}], "text"}; not ok for a ritual, or when the faction has no rival or mage.
static func spell_outlook(state: GameState, faction_id: String, spell_id: String, orders: Array = []) -> Dictionary:
	var out := {"ok": false, "rows": [], "text": ""}
	if not MagicRules.is_battle_spell(spell_id):
		return out
	var board := with_queued_spellbook(state, faction_id, orders)
	if not MagicRules.knows(board, faction_id, spell_id):
		board = AscensionRules.with_nodes(board, faction_id, [spell_id])
	var mage := MagicRules.mage_type(faction_id)
	if board == null or mage == null or rival_of(board, faction_id).is_empty():
		return out
	var where := String(board.find_faction(faction_id).capital)
	var front := regular_types(board, faction_id, 2).map(func(t): return [t, STAND_IN_EACH])
	var rows := []
	var bits := []
	for n in range(1, OUTLOOK_MAGES + 1):
		var mine := preview_army(board, faction_id, "%s-preview" % faction_id, where, front + [[String(mage.id), n]])
		var r := casts(board, faction_id, [mine], stand_in_foe(board, faction_id, where), where, "")
		var cast_names := []
		for c in r.casts:
			if String(c.faction) == faction_id:
				cast_names.append(String(c.name))
		rows.append({"mages": n, "casts": r.casts, "words": casts_words(r, faction_id)})
		bits.append("%s: %s" % [_count(n, "mage"), RulerRules._and_list(cast_names) if not cast_names.is_empty() else "none useful, so they attack"])
	out.ok = true
	out.rows = rows
	out.text = "Once researched, with your spellbook as it is, in the open against a typical force of the %s: %s." % [
		_faction_name(board, rival_of(board, faction_id)), "; ".join(bits)]
	return out


## The provinces a fog view can't see ({province id: true}), for forecasts that say "out of sight" (the cast dialog's risk of a
## ward): {} for a state that is no fog view. MagicRules.forecast_ritual takes it, so the rules never read the fog.
static func veiled_provinces(state: GameState, faction_id: String) -> Dictionary:
	var out := {}
	if not is_fog_view(state):
		return out
	var level := FogRules.sight(state, faction_id)
	for p in state.provinces:
		if String(level.get(p.id, FogRules.VEILED)) == FogRules.VEILED:
			out[p.id] = true
	return out


# --- the spells of a battle you forecast, and what a fog view assumes ----------------------------------------

## The spell a rival's mage is assumed to cast when you know none of its spells (a fog view, §11.2: "Their Shamans:
## assumed Briar Snare"): the battle spell of the first school of its faction, the cheapest to learn. "" when it has none.
static func assumed_spell(faction_id: String) -> String:
	for school in MagicRules.schools(faction_id):
		var first := String(MagicRules.school_data(String(school)).nodes[0])
		if MagicRules.is_battle_spell(first):
			return first
	return ""


## The view with the spells a rival's mages at `province_id` are assumed to cast (§11.2): in a fog view, a rival whose mage
## stands there and who has no spell you know of is given its assumed spell (a copy of the view; `state` itself when none
## needs one). Returns {"state", "assumed": {faction id: spell id}}.
static func assume_spells(state: GameState, faction_id: String, province_id: String) -> Dictionary:
	var out := {"state": state, "assumed": {}}
	if not is_fog_view(state) or not state.magic:
		return out
	for a in state.armies:
		if a.location != province_id or a.owner == faction_id or out.assumed.has(a.owner):
			continue
		if String(a.seen.get("level", "")) == FogData.MEMORY:
			continue
		if not a.units.any(func(u): return MagicRules.is_mage(u.type)):
			continue
		if not MagicRules.known_spells(state, a.owner).is_empty():
			continue
		var sid := assumed_spell(a.owner)
		if not sid.is_empty():
			out.assumed[a.owner] = sid
	if out.assumed.is_empty():
		return out
	var copy := state
	for fid in out.assumed:
		var next := AscensionRules.with_nodes(copy, String(fid), [String(out.assumed[fid])])
		if next == null:
			return {"state": state, "assumed": {}}
		copy = next
	out.state = copy
	return out


## The spells of the battle `army_ids` of `faction_id` would fight at `province_id` (§11.2: "Your 2 Adepts will cast
## Sunlance and Sunlance (Shield of Law has no effect here: ...). Their Shamans: assumed Briar Snare."), read from the real
## cast step against the armies that stand there now. In a fog view a rival's unknown spells are assumed (assume_spells).
## Returns {"ok" (a caster fights on a side), "text", "assumed", "result" (a casts() result)}; not ok without magic, without
## an enemy there, at a fort in a game with sieges (its battle is the siege's plan), or when nobody on either side casts.
static func spells_forecast(state: GameState, faction_id: String, army_ids: Array, province_id: String) -> Dictionary:
	var out := {"ok": false, "text": "", "assumed": {}, "result": {}}
	var province := state.find_province(province_id)
	if not MagicRules.has_magic(state) or province == null or (state.sieges and province.fort_level > 0):
		return out
	var asm := assume_spells(state, faction_id, province_id)
	var board: GameState = asm.state
	var mine := []
	for id in army_ids:
		var a := board.find_army(String(id))
		if a != null and a.owner == faction_id:
			mine.append(a)
	var foes := []
	var holders := []
	for a in board.armies:
		if a.location == province_id and a.owner != faction_id and String(a.seen.get("level", "")) != FogData.MEMORY:
			foes.append(a)
			if not holders.has(a.owner):
				holders.append(a.owner)
	if mine.is_empty() or foes.is_empty():
		return out
	holders.sort()
	var result := casts(board, faction_id, mine, foes, province_id, String(holders[0]) if holders.size() == 1 else "")
	if not result.ok:
		return out
	var parts := []
	var ours := casts_sentences(result, faction_id, "Your")
	if not ours.is_empty():
		parts.append(ours)
	for fid in holders:
		var assumed := String(asm.assumed.get(fid, ""))
		var theirs := casts_sentences(result, String(fid), "Their", MagicRules.spell_name(assumed) if not assumed.is_empty() else "")
		if not theirs.is_empty():
			parts.append(theirs)
	if parts.is_empty():
		return out
	out.ok = true
	out.text = " ".join(parts)
	out.assumed = asm.assumed
	out.result = result
	return out


# --- a mage's second rank (§3.2, §11.2) ------------------------------------------------------------------------

## The ranks of the army a recruit of `unit_type_id` at `at` would join, counting the recruits already ordered there
## (§3.2: "This army will have 8 second-rank and 6 front-rank fighters: its second rank is exposed"). Returns {"ok" (a
## regular unit joining an army that stands or forms), "army" (the army it joins, or "" for a new one), "front", "second",
## "exposed" (more second-rank fighters than front-rank: Skirmish and Wings reach them), "text"}.
static func second_rank(state: GameState, faction_id: String, unit_type_id: String, at: String = "", orders: Array = []) -> Dictionary:
	var out := {"ok": false, "army": "", "front": 0, "second": 0, "exposed": false, "text": ""}
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var f := view.find_faction(faction_id)
	var ut: UnitType = TurnResolver.recruitable_type(f, unit_type_id, view) if f != null else null
	if ut == null or ut.is_commander or ut.is_ruler or SiegeRules.is_engine(ut):
		return out
	var place := f.capital if at.is_empty() else String(at)
	if at == RecruitOrder.AT_RULER:
		var ruler := RulerRules.ruler_army(view, faction_id)
		if ruler == null:
			return out
		place = ruler.location
	var joins: Army = null
	for a in TurnResolver._sorted_armies(view):
		if a.owner == faction_id and a.location == place and a.ruler == null:
			joins = a
			break
	var front := 0
	var second := 0
	var counted := []
	if joins != null:
		for u in joins.units:
			counted.append(u.type)
	# What is already ordered there joins the same army (or forms the new one), in the order given.
	for o in orders:
		if o is RecruitOrder:
			var t: UnitType = TurnResolver.recruitable_type(f, o.unit_type_id, view)
			var where := f.capital if String(o.at).is_empty() else String(o.at)
			if o.at == RecruitOrder.AT_RULER:
				var r := RulerRules.ruler_army(view, faction_id)
				where = r.location if r != null else ""
			if t != null and where == place and not t.is_commander and not SiegeRules.is_engine(t):
				counted.append(t)
	counted.append(ut)
	for t in counted:
		if t.trait_id == AutoBattleResolver.VOLLEY or t.trait_id == MagicData.MAGE_TRAIT:
			second += 1
		else:
			front += 1
	out.ok = true
	out.army = String(joins.id) if joins != null else ""
	out.front = front
	out.second = second
	out.exposed = second > front
	var who := TurnReportText.army_name(view, joins.id, faction_id) if joins != null else "the new army it forms"
	var counts := "%d second-rank and %d front-rank fighters" % [second, front]
	if out.exposed:
		out.text = "This army (%s) will have %s: its second rank is exposed, so Fangthrowers, Seraphs and other Skirmish or Wings fighters reach it at once." % [who, counts]
	else:
		out.text = "This army (%s) will have %s: the second rank stays safe behind the front rank." % [who, counts]
	return out


# --- the cast dialog's budget (§6.1, §11.2) -------------------------------------------------------------------

## The gold line of the cast dialog (§11.2: "Gold after your queued rituals and recruits: 5"): the gold left once the rituals
## in `orders` (the one being decided among them, last) and the queued recruits are paid, from the same
## gold_after_recruits the orders list shows. Returns {"gold_after", "rituals" (gold the rituals take), "text", "breakdown"}.
static func cast_budget(state: GameState, faction_id: String, orders: Array = []) -> Dictionary:
	var view := RulerRules.state_after_orders(state, faction_id, orders)
	var reserved := MagicRules.queued_gold(view, faction_id, orders)
	var paid := orders.filter(func(o): return o is RecruitOrder or o is FortifyOrder or o is DefendOrder)
	var g := gold_after_recruits(view, faction_id, paid, orders, reserved)
	var text := "Gold after your queued rituals and recruits: %d." % int(g.gold_after)
	var lines := [{"label": "Gold now", "value": int(g.gold_now), "note": "in your treasury"}]
	if reserved > 0:
		lines.append({"label": "Queued rituals", "value": -reserved, "note": "paid first, in the rituals phase"})
	if int(g.spent) > 0:
		lines.append({"label": "Queued recruits", "value": -int(g.spent), "note": "paid after the rituals"})
	var b := {"title": "Gold after your queued rituals and recruits", "description": "%s %s" % [String(g.text), RulesCodex.text("cast_order")],
		"lines": lines, "total_label": "Gold left", "total": int(g.gold_after), "codex": "cast_order"}
	return {"gold_after": int(g.gold_after), "rituals": reserved, "text": text, "breakdown": b}


# --- what a hex or shield is worth (§11.2) --------------------------------------------------------------------

## A hex's or shield's worth in one exchange, from AutoBattleResolver's own hit chance and damage (§11.2: "Against the
## Crown's Knights, each snared Knight deals about 1.2 less damage that round"): the rival's hardest-hitting front-rank unit
## type against your first front-rank unit type, with the spell's part on whoever it lands on, and what that is over the
## `count` units the spell covers. Mastery counts (the count). Returns {"ok" (a hex or shield, and a rival to fight),
## "text", "less" (expected damage one covered unit's exchange loses per attack), "saved" (rounded, over `count` units),
## "breakdown"}.
static func spell_worth(state: GameState, faction_id: String, spell_id: String) -> Dictionary:
	var out := {"ok": false, "text": "", "less": 0.0, "saved": 0, "breakdown": {}}
	var sp := MagicRules.spell_data(spell_id)
	var kind := String(sp.get("kind", ""))
	if kind != "hex" and kind != "shield":
		return out
	var rival := rival_of(state, faction_id)
	var mine := regular_types(state, faction_id, 1)
	var theirs := regular_types(state, rival, 6, true) if not rival.is_empty() else []
	if mine.is_empty() or theirs.is_empty():
		return out
	var hitter := String(theirs[0])
	for t in theirs:
		if int(RulerRules.unit_stats(state, rival, String(t)).attack) > int(RulerRules.unit_stats(state, rival, hitter).attack):
			hitter = String(t)
	var attacker := RulerRules.unit_stats(state, rival, hitter)
	var target := RulerRules.unit_stats(state, faction_id, String(mine[0]))
	var part := int(sp.get("value", 0))
	var attack_now := int(attacker.attack)
	var defense_now := int(target.defense)
	var attack_then := attack_now + (part if kind == "hex" else 0)
	var defense_then := defense_now + (part if kind == "shield" else 0)
	var school := String(sp.get("school", ""))
	var bonus := int(MagicRules.mastery_bonus(state, faction_id, school, MagicRules.MAGE).value)
	var count := int(MagicRules.spell_numbers(spell_id, bonus).count)
	var chance_now := AutoBattleResolver.hit_chance(attack_now, defense_now)
	var chance_then := AutoBattleResolver.hit_chance(attack_then, defense_then)
	var damage_now := AutoBattleResolver.damage(attack_now, defense_now)
	var damage_then := AutoBattleResolver.damage(attack_then, defense_then)
	var each_now := chance_now / 100.0 * damage_now
	var each_then := chance_then / 100.0 * damage_then
	var less := each_now - each_then
	var all_now := PortableMath.round_i(count * each_now)
	var all_then := PortableMath.round_i(count * each_then)
	var hitter_name := String(attacker.name)
	var target_name := String(target.name)
	var text := ""
	var covered := _singular(hitter_name if kind == "hex" else target_name)
	if kind == "hex":
		text = "Against %s %s (attack %d) hitting your %s (defense %d): hit chance %d%% → %d%%, damage %d → %d, so each %s %s deals about %.1f less damage that round." % [
			_possessive_name(TurnReportText.faction_short(state, rival)), hitter_name, attack_now, target_name, defense_now, chance_now, chance_then, damage_now,
			damage_then, "snared" if spell_id == "briar_snare" else "weakened", covered, less]
	else:
		text = "Your %s (defense %d) attacked by %s %s (attack %d): hit chance %d%% → %d%%, damage %d → %d, so each covered %s takes about %.1f less damage that round." % [
			target_name, defense_now, _possessive_name(TurnReportText.faction_short(state, rival)), hitter_name, attack_now, chance_now, chance_then, damage_now,
			damage_then, covered, less]
	if count > 0:
		text += " Over the %d units it covers that is about %d damage a round." % [count, all_now - all_then]
	out.ok = true
	out.text = text
	out.less = less
	out.saved = all_now - all_then
	var lines := [
		{"label": "Without it: %d × %d%% × %d damage" % [count, chance_now, damage_now], "value": all_now, "note": "expected damage a round"},
		{"label": "With %s: %d × %d%% × %d damage" % [MagicRules.spell_name(spell_id), count, chance_then, damage_then], "value": -all_then,
			"note": "expected damage a round"}]
	out.breakdown = {"title": "%s against the %s" % [MagicRules.spell_name(spell_id), hitter_name],
		"description": "The exchange fought with the battle's own hit chance (60%% + 4 for each point of attack over defense, 30%% to 90%%) and damage (half the attack, rounded up, less a quarter of the defense, rounded down), for the %s's hardest-hitting front-rank unit and your first one. %s" % [
			_faction_name(state, rival), RulesCodex.text(String(sp.get("codex", "magic")))],
		"lines": lines, "total_label": "Damage saved a round (expected)", "total": all_now - all_then,
		"codex": String(sp.get("codex", "magic"))}
	return out


## "Spearmen" -> "Spearman", "Knights" -> "Knight", "War Bear" -> "War Bear": a unit type's name for one of them.
static func _singular(name: String) -> String:
	if name.ends_with("men"):
		return name.trim_suffix("men") + "man"
	return name.trim_suffix("s") if name.ends_with("s") else name


## "the Crown's", "the Clans'": a faction's possessive, for running text.
static func _possessive_name(name: String) -> String:
	return "%s%s" % [name, "'" if name.ends_with("s") else "'s"]


## Whether `army` could march this turn as far as you can see: it needs no leader, or somebody of its own stands with it who could lead it
## (its ruler, or a commander: musters come before marches). A stand-in under fog that doesn't show who leads it counts as led.
## (12-30; it stands here and not in OfficerRules because it reads sightings, which no rule may.)
static func may_march(state: GameState, army: Army) -> bool:
	if not OfficerRules.needs_leader(state, army):
		return true
	if not army.seen.is_empty() and String(army.seen.get("level", "")) != FogRules.CLEAR:
		return true
	return state.armies.any(func(a): return a.owner == army.owner and a.location == army.location and (a.ruler != null or a.commander != null))
