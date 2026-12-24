class_name Herald
extends RefCounted
## 12-22, the owner's ask ("little announcement panels like how the old Total War games work... if something noteworthy happens, I would
## like to see a little modal pop up in the middle of the screen"): which events of a turn earn a panel, and what each panel says. Pure
## code: no nodes, no session. Like ChronicleModel it reads only the VIEWER'S report (GameSession.turn_report_for, already filtered for
## fog) and the state as the viewer sees it, so a panel can never say what the Chronicle could not.
##
## A PANEL is a Dictionary:
##   id        "t<turn>.<rule key>.<event index>": told once per seat
##   key       the rule's key in RULES; tier "major" or "minor" (the setting: All / Major only / Off)
##   rank      lower first: the order several panels of one turn are shown in
##   tone      "good", "bad" or "": the medallion's ring
##   title     a few words; lines  one or two short sentences, never more (the owner's loudest note: too much text on screen)
##   image     a NoticeArt medallion key (the painted round images the Chronicle already has), kind its fallback
##   node      "" or the Oath or transformation it is about: the panel shows that node's picture (PathArt), the research screen's own
##   picture   "" or a res:// image the event itself names (numbers.picture): a landmark's own painting, in place of the medallion
##   portrait  {} or {"unit": type id, "faction"} / {"ruler": ruler type id, "name"}: a painted card beside the text
##   sound     a GameAudio event ("" for none)
##   action    "" or "map" (Show me: the map centres on `province`), "battle" (Show me: `battle`'s report), "research" (Choose next)
##   chronicle the Chronicle card that holds the detail ("t<turn>.e<index>"; "" for none): Read more opens it
##
## ADDING AN EVENT IS ONE LINE in RULES: [event type, variant, tier, rank, tone, image, sound, title, line 1, line 2, action]. {names} are
## filled from fields() (the event's own numbers and the names in the viewer's state); a line whose {name} has no value is dropped, so a
## rebuilt fog event (which holds only its safe numbers) can only say less, never something wrong. variant() picks the row: who it
## happened to, and what kind of place. An event with no row, or whose variant is "", makes no panel: an ordinary battle or province
## stays in the report.

const MODES := ["all", "major", "off"]
const MODE_NAMES := {"all": "All", "major": "Major only", "off": "Off"}
const MODE_HELP := "Small panels in the middle of the screen when something noteworthy happens: a path sworn, research done, a capital or fort taken or lost, a ruler slain, a rival out of the game. They come after the turn has played out, one at a time. Major only leaves out research and forts. Off leaves it all to the Chronicle."
const HOST_PANEL_TIER := 4
## Where an event's own painting lives, by the id in its numbers: numbers.landmark -> LANDMARK_ART % id, numbers.host -> HOST_ART % id.
## The panel shows it when the file is there (the neutrals lane installs accepted ones) and the event's medallion until then.
const LANDMARK_ART := "res://assets/ui/landmarks/%s.webp"
const HOST_ART := "res://assets/ui/hosts/%s.webp"
const RITE_ART := "res://assets/ui/rites/rite_%s.webp"  # 12-23: a people's Ascension, by its faction
const HOW_WORDS := {"battle": "after the battle there", "hold": "on land you hold"}
const MAX_LINES := 2
const MAX_LINE := 100  # characters: a line this long still fits the panel in two rows

##            event type      variant          tier     rank tone    image             sound                title, line 1, line 2, action
const RULES := [
	["land",          "rival_count",   "major",  0, "bad",  "province_lost",  "war_horn",          "{who} win by land {when}", "They hold {land} of {of} provinces and need {need}.", "Take {take} from them to stop it.", ""],
	["land",          "mine_count",    "major",  1, "good", "province_taken", "",                  "You win by land {when}", "You hold {land} of {of} provinces and need {need}.", "{spare_line}", ""],
	# 12-23 (RiteRules): the Ascension, begun, close to its end, broken
	["rite_began",    "rival",         "major",  0, "bad",  "ritual_cast",    "war_horn",          "{who} ascend at {n_place}", "They win when turn {n_ends_turn} ends, unless someone takes {n_place} or kills their ruler there.", "{reach_line} {march_line}", "map"],
	["rite_began",    "you",           "major",  0, "good", "oath_sworn",     "research_complete", "{n_name} has begun", "Keep your ruler at {n_place} until turn {n_ends_turn} ends and you win. Half your gold goes into it.", "{march_line}", "map"],
	["rite_count",    "rival_last",    "major",  0, "bad",  "ritual_cast",    "war_horn",          "{who} ascend when this turn ends", "This is the last turn to take {n_place} or kill their ruler there.", "{reach_line} {march_line}", "map"],
	["rite_count",    "rival",         "major",  1, "bad",  "ritual_cast",    "",                  "{who} ascend in {n_left} turns", "Take {n_place}, or kill the ruler who stands there.", "{reach_line} {march_line}", "map"],
	["rite_count",    "you_last",      "major",  1, "good", "oath_sworn",     "",                  "You ascend when this turn ends", "Hold {n_place} and keep your ruler there.", "{march_line}", "map"],
	["rite_count",    "you_twice",     "major",  1, "good", "battle_won",     "",                  "The turn counted twice", "{hunt_line}", "{n_left} turns left at {n_place}. {march_line}", "map"],
	["rite_count",    "rival_twice",   "major",  1, "bad",  "ritual_cast",    "",                  "{n_name} gains a turn", "{hunt_line}", "{n_left} turns left. {reach_line}", "map"],
	["rite_broken",   "yours",         "major",  0, "bad",  "ruler_fallen",   "ruler_death",       "{n_name} is broken", "{why_line}", "You may begin another from turn {n_rest_until}.", "map"],
	["rite_broken",   "by_you",        "major",  0, "good", "battle_won",     "capital_captured",  "You broke {n_name}", "{why_line}", "They may not begin another before turn {n_rest_until}.", "map"],
	["rite_broken",   "rival",         "major",  1, "good", "battle_won",     "",                  "{n_name} is broken", "{why_line}", "They may not begin another before turn {n_rest_until}.", "map"],
	["rite_woke",     "all",           "major", 24, "",     "oath_sworn",     "",                  "The Noonmarks wake", "A ruler who has earned it may now ascend at one.", "{n_places}.", ""],
	["rite_earned",   "you",           "major", 25, "good", "oath_sworn",     "research_complete", "You may ascend", "{earned_line}", "{where_line}", ""],
	["rite_earned",   "rival",         "major", 26, "bad",  "ritual_cast",    "",                  "{who} may ascend", "{earned_line}", "Watch the Noonmarks{wake_words}: {n_places}.", ""],
	["faction_out",   "by_you",        "major",  2, "good", "province_taken", "capital_captured",  "{who} are out of the game", "You took {capital}. Their armies leave the board.", "{left_line}", "map"],
	["faction_out",   "by_rival",      "major",  3, "",     "province_seen",  "capital_captured",  "{who} are out of the game", "{by} took {capital}. Their lands stand empty.", "{left_line}", "map"],
	["prize_taken",   "you",           "major",  7, "good", "province_taken", "capital_captured",  "{n_name} is yours", "{prize_line}", "{guard_line}", "map"],
	["prize_taken",   "lost",          "major",  8, "bad",  "province_lost",  "",                  "{n_name} is lost", "{taker} took it{at}.", "{threat_line}", "map"],
	["prize_taken",   "rival",         "major", 14, "",     "province_seen",  "",                  "{n_name} falls to {faction}", "{prize_line}", "{second_line}", "map"],
	["host_broken",   "you",           "major", 17, "good", "battle_won",     "",                  "You broke {n_name}", "{strongbox_line}", "", "map"],
	["host_broken",   "rival",         "major", 18, "",     "province_seen",  "",                  "{faction} broke {n_name}", "{strongbox_line}", "", "map"],
	["landmark_found","you",           "major", 19, "good", "province_taken", "research_complete", "You found {n_name}", "Found{at}, {how_words}.", "{once_line}", "map"],
	["landmark_found","rival",         "minor", 58, "",     "province_seen",  "",                  "{faction} found {n_name}", "Found{at}, {how_words}.", "", "map"],
	["captured",      "capital_lost",  "major",  5, "bad",  "province_lost",  "capital_captured",  "{province} has fallen", "{taker} took your capital.", "You cannot recruit until you retake it.", "map"],
	["captured",      "capital_taken", "major",  6, "good", "province_taken", "capital_captured",  "{province} is yours", "You took the capital of {loser}.", "They cannot recruit until they retake it.", "map"],
	["ruler_died",    "own",           "major", 10, "bad",  "ruler_fallen",   "ruler_death",       "{name} has fallen", "Your ruler died in battle{at}.", "{successor_line}", "battle"],
	["ruler_died",    "rival",         "major", 11, "good", "ruler_fallen",   "ruler_death",       "{name} is slain", "The ruler of {faction} died in battle{at}.", "{successor_line}", "battle"],
	["land",          "rival_close",   "major", 15, "bad",  "province_seen",  "",                  "{who} are close to a win by land", "They hold {land} of {of} provinces and need {need}.", "", ""],
	["land",          "mine_close",    "major", 16, "good", "province_taken", "",                  "You are close to a win by land", "You hold {land} of {of} provinces and need {need}.", "", ""],
	["captured",      "fort_lost",     "major", 20, "bad",  "province_lost",  "",                  "The {fort} at {province} is lost", "Taken by {taker_by}.", "", "map"],
	["oath_sworn",    "own",           "major", 30, "good", "oath_sworn",     "research_complete", "{node_ref} is sworn", "{gives}", "Next: {next_name}. {next_brings}", "research"],
	["transformed",   "own",           "major", 31, "good", "transformed",    "research_complete", "You are {people}", "{brings}", "{rule_line}", ""],
	["ritual_cast",   "rival_greater", "major", 40, "bad",  "ritual_cast",    "",                  "{faction} cast {ritual}", "A greater working of {school}{until}.", "", "map"],
	["ritual_seen",   "rival_greater", "major", 40, "bad",  "ritual_cast",    "",                  "{faction} cast {ritual}", "A greater working of {school}{until}.", "", "map"],
	["transformed",   "rival",         "major", 45, "",     "transformed",    "",                  "{faction} are {people} now", "{their_brings}", "", ""],
	["captured",      "fort_taken",    "minor", 50, "good", "province_taken", "",                  "The {fort} at {province} is yours", "It recruits for you from turn {recruit_from}.", "", "map"],
	["battle",        "commander_lost","minor", 55, "bad",  "army_lost",      "",                  "Your {commander} is slain", "{army} was destroyed at {province}.", "", "battle"],
	["battle",        "commander_slain","minor",56, "good", "battle_won",     "",                  "A rival {commander} is slain", "You destroyed the army it led at {province}.", "", "battle"],
	["research_done", "own",           "minor", 60, "good", "research_done",  "research_complete", "{node} researched", "{gives}", "{next_line}", "{next_action}"],
	["oath_sworn",    "rival",         "minor", 70, "",     "oath_sworn",     "",                  "{faction} swore {node_ref}", "They are on the way to becoming {people}.", "", ""],
]
const ACTION_NAMES := {"map": "Show me", "battle": "Show me", "research": "Choose next"}
const ACTION_HELP := {
	"map": "Close this and centre the map on where it happened.",
	"battle": "Close this and open the battle's report.",
	"research": "Close this and open the research panel to pick what comes next.",
}


## The panels of `report` for `viewer`, in the order to show them. `state` is the viewer's own view now. opts: "before" (the viewer's
## view at the start of the turn: who led an army that is gone), "land" (Forecast.land_alert on the viewer's view, {} for none).
static func build(report: Dictionary, state: GameState, viewer: String, opts: Dictionary = {}) -> Array:
	var out := []
	if state == null or state.find_faction(viewer) == null:
		return out
	var events: Array = report.get("events", [])
	var turn := int(report.get("turn", 0))
	var ctx := {"state": state, "viewer": viewer, "turn": turn, "events": events, "before": opts.get("before", null)}
	for i in events.size():
		var e: Dictionary = events[i]
		var item := _panel(String(e.get("type", "")), e, i, ctx)
		if not item.is_empty():
			out.append(item)
	var land: Dictionary = opts.get("land", {})
	if not land.is_empty():
		var item := _panel("land", {"type": "land", "numbers": land, "factions": [String(land.get("faction", ""))]}, -1, ctx)
		if not item.is_empty():
			item.id = "t%d.land.%s" % [state.current_turn, String(item.variant)]  # a state of the board, told each turn it stands
			out.append(item)
	out.sort_custom(func(a, b): return int(a.rank) < int(b.rank) if int(a.rank) != int(b.rank) else String(a.id) < String(b.id))
	return out


## 12-23: the panel that closes an Ascension, before the results: whose, how, and why now. {} for any other ending. `viewer`: whose eyes the
## screen has, "" for nobody's in particular.
static func finale(state: GameState, viewer: String, winner: String) -> Dictionary:
	if state == null or not RiteRules.in_play(state) or winner.is_empty() or RiteRules.winner(state) != winner:
		return {}
	var row: Dictionary = state.rites.log[-1]
	var mine := winner == viewer
	var place := TurnResolver._province_name(state, String(row.province))
	var note := String(row.get("note", ""))
	var lines := [String(RiteData.rite(winner).ends)]
	lines.append("%s." % note if not note.is_empty() else "%s held %s from turn %d to turn %d." % ["You" if mine else "They", place, int(row.began), int(row.ended)])
	return {"id": "t%d.rite_done" % int(row.ended), "key": "rite_done", "variant": "you" if mine else "rival", "tier": "major", "rank": 0,
		"tone": "good" if mine else "bad", "image": "oath_sworn", "kind": String(ChronicleModel.IMAGES.get("oath_sworn", {}).get("kind", "realm")), "sound": "",
		"title": "%s is done" % Serial.cap(RiteRules.rite_name(winner)), "lines": lines, "portrait": {}, "action": "", "action_text": "", "province": String(row.province),
		"battle": {}, "faction": winner, "node": "", "picture": RITE_ART % winner if ResourceLoader.exists(RITE_ART % winner) else "", "chronicle": ""}


## 12-23: the only person's faction fell: what took them out, how it goes on, and the battle that did it.
static func knocked_out(state: GameState, fid: String, how: String, wins: String, events: Array) -> Dictionary:
	var f := state.find_faction(fid)
	var battle := _battle_at(events, f.capital)
	return {"id": "out.%s" % fid, "key": "faction_out", "variant": "own", "tier": "major", "rank": 0, "tone": "bad", "image": "province_lost",
		"kind": String(ChronicleModel.IMAGES.get("province_lost", {}).get("kind", "realm")), "sound": "", "title": "You are out of the game",
		"lines": [how, "The others play on: %s. Next turn watches, the Menu leaves." % wins], "portrait": {},
		"action": "" if battle.is_empty() else "battle", "action_text": "" if battle.is_empty() else String(ACTION_NAMES.get("battle", "")),
		"province": f.capital, "battle": battle, "faction": fid, "node": "", "picture": "", "chronicle": ""}


## The panels the setting lets through: "all" every one, "major" the major ones, "off" none.
static func for_mode(items: Array, mode: String) -> Array:
	match mode:
		"all":
			return items.duplicate()
		"major":
			return items.filter(func(it): return String(it.tier) == "major")
	return []


## Whether the setting `mode` shows panels of rule `key` (any variant): what the game screen asks before saying the same thing again
## in a turn-start notice.
static func covers(mode: String, type: String) -> bool:
	for r in RULES:
		if String(r[0]) == type and (mode == "all" or (mode == "major" and String(r[2]) == "major")):
			return true
	return false


static func _row(type: String, variant_key: String) -> Array:
	for r in RULES:
		if String(r[0]) == type and String(r[1]) == variant_key:
			return r
	return []


static func _panel(type: String, e: Dictionary, index: int, ctx: Dictionary) -> Dictionary:
	var v := variant(e, ctx)
	var row := _row(type, v)
	if row.is_empty():
		return {}
	var f := fields(e, v, ctx)
	var title := _fill(String(row[7]), f)
	if title.is_empty():
		return {}
	var lines := []
	for text in [row[8], row[9]]:
		var line := _fill(String(text), f)
		if not line.strip_edges().is_empty():
			lines.append(line.strip_edges())
	var action := _fill(String(row[10]), f)
	var province := String(f.get("province_id", ""))
	var battle: Dictionary = f.get("battle", {})
	if action == "battle" and battle.is_empty():
		action = "map"
	if action == "map" and province.is_empty():
		action = ""
	return {"id": "t%d.%s.%d" % [int(ctx.turn), String(row[1]) if type == "land" else "%s_%s" % [type, String(row[1])], index],
		"key": type, "variant": v, "tier": String(row[2]), "rank": int(row[3]), "tone": String(row[4]), "image": String(row[5]),
		"kind": String(ChronicleModel.IMAGES.get(String(row[5]), {}).get("kind", "realm")), "sound": String(row[6]),
		"title": Serial.cap(title), "lines": lines, "portrait": f.get("portrait", {}), "action": action,
		"action_text": String(ACTION_NAMES.get(action, "")), "province": province, "battle": battle,
		"faction": String(f.get("faction_id", "")), "node": String(f.get("node_id", "")), "picture": String(f.get("picture", "")),
		"chronicle": "t%d.e%d" % [int(ctx.turn), index] if index >= 0 else ""}


## Which row of an event type tells it to the viewer; "" for none (not noteworthy, or not theirs to be told).
static func variant(e: Dictionary, ctx: Dictionary) -> String:
	var viewer: String = ctx.viewer
	var state: GameState = ctx.state
	var factions: Array = e.get("factions", [])
	var first := String(factions[0]) if not factions.is_empty() else ""
	var n: Dictionary = e.get("numbers", {})
	match String(e.get("type", "")):
		"research_done":
			return "own" if first == viewer else ""  # a rival's research is its own business
		"oath_sworn", "transformed":
			return "own" if first == viewer else "rival"
		"ruler_died":
			return "own" if first == viewer else "rival"
		"faction_out":
			if first == viewer:
				return ""  # you are out: the game says so itself
			return "by_you" if String(n.get("by", "")) == viewer else "by_rival"
		"captured":
			var loser := String(factions[1]) if factions.size() > 1 else ""
			if first != viewer and loser != viewer:
				return ""
			var side := "taken" if first == viewer else "lost"
			if bool(n.get("is_capital", false)):
				# three seats or more: the capital's fall puts its faction out, and that panel says it
				return "" if EliminationRules.in_play(state) else "capital_" + side
			if int(n.get("fort_level", 0)) > 0 and not loser.is_empty():
				return "fort_" + side
			return ""
		"ritual_cast", "ritual_seen":
			if first == viewer or first.is_empty():
				return ""
			return "rival_greater" if String(MagicRules.spell_data(String(n.get("ritual", ""))).get("tier", "")) == "III" else ""
		"battle", "border_battle":
			var led := _commander_lost(e, ctx)
			if led.is_empty():
				return ""
			return "commander_lost" if String(led.owner) == viewer else "commander_slain"
		"rite_count":  # said again near the end only: the line under the rivals counts every turn
			var left := int(n.get("left", 0))
			if left > 1 and n.has("hunt"):
				return "you_twice" if first == viewer else "rival_twice"
			if first == viewer:
				return "you_last" if left == 1 else ""
			return "rival_last" if left == 1 else ("rival" if left == 3 else "")
		"rite_woke":
			return "all"
		"rite_broken":
			if first == viewer:
				return "yours"
			return "by_you" if String(n.get("by", "")) == viewer and not bool(n.get("own_win", false)) else "rival"
		"land":
			return "%s_%s" % ["mine" if bool(n.get("mine", false)) else "rival", String(n.get("stage", ""))]
		"host_broken":  # the neutrals lane's guardian hosts: only the greatest falling is a panel; the rest is the Chronicle's
			if int(n.get("tier", 0)) < HOST_PANEL_TIER or first.is_empty():
				return ""
			return "you" if first == viewer else "rival"
		_:
			# Any other event with a row in RULES (a prize taken, a landmark found: other lanes' events, read by their numbers alone):
			# "you" did it, you "lost" by it (the second faction named), or a "rival" did.
			if first.is_empty():
				return ""
			if first == viewer:
				return "you"
			return "lost" if factions.size() > 1 and String(factions[1]) == viewer else "rival"
	return ""


## A commander that fell with its army in battle `e`, from the viewer's view at the start of the turn: {"owner", "name", "army"}, the
## viewer's own first; {} when none did (or the view held no commander: under fog a rival's is only told when it was seen).
## The commanders lane (claude/ascendant-commanders-1222) gives commanders names: when it lands, "name" is where its name goes.
static func _commander_lost(e: Dictionary, ctx: Dictionary) -> Dictionary:
	var before: GameState = ctx.before
	if before == null or not (e.get("factions", []) as Array).has(ctx.viewer):
		return {}
	var best := {}
	for aid in e.get("numbers", {}).get("destroyed", []):
		var army := before.find_army(String(aid))
		if army == null or army.commander == null:
			continue
		var found := {"owner": army.owner, "name": String(army.commander.type.name), "army": String(aid)}
		if army.owner == ctx.viewer:
			return found
		if best.is_empty():
			best = found
	return best


## The {names} of an event's row, as text. Only what the event and the viewer's own state hold.
static func fields(e: Dictionary, v: String, ctx: Dictionary) -> Dictionary:
	var state: GameState = ctx.state
	var viewer: String = ctx.viewer
	var n: Dictionary = e.get("numbers", {})
	var factions: Array = e.get("factions", [])
	var first := String(factions[0]) if not factions.is_empty() else ""
	var provinces: Array = e.get("provinces", [])
	var out := {"faction_id": first}
	if state.find_faction(first) != null:
		out["faction"] = EliminationRules.the_name(state, first)
		out["who"] = out.faction
	if not provinces.is_empty():
		var p := state.find_province(String(provinces[0]))
		if p != null:
			out["province_id"] = p.id
			out["province"] = p.name
			out["at"] = " at %s" % p.name
	# Every plain number or word of the event is a field too ({n_name}, {n_gold}), and so are {taker} and {loser}: a new event's
	# row needs no code here. "picture" (a res:// image) is shown in place of the medallion: a landmark's own painting.
	for key in n:
		if n[key] is String or n[key] is int or n[key] is StringName:
			out["n_%s" % String(key)] = String(n[key]) if not n[key] is int else str(n[key])
	if state.find_faction(first) != null:
		out["taker"] = Serial.cap(EliminationRules.the_name(state, first))
		out["taker_by"] = EliminationRules.the_name(state, first)
	if factions.size() > 1 and state.find_faction(String(factions[1])) != null:
		out["loser"] = EliminationRules.the_name(state, String(factions[1]))
	if String(n.get("picture", "")).begins_with("res://"):
		out["picture"] = String(n.picture)
	for pair in [["landmark", LANDMARK_ART], ["host", HOST_ART]]:
		var art_id := String(n.get(pair[0], ""))
		if not out.has("picture") and not art_id.is_empty() and ResourceLoader.exists(String(pair[1]) % art_id):
			out["picture"] = String(pair[1]) % art_id
	if String(e.get("type", "")) in ["rite_began", "rite_count"] and ResourceLoader.exists(RITE_ART % first):
		out["picture"] = RITE_ART % first
	if n.has("how"):
		out["how_words"] = String(HOW_WORDS.get(String(n.how), "")).replace("you hold", "you hold" if v == "you" else "they hold")
		if String(out.how_words).is_empty():
			out.erase("how_words")
	if String(e.get("type", "")) == "landmark_found":
		if int(n.get("research", 0)) > 0:
			out["once_line"] = "It gives you %d research, once." % int(n.research)
		elif not String(n.get("gives", "")).is_empty():  # what it pays its holder from now on ("+3 gold a turn")
			out["once_line"] = "It gives you %s." % String(n.gives)
	if String(e.get("type", "")) == "host_broken":
		out["strongbox_line"] = "Its strongbox paid %s %d gold." % ["you" if v == "you" else "them", int(n.strongbox)] if int(n.get("strongbox", 0)) > 0 \
			else "The way past%s is open." % String(out.get("at", ""))
	match String(e.get("type", "")):
		"prize_taken":  # the neutrals lane's Noonmarks (NeutralRules.prize_event): what it pays whoever holds it
			var pays := []
			if int(n.get("gold", 0)) > 0:
				pays.append("%d gold" % int(n.gold))
			if int(n.get("research", 0)) > 0:
				pays.append("%d research" % int(n.research))
			if bool(n.get("guard", false)):  # the loud moment: its guard fell this turn
				out["guard_line"] = "%s broke its guard%s." % ["You" if v == "you" else "They", String(out.get("at", ""))]
			var threat := RiteRules.threat_text(state, first, String(out.get("province_id", ""))) if first != viewer else ""
			if not threat.is_empty():  # 12-23: a Noonmark somebody can ascend at matters more than how its guard fell
				out["threat_line"] = threat
			out["second_line"] = threat if not threat.is_empty() else String(out.get("guard_line", " "))
			if not pays.is_empty():
				out["prize_line"] = "It pays %s %s a turn." % ["you" if v == "you" else "them", " and ".join(pays)]
		"research_done", "oath_sworn", "transformed":
			_research_fields(out, n, first, v, ctx)
		"ruler_died":
			out["name"] = String(n.get("name", ""))
			if not String(n.get("ruler", "")).is_empty():
				out["portrait"] = {"ruler": String(n.get("ruler", "")), "name": String(n.get("name", ""))}
			if int(n.get("successor_turn", 0)) > 0:
				out["successor_line"] = "%s successor arrives at the end of turn %d." % ["Your" if v == "own" else "Their", int(n.successor_turn)]
			out["battle"] = _battle_at(ctx.events, String(out.get("province_id", "")))
			if not out.has("at"):
				out["at"] = ""
		"rite_began", "rite_count":
			if int(n.get("march", 0)) > 0:
				var now := int(n.march_turn) == int(ctx.turn) + 1
				out["march_line"] = "%d of the Free Holds march on it %s." % [int(n.march), "this turn" if now else "on turn %d" % int(n.march_turn)]
			else:
				out["march_line"] = " "
			var reach := RiteRules.reach_text(state, viewer, String(out.get("province_id", "")))
			out["reach_line"] = reach if not reach.is_empty() else " "
			if n.has("hunt"):
				out["hunt_line"] = "%s." % RiteRules.hunt_text(state, first, n.hunt)
				if first == viewer:
					out["hunt_line"] = "You beat %s." % String(out.hunt_line).split(" beat ", true, 1)[1].trim_suffix(".")
		"rite_earned":
			out["wake_words"] = " from turn %d on" % int(n.wake) if int(n.get("wake", 0)) > 0 else ""
			var held := RiteRules.sites(state).filter(func(pid): return state.find_province(String(pid)).owner == viewer)
			var ruler := RulerRules.ruler_army(state, viewer)
			if ruler != null and held.has(ruler.location):  # a fresh player's ruler stood there already, and the panel named all four Noonmarks
				out["where_line"] = "Your ruler stands at %s: the order is on its card%s." % [TurnResolver._province_name(state, ruler.location), out.wake_words]
			elif not held.is_empty():
				out["where_line"] = "Bring your ruler to %s%s." % [RulerRules._or_list(held.map(func(pid): return TurnResolver._province_name(state, String(pid)))), out.wake_words]
			else:
				out["where_line"] = "Take a Noonmark and bring your ruler there%s: %s." % [out.wake_words, String(n.get("places", ""))]
			out["earned_line"] = "%s %s." % ["You" if v == "you" else "They", "hold %d provinces, half the land" % int(n.get("land", 0)) if String(n.get("by", "")) == "land" else "have finished %s path" % ("your" if v == "you" else "their")]
			out["earned_line"] += " It takes %d turns." % RiteRules.turns_needed(state)
		"rite_broken":
			var by := String(n.get("by", ""))
			var who := "the Free Holds" if IndependentData.is_independent(by) else (EliminationRules.the_name(state, by) if state.find_faction(by) != null else "")
			var whose := "Your" if v == "yours" else "Their"
			match String(n.get("why", "")):
				"ruler_died" when bool(n.get("own_win", false)):
					out["why_line"] = "%s ruler fell%s, in a battle %s won." % [whose, String(out.get("at", "")), "you" if v == "yours" else "they"]
				"ruler_died":
					out["why_line"] = "%s ruler fell%s%s." % [whose, String(out.get("at", "")), "" if who.is_empty() or v == "by_you" else " to %s" % who]
				"ruler_left":
					out["why_line"] = "%s ruler left %s." % [whose, String(n.get("place", ""))]
				"out":
					out["why_line"] = "They are out of the game."
				_:
					out["why_line"] = "%s was lost%s." % [String(n.get("place", "")), "" if who.is_empty() or v == "by_you" else " to %s" % who]
		"faction_out":
			var cap := state.find_province(String(n.get("capital", "")))
			if cap != null:
				out["capital"] = cap.name
				out["province_id"] = cap.id
			if state.find_faction(String(n.get("by", ""))) != null:
				out["by"] = Serial.cap(EliminationRules.the_name(state, String(n.by)))
			var left := EliminationRules.standing(state).filter(func(fid): return String(fid) != viewer)
			if left.size() == 1:
				out["left_line"] = "Now it is you against %s." % EliminationRules.the_name(state, String(left[0]))
		"captured":
			var loser := String(factions[1]) if factions.size() > 1 else ""
			if state.find_faction(first) != null:
				out["taker"] = Serial.cap(EliminationRules.the_name(state, first))
				out["taker_by"] = EliminationRules.the_name(state, first)
			if state.find_faction(loser) != null:
				out["loser"] = EliminationRules.the_name(state, loser)
			if int(n.get("fort_level", 0)) > 0:
				out["fort"] = SiegeRules.level_word(int(n.fort_level))
			if int(n.get("recruit_from", 0)) > 0:
				out["recruit_from"] = str(int(n.recruit_from))
			out["battle"] = _battle_at(ctx.events, String(out.get("province_id", "")))
		"ritual_cast", "ritual_seen":
			var spell := MagicRules.spell_data(String(n.get("ritual", "")))
			if not spell.is_empty():
				out["ritual"] = String(spell.name)
				out["school"] = MagicRules.school_name(String(spell.get("school", "")))
			out["until"] = ", in effect through turn %d" % int(n.until_turn) if int(n.get("until_turn", 0)) > 0 else ""
		"battle", "border_battle":
			var led := _commander_lost(e, ctx)
			if not led.is_empty():
				out["commander"] = String(led.name)
				out["army"] = Serial.cap(TurnReportText.army_name(ctx.before, String(led.army), viewer))
				out["battle"] = e
		"land":
			var of := state.provinces.size()
			var land := LandWin.land(state, first)
			var need := LandWin.need(state)
			var c := LandWin.countdown(state, viewer)
			out["land"] = str(land)
			out["of"] = str(of)
			out["need"] = str(need)
			if not c.is_empty():
				out["when"] = "when this turn ends" if int(c.turn) == state.current_turn + 1 else "when turn %d ends" % int(c.turn)
				var spare := int(c.spare)
				out["take"] = "a province" if spare + 1 == 1 else "%d provinces" % (spare + 1)
				out["spare_line"] = "Lose none: one more lost than taken starts the count again." if spare == 0 else "You can lose %d and still win." % spare
	return out


static func _research_fields(out: Dictionary, n: Dictionary, fid: String, v: String, ctx: Dictionary) -> void:
	var state: GameState = ctx.state
	var nid := String(n.get("node", ""))
	if AscensionRules.node_data(nid).is_empty():
		return
	out["node"] = AscensionRules.node_name(nid)
	if AscensionRules.is_oath(nid) or AscensionRules.node_kind(nid) == PathData.TRANSFORMATION:
		out["node_id"] = nid  # its picture is the research screen's (PathArt), so the moment matches the tree
	out["node_ref"] = AscensionRules.node_ref(nid)
	var side := String(n.get("branch", ""))
	if not side.is_empty():
		out["people"] = AscensionRules.branch_ref(side)
	if AscensionRules.is_oath(nid):
		out["gives"] = _after_first_sentence(String(AscensionRules.node_data(nid).get("text", "")))
		var next := String(AscensionRules.branch_data(side).get("transformation", ""))
		out["next_name"] = AscensionRules.node_name(next)
		out["next_brings"] = brings(fid, next, {}, "", false)
	elif AscensionRules.node_kind(nid) == PathData.TRANSFORMATION:
		var renamed: Dictionary = n.get("renamed", {})
		out["brings"] = brings(fid, nid, renamed, String(n.get("new_unit", "")), false)
		out["their_brings"] = brings(fid, nid, renamed, String(n.get("new_unit", "")), true)
		var rule := AscensionRules.province_rule_data(String(n.get("province_rule", "")))
		if not rule.is_empty():
			out["rule_line"] = "New rule on your land: %s." % String(rule.get("name", ""))
		var new_unit := String(n.get("new_unit", ""))
		if not new_unit.is_empty():
			out["portrait"] = {"unit": new_unit, "faction": fid}
	else:
		out["gives"] = String(AscensionRules.node_data(nid).get("text", ""))
	if v == "own" and not AscensionRules.is_oath(nid):
		var target := AscensionRules.research_target(state, fid)
		if not target.is_empty():
			out["next_line"] = "Next: %s." % AscensionRules.node_name(target)
			out["next_action"] = ""
		elif not AscensionRules.all_complete(state, fid):
			# players, round 1: "Nothing is queued behind it" stood beside the chip's "Research: Forest Stride · auto"
			var on := AscensionRules.carry_on(state, fid)
			out["next_line"] = "Nothing is queued behind it." if on.is_empty() else "Unless you choose: %s next." % AscensionRules.node_name(on)
			out["next_action"] = "research"
		else:
			out["next_action"] = ""
	elif not out.has("next_action"):
		out["next_action"] = ""


## What a transformation brings, in the owner's example's words: "Knights become Iron Knights. The Iron Colossus joins your roster."
## From the event's own numbers (`renamed` {type id: {"from", "to"}}, `new_unit`), or, for one not done yet, from the node's data.
static func brings(fid: String, nid: String, renamed: Dictionary, new_unit: String, theirs: bool) -> String:
	var fx := AscensionRules.node_effects(nid)
	var parts := []
	if renamed.is_empty():
		for type_id in fx.get("rename", {}):
			parts.append("%s become %s." % [AscensionRules.base_unit_name(fid, String(type_id)), String(fx.rename[type_id])])
	else:
		var ids := renamed.keys()
		ids.sort()
		for type_id in ids:
			parts.append("%s become %s." % [String(renamed[type_id].get("from", "")), String(renamed[type_id].get("to", ""))])
	var unit_id := new_unit if not new_unit.is_empty() else String(fx.get("new_unit", ""))
	var unit_name := String(AscensionRules.new_unit_data(unit_id).get("name", ""))
	if not unit_name.is_empty():
		var plural := unit_name.ends_with("s") and not unit_name.ends_with("us") and not unit_name.ends_with("ss")  # Seraphs join; the Iron Colossus joins
		parts.append("%s%s %s %s." % ["" if plural else "The ", unit_name, "join" if plural else "joins", "their army" if theirs else "your roster"])
	return " ".join(parts)


## The battle fought at `province_id` in these events ({} for none): what a ruler's death or a capture's Show me opens.
static func _battle_at(events: Array, province_id: String) -> Dictionary:
	if province_id.is_empty():
		return {}
	for e in events:
		if String(e.get("type", "")) in ["battle", "border_battle"] and (e.get("provinces", []) as Array).has(province_id) \
				and e.get("numbers", {}).has("report"):
			return e
	return {}


static func _after_first_sentence(text: String) -> String:
	var at := text.find(". ")
	return text.substr(at + 2) if at >= 0 else text


## `template` with every {name} filled from `f`; "" when one has no value (the line is dropped, never shown half-filled).
static func _fill(template: String, f: Dictionary) -> String:
	var out := template
	var from := out.find("{")
	while from >= 0:
		var to := out.find("}", from)
		if to < 0:
			break
		var key := out.substr(from + 1, to - from - 1)
		if not f.has(key):
			return ""
		var value := String(f[key])
		out = out.substr(0, from) + value + out.substr(to + 1)
		from = out.find("{", from + value.length())
	return out.strip_edges()
