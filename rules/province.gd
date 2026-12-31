class_name Province
## Pure data for a province. No Node dependencies.
## Forts and sieges (M3c, design/M3C_SIEGES.md §12): a game with sieges (GameState.sieges) also keeps the
## fort's level and walls, its construction site, its siege and who has owned it since when. They are
## written by to_dict(true) only, so a game without sieges saves exactly as before. Rules: SiegeRules.

var id: String
var name: String
var terrain: String
var income: int = 0
var neighbors: Array = []
var owner: String = ""  # faction id or empty
var is_capital: bool = false
var has_fort: bool = false  # with sieges on it is true exactly when fort_level is 1 or more

# --- forts and sieges (M3c): only in a game with sieges, and only saved there ---
var fort_level: int = 0  # 0 none, 1 palisade, 2 keep, 3 citadel (FortData.LEVELS)
var walls: int = 0  # wall strength, 0..the level's maximum; 0 at a fort is a breach
var fort_by: String = ""  # the faction that built the current level ("" for a fort on the map)
var works: Dictionary = {}  # a construction site: {} or {"faction", "to" (level), "left" (turns of work), "turn" (ordered)}
var siege_since: int = 0  # the turn (as players count) the current siege began; 0 when there is none
var owned_since: int = 0  # the turn its owner took it; 0 for owners from the start and for neutral provinces
var lost: Dictionary = {}  # {} or {"faction", "owned_since", "turn"}: who lost it last, for the retake rule

# --- province defense (12-22, DefenseRules): only in a game with GameState.defense, and only saved there ---
var defense: int = 0  # the levy's level, 0..DefenseData.CAP; DefenseData.UNKNOWN (-1) in a view that can't see it
## Design B (DefenseRules.delays, off): {} or {"faction", "turn"}: who beat the levy here and on which turn; it takes the province at
## the end of the next turn if its army still stands here alone. Saved only when set.
var contested: Dictionary = {}
var defense_wait: int = 0  # quiet turns counted toward the next level of natural growth, under DefenseData.GROW_TURNS
# --- 12-22 (NeutralData, NeutralRules): saved only when set, so every other game saves exactly as before ---
var hold: String = ""  # the kind of neutral holder it started under ("toll", "den", "town", "noonwatch"; "" a Free Hold)
var prize: String = ""  # its prize (a NeutralData.PRIZES id: a Noonmark), "" for none
var landmark: String = ""  # 12-23: its landmark (a LandmarkData id), on the map or found; a hidden one is in GameState.sites until found
var grown: int = 0  # 12-23: fighters a restless guardian host has gained since the game began (HostData); saved only when not 0
## 12-30 (ProsperityRules): 0 to the rule's most, and the quiet turns counted toward the next point. -1 in every other game, which saves neither.
var prosperity: int = -1
var tilled: int = 0
var den: int = 0  # 12-30 (DenRules): the Hearthkin who live in this stripped land; saved only when there are any
var den_seen: String = ""  # in a rival's view (FogRules): "3-4" at a glimpse, where `den` is the most there could be, DenRules.HIDDEN out of sight; "" exact
var pillar: Dictionary = {}  # 12-31 (WaxRules): {} or a pillar of wax, {"by" (faction), "left" (turns until it stands, 0 once it does)}; public, saved only when set
var guard: int = 0  # how many fighters its guard starts with when the placement rule sized it by distance (0: the kind's own size)

func get_description() -> String:
	return "%s (%s, income %d)" % [name, terrain, income]

# Province stat descriptions per acceptance criterion
static func describe(stat: String) -> String:
	match stat:
		"terrain": return "Type of land affecting movement, defense, and income."
		"income": return "Gold generated each turn for the owner."
		"fort": return "Defensive structure providing combat bonus."
		"capital": return "Key province; losing it ends the game."
		_: return ""

## `sieges` (GameState.to_dict passes GameState.sieges) adds the fort and siege fields; without it they are
## left out, so a game without sieges saves exactly as before.
func to_dict(sieges: bool = false, with_defense: bool = false) -> Dictionary:
	var d := {
		"id": id,
		"name": name,
		"terrain": terrain,
		"income": income,
		"neighbors": neighbors.duplicate(),
		"owner": owner,
		"is_capital": is_capital,
		"has_fort": has_fort,
	}
	if not hold.is_empty():
		d["hold"] = hold
	if not prize.is_empty():
		d["prize"] = prize
	if guard > 0:
		d["guard"] = guard
	if grown > 0:
		d["grown"] = grown
	if not landmark.is_empty():
		d["landmark"] = landmark
	if sieges:
		d["fort_level"] = fort_level
		d["walls"] = walls
		d["fort_by"] = fort_by
		d["works"] = works.duplicate()
		d["siege_since"] = siege_since
		d["owned_since"] = owned_since
		d["lost"] = lost.duplicate()
	if prosperity >= 0:
		d["prosperity"] = prosperity
		d["tilled"] = tilled
	if den > 0:
		d["den"] = den
	if not pillar.is_empty():
		d["pillar"] = WaxRules.pillar_copy(pillar)
	if not den_seen.is_empty():
		d["den_seen"] = den_seen
	if with_defense:
		d["defense"] = defense  # 12-22: only a game with province defense carries the keys
		d["defense_wait"] = defense_wait
		if not contested.is_empty():
			d["contested"] = contested.duplicate()
	return d

## Returns null when a field has the wrong type, with a plain-language reason in `errors` (Serial
## load checks). `who` names the province in it; GameState.from_dict passes "province 'crownkeep'".
static func from_dict(data: Dictionary, errors = null, who: String = "") -> Province:
	if who.is_empty():
		who = Serial.label("province", data)
	var p := Province.new()
	for key in ["id", "name", "terrain", "owner", "hold", "prize", "landmark"]:
		var text = Serial.expect(data, key, TYPE_STRING, errors, who, "")
		if text == null:
			return null
		p.set(key, String(text))
	for key in ["is_capital", "has_fort"]:
		var flag = Serial.expect(data, key, TYPE_BOOL, errors, who, false)
		if flag == null:
			return null
		p.set(key, flag)
	var neighbors = Serial.expect(data, "neighbors", TYPE_ARRAY, errors, who, [])
	if neighbors == null:
		return null
	p.neighbors = Serial.to_string_array(neighbors)
	p.income = Serial.to_int(data.get("income", 0))
	# Forts and sieges (M3c): only a game with sieges carries these; GameState.validate checks them.
	var fort_by = Serial.expect(data, "fort_by", TYPE_STRING, errors, who, "")
	if fort_by == null:
		return null
	p.fort_by = String(fort_by)
	for key in ["works", "lost", "contested"]:
		var group = Serial.expect(data, key, TYPE_DICTIONARY, errors, who, {})
		if group == null:
			return null
		p.set(key, _int_fields(group, ["to", "left", "turn", "owned_since"]))
	p.guard = Serial.to_int(data.get("guard", 0))
	p.grown = Serial.to_int(data.get("grown", 0))
	p.prosperity = Serial.to_int(data.get("prosperity", -1))
	p.tilled = maxi(0, Serial.to_int(data.get("tilled", 0)))
	p.den = Serial.to_int(data.get("den", 0))
	p.pillar = WaxRules.pillar_copy(data.get("pillar", {}) if data.get("pillar", {}) is Dictionary else {})
	p.den_seen = String(data.get("den_seen", ""))
	for key in ["fort_level", "walls", "siege_since", "owned_since", "defense", "defense_wait"]:
		p.set(key, Serial.to_int(data.get(key, 0)))
	return p


## A copy of `group` with the listed number fields read back as ints (after a JSON round trip they are
## floats) and every other field as text.
static func _int_fields(group: Dictionary, int_keys: Array) -> Dictionary:
	var out := {}
	for key in group:
		out[str(key)] = Serial.to_int(group[key]) if int_keys.has(str(key)) else str(group[key])
	return out
