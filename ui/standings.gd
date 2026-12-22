class_name Standings
extends RefCounted
## Newcomer round 6 (a game of three on Noonfork): "no standings, no idea who is winning, nothing shows the two computers at war with each
## other; it felt like 2 against 1". The standings of a game of three as the viewer knows them, for the opponent plaque's Standings chip:
## each faction's land (who owns a province is public, so its count is exact), the gold that land pays, the fighters the viewer can see
## or remembers of it, whether it is out, the battles the viewer saw or heard of between its two rivals, and how a game of three is won.
## Pure: it reads the viewer's own view (GameSession.state_for), never the truth, and the session's per-viewer rival_battles.
##
##   rows(view, viewer, players) -> [{"faction", "name", "you", "out_turn", "provinces", "land_income", "fighters", "remembered",
##                                     "seen_all"}], the factions in the order they stand (land, then its gold; one that is out last)
##   rival_lines(view, viewer, battles) -> ["The Crown and the Clans last fought on turn 18 at Hollowcross: the Clans won (3 battles)."]
##   text(view, viewer, players, battles) -> the chip's hover, in plain words
##   short(row) -> "7 provinces · land +55 · ~90 fighters seen"

const HOW_TO_WIN := "How a game of three is won: the last faction standing wins. A faction whose capital another holds at the end of a turn is out. There is no diplomacy: your two rivals are each other's rivals too."


static func rows(view: GameState, viewer: String, players: Array) -> Array:
	var out := []
	if view == null:
		return out
	for fid in players:
		var f := view.find_faction(String(fid))
		if f == null:
			continue
		var land := 0
		var gold := 0
		for p in view.provinces:
			if p.owner == f.id:
				land += 1
				gold += p.income
		var seen := 0
		var remembered := 0
		for a in view.armies:
			if a.owner != f.id:
				continue
			var n := a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
			if String(a.seen.get("level", "")) == FogData.MEMORY:
				remembered += n
			else:
				seen += n
		out.append({"faction": f.id, "name": f.faction_name, "you": f.id == viewer, "out_turn": f.out_turn, "provinces": land,
			"land_income": gold, "fighters": seen, "remembered": remembered, "seen_all": f.id == viewer or not FogView.active(view)})
	out.sort_custom(func(a, b):
		if (int(a.out_turn) > 0) != (int(b.out_turn) > 0):
			return int(a.out_turn) == 0
		if int(a.provinces) != int(b.provinces):
			return int(a.provinces) > int(b.provinces)
		if int(a.land_income) != int(b.land_income):
			return int(a.land_income) > int(b.land_income)
		return String(a.faction) < String(b.faction))
	return out


## One row in a line: "7 provinces · land +55 · ~90 fighters seen (12 more as last seen)"; "out on turn 14" for a faction that is out.
static func short(row: Dictionary) -> String:
	if int(row.out_turn) > 0:
		return "out on turn %d" % int(row.out_turn)
	var parts := ["%d %s" % [int(row.provinces), "province" if int(row.provinces) == 1 else "provinces"], "land +%d" % int(row.land_income)]
	if bool(row.seen_all):
		parts.append("%d fighters" % int(row.fighters))
	else:
		var f := "~%d fighters seen" % int(row.fighters)
		if int(row.remembered) > 0:
			f += " (%d more as last seen)" % int(row.remembered)
		parts.append(f)
	return " · ".join(parts)


## The battles between `viewer`'s two rivals it saw or heard of (GameSession.rival_battles), latest first: "The Crown and the Clans last
## fought on turn 18 at Hollowcross: the Clans won (3 battles seen)." [] when none.
static func rival_lines(view: GameState, viewer: String, battles: Dictionary) -> Array:
	var keys: Array = battles.keys()
	keys.sort_custom(func(a, b): return int(battles[a].turn) > int(battles[b].turn) or (int(battles[a].turn) == int(battles[b].turn) and String(a) < String(b)))
	var out := []
	for k in keys:
		var b: Dictionary = battles[k]
		var ids: PackedStringArray = String(k).split("|")
		if ids.size() != 2 or ids.has(viewer):
			continue
		var p := view.find_province(String(b.province)) if view != null else null
		var where := " at %s" % p.name if p != null else ""
		var won := ""
		if not String(b.winner).is_empty():
			won = ": %s won" % TurnReportText.faction_short(view, String(b.winner))
		var many := " (%d battles seen)" % int(b.count) if int(b.count) > 1 else ""
		out.append("%s and %s last fought on turn %d%s%s%s." % [RulerRules._cap(TurnReportText.faction_short(view, ids[0])),
			TurnReportText.faction_short(view, ids[1]), int(b.turn), where, won, many])
	return out


## Newcomer round 10 (t18): the provinces one rival took from the other (GameSession.rival_captures), latest first: "The Clans took 3
## provinces from the Candlewake (last on turn 18, Midfold)." [] when none.
static func capture_lines(view: GameState, viewer: String, captures: Dictionary) -> Array:
	var keys: Array = captures.keys()
	keys.sort_custom(func(a, b): return int(captures[a].turn) > int(captures[b].turn) or (int(captures[a].turn) == int(captures[b].turn) and String(a) < String(b)))
	var out := []
	for k in keys:
		var c: Dictionary = captures[k]
		var ids: PackedStringArray = String(k).split("|")
		if ids.size() != 2 or ids.has(viewer):
			continue
		var p := view.find_province(String(c.province)) if view != null else null
		var n := int(c.count)
		out.append("%s took %s from %s (last on turn %d%s)." % [RulerRules._cap(TurnReportText.faction_short(view, ids[0])),
			"a province" if n == 1 else "%d provinces" % n, TurnReportText.faction_short(view, ids[1]), int(c.turn),
			", %s" % p.name if p != null else ""])
	return out


## The Standings chip's second line in a game with the land win (LandWin): {"text", "stage"}: "You: 7 of 12" or "Clans 7, you 5 of 12", then "Clans: 10 of 12"
## once a rival is close and "Clans: last turn" when they win unless someone stops them. "" without the rule.
static func race_line(view: GameState, viewer: String) -> Dictionary:
	if not LandWin.in_play(view):
		return {"text": "", "stage": ""}
	var need := LandWin.need(view)
	var fid := LandWin.front_runner(view)
	if fid.is_empty():
		var ours := LandWin.land_of(view, viewer)
		var best := ""
		var most := ours
		for f in view.factions:
			if LandWin.land_of(view, f.id) > most:
				best = f.id
				most = LandWin.land_of(view, f.id)
		if best.is_empty():
			return {"text": "You: %d of %d" % [ours, need], "stage": ""}
		var name := TurnReportText.faction_short(view, best).trim_prefix("the ")
		if view.find_faction(viewer) == null:  # nobody in particular is looking (watch mode)
			return {"text": "%s: %d of %d" % [name, most, need], "stage": ""}
		return {"text": "%s %d, you %d of %d" % [name, most, ours, need], "stage": ""}
	var who := "You" if fid == viewer else TurnReportText.faction_short(view, fid).trim_prefix("the ")
	var at := LandWin.stage(view, fid)
	if at == LandWin.HOLDING:
		return {"text": "%s: last turn" % who if LandWin.win_turn(view) == view.current_turn + 1 else "%s: turn %d" % [who, LandWin.win_turn(view)], "stage": at}
	return {"text": "%s: %d of %d" % [who, LandWin.land_of(view, fid), need], "stage": at}


## The Standings chip's hover: a line per faction, who leads, the rivals' own battles and land taken from each other, and how the game
## is won.
static func text(view: GameState, viewer: String, players: Array, battles: Dictionary, captures: Dictionary = {}) -> String:
	var list := rows(view, viewer, players)
	var lines := []
	for r in list:
		lines.append("%s%s: %s" % [String(r.name), " (you)" if bool(r.you) else "", short(r)])
	var standing := list.filter(func(r): return int(r.out_turn) == 0)
	if standing.size() >= 2 and int(standing[0].provinces) > int(standing[1].provinces):
		lines.append("Most land: %s." % ("you" if bool(standing[0].you) else String(standing[0].name)))
	var race := LandWin.alert(view, viewer)
	if not race.is_empty():
		lines.append(String(race.short))
	var fought := rival_lines(view, viewer, battles)
	var taken := capture_lines(view, viewer, captures)
	if fought.is_empty() and taken.is_empty():
		var rivals := standing.filter(func(r): return not bool(r.you))
		if rivals.size() >= 2:
			lines.append("You have not seen or heard of a battle between %s and %s yet." % [TurnReportText.faction_short(view, String(rivals[0].faction)),
				TurnReportText.faction_short(view, String(rivals[1].faction))])
	else:
		if fought.is_empty():
			var rivals := standing.filter(func(r): return not bool(r.you))
			if rivals.size() >= 2:
				lines.append("You have not seen a battle between %s and %s, but land has changed hands between them:" % [
					TurnReportText.faction_short(view, String(rivals[0].faction)), TurnReportText.faction_short(view, String(rivals[1].faction))])
		lines.append_array(fought)
		lines.append_array(taken)
	var fog := FogView.active(view) if view != null else false
	var note := "Land is public: anyone can see who owns a province. Land +N is the gold that land pays a turn before mandates and upkeep."
	if fog:
		note += " Fighters are only those you can see now, and the ones you remember as last seen; there may be more."
	lines.append(note)
	lines.append(HOW_TO_WIN)
	if LandWin.in_play(view):
		lines.append(LandWin.rule_text(view))
	return "\n".join(lines)
