class_name GameState
## Central pure data model. Created from data + seed. Supports deep copy and dict serialization for replays.
## to_dict() survives a JSON round-trip exactly: 64-bit values (seed, RNG state) are stored as strings
## and every number is read back as an int on load (see Serial). from_dict() validates owners,
## neighbors and capitals and fails with a plain-language error.
##
## Rulers (M2, #29) are opt-in at setup until battles and succession handle them (director's note on
## #29): GameState.new(seed) is exactly the M1 game, and GameState.with_rulers(seed, builds) is the M1
## game plus a ruler, kept power and mandates for every faction, with each ruler's army at its capital.
##
## Paths (M4, #66; design/M4_ASCENSION.md §1.3) are opt-in too: GameState.with_paths(seed, builds) is the
## rulers game plus a path for every faction (`paths` true, research fields on each Faction). Without them
## no path field is saved, so M1 and M2 games, records and saves are byte-identical to before.
##
## Forts and sieges (M3c, design/M3C_SIEGES.md §1.3) are opt-in too, for any game: setup_sieges() before turn
## 1, or GameState.with_sieges(seed, builds, flags). Each fort gets its level and full walls, `sieges` turns
## true, and from then on provinces save their fort and siege fields and armies their engines. Without it
## nothing of that is saved, so M1, M2 and M4 games stay byte-identical. Rules: SiegeRules.
##
## Magic and fog of war (M5, design/M5_MAGIC_FOG.md §14; the fields came first, in the M5-0 scaffold, #111) are
## opt-in too, and each of their keys is saved only when set: `fog`, `magic` (with `enchantments` and the factions'
## magic fields), and `is_view` with the stand-ins' view notes (Army.seen) in a player's view. Without them a game
## saves byte-identically to before. Rules: MagicRules (validate checks the magic fields against `magic`); a view
## note only in a view (_validate_views). The per-faction army numbers M5 asks for are next_army_ids (#94).
## M5-1: setup_fog() turns fog on for any game before turn 1; a view (FogRules.view_state) also saves `view_of`, its
## viewer, and validate relaxes four checks for the view's rivals (view_relaxes).
##
## Independents (IND-1, #142; data/independents.gd) are opt-in too, for any game: setup_independents() before turn 1
## puts a Free Holds garrison army in every neutral province, and `independents` turns true (saved only when set, so
## every other game saves byte-identically). The Free Holds are never in `factions`: find_faction() hands out their
## faction object for names and unit types, and every loop over the players never sees them.
##
## Three factions, two seats (CW-0, #251; design/CANDLEWAKE.md §1.1): GameState.create(seed, faction_ids, flags, builds) is a
## game of the factions its players chose, the one door every config goes through (GameScreen.starting_state). The Crown and
## the Clans are still built by the frozen legacy constructors above, byte for byte (tests/test_cw0_byte_gate.gd); any other
## pair is seated by create_seated, which gives the legacy bytes on the Crown and the Clans too. Capitals are derived from the
## seated factions (FactionData.capitals_for) before armies, rulers, paths, forts and independents exist, and nothing new is
## saved: a Crown–Candlewake game saves the Candlewake's capital as their `capital` and the Long Vigil as that province's name.

## Maps (the owner's 12-09 ask for a three-faction map): the map the game is on (MapRegistry). Saved as "map" only when it isn't
## the default, the Twin Isle, so every game, record and save from before keeps its bytes; a save of another map loads it (from_dict
## refuses a map this build doesn't have). The provinces themselves are saved whole, as always: the id is for the screens, which
## draw the map's layout and land, and for seating a new game (create's `map_id`).
var map_id: String = MapRegistry.DEFAULT
var provinces: Array[Province] = []
var factions: Array[Faction] = []
var armies: Array[Army] = []
var rng: SeededRNG
var current_turn: int = 0
var seed_value: int = 0
## Behind new_army_id(): {faction id: the number its next army gets}. Each faction counts its own armies (#94),
## kingdom-1, kingdom-2, beasts-1, ... in the order it raises them, and a number is never handed out twice.
## Saved, so a loaded game and a replay hand out the same ids; a save from before it takes each faction's next
## number from its highest army id (from_dict).
var next_army_ids: Dictionary = {}
var paths: bool = false  # M4: every faction has a path and researches (AscensionRules); saved only when true
var sieges: bool = false  # M3c: forts have levels and walls, and armies besiege them (SiegeRules); saved only when true
# --- M5, magic and fog of war (design/M5_MAGIC_FOG.md §14) ---
var fog: bool = false  # fog of war: a lens on what each player is shown, never a rule (§2.1); saved only when true
var magic: bool = false  # spells, rituals and enchantments (MagicRules); needs paths; saved only when true
## The enchantments in play (§6.4), kept sorted by id: {"id", "ritual", "faction", "kind", "province", "armies",
## "cast_turn", "until_turn", "bonus", "ending"} each (MagicRules.ENCHANTMENT_KEYS). Saved only in a magic game.
var enchantments: Array = []
var is_view: bool = false  # one player's view of the game (FogRules, §2.7), never the true state; saved only when true
## Whose view it is (M5-1, FogRules.view_state): the viewer's faction id, saved with is_view. validate relaxes four
## checks for the other factions of a view, its rivals (view_relaxes); "" in a true state.
var view_of: String = ""
## The land win (LandWin; three seats): holding two thirds of the land at the end of two turns in a row wins. Saved only when true.
var land_win: bool = false
var land_held: Dictionary = {}  # {faction id: turn ends in a row it has held the share}, only a faction that is counting
## 12-23 (RiteRules, docs/cloud-run-1223-ending.md): how the game ends: "" the land win or the last standing, "ascension" the rite, and
## what stands of it (its Noonmarks, the rites that run). Both saved only when set.
var ending: String = ""
var rites: Dictionary = {}
var independents: bool = false  # IND-1: neutral provinces hold Free Holds garrisons (IndependentData); saved only when true
## CW-1 (#252, design/CANDLEWAKE.md §3.1): the marks on the land, {province id: {"mark", "scar"}} (MarkRules), only non-empty
## entries; saved only in a game where a seated faction marks its land (MarkRules.in_play), so every other game saves as before.
var marks: Dictionary = {}
## 12-22 (docs/cloud-run-1222-harvest.md): the harvest design this game plays (a DeadData.RULES id), "" for the game as it ships, and the
## dead that lie on the land under a rule that leaves them there, {province id: {"count", "until"}} (DeadRules). Both are saved only
## when there is something to save, so every other game saves as before.
var harvest: String = ""
## 12-31 (WaxRules): the Great Candle's stage, 0 (unlit) up: what the Candlewake had left unspent when the last turn ended. Public; saved only when lit.
var candle: int = 0
## 12-22 (docs/cloud-run-1222-neutrals.md): the set of neutral holders this game was made with (a NeutralData.SETS id): "" the
## game as it ships (every neutral province a Free Hold), "varied" or "shuffled" the kinds and the Noonmarks. Saved only when set.
## What each province got is on the province (Province.hold, Province.prize), so nothing is dealt again on load.
var neutrals: String = ""
## 12-23 (LandmarkData, NeutralRules): the landmarks not found yet, {province id: {"id", "held" (turn ends its owner has held it
## running), "by" (that owner)}}. The true state's only: a player's view never carries it (FogRules.build_view). Saved only when
## not empty.
var sites: Dictionary = {}
var dead: Dictionary = {}
## 12-23: caster commanders (OfficerData.CASTERS), in a game with hired commanders and magic. Saved only when true.
var casters: bool = false
## 12-30 (Alex: "units can't move without a commander"): units march only with a commander, or with their ruler leading them and riding along
## (OfficerRules.march_refusal). Only in a game with hired commanders, saved only when true: every older save plays as it did.
var led_march: bool = false
## 12-23: resting and mending (MendData: "" none, "rest", or "rest" and its levers). Saved only when set; a new game sets it.
var healing: String = ""
## 12-23: what armies cost each turn (UpkeepRules), "" for nothing. Saved only when set.
var upkeep: String = ""
## 12-30: how each people earns its living (LivelihoodRules), "" for everybody by the province. Saved only when set.
var livelihoods: String = ""
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders (OfficerRules): three kinds a faction, named, with a rising price.
## Saved only when true, so every other game saves as before.
var officers: bool = false
## 12-22 (docs/cloud-run-1222-pace.md): the pace this game plays (a PaceData.PRESETS id): what research costs and how many recruits a
## fort takes a turn. "" is Quick, the numbers every game had before paces, and only another pace is saved, so older saves load at Quick.
var pace: String = ""
## 12-22: province defense (DefenseRules): every owned province keeps a levy. Saved only when true, with each province's level.
var defense: bool = false
## Design B of province defense (off; DefenseRules.delays): beating a levy takes the province a turn later. Saved only when true.
var defense_delay: bool = false
## Stronger levies (off; DefenseData.STRONG_STATS). Saved only when true.
var defense_strong: bool = false
## 12-22 (docs/design-notes/tech-trees-1222.md): "Research: Deep". A faction with a deep tree (DeepPathData.TREES) researches it
## in place of today's path and arcana (DeepResearch). Off by default; saved only when true, so every other game saves as before.
var deep_research: bool = false
## 12-23: "Research: Two tracks" on top of deep_research: the Oath, Becoming and Height of a deep tree are paid in a deed currency
## (DeepPathData.OATH_TRACK) for a faction that has a row there. Saved only when true.
var oath_track: bool = false
## 12-31 (LeaderData, docs/design-notes/leaders-1230.md): named leaders: each ruler has a signature and two mandates of their own. Needs
## rulers. Set before the builds are applied (create_seated), saved only when true.
var leaders: bool = false
var _free_holds: Faction = null  # IND-1: the Free Holds' faction object, made on first find_faction; never saved

func _init(map_seed: int = 12345) -> void:
	seed_value = map_seed
	rng = SeededRNG.new(map_seed)
	_load_data()

func _load_data() -> void:
	provinces = MapData.create_provinces()
	factions = FactionData.create_factions()
	place_starting_armies()
	validate()

## Gives each faction the province named by its `capital` field (never map order) and one starting
## army there with one of each unit type and its commander. Returns false if a capital is missing.
## CW-0: a faction whose row names a `start_army` (FactionData) starts with those units instead, in that order.
func place_starting_armies(errors = null) -> bool:
	armies.clear()
	next_army_ids = {}
	var ok := true
	for f in factions:
		var capital := find_province(f.capital)
		if capital == null:
			_report(errors, "The capital of %s, '%s', is not a province on this map." % [f.faction_name, f.capital])
			ok = false
			continue
		capital.owner = f.id
		var army := Army.new()
		army.id = new_army_id(f.id)
		army.owner = f.id
		army.location = capital.id
		var start: Array = FactionData.row(f.id).get("start_army", [])
		if start.is_empty():
			for ut in f.unit_types:
				army.units.append(Unit.new(ut, f.id))
		for type_id in start:
			var ut := TurnResolver.recruitable_type(f, String(type_id))
			if ut == null or ut.is_commander:
				_report(errors, "The starting army of %s names '%s', which is not one of its unit types." % [f.faction_name, type_id])
				ok = false
				continue
			army.units.append(Unit.new(ut, f.id))
		if f.commander_type:
			army.commander = Unit.new(f.commander_type, f.id)
		WickRules.light(self, army)  # CW-1: a Wick faction's start army burns at its start flame
		armies.append(army)
	return ok


## CW-0 (#251, design/CANDLEWAKE.md §1.1): a game of the factions its players chose. `faction_ids` are the two seated
## factions in seat order (the state lists them in FactionData.rows() order whatever the seat order); `flags` the systems,
## {"rulers", "paths", "magic", "sieges", "independents", "fog"}, each true when on (magic brings paths, paths bring rulers,
## and any build brings rulers: systems()); `builds` as with_rulers takes them. Every config that names its players goes
## through here (GameScreen.starting_state). The Crown and the Clans, in either seat order, are built by the frozen legacy
## constructors in the order GameScreen.starting_state used them before CW-0, so their games stay byte-identical; any other
## pair goes through create_seated. Returns null, with plain reasons in `errors`, when the factions can't be seated together
## (seating_problems) or one of them can't play a system yet (system_problems).
## Maps: `map_id` is the map (MapRegistry; "" the default, the Twin Isle). A game on any other map is seated by create_seated, whatever
## the factions, since the legacy constructors build the default map only.
static func create(map_seed: int, faction_ids: Array, flags: Dictionary = {}, builds: Dictionary = {}, errors = null,
		map_id: String = "") -> GameState:
	var problems := seating_problems(faction_ids, flags, builds, map_id)
	for msg in problems:
		_report(errors, msg)
	if not problems.is_empty():
		return null
	if not _is_legacy_pair(faction_ids) or MapRegistry.resolve(map_id) != MapRegistry.DEFAULT or flags.get("leaders", false) == true:
		return create_seated(map_seed, faction_ids, flags, builds, errors, map_id)
	var on := systems(flags, builds)
	var state: GameState
	if on.magic:
		state = with_magic(map_seed, builds, errors)
		if state != null and on.sieges and not state.setup_sieges(errors):
			return null
	elif on.sieges:
		state = with_sieges(map_seed, builds, {"rulers": on.rulers, "paths": on.paths}, errors)
	elif on.paths:
		state = with_paths(map_seed, builds, errors)
	elif on.rulers:
		state = with_rulers(map_seed, builds, errors)
	else:
		state = GameState.new(map_seed)
	if state != null and not state.set_livelihoods(String(flags.get("livelihoods", "")), errors):
		return null
	return _finish(state, on, errors, String(flags.get("harvest", "")), String(flags.get("healing", "")), String(flags.get("upkeep", "")), true if flags.get("officers", false) else false, String(flags.get("pace", "")), String(flags.get("neutrals", "")), String(flags.get("ending", "")))


## The generic path of create, for any two factions: a fresh game seats them (_seat), then the systems are set up in the order
## the legacy constructors set them up: rulers (holding back mandates of magic, as with_magic does), paths, magic and the
## held-back builds, forts and sieges, independents, fog. create takes it for every pair but the Crown and the Clans; on those
## two it gives the legacy constructors' bytes for every old combination (tests/test_cw0_byte_gate.gd), which is what makes it
## the path to trust for the Candlewake.
static func create_seated(map_seed: int, faction_ids: Array, flags: Dictionary = {}, builds: Dictionary = {}, errors = null,
		map_id: String = "") -> GameState:
	var problems := seating_problems(faction_ids, flags, builds, map_id)
	for msg in problems:
		_report(errors, msg)
	if not problems.is_empty():
		return null
	var on := systems(flags, builds)
	var state := GameState.new(map_seed)
	state.map_id = MapRegistry.resolve(map_id)
	if not state._seat(faction_ids, errors):
		return null
	state.leaders = on.leaders and on.rulers  # 12-31: before the builds, which it decides
	if on.rulers:
		var split := _magic_split(builds, state.leaders) if on.magic else [builds, {}]
		if not state.setup_rulers(split[0], errors):
			return null
		if on.paths and not state.setup_paths(errors):
			return null
		if on.magic:
			if not state.setup_magic(errors):
				return null
			var later: Dictionary = split[1]
			var build_problems := []
			for fid in later:
				build_problems.append_array(RulerRules.apply_build(state, String(fid), later[fid]))
			for msg in build_problems:
				_report(errors, msg)
			if not build_problems.is_empty() or not state.validate(errors):
				return null
	if on.sieges and not state.setup_sieges(errors):
		return null
	if state != null and not state.set_livelihoods(String(flags.get("livelihoods", "")), errors):
		return null
	return _finish(state, on, errors, String(flags.get("harvest", "")), String(flags.get("healing", "")), String(flags.get("upkeep", "")), true if flags.get("officers", false) else false, String(flags.get("pace", "")), String(flags.get("neutrals", "")), String(flags.get("ending", "")))


## Independents and fog of war on top of whatever create built, as GameScreen.starting_state added them before CW-0. 12-22:
## `harvest_rule`, the harvest design asked for ("harvest" in create's flags), in a game that seats a faction that raises the dead.
static func _finish(state: GameState, on: Dictionary, errors, harvest_rule: String = "", healing_rules: String = "", upkeep_rules: String = "", with_officers: bool = false, pace_id: String = "", neutral_set: String = "", ending_id: String = "") -> GameState:
	if state == null or not state.set_healing(healing_rules, errors) or not state.set_upkeep(upkeep_rules, errors):
		return null
	if with_officers:
		state.casters = bool(on.get("casters", false)) and state.magic  # 12-23: before setup, which reads it
		OfficerRules.setup(state)  # 12-22: hired commanders, before the Free Holds are seated (they hire nobody)
		state.led_march = bool(on.get("led_march", false))  # 12-30: only with hired commanders
	if not harvest_rule.is_empty() and not DeadRules.raiser(state).is_empty():
		if DeadData.row(harvest_rule).is_empty():
			_report(errors, "There is no harvest rule called '%s' in this version of the game." % harvest_rule)
			return null
		state.harvest = harvest_rule
		WaxRules.setup(state)  # 12-31: a harvest design played with the wax economy brings its roster
	if not pace_id.is_empty():
		if not PaceData.exists(pace_id):
			_report(errors, "There is no pace called '%s' in this version of the game." % pace_id)
			return null
		state.pace = "" if pace_id == PaceData.QUICK else pace_id
	if not NeutralData.is_set(neutral_set):
		_report(errors, "There is no set of neutrals called '%s' in this version of the game." % neutral_set)
		return null
	if on.independents and not state.setup_independents(errors, neutral_set):
		return null
	if on.fog and not state.setup_fog(errors):
		return null
	if not RiteData.is_ending(ending_id):
		_report(errors, "There is no ending called '%s' in this version of the game." % ending_id)
		return null
	if ending_id == RiteData.ASCENSION and not RulerRules.has_rulers(state):
		_report(errors, "The Ascension needs rulers: tick Rulers, or pick the ending by land.")
		return null
	if ending_id == RiteData.ASCENSION:
		RiteRules.setup(state)  # 12-23: after the neutrals, whose prizes are its Noonmarks
	state.land_win = on.land_win and EliminationRules.in_play(state) and state.ending.is_empty()  # the Ascension takes the land win's place
	if on.defense:
		DefenseRules.setup(state)  # 12-22: province defense, last: every owner is seated by now
		state.defense_delay = on.defense_delay
		state.defense_strong = on.defense_strong
	state.oath_track = on.oath_track and state.paths  # 12-23: Research: Two tracks; it plays the deep trees
	state.deep_research = (on.deep_research or state.oath_track) and state.paths  # 12-22: Research: Deep, only in a game with paths
	return state


## 12-23: the mending rules this game plays (MendData.parse: "" or "off" for none). False, with why in `errors`, for a name this game doesn't have.
func set_healing(rules: String, errors = null) -> bool:
	var parsed = MendData.parse(rules)
	if parsed == null:
		_report(errors, "There is no healing rule called '%s' in this version of the game." % rules)
		return false
	healing = parsed
	return true


## 12-23: what armies cost in this game (UpkeepRules.parse). False, with why in `errors`, for a rule this game doesn't have.
func set_upkeep(rules: String, errors = null) -> bool:
	var parsed = UpkeepRules.parse(rules)
	if parsed == null:
		_report(errors, "There is no upkeep rule called '%s' in this version of the game." % rules)
		return false
	upkeep = parsed
	return true


## 12-30: how each people earns its living in this game (LivelihoodRules.parse). False, with why in `errors`, for a rule this game doesn't have.
func set_livelihoods(rules: String, errors = null) -> bool:
	var parsed = LivelihoodRules.parse(rules)
	if parsed == null:
		_report(errors, "There is no livelihood rule called '%s' in this version of the game." % rules)
		return false
	livelihoods = parsed
	ProsperityRules.settle(self)  # 12-30: only a game with prosperity gives its land a number
	return true


## The systems `flags` asks for, with what each needs (create): {"rulers", "paths", "magic", "sieges", "independents",
## "fog"}, each a bool. Magic brings paths, paths bring rulers, and a build brings rulers.
static func systems(flags: Dictionary, builds: Dictionary = {}) -> Dictionary:
	var magic := true if flags.get("magic", false) else false
	var paths := magic or (true if flags.get("paths", false) else false)
	var rulers := paths or (true if flags.get("rulers", false) else false) or not builds.is_empty()
	var out := {"rulers": rulers, "paths": paths, "magic": magic}
	for key in ["sieges", "independents", "fog", "land_win", "defense", "defense_delay", "defense_strong", "casters", "deep_research", "oath_track", "led_march", "leaders"]:  # 12-23: "casters", caster commanders; 12-31: "leaders"
		out[key] = true if flags.get(key, false) else false
	return out


## Why `faction_ids` (in seat order) can't be seated together with `flags`, in plain words, or []: a game has two players
## (FactionData.SEATS; up to FactionData.max_seats on a map with more capitals), each a faction this game has, no faction twice, and every faction able to play the systems
## (system_problems).
static func seating_problems(faction_ids: Array, flags: Dictionary = {}, builds: Dictionary = {}, map_id: String = "") -> Array:
	var problems := []
	if not MapRegistry.has(map_id):
		return ["There is no map called '%s' in this version of the game." % map_id]
	var most := FactionData.max_seats(map_id)
	if faction_ids.size() < FactionData.MIN_SEATS or faction_ids.size() > most:
		if most == FactionData.SEATS:
			problems.append("A game has two players, one for each of two factions, but %d %s chosen." % [faction_ids.size(),
				"was" if faction_ids.size() == 1 else "were"])
		else:
			problems.append("A game on %s has two to %d players, one for each faction, but %d %s chosen." % [
				MapRegistry.display_name(map_id), most, faction_ids.size(), "was" if faction_ids.size() == 1 else "were"])
	var seen := {}
	for i in faction_ids.size():
		var fid := str(faction_ids[i])
		var row := FactionData.row(fid)
		if row.is_empty():
			problems.append("Player %d is set to '%s', which is not a faction in this game." % [i + 1, fid])
		elif seen.has(fid):
			problems.append("%s is chosen twice: each faction can have only one player." % String(row.name))
		seen[fid] = true
	if not problems.is_empty():
		return problems
	if FactionData.capitals_for(faction_ids, map_id).size() != faction_ids.size():
		problems.append("This map has no free capital for every faction chosen.")
	for fid in faction_ids:
		problems.append_array(system_problems(str(fid), flags, builds))
	return problems


## Why faction `faction_id` can't play with the systems `flags` asks for yet, in plain words, or []: a faction plays with
## rulers once it has a ruler (RulerData), with paths once it has a path too (PathData), and with magic once it has a mage
## too (MagicData); forts and sieges, independents and fog of war are for every faction. In CW-0 the Candlewake have none of
## the three: their rulers come in CW-2, their path in CW-4 and their magic in CW-5.
static func system_problems(faction_id: String, flags: Dictionary, builds: Dictionary = {}) -> Array:
	var on := systems(flags, builds)
	var name := "The %s" % String(FactionData.row(faction_id).get("name", faction_id))
	var rulers := not RulerRules.rulers_for(faction_id).is_empty()
	var paths := rulers and not AscensionRules.path_data(faction_id).is_empty()
	var magic := paths and MagicRules.mage_type(faction_id) != null  # CW-5: the Candlewake's mage is in MagicData.PREVIEW_MAGES
	if on.magic and not magic:
		return ["%s can't play with magic yet: their magic isn't ready. Play them without Magic." % name]
	if on.paths and not paths:
		return ["%s can't play with paths yet: their path isn't ready. Play them without Paths and Magic." % name]
	if on.rulers and not rulers:
		return ["%s can't play with rulers yet: their rulers aren't ready. Play them without Rulers, Paths and Magic." % name]
	return []


## Whether `faction_ids` are the Crown and the Clans, in either order: the pair the legacy constructors build.
static func _is_legacy_pair(faction_ids: Array) -> bool:
	var ids := faction_ids.map(func(fid): return str(fid))
	ids.sort()
	var legacy := FactionData.LEGACY_PAIR.duplicate()
	legacy.sort()
	return ids == legacy


## `builds` split as with_magic splits them: [each build without its mandates of magic, the builds that hold one (applied
## whole once magic is on)]. with_magic keeps its own copy: it is frozen.
static func _magic_split(builds: Dictionary, with_leaders: bool = false) -> Array:
	var plain := {}
	var later := {}
	for fid in builds:
		var b := RulerRules.normalize_build(builds[fid], with_leaders)
		var kept: Array = b.mandates.filter(func(m): return RulerRules.mandate_data(String(m)).get("magic", false) != true)
		if kept.size() == b.mandates.size():
			plain[fid] = builds[fid]
		else:
			plain[fid] = {"ruler": b.ruler, "mandates": kept}
			later[fid] = builds[fid]
	return [plain, later]


## CW-0: seats `faction_ids` in this fresh game instead of the Crown and the Clans, before turn 1 and before any system: the
## map's provinces afresh, those factions with their derived capitals (FactionData.capitals_for), each capital shown by its
## faction's `capital_name` when the row has one ("the Long Vigil"; ids never change), and their starting armies. Returns
## false, with plain reasons in `errors`, when a capital is missing or the state doesn't validate.
func _seat(faction_ids: Array, errors = null) -> bool:
	if current_turn != 0:
		_report(errors, "Factions are seated before the game starts.")
		return false
	provinces = MapData.create_provinces(map_id)
	factions = FactionData.create_factions(faction_ids, map_id)
	_free_holds = null
	for f in factions:
		var shown := String(FactionData.row(f.id).get("capital_name", ""))
		var cap := find_province(f.capital)
		if cap != null and not shown.is_empty():
			cap.name = shown
	if not place_starting_armies(errors):
		return false
	MarkRules.seed_capitals(self)  # CW-3: a marking faction's capital stands at its last stage from the start
	return validate(errors)

## The M1 starting state plus a ruler for every faction (design/M2_RULER.md §1.5). `builds` maps a
## faction id to its build, {"ruler": ruler id, "mandates": [mandate ids]}, or to a preset id
## (BuildPresetData); a faction with no build gets its balanced preset. Returns null when a build is
## illegal, with the plain-language reasons appended to `errors` (or push_error when it isn't an Array).
static func with_rulers(map_seed: int = 12345, builds: Dictionary = {}, errors = null) -> GameState:
	var state := GameState.new(map_seed)
	if not state.setup_rulers(builds, errors):
		return null
	return state


## Gives every faction its ruler and mandates before turn 1 (see with_rulers). All or nothing: if any
## build is illegal, nothing changes and the reasons go to `errors`. Each ruler's army is placed at its
## capital after every starting army (army 1 there, the ruler's army 2), in faction order, so the M1
## starting armies keep their ids: kingdom-1, beasts-1, then kingdom-2 and beasts-2 for the rulers.
func setup_rulers(builds: Dictionary = {}, errors = null) -> bool:
	var problems := []
	for key in builds:
		if find_faction(str(key)) == null:
			problems.append("A build was given for a faction that is not in this game.")
	if current_turn != 0:
		problems.append("Rulers and their builds are chosen before the game starts.")
	var chosen := {}
	for f in factions:
		chosen[f.id] = builds.get(f.id, RulerRules.balanced_preset(f.id))
		problems.append_array(RulerRules.build_errors(f.id, chosen[f.id], leaders))
	if problems.is_empty():
		for f in factions:
			problems.append_array(RulerRules.apply_build(self, f.id, chosen[f.id]))
	for msg in problems:
		_report(errors, msg)
	return problems.is_empty() and validate(errors)


## The rulers game (with_rulers) plus a path for every faction (M4, design/M4_ASCENSION.md §1.3): research
## starts at 0 with no target. Paths need rulers, so this always sets rulers up first. Returns null when a
## build is illegal, with the reasons in `errors`, as with_rulers does.
static func with_paths(map_seed: int = 12345, builds: Dictionary = {}, errors = null) -> GameState:
	var state := with_rulers(map_seed, builds, errors)
	if state == null or not state.setup_paths(errors):
		return null
	return state


## Turns paths on before turn 1 for a game whose factions all have rulers (setup_rulers first): every
## faction gets its path from PathData with an empty pool, no target and nothing researched. Returns false,
## with plain reasons in `errors`, when it is too late or a faction has no ruler or no path.
func setup_paths(errors = null) -> bool:
	var problems := []
	if current_turn != 0:
		problems.append("Paths are chosen before the game starts.")
	for f in factions:
		if not f.has_ruler():
			problems.append("Paths need rulers, and %s has none. Set up rulers first." % f.faction_name)
		if AscensionRules.path_data(f.id).is_empty():
			problems.append("%s has no path in this game." % f.faction_name)
	for msg in problems:
		_report(errors, msg)
	if not problems.is_empty():
		return false
	paths = true
	for f in factions:
		f.research_points = 0
		f.research_target = ""
		f.researched = []
		f.path_branch = ""
	return validate(errors)


## Forts and sieges for any game (M3c, §1.3): the M1 game, with rulers when `flags` has "rulers" (or a
## build in `builds`), with paths when it has "paths" (paths imply rulers), then setup_sieges(). The new
## game screen and the autoplay use it. Returns null when a build is illegal, with the reasons in `errors`.
static func with_sieges(map_seed: int = 12345, builds: Dictionary = {}, flags: Dictionary = {}, errors = null) -> GameState:
	var state: GameState
	if flags.get("paths", false):
		state = with_paths(map_seed, builds, errors)
	elif flags.get("rulers", false) or not builds.is_empty():
		state = with_rulers(map_seed, builds, errors)
	else:
		state = GameState.new(map_seed)
	if state == null or not state.setup_sieges(errors):
		return null
	return state


## Turns forts and sieges on before turn 1 (§1.3): every capital becomes a citadel and every other
## province with a fort on the map a keep (FortData.START), all at full walls. Rosters don't change:
## the siege engines live in FortData, and TurnResolver.recruitable_type offers them only in a game with
## sieges. Returns false, with plain reasons in `errors`, when it is too late.
func setup_sieges(errors = null) -> bool:
	if current_turn != 0:
		_report(errors, "Forts and sieges are chosen before the game starts.")
		return false
	sieges = true
	for p in provinces:
		var level := 0
		if p.is_capital:
			level = int(FortData.START.capital)
		elif p.has_fort:
			level = int(FortData.START.fort)
		p.fort_level = level
		p.has_fort = level > 0
		p.walls = int(FortData.level(level).walls)
		p.fort_by = ""
		p.works = {}
		p.siege_since = 0
		p.owned_since = 0
		p.lost = {}
	return validate(errors)


## The paths game (with_paths) plus magic (M5-5, design/M5_MAGIC_FOG.md §1.3): setup_magic() puts each faction's
## mage on its roster. Magic needs paths, and paths need rulers. A build may hold a mandate of magic (Tithe of Blood,
## MandateData.MAGIC_MANDATES): magic is only on once paths are, so such a build is applied after setup_magic.
## Returns null when a build is illegal, with the reasons in `errors`, as with_paths does. For magic with forts and
## sieges, call setup_sieges() on the result.
static func with_magic(map_seed: int = 12345, builds: Dictionary = {}, errors = null) -> GameState:
	var plain := {}  # each build without its mandates of magic, which need magic to be on first
	var later := {}  # the builds that hold one, applied whole once magic is on
	for fid in builds:
		var b := RulerRules.normalize_build(builds[fid])
		var kept: Array = b.mandates.filter(func(m): return RulerRules.mandate_data(String(m)).get("magic", false) != true)
		if kept.size() == b.mandates.size():
			plain[fid] = builds[fid]
		else:
			plain[fid] = {"ruler": b.ruler, "mandates": kept}
			later[fid] = builds[fid]
	var state := with_paths(map_seed, plain, errors)
	if state == null or not state.setup_magic(errors):
		return null
	var problems := []
	for fid in later:
		problems.append_array(RulerRules.apply_build(state, String(fid), later[fid]))
	for msg in problems:
		_report(errors, msg)
	if not problems.is_empty() or not state.validate(errors):
		return null
	return state


## Turns magic on before turn 1 for a game with paths (setup_paths first, §1.3): `magic` turns true and every
## faction's mage joins its roster (recruitable once it knows a spell, MagicRules.knows_a_spell), with the default
## spellbook, no enchantments and no Bastion forts. Returns false, with plain reasons in `errors`, when it is too
## late or the game has no paths.
func setup_magic(errors = null) -> bool:
	var problems := []
	if current_turn != 0:
		problems.append("Magic is chosen before the game starts.")
	if not paths:
		problems.append("Magic needs paths (and paths need rulers). Set up paths first.")
	for msg in problems:
		_report(errors, msg)
	if not problems.is_empty():
		return false
	magic = true
	enchantments = []
	for f in factions:
		f.spellbook = {}
		f.enchant_counter = 0
		f.bastions = []
		var mage := MagicRules.mage_type(f.id)
		if mage != null and TurnResolver.recruitable_type(f, mage.id) == null:
			f.unit_types.append(mage)
	return validate(errors)


## Fog of war for any game (M5-1, design/M5_MAGIC_FOG.md §1.3, §2.1): it can follow any setup, before turn 1. Fog is
## a lens, not a rule: the resolver never reads it, so a fog game resolves exactly as the same game without it, and
## only what each player is shown changes (FogRules). The per-faction army numbers fog needs are every game's rule
## since #94 (next_army_ids), so there is no counter to set up (§2.1's director's note). Returns false, with a plain
## reason in `errors`, when it is too late.
func setup_fog(errors = null) -> bool:
	if current_turn != 0:
		_report(errors, "Fog of war is chosen before the game starts.")
		return false
	fog = true
	return validate(errors)


## The seated faction whose capital `province_id` is, or null (a free capital, or not a capital).
func _capital_of(province_id: String) -> Faction:
	for f in factions:
		if f.capital == province_id:
			return f
	return null


## Independents for any game (IND-1, #142): before turn 1, every neutral province that no army stands in gets its
## Free Holds garrison (IndependentData.garrison_units for its terrain and income), army id "free-<province id>".
## Maps: a free capital (a map with more capitals than players, Noonfork in a two-seat game) is a neutral province like any other:
## the Free Holds garrison it too (its income of 12 gives the biggest garrison, with a Hold Captain). A seated faction's capital is
## never neutral, so on the Twin Isle, where both capitals are always seated, nothing changes.
## Returns false, with a plain reason in `errors`, when it is too late.
## 12-22: `neutral_set` (NeutralData.SETS) deals the kinds of holder and the prizes (NeutralData.plan) and writes them on the
## provinces; "" is the game as it ships. A map that names its own holds and prizes keeps them in every set.
func setup_independents(errors = null, neutral_set: String = "") -> bool:
	if current_turn != 0:
		_report(errors, "Independents are chosen before the game starts.")
		return false
	independents = true
	var plan := NeutralData.plan(map_id, MapRegistry.provinces(map_id), neutral_set, seed_value)
	if not plan.is_empty():
		neutrals = neutral_set if not neutral_set.is_empty() else NeutralData.VARIED
	if neutrals == NeutralData.LANDMARKS:
		plan = LandmarkData.overlay(MapRegistry.provinces(map_id), plan)
	var holds := find_faction(IndependentData.FACTION_ID)
	var types := {}
	for ut in holds.unit_types:
		types[ut.id] = ut
	for p in provinces:
		if not p.owner.is_empty() or (p.is_capital and _capital_of(p.id) != null):
			continue
		var taken := false
		for a in armies:
			if a.location == p.id:
				taken = true
				break
		if taken:
			continue
		var army := Army.new()
		army.id = IndependentData.army_id(p.id)
		army.owner = IndependentData.FACTION_ID
		army.location = p.id
		if plan.has(p.id):
			p.hold = "" if String(plan[p.id].hold) == NeutralData.HOLD else String(plan[p.id].hold)
			p.prize = String(plan[p.id].prize)
			p.guard = int(plan[p.id].get("guard", 0))
			p.landmark = String(plan[p.id].get("landmark", ""))
			if plan[p.id].has("hidden"):
				sites[p.id] = {"id": String(plan[p.id].hidden), "held": 0, "by": ""}
		for type_id in NeutralRules.roster(p, self):
			army.units.append(Unit.new(types[type_id], IndependentData.FACTION_ID))
		if NeutralRules.has_captain(self, p):
			army.commander = Unit.new(holds.commander_type, IndependentData.FACTION_ID)
		armies.append(army)
	return validate(errors)


## The Free Holds garrison standing in `province_id` (IND-1), or null.
func garrison_at(province_id: String) -> Army:
	if not independents:
		return null
	for a in armies:
		if a.location == province_id and a.owner == IndependentData.FACTION_ID:
			return a
	return null


## True when `faction_id` is a rival in a player's view (M5-1, §2.7): validate relaxes exactly four checks for it,
## because a view holds only what its viewer knows of a rival: AscensionRules.validate's prerequisites and order of
## `researched`, RulerRules.validate_factions' kept-power arithmetic and sacrifice-only check, _living_rulers_on_map,
## and summoned units' `until` (stand-ins carry 0; MagicRules). Never in a true state, and never for the viewer.
func view_relaxes(faction_id: String) -> bool:
	return is_view and faction_id != view_of


## Hands out `faction_id`'s next army id, e.g. "kingdom-3": its own count (next_army_ids), skipping ids
## already in use.
func new_army_id(faction_id: String) -> String:
	var n := int(next_army_ids.get(faction_id, 1))
	var id := "%s-%d" % [faction_id, n]
	n += 1
	while find_army(id) != null:
		id = "%s-%d" % [faction_id, n]
		n += 1
	next_army_ids[faction_id] = n
	return id


## The ids new_army_id would hand `faction_id` next, `count` of them in order, without handing them out (ARM-1: the ids a
## plan's new armies were given).
func peek_army_ids(faction_id: String, count: int) -> Array:
	var out := []
	var n := int(next_army_ids.get(faction_id, 1))
	while out.size() < count:
		var id := "%s-%d" % [faction_id, n]
		n += 1
		if find_army(id) == null:
			out.append(id)
	return out


## For a save from before next_army_ids: each faction's next number, one past the highest number among its
## armies' ids ("kingdom-7" -> 8), or 1 when it has none.
func _next_ids_from_armies() -> Dictionary:
	var out := {}
	for f in factions:
		out[f.id] = 1
	for a in armies:
		var prefix := a.owner + "-"
		if not a.id.begins_with(prefix):
			continue
		var digits := a.id.substr(prefix.length())
		if digits.is_valid_int():
			out[a.owner] = maxi(int(out.get(a.owner, 1)), digits.to_int() + 1)
	return out

func find_province(id: String) -> Province:
	for p in provinces:
		if p.id == id:
			return p
	return null

func find_faction(id: String) -> Faction:
	for f in factions:
		if f.id == id:
			return f
	if independents and id == IndependentData.FACTION_ID:  # IND-1: never in `factions`, found for names and unit types
		if _free_holds == null:
			_free_holds = IndependentData.faction()
		return _free_holds
	return null

func find_army(id: String) -> Army:
	for a in armies:
		if a.id == id:
			return a
	return null

## Checks the state is internally consistent: every owner is a real faction, neighbors exist and
## list each other back, every faction's capital is a capital province, army ids are unique, and (M2)
## the ruler rules hold, including that a living ruler is on the map in its own army.
## Appends plain-language messages to `errors` (or push_error when it isn't an Array).
func validate(errors = null) -> bool:
	var ok := true
	var province_by_id := {}
	for p in provinces:
		if province_by_id.has(p.id):
			_report(errors, "Two provinces share the id '%s'." % p.id)
			ok = false
		province_by_id[p.id] = p
	var faction_by_id := {}
	for f in factions:
		faction_by_id[f.id] = f

	for p in provinces:
		if not p.owner.is_empty() and not faction_by_id.has(p.owner):
			_report(errors, "Province '%s' is owned by '%s', which is not a faction in this game." % [p.id, p.owner])
			ok = false
		for n in p.neighbors:
			if n == p.id:
				_report(errors, "Province '%s' lists itself as a neighbor." % p.id)
				ok = false
			elif not province_by_id.has(n):
				_report(errors, "Province '%s' lists neighbor '%s', which is not a province on this map." % [p.id, n])
				ok = false
			elif not province_by_id[n].neighbors.has(p.id):
				_report(errors, "Province '%s' lists '%s' as a neighbor, but '%s' does not list '%s' back." % [p.id, n, n, p.id])
				ok = false

	var capital_taken_by := {}
	for f in factions:
		if f.capital.is_empty():
			_report(errors, "Faction '%s' has no capital." % f.id)
			ok = false
		elif not province_by_id.has(f.capital):
			_report(errors, "Faction '%s' has capital '%s', which is not a province on this map." % [f.id, f.capital])
			ok = false
		elif not province_by_id[f.capital].is_capital:
			_report(errors, "Faction '%s' has capital '%s', but that province is not marked as a capital." % [f.id, f.capital])
			ok = false
		elif capital_taken_by.has(f.capital):
			_report(errors, "Factions '%s' and '%s' both have capital '%s'." % [capital_taken_by[f.capital], f.id, f.capital])
			ok = false
		else:
			capital_taken_by[f.capital] = f.id

	var army_ids := {}
	for a in armies:
		if a.id.is_empty():
			_report(errors, "An army at '%s' has no id." % a.location)
			ok = false
		elif army_ids.has(a.id):
			_report(errors, "Two armies share the id '%s'." % a.id)
			ok = false
		army_ids[a.id] = true
		if a.owner == IndependentData.FACTION_ID and independents:  # IND-1: a garrison holds a neutral province
			var where := province_by_id.get(a.location) as Province
			if where != null and not where.owner.is_empty():
				_report(errors, "The Free Holds garrison '%s' stands in %s, which is owned by '%s'. A garrison only ever holds a neutral province." % [a.id, a.location, where.owner])
				ok = false
		elif not faction_by_id.has(a.owner):
			_report(errors, "Army '%s' belongs to '%s', which is not a faction in this game." % [a.id, a.owner])
			ok = false
	# Rulers, kept power, mandates and ruler armies (M2): RulerRules owns those rules.
	if not RulerRules.validate(self, errors):
		ok = false
	# Research and paths (M4): AscensionRules owns those rules.
	if not AscensionRules.validate(self, errors):
		ok = false
	# Forts, walls, construction, sieges and engines (M3c): SiegeRules owns those rules.
	if not SiegeRules.validate(self, errors):
		ok = false
	if not _living_rulers_on_map(errors):
		ok = false
	# Magic (M5): MagicRules owns those rules; a game without magic carries none of its fields.
	if not MagicRules.validate(self, errors):
		ok = false
	# Per-unit statuses (ARM-1): UnitStatus owns those rules; a game with none costs one pass over its units.
	if not UnitStatus.validate(self, errors):
		ok = false
	# Flames and the marks on the land (CW-1): WickRules and MarkRules own those rules; a game without them carries none.
	if not WickRules.validate(self, errors):
		ok = false
	if not MarkRules.validate(self, errors):
		ok = false
	if not OfficerRules.validate(self, errors):  # 12-22
		ok = false
	if not DeadRules.validate(self, errors):
		ok = false
	for msg in DefenseRules.problems(self) + DenRules.problems(self) + WaxRules.problems(self):  # 12-22: province defense; 12-30: dens
		_report(errors, msg)
		ok = false
	if not _validate_views(errors):
		ok = false
	return ok


## M5 (§2.7): a view note (Army.seen) belongs only to a stand-in in a player's view, and has its fixed shape there
## (Army.validate_seen). A true state never has one.
func _validate_views(errors) -> bool:
	var ok := true
	if not view_of.is_empty() and (not is_view or find_faction(view_of) == null):
		_report(errors, "This game says it is the view of '%s', but %s." % [view_of,
			"it is the true game, not a player's view" if not is_view else "that is not a faction in this game"])
		ok = false
	for a in armies:
		if a.seen.is_empty():
			continue
		if not is_view:
			_report(errors, "Army '%s' carries a view note, but this is the true game, not a player's view of it. Only a view's stand-ins carry notes." % a.id)
			ok = false
		elif not a.validate_seen(errors):
			ok = false
	return ok


## A living ruler always travels as its own army (#49): a ruler whose army is gone is dead, and
## TurnResolver records that death right after the battle that removed the army (M2-3), so no state the
## game makes has a living ruler off the map. (Unknown rulers and bad statuses are RulerRules.validate's.)
func _living_rulers_on_map(errors) -> bool:
	var ok := true
	for f in factions:
		if not f.has_ruler() or f.ruler_status != RulerRules.ALIVE or RulerRules.ruler_data(f.ruler_type).is_empty():
			continue
		if view_relaxes(f.id):
			continue  # M5-1 (§2.7): a view may know a rival's ruler lives without knowing where (RulerRules.ruler_alive)
		if f.out_turn > 0:
			continue  # three-seat games: a faction that is out has left the board, its ruler with it (EliminationRules)
		if RulerRules.ruler_army(self, f.id) == null:
			_report(errors, "%s (%s) is alive but has no ruler's army on the map. A living ruler always travels as its own army, and a ruler whose army is gone is dead." % [
				Serial.cap(RulerRules.current_name(self, f.id)), f.faction_name if not f.faction_name.is_empty() else f.id])
			ok = false
	return ok

func to_dict() -> Dictionary:
	var province_dicts := []
	for p in provinces:
		province_dicts.append(p.to_dict(sieges, defense))

	var faction_dicts := []
	for f in factions:
		faction_dicts.append(f.to_dict(paths, magic))

	var army_dicts := []
	for a in armies:
		army_dicts.append(a.to_dict())

	var next_ids := {}  # #94: each faction's army count, in faction order
	for f in factions:
		next_ids[f.id] = int(next_army_ids.get(f.id, 1))

	var d := {
		"provinces": province_dicts,
		"factions": faction_dicts,
		"armies": army_dicts,
		"current_turn": current_turn,
		"seed_value": Serial.int64_to_str(seed_value),
		"next_army_ids": next_ids,
		"rng": rng.to_dict(),
	}
	if map_id != MapRegistry.DEFAULT:
		d["map"] = map_id  # only a game on another map than the Twin Isle carries the key
	if paths:
		d["paths"] = true  # only a game with paths carries the key, so M1 and M2 save exactly as before
	if sieges:
		d["sieges"] = true  # M3c: only a game with sieges carries the key
	if fog:
		d["fog"] = true  # M5: only a game with fog of war carries the key
	if magic:
		d["magic"] = true  # M5: only a game with magic carries the key, its enchantments and its factions' magic fields
		var enchantment_dicts := []
		for e in enchantments:
			enchantment_dicts.append(MagicRules.enchantment_copy(e))
		d["enchantments"] = enchantment_dicts
	if independents:
		d["independents"] = true  # IND-1: only a game with independents carries the key
	if land_win:
		d["land_win"] = true  # only a game with the land win carries the keys
		d["land_held"] = land_held.duplicate()
	if not ending.is_empty():
		d["ending"] = ending  # 12-23: only a game with the Ascension carries the keys
		d["rites"] = RiteRules.copy(rites)
	if MarkRules.in_play(self):
		d["marks"] = MarkRules.marks_copy(marks)  # CW-1: only a game where a faction marks its land carries the key
	if casters:
		d["casters"] = true  # 12-23
	if officers:
		d["officers"] = true  # 12-22: only a game with hired commanders carries the key
	if led_march:
		d["led_march"] = true  # 12-30
	if not neutrals.is_empty():
		d["neutrals"] = neutrals  # 12-22: only a game made with another set of neutrals carries the key
	if not sites.is_empty():
		d["sites"] = sites.duplicate(true)  # 12-23: only a game with landmarks still to find carries the key
	if not harvest.is_empty():
		d["harvest"] = harvest  # 12-22: only a game that plays a harvest design carries the key
		if candle != 0:
			d["candle"] = candle  # 12-31
		if not dead.is_empty():
			d["dead"] = DeadRules.dead_copy(dead)
	if not healing.is_empty():
		d["healing"] = healing  # 12-23: only a game with resting carries the key
	if not upkeep.is_empty():
		d["upkeep"] = upkeep
	if not livelihoods.is_empty():
		d["livelihoods"] = livelihoods  # 12-30
	if not pace.is_empty():
		d["pace"] = pace  # 12-22: only a game at another pace than Quick carries the key
	if defense:
		d["defense"] = true  # 12-22: only a game with province defense carries the key
	if defense_delay:
		d["defense_delay"] = true
	if defense_strong:
		d["defense_strong"] = true
	if deep_research:
		d["deep_research"] = true  # 12-22: only a game that plays Research: Deep carries the key
	if oath_track:
		d["oath_track"] = true  # 12-23: only a game that plays Research: Two tracks carries the key
	if leaders:
		d["leaders"] = true  # 12-31: only a game with named leaders carries the key
	if is_view:
		d["is_view"] = true  # M5: only a player's view carries the key
		d["view_of"] = view_of  # M5-1: whose view it is
	return d

## Rebuilds a state from to_dict() output (or the same data after a JSON round-trip). Returns null when
## the data is not a valid game, with plain-language reasons in `errors` (or push_error when it isn't
## an Array): a field of the wrong type (#49, Serial load checks: "The 'owner' field of province
## 'westwatch' should be text, but the saved data has a number there."), an unknown ruler, unit type or
## province, or anything validate() rejects. Malformed data never raises a script error.
static func from_dict(data, errors = null) -> GameState:
	const WHO := "the saved game"
	if not Serial.check(data, TYPE_DICTIONARY, errors, WHO):
		return null
	var state := GameState.new(Serial.to_int(data.get("seed_value", 12345), 12345))
	state.current_turn = Serial.to_int(data.get("current_turn", 0))
	var next_ids = Serial.expect(data, "next_army_ids", TYPE_DICTIONARY, errors, WHO, {})
	if next_ids == null:
		return null
	var paths_flag = Serial.expect(data, "paths", TYPE_BOOL, errors, WHO, false)
	if paths_flag == null:
		return null
	state.paths = paths_flag
	var sieges_flag = Serial.expect(data, "sieges", TYPE_BOOL, errors, WHO, false)
	if sieges_flag == null:
		return null
	state.sieges = sieges_flag
	for key in ["fog", "magic", "is_view", "independents", "land_win", "defense", "defense_delay", "defense_strong", "deep_research", "oath_track", "leaders"]:  # M5, IND-1: present only when set
		var flag = Serial.expect(data, key, TYPE_BOOL, errors, WHO, false)
		if flag == null:
			return null
		state.set(key, flag)
	var mending = Serial.expect(data, "healing", TYPE_STRING, errors, WHO, "")
	if mending == null or not state.set_healing(String(mending), errors):
		return null
	var army_costs = Serial.expect(data, "upkeep", TYPE_STRING, errors, WHO, "")
	if army_costs == null or not state.set_upkeep(String(army_costs), errors):
		return null
	var livings = Serial.expect(data, "livelihoods", TYPE_STRING, errors, WHO, "")
	if livings == null or not state.set_livelihoods(String(livings), errors):
		return null
	var land_counts = Serial.expect(data, "land_held", TYPE_DICTIONARY, errors, WHO, {})
	if land_counts == null:
		return null
	if state.land_win:
		for fid in land_counts:
			state.land_held[str(fid)] = Serial.to_int(land_counts[fid])
	var viewer = Serial.expect(data, "view_of", TYPE_STRING, errors, WHO, "")  # M5-1: views only
	if viewer == null:
		return null
	state.view_of = String(viewer)
	var map_name = Serial.expect(data, "map", TYPE_STRING, errors, WHO, MapRegistry.DEFAULT)  # only a game on another map
	if map_name == null:
		return null
	if not MapRegistry.has(String(map_name)):
		_report(errors, "The saved game is on a map called '%s', which this version of the game doesn't have." % String(map_name))
		return null
	state.map_id = MapRegistry.resolve(String(map_name))
	var enchantment_list = Serial.expect_dicts(data, "enchantments", errors, WHO, "enchantment")  # M5: magic games only
	if enchantment_list == null:
		return null
	for i in enchantment_list.size():
		var e = MagicRules.enchantment_from_dict(enchantment_list[i], errors, Serial.label("enchantment", enchantment_list[i], i))
		if e == null:
			return null
		state.enchantments.append(e)

	var rng_data = Serial.expect(data, "rng", TYPE_DICTIONARY, errors, WHO, {})
	if rng_data == null:
		return null
	if data.get("rng") != null:
		state.rng = SeededRNG.from_dict(rng_data)

	# Rebuild from dict overriding loaded data (for full roundtrip)
	var province_list = Serial.expect_dicts(data, "provinces", errors, WHO, "province")
	if province_list == null:
		return null
	state.provinces.clear()
	for i in province_list.size():
		var p := Province.from_dict(province_list[i], errors, Serial.label("province", province_list[i], i))
		if p == null:
			return null
		state.provinces.append(p)
	ProsperityRules.settle(state)

	var faction_list = Serial.expect_dicts(data, "factions", errors, WHO, "faction")
	if faction_list == null:
		return null
	state.factions.clear()
	for i in faction_list.size():
		var f := Faction.from_dict(faction_list[i], errors, Serial.label("faction", faction_list[i], i))
		if f == null:
			return null
		state.factions.append(f)

	# Build lookup for units
	var all_unit_types := {}
	for f in state.factions:
		for ut in f.unit_types:
			all_unit_types[ut.id] = ut
		if f.commander_type:
			all_unit_types[f.commander_type.id] = f.commander_type
		for ut in f.officer_types:  # 12-22: hired commanders' kinds
			all_unit_types[ut.id] = ut
	# A ruler's stats are not saved: they are rebuilt from its ruler and kept power (RulerRules).
	for f in state.factions:
		if not f.has_ruler():
			continue
		if RulerRules.ruler_data(f.ruler_type).is_empty():
			_report(errors, "%s is led by '%s', which is not a ruler in this game." % [
				f.faction_name if not f.faction_name.is_empty() else "A faction", f.ruler_type])
			return null
		RulerRules.refresh_ruler_type(f)
		all_unit_types[f.ruler_unit_type.id] = f.ruler_unit_type
	if state.independents:  # IND-1: the garrisons' unit types and the Hold Captain
		var holds := state.find_faction(IndependentData.FACTION_ID)
		for ut in holds.unit_types:
			all_unit_types[ut.id] = ut
		all_unit_types[holds.commander_type.id] = holds.commander_type
	if state.magic:  # M5-5: summoned creatures are never on a roster, so their types come from MagicData
		var summons := MagicRules.summon_types()
		for sid in summons:
			if not all_unit_types.has(sid):
				all_unit_types[sid] = summons[sid]
	if not RulerRules.validate_factions(state, errors):
		return null

	# Build province_ids lookup
	var province_ids := {}
	for p in state.provinces:
		province_ids[p.id] = true

	var army_list = Serial.expect_dicts(data, "armies", errors, WHO, "army")
	if army_list == null:
		return null
	state.armies.clear()
	for i in army_list.size():
		var army := Army.from_dict(army_list[i], all_unit_types, province_ids, errors, Serial.label("army", army_list[i], i))
		if army == null:
			return null
		state.armies.append(army)

	var mark_data = Serial.expect(data, "marks", TYPE_DICTIONARY, errors, WHO, {})  # CW-1: games where a faction marks its land
	if mark_data == null:
		return null
	state.marks = MarkRules.marks_copy(mark_data)
	var harvest_rule = Serial.expect(data, "harvest", TYPE_STRING, errors, WHO, "")  # 12-22: games that play a harvest design
	if harvest_rule == null:
		return null
	state.harvest = String(harvest_rule)
	state.candle = Serial.to_int(data.get("candle", 0))  # 12-31
	state.casters = data.get("casters", false) == true  # 12-23
	state.officers = data.get("officers", false) == true  # 12-22: games with hired commanders
	state.led_march = state.officers and data.get("led_march", false) == true  # 12-30
	var pace_id = Serial.expect(data, "pace", TYPE_STRING, errors, WHO, "")  # 12-22: games at another pace than Quick
	if pace_id == null:
		return null
	if not String(pace_id).is_empty() and not PaceData.exists(String(pace_id)):
		_report(errors, "%s plays at a pace called '%s', which this version of the game doesn't have." % [WHO, pace_id])
		return null
	state.pace = "" if String(pace_id) == PaceData.QUICK else String(pace_id)
	var neutral_set = Serial.expect(data, "neutrals", TYPE_STRING, errors, WHO, "")  # 12-22: games made with another set of neutrals
	if neutral_set == null:
		return null
	state.neutrals = String(neutral_set)
	var site_data = Serial.expect(data, "sites", TYPE_DICTIONARY, errors, WHO, {})  # 12-23: landmarks still to find
	if site_data == null:
		return null
	for pid in site_data:
		if site_data[pid] is Dictionary:
			state.sites[str(pid)] = {"id": str(site_data[pid].get("id", "")), "held": Serial.to_int(site_data[pid].get("held", 0)), "by": str(site_data[pid].get("by", ""))}
	var ending_id = Serial.expect(data, "ending", TYPE_STRING, errors, WHO, "")  # 12-23: games with the Ascension
	if ending_id == null:
		return null
	if not RiteData.is_ending(String(ending_id)):
		_report(errors, "%s ends by '%s', which this version of the game doesn't have." % [WHO, ending_id])
		return null
	state.ending = String(ending_id)
	if RiteRules.in_play(state):
		var rite_data = RiteRules.from_data(data.get("rites"), state, errors)
		if rite_data == null:
			return null
		state.rites = rite_data
	var dead_data = Serial.expect(data, "dead", TYPE_DICTIONARY, errors, WHO, {})
	if dead_data == null:
		return null
	state.dead = DeadRules.dead_copy(dead_data)
	# #94: each faction's army count; a save from before it goes on from the faction's highest army id.
	state.next_army_ids = state._next_ids_from_armies()
	for fid in next_ids:
		if state.find_faction(str(fid)) != null:
			state.next_army_ids[str(fid)] = Serial.to_int(next_ids[fid], 1)
	if not state.validate(errors):
		return null
	return state

## Independent copy with the same RNG state. Goes through to_dict/from_dict so a copy is exactly
## what a save and reload would give.
func deep_copy(errors = null) -> GameState:
	return GameState.from_dict(to_dict(), errors)

# Example RNG usage for tests
func roll_for_test() -> int:
	return rng.randi_range(1, 100)

static func _report(errors, msg: String) -> void:
	if errors is Array:
		errors.append(msg)
	else:
		push_error(msg)
