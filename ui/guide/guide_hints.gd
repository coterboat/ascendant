class_name GuideHints
extends RefCounted
## 12-23 (docs/cloud-run-1223-firstgame.md): the first-time hints of a normal game: one short notice the first time a thing matters, once
## per installation, at a turn's start. At most one a turn, and none while another notice is up, so they never pile up. They wait
## in the notice's own place (GameScreen.show_notice) and close as it does. Settings, "First-time hints", turns every hint of the game
## off (GameSettings.hints_on). Which hint is due is pure (due); the words are FirstGameData.HINTS'.

const PREFIX := "first_"
const ORDER := ["unled_march", "over_unled", "over_command", "wounded", "queue_empty"]


## The first hint of ORDER that matters now and was not told yet: {"id", "title", "text"}, or {}.
static func due(facts: Dictionary, told: Callable) -> Dictionary:
	for id in ORDER:
		if told.call(PREFIX + id):
			continue
		var names := _names(id, facts)
		if not names.is_empty():
			var row: Dictionary = FirstGameData.HINTS[id]
			return {"id": id, "title": String(row.title), "text": Serial.cap(String(row.text).format(names))}
	return {}


## The words' {names} when hint `id` matters on this board, {} when it doesn't.
static func _names(id: String, facts: Dictionary) -> Dictionary:
	var state: GameState = facts.get("state")
	var fid := String(facts.get("fid", ""))
	match id:
		"unled_march":  # 12-30: units nobody leads can't march
			if not OfficerRules.led_march_on(state):
				return {}
			for a in GuideScript._armies(facts):
				var king := RulerRules.ruler_army(state, fid)
				if OfficerRules.needs_leader(state, a) and (king == null or king.location != a.location):
					return {"army": TurnReportText.army_name(state, a.id), "help": OfficerRules.leader_help(state, a)}
		"over_unled", "over_command":
			if not OfficerRules.in_play(state):
				return {}
			for a in GuideScript._armies(facts):
				var lord := OfficerRules.leading_ruler(state, a)  # a ruler standing with an unled army leads it
				if lord == null and OfficerRules.needs_leader(state, a):
					continue  # 12-30: the hint above says it
				var led: bool = a.commander != null or lord != null
				var c := OfficerRules.armies_command(state, [a, lord] if lord != null else [a])
				if int(c.morale) < 0 and led == (id == "over_command"):
					return {"army": TurnReportText.army_name(state, a.id), "units": int(c.units), "command": int(c.command),
						"place": state.find_province(GuideScript.capital(facts)).name}
		"wounded":
			var hurt := GuideScript.hurt_army(facts) if MendRules.on(state) else null
			if hurt != null:
				return {"army": TurnReportText.army_name(state, hurt.id), "place": state.find_province(hurt.location).name}
		"queue_empty":
			if AscensionRules.has_paths(state) and AscensionRules.research_queue(state, fid).is_empty():
				for e in GuideScript._events(facts):
					if String(e.get("type", "")) == "research_done" and Array(e.get("factions", [])).has(fid):
						return {"node": AscensionRules.node_name(String(e.get("numbers", {}).get("node", "")))}
	return {}


## At a turn's start: shows the hint that is due on `game`'s notice. Returns its id ("" for none).
static func tell(game: GameScreen) -> String:
	var s := game.session
	if s == null or s.phase() != GameSession.Phase.ORDERS or s.is_computer(s.current_player()) or game.guide_hud.guided() or game.notice_up() \
			or not GameSettings.hints_on():
		return ""
	var fid := s.current_player()
	var hint := due({"state": game.map.state, "fid": fid, "turn": s.turn_number(), "events": s.turn_report_for(fid).get("events", [])},
		func(key: String): return GameSettings.hint_seen(key))
	if hint.is_empty():
		return ""
	game.show_notice(String(hint.title), String(hint.text))
	game._mark_turn_notice()
	GameSettings.mark_hint_seen(PREFIX + String(hint.id))
	return String(hint.id)
