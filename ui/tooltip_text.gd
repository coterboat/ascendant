class_name TooltipText
## Turns a Breakdown dictionary (rules/breakdown.gd) into multi-line tooltip text:
##   Income of Crownkeep
##     Base income of Crownkeep: 12  (set by the map)
##     Modifiers: +0  (none yet: ...)
##     = Income per turn: 12
##   <plain-language description, wrapped>
## Plain Control.tooltip_text is used everywhere, so lines are wrapped here to keep tooltips narrow.
##
## Codex links (#8): Breakdown dictionaries carry no codex key, so CODEX below says which RulesCodex
## entry explains each kind of number or term the UI shows. CodexLink.attach() puts that entry's name
## at the end of the tooltip and opens it on right-click (or F1 while hovering).

const WRAP := 64

## The RulesCodex entry behind each kind of number or term on screen. A breakdown that carries its own
## "codex" key wins over this table (codex_for). tests/test_codex_links_ui.gd checks every entry exists.
const CODEX := {
	# map top bar and side panel (MapScreen), regions and their badges (ProvinceRegion)
	"gold": "gold",
	"turn": "phase_order",
	"faction": "hotseat",
	"province": "province",
	"province_income": "income",
	"owner": "province",
	"owner_neutral": "neutral",
	"terrain": "battle_terrain",  # a terrain without an entry of its own (terrain_kind)
	"terrain_plains": "terrain_plains",
	"terrain_forest": "terrain_forest",
	"terrain_hills": "terrain_hills",
	"capital": "capital",
	"fort": "fort",
	"neighbors": "province",
	"army_units": "army",
	"army_strength": "army_strength",
	"commander": "commander",
	"unit_count": "units",
	"no_armies": "undefended",
	# orders (OrdersController via MapScreen)
	"move_order": "move",
	"move_odds": "battle_odds",
	"view_odds": "view_odds",  # M5-2: a fog forecast, odds against what you can see
	# fog of war (M5-2): the Vision line, a stand-in's numbers, a remembered army, your army's sight
	"vision": "sight",
	"glimpse": "estimates",
	"remembered": "last_seen",
	"army_sight": "sight",
	"rival_known": "intel",
	"recruit": "recruit",
	"gold_after_recruits": "recruit",
	"order_check": "orders",
	# mandates and abilities on the map (M2-4): road moves, recruits with the ruler, Sworn Vassals' pennant
	"road_move": "road_move",
	"field_recruit": "field_recruit",
	"vassal": "mandate_sworn_vassals",
	# mid-game sacrifice and the ruler panel (M2-6): the sacrifice order line, the Ruler button, the
	# capital's countdown badge (its breakdown names the kind's own succession entry when it has one)
	"sacrifice": "sacrifice",
	"ruler_panel": "ruler",
	"successor_countdown": "succession",
	# research (M4-4): a research order in the orders list
	"research_order": "research_order",
	# magic (M5-5): the battle spellbook and cast orders in the orders list
	"spellbook_order": "spellbook",
	"cast_order": "cast_order",
	# forts and sieges (M3c S-3): the fort panel, the plate's chip, the recruit picker and the siege orders
	"fort_levels": "fort_levels",
	"walls": "walls",
	"walls_defense": "walls",
	"recruit_limit": "recruit_at_forts",
	"recruit_at": "recruit_at_forts",
	"construction": "construction",
	"siege": "siege",
	"inside_outside": "inside_outside",
	"siege_damage": "siege_damage",
	"breach": "breach",
	"cut_off": "cut_off",
	"fortify_order": "fortify",
	"storm_order": "storm",
	"sally_order": "sally",
	"relief": "relief",
	"siege_move": "siege",
	"empty_fort": "empty_fort",
	# the Candlewake (newcomer round 6): the words their cards, forecasts and notices use
	"flame": "wick",
	"wick": "wick",
	"harbour": "harbour",
	"guttering": "guttering",
	"wake": "the_wake",
	"deep_wake": "the_wake",
	# victory screen
	"game_over": "victory",
	"draw": "simultaneous_capture",
	"turns_played": "phase_order",
	"battles": "battle_rounds",
	"provinces_held": "province",
	"captures": "victory",
}


static func from_breakdown(b: Dictionary) -> String:
	var out := PackedStringArray()
	out.append(String(b.get("title", "")))
	var first := true
	for l in b.get("lines", []):
		var value: int = int(l.value)
		var shown := str(value) if first else ("%+d" % value)
		var note: String = l.get("note", "")
		out.append("  %s: %s%s" % [l.label, shown, "" if note.is_empty() else "  (%s)" % note])
		first = false
	var total_label := String(b.get("total_label", "Total"))
	if not total_label.is_empty():  # "" asks for no sum line (a stand-in with nothing to sum)
		out.append("  = %s: %d" % [total_label, int(b.get("total", 0))])
	var desc: String = b.get("description", "")
	if not desc.is_empty():
		out.append("")
		out.append(wrap_text(desc))
	return "\n".join(out)


## The codex entry for a kind of number (a CODEX key), or the breakdown's own "codex" key when it
## has one. "" when neither names an entry that exists.
static func codex_for(kind: String, breakdown: Dictionary = {}) -> String:
	var key := String(breakdown.get("codex", CODEX.get(kind, "")))
	return key if RulesCodex.ENTRIES.has(key) else ""


## The CODEX kind for a province's terrain ("forest" -> "terrain_forest"), or the general "terrain"
## (Terrain in battle) for a terrain that has no entry of its own.
static func terrain_kind(terrain: String) -> String:
	var kind := "terrain_" + terrain
	return kind if CODEX.has(kind) else "terrain"


## The CODEX kind for a province's owner: "owner_neutral" when nobody owns it, otherwise "owner".
static func owner_kind(owner_id: String) -> String:
	return "owner_neutral" if owner_id.is_empty() else "owner"


## Plain text of the codex entry behind a kind of number or term, "" if it has none (for tooltips
## that explain a term with the codex's own words).
static func codex_text(kind: String) -> String:
	return RulesCodex.text(codex_for(kind))


## Word-wraps plain text to at most `width` characters per line (longer single words stay whole).
static func wrap_text(text: String, width: int = WRAP) -> String:
	var lines := PackedStringArray()
	var current := ""
	for word in text.split(" ", false):
		if current.is_empty():
			current = word
		elif current.length() + 1 + word.length() <= width:
			current += " " + word
		else:
			lines.append(current)
			current = word
	if not current.is_empty():
		lines.append(current)
	return "\n".join(lines)


## Playtest note 5 (12-22): no hover is taller than the window. `text` (already wrapped) cut to `max_lines` lines, the last one saying
## where the rest is; returned as it is when it fits. MAX_LINES is the most any forecast's hover may be.
const MAX_LINES := 14
const CUT_LINE := "… Cut short here. How it works: right-click, or F1."  # it promised "the rest" in the Codex, which has the rule and not these numbers (players, round 5)


static func capped(text: String, max_lines: int = MAX_LINES) -> String:
	var lines := text.split("\n")
	if lines.size() <= max_lines:
		return text
	var kept := Array(lines.slice(0, max_lines - 1))
	while not kept.is_empty() and String(kept[kept.size() - 1]).strip_edges().is_empty():
		kept.pop_back()
	for back in [1, 2, 3]:  # end on a whole sentence when one ends near ("as in a sally or at the …": players, round 5, Clans t12)
		if kept.size() <= back:
			break
		var last := String(kept[kept.size() - back])
		var stop := last.length() if last.ends_with(".") else last.rfind(". ") + 1
		if stop > 0:
			kept.resize(kept.size() - back + 1)
			kept[kept.size() - 1] = last.left(stop)
			break
	kept.append(CUT_LINE)
	return "\n".join(kept)


## A unit type's name for a count of `n`: the roster's names are plural ("Fangthrowers", "Crossbowmen"), so one of them is "1
## Fangthrower", "1 Crossbowman". Any other count, and a name that is not a plural, is returned as it is.
static func unit_count(n: int, name: String) -> String:
	var one := name
	if n == 1:
		if name.ends_with("men"):
			one = name.substr(0, name.length() - 3) + "man"
		elif name.ends_with("s") and not name.ends_with("ss"):
			one = name.substr(0, name.length() - 1)
	return "%d %s" % [n, one]


## capped(), for a hover that ends with its codex link (CodexLink.with_link's last paragraph): the link is kept and the rest is cut.
static func capped_keep_link(text: String, max_lines: int = MAX_LINES) -> String:
	var at := text.rfind("\n\nCodex:")
	if at < 0:
		return capped(text, max_lines)
	var tail := text.substr(at)
	return capped(text.substr(0, at), max_lines - tail.split("\n").size() + 1) + tail


## Title plus wrapped description, for labels that explain a fact rather than a number.
## Newcomer round 7 (a report listing Combwardens read "Pall (Wickwardens)" on hover): a trait's codex title with the unit in brackets
## swapped for the names its holders go by now (`names`; a transformation renames a unit): "Pall (Combwardens)". The title as it is when
## it names no unit, or no names are given.
static func trait_title(title: String, names: Array) -> String:
	var at := title.find(" (")
	if at < 0 or not title.ends_with(")") or names.is_empty():
		return title
	return "%s (%s)" % [title.substr(0, at), RulerRules._and_list(names)]


## The names `faction_id` calls the unit types with trait `trait_id` among `roster` (a battle report side's {"units", "commanders"}: their
## ids and the names they fought under), in roster order. Reads the trait from the faction in `state` (renamed by a transformation),
## then the faction rows and the summons. [] for none.
static func trait_holders(state: GameState, faction_id: String, roster: Dictionary, trait_id: String) -> Array:
	var out := []
	for u in Array(roster.get("units", [])) + Array(roster.get("commanders", [])):
		var id := String(u.get("id", ""))
		var name := String(u.get("name", id))
		if _unit_trait(state, faction_id, id) == trait_id and not out.has(name):
			out.append(name)
	return out


static func _unit_trait(state: GameState, faction_id: String, unit_type_id: String) -> String:
	var f: Faction = state.find_faction(faction_id) if state != null else null
	if f != null:
		for ut in f.unit_types:
			if ut.id == unit_type_id:
				return ut.trait_id
		for kind in OfficerRules.kinds(f):  # 12-22: hired commanders' kinds
			if kind.id == unit_type_id:
				return kind.trait_id
	var sm := MagicRules.summon_data(unit_type_id)
	if not sm.is_empty():
		return String(sm.get("trait", ""))
	for row in FactionData.rows():
		for u in row.get("unit_types", []):
			if String(u.get("id", "")) == unit_type_id:
				return String(u.get("trait", ""))
	return ""


## Never taller than MAX_LINES (players, round 1: the Recruit button's hover was 28 lines, the height of the window, over the card in use).
static func plain(title: String, description: String) -> String:
	return "%s\n\n%s" % [title, capped(wrap_text(description))]


## "1 unit", "3 units", "0 units": a count with its noun in the right number. Pass `plural` for
## nouns that don't just take an "s".
static func count(n: int, singular: String, plural: String = "") -> String:
	var noun := singular if n == 1 else (plural if not plural.is_empty() else singular + "s")
	return "%d %s" % [n, noun]
