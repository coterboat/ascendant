class_name NeutralRules
extends RefCounted
## The kinds of neutral holder and the prize provinces, the rules (12-22, docs/cloud-run-1222-neutrals.md; numbers and names:
## NeutralData). Pure rules code. Every neutral stays where it is: nothing here moves an army, recruits one or takes land.
##
## What a province carries: Province.hold (the kind of holder it started under; "" a Free Hold) and Province.prize (its prize).
## Both are written once, when the game is made (GameState.setup_independents), are public like the garrison itself (IND-1: every
## garrison is public knowledge, even under fog of war), and never change. A game made as it ships has neither, and nothing here
## does anything in it.
##
## The traits, one per kind:
##   Toll (Toll Company)        toll_parts(): while its garrison stands, each owned province next to it pays NeutralData.TOLL_GOLD less
##                              (an income part, RulerRules.province_income_parts; never below 0).
##   Lick wounds (Wildkin Den)  step(): at the turn's end every living fighter of its garrison is at full hit points.
##   Hearth League (Hearth Town) step(): at the turn's end one fallen fighter of its starting roster returns (never the captain).
##   Stand again (Noonwatch)    step(): at the turn's end its garrison is its starting roster again, whole, the captain too.
##   A Noonwatch never swears fealty (Sworn Vassals passes it by: never_swears).
## A beaten garrison is gone whatever its kind: the traits only matter to an attack that failed, or to wounds from magic.
##
## The prizes: income_parts() and research_part() give a Noonmark's gold and research to its owner; prize_event() is the public
## event of the turn a prize province changes hands by battle or march ("prize_taken", capture phase): numbers {"prize", "name",
## "gold", "research", "first" (nobody had owned it before), "guard" (its Noonwatch fell this turn), "turn"}.
##
## Phase: step() runs in the "capture" phase's wake, after captures and before recruitment, so a garrison that lost is already
## gone and one that held mends before anyone's next orders. Event "hold_mended" (public): numbers {"kind", "healed" (fighters
## made whole), "returned" (fallen fighters back), "fighters" (how many stand now)}.

const MENDED := "hold_mended"
const PRIZE_TAKEN := "prize_taken"
const HOST_BROKEN := "host_broken"  # 12-23: a guardian host fell (capture phase): numbers {"host", "name", "tier", "strongbox", "spoils"}
const HOST_GREW := "host_grew"  # 12-23: a restless host gained a fighter: numbers {"host", "name", "fighters", "grown"}
const LANDMARK_FOUND := "landmark_found"  # 12-23: a hidden landmark was found: numbers {"landmark", "name", "how", "research", "turn"}
const RESTED := "landmark_rested"  # 12-23: an army rested on a landmark that speaks to its people: numbers {"landmark", "army", "total" (hit points healed), "flame" (gained)}
const EVENT_TYPES := [MENDED, PRIZE_TAKEN, HOST_BROKEN, HOST_GREW, LANDMARK_FOUND, RESTED]
const RIPEN := "ripen"  # 12-31: the Reliquary's gift (LandmarkData "extra"): its people's land there prospers sooner (ProsperityRules.years_of)
const LANDMARK_CODEX := "landmarks"
const CODEX := "neutrals"
const PRIZE_CODEX := "noonmarks"
const TOLL_KEY := "toll"
const PRIZE_KEY := "noonmark"


## Whether `state` has any kind of holder or prize on its map (a game made as it ships has none).
static func in_play(state: GameState) -> bool:
	if state == null:
		return false
	if not state.neutrals.is_empty():
		return true
	for p in state.provinces:
		if not p.hold.is_empty() or not p.prize.is_empty():
			return true
	return false


## 12-23: whether `state` is a game of guardian hosts and landmarks (Neutrals set to Landmarks: HostData, LandmarkData).
static func hosts(state: GameState) -> bool:
	return state != null and state.neutrals == NeutralData.LANDMARKS


## The unit type ids `p`'s garrison starts with, in order. With `state` a game of hosts: the host's core and the slots dealt for
## this province by the game's seed, deeper by the distance from a capital (Province.guard) and by what it has grown (Province.grown).
static func roster(p: Province, state: GameState = null) -> Array:
	if hosts(state):
		var deeper := maxi(0, p.guard - int(NeutralData.PRIZES[NeutralData.NOONMARK].guard)) if p.guard > 0 else 0
		return HostData.deal(p.hold, p.terrain, p.income, hash("%d:%s" % [state.seed_value, p.id]), deeper + p.grown)
	var size := 0
	if p.hold == NeutralData.NOONWATCH:
		size = p.guard if p.guard > 0 else int(NeutralData.prize(p.prize).get("guard", 0))
	return NeutralData.garrison_units(p.hold, p.terrain, p.income, size)


## 1 to 4 for a neutral province with a garrison standing in it, else 0.
static func tier(state: GameState, p: Province) -> int:
	if state == null or p == null or state.garrison_at(p.id) == null:
		return 0
	return HostData.tier(p.hold, p.income) if hosts(state) else NeutralData.tier(p.hold, p.income)


## "Hearth Town": what `p`'s garrison is called.
static func garrison_name(p: Province) -> String:
	if not NeutralData.KINDS.has(p.hold) and HostData.HOSTS.has(p.hold):
		return HostData.host_name(p.hold, p.terrain)
	return NeutralData.garrison_name(p.hold, p.terrain)


static func has_captain(state: GameState, p: Province) -> bool:
	return HostData.has_captain(p.hold, p.income) if hosts(state) else NeutralData.has_captain(p.hold, p.income)


static func never_swears(state: GameState, p: Province) -> bool:
	return state.garrison_at(p.id) != null and (p.hold == NeutralData.NOONWATCH or (hosts(state) and HostData.tier(p.hold, p.income) >= NeutralData.TIER_MAX))


## How `p`'s holder mends: "" (keeps its wounds), "living", "one", "half" or "all" (HostData's words; the kinds' traits map onto them).
static func mend(state: GameState, p: Province) -> String:
	if hosts(state):
		return String(HostData.row(p.hold).get("mend", ""))
	return String({"lick": "living", "league": "one", "stand_again": "all"}.get(String(NeutralData.kind(p.hold).get("trait", "")), ""))


const MEND_SHORT := {"": "keeps its wounds", "living": "its living heal each turn", "one": "one fallen returns each turn",
	"half": "half its losses mend each turn", "all": "whole again each turn, the fallen too"}
const MEND_LINE := {"": "It keeps its wounds: it never heals.", "living": "Its living fighters are whole again at each turn's end; the fallen stay fallen.",
	"one": "One fallen fighter returns at each turn's end.",
	"half": "At each turn's end every wounded fighter gets back half of what it lacks and half of the fallen return, so two attacks close together wear it down and a pause makes it whole.",
	"all": "At each turn's end its wounded are whole and its fallen stand again."}


## Whether beating `p`'s holder is a win that relights a flame and feeds Harvest. Only a host can be without spoils.
static func spoils(state: GameState, p: Province) -> bool:
	return not hosts(state) or bool(HostData.row(p.hold).get("spoils", true))


## A battle of `kind` at `province_ids` between `sides` ({faction id: armies}) was won against nobody but a host with no spoils.
static func no_spoils_battle(state: GameState, kind: String, province_ids: Array, sides: Dictionary) -> bool:
	if not hosts(state) or kind == "border" or province_ids.is_empty() or not sides.has(IndependentData.FACTION_ID) or sides.size() != 2:
		return false
	var p := state.find_province(String(province_ids[0]))
	return p != null and not spoils(state, p)


## The name of `p`'s prize on this map ("the Sun-Nail"), "" when it has none: the Noonmarks of one sort are named in map order.
static func prize_name(state: GameState, p: Province) -> String:
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return ""
	var names: Array = row.names
	var n := 0
	for q in state.provinces:
		if q.id == p.id:
			break
		if q.prize == p.prize:
			n += 1
	return String(names[n % names.size()])


## One line for the province card: who holds `p`, how strong, its trait in a few words, and what its prize pays. "" when there is
## nothing to say (a Free Hold with no prize in a game made as it ships). `full`: the hover's sentences instead.
static func line(state: GameState, p: Province, full: bool = false) -> String:
	if state == null or p == null:
		return ""
	var parts := []
	var t := tier(state, p)
	var row := NeutralData.kind(p.hold if not p.hold.is_empty() else NeutralData.HOLD)
	if t > 0 and hosts(state):
		var toll := "It taxes each owned province next to it %d gold a turn. " % NeutralData.TOLL_GOLD if p.hold == NeutralData.TOLL else ""
		if full:
			parts.append("%s, strength %d of %d: it takes %s. %s%s%s" % [garrison_name(p), t, NeutralData.TIER_MAX, String(NeutralData.TIER_WORDS[t]), toll,
				String(MEND_LINE[mend(state, p)]), "" if spoils(state, p) else " Nothing to harvest here: beating it relights no flame and raises no dead."])
		else:
			parts.append("%s, strength %d of %d: %s." % [garrison_name(p), t, NeutralData.TIER_MAX,
				"its neighbours pay their owners 2 gold less" if p.hold == NeutralData.TOLL else String(MEND_SHORT[mend(state, p)])])
	elif t > 0 and in_play(state) and full:
		parts.append("%s, strength %d of %d: it takes %s. %s" % [garrison_name(p), t, NeutralData.TIER_MAX, String(NeutralData.TIER_WORDS[t]), String(row.line)])
	elif t > 0 and in_play(state):
		parts.append("%s, strength %d of %d: %s." % [garrison_name(p), t, NeutralData.TIER_MAX, String(row.short)])
	if has_site(p):
		parts.append(prize_line(state, p) if full else prize_short(state, p))
	return ("\n" if hosts(state) and not full else " ").join(parts)  # 12-23: a landmark's card says who holds it and what it gives on a line each


## What `p`'s prize or landmark is and pays its holder: {"name" ("the Sun-Nail"), "sort" ("Noonmark"; "" when the name says it),
## "gold", "research", "deed", "gives" (a landmark's own one line, "" for a prize)}, {} when it has neither.
static func pays(state: GameState, p: Province) -> Dictionary:
	if not p.landmark.is_empty():
		var lm := LandmarkData.row(p.landmark)
		var noon := p.landmark == "noonmark"
		var out := {"name": prize_name(state, p) if noon else String(lm.name), "sort": "Noonmark" if noon else "", "gold": int(lm.get("gold", 0)),
			"research": int(lm.get("research", 0)), "deed": 0, "gives": String(lm.gives)}
		if String(lm.get("extra", "")) == RIPEN and not ProsperityRules.on(state):  # 12-31: no prosperity in this game, so nothing to ripen
			out.gives = String(lm.gives).get_slice("; ", 0)
		var deed := int(lm.get("deed", 0))
		if deed > 0 and state != null and state.oath_track:  # 12-23: Research: Two tracks: a deed site pays its deed, not its gold
			var tracked := DeepResearch.is_tracks(state, p.owner)
			if tracked or state.find_faction(p.owner) == null or IndependentData.is_independent(p.owner):
				var coin := DeepResearch.renown_name(p.owner) if tracked else "toward its owner's Oath"
				out.gives = String(lm.gives).replace("+%d gold a turn" % int(out.gold), "+%d %s a turn" % [deed, coin])
				out.gold = 0
				out.deed = deed if tracked else 0
		return out
	var row := NeutralData.prize(p.prize)
	if row.is_empty():
		return {}
	return {"name": prize_name(state, p), "sort": String(row.name), "gold": int(row.gold), "research": int(row.research), "deed": 0, "gives": ""}


## 12-23: the deed currency the landmarks of `faction_id` pay it this turn in a game of two tracks (DeepResearch.deeds adds them to
## its parts): [{"name", "value"}], one for each deed site it owns.
static func deed_parts(state: GameState, faction_id: String) -> Array:
	var out := []
	if not hosts(state) or not DeepResearch.is_tracks(state, faction_id):
		return out
	for p in state.provinces:
		if p.owner == faction_id and not p.landmark.is_empty():
			var row := pays(state, p)
			if int(row.deed) > 0:
				out.append({"name": String(row.name), "value": int(row.deed)})
	return out


## 12-31: whether `p`'s landmark ripens the land for `faction_id` (the Reliquary, for the Crown).
static func ripens(p: Province, faction_id: String) -> bool:
	var row := LandmarkData.row(p.landmark)
	return String(row.get("extra", "")) == RIPEN and String(row.get("speaks_to", "")) == faction_id


## Whether `p` has a prize or a landmark (found or on the map).
static func has_site(p: Province) -> bool:
	return not p.prize.is_empty() or not p.landmark.is_empty()


## "The Sun-Nail (Noonmark): +4 gold, +2 research a turn."
static func prize_short(state: GameState, p: Province) -> String:
	var row := pays(state, p)
	if row.is_empty():
		return ""
	if not String(row.gives).is_empty():
		return "%s%s: %s." % [RulerRules._cap(String(row.name)), " (%s)" % String(row.sort) if not String(row.sort).is_empty() else "", String(row.gives)]
	var what := "+%d gold" % int(row.gold)
	if AscensionRules.has_paths(state) and int(row.research) > 0:
		what += ", +%d research" % int(row.research)
	return "%s (%s): %s a turn." % [RulerRules._cap(String(row.name)), String(row.sort), what]


## "The Sun-Nail, a Noonmark: its owner earns 4 more gold and 2 more research each turn."
static func prize_line(state: GameState, p: Province) -> String:
	var row := pays(state, p)
	if row.is_empty():
		return ""
	if not String(row.gives).is_empty():
		return "%s, a landmark, for whoever owns %s: %s." % [RulerRules._cap(String(row.name)), p.name, String(row.gives)]
	var what := "%d more gold" % int(row.gold)
	if AscensionRules.has_paths(state) and int(row.research) > 0:
		what += " and %d more research" % int(row.research)
	return "%s, a %s: its owner earns %s each turn." % [RulerRules._cap(String(row.name)), String(row.sort), what]


# --- income and research ------------------------------------------------------------------------------

## The income parts the neutrals give province `p` (RulerRules.province_income_parts' shape): its prize's gold for its owner, and
## minus the toll of every Toll Company standing next to it.
static func income_parts(state: GameState, p: Province) -> Array:
	var out := []
	if p.owner.is_empty():
		return out
	var row := pays(state, p)
	if int(row.get("gold", 0)) > 0:
		out.append({"key": PRIZE_KEY, "name": RulerRules._cap(String(row.name)), "value": int(row.gold),
			"note": "%s: its owner earns %d more" % [String(row.sort) if not String(row.sort).is_empty() else "a landmark", int(row.gold)]})
	var toll := tolls_on(state, p)
	if toll.size() > 0:
		out.append({"key": TOLL_KEY, "name": "Toll", "value": -NeutralData.TOLL_GOLD * toll.size(),
			"note": "the Toll Company at %s takes %d while it stands" % [" and ".join(toll.map(func(q): return q.name)), NeutralData.TOLL_GOLD]})
	return out


## The provinces next to `p` where a Toll Company still stands.
static func tolls_on(state: GameState, p: Province) -> Array:
	var out := []
	if not state.independents:
		return out
	for n in p.neighbors:
		var q := state.find_province(String(n))
		if q != null and q.hold == NeutralData.TOLL and q.owner.is_empty() and state.garrison_at(q.id) != null:
			out.append(q)
	return out


## The research `faction_id`'s prizes pay a turn, as one part of AscensionRules.research_rate ({} when none).
static func research_part(state: GameState, faction_id: String) -> Dictionary:
	var total := 0
	var names := []
	for p in state.provinces:
		if p.owner == faction_id and has_site(p):
			var row := pays(state, p)
			if int(row.research) > 0:
				total += int(row.research)
				names.append(String(row.name))
	if total <= 0:
		return {}
	var what := "landmarks" if hosts(state) else "Noonmarks"
	return {"key": PRIZE_KEY, "name": " and ".join(names) if names.size() <= 2 else "%d %s" % [names.size(), what], "value": total,
		"note": "research from the %s you hold" % what}


## What owning `p`'s prize is worth a turn in gold, for the computer: its gold, and its research at `per_research` gold a point.
static func prize_worth(state: GameState, p: Province, per_research: float = 3.0) -> float:
	var row := pays(state, p)
	if row.is_empty():
		return 0.0
	return float(row.gold) + (per_research * float(row.research) if AscensionRules.has_paths(state) else 0.0)


# --- the turn ------------------------------------------------------------------------------------------

## The capture phase's event for a prize province `faction_id` took this turn from `previous` ("" when it was neutral), or {}
## when `p` has no prize. `guard_fell`: its garrison stood there when the turn began.
static func prize_event(s: GameState, p: Province, faction_id: String, previous: String, army_ids: Array, guard_fell: bool) -> Dictionary:
	var row := pays(s, p)
	if row.is_empty():
		return {}
	var who := TurnResolver._faction_name(s, faction_id)
	var name := String(row.name)
	var text: String
	if guard_fell:
		text = "%s broke the %s at %s and hold %s." % [who, garrison_name(p), p.name, name]
	elif previous.is_empty():
		text = "%s took %s at %s." % [who, name, p.name]
	else:
		text = "%s took %s at %s from %s." % [who, name, p.name, TurnResolver._faction_name(s, previous)]
	text += " " + prize_line(s, p)
	return TurnResolver._event(PRIZE_TAKEN, "capture", [p.id], [faction_id] if previous.is_empty() else [faction_id, previous], army_ids, "prize",
		{"prize": p.prize, "landmark": p.landmark, "name": name, "gold": int(row.gold), "research": int(row.research) if AscensionRules.has_paths(s) else 0,
			"first": previous.is_empty(), "guard": guard_fell, "turn": s.current_turn + 1}, text, PRIZE_CODEX)


## 12-23: the capture phase's event for the guardian host of `p` that `faction_id` broke this turn, with its strongbox paid
## ({} in a game without hosts, or for a small Free Hold with no strongbox: an ordinary capture says enough).
static func host_event(s: GameState, p: Province, faction_id: String, army_ids: Array) -> Dictionary:
	if not hosts(s):
		return {}
	var row := HostData.row(p.hold)
	var box := int(row.get("strongbox", 0))
	var t := HostData.tier(p.hold, p.income)
	if box <= 0 and t < 3:
		return {}
	var f := s.find_faction(faction_id)
	if f != null and box > 0:
		f.gold += box
	var text := "%s broke %s at %s." % [TurnResolver._faction_name(s, faction_id), _the(garrison_name(p)), p.name]
	if box > 0:
		text += " Its strongbox held %d gold." % box
	return TurnResolver._event(HOST_BROKEN, "capture", [p.id], [faction_id], army_ids, "host",
		{"host": p.hold if not p.hold.is_empty() else HostData.HOLD, "name": _the(garrison_name(p)), "tier": t, "strongbox": box, "spoils": spoils(s, p)}, text, CODEX)


## The hit points an army holds, its commander's too.
static func _hp(a: Army) -> int:
	var total := 0
	for u in a.units + ([a.commander] if a.commander != null else []):
		total += u.current_hp
	return total


static func _the(name: String) -> String:
	return name if name.begins_with("Old ") else "the %s" % name


## 12-23: the landmarks' part of the turn's end, in a game of hosts (after captures; `battle_sites`: where a province battle was
## fought this turn). A hidden landmark is found by whoever won a battle for its province ("battle") or has owned it long enough
## ("hold"): it goes on the map, pays what it finds, and everyone is told. A landmark that speaks to a faction mends or kindles
## that faction's armies resting on it. A restless host that nobody has broken grows.
static func landmarks_step(s: GameState, battle_sites: Dictionary, events: Array) -> void:
	if not hosts(s):
		return
	var turn := s.current_turn + 1
	var pids: Array = s.sites.keys()
	pids.sort()
	for pid in pids:
		var site: Dictionary = s.sites[pid]
		var p := s.find_province(String(pid))
		var row := LandmarkData.row(String(site.id))
		if p == null or row.is_empty():
			continue
		if p.owner.is_empty():
			site["held"] = 0
			site["by"] = ""
			continue
		site["held"] = int(site.held) + 1 if String(site.by) == p.owner else 1
		site["by"] = p.owner
		var how := ""
		if String(row.get("found_by", "")) == "battle" and battle_sites.has(p.id):
			how = "battle"
		elif String(row.get("found_by", "")) == "hold" and int(site.held) >= int(row.get("hold_turns", 1)):
			how = "hold"
		if how.is_empty():
			continue
		s.sites.erase(pid)
		var f := s.find_faction(p.owner)
		var found := int(row.get("find_research", 0)) if AscensionRules.has_paths(s) else 0
		if found > 0:
			f.research_points += found
		elif p.landmark.is_empty():
			p.landmark = String(site.id)  # a find that is spent at once leaves nothing on the map, and none ever covers a landmark already there
		var name := String(row.name)
		var text := "%s found %s at %s%s: %s." % [TurnResolver._faction_name(s, p.owner), name, p.name,
			" after the battle there" if how == "battle" else " after holding it %d turns" % int(row.get("hold_turns", 1)), String(row.gives)]
		events.append(TurnResolver._event(LANDMARK_FOUND, "capture", [p.id], [p.owner], [], how,
			{"landmark": String(site.id), "name": name, "how": how, "research": found, "gives": String(row.gives), "turn": turn}, text, LANDMARK_CODEX))
	for p in TurnResolver._sorted_provinces(s):
		var row := LandmarkData.row(p.landmark)
		var extra := String(row.get("extra", ""))
		if not extra.is_empty() and p.owner == String(row.get("speaks_to", "")):
			for a in TurnResolver._sorted_armies(s):
				if a.owner != p.owner or a.location != p.id or battle_sites.has(p.id):
					continue
				var healed := 0
				var lit := 0
				if extra == "heal":
					for u in a.units + ([a.commander] if a.commander != null else []):
						var most := RulerRules.unit_max_hp(s, u)
						if u.current_hp < most:
							healed += most - u.current_hp
							u.current_hp = most
				elif extra == "kindle" and a.flame >= 0 and a.flame < WickRules.cap(s, a.owner):
					a.flame += 1
					lit = 1
				if healed + lit > 0:
					events.append(TurnResolver._event(RESTED, "capture", [p.id], [p.owner], [a.id], extra,
						{"landmark": p.landmark, "army": a.id, "total": healed, "flame": lit},
						"%s rested at %s: %s." % [RulerRules._cap(TurnReportText.army_name(s, a.id)), String(row.name),
							"its %d lost hit points are back" % healed if healed > 0 else "its flame burns one higher"], LANDMARK_CODEX))
		var g := s.garrison_at(p.id)
		if g == null or not p.owner.is_empty() or not bool(HostData.row(p.hold).get("restless", false)):
			continue
		if turn >= HostData.RESTLESS_FROM and (turn - HostData.RESTLESS_FROM) % HostData.RESTLESS_EVERY == 0 and p.grown < HostData.RESTLESS_MOST:
			p.grown += 1
			var type_id := String(roster(p, s).back())
			for ut in s.find_faction(IndependentData.FACTION_ID).unit_types:
				if ut.id == type_id:
					g.units.append(Unit.new(ut, IndependentData.FACTION_ID))
			events.append(TurnResolver._event(HOST_GREW, "capture", [p.id], [], [g.id], "restless",
				{"host": p.hold, "name": garrison_name(p), "fighters": g.units.size() + (1 if g.commander != null else 0), "grown": p.grown,
					"hp": int(g.units.back().current_hp)},
				"Nobody has broken %s at %s: it grows restless and stronger. %d stand there now." % [_the(garrison_name(p)), p.name,
					g.units.size() + (1 if g.commander != null else 0)], CODEX))


## The turn's end for the garrisons that mend (see the traits above). Sorted by province id; appends "hold_mended" events.
static func step(s: GameState, events: Array) -> void:
	if not s.independents or not in_play(s):
		return
	var holds: Faction = s.find_faction(IndependentData.FACTION_ID)
	var types := {}
	for ut in holds.unit_types:
		types[ut.id] = ut
	for p in TurnResolver._sorted_provinces(s):
		if p.hold.is_empty() or not p.owner.is_empty():
			continue
		var g := s.garrison_at(p.id)
		if g == null:
			continue
		var rule := mend(s, p)
		var healed := 0
		var returned := 0
		var hp_before := _hp(g)
		if rule == "living" or rule == "all" or rule == "half":
			for u in g.units + ([g.commander] if g.commander != null else []):
				if u.current_hp < u.type.hp:
					u.current_hp = u.type.hp if rule != "half" else u.current_hp + ceili((u.type.hp - u.current_hp) / 2.0)
					healed += 1
		if rule == "one" or rule == "all" or rule == "half":
			var missing: Array = roster(p, s)
			for u in g.units:
				missing.erase(u.type.id)
			var most: int = missing.size() if rule == "all" else (ceili(missing.size() / 2.0) if rule == "half" else mini(NeutralData.LEAGUE_RETURNS, missing.size()))
			for i in most:
				g.units.append(Unit.new(types[missing[i]], IndependentData.FACTION_ID))
				returned += 1
			if rule != "one" and g.commander == null and has_captain(s, p) and (rule == "all" or missing.is_empty()):
				g.commander = Unit.new(holds.commander_type, IndependentData.FACTION_ID)  # by halves the captain comes back last
				returned += 1
		if healed + returned == 0:
			continue
		var bits := []
		if returned > 0:
			bits.append("%d fallen %s" % [returned, "fighter returned" if returned == 1 else "fighters returned"])
		if healed > 0:
			bits.append(("%d wounded %s whole again" if rule != "half" else "%d wounded %s mending") % [healed, "is" if healed == 1 else "are"])
		var fighters := g.units.size() + (1 if g.commander != null else 0)
		events.append(TurnResolver._event(MENDED, "capture", [p.id], [], [g.id], rule,
			{"kind": p.hold, "healed": healed, "returned": returned, "fighters": fighters, "hp": _hp(g) - hp_before},
			"The %s at %s mended: %s. %d stand there now." % [garrison_name(p), p.name, " and ".join(bits), fighters], CODEX))
