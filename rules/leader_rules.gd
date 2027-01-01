class_name LeaderRules
## 12-31 (docs/design-notes/leaders-1230.md, step 1): the rules of named leaders over LeaderData. Pure and static: a switched-off game
## (GameState.leaders false, the default) gets nothing from any function here, and nothing here reads fog.
##
## A signature works only while its ruler lives and is on the map (signature_of). An own mandate is bought like any other, by its ruler
## only (own_refusal), and stays when the ruler dies; where its rule names the ruler (Old Fear, Red Raid, Stopped Clocks, Open Court) it
## needs the ruler there.

const PREFIX := "leader_"  # a battle part of a signature or an own mandate (LeaderData.PARTS)
const WILD := "leader_wild_walks"
const OATH := "leader_knights_oath"
const UNLED := "leader_dead_walk"

## What the screens show without a state at hand (as RulesCodex.shown_*): {faction id: ruler id} of the game on screen, {} with the switch
## off. Words only, never a rule: DeepResearch.words says what a step gives in such a game.
static var shown := {}


static func on(state) -> bool:
	return state is GameState and state.leaders


static func data(ruler_id: String) -> Dictionary:
	return LeaderData.LEADERS.get(ruler_id, {})


## The signature's name with a capital: "The Wild Walks".
static func title(ruler_id: String) -> String:
	return RulerRules._cap(String(data(ruler_id).get("name", "")))


## The card's line: "Signature: The Wild Walks. Where the Great Thornmane fights, ..."
static func card_line(ruler_id: String) -> String:
	return "Signature: %s. %s" % [title(ruler_id), String(data(ruler_id).get("text", ""))]


## The ruler id whose own mandate `mandate_id` is, or "".
static func owner_of(mandate_id: String) -> String:
	for rid in LeaderData.LEADERS:
		if LeaderData.LEADERS[rid].own.has(mandate_id):
			return String(rid)
	return ""


## The row of a mandate this rule makes, or {} (RulerRules.mandate_data).
static func mandate_row(mandate_id: String) -> Dictionary:
	for m in LeaderData.MANDATES:
		if m.id == mandate_id:
			return m
	return {}


## `rows` of presets as such a game plays them (LeaderData.PRESETS).
static func presets(rows: Array) -> Array:
	return rows.map(func(p): return p.merged(LeaderData.PRESETS.get(p.id, {}), true))


## The list `ruler_id` buys from: `ids` (what the faction could take) less what is another leader's and what nobody sells here, then the
## ruler's own two first, which are what makes the leader different.
static func list_for(ruler_id: String, ids: Array) -> Array:
	var own: Array = data(ruler_id).get("own", [])
	return own + ids.filter(func(mid): return not own.has(mid) and owner_of(mid).is_empty() and not LeaderData.RETIRED.has(mid))


## Why `ruler_id` can't have `mandate_id` ("" when it may). `leaders` is whether the game has named leaders.
static func own_refusal(leaders: bool, ruler_id: String, mandate_id: String) -> String:
	var name := String(RulerRules.mandate_data(mandate_id).get("name", mandate_id))
	if not leaders:
		return "" if mandate_row(mandate_id).is_empty() else "%s belongs to one leader, and this game is played without named leaders." % name
	if LeaderData.RETIRED.has(mandate_id):
		return "%s is not sold in a game with named leaders. The Ever-Regent has a slower form of it, Fealty by Law." % name
	var whose := owner_of(mandate_id)
	if whose.is_empty() or whose == ruler_id:
		return ""
	return "%s is %s own mandate, so %s can't take it." % [name, RulerRules._possessive(RulerRules.ruler_name(whose)),
		RulerRules.ruler_name(ruler_id) if not ruler_id.is_empty() else "another leader"]


## What research gives where a node names `mandate_id`: the same, or a common one when it is another leader's own.
static func granted(state: GameState, faction_id: String, mandate_id: String) -> String:
	if not on(state):
		return mandate_id
	var f := state.find_faction(faction_id)
	return granted_to(f.ruler_type if f != null else "", mandate_id)


static func granted_to(ruler_id: String, mandate_id: String) -> String:
	var whose := owner_of(mandate_id)
	if whose.is_empty() or whose == ruler_id:
		return mandate_id
	return String(LeaderData.RESEARCH_INSTEAD.get(mandate_id, mandate_id))


## Words only (DeepResearch.node, for the screens of the game in `shown`): a research step whose mandate is another leader's own says what
## it gives instead.
static func node_words(n: Dictionary) -> Dictionary:
	var mid := String(n.get("effects", {}).get("mandate", ""))
	var rid := String(shown.get(String(n.get("faction", "")), ""))
	if mid.is_empty() or rid.is_empty() or granted_to(rid, mid) == mid:
		return n
	var md := RulerRules.mandate_data(granted_to(rid, mid))
	var text := String(n.text)
	var swears := text.substr(0, text.find(".") + 1) + " " if text.begins_with("Swears") else ""
	return n.merged({"short": String(md.name), "text": "%s%s, as with the mandate %s. (%s is %s own.) It costs nothing if your ruler already holds %s." % [
		swears, String(md.effect).trim_suffix("."), md.name, RulerRules.mandate_name(mid), RulerRules._possessive(RulerRules.ruler_name(owner_of(mid))), md.name]}, true)


## What the screens show from now on (GameScreen, the New game screen): the rulers of `state`, or nothing without named leaders.
static func show_for(state: GameState) -> void:
	shown = {}
	if on(state):
		for f in state.factions:
			shown[f.id] = f.ruler_type


# --- who is awake ------------------------------------------------------------------------------------

## The ruler id whose signature `faction_id` has now, or "" (switched off, no ruler, or the ruler is dead: it sleeps).
static func signature_of(state, faction_id: String) -> String:
	if not on(state) or not RulerRules.ruler_alive(state, faction_id):  # by its status: in the fog a rival's leader lives though nobody sees where
		return ""
	return String(state.find_faction(faction_id).ruler_type)


static func awake(state, faction_id: String, ruler_id: String) -> bool:
	return signature_of(state, faction_id) == ruler_id


## "Signature: The Wild Walks. ..." for the ruler panel, or that it sleeps until the successor comes. "" with the switch off.
static func panel_line(state: GameState, faction_id: String) -> String:
	var f := state.find_faction(faction_id) if on(state) else null
	if f == null or data(f.ruler_type).is_empty():
		return ""
	if not RulerRules.ruler_alive(state, faction_id):
		return "%s sleeps until the successor arrives. It works only while your leader lives." % title(f.ruler_type)
	return card_line(f.ruler_type)


## The sentence a death adds: " Knights' Oath sleeps until then." ("" with the switch off).
static func sleeps_text(state: GameState, faction_id: String) -> String:
	var f := state.find_faction(faction_id) if on(state) else null
	return "" if f == null or data(f.ruler_type).is_empty() else " The signature, %s, sleeps until then." % String(data(f.ruler_type).name)


# --- the Crown ---------------------------------------------------------------------------------------

## Knights' Oath: how many units more each commander of `faction_id` leads.
static func oath_units(state, faction_id: String) -> int:
	return LeaderData.OATH_UNITS if awake(state, faction_id, "aurel_king") and OfficerRules.in_play(state) else 0


## How many units the commander of `army` leads (OfficerRules.command_of, with Knights' Oath).
static func commands(state, army: Army) -> int:
	return OfficerRules.command_of(army.commander, false, oath_units(state, army.owner))


## ... and without hired commanders, the morale a side with a commander has more.
static func oath_morale(state, faction_id: String) -> int:
	return LeaderData.OATH_MORALE if awake(state, faction_id, "aurel_king") and not OfficerRules.in_play(state) else 0


## The provinces Mending Light reaches: where the Ever-Regent stands, and with the Sunstone the faction's own forts next to it.
static func mending_places(state: GameState, faction_id: String, at: String) -> Array:
	var out := [at]
	if awake(state, faction_id, "ever_regent"):
		for nid in state.find_province(at).neighbors:
			var p := state.find_province(String(nid))
			if p != null and p.owner == faction_id and (p.has_fort or p.fort_level > 0):
				out.append(p.id)
	return out


## Open Court: whether `faction_id`'s ruler holds court at `at` though it is not the capital.
static func open_court(state: GameState, faction_id: String, at: String) -> bool:
	var f := state.find_faction(faction_id) if on(state) else null
	var p := state.find_province(at)
	return f != null and p != null and RulerRules.has_mandate(state, faction_id, "open_court") and RulerRules.has_living_ruler(state, faction_id) \
		and p.owner == faction_id and (p.has_fort or p.fort_level > 0)


## Open Court's part of the research on the short trees, which have no court of their own ({} for none).
static func court_part(state: GameState, faction_id: String) -> Dictionary:
	if not on(state) or not RulerRules.has_mandate(state, faction_id, "open_court"):
		return {}
	var army := RulerRules.ruler_army(state, faction_id)
	var here := army != null and open_court(state, faction_id, army.location)
	return {"key": "court", "name": "Open Court", "value": LeaderData.COURT if here else 0,
		"note": "%d while %s ends the turn in a fort of yours" % [LeaderData.COURT, RulerRules.current_name(state, faction_id)]}


## Fealty by Law: whether it is a turn somebody swears (every other turn), and whether `p` never does.
static func fealty_turn(state: GameState) -> bool:
	return (state.current_turn + 1) % LeaderData.FEALTY_EVERY == 0


static func never_by_law(p: Province) -> bool:
	return p.has_fort or p.fort_level > 0 or NeutralRules.has_site(p)


## Whether `faction_id` gains a vassal this turn, and may take `p` (RulerRules.vassal_picks). Sworn Vassals: always, anything.
static func takes_vassals(state: GameState, faction_id: String) -> bool:
	return RulerRules.has_mandate(state, faction_id, RulerRules.SWORN_VASSALS) or (on(state)
		and RulerRules.has_mandate(state, faction_id, "fealty_by_law") and fealty_turn(state))


static func may_swear(state: GameState, faction_id: String, p: Province) -> bool:
	return RulerRules.has_mandate(state, faction_id, RulerRules.SWORN_VASSALS) or not never_by_law(p)


## The mandate a vassal swore by: its name and its Codex page.
static func vassal_mandate(state: GameState, faction_id: String) -> String:
	return RulerRules.SWORN_VASSALS if RulerRules.has_mandate(state, faction_id, RulerRules.SWORN_VASSALS) else "fealty_by_law"


# --- the Clans ---------------------------------------------------------------------------------------

## The Wild Walks: the defense a whole side has while its Great Thornmane stands, over what the ground already gives it.
static func wild_defense(ground: int) -> int:
	return maxi(0, LeaderData.WILD_DEFENSE - ground)


## Old Fear: the morale Dread takes more.
static func dread_more(state: GameState, faction_id: String) -> int:
	return LeaderData.DREAD_MORE if on(state) and RulerRules.has_mandate(state, faction_id, "old_fear") else 0


## The Warband Answers: whether `faction_id` may hire a commander where its ruler stands.
static func hires_in_field(state: GameState, faction_id: String) -> bool:
	return awake(state, faction_id, "fang_chieftain")


## Red Raid's gold for a battle `winner` won ({faction id: armies} in `sides`, `destroyed` the armies it destroyed) that cost its enemies
## `lost` fighters: 0 unless its ruler fought there and lives.
static func raid_gold(state: GameState, winner: String, sides: Dictionary, destroyed: Array, lost: int) -> int:
	if not on(state) or lost <= 0 or not RulerRules.has_mandate(state, winner, "red_raid"):
		return 0
	for a in sides.get(winner, []):
		if a.ruler != null and not destroyed.has(a.id):
			return lost * LeaderData.RAID_GOLD
	return 0


static func raid_text(state: GameState, winner: String, gold: int, lost: int) -> String:
	return "Red Raid: the %s took %d gold from the %s." % [TurnResolver._faction_name(state, winner), gold,
		"enemy fighter lost" if lost == 1 else "%d enemy fighters lost" % lost]


# --- the Candlewake ----------------------------------------------------------------------------------

## The Waking Step: how many turns held `province_id`, just captured by `faction_id`, starts with (MarkRules.wake_step): Deep Wake's when
## Half-Death stands there, 0 otherwise.
static func wake_from(state: GameState, faction_id: String, province_id: String) -> int:
	var army := RulerRules.ruler_army(state, faction_id)
	if army == null or army.location != province_id or not awake(state, faction_id, "half_death"):
		return 0
	return MarkRules.threshold(state, faction_id, MarkData.stage_count(faction_id))


## The Dead Walk: whether `faction_id`'s armies march with nobody to lead them.
static func marches_unled(state: GameState, faction_id: String) -> bool:
	return on(state) and RulerRules.has_mandate(state, faction_id, "the_dead_walk")


## The Sheltering Hands: whether `army` keeps its flame because Mother Tallow stands with it.
static func shelters(state: GameState, army: Army, at: String = "") -> bool:
	var with_her := RulerRules.ruler_army(state, army.owner) if army != null and awake(state, army.owner, "mother_tallow") else null
	return with_her != null and with_her.location == (army.location if at.is_empty() else at)


## Lamps Behind: whether `faction_id` took `province_id` in the last turns. The mark on the land says when, so it needs no forts.
static func lamp_harbour(state: GameState, faction_id: String, province_id: String) -> bool:
	if not on(state) or not RulerRules.has_mandate(state, faction_id, "lamps_behind"):
		return false
	var p := state.find_province(province_id)
	var mark: Dictionary = Dictionary(state.marks.get(province_id, {})).get("mark", {})
	return p != null and p.owner == faction_id and String(mark.get("faction", "")) == faction_id \
		and MarkRules.end_clock(state) - int(mark.since_turn) <= LeaderData.LAMP_TURNS


# --- the codex page ----------------------------------------------------------------------------------

## The rest of the "leaders" page (RulesCodex.text_for): a line for each leader of `factions`, then what they share.
static func codex_rule(factions: Array) -> String:
	var lines := []
	var shared := []
	var instead := []
	for f in FactionData.rows():
		if not factions.has(f.id):
			continue
		for rid in RulerRules.rulers_for(String(f.id)):
			var l := data(rid)
			if l.is_empty():
				continue
			lines.append("%s: %s. %s Own mandates: %s." % [RulerRules._cap(RulerRules.ruler_name(rid)), title(rid), l.text,
				" and ".join(l.own.map(func(mid): return RulerRules.mandate_name(mid)))])
			for mid in list_for(rid, RulerRules.available_mandates(String(f.id))):
				var md := RulerRules.mandate_data(mid)
				if owner_of(mid).is_empty() and String(md.faction) == String(f.id) and not shared.has("%s for the %s" % [md.name, f.name]):
					shared.append("%s for the %s" % [md.name, f.name])
	for mid in LeaderData.RESEARCH_INSTEAD:
		if factions.has("beasts" if mid == "muster_grounds" else "candlewake"):
			instead.append("%s for %s" % [RulerRules.mandate_name(LeaderData.RESEARCH_INSTEAD[mid]), RulerRules.mandate_name(mid)])
	var out := "\n".join(lines)
	out += "\nWhen a leader falls, the signature sleeps until the successor arrives. The mandates stay, but one that works through its leader (Old Fear, Red Raid, Stopped Clocks, Open Court) waits for the successor too."
	out += "\nMandates any leader can take: Iron Discipline, Drilled Ranks, Veteran Levies and Heavy Tithes%s. Sworn Vassals is not sold in such a game." % (
		"; " + RulerRules._and_list(shared) if not shared.is_empty() else "")
	if not instead.is_empty():
		out += " A research step that would give another leader's own mandate gives a common one instead: %s." % ", ".join(instead)
	out += "\nYour ruler panel says the signature, and whether it is awake. A battle report, a province's income and a march's forecast name it wherever it changes a number."
	return out


# --- gold --------------------------------------------------------------------------------------------

## The income parts of `p`: Stopped Clocks on a rival's land, and Open Court's gold in a game with no research.
static func income_parts(state: GameState, p: Province, ruler_at: Dictionary = {}) -> Array:
	var out := []
	if not on(state) or p.owner.is_empty():
		return out
	for f in state.factions:
		if not RulerRules.has_living_ruler(state, f.id):
			continue
		var at := String(ruler_at.get(f.id, RulerRules.ruler_army(state, f.id).location))
		if f.id == p.owner:
			if at == p.id and not state.paths and open_court(state, f.id, at):
				out.append({"key": "open_court", "name": "Open Court", "value": LeaderData.COURT, "note": "mandate: %s holds court here" % RulerRules.current_name(state, f.id)})
		elif RulerRules.has_mandate(state, f.id, "stopped_clocks") and (at == p.id or p.neighbors.has(at)):
			out.append({"key": "stopped_clocks", "name": "Stopped Clocks", "value": -LeaderData.CLOCKS_GOLD,
				"note": "%s mandate: he stands %s" % [RulerRules._cap(RulerRules._possessive(RulerRules.current_name(state, f.id))), "here" if at == p.id else "next door"]})
	return out


## The leaders' own mandates an income's {"modifiers"} names, in the table's order. A player learns a rival's Stopped Clocks from it (FogRules.learn).
static func named_in(income: Dictionary) -> Array:
	return LeaderData.MANDATES.map(func(m): return m.id).filter(func(mid): return income.get("modifiers", {}).has(mid))


## What an own mandate does this turn, for the forecasts (Forecast.mandate_now, the sacrifice preview): "" for any other mandate.
static func now_line(state: GameState, faction_id: String, mandate_id: String) -> String:
	if not on(state) or mandate_row(mandate_id).is_empty():
		return ""
	var army := RulerRules.ruler_army(state, faction_id)
	var name := RulerRules._cap(RulerRules.current_name(state, faction_id))
	match mandate_id:
		"open_court":
			if army == null:
				return "it sleeps until there is a leader to hold court."
			var here := open_court(state, faction_id, army.location) or army.location == state.find_faction(faction_id).capital
			return "%s stands in %s, %s." % [name, TurnResolver._province_name(state, army.location),
				"so the court sits there if the turn ends so" if here else "which is no fort of yours, so no court sits there"]
		"stopped_clocks":
			var stopped := stopped_places(state, faction_id)
			if stopped.is_empty():
				return "no rival province is in reach of %s now. March him next to one." % name if army != null else "it sleeps until there is a leader."
			return "%s keeps %s from their owners: %s." % [name, "%d gold" % (LeaderData.CLOCKS_GOLD * stopped.size()),
				RulerRules._and_list(stopped.map(func(pid): return TurnResolver._province_name(state, pid)))]
		"lamps_behind":
			var lit := state.provinces.filter(func(p): return lamp_harbour(state, faction_id, p.id)).map(func(p): return String(p.name))
			return "no land you took lately; the next you take shelters your flames for %d turns." % LeaderData.LAMP_TURNS if lit.is_empty() \
				else "%s %s your flames now." % [RulerRules._and_list(lit), "shelters" if lit.size() == 1 else "shelter"]
		"red_raid":
			return "it pays after a battle %s fights in, wins and lives through." % name
		"the_dead_walk":
			return "every army of yours marches without a leader, from now on." + (" With wax paying for everything it gives no morale: kill what leads the horde and it still breaks." if WaxRules.is_waxen(state, faction_id) else "")
		"old_fear":
			return "Dread takes %d morale from every enemy side %s fights." % [RulerRules.dread_value(state, faction_id), name] if RulerRules.dread_value(state, faction_id) > 0 \
				else "it sleeps until there is a Great Thornmane."
	return String(mandate_row(mandate_id).effect)


## The rival provinces Stopped Clocks takes gold from now, by id.
static func stopped_places(state: GameState, faction_id: String) -> Array:
	var army := RulerRules.ruler_army(state, faction_id)
	if army == null or not on(state) or not RulerRules.has_mandate(state, faction_id, "stopped_clocks"):
		return []
	return state.provinces.filter(func(p): return not p.owner.is_empty() and p.owner != faction_id and (p.id == army.location or p.neighbors.has(army.location))) \
		.map(func(p): return p.id)


# --- battle ------------------------------------------------------------------------------------------

## What a side's leader does for it in a battle (AutoBattleResolver's side.leader): "wild" (the Wild Walks: its ruler is here), "oath_units"
## (units more each hired commander leads) and "morale" {part key: the value it can have} (morale_parts says when).
static func side_rules(state: GameState, side: Dictionary) -> Dictionary:
	var fid := String(side.faction)
	var morale := {}
	if oath_morale(state, fid) > 0:
		morale[OATH] = oath_morale(state, fid)
	if marches_unled(state, fid) and not WaxRules.is_waxen(state, fid):  # 1 Jan: a horde paid in wax falls apart when its leaders do (Alex, 12-31)
		morale[UNLED] = LeaderData.UNLED_MORALE
	return {"wild": LeaderData.WILD_DEFENSE if awake(state, fid, "thornmane_avatar") and not side.ruler_info.is_empty() else 0,
		"oath_units": oath_units(state, fid), "morale": morale}


## The morale parts of `side` now: Knights' Oath while a commander of it stands, The Dead Walk while nobody leads it (no commander, no ruler).
static func morale_parts(side: Dictionary) -> Dictionary:
	var out := {}
	var morale: Dictionary = side.leader.morale
	if morale.is_empty():
		return out
	var led: bool = side.fighters.any(func(f): return f.alive and f.cmd)
	if morale.has(OATH) and led:
		out[OATH] = int(morale[OATH])
	if morale.has(UNLED) and not led and not AutoBattleResolver._ruler_standing(side):
		out[UNLED] = int(morale[UNLED])
	return out


## AutoBattleResolver's words for a part's worth, as its _mandate_words: {"done", "tail", "brief"}. `whose` is "the Clans'".
static func battle_words(whose: String, key: String, dmg: int) -> Dictionary:
	return {"done": "%s gave %s side a forest's defense" % [part_name(key), whose], "tail": ", turning aside about %d damage" % dmg,
		"brief": "%s (+%d defense for %s side)" % [part_name(key), LeaderData.WILD_DEFENSE, whose]}


# --- battle words ------------------------------------------------------------------------------------

static func part_name(key: String) -> String:
	return String(LeaderData.PARTS.get(key, {}).get("name", key))


static func part_note(key: String) -> String:
	return String(LeaderData.PARTS.get(key, {}).get("note", "leader"))


static func part_codex(key: String) -> String:
	return String(LeaderData.PARTS.get(key, {}).get("codex", LeaderData.CODEX))
