extends RefCounted
## Headless autoplay simulator for M1 (the studio's play-script). Pure: no nodes, no scenes.
## It answers "did every turn resolve, did anything break, how long do games run". It does not judge fun.
##
##   var result := Simulator.play_game(seed, ["kingdom", "beasts"], ["greedy", "random"])
##   var summary := Simulator.summarize(Simulator.run_batch(50, 1, seats, policies))
##   print(Simulator.to_markdown(summary))
##
## play_game drives a real GameSession with the real AutoBattleResolver, through the same hotseat calls
## the UI makes, in seat order: for each seat, acknowledge_handoff (when handed off), read state(), ask
## that seat's policy (tools/autoplay/policies.gd) for orders, queue_order each one, end_turn. The last
## seat's end_turn resolves the turn. A game ends at a capital capture (GameSession.is_over) or at the
## turn cap, which counts as "unfinished".
##
## After every resolved turn, check_invariants inspects the new state and the turn report. Everything it
## finds is recorded with the game seed and turn, so any problem can be replayed exactly.
##
## Determinism: the game seed fixes the starting state (GameState.new(seed)), the turn seeds
## (GameSession.turn_seed) and each seat's policy RNG (policy_seed), so the same seed, seats and policies
## always give the same game.
##
## Rulers (M2-7, #35): play_game's `options` {"rulers": true, "builds": [preset id or "" per seat]} start
## the game with rulers (GameState.with_rulers). Each seat's build is rolled with AIPlayer.choose_build
## as the first draw of its policy RNG, exactly as an AI seat in a real game (AISeat) rolls it; a preset
## id in "builds" overrides that seat's roll (the draw is still made, so the orders after it stay the
## same). Results then carry "builds" ({faction id: preset id}) and "ruler" counts, and summarize() adds
## the wins by build and the ruler counts (sacrifices, deaths, successors).
##
## Paths (M4-5, #70): `options` {"paths": true} starts the game with paths (GameState.with_paths: the rulers
## game plus a path for every faction; it implies rulers), and {"branches": [branch id or "" per seat]} forces
## a seat's side of the fork (otherwise it is AIPlayer.choose_branch's roll for that seed and seat). Every
## policy is told its seed and seat (configure), as AISeat tells a real computer seat. Results then carry
## "paths" ({faction id: {"branch", "oath_turn", "transform_turn", "nodes", "ordinary_before_oath"}}), and
## summarize() adds the wins by side of the fork and by pairing, when transformations land and the path
## mandates bought by sacrifice. The M4 balance bands are tools/autoplay/path_matrix.gd (--matrix --paths, M4-6).
##
## Research forecasts (M4-6, #71, band P8): in a game with paths, every seat's Forecast.research for the orders it
## queued is checked against what the research phase did. Results carry "research": {"turn_checks",
## "turn_mismatches" (a turn the faction's provinces didn't change, so its rate held: the forecast said whether
## the target is done this turn and what the pool holds after it), "target_checks", "target_mismatches" (a target
## whose provinces held from the turn it was set until it was done must be done on the forecast's done_turn),
## "first" (the first mismatch, in words)}. {"record_digest": true} adds "record_md5", the md5 of the game
## record's JSON (band P7 compares M2 games with a fixture recorded on main). Paths games also carry "recruits":
## {faction id: {unit type id: recruit orders accepted}}, so the report can say how often the new units are bought.

## Sieges (M3c S-7, #105): `options` {"sieges": true} starts the game with forts and sieges (GameState.setup_sieges), on top of
## rulers, paths and independents, in the order GameScreen sets them up. Results then carry "sieges", the siege log
## (siege_log_new says what it holds: sieges started and ended, battles at forts, forts built, recruits by place, how the
## capital fell) and the breach forecast check of band S9 (design/M3C_SIEGES.md §11.2): the turn each siege event forecasts
## the walls will reach 0, against when they did. check_invariants adds the S9 checks for sieges (_check_sieges and "no battle
## side without a fighter"). The bands are tools/autoplay/siege_matrix.gd (--matrix --sieges).

## Magic and fog (M5-11, #122): `options` {"magic": true} starts the game with magic (GameState.with_magic: the paths game plus
## each faction's mage and the rituals; it implies paths), and the result then carries "magic" (MagicLog: the research, every
## ritual cast, the healing and draining, the battle spells, the ritual forecast check and the hit point ledger) and the
## battle records carry the spells they cite. {"fog": true} plays the game with fog of war (GameState.setup_fog): the policies are
## handed their seat's VIEW (GameSession.view_state), as AISeat hands it to the computer, and the invariants keep the true
## state; on every FogProbe.PROBE_EVERY-th turn the snapshot test runs on the live game (result "fog"; {"fog_probe": false} leaves
## it out). {"tithe": mode} gives the
## Thornmane Clans seat Tithe of Blood ("tithe"), a test-only mandate of the same price that does nothing ("null", the control
## of band G9), or Tithe of Blood for the scripted bleeding build ("bleed", played by the "ai_bleed" policy); see tithe_build.
const Policies := preload("res://tools/autoplay/policies.gd")
const MagicLog := preload("res://tools/autoplay/magic_log.gd")
const FogProbe := preload("res://tools/autoplay/fog_probe.gd")

const TURN_CAP := 60
## The mandate a Tithe pair's control run buys with the same power (MandateData.TEST_MANDATES): it does nothing.
const NULL_MANDATE := "null_mandate"
## Every event type the M1 turn report may hold. Anything else is reported as an error.
const EVENT_TYPES := ["order_rejected", "army_moved", "battle", "border_battle", "captured", "recruited", "income", "game_over"]
## Event types a game with rulers adds: ruler deaths, the rulers phase's healing, successors (M2-3, #31),
## Sworn Vassals in the capture phase (M2-4, #32) and sacrifices (M2-6, #34).
const RULER_EVENT_TYPES := ["ruler_died", "mending", "ruler_healed", "ruler_arrived", "succession_waiting", "vassal_joined", "vassal_contested",
	"sacrificed"]
## Event types a game with paths adds (M4): the research phase's events (M4-1, #66), and the transformations'
## on the map (M4-2, #67): Raiding Parties in capture, the transformed event, the Wild Spreads and the heals.
const PATH_EVENT_TYPES := ["research_gained", "research_done", "oath_sworn", "transformed", "wild_spread", "path_healed", "raided", "plundered", "den_raid", "prosperity", "trophies", "deeds"]
## Event types a game with forts and sieges adds (M3c S-1a, #98): the sieges phase's events, construction, and (S-1b)
## the storms and sallies called off in the battles phase.
const SIEGE_EVENT_TYPES := ["siege_started", "walls_damaged", "walls_breached", "siege_lifted", "siege_ended", "walls_repaired",
	"construction_started", "construction_halted", "fort_built", "construction_razed", "storm_called_off", "sally_called_off",
	"sally_found_nothing"]
## Event types a game with magic adds (M5, design/M5_MAGIC_FOG.md §4, §6.3): research sold (M5-5), the rituals phase's
## and the enchantments phase's (M5-6).
const MAGIC_EVENT_TYPES := ["research_sold", "ritual_cast", "ritual_turned_aside", "blood_paid", "enchantment_began", "summoned",
	"fort_raised", "far_sight_reading", "ritual_fell", "blessing_healed", "curse_bit", "enchantment_ended", "summon_faded"]
const BATTLE_TYPES := ["battle", "border_battle"]
## AutoBattleResolver report "end" values, in display order.
const BATTLE_ENDS := ["rout", "destroyed", "round_cap", "mutual"]
const END_NAMES := {"rout": "rout (a side broke and fled)", "destroyed": "destroyed (nobody left standing)",
	"round_cap": "round cap", "mutual": "mutual rout"}
## Keys summarize() always returns.
const SUMMARY_KEYS := ["games", "matchup", "seats", "policies", "seeds", "turn_cap", "finished", "unfinished",
	"draws", "wins_by_faction", "wins_by_seat", "length", "length_decisive", "length_all", "length_buckets", "battles",
	"why_factors", "final_gold", "mean_gold", "provinces_held", "orders", "rejections",
	"resolution_rejections", "violations", "errors", "script_errors", "policy_stats", "patterns", "builds", "rulers", "paths", "magic", "wick"]
## Trait names as they appear as "why" factor ids (data/factions.gd), for the trait line of the report.
const TRAITS := ["Shield Wall", "Volley", "Charge", "Inspire", "Berserk", "Skirmish", "Fury", "Pack Leader"]
const LENGTH_BUCKETS := [[1, 9, "under 10"], [10, 15, "10-15"], [16, 20, "16-20"], [21, 30, "21-30"], [31, 100000, "31+"]]


## Seed of the policy RNG for `seat` (0-based) in the game played on `game_seed`.
static func policy_seed(game_seed: int, seat: int) -> int:
	return game_seed * 7919 + (seat + 1) * 104729


## Plays `games` games on seeds base_seed, base_seed + 1, ... and returns their play_game results.
## `probe` (optional) is passed to every play_game call.
static func run_batch(games: int, base_seed: int, seat_factions: Array, policy_names: Array, turn_cap: int = TURN_CAP, probe: Callable = Callable(),
		options: Dictionary = {}) -> Array:
	var results := []
	for i in games:
		results.append(play_game(base_seed + i, seat_factions, policy_names, turn_cap, probe, options))
	return results


## Plays one complete game. `seat_factions` are faction ids in seat order, `policy_names` the policy of
## each seat. Returns:
##   {"seed", "seats", "policies", "turn_cap", "finished", "winner", "winner_seat" (1-based, 0 for none), "draw",
##    "turns", "battles": [{"turn", "kind", "end", "rounds", "winner", "defender", "factors"}],
##    "captures", "final_gold": {fid: int}, "mean_gold": {fid: float}, "provinces_held": {fid: int},
##    "orders", "rejections": {code: n} (orders GameSession refused), "resolution_rejections":
##    {code: n} (order_rejected events in turn reports), "violations": [{"seed", "turn", "check",
##    "detail"}], "errors": [{"seed", "turn", "detail"}] (session problems), "script_errors": [{"seed",
##    "turn", "detail"}], "repro": {} or {"seed", "turn", "what", "orders"} for the first problem turn,
##    "policy_stats": [per seat], "first_battle_turn", "quiet_streak", "final_state": dict, "paths": {} (M4-5,
##    see the class comment)}
## `probe` (optional) is called after every turn and returns the engine/script errors logged since its
## last call (a PackedStringArray or Array of strings), so each one is filed under this seed and turn.
## `options` (optional): {"rulers": true, "builds": [...]} for a game with rulers (see the class comment).
static func play_game(game_seed: int, seat_factions: Array, policy_names: Array, turn_cap: int = TURN_CAP, probe: Callable = Callable(),
		options: Dictionary = {}) -> Dictionary:
	DefenseRules.no_spoils = OS.get_environment("ASCENDANT_DEFENSE_NOSPOILS") == "1"  # 12-22: the diagnosis switch, for every game the bench plays
	# ASCENDANT_MAP=new: every game of a bench on a new land of its own, made from the game's seed (MapGen), instead of its usual map.
	var land := OS.get_environment("ASCENDANT_MAP")  # 12-23: "new-m", "new-l": a medium or a large one
	if land == "new" or land == "new-m" or land == "new-l":
		options = options.duplicate()
		options["map"] = MapGen.id_for(seat_factions.size(), game_seed, land.trim_prefix("new").trim_prefix("-"))
	# 12-17: the bench plays a build's switched-off computer behaviour by setting ASCENDANT_AI (e.g. "guard", AIPlayer.GUARDS),
	# so both sides of a switch are measured on the same seeds. Unset, the game plays as it ships.
	var ai_switch := OS.get_environment("ASCENDANT_AI")
	if not ai_switch.is_empty():
		AIPlayer.guard = "" if ai_switch == "off" else ai_switch
		AIPlayer.guard_seats = 2  # asked for by name, it plays in every game, two-seat cells too
	AIPlayer.three_seat_builds = AIPlayer.CLANS_PLAY_MOOT if OS.get_environment("ASCENDANT_BUILDS") == "moot" else AIPlayer.three_seat_builds
	RulerRules.tithed_clans = RulerRules.tithed_clans or OS.get_environment("ASCENDANT_BUILDS") == "tithes"
	# 12-22 (commanders' bench): ASCENDANT_COMMAND=0 plays without the command rule; ASCENDANT_INSPIRE=1 and ASCENDANT_WARCHIEF=25 try numbers
	if OS.get_environment("ASCENDANT_WICKHIRE") == "1":
		AIPlayer.wick_hires = true
	var sweep := OS.get_environment("ASCENDANT_SWEEP")  # whether the Candlewake's computer gathers its leaderless bands (AIPlayer.sweep_bands): "1" or "0"
	if not sweep.is_empty():
		AIPlayer.sweep_bands = sweep != "0"
	if OS.get_environment("ASCENDANT_SPLIT") == "0":
		AIPlayer.split_stacks = false  # 12-23: the computer as it was before it split stacks to command
	if OS.get_environment("ASCENDANT_COMMAND") == "0":
		OfficerRules.command_limit = false
	if not OS.get_environment("ASCENDANT_INSPIRE").is_empty():
		OfficerRules.inspire_morale = int(OS.get_environment("ASCENDANT_INSPIRE"))
	if not OS.get_environment("ASCENDANT_WARCHIEF").is_empty():
		OfficerRules.cost_trial["warchief"] = int(OS.get_environment("ASCENDANT_WARCHIEF"))
	for pair in OS.get_environment("ASCENDANT_COSTS").split(",", false):  # "warchief=35,fang_sworn=20": trial prices by kind
		if pair.contains("="):
			OfficerRules.cost_trial[pair.get_slice("=", 0)] = int(pair.get_slice("=", 1))
	var rests := OS.get_environment("ASCENDANT_RESTS")  # how readily the computer rests a mauled army (AIPlayer.resting): "off", "wary", "bold"
	if not rests.is_empty():
		AIPlayer.resting = "" if rests == "off" else rests
	var sortie := OS.get_environment("ASCENDANT_SORTIE")  # 12-24: whether a garrison steps out of its capital (AIPlayer.sorties): "on" or "off"
	if not sortie.is_empty():
		AIPlayer.sorties = sortie != "off"
	var close := OS.get_environment("ASCENDANT_CLOSE")  # 12-30: whether the computer finishes a win by land within reach (AIPlayer.closes_land): "1" or "0"
	if not close.is_empty():
		AIPlayer.closes_land = close != "0"
	var land_play := OS.get_environment("ASCENDANT_LANDPLAY")  # how the computer plays the race for land (AIPlayer.land_play)
	if not land_play.is_empty():
		AIPlayer.land_play = "" if land_play == "off" else land_play
	var result := {
		"seed": game_seed, "seats": seat_factions.duplicate(), "policies": policy_names.duplicate(),
		"turn_cap": turn_cap, "finished": false, "winner": "", "winner_seat": 0, "draw": false, "turns": 0, "battles": [],
		"captures": 0, "final_gold": {}, "mean_gold": {}, "provinces_held": {}, "orders": 0,
		"rejections": {}, "resolution_rejections": {}, "violations": [], "errors": [], "script_errors": [], "repro": {},
		"policy_stats": [], "first_battle_turn": 0, "quiet_streak": 0, "final_state": {},
		"builds": {}, "ruler": {"sacrifices": {}, "deaths": {}, "arrivals": {}},
		# M2-8: when each ruler died (and when its successor was due), arrived, and what was sacrificed.
		"ruler_log": {"deaths": [], "arrivals": [], "sacrifices": [], "mandates": {}}, "successors_due": 0,
		"replay": "", "paths": {},
		# M4-6: research forecast checks (band P8), and the record digest (band P7).
		"research": {"turn_checks": 0, "turn_mismatches": 0, "target_checks": 0, "target_mismatches": 0, "first": ""},
		# M4-6: recruit orders the session accepted in a game with paths, {faction id: {unit type id: n}}.
		"recruits": {},
		# M3c S-7 (#105): what happened at forts, in a game with sieges (see siege_log_new); {} without.
		"sieges": {},
		# M3c S-7: the turns with a duel, a battle between two real factions (not a Free Holds garrison), in order.
		"duels": [],
		# M5-11: a game with magic carries its log (MagicLog), a game with fog the snapshot probe's (FogProbe).
		"magic": {}, "fog": {},
		# CW-6 (#257): a game that seats a faction keeping a flame (the Candlewake) carries its Wick log (wick_log_new); {} without.
		"wick": {},
	}
	if seat_factions.size() != policy_names.size():
		_error(result, 0, "There are %d seats but %d policies." % [seat_factions.size(), policy_names.size()])
		return result
	var policies := []
	var rngs := []
	for i in seat_factions.size():
		var policy = Policies.make(str(policy_names[i]))
		if policy == null:
			_error(result, 0, "Seat %d has an unknown policy '%s'. Policies: %s." % [i + 1, policy_names[i], ", ".join(Policies.NAMES)])
			return result
		policies.append(policy)
		rngs.append(SeededRNG.new(policy_seed(game_seed, i)))
	var magic: bool = options.get("magic", false)
	var fog: bool = options.get("fog", false)
	var tithe_mode := str(options.get("tithe", ""))
	var paths: bool = options.get("paths", false) or magic  # magic needs paths (M5-5), and paths need rulers
	var forced_sides: Array = options.get("branches", [])
	for i in policies.size():
		policies[i].configure(game_seed, i, str(forced_sides[i]) if i < forced_sides.size() and forced_sides[i] != null else "")

	if leaders_on(options) or not _legacy_seats(seat_factions) or MapRegistry.resolve(str(options.get("map", ""))) != MapRegistry.DEFAULT:
		# CW-6 (#257): a game with the Candlewake is built the way GameScreen.starting_state builds it, through GameState.create;
		# the Crown and the Clans keep the legacy constructors below, byte for byte.
		var seated := _seated_start(game_seed, seat_factions, options, rngs, result)
		if seated == null:
			return result
		return _play_from(seated, game_seed, seat_factions, policy_names, policies, rngs, turn_cap, probe, options, result)
	var start := GameState.new(game_seed)
	if options.get("rulers", false) or paths:
		var forced: Array = options.get("builds", [])
		var builds := {}
		for i in seat_factions.size():
			var fid := str(seat_factions[i])
			var rolled := AIPlayer.choose_build(null, fid, rngs[i])  # the seat RNG's first draw, as in AISeat
			var pick = forced[i] if i < forced.size() else ""
			if (pick is String and pick.is_empty()) or pick == null:
				builds[fid] = rolled
				result.builds[fid] = str(rolled.get("preset", ""))
				continue
			var parsed := parse_build(pick, fid)  # a preset id or an explicit build (M2-8)
			if parsed.has("error"):
				_error(result, 0, "setup: seat %d: %s" % [i + 1, parsed.error])
				return result
			builds[fid] = {"preset": parsed.preset, "ruler": parsed.ruler, "mandates": parsed.mandates}
			result.builds[fid] = str(parsed.id)
		if not tithe_mode.is_empty():
			if not magic:
				_error(result, 0, "setup: Tithe of Blood needs a game with magic.")
				return result
			for fid in builds:
				if fid == "beasts":
					builds[fid] = tithe_build(builds[fid], tithe_mode)
		var build_errors := []
		if magic:
			start = GameState.with_magic(game_seed, builds, build_errors)
		else:
			start = GameState.with_paths(game_seed, builds, build_errors) if paths else GameState.with_rulers(game_seed, builds, build_errors)
		if start == null:
			for e in build_errors:
				_error(result, 0, "setup: %s" % e)
			return result
	if options.get("sieges", false):
		var siege_errors := []
		if not start.setup_sieges(siege_errors):  # M3c S-7 (#105): forts and sieges, before turn 1, as GameScreen does
			for e in siege_errors:
				_error(result, 0, "setup: %s" % e)
			return result
	if options.get("officers", OS.get_environment("ASCENDANT_OFFICERS") == "1"):
		start.casters = start.magic and bool(options.get("casters", OS.get_environment("ASCENDANT_CASTERS") == "1"))  # 12-23
		OfficerRules.setup(start)  # 12-22: hired commanders, by the option or the bench's environment
		start.led_march = bool(options.get("led_march", OS.get_environment("ASCENDANT_LEDMARCH") == "1"))  # 12-30: units march only when led
	if options.get("independents", false):
		var ind_errors := []
		if not start.setup_independents(ind_errors, str(options.get("neutrals", OS.get_environment("ASCENDANT_NEUTRALS")))):  # IND-1 (#142): Free Holds garrisons in every neutral province; 12-22: the set of neutrals
			for e in ind_errors:
				_error(result, 0, "setup: %s" % e)
			return result
	if fog:
		var fog_errors := []
		if not start.setup_fog(fog_errors):  # M5-1: a lens, not a rule: the game resolves as it does without it
			for e in fog_errors:
				_error(result, 0, "setup: %s" % e)
			return result
	var pace_id := str(options.get("pace", OS.get_environment("ASCENDANT_PACE")))  # 12-22: as _seated_start; unset, Quick
	if not pace_id.is_empty():
		if not PaceData.exists(pace_id):
			_error(result, 0, "setup: There is no pace called '%s' in this version of the game." % pace_id)
			return result
		start.pace = "" if pace_id == PaceData.QUICK else pace_id
	if defense_on(options):
		DefenseRules.setup(start)  # 12-22: province defense, as GameState.create sets it up last
		start.defense_delay = OS.get_environment("ASCENDANT_DEFENSE_DELAY") == "1"
		start.defense_strong = OS.get_environment("ASCENDANT_DEFENSE_STRONG") == "1"
	start.oath_track = tracks_on(options) and start.paths  # 12-23: Research: Two tracks
	start.deep_research = (deep_on(options) or start.oath_track) and start.paths  # 12-22: Research: Deep, as GameState.create sets it
	return _play_from(start, game_seed, seat_factions, policy_names, policies, rngs, turn_cap, probe, options, result)


## The Crown and the Clans, in either order: the pair the legacy constructors build (FactionData.LEGACY_PAIR).
static func _legacy_seats(seat_factions: Array) -> bool:
	var a := seat_factions.map(func(fid): return str(fid))
	a.sort()
	var b := FactionData.LEGACY_PAIR.duplicate()
	b.sort()
	return a == b


## CW-6 (#257): the starting state of a game that seats a faction other than the Crown and the Clans (the Candlewake), as
## GameScreen.starting_state builds it: GameState.create with the systems `options` asks for and each seat's build rolled with
## AIPlayer.choose_build, the first draw of its policy RNG (as AISeat rolls it), or forced by "builds". null, with the reasons
## filed in `result`, when the game can't be built (a faction that can't play a system yet says so).
## 12-22: whether a game plays province defense (DefenseRules): `options` {"defense": bool}, else ASCENDANT_DEFENSE=1. Off when
## neither says so, whatever the game's own default is, so every recorded game and fixture replays as it was recorded.
## 12-22: whether a game plays Research: Deep (DeepResearch): `options` {"deep_research": bool}, else ASCENDANT_RESEARCH=deep.
## 12-23: whether a game plays Research: Two tracks: `options` {"oath_track": bool}, else ASCENDANT_RESEARCH=tracks.
static func tracks_on(options: Dictionary) -> bool:
	return true if options.get("oath_track", OS.get_environment("ASCENDANT_RESEARCH") == "tracks") else false


## 12-31: whether a game plays named leaders (LeaderRules): `options` {"leaders": bool}, else ASCENDANT_LEADERS=1.
static func leaders_on(options: Dictionary) -> bool:
	return true if options.get("leaders", OS.get_environment("ASCENDANT_LEADERS") == "1") else false


static func deep_on(options: Dictionary) -> bool:
	return true if options.get("deep_research", OS.get_environment("ASCENDANT_RESEARCH") == "deep") else false


static func defense_on(options: Dictionary) -> bool:
	return true if options.get("defense", OS.get_environment("ASCENDANT_DEFENSE") == "1") else false


static func _seated_start(game_seed: int, seat_factions: Array, options: Dictionary, rngs: Array, result: Dictionary) -> GameState:
	var magic: bool = options.get("magic", false)
	var paths: bool = options.get("paths", false) or magic
	var rulers: bool = options.get("rulers", false) or paths
	var flags := {"rulers": rulers, "paths": paths, "magic": magic, "sieges": options.get("sieges", false),
		"independents": options.get("independents", false), "fog": options.get("fog", false), "land_win": options.get("land_win", false),
		"defense": defense_on(options), "defense_delay": defense_on(options) and OS.get_environment("ASCENDANT_DEFENSE_DELAY") == "1",
		"defense_strong": defense_on(options) and OS.get_environment("ASCENDANT_DEFENSE_STRONG") == "1",  # 12-22: province defense, by the environment as the land win is
		"ending": str(options.get("ending", OS.get_environment("ASCENDANT_ENDING"))),  # 12-23: how it ends (RiteData.ENDINGS)
		"neutrals": str(options.get("neutrals", OS.get_environment("ASCENDANT_NEUTRALS"))),  # 12-22: the bench plays a set of neutrals by the environment
		"deep_research": deep_on(options),  # 12-22: Research: Deep, by the environment too
		"oath_track": tracks_on(options),  # 12-23: Research: Two tracks
		"harvest": str(options.get("harvest", OS.get_environment("ASCENDANT_HARVEST"))),  # 12-22: the bench plays a harvest design by the environment
		"officers": options.get("officers", OS.get_environment("ASCENDANT_OFFICERS") == "1"),  # 12-22: and hired commanders (OfficerRules)
		"casters": options.get("casters", OS.get_environment("ASCENDANT_CASTERS") == "1"),  # 12-23: caster commanders
		"led_march": options.get("led_march", OS.get_environment("ASCENDANT_LEDMARCH") == "1"),  # 12-30: units march only when led (counts only with hired commanders)
		"leaders": leaders_on(options),  # 12-31: named leaders
		"pace": str(options.get("pace", OS.get_environment("ASCENDANT_PACE")))}  # 12-22: and a pace; unset, Quick
	if not str(options.get("tithe", "")).is_empty():
		_error(result, 0, "setup: Tithe of Blood is for the Thornmane Clans' builds in a Crown–Clans game.")
		return null
	var builds := {}
	if rulers:
		var forced: Array = options.get("builds", [])
		for i in seat_factions.size():
			var fid := str(seat_factions[i])
			var rolled := AIPlayer.choose_build(null, fid, rngs[i], seat_factions.size(), leaders_on(options))  # the seat RNG's first draw, as in AISeat
			var pick = forced[i] if i < forced.size() else ""
			if (pick is String and pick.is_empty()) or pick == null:
				builds[fid] = rolled
				result.builds[fid] = str(rolled.get("preset", ""))
				continue
			var parsed := parse_build(pick, fid, leaders_on(options))
			if parsed.has("error"):
				_error(result, 0, "setup: seat %d: %s" % [i + 1, parsed.error])
				return null
			builds[fid] = {"preset": parsed.preset, "ruler": parsed.ruler, "mandates": parsed.mandates}
			result.builds[fid] = str(parsed.id)
	var errors := []
	var start := GameState.create(game_seed, seat_factions, flags, builds, errors, str(options.get("map", "")))  # Maps: --map
	if start == null:
		for e in errors:
			_error(result, 0, "setup: %s" % e)
	return start


## Plays the game from `start` to its end or the turn cap (play_game's loop): see play_game.
static func _play_from(start: GameState, game_seed: int, seat_factions: Array, policy_names: Array, policies: Array, rngs: Array,
		turn_cap: int, probe: Callable, options: Dictionary, result: Dictionary) -> Dictionary:
	# 12-23: the bench plays a new game's mending (MendData.default_rules) when every system is on, unless ASCENDANT_HEALING or "healing" says
	# otherwise ("off", "rest", "rest+hunt"...).
	var mending := str(options.get("healing", OS.get_environment("ASCENDANT_HEALING")))
	if not start.set_healing(MendData.default_rules() if mending.is_empty() and options.get("independents", false) and options.get("magic", false) else mending):
		_error(result, 0, "setup: no healing rule '%s'." % mending)
		return result
	var army_costs := str(options.get("upkeep", OS.get_environment("ASCENDANT_UPKEEP")))  # as "healing": UpkeepRules.DEFAULT with every system on, or a rule, or "off"
	if not start.set_upkeep(UpkeepRules.DEFAULT if army_costs.is_empty() and options.get("independents", false) and options.get("magic", false) else army_costs):
		_error(result, 0, "setup: no upkeep rule '%s'." % army_costs)
		return result
	if not start.set_livelihoods(str(options.get("livelihoods", OS.get_environment("ASCENDANT_LIVELIHOODS")))):  # 12-30: "on", a rule, or none
		_error(result, 0, "setup: no livelihood rule.")
		return result
	var ahead := str(options.get("head_start", ""))  # 12-23, the snowball: this faction begins with "head_gold" more, standing in for a better player
	if not ahead.is_empty():
		start.find_faction(ahead).gold += int(options.get("head_gold", 0))
	var sieges: bool = options.get("sieges", false)
	var siege_log := siege_log_new()
	var magic: bool = options.get("magic", false)
	var fog: bool = options.get("fog", false)
	var paths: bool = options.get("paths", false) or magic
	var forced_sides: Array = options.get("branches", [])
	var wick := wick_log_new(start)  # CW-6 (#257): the Candlewake's flames; {} in a game where no seated faction keeps one
	var session := GameSession.new(start, seat_factions, game_seed, AutoBattleResolver.new())
	for e in session.setup_errors():
		_error(result, 0, "setup: %s" % e)
	if session.phase() == GameSession.Phase.INVALID:
		return result
	if magic:
		result.magic = MagicLog.new_log()
	if fog:
		result.fog = FogProbe.new_log()
	var probe_fog: bool = fog and options.get("fog_probe", true)

	var gold_sum := {}
	var quiet := 0
	var prev := session.state()
	var pending_research := {}  # M4-6: faction id -> the target being tracked since the turn it was set
	while not session.is_over() and session.turns_played() < turn_cap:
		var turn := session.turn_number()
		var played_before := session.turns_played()
		var forecasts := {}  # M4-6: faction id -> Forecast.research for the orders it queued this turn
		var queued := []  # M3c S-7: [{"faction", "order"}] every order the session accepted this turn, for the siege log
		var turn_start := session.state()  # the state the turn's orders were given against
		var ritual_forecasts := []  # M5-11: the forecasts of the rituals queued this turn (MagicLog.forecast_orders)
		if probe_fog and FogProbe.due(turn):
			FogProbe.check(session, seat_factions, game_seed, policy_names, forced_sides, rngs, turn, result.fog)
		for seat in seat_factions.size():
			var fid := str(seat_factions[seat])
			if session.is_out(fid):
				continue  # three seats: a faction that is out gives no more orders (EliminationRules)
			if session.phase() == GameSession.Phase.HANDOFF:
				var why := session.acknowledge_handoff()
				if not why.is_empty():
					_error(result, turn, "acknowledge_handoff for seat %d: %s" % [seat + 1, why])
			if session.current_player() != fid:
				_error(result, turn, "Seat %d should be ordering as %s, but the session says it is %s's turn." % [
					seat + 1, fid, session.current_player()])
			# M5-1: in a fog game the seat is handed its view, as AISeat hands it to the computer; the true state stays here
			var view := session.state_for(fid)
			var orders: Array = policies[seat].orders(view, fid, rngs[seat])
			var on_plan: Callable = options.get("on_plan", Callable())
			if on_plan.is_valid():
				on_plan.call(turn, fid, view, session.state(), orders, policies[seat])  # a diagnostic's look at each plan; nothing changes
			var accepted := _queue(session, view, fid, orders, result)
			if not wick.is_empty():
				log_wick_recruits(wick, view, fid, accepted)  # cwbal: W3 and W6's total force
			if sieges:
				for o in accepted:
					queued.append({"faction": fid, "order": o})
			if magic:
				var sight := FogRules.sight(session.state(), fid) if fog and accepted.any(func(o): return o is CastOrder) else {}
				ritual_forecasts.append_array(MagicLog.forecast_orders(view, fid, accepted, sight))
			if paths:
				forecasts[fid] = Forecast.research(view, fid, accepted)
				for o in accepted:
					if o is RecruitOrder:
						if not result.recruits.has(fid):
							result.recruits[fid] = {}
						_bump(result.recruits[fid], o.unit_type_id)
			var ended := session.end_turn()
			if not ended.is_empty():
				_error(result, turn, "end_turn for seat %d: %s" % [seat + 1, ended])
		if session.turns_played() != played_before + 1:
			_error(result, turn, "The turn did not resolve after every seat ended its turn.")
			break
		var state := session.state()
		var events: Array = session.turn_report().get("events", [])
		for e in events:  # 12-22 (NeutralRules): each prize province taken, and the garrisons that mended
			if str(e.get("type", "")) == NeutralRules.PRIZE_TAKEN:
				result["prizes"] = result.get("prizes", []) + [{"turn": turn, "faction": str(e.factions[0]), "province": str(e.provinces[0]),
					"first": bool(e.numbers.first), "guard": bool(e.numbers.guard), "site": str(e.numbers.get("landmark", e.numbers.get("prize", "")))}]
			elif str(e.get("type", "")) == NeutralRules.MENDED:
				result["mended"] = int(result.get("mended", 0)) + 1
			elif str(e.get("type", "")) == NeutralRules.HOST_BROKEN:  # 12-23: who broke which strong host, and when
				result["hosts"] = result.get("hosts", []) + [{"turn": turn, "faction": str(e.factions[0]), "province": str(e.provinces[0]), "host": str(e.numbers.host)}]
		if (turn == 10 or turn == 20) and NeutralRules.in_play(state):  # 12-23: what each faction's prizes and landmarks pay it a turn, at turns 10 and 20
			var held := {}
			for p in state.provinces:
				var pay := NeutralRules.pays(state, p)
				if not pay.is_empty() and state.find_faction(p.owner) != null and not IndependentData.is_independent(p.owner):
					var row: Array = held.get(p.owner, [0, 0, []])
					held[p.owner] = [int(row[0]) + int(pay.gold), int(row[1]) + int(pay.research), row[2] + [p.landmark if not p.landmark.is_empty() else p.prize]]
			var sites: Dictionary = result.get("sites", {})
			sites[str(turn)] = held
			result["sites"] = sites
		var on_turn: Callable = options.get("on_turn", Callable())
		if on_turn.is_valid():
			on_turn.call(turn, turn_start, state, events)  # a diagnostic's look at the resolved turn (watch.gd, game_story.gd); nothing changes
		var found := check_invariants(prev, state, events)
		if magic:
			found.append_array(MagicLog.hp_ledger(prev, state, events, result.magic.hp))
			MagicLog.record_turn(result.magic, turn, events)
			MagicLog.check_forecasts(result.magic, ritual_forecasts, events, turn)
		if paths:
			check_research(prev, state, turn, forecasts, pending_research, result.research)
		if sieges:
			log_sieges(siege_log, turn_start, state, events, queued, turn)
		if not wick.is_empty():
			log_wick(wick, turn_start, state, events)
		for v in found:
			result.violations.append({"seed": game_seed, "turn": turn, "check": v.check, "detail": v.detail})
		var logged: Array = Array(probe.call()) if probe.is_valid() else []
		for text in logged:
			result.script_errors.append({"seed": game_seed, "turn": turn, "detail": str(text)})
		if result.repro.is_empty() and not (found.is_empty() and logged.is_empty()):
			var what: String = str(logged[0]) if not logged.is_empty() else "%s: %s" % [found[0].check, found[0].detail]
			result.repro = {"seed": game_seed, "turn": turn, "what": what,
				"orders": session.history().back().get("orders", {})}
		var fought := false
		for e in events:
			var type := str(e.get("type", ""))
			if BATTLE_TYPES.has(type):
				fought = true
				result.battles.append(_battle_record(turn, e))
				var real := 0  # M3c S-7: a duel is a battle with two real factions in it, not a Free Holds garrison
				for fid in e.get("factions", []):
					real += 0 if IndependentData.is_independent(str(fid)) else 1
				if real >= 2 and not result.duels.has(turn):
					result.duels.append(turn)
				if seat_factions.size() >= 3:
					_tally_pairs(result, turn, e)
			elif type == "captured":
				result.captures += 1
			elif type == "order_rejected":
				_bump(result.resolution_rejections, str(e.get("cause", "unknown")))
			elif type == "sacrificed" or type == "ruler_died" or type == "ruler_arrived":
				var bucket: Dictionary = result.ruler[{"sacrificed": "sacrifices", "ruler_died": "deaths", "ruler_arrived": "arrivals"}[type]]
				for fid in e.get("factions", []):
					_bump(bucket, str(fid))
					if type == "ruler_died":
						var dead := state.find_faction(str(fid))
						result.ruler_log.deaths.append({"faction": str(fid), "turn": turn,
							"due": dead.successor_turn if dead != null else 0})
					elif type == "ruler_arrived":
						result.ruler_log.arrivals.append({"faction": str(fid), "turn": turn})
		if seat_factions.size() >= 3:
			_log_capital_falls(result, prev, state, turn)  # capital cover: who lost a capital to a smaller army than it had elsewhere
		if fought and result.first_battle_turn == 0:
			result.first_battle_turn = turn
		quiet = 0 if fought else quiet + 1
		result.quiet_streak = maxi(result.quiet_streak, quiet)
		for f in state.factions:
			gold_sum[f.id] = int(gold_sum.get(f.id, 0)) + f.gold
		prev = state

	var final_state := session.state()
	result.turns = session.turns_played()
	result.finished = session.is_over()
	if result.finished:
		var v := session.victory()
		result.winner = str(v.get("winner", ""))
		result.draw = bool(v.get("draw", false))
		result["by_land"] = bool(v.get("land", false))
		result["by_rite"] = bool(v.get("rite", false))  # 12-23: the Ascension
		result.winner_seat = seat_factions.find(result.winner) + 1
	result["fallen_order"] = session.fallen_order()  # three seats: who went out when ([] in a two-seat game)
	for f in final_state.factions:
		result.final_gold[f.id] = f.gold
		result.mean_gold[f.id] = float(gold_sum.get(f.id, 0)) / maxi(1, result.turns)
		var held := 0
		for p in final_state.provinces:
			if p.owner == f.id:
				held += 1
		result.provinces_held[f.id] = held
	for p in policies:
		result.policy_stats.append(p.stats.duplicate())
	result.final_state = final_state.to_dict()
	if sieges:
		result.sieges = siege_log_done(siege_log, final_state, result)
	result.wick = wick
	_log_rulers(result, final_state)
	_log_paths(result, final_state)
	if magic:
		MagicLog.finish(result.magic, final_state)
	if options.get("replay_check", false):
		result.replay = replay_check(session)
	if options.get("record_digest", false):
		result["record_md5"] = JSON.stringify(session.record()).md5_text()
	if options.get("keep_record", false):
		result["record"] = session.record()  # newcomer round 4 (tools/autoplay/doom_check.gd --save-dir): replayable with replay_save.gd
	return result


## M4-6 (band P8, design/M4_ASCENSION.md §2.3 "forecast equals result"): checks this turn's research
## forecasts (`forecasts`: faction id -> Forecast.research made from the start-of-turn state with the orders
## that faction queued) against `state`, the state after the turn. Only factions whose provinces didn't change
## hands this turn are checked, because their research rate held. Per turn: the forecast said whether the
## target is done at the end of this turn, and the pool after it (pool + rate, less the cost if done).
## Per target: one whose faction's provinces held from the turn it was set until it was done must be done on
## the forecast's done_turn. `pending` carries each faction's tracked target from turn to turn; `out` is a
## result's "research" counters.
static func check_research(prev: GameState, state: GameState, turn: int, forecasts: Dictionary, pending: Dictionary, out: Dictionary) -> void:
	var ids: Array = forecasts.keys()
	ids.sort()
	for fid in ids:
		var fc: Dictionary = forecasts[fid]
		var target := String(fc.get("target", ""))
		var steady := _owned(prev, fid) == _owned(state, fid)
		if target.is_empty() or not bool(fc.get("ok", false)) or int(fc.get("eta", 0)) < 1:
			pending.erase(fid)
			continue
		var p: Dictionary = pending.get(fid, {})
		if p.is_empty() or String(p.target) != target:
			p = {"target": target, "done_turn": int(fc.done_turn), "set_turn": turn, "steady": true}
			pending[fid] = p
		if not steady:
			p.steady = false
		var done_at := AscensionRules.researched_turn(state, fid, target)
		if steady:
			out.turn_checks += 1
			var expect_done := int(fc.eta) == 1
			var pool_after := int(fc.pool) + int(fc.rate) - (int(fc.cost) if expect_done else 0)
			var pool_now := AscensionRules.research_points(state, fid)
			if expect_done != (done_at == turn) or pool_now != pool_after:
				out.turn_mismatches += 1
				if String(out.first).is_empty():
					out.first = "turn %d, %s: the forecast said %s would %sbe done with %d research left, but it was %sdone with %d." % [turn, fid,
						target, "" if expect_done else "not ", pool_after, "" if done_at == turn else "not ", pool_now]
		if done_at > 0:
			if bool(p.steady):
				out.target_checks += 1
				if done_at != int(p.done_turn):
					out.target_mismatches += 1
					if String(out.first).is_empty():
						out.first = "%s: %s was set on turn %d with done_turn %d, and done on turn %d with no province changing hands." % [fid,
							target, int(p.set_turn), int(p.done_turn), done_at]
			pending.erase(fid)


## The ids of the provinces `faction_id` owns, sorted ([] for a null state).
static func _owned(state: GameState, faction_id: String) -> Array:
	var out := []
	if state == null:
		return out
	for p in state.provinces:
		if p.owner == faction_id:
			out.append(p.id)
	out.sort()
	return out


## M2-8: the sacrifices and mandates of every faction with a ruler, and how many successors fell due
## while the game ran: a ruler that died with its successor due at the end of turn T counts when the game
## went past turn T, or ended on turn T with the faction still holding its capital (succession waits for
## the capital, M2_RULER.md §5.2). Every one of them must have arrived (band D).
static func _log_rulers(result: Dictionary, final_state: GameState) -> void:
	for f in final_state.factions:
		if not f.has_ruler():
			continue
		result.ruler_log.mandates[f.id] = f.mandates.duplicate()
		for sac in f.sacrifices:
			result.ruler_log.sacrifices.append({"faction": f.id, "mandate": str(sac.get("mandate", "")), "turn": int(sac.get("turn", 0))})
	var due := 0
	for d in result.ruler_log.deaths:
		var t := int(d.due)
		if t <= 0 or t > final_state.current_turn:
			continue
		if t < final_state.current_turn or RulerRules.holds_capital(final_state, str(d.faction)):
			due += 1
	result.successors_due = due


## M4-5: each faction's path at the end of a game with paths: {"branch" (the side it swore, or ""),
## "oath_turn" and "transform_turn" (the turn at whose end each was done, 0 if never), "nodes" (ids in the
## order done) and "ordinary_before_oath" (rush or round out)}.
static func _log_paths(result: Dictionary, final_state: GameState) -> void:
	if not AscensionRules.has_paths(final_state):
		return
	for f in final_state.factions:
		var side := AscensionRules.branch(final_state, f.id)
		var oath := String(AscensionRules.branch_data(side).get("oath", ""))
		var oath_turn := AscensionRules.researched_turn(final_state, f.id, oath) if not oath.is_empty() else 0
		var trans := AscensionRules.transformation(final_state, f.id)
		var before := 0
		for nid in AscensionRules.researched(final_state, f.id):
			if AscensionRules.is_ordinary(nid) and (oath_turn == 0 or AscensionRules.researched_turn(final_state, f.id, nid) < oath_turn):
				before += 1
		result.paths[f.id] = {"branch": side, "oath_turn": oath_turn,
			"transform_turn": AscensionRules.researched_turn(final_state, f.id, trans) if not trans.is_empty() else 0,
			"nodes": AscensionRules.researched(final_state, f.id), "ordinary_before_oath": before}


## Replays the session's record after a JSON round trip (GameSession.replay, which never runs the AI)
## and compares the final state with the one the game reached: "identical", or "differs: <why>".
static func replay_check(session: GameSession) -> String:
	var text := JSON.stringify(session.record())
	var rec = JSON.parse_string(text)
	if not (rec is Dictionary):
		return "differs: the game record did not survive a JSON round trip"
	var replayed := GameSession.replay(rec, AutoBattleResolver.new())
	if replayed.state == null:
		return "differs: the replay failed (%s)" % " ".join(replayed.errors)
	var a := JSON.stringify(session.state().to_dict())
	var b := JSON.stringify(replayed.state.to_dict())
	if a == b:
		return "identical"
	return "differs: the replayed final state is not the one the game reached (%d vs %d characters)" % [b.length(), a.length()]


## What each Clans preset keeps beside the new mandate in a Tithe pair (band G9). Tithe of Blood costs 3 of the 10 power and the
## presets spend 0, 5 and 10, so Blood of the Fang and Clan Moot cannot keep what they have; and a ruler left with LOW_KEPT
## power or less is played at home (AIPlayer.preset_for), which is another game than the preset's. So each keeps the mandate that
## suits Tithe and leaves its ruler at least TITHE_MIN_KEPT power: Clan Moot its Blood Frenzy (blood given is wounds taken, and
## wounds are what Frenzy feeds on), Blood of the Fang its Iron Discipline. Beast-God Unbound spends nothing, so it keeps nothing.
const TITHE_KEEPS := {"beast_god_unbound": [], "clan_moot": ["blood_frenzy"], "blood_of_the_fang": ["iron_discipline"]}
const TITHE_MIN_KEPT := 3

## The Thornmane Clans build `build` ({"preset", "ruler", "mandates"}) with Tithe of Blood (`mode` "tithe" or "bleed") or
## the test-only mandate of the same price (`mode` "null"), for a Tithe pair (band G9). Both cost the same power, so a pair's two
## builds keep the same power. A preset keeps what TITHE_KEEPS says; any other build loses its last mandates until its ruler
## would keep TITHE_MIN_KEPT power with the new one. The preset name stays, so reports still group the games by the preset
## they began as.
static func tithe_build(build: Dictionary, mode: String) -> Dictionary:
	var extra := NULL_MANDATE if mode == "null" else MagicRules.TITHE_OF_BLOOD
	var mandates: Array = build.get("mandates", []).duplicate()
	var cost := RulerRules.mandate_cost(extra)
	if TITHE_KEEPS.has(str(build.get("preset", ""))):
		mandates = TITHE_KEEPS[str(build.preset)].duplicate()
	while not mandates.is_empty() and RulerRules.kept_after({"ruler": build.ruler, "mandates": mandates}) < cost + TITHE_MIN_KEPT:
		mandates.pop_back()
	mandates.append(extra)
	return {"preset": build.get("preset", ""), "ruler": build.ruler, "mandates": mandates}


## A seat's build from an autoplay --builds value or a matrix cell (M2-8): a preset id from
## data/build_presets.gd ("iron_crown"), an explicit build "RULER" or "RULER+MANDATE+MANDATE"
## ("ever_regent" keeps all 10 power; "fang_chieftain+iron_discipline+blood_frenzy+sworn_vassals"), or a
## build Dictionary {"ruler", "mandates"}. Returns {"id", "preset", "ruler", "mandates"} ("id" names the
## build in reports: the preset id, or the explicit text) or {"error": plain-language reason}.
static func parse_build(arg, faction_id: String, leaders: bool = false) -> Dictionary:
	var build := {}
	var id := ""
	if arg is Dictionary:
		build = RulerRules.normalize_build(arg, leaders)
		id = "+".join([build.ruler] + build.mandates)
	else:
		var text := str(arg).strip_edges()
		var preset := RulerRules.preset_build(text, leaders)
		if not preset.is_empty():
			build = preset
			id = text
		else:
			var parts := Array(text.split("+", false)).map(func(p): return str(p).strip_edges())
			if parts.is_empty() or RulerRules.ruler_data(str(parts[0])).is_empty():
				var presets := RulerRules.presets_for(faction_id).map(func(p): return str(p.id))
				return {"error": "'%s' is neither a preset (%s) nor a ruler id followed by mandate ids, like %s+royal_armories." % [
					text, ", ".join(presets), RulerRules.rulers_for(faction_id)[0] if not RulerRules.rulers_for(faction_id).is_empty() else "ruler"]}
			build = {"preset": "", "ruler": str(parts[0]), "mandates": parts.slice(1)}
			id = "+".join(parts)
	var errors := RulerRules.build_errors(faction_id, build, leaders)
	if not errors.is_empty():
		return {"error": " ".join(errors)}
	return {"id": id, "preset": str(build.get("preset", "")), "ruler": str(build.ruler), "mandates": build.mandates.duplicate()}


## Problems with the state after a turn, as [{"check", "detail"}]. Empty when everything holds.
## `prev` is the state the turn started from (or null), `events` the turn report's events.
## Checks: GameState.validate(); gold >= 0; every army is in a known province, belongs to a known faction
## and has a unit, a commander or a ruler; every unit (and ruler) has 1..max hp and its army's owner; every
## province owner is a known faction or neutral; no province holds armies of two factions; a province held
## by one faction's armies belongs to that faction; armies a battle destroyed are gone; event types and
## phases are known; battle reports have a known end, 1..ROUND_CAP rounds and no negative hp; the turn
## counter went up by one; gold = gold before - recruits paid + income. With rulers, _check_rulers too.
## With paths (M4-2): research events are known, gold also counts Raiding Parties' raided gold (Blood Levy's
## lower prices are already in the recruited costs) and Red Harvest's gold, paid to a battle's winner (M4-3,
## the battle event's numbers.red_harvest), and _check_terrain: terrain changes only by the Wild Spreads.
## With sieges (M3c S-1a): two factions may share a province only in a siege, phases follow GameSession.report_phases,
## gold also counts Fortify spending (construction_started's cost), and _check_sieges.
static func check_invariants(prev: GameState, state: GameState, events: Array) -> Array:
	var out := []
	if state == null:
		out.append({"check": "state_missing", "detail": "The session returned no state."})
		return out
	var errors := []
	if not state.validate(errors):
		for e in errors:
			out.append({"check": "validate", "detail": str(e)})
	var faction_ids := {}
	for f in state.factions:
		faction_ids[f.id] = true
		if f.gold < 0:
			out.append({"check": "gold_negative", "detail": "%s has %d gold." % [f.id, f.gold]})
	var provinces := {}
	for p in state.provinces:
		provinces[p.id] = p
		if not p.owner.is_empty() and not faction_ids.has(p.owner):
			out.append({"check": "owner_unknown", "detail": "%s is owned by unknown faction '%s'." % [p.id, p.owner]})
	var owners_at := {}
	for a in state.armies:
		if not provinces.has(a.location):
			out.append({"check": "army_location_unknown", "detail": "Army %s is at unknown province '%s'." % [a.id, a.location]})
		if not faction_ids.has(a.owner) and not (state.independents and a.owner == IndependentData.FACTION_ID):
			out.append({"check": "army_owner_unknown", "detail": "Army %s belongs to unknown faction '%s'." % [a.id, a.owner]})
		if a.units.is_empty() and a.commander == null and a.ruler == null:  # a ruler's army holds only its ruler
			out.append({"check": "army_empty", "detail": "Army %s at %s has no units and no commander." % [a.id, a.location]})
		var members: Array = a.units.duplicate()
		if a.commander != null:
			members.append(a.commander)
		if a.ruler != null:
			members.append(a.ruler)
		for u in members:
			if u.current_hp <= 0:
				out.append({"check": "unit_hp_not_positive", "detail": "A %s in army %s has %d hp." % [u.type.id, a.id, u.current_hp]})
			elif u.current_hp > RulerRules.unit_max_hp(state, u):  # its type's hp, plus Veteran Levies (M2)
				out.append({"check": "unit_hp_above_max", "detail": "A %s in army %s has %d of %d hp." % [u.type.id, a.id, u.current_hp, RulerRules.unit_max_hp(state, u)]})
			if u.owner != a.owner:
				out.append({"check": "unit_owner_mismatch", "detail": "A %s owned by %s is in army %s of %s." % [u.type.id, u.owner, a.id, a.owner]})
		if not owners_at.has(a.location):
			owners_at[a.location] = {}
		owners_at[a.location][a.owner] = true
	var freed := {}  # three seats: provinces left empty by a faction that went out this turn, after the capture phase
	for e in events:
		if str(e.get("type", "")) == EliminationRules.EVENT:
			for pid in e.get("provinces", []):
				freed[str(pid)] = true
		elif str(e.get("type", "")) == "summon_faded" and bool(Dictionary(e.get("numbers", {})).get("removed", false)):
			# A fort whose last garrison was a summoned army that faded after the capture phase: its besiegers take it next turn
			# (MagicRules._end_stale_siege).
			for pid in e.get("provinces", []):
				var fort: Province = provinces.get(str(pid))
				if fort != null and fort.fort_level > 0 and e.get("factions", []).has(fort.owner):
					freed[str(pid)] = true
	var occupied: Array = owners_at.keys()
	occupied.sort()
	for pid in occupied:
		var owners: Array = owners_at[pid].keys()
		owners.sort()
		if owners.size() > 1:
			var p: Province = provinces.get(pid)
			var siege: bool = state.sieges and p != null and p.fort_level > 0 and p.siege_since > 0 and owners.size() >= 2 \
				and owners.has(p.owner)  # three seats: two rivals may besiege one fort together
			if not siege:  # M3c: a garrison and its besiegers share their fort's province
				out.append({"check": "hostile_armies_share_province", "detail": "%s holds armies of %s after the turn." % [pid, ", ".join(owners)]})
		elif provinces.has(pid) and provinces[pid].owner != owners[0] \
				and not (owners[0] == IndependentData.FACTION_ID and provinces[pid].owner.is_empty()) \
				and not freed.has(pid) \
				and DefenseRules.contester(state, provinces[pid]) != owners[0]:  # IND-1: a garrison holds a neutral province; three seats: land freed at the turn's very end; the delay design: contested, not yet taken
			out.append({"check": "occupied_not_captured", "detail": "%s holds only %s armies but belongs to '%s'." % [pid, owners[0], provinces[pid].owner]})
	var spent := {}
	var income := {}
	var raided := {}
	var harvested := {}  # M4-3: Red Harvest's gold, paid to the winner in the battles phase
	for e in events:
		var type := str(e.get("type", ""))
		if not EVENT_TYPES.has(type) and not RULER_EVENT_TYPES.has(type) and not (state.paths and PATH_EVENT_TYPES.has(type)) \
				and not (state.sieges and SIEGE_EVENT_TYPES.has(type)) and not (state.magic and MAGIC_EVENT_TYPES.has(type)) \
				and not (WickRules.in_play(state) and WickRules.EVENT_TYPES.has(type)) \
				and not (MarkRules.in_play(state) and MarkRules.EVENT_TYPES.has(type)) \
				and not (DeadRules.on(state) and DeadRules.EVENT_TYPES.has(type)) \
				and not (MendRules.on(state) and type == "mended") \
				and not (OfficerRules.in_play(state) and OfficerRules.EVENT_TYPES.has(type)) \
				and not (EliminationRules.in_play(state) and type == EliminationRules.EVENT) \
				and not (RiteRules.in_play(state) and RiteRules.EVENT_TYPES.has(type)) \
				and not (LandWin.in_play(state) and LandWin.EVENT_TYPES.has(type)) \
				and not (DefenseRules.in_play(state) and (type == "defense_raised" or type == "province_contested")) \
				and not (NeutralRules.in_play(state) and NeutralRules.EVENT_TYPES.has(type)) \
				and not (WaxRules.on(state) and WaxRules.EVENT_TYPES.has(type)) \
				and not MusterRules.EVENT_TYPES.has(type):  # CW-6: the Candlewake's Wick and Wake; three seats; cwhost: its computer merges armies (ARM-1)
			out.append({"check": "event_type_unknown", "detail": "The turn report has an event of unexpected type '%s'." % type})
		var phases: Array = GameSession.report_phases(state)
		if not phases.has(str(e.get("phase", ""))):
			out.append({"check": "event_phase_unknown", "detail": "A %s event has unexpected phase '%s'." % [type, e.get("phase", "")]})
		var numbers: Dictionary = e.get("numbers", {})
		var fids: Array = e.get("factions", [])
		if BATTLE_TYPES.has(type):
			for id in numbers.get("destroyed", []):
				if state.find_army(str(id)) != null:
					out.append({"check": "destroyed_army_present", "detail": "Army %s was destroyed in a battle but is still on the map." % id})
			out.append_array(_check_battle_report(numbers.get("report", {})))
			if state.sieges:  # M3c band S9: no battle side without a fighter (an engine never fights)
				for side in numbers.get("report", {}).get("sides", []):
					if int(side.get("fighters_start", 0)) < 1:
						out.append({"check": "battle_side_without_fighter", "detail": "%s had no fighter in a battle at %s." % [
							side.get("faction", "?"), ", ".join(e.get("provinces", []))]})
			if numbers.has("red_harvest"):
				var winner := str(numbers.get("winner", ""))
				harvested[winner] = int(harvested.get(winner, 0)) + int(numbers.red_harvest)
			if numbers.has("spoils"):  # 12-30 (LivelihoodRules)
				var taker := str(numbers.get("winner", ""))
				harvested[taker] = int(harvested.get(taker, 0)) + int(numbers.spoils)
			if numbers.has("red_raid"):  # 12-31 (LeaderRules)
				var raider := str(numbers.get("winner", ""))
				harvested[raider] = int(harvested.get(raider, 0)) + int(numbers.red_raid)
		elif (type == "recruited" or type == "construction_started" or type == "defense_raised") and not fids.is_empty():
			spent[fids[0]] = int(spent.get(fids[0], 0)) + int(numbers.get("cost", 0))  # M3c: Fortify orders are paid too
		elif type == "harvest" and not fids.is_empty():  # 12-22: the dead raised for gold (DeadRules)
			spent[fids[0]] = int(spent.get(fids[0], 0)) + int(numbers.get("gold", 0))
		elif type == "income" and not fids.is_empty():
			income[fids[0]] = int(income.get(fids[0], 0)) + int(numbers.get("income", 0))
		elif type in ["raided", "plundered", "den_raid"] and not fids.is_empty():  # 12-30: and the Clans' plunder; M4-2: Raiding Parties' gold, taken in the capture phase
			raided[fids[0]] = int(raided.get(fids[0], 0)) + int(numbers.get("gold", 0))
		elif (type == "ritual_cast" or type == "ritual_turned_aside") and not fids.is_empty():  # M5-6: rituals paid in gold
			spent[fids[0]] = int(spent.get(fids[0], 0)) + int(numbers.get("gold", 0))
		elif type == NeutralRules.HOST_BROKEN and not fids.is_empty():  # 12-23: a guardian host's strongbox
			raided[fids[0]] = int(raided.get(fids[0], 0)) + int(numbers.get("strongbox", 0))
		elif type == "wake_snuffed":  # 12-31 (WaxRules): the snuffers are paid, and some wax is lost with the Wake
			var by := str(numbers.get("by", ""))
			spent[by] = int(spent.get(by, 0)) + int(WaxRules.rule(state).snuff.cost)
			spent[fids[1]] = int(spent.get(fids[1], 0)) + int(numbers.get("melted", 0))
		elif type == "pillar_began":
			spent[fids[0]] = int(spent.get(fids[0], 0)) + int(WaxRules.rule(state).pillar.cost)
		elif type == "pillar_broken" and int(numbers.get("loot", 0)) > 0:
			raided[fids[1]] = int(raided.get(fids[1], 0)) + int(numbers.loot)
		elif type == "wax_melted":
			raided[fids[0]] = int(raided.get(fids[0], 0)) + int(numbers.get("wax", 0))
		elif type == "research_sold" and not fids.is_empty():  # M5-5: research sold for gold
			raided[fids[0]] = int(raided.get(fids[0], 0)) + int(numbers.get("gold", 0))
	if prev != null:
		if state.current_turn != prev.current_turn + 1:
			out.append({"check": "turn_counter", "detail": "The turn counter went from %d to %d." % [prev.current_turn, state.current_turn]})
		for f in state.factions:
			var before := prev.find_faction(f.id)
			if before == null or f.out_turn > 0:  # three seats: a faction that went out keeps no gold
				continue
			var expected: int = before.gold - int(spent.get(f.id, 0)) + int(income.get(f.id, 0)) + int(raided.get(f.id, 0)) \
				+ int(harvested.get(f.id, 0))
			if f.gold != expected:
				out.append({"check": "gold_accounting", "detail": "%s has %d gold, expected %d (%d - %d recruits and rituals + %d income + %d raided or sold + %d harvested)." % [
					f.id, f.gold, expected, before.gold, spent.get(f.id, 0), income.get(f.id, 0), raided.get(f.id, 0), harvested.get(f.id, 0)]})
	out.append_array(_check_rulers(prev, state, events))
	out.append_array(_check_terrain(prev, state, events))
	out.append_array(_check_sieges(prev, state, events))
	out.append_array(_check_magic(prev, state, events))
	return out


## Rituals and enchantments (M5-6, #117; design/M5_MAGIC_FOG.md §6), in a game with magic only. GameState.validate
## already holds every enchantment, Bastion entry and summoned unit to its rules (ids, kinds, "through turn" over, the
## cap). On top of that:
##   caster_moved          an army that cast a ritual (or had it turned aside) ended the turn in another province
##   summon_moved          a summoned army ended its first turn away from where it was called
##   summon_overdue        a summoned creature is still on the map after the turn it should have faded
##   fort_without_bastion  a province gained a fort with no fort_raised (or, with sieges, fort_built) event
##   ritual_price_wrong    a ritual paid more than its price, or a turned-aside one other than half of it
##   curse_bit_own         a curse took hit points from its own faction's fighters
##   blessing_healed_rival a blessing healed an army of another faction
static func _check_magic(prev: GameState, state: GameState, events: Array) -> Array:
	var out := []
	if not state.magic or prev == null:
		return out
	var raised := {}
	for e in events:
		var type := str(e.get("type", ""))
		var n: Dictionary = e.get("numbers", {})
		if type == "ritual_cast" or type == "ritual_turned_aside":
			var a := state.find_army(str(n.get("army", "")))
			var was := prev.find_army(str(n.get("army", "")))
			if a != null and was != null and a.location != was.location:
				out.append({"check": "caster_moved", "detail": "Army %s cast %s at %s but ended the turn at %s." % [a.id, n.get("ritual", ""), was.location, a.location]})
			var price := int(n.get("price", 0))
			var paid := int(n.get("gold", 0)) + int(n.get("hp", 0)) / MagicData.BLOOD_PER_GOLD
			var due := price if type == "ritual_cast" else floori(float(price) / MagicData.TURNED_ASIDE)
			if paid != due:
				out.append({"check": "ritual_price_wrong", "detail": "%s paid %d for %s (%s), not %d." % [e.factions[0], paid, n.get("ritual", ""), type, due]})
		elif type == "summoned":
			var pack := state.find_army(str(n.get("army", "")))
			if pack != null and pack.location != str(n.get("province", "")):
				out.append({"check": "summon_moved", "detail": "The summoned army %s ended its first turn at %s, not %s." % [pack.id, pack.location, n.get("province", "")]})
		elif type == "fort_raised" or type == "fort_built":
			for pid in e.get("provinces", []):
				raised[str(pid)] = true
		elif type == "curse_bit" and str(n.get("victim", "")) == str(n.get("faction", "")):
			out.append({"check": "curse_bit_own", "detail": "%s's curse at %s bit its own fighters." % [n.get("faction", ""), n.get("province", "")]})
		elif type == "blessing_healed":
			var blessed := state.find_army(str(n.get("army", "")))
			if blessed != null and blessed.owner != str(n.get("faction", "")):
				out.append({"check": "blessing_healed_rival", "detail": "%s's blessing healed army %s of %s." % [n.get("faction", ""), blessed.id, blessed.owner]})
	for a in state.armies:
		for u in a.units:
			if u.until > 0 and u.until <= state.current_turn:
				out.append({"check": "summon_overdue", "detail": "A %s in army %s should have faded at the end of turn %d." % [u.type.id, a.id, u.until]})
	for p in state.provinces:
		var before := prev.find_province(p.id)
		if before != null and p.has_fort and not before.has_fort and not raised.has(p.id):
			out.append({"check": "fort_without_bastion", "detail": "%s gained a fort without a fort_raised event." % p.id})
	return out


## Forts and sieges (M3c S-1a, #98; design/M3C_SIEGES.md §11.2 band S9), in a game with sieges only. GameState.validate
## already holds walls to 0..max, one site per faction, siege_since to the armies there, and engines to armies with
## a fighter. On top of that:
##   fort_level_changed     a fort's level changed without a fort_built event (capture keeps the level)
##   recruited_at_cut_off   a recruit arrived at a fort that was cut off at the start of the turn
##   recruited_too_soon     a recruit arrived at a fort its faction took last turn or this one (and didn't retake in time)
##   fort_limit_exceeded    a fort took more recruits this turn than its level allows
static func _check_sieges(prev: GameState, state: GameState, events: Array) -> Array:
	var out := []
	if not state.sieges or prev == null:
		return out
	var built := {}
	var per_fort := {}
	for e in events:
		var type := str(e.get("type", ""))
		if type == "fort_built" or type == "fort_raised":  # M5-6: Bastion raises a palisade at once
			for pid in e.get("provinces", []):
				built[str(pid)] = true
		elif type == "recruited" and str(e.get("cause", "")) != "with_ruler":
			var pid := str(e.get("provinces", [""])[0])
			var fid := str(e.get("factions", [""])[0])
			var key := "%s|%s" % [fid, pid]
			per_fort[key] = int(per_fort.get(key, 0)) + 1
			var before := prev.find_province(pid)
			if before == null:
				continue
			if SiegeRules.is_cut_off(prev, pid, prev.current_turn + 1):
				out.append({"check": "recruited_at_cut_off", "detail": "%s recruited at %s, which was cut off at the start of the turn." % [fid, pid]})
			if before.owner != fid or (before.owned_since > 0 and before.owned_since + SiegeRules.capture_wait(prev, fid) >= prev.current_turn + 1):
				out.append({"check": "recruited_too_soon", "detail": "%s recruited at %s, which it had not held since the start of the previous turn." % [fid, pid]})
			if int(per_fort[key]) > SiegeRules.recruit_limit_for(prev, before.owner, before.fort_level):
				out.append({"check": "fort_limit_exceeded", "detail": "%s recruited %d at %s, a level %d fort." % [fid, per_fort[key], pid, before.fort_level]})
	for p in state.provinces:
		var before := prev.find_province(p.id)
		if before != null and before.fort_level != p.fort_level and not built.has(p.id):
			out.append({"check": "fort_level_changed", "detail": "%s went from fort level %d to %d without being built." % [p.id, before.fort_level, p.fort_level]})
	return out


## --- the siege log (M3c S-7, #105; design/M3C_SIEGES.md §11.2) ---------------------------------------------------
## What happened at forts in a game with sieges, filled in turn by turn (log_sieges) and kept in a result's "sieges"
## (siege_log_done). It reads only the state, the turn report and the orders the session accepted, and changes nothing.
##   "started"   [{"turn", "province", "level", "capital" (the owner's), "owner", "besieger", "troops", "engines"}]
##   "ended"     [{"turn", "province", "level", "capital", "owner", "besieger", "kind" ("lifted" | "fallen"), "why" (lifted:
##               "beaten" | "left", fallen: "battle" | "left"), "length" (turns the siege stood), "by" (the last battle's
##               "why" at that fort that turn: storm, breach, sally, gate, relief, relief_sally, rivals; "" if none)}]
##   "battles"   [{"turn", "province", "level", "capital", "kind" (storm | open | breach), "why", "winner", "owner" (the
##               fort's owner at the start of the turn), "attacker_won" (the winner is not the owner), "turn_of_siege"}]
##               for every battle with a siege block except an arrival at an empty fort (why "empty")
##   "built"     {faction id: {"palisade": n, "keep": n}} forts finished; "works" {faction id: n} sites started (paid)
##   "recruits"  {faction id: {"capital": n, "palisade": n, "keep": n, "ruler": n (Warband Muster), "engines": n}}
##   "orders"    {"storm": n, "sally": n} siege orders the session accepted
##   "relief"    {"chances": n, "taken": n}: fort-turns when the owner of a besieged fort (walls standing) had a fighting army
##               one province away, and the ones when that army was ordered in
##   "cut_off"   fort-turns a fort stood cut off
##   "capital_taken" {} or {"turn", "province", "faction", "how"}: how the game's capital fell: "storm" | "breach" | "open"
##               (an open battle at the gate or the ruins) | "walked_in" (nobody fought there that turn)
##   "last_battle" the last turn any battle was fought; "final" (siege_log_done) where each faction's troops stood at the end
##   "forecast"  {"checks", "mismatches", "first"}: the breach turn each siege event forecasts (numbers.breach_turn) against
##               when the walls reached 0, while no army entered or left the siege (design §11.2 band S9)
static func siege_log_new() -> Dictionary:
	return {"started": [], "ended": [], "battles": [], "built": {}, "works": {}, "recruits": {},
		"orders": {"storm": 0, "sally": 0}, "relief": {"chances": 0, "taken": 0}, "cut_off": 0, "capital_taken": {},
		"forecast": {"checks": 0, "mismatches": 0, "first": ""}, "last_battle": 0, "pending": {}}


## The log a finished game keeps: the working notes (pending forecasts) left out.
static func siege_log_done(log: Dictionary, final_state: GameState, _result: Dictionary) -> Dictionary:
	var out := log.duplicate(true)
	out.erase("pending")
	# Where each faction's troops stood at the end ("final": {faction id: {"provinces": n, "stacks": [[province id, troops],
	# the three largest], "at_forts": troops standing in a fort}}), for the diagnostic behind a capped game.
	var final := {}
	for f in final_state.factions:
		var by_province := {}
		var at_forts := 0
		for a in final_state.armies:
			if a.owner != f.id:
				continue
			by_province[a.location] = int(by_province.get(a.location, 0)) + a.units.size()
			if final_state.find_province(a.location).fort_level > 0:
				at_forts += a.units.size()
		var stacks := []
		for pid in by_province:
			stacks.append([str(pid), int(by_province[pid])])
		stacks.sort_custom(func(x, y): return x[1] > y[1] if x[1] != y[1] else x[0] < y[0])
		var owned := 0
		for p in final_state.provinces:
			if p.owner == f.id:
				owned += 1
		final[f.id] = {"provinces": owned, "stacks": stacks.slice(0, 3), "at_forts": at_forts}
	out["final"] = final
	return out


## Adds one resolved turn to `log`. `start` is the state the turn's orders were given against, `state` the state after the
## turn, `events` its turn report, `queued` [{"faction", "order"}] every order accepted this turn, `turn` as players count it.
static func log_sieges(log: Dictionary, start: GameState, state: GameState, events: Array, queued: Array, turn: int) -> void:
	# Relief chances, read from the start of the turn (design §3.6): the owner of a besieged fort with a fighting army next door.
	for p in start.provinces:
		if p.fort_level <= 0 or p.siege_since <= 0 or p.walls <= 0 or p.owner.is_empty() or not SiegeRules.siege_stands(start, p.id):
			continue
		var near := {}
		for a in start.armies:
			if a.owner == p.owner and a.location != p.id and p.neighbors.has(a.location) and (not a.units.is_empty() or a.commander != null):
				near[a.id] = true
		if near.is_empty():
			continue
		log.relief.chances += 1
		for q in queued:
			if q.faction == p.owner and q.order is MoveOrder and near.has(q.order.army_id) and q.order.to == p.id:
				log.relief.taken += 1
				break
	for q in queued:
		if q.order is SiegeOrder:
			log.orders[q.order.action] = int(log.orders.get(q.order.action, 0)) + 1
	var battle_why := {}  # province id -> the "why" of the last siege battle there this turn
	var pending: Dictionary = log.pending
	for e in events:
		var type := str(e.get("type", ""))
		var n: Dictionary = e.get("numbers", {})
		var pid := _first(e, "provinces")
		var fid := _first(e, "factions")
		match type:
			"battle", "border_battle":
				log["last_battle"] = turn
				var sg: Dictionary = n.get("siege", {})
				if sg.is_empty() or str(sg.get("why", "")) == "empty":
					continue
				battle_why[pid] = str(sg.why)
				var owner := start.find_province(pid).owner
				log.battles.append({"turn": turn, "province": pid, "level": state.find_province(pid).fort_level,
					"capital": _is_capital_of(state, pid, owner), "kind": str(sg.kind), "why": str(sg.why), "winner": str(n.get("winner", "")),
					"owner": owner, "attacker_won": str(n.get("winner", "")) != owner, "turn_of_siege": int(sg.get("turn_of_siege", 0))})
			"siege_started":
				log.started.append({"turn": turn, "province": pid, "level": state.find_province(pid).fort_level,
					"capital": _is_capital_of(state, pid, str(n.owner)), "owner": str(n.owner), "besieger": str(n.besieger),
					"troops": int(n.get("troops", 0)), "engines": int(n.get("engines", 0))})
				_forecast_step(log, e, turn)
			"walls_damaged", "walls_breached":
				_forecast_step(log, e, turn)
			"siege_lifted", "siege_ended":
				pending.erase(pid)
				log.ended.append({"turn": turn, "province": pid, "level": state.find_province(pid).fort_level,
					"capital": _is_capital_of(state, pid, str(n.owner)), "owner": str(n.owner), "besieger": str(n.besieger),
					"kind": "lifted" if type == "siege_lifted" else "fallen", "why": str(n.get("why", "")),
					"length": int(n.get("turn_of_siege", 0)), "by": ""})
			"fort_built":
				var level := str(FortData.level(int(n.get("level", 0))).id)
				if not log.built.has(fid):
					log.built[fid] = {"palisade": 0, "keep": 0}
				log.built[fid][level] = int(log.built[fid].get(level, 0)) + 1
			"construction_started":
				log.works[fid] = int(log.works.get(fid, 0)) + 1
			"recruited":
				if not log.recruits.has(fid):
					log.recruits[fid] = {"capital": 0, "palisade": 0, "keep": 0, "ruler": 0, "engines": 0}
				var place := "ruler" if str(e.get("cause", "")) == "with_ruler" else ("capital" if _is_capital_of(state, pid, fid) \
					else str(FortData.level(start.find_province(pid).fort_level).id))
				log.recruits[fid][place] = int(log.recruits[fid].get(place, 0)) + 1
				if str(e.get("cause", "")) == "engine":
					log.recruits[fid].engines += 1
			"captured":
				if bool(n.get("is_capital", false)) and log.capital_taken.is_empty():
					log.capital_taken = {"turn": turn, "province": pid, "faction": fid, "how": "walked_in"}
	for entry in log.ended:
		if int(entry.turn) == turn and battle_why.has(entry.province):
			entry["by"] = battle_why[entry.province]
	if not log.capital_taken.is_empty() and int(log.capital_taken.turn) == turn and battle_why.has(log.capital_taken.province):
		var last := {}
		for b in log.battles:
			if int(b.turn) == turn and str(b.province) == str(log.capital_taken.province):
				last = b
		log.capital_taken["how"] = "open" if str(last.get("kind", "open")) == "open" else str(last.kind)
	for p in state.provinces:
		if p.fort_level > 0 and p.siege_since > 0 and SiegeRules.is_cut_off(state, p.id, turn + 1):
			log.cut_off += 1


static func _first(e: Dictionary, key: String) -> String:
	var list: Array = e.get(key, [])
	return str(list[0]) if not list.is_empty() else ""


static func _is_capital_of(state: GameState, province_id: String, faction_id: String) -> bool:
	var f := state.find_faction(faction_id)
	return f != null and f.capital == province_id


## Band S9, forecast equals result (design §11.2): a siege event forecasts the turn at whose end the walls reach 0
## (numbers.breach_turn). While the same armies stand outside and the siege damage does not change, the next event must
## forecast the same turn, and the walls must reach 0 on it. A change of armies or damage starts the forecast over.
static func _forecast_step(log: Dictionary, e: Dictionary, turn: int) -> void:
	var out: Dictionary = log.forecast
	var pending: Dictionary = log.pending
	var pid := str(e.provinces[0])
	var n: Dictionary = e.numbers
	var armies: Array = Array(e.get("armies", [])).duplicate()
	armies.sort()
	var prev: Dictionary = pending.get(pid, {})
	# The step that takes the walls to 0 makes a walls_damaged (or siege_started) event, then a walls_breached one.
	var breached := str(e.type) == "walls_breached" or (n.has("walls") and int(n.walls) == 0)
	if not prev.is_empty() and prev.armies == armies and prev.damage == int(n.get("damage", prev.damage)):
		out.checks += 1
		var forecast_turn := int(prev.breach_turn)
		var bad := ""
		if breached and turn != forecast_turn:
			bad = "the walls of %s reached 0 on turn %d, but turn %d forecast turn %d" % [pid, turn, int(prev.turn), forecast_turn]
		elif not breached and turn >= forecast_turn:
			bad = "the walls of %s stood after turn %d, but turn %d forecast they would reach 0 then" % [pid, turn, int(prev.turn)]
		elif not breached and int(n.get("breach_turn", forecast_turn)) != forecast_turn:
			bad = "the forecast for %s moved from turn %d (made on turn %d) to turn %d (turn %d) with the same armies" % [pid,
				forecast_turn, int(prev.turn), int(n.breach_turn), turn]
		if not bad.is_empty():
			out.mismatches += 1
			if str(out.first).is_empty():
				out.first = bad
	if breached:
		pending.erase(pid)
		return
	pending[pid] = {"armies": armies, "damage": int(n.get("damage", 0)), "breach_turn": int(n.get("breach_turn", 0)), "turn": turn}


## Terrain (M4-2, design/M4_ASCENSION.md §11): a province's terrain changes only by the Wild Spreads, so
## every change this turn is to forest, in a game with paths, with a wild_spread event for that province;
## and every wild_spread event's province is forest now.
##   terrain_changed  a province changed terrain without a wild_spread event, or to something else
##   wild_spread_not_forest  a wild_spread event names a province that is not forest
static func _check_terrain(prev: GameState, state: GameState, events: Array) -> Array:
	var out := []
	var grown := {}
	for e in events:
		if str(e.get("type", "")) == "wild_spread":
			for pid in e.get("provinces", []):
				grown[str(pid)] = true
	for pid in grown:
		var p := state.find_province(pid)
		if p == null or p.terrain != AscensionRules.FOREST:
			out.append({"check": "wild_spread_not_forest", "detail": "The Wild Spreads grew %s, but it is %s." % [pid, p.terrain if p else "not on the map"]})
	if prev == null:
		return out
	for p in state.provinces:
		var before := prev.find_province(p.id)
		if before == null or before.terrain == p.terrain:
			continue
		if not state.paths or p.terrain != AscensionRules.FOREST or not grown.has(p.id):
			out.append({"check": "terrain_changed", "detail": "%s went from %s to %s without the Wild Spreads." % [p.id, before.terrain, p.terrain]})
	return out


## Ruler armies and succession (M2-3, #31), for factions with a ruler; nothing in an M1 game:
##   ruler_army_twice        a faction has more than one ruler army
##   ruler_army_not_alone    a ruler army also holds units or a commander
##   ruler_missing           a living ruler has no ruler army on the map
##   dead_ruler_on_map       a dead ruler still has a ruler army
##   successor_missing       a dead ruler has no successor due
##   successor_overdue       a successor was due by this turn and the faction holds its capital, but none arrived
##   ruler_events_mismatch   a ruler died or arrived this turn without its ruler_died / ruler_arrived event
static func _check_rulers(prev: GameState, state: GameState, events: Array) -> Array:
	var out := []
	var ruler_armies := {}
	for a in state.armies:
		if a.ruler == null:
			continue
		if ruler_armies.has(a.owner):
			out.append({"check": "ruler_army_twice", "detail": "%s has two ruler armies: %s and %s." % [a.owner, ruler_armies[a.owner], a.id]})
		else:
			ruler_armies[a.owner] = a.id
		if not a.units.is_empty() or a.commander != null:
			out.append({"check": "ruler_army_not_alone", "detail": "Ruler army %s also holds %d units%s." % [a.id, a.units.size(),
				" and a commander" if a.commander != null else ""]})
	var died := {}
	var arrived := {}
	for e in events:
		var type := str(e.get("type", ""))
		if type != "ruler_died" and type != "ruler_arrived":
			continue
		var counts: Dictionary = died if type == "ruler_died" else arrived
		for fid in e.get("factions", []):
			counts[str(fid)] = int(counts.get(str(fid), 0)) + 1
	for f in state.factions:
		if not f.has_ruler() or f.out_turn > 0:  # three seats: a faction that is out has left the board, its ruler with it
			continue
		var on_map := ruler_armies.has(f.id)
		if f.ruler_status == RulerRules.ALIVE and not on_map:
			out.append({"check": "ruler_missing", "detail": "%s's ruler is alive but has no ruler army on the map." % f.id})
		elif f.ruler_status == RulerRules.DEAD:
			if on_map:
				out.append({"check": "dead_ruler_on_map", "detail": "%s's ruler is dead, but ruler army %s is on the map." % [f.id, ruler_armies[f.id]]})
			if f.successor_turn <= 0:
				out.append({"check": "successor_missing", "detail": "%s's ruler is dead with no successor due." % f.id})
			elif f.successor_turn <= state.current_turn and RulerRules.holds_capital(state, f.id):
				out.append({"check": "successor_overdue", "detail": "%s's successor was due at the end of turn %d, and %s holds its capital, but none arrived by turn %d." % [
					f.id, f.successor_turn, f.id, state.current_turn]})
		var before: Faction = prev.find_faction(f.id) if prev != null else null
		if before == null or not before.has_ruler():
			continue
		var n_died := int(died.get(f.id, 0))
		var n_arrived := int(arrived.get(f.id, 0))
		var alive_now := 1 if f.ruler_status == RulerRules.ALIVE else 0
		var alive_before := 1 if before.ruler_status == RulerRules.ALIVE else 0
		if f.ruler_generation - before.ruler_generation != n_arrived or alive_now - alive_before != n_arrived - n_died:
			out.append({"check": "ruler_events_mismatch", "detail": "%s's ruler went from %s (generation %d) to %s (generation %d), but the turn report has %d ruler_died and %d ruler_arrived events." % [
				f.id, before.ruler_status, before.ruler_generation, f.ruler_status, f.ruler_generation, n_died, n_arrived]})
	return out


# --- CW-6 (#257): the Wick log -------------------------------------------------------------------------

## A game's Wick log (design/CANDLEWAKE.md §2, §8, §9 bands W1-W2), one entry for each seated faction whose armies keep a flame
## (WickRules.has_wick): {faction id: {"army_turns" (each of its flame-carrying armies at the end of each turn), "by_flame" ({flame:
## army-turns}, the flame after the Wick step), "harbour_turns" (army-turns that ended in a harbour: WickRules.harbour on that
## turn's clock), "zero_outside" (army-turns that ended at flame 0 outside a harbour), "guttered" (guttered events: an army at
## flame 0 lost hp), "battle_flames" (the flame each of its armies began a battle at, one entry an army a battle), "battles"
## (battles it fought), "battles_won" (battles it came out of with an army standing)}}. {} when no seated faction keeps a flame,
## so a Crown–Clans game logs nothing.
static func wick_log_new(start: GameState) -> Dictionary:
	var out := {}
	if start == null:
		return out
	for f in start.factions:
		if WickRules.has_wick(f.id):
			out[f.id] = {"army_turns": 0, "by_flame": {}, "harbour_turns": 0, "zero_outside": 0, "guttered": 0, "battle_flames": [],
				"battles": 0, "battles_won": 0,
				# cwbal (§9, bands W2-W4, W6): each army's turns and turns at the cap, and where the host's regulars came from
				"cap_turns": {}, "start_regulars": _regulars_of(start, f.id), "recruited": 0, "harvested": 0, "risen": 0,
				"wake_at_12": -1, "wake_cost": 0, "income": 0}
	return out


## The regulars (not commanders, rulers, mages or summoned creatures) in `faction_id`'s armies in `state`.
static func _regulars_of(state: GameState, faction_id: String) -> int:
	var n := 0
	for a in state.armies:
		if a.owner == faction_id:
			n += a.units.filter(func(u): return not u.type.summoned and u.type.trait_id != AutoBattleResolver.MAGE).size()
	return n


## cwbal (§9, bands W3 and W6): counts the regular recruits among `accepted` (the orders the session took from `faction_id` this
## turn) into the faction's Wick log: a unit of its roster that is not a mage (no commander, siege engine or mage).
static func log_wick_recruits(log: Dictionary, view: GameState, faction_id: String, accepted: Array) -> void:
	if not log.has(faction_id):
		return
	var f := view.find_faction(faction_id)
	for o in accepted:
		if not (o is RecruitOrder) or f == null:
			continue
		for ut in f.unit_types:
			if ut.id == o.unit_type_id and not ut.summoned and ut.trait_id != AutoBattleResolver.MAGE:
				log[faction_id].recruited += 1
				break


## Adds one resolved turn to `log` (wick_log_new): `turn_start` is the state its orders were given on (every flame then is the
## one its battles were fought at, §2.1), `state` the state after it, `events` its report's events. Army-turns and battle flames
## count only armies whose regulars burn (_burns).
static func log_wick(log: Dictionary, turn_start: GameState, state: GameState, events: Array) -> void:
	for e in events:
		var type := str(e.get("type", ""))
		if type == "guttered":
			var who := _first(e, "factions")
			if log.has(who):
				log[who].guttered += 1
			continue
		if type == "harvest" or type == "risen":  # cwbal: W3 and W6
			var whose := _first(e, "factions")
			if log.has(whose):
				log[whose]["harvested" if type == "harvest" else "risen"] += int(e.get("numbers", {}).get("count", 0))
			continue
		if not BATTLE_TYPES.has(type):
			continue
		var destroyed: Array = e.get("numbers", {}).get("destroyed", [])
		var stood := {}  # faction id -> whether one of its armies came out of this battle standing
		for aid in e.get("armies", []):
			var a := turn_start.find_army(str(aid))
			if a == null or a.flame < 0 or not log.has(a.owner):
				continue
			if _burns(a):
				log[a.owner].battle_flames.append(a.flame)
			stood[a.owner] = bool(stood.get(a.owner, false)) or not destroyed.has(aid)
		for fid in stood:
			log[fid].battles += 1
			if stood[fid]:
				log[fid].battles_won += 1
	for a in state.armies:
		if a.flame < 0 or not log.has(a.owner) or not _burns(a):
			continue
		var l: Dictionary = log[a.owner]
		l.army_turns += 1
		l.by_flame[a.flame] = int(l.by_flame.get(a.flame, 0)) + 1
		if _sheltered(state, a.owner, a.location):
			l.harbour_turns += 1
		elif a.flame == 0:
			l.zero_outside += 1
		var ct: Array = l.cap_turns.get(a.id, [0, 0])  # cwbal, W2: [turns, turns at the cap]
		l.cap_turns[a.id] = [int(ct[0]) + 1, int(ct[1]) + (1 if a.flame >= WickRules.base_cap(a.owner) else 0)]
	# cwbal, W4: the Wake's gold against the income, every turn, and the provinces at the Wake-Line or deeper after turn 12
	for fid in log:
		var l: Dictionary = log[fid]
		var wake := 0
		var cost := 0
		var line := MarkData.stage_index(str(fid), WickRules.PYRE_STAGE)
		for p in state.provinces:
			if p.owner != str(fid):
				continue
			for part in MarkRules.income_parts(state, p):
				cost -= mini(0, int(part.value))
			var mark: Dictionary = Dictionary(state.marks.get(p.id, {})).get("mark", {})
			if line > 0 and not mark.is_empty() and str(mark.faction) == str(fid) and MarkRules.stage_now(state, p.id) >= line:
				wake += 1
		l.wake_cost += cost
		l.income += int(TurnResolver.income_of(state, str(fid)).total) + cost
		if state.current_turn - 1 == 12:
			l.wake_at_12 = wake


## Whether `a`'s flame touches anything: it holds a regular (not a summoned creature or a mage), whose attack the flame moves and
## who gutters at 0. CW-6: a band of the Snuffed (Raise the Snuffed) carries a flame that touches none of them, so bands W1 and W2
## count only the armies whose regulars burn.
static func _burns(a: Army) -> bool:
	return a.units.any(func(u): return not u.type.summoned and u.type.trait_id != AutoBattleResolver.MAGE)


## Whether `province_id` sheltered `faction_id`'s armies in the Wick step of the turn `state` has just resolved: WickRules.harbour
## on that turn's end clock (a resolved state already counts the next turn, and a mark or a cold wake reads the clock).
static func _sheltered(state: GameState, faction_id: String, province_id: String) -> bool:
	state.current_turn -= 1
	var out := WickRules.harbour(state, faction_id, province_id)
	state.current_turn += 1
	return out


## The Wick part of summarize(): {faction id: {"games", "decisive", "wins", "army_turns", "by_flame", "harbour_turns",
## "zero_outside", "guttered", "games_guttered", "battle_flames", "battles", "battles_won"}} over the games that seat it. {}
## when no game seats a faction that keeps a flame.
static func _wick_summary(results: Array) -> Dictionary:
	var out := {}
	for r in results:
		var w = r.get("wick", {})
		if not (w is Dictionary):
			continue
		var decisive: bool = r.finished and not r.draw and not str(r.winner).is_empty()
		for fid in w:
			if not out.has(fid):
				out[fid] = {"games": 0, "decisive": 0, "wins": 0, "army_turns": 0, "by_flame": {}, "harbour_turns": 0, "zero_outside": 0,
					"guttered": 0, "games_guttered": 0, "battle_flames": [], "battles": 0, "battles_won": 0}
			var o: Dictionary = out[fid]
			var g: Dictionary = w[fid]
			o.games += 1
			if decisive:
				o.decisive += 1
				if str(r.winner) == str(fid):
					o.wins += 1
			for key in ["army_turns", "harbour_turns", "zero_outside", "guttered", "battles", "battles_won"]:
				o[key] += int(g.get(key, 0))
			for fl in g.get("by_flame", {}):
				o.by_flame[int(fl)] = int(o.by_flame.get(int(fl), 0)) + int(g.by_flame[fl])
			o.battle_flames.append_array(g.get("battle_flames", []))
			if int(g.get("guttered", 0)) > 0:
				o.games_guttered += 1
	return out


## The Wick report lines, one per faction that keeps a flame: where its armies' turns were spent, by flame, how often they found
## harbour or guttered, and the flame its battles began at (band W1's median).
static func _wick_lines(wk: Dictionary) -> Array:
	var L := []
	var fids: Array = wk.keys()
	fids.sort()
	for fid in fids:
		var o: Dictionary = wk[fid]
		var shares := []
		var flames: Array = o.by_flame.keys()
		flames.sort()
		for fl in flames:
			shares.append("flame %d %s (%d)" % [int(fl), _pct(o.by_flame[fl], o.army_turns), int(o.by_flame[fl])])
		var bf := stats_of(o.battle_flames)
		L.append("- **Wick, %s** (%d games, won %d of %d decisive): %d army-turns: %s; in a harbour %s; at flame 0 outside a harbour %d. Guttered %d times, in %d of %d games. Battles %d (came out standing %d); the flame its armies began them at: median %s, mean %.2f." % [
			faction_name(str(fid)), o.games, o.wins, o.decisive, o.army_turns, ", ".join(shares) if not shares.is_empty() else "none",
			_pct(o.harbour_turns, o.army_turns), o.zero_outside, o.guttered, o.games_guttered, o.games, o.battles, o.battles_won,
			_num(bf.median), float(bf.mean)])
	return L


## One table row a game with a Wick log (wick_log_new), for --list: its army-turns at each flame, those in a harbour, at flame 0
## outside one, the guttered events and the flame its battles began at. "" when no game has one.
static func wick_game_lines(results: Array) -> String:
	var rows := []
	for r in results:
		var w = r.get("wick", {})
		if not (w is Dictionary) or w.is_empty():
			continue
		var outcome := "unfinished"
		if r.finished:
			outcome = "draw" if r.draw else faction_name(str(r.winner))
		var fids: Array = w.keys()
		fids.sort()
		for fid in fids:
			var g: Dictionary = w[fid]
			var by := []
			for fl in range(0, WickRules.cap(null, str(fid)) + 1):
				by.append(str(int(g.by_flame.get(fl, 0))))
			var bf := stats_of(g.get("battle_flames", []))
			rows.append("| %d | %s | %s | %d | %d | %s | %d | %d | %d | %s |" % [r.seed, " vs ".join(r.seats.map(func(x): return faction_name(str(x)))),
				outcome, r.turns, r.battles.size(), " / ".join(by), int(g.harbour_turns), int(g.zero_outside), int(g.guttered), _num(bf.median)])
	if rows.is_empty():
		return ""
	return "\n".join(["| seed | seats | result | turns | battles | army-turns at flame 0 / 1 / 2 / 3 | in a harbour | at 0 outside one | guttered | battle flame (median) |",
		"|---|---|---|---|---|---|---|---|---|---|"] + rows)


## Aggregates play_game results into the numbers the report prints. Returns every key in SUMMARY_KEYS.
static func summarize(results: Array) -> Dictionary:
	var s := {}
	for k in SUMMARY_KEYS:
		s[k] = null
	var first: Dictionary = results[0] if not results.is_empty() else {}
	var seats: Array = first.get("seats", [])
	var policies: Array = first.get("policies", [])
	s.games = results.size()
	s.seats = seats.duplicate()
	s.policies = policies.duplicate()
	var parts := []
	for i in seats.size():
		parts.append("%s (%s, seat %d)" % [policies[i] if i < policies.size() else "?", faction_name(seats[i]), i + 1])
	s.matchup = " vs ".join(parts)
	var seed_list := results.map(func(r): return int(r.seed))
	s.seeds = [seed_list.min(), seed_list.max()] if not seed_list.is_empty() else []
	s.turn_cap = 0

	var wins_by_faction := {}
	var wins_by_seat := {}
	for i in seats.size():
		wins_by_faction[seats[i]] = 0
		wins_by_seat[i + 1] = 0
	var finished_lengths := []
	var decisive_lengths := []
	var all_lengths := []
	var buckets := {}
	for b in LENGTH_BUCKETS:
		buckets[b[2]] = 0
	buckets["unfinished"] = 0
	var draws := 0
	var unfinished := 0
	var battles := []
	var battles_per_game := []
	var gold_end := {}
	var gold_mean := {}
	var held := {}
	var rejections := {}
	var resolution_rejections := {}
	var orders := 0
	var violations := []
	var errors := []
	var script_errors := []
	var policy_stats := {}
	var quiet := []
	var first_battle := []
	var no_battle_games := 0
	var by_build := {}  # preset id -> {"games", "wins", "decisive", "faction"}
	var rulers := {"games": 0, "sacrifices": 0, "games_with_sacrifice": 0, "deaths": 0, "games_with_death": 0,
		"arrivals": 0, "games_to_turn_8": 0, "deaths_by_turn_8_games": 0, "successors_due": 0,
		"death_turns": [], "pregame_mandates": {}, "sacrificed_mandates": {}, "sacrifice_turns": []}
	for r in results:
		var rb: Dictionary = r.get("builds", {})
		if not rb.is_empty():
			rulers.games += 1
			var rlog: Dictionary = r.get("ruler_log", {})
			rulers.successors_due += int(r.get("successors_due", 0))
			for d in rlog.get("deaths", []):
				rulers.death_turns.append(int(d.turn))
			var bought := {}
			for sac in rlog.get("sacrifices", []):
				_bump(rulers.sacrificed_mandates, str(sac.mandate))
				rulers.sacrifice_turns.append(int(sac.turn))
				bought["%s|%s" % [sac.faction, sac.mandate]] = true
			var held_mandates: Dictionary = rlog.get("mandates", {})
			for fid in held_mandates:
				for mid in held_mandates[fid]:
					if not bought.has("%s|%s" % [fid, mid]):
						_bump(rulers.pregame_mandates, str(mid))
			var decisive: bool = r.finished and not r.draw and not str(r.winner).is_empty()
			for fid in rb:
				var pid := str(rb[fid])
				if not by_build.has(pid):
					by_build[pid] = {"games": 0, "wins": 0, "decisive": 0, "faction": str(fid)}
				by_build[pid].games += 1
				if decisive:
					by_build[pid].decisive += 1
					if str(r.winner) == str(fid):
						by_build[pid].wins += 1
			var rr: Dictionary = r.get("ruler", {})
			var n_sac := 0
			var n_dead := 0
			for fid in rr.get("sacrifices", {}):
				n_sac += int(rr.sacrifices[fid])
			for fid in rr.get("deaths", {}):
				n_dead += int(rr.deaths[fid])
			for fid in rr.get("arrivals", {}):
				rulers.arrivals += int(rr.arrivals[fid])
			rulers.sacrifices += n_sac
			rulers.deaths += n_dead
			if n_sac > 0:
				rulers.games_with_sacrifice += 1
			if n_dead > 0:
				rulers.games_with_death += 1
			if int(r.turns) >= 8:
				rulers.games_to_turn_8 += 1
				if n_dead > 0:
					rulers.deaths_by_turn_8_games += 1
	for r in results:
		s.turn_cap = maxi(s.turn_cap, int(r.get("turn_cap", 0)))
		all_lengths.append(int(r.turns))
		if r.finished:
			finished_lengths.append(int(r.turns))
			var placed := false
			for b in LENGTH_BUCKETS:
				if not placed and int(r.turns) >= b[0] and int(r.turns) <= b[1]:
					buckets[b[2]] += 1
					placed = true
			if r.draw:
				draws += 1
			elif not str(r.winner).is_empty():
				decisive_lengths.append(int(r.turns))
				wins_by_faction[r.winner] = int(wins_by_faction.get(r.winner, 0)) + 1
				wins_by_seat[r.winner_seat] = int(wins_by_seat.get(r.winner_seat, 0)) + 1
		else:
			unfinished += 1
			buckets["unfinished"] += 1
		battles.append_array(r.battles)
		battles_per_game.append(r.battles.size())
		if r.battles.is_empty():
			no_battle_games += 1
		else:
			first_battle.append(int(r.first_battle_turn))
		quiet.append(int(r.quiet_streak))
		for fid in r.final_gold:
			if not gold_end.has(fid):
				gold_end[fid] = []
				gold_mean[fid] = []
				held[fid] = []
			gold_end[fid].append(int(r.final_gold[fid]))
			gold_mean[fid].append(float(r.mean_gold[fid]))
			held[fid].append(int(r.provinces_held[fid]))
		for code in r.rejections:
			rejections[code] = int(rejections.get(code, 0)) + int(r.rejections[code])
		for code in r.resolution_rejections:
			resolution_rejections[code] = int(resolution_rejections.get(code, 0)) + int(r.resolution_rejections[code])
		orders += int(r.orders)
		violations.append_array(r.violations)
		errors.append_array(r.errors)
		script_errors.append_array(r.get("script_errors", []))
		for i in r.policy_stats.size():
			var key := "seat %d (%s)" % [i + 1, r.policies[i]]
			if not policy_stats.has(key):
				policy_stats[key] = {}
			for counter in r.policy_stats[i]:
				# Counters are summed over games, except "*_max" ones, which keep the largest.
				if str(counter).ends_with("_max"):
					policy_stats[key][counter] = maxi(int(policy_stats[key].get(counter, 0)), int(r.policy_stats[i][counter]))
				else:
					policy_stats[key][counter] = int(policy_stats[key].get(counter, 0)) + int(r.policy_stats[i][counter])

	s.finished = results.size() - unfinished
	s.unfinished = unfinished
	s.draws = draws
	s.wins_by_faction = wins_by_faction
	s.wins_by_seat = wins_by_seat
	s.length = stats_of(finished_lengths)
	s.length_decisive = stats_of(decisive_lengths)
	s.length_all = stats_of(all_lengths)
	s.length_buckets = buckets
	s.battles = _battle_summary(battles, battles_per_game)
	s.why_factors = _why_summary(battles)
	s.final_gold = {}
	s.mean_gold = {}
	s.provinces_held = {}
	for fid in gold_end:
		s.final_gold[fid] = stats_of(gold_end[fid])
		s.mean_gold[fid] = stats_of(gold_mean[fid])
		s.provinces_held[fid] = stats_of(held[fid])
	s.orders = orders
	s.rejections = rejections
	s.resolution_rejections = resolution_rejections
	var by_check := {}
	for v in violations:
		by_check[v.check] = int(by_check.get(v.check, 0)) + 1
	s.violations = {"count": violations.size(), "by_check": by_check, "first": violations.slice(0, 5)}
	var repro := {}
	for r in results:
		if repro.is_empty() and not r.violations.is_empty():
			repro = r.repro
	s.violations["repro"] = repro
	s.errors = {"count": errors.size(), "first": errors.slice(0, 5)}
	var error_seeds := []
	for e in script_errors:
		if not error_seeds.has(e.seed):
			error_seeds.append(e.seed)
	s.script_errors = {"count": script_errors.size(), "games": error_seeds.size(), "seeds": error_seeds,
		"first": script_errors.slice(0, 5), "repro": {}}
	for r in results:
		if s.script_errors.repro.is_empty() and not r.get("script_errors", []).is_empty():
			s.script_errors.repro = r.repro
	s.policy_stats = policy_stats
	s.patterns = {"games_without_battles": no_battle_games, "first_battle_turn": stats_of(first_battle),
		"longest_quiet_streak": stats_of(quiet)}
	s.builds = by_build
	s.rulers = rulers
	s.paths = _paths_summary(results)
	s.magic = _magic_summary(results)
	s.wick = _wick_summary(results)  # CW-6 (#257): {} unless a game seats a faction that keeps a flame
	return s


## M4-5: the paths part of summarize(): {"games", "by_branch": {branch id ("" = never swore): {"faction",
## "games", "decisive", "wins", "oath_turns", "transform_turns", "never"}}, "pairings": {"<side>|<side>":
## {"games", "decisive", "wins": {faction id: n}}}, "transform_turns", "reached_14", "both_by_14", "nodes",
## "before_oath": {n: games}, "path_mandates": {mandate id: n}, "path_mandate_turns"}. {"games": 0} without paths.
static func _paths_summary(results: Array) -> Dictionary:
	var out := {"games": 0, "by_branch": {}, "pairings": {}, "transform_turns": [], "reached_14": 0, "both_by_14": 0,
		"nodes": [], "before_oath": {}, "path_mandates": {}, "path_mandate_turns": []}
	for r in results:
		var paths: Dictionary = r.get("paths", {})
		if paths.is_empty():
			continue
		out.games += 1
		var decisive: bool = r.finished and not r.draw and not str(r.winner).is_empty()
		var fids: Array = paths.keys()
		fids.sort()
		var sides := []
		var all_by_14 := true
		for fid in fids:
			var e: Dictionary = paths[fid]
			var side := str(e.branch)
			sides.append(side)
			if not out.by_branch.has(side):
				out.by_branch[side] = {"faction": fid, "games": 0, "decisive": 0, "wins": 0, "oath_turns": [], "transform_turns": [], "never": 0}
			var b: Dictionary = out.by_branch[side]
			b.games += 1
			if decisive:
				b.decisive += 1
				if str(r.winner) == fid:
					b.wins += 1
			if int(e.oath_turn) > 0:
				b.oath_turns.append(int(e.oath_turn))
			if int(e.transform_turn) > 0:
				b.transform_turns.append(int(e.transform_turn))
				out.transform_turns.append(int(e.transform_turn))
			else:
				b.never += 1
			if int(e.transform_turn) <= 0 or int(e.transform_turn) > 14:
				all_by_14 = false
			out.nodes.append(e.nodes.size())
			_bump(out.before_oath, str(int(e.ordinary_before_oath)))
		if int(r.turns) >= 14:
			out.reached_14 += 1
			if all_by_14:
				out.both_by_14 += 1
		var key := "|".join(sides)
		if not out.pairings.has(key):
			out.pairings[key] = {"games": 0, "decisive": 0, "wins": {}}
		var pr: Dictionary = out.pairings[key]
		pr.games += 1
		if decisive:
			pr.decisive += 1
			_bump(pr.wins, str(r.winner))
		for sac in r.get("ruler_log", {}).get("sacrifices", []):
			if not AscensionRules.opening_node(str(sac.mandate)).is_empty():
				_bump(out.path_mandates, str(sac.mandate))
				out.path_mandate_turns.append(int(sac.turn))
	return out


## A side of the fork by name ("Celestial Host"), or "no Oath" for "".
static func side_name(branch_id: String) -> String:
	return "no Oath" if branch_id.is_empty() else AscensionRules.branch_name(branch_id)


## {"n", "min", "median", "mean", "max"} of a list of numbers (all 0 when it is empty).
static func stats_of(values: Array) -> Dictionary:
	if values.is_empty():
		return {"n": 0, "min": 0, "median": 0, "mean": 0.0, "max": 0}
	var sorted := values.duplicate()
	sorted.sort()
	var n := sorted.size()
	var total := 0.0
	for v in sorted:
		total += float(v)
	var median: float = float(sorted[n / 2]) if n % 2 == 1 else (float(sorted[n / 2 - 1]) + float(sorted[n / 2])) / 2.0
	return {"n": n, "min": sorted[0], "median": median, "mean": total / n, "max": sorted[n - 1]}


## Display name of a build: a preset id from data/build_presets.gd ("Iron Crown"), or an explicit build
## id from parse_build ("the Ever-Regent, keeps 10" or "the Ever-Regent: Royal Armories, Heavy Tithes,
## Veteran Levies, keeps 0"). The id itself when unknown.
static func build_name(preset_id: String) -> String:
	var p := RulerRules.preset_data(preset_id)
	if not p.is_empty():
		return str(p.get("name", preset_id))
	var parts := preset_id.split("+", false)
	if parts.is_empty() or RulerRules.ruler_data(parts[0]).is_empty():
		return preset_id
	var mandates := Array(parts.slice(1))
	var kept := RulerRules.kept_after({"ruler": parts[0], "mandates": mandates})
	var who := RulerRules.ruler_name(parts[0])
	if mandates.is_empty():
		return "%s, keeps %d" % [who, kept]
	return "%s: %s, keeps %d" % [who, ", ".join(mandates.map(func(m): return RulerRules.mandate_name(str(m)))), kept]


## Display name of a faction id from data/factions.gd (CW-6: the preview rows too, so the Candlewake have a name).
static func faction_name(fid: String) -> String:
	return str(FactionData.row(fid).get("name", fid))


## The summary as a markdown section.
static func to_markdown(s: Dictionary) -> String:
	var L := []
	var seeds: Array = s.get("seeds", [])
	var seed_text := "" if seeds.is_empty() else ", seeds %d-%d" % [seeds[0], seeds[1]]
	L.append("### %s: %d games%s" % [s.matchup, s.games, seed_text])
	L.append("")
	var wf := []
	for fid in s.wins_by_faction:
		wf.append("%s %d (%s)" % [faction_name(fid), s.wins_by_faction[fid], _pct(s.wins_by_faction[fid], s.games)])
	var ws := []
	for seat in s.wins_by_seat:
		ws.append("seat %d %d (%s)" % [seat, s.wins_by_seat[seat], _pct(s.wins_by_seat[seat], s.games)])
	L.append("- **Results:** %d finished, %d unfinished (hit the %d-turn cap), %d draws (both capitals fell the same turn)." % [
		s.finished, s.unfinished, s.turn_cap, s.draws])
	L.append("- **Wins by faction:** %s. **By seat:** %s." % [", ".join(wf), ", ".join(ws)])
	var len_f: Dictionary = s.length
	var len_d: Dictionary = s.length_decisive
	L.append("- **Game length, finished games (turns):** min %d, median %s, mean %.1f, max %d. Decisive games only (no draws, %d): median %s, mean %.1f." % [
		len_f.min, _num(len_f.median), len_f.mean, len_f.max, len_d.n, _num(len_d.median), len_d.mean])
	var bk := []
	for k in s.length_buckets:
		bk.append("%s: %d" % [k, s.length_buckets[k]])
	L.append("- **Length buckets:** %s." % ", ".join(bk))
	var b: Dictionary = s.battles
	L.append("- **Battles:** %d total, %.1f per game (min %d, max %d), %.2f rounds on average; %d province, %d border." % [
		b.total, b.per_game.mean, b.per_game.min, b.per_game.max, b.avg_rounds, b.kinds.get("province", 0), b.kinds.get("border", 0)])
	var ends := []
	for e in BATTLE_ENDS:
		ends.append("%s %d (%s)" % [END_NAMES[e], b.ends.get(e, 0), _pct(b.ends.get(e, 0), b.total)])
	L.append("- **How battles ended:** %s." % ", ".join(ends))
	L.append("- **Defended battles:** %d, defender won %d (%s). Attacker-vs-holder battles are the ones with terrain and fort bonuses." % [
		b.defended, b.defender_wins, _pct(b.defender_wins, b.defended)])
	var why: Array = s.why_factors
	if not why.is_empty():
		var top := []
		for w in why.slice(0, 10):
			top.append("%s %d (%s)" % [w.label, w.count, _pct(w.count, b.total)])
		L.append("- **Top \"why\" factors** (share of battles whose summary cites it): %s." % ", ".join(top))
		var traits := []
		for w in why:
			if TRAITS.has(w.id) or w.id == "morale_Inspire":
				traits.append("%s %d" % [w.label, w.count])
		L.append("- **Traits cited in \"why\":** %s." % ("none" if traits.is_empty() else ", ".join(traits)))
	var gold := []
	for fid in s.final_gold:
		gold.append("%s %.1f (max %d; mean over the game %.1f)" % [faction_name(fid), s.final_gold[fid].mean, s.final_gold[fid].max, s.mean_gold[fid].mean])
	L.append("- **Gold banked at the end (mean):** %s." % ", ".join(gold))
	var held := []
	for fid in s.provinces_held:
		held.append("%s %.1f" % [faction_name(fid), s.provinces_held[fid].mean])
	L.append("- **Provinces held at the end (mean of 14):** %s." % ", ".join(held))
	var p: Dictionary = s.patterns
	L.append("- **Patterns:** %d games with no battle; first battle on turn %s (median); longest run of turns without a battle: median %s, max %d." % [
		p.games_without_battles, _num(p.first_battle_turn.median), _num(p.longest_quiet_streak.median), p.longest_quiet_streak.max])
	L.append("- **Orders queued:** %d. **Rejected by GameSession:** %s. **Rejected at resolution:** %s." % [
		s.orders, _counts(s.rejections), _counts(s.resolution_rejections)])
	var ps := []
	for seat in s.policy_stats:
		ps.append("%s %s" % [seat, _counts(s.policy_stats[seat])])
	if not ps.is_empty():
		L.append("- **Policy counters:** %s." % "; ".join(ps))
	var bl: Dictionary = s.get("builds", {})
	if not bl.is_empty():
		var ids: Array = bl.keys()
		ids.sort_custom(func(a, b): return str(bl[a].faction) + str(a) < str(bl[b].faction) + str(b))
		var parts := []
		for pid in ids:
			var e: Dictionary = bl[pid]
			parts.append("%s %d (won %d of %d decisive, %s)" % [build_name(str(pid)), e.games, e.wins, e.decisive, _pct(e.wins, e.decisive)])
		L.append("- **Builds (games played; wins of decisive games):** %s." % ", ".join(parts))
		var ru: Dictionary = s.rulers
		L.append("- **Rulers:** %d sacrifices in %d of %d games (%s); %d ruler deaths in %d games (%s of the %d games that reached turn 8 had one); %d successors crowned." % [
			ru.sacrifices, ru.games_with_sacrifice, ru.games, _pct(ru.games_with_sacrifice, ru.games), ru.deaths, ru.games_with_death,
			_pct(ru.deaths_by_turn_8_games, ru.games_to_turn_8), ru.games_to_turn_8, ru.arrivals])
		var dt := stats_of(ru.death_turns)
		L.append("- **Deaths and successions:** %d successors fell due while their game ran and %d were crowned%s; deaths on turn %s (median, %d-%d)." % [
			ru.successors_due, ru.arrivals, "" if ru.arrivals >= ru.successors_due else " (**%d missing**)" % (ru.successors_due - ru.arrivals),
			_num(dt.median), dt.min, dt.max])
		var st := stats_of(ru.sacrifice_turns)
		L.append("- **Mandate picks:** before the game %s; by sacrifice %s%s." % [_mandate_counts(ru.pregame_mandates),
			_mandate_counts(ru.sacrificed_mandates), "" if st.n == 0 else " (turn %s median, %d-%d)" % [_num(st.median), st.min, st.max]])
	var pa = s.get("paths", {})
	if pa is Dictionary and int(pa.get("games", 0)) > 0:
		L.append_array(_paths_lines(pa))
	var mg = s.get("magic", {})
	if mg is Dictionary and int(mg.get("games", 0)) > 0:
		L.append_array(_magic_lines(mg))
	var wk = s.get("wick", {})
	if wk is Dictionary and not wk.is_empty():
		L.append_array(_wick_lines(wk))  # CW-6 (#257)
	var v: Dictionary = s.violations
	if v.count == 0:
		L.append("- **Invariant violations:** 0.")
	else:
		var first: Dictionary = v.first[0]
		L.append("- **Invariant violations:** %d (%s). First: seed %d, turn %d, %s: %s" % [v.count, _counts(v.by_check),
			first.seed, first.turn, first.check, first.detail])
	var er: Dictionary = s.errors
	if er.count == 0:
		L.append("- **Session errors:** 0.")
	else:
		var fe: Dictionary = er.first[0]
		L.append("- **Session errors:** %d. First: seed %d, turn %d: %s" % [er.count, fe.seed, fe.turn, fe.detail])
	var se: Dictionary = s.script_errors
	if se.count == 0:
		L.append("- **Script errors during games:** 0.")
	else:
		var first_se: Dictionary = se.first[0]
		L.append("- **Script errors during games:** %d in %d games (seeds %s). First: seed %d, turn %d: %s" % [se.count, se.games,
			", ".join(se.seeds.map(func(x): return str(x))), first_se.seed, first_se.turn, first_se.detail])
	return "\n".join(L)


## M5-11: the magic part of summarize(): {"games" (with magic), "fog_games", "casts" ({"<faction id>:<ritual id>": n}), "blood"
## (rituals paid in blood), "blood_hp", "turned_aside", "spells" ({"<faction id>:<spell id>": n} cast in battle), "healed",
## "drained", "moon", "forecast" and "hp" (the checks), "fog" (the snapshot probes), "arcana" ({"<faction id>:<node id>": games
## that researched it})}. {"games": 0} without magic.
static func _magic_summary(results: Array) -> Dictionary:
	var out := {"games": 0, "fog_games": 0, "casts": {}, "blood": 0, "blood_hp": 0, "turned_aside": 0, "spells": {}, "healed": 0, "drained": 0,
		"moon": 0, "forecast": {"checks": 0, "mismatches": 0, "turned_aside": 0, "unseen": 0}, "hp": {"checks": 0, "mismatches": 0},
		"fog": {"probes": 0, "views": 0, "view_mismatches": 0, "plans": 0, "plan_mismatches": 0, "illegal": 0, "skipped": 0}, "arcana": {},
		"mages": {}}
	for r in results:
		var m: Dictionary = r.get("magic", {})
		if m.is_empty():
			continue
		out.games += 1
		for fid in r.get("recruits", {}):  # {faction id: {"mages", "regulars"}}: the mages among the regular recruits (band G8)
			if not out.mages.has(fid):
				out.mages[fid] = {"mages": 0, "regulars": 0}
			for tid in r.recruits[fid]:
				if MagicRules.is_mage_id(str(tid)):
					out.mages[fid].mages += int(r.recruits[fid][tid])
				if not FactionData.FACTIONS.any(func(f): return f.id == fid and f.commander.id == tid):
					out.mages[fid].regulars += int(r.recruits[fid][tid])
		for c in m.casts:
			_bump(out.casts, "%s:%s" % [c.faction, c.ritual])
			if c.outcome == "turned_aside":
				out.turned_aside += 1
			if c.pay == "blood":
				out.blood += 1
				out.blood_hp += int(c.hp)
		for fid in m.spells:
			for sid in m.spells[fid]:
				out.spells["%s:%s" % [fid, sid]] = int(out.spells.get("%s:%s" % [fid, sid], 0)) + int(m.spells[fid][sid])
		for sid in m.healed:
			out.healed += int(m.healed[sid])
		for sid in m.drained:
			out.drained += int(m.drained[sid])
		out.moon += int(m.moon)
		for k in out.forecast:
			out.forecast[k] += int(m.forecast.get(k, 0))
		for k in out.hp:
			out.hp[k] += int(m.hp.get(k, 0))
		for fid in m.arcana:
			for nid in m.arcana[fid]:
				_bump(out.arcana, "%s:%s" % [fid, nid])
		var f: Dictionary = r.get("fog", {})
		if not f.is_empty():
			out.fog_games += 1
			for k in out.fog:
				out.fog[k] += int(f.get(k, 0))
	return out


## The magic lines of to_markdown (M5-11).
static func _magic_lines(mg: Dictionary) -> Array:
	var L := []
	var by_ritual := {}
	for key in mg.casts:
		var parts := str(key).split(":")
		_bump_by(by_ritual, "%s %s" % [faction_name(parts[0]), MagicRules.spell_name(parts[1])], int(mg.casts[key]))
	L.append("- **Magic:** %d games. Rituals cast: %s; %d turned aside by a ward; %d paid in blood (%d hit points). Healed by blessings %d hp, drained by curses %d hp, healed back by the Blood Moon %d hp." % [
		mg.games, _counts(by_ritual), mg.turned_aside, mg.blood, mg.blood_hp, mg.healed, mg.drained, mg.moon])
	var spells := {}
	for key in mg.spells:
		var parts := str(key).split(":")
		_bump_by(spells, "%s %s" % [faction_name(parts[0]), MagicRules.spell_name(parts[1])], int(mg.spells[key]))
	L.append("- **Battle spells cast:** %s." % _counts(spells))
	var mage_parts := []
	for fid in mg.mages:
		mage_parts.append("%s %s (%d of %d)" % [faction_name(fid), _pct(mg.mages[fid].mages, mg.mages[fid].regulars), mg.mages[fid].mages, mg.mages[fid].regulars])
	L.append("- **Mages among regular recruits:** %s." % ", ".join(mage_parts))
	var research := {}
	for key in mg.arcana:
		var parts := str(key).split(":")
		_bump_by(research, "%s %s" % [faction_name(parts[0]), str(MagicRules.arcana_node(parts[1]).get("name", parts[1]))], int(mg.arcana[key]))
	L.append("- **Arcana researched** (games): %s." % _counts(research))
	L.append("- **Ritual forecasts:** %d mismatches in %d checks (%d turned aside, %d out of clear sight). **Hit point ledger:** %d mismatches in %d armies." % [
		mg.forecast.mismatches, mg.forecast.checks, mg.forecast.turned_aside, mg.forecast.unseen, mg.hp.mismatches, mg.hp.checks])
	if int(mg.fog_games) > 0:
		L.append("- **Fog snapshot probes** (%d fog games): %d views and %d computer plans compared, %d view, %d plan and %d legality failures (%d skipped)." % [
			mg.fog_games, mg.fog.views, mg.fog.plans, mg.fog.view_mismatches, mg.fog.plan_mismatches, mg.fog.illegal, mg.fog.skipped])
	return L


static func _bump_by(counts: Dictionary, key: String, by: int) -> void:
	counts[key] = int(counts.get(key, 0)) + by


## The paths lines of to_markdown (M4-5).
static func _paths_lines(pa: Dictionary) -> Array:
	var L := []
	var sides: Array = pa.by_branch.keys()
	sides.sort_custom(func(a, b): return str(pa.by_branch[a].faction) + str(a) < str(pa.by_branch[b].faction) + str(b))
	var parts := []
	for side in sides:
		var b: Dictionary = pa.by_branch[side]
		var tt := stats_of(b.transform_turns)
		var ot := stats_of(b.oath_turns)
		parts.append("%s (%s) %d games, won %d of %d decisive (%s); Oath on turn %s median, transformed on turn %s median (%d-%d)%s" % [
			side_name(str(side)), faction_name(str(b.faction)), b.games, b.wins, b.decisive, _pct(b.wins, b.decisive),
			_num(ot.median), _num(tt.median), tt.min, tt.max, "" if int(b.never) == 0 else ", never transformed in %d" % b.never])
	L.append("- **Paths, by side of the fork:** %s." % "; ".join(parts))
	var keys: Array = pa.pairings.keys()
	keys.sort()
	var prs := []
	for key in keys:
		var pr: Dictionary = pa.pairings[key]
		var wins := []
		for fid in pr.wins:
			wins.append("%s %d" % [faction_name(str(fid)), pr.wins[fid]])
		wins.sort()
		prs.append("%s: %d games, %s" % [" vs ".join(Array(str(key).split("|")).map(func(b): return side_name(str(b)))), pr.games,
			"no decisive game" if wins.is_empty() else "wins " + ", ".join(wins)])
	L.append("- **Paths, by pairing:** %s." % "; ".join(prs))
	var all_t := stats_of(pa.transform_turns)
	L.append("- **Transformations land:** turn %s median (%d-%d, %d transformations in %d games); both factions transformed by turn 14 in %d of the %d games that reached turn 14 (%s)." % [
		_num(all_t.median), all_t.min, all_t.max, all_t.n, pa.games, pa.both_by_14, pa.reached_14, _pct(pa.both_by_14, pa.reached_14)])
	var nodes := stats_of(pa.nodes)
	var bo: Array = pa.before_oath.keys()
	bo.sort()
	L.append("- **Research:** %.1f nodes per faction by the end (max %d); ordinary nodes before the Oath: %s. **Path mandates by sacrifice:** %s%s." % [
		nodes.mean, nodes.max, ", ".join(bo.map(func(k): return "%s: %d" % [k, pa.before_oath[k]])),
		_mandate_counts(pa.path_mandates), "" if pa.path_mandate_turns.is_empty() else " (turn %s median)" % _num(stats_of(pa.path_mandate_turns).median)])
	return L


## One markdown table row per game: seed, result, turns, battles, captures, gold left, problems.
static func game_lines(results: Array) -> String:
	var L := ["| seed | result | turns | battles | captures | gold at end | problems |", "|---|---|---|---|---|---|---|"]
	for r in results:
		var outcome := "unfinished"
		if r.finished:
			outcome = "draw" if r.draw else "%s (seat %d)" % [faction_name(r.winner), r.winner_seat]
		var gold := []
		for fid in r.final_gold:
			gold.append("%s %d" % [faction_name(fid), r.final_gold[fid]])
		var problems: int = r.violations.size() + r.errors.size() + r.get("script_errors", []).size()
		var row := "| %d | %s | %d | %d | %d | %s | %d |" % [r.seed, outcome, r.turns, r.battles.size(), r.captures, ", ".join(gold), problems]
		if not r.get("builds", {}).is_empty():
			var names := []
			for fid in r.seats:
				names.append(build_name(str(r.builds.get(fid, ""))))
			row += " %s |" % " vs ".join(names)
		L.append(row)
	return "\n".join(L)


# --- internals ------------------------------------------------------------------------------------

## Queues `orders` for `fid` through the session; counts each refusal under its rules code (the code
## OrderBook.check_order gives it against the orders accepted so far, sacrifices included). Returns the
## orders the session accepted.
static func _queue(session: GameSession, view: GameState, fid: String, orders: Array, result: Dictionary) -> Array:
	var accepted := []
	for order in orders:
		result.orders += 1
		var why := session.queue_order(order)
		if why.is_empty():
			accepted.append(order)
			continue
		_bump(result.rejections, str(OrderBook.check_order(view, fid, order, accepted).get("code", "unclassified")))
	return accepted


## Three seats (newcomer round 6, "it felt like 2 against 1"): who fought whom. Each battle with two or more real factions (never a Free
## Holds garrison) counts once for every pair of them in it, under "pairs" {"a|b" (ids sorted): [the turn of each such battle]}. Games
## of two never carry it.
static func _tally_pairs(result: Dictionary, turn: int, e: Dictionary) -> void:
	var real := []
	for fid in e.get("factions", []):
		if not IndependentData.is_independent(str(fid)) and not real.has(str(fid)):
			real.append(str(fid))
	real.sort()
	if not result.has("pairs"):
		result["pairs"] = {}
	for i in real.size():
		for j in range(i + 1, real.size()):
			var key := "%s|%s" % [real[i], real[j]]
			if not result.pairs.has(key):
				result.pairs[key] = []
			(result.pairs[key] as Array).append(turn)


## Three seats (the capital cover, 12-10): a capital that changed hands this turn, from `prev` (the turn's start) to `state`:
## {"faction" (who lost it), "turn", "by", "captor" (the captor's fighters in it after the turn), "elsewhere" (the loser's fighters
## outside it at the turn's start), "cheap" (captor < elsewhere: the host was away and could have held it)}, in result "capital_falls".
static func _log_capital_falls(result: Dictionary, prev: GameState, state: GameState, turn: int) -> void:
	for f in prev.factions:
		var before := prev.find_province(f.capital)
		var after := state.find_province(f.capital)
		if before == null or after == null or before.owner != f.id or after.owner == f.id or after.owner.is_empty():
			continue
		var captor := 0
		for a in state.armies:
			if a.owner == after.owner and a.location == after.id:
				captor += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
		var elsewhere := 0
		for a in prev.armies:
			if a.owner == f.id and a.location != f.capital:
				elsewhere += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
		if not result.has("capital_falls"):
			result["capital_falls"] = []
		(result.capital_falls as Array).append({"faction": f.id, "turn": turn, "by": after.owner, "captor": captor,
			"elsewhere": elsewhere, "cheap": captor < elsewhere})


static func _battle_record(turn: int, e: Dictionary) -> Dictionary:
	var numbers: Dictionary = e.get("numbers", {})
	var report: Dictionary = numbers.get("report", {})
	var factors := []
	for f in report.get("factors", []):
		factors.append({"id": str(f.get("id", "")), "faction": str(f.get("faction", "")), "favors_winner": bool(f.get("favors_winner", false))})
	var record := {"turn": turn, "kind": str(report.get("kind", "border" if e.type == "border_battle" else "province")),
		"end": str(report.get("end", "none")), "rounds": int(report.get("rounds_fought", 0)),
		"winner": str(numbers.get("winner", "")), "defender": str(numbers.get("defender", "")), "factors": factors}
	if report.get("sides", []).any(func(sr): return sr.has("casters")):  # M5-11: a battle of a game with magic says who cast what
		record["magic"] = MagicLog.battle_extras(report)
	return record


static func _check_battle_report(report: Dictionary) -> Array:
	var out := []
	if report.is_empty():
		out.append({"check": "battle_report_missing", "detail": "A battle has no AutoBattleResolver report."})
		return out
	if not BATTLE_ENDS.has(str(report.get("end", ""))):
		out.append({"check": "battle_end_unknown", "detail": "A battle ended with unexpected end '%s'." % report.get("end", "")})
	var rounds := int(report.get("rounds_fought", 0))
	if rounds < 1 or rounds > AutoBattleResolver.ROUND_CAP:
		out.append({"check": "battle_rounds", "detail": "A battle lasted %d rounds (cap %d)." % [rounds, AutoBattleResolver.ROUND_CAP]})
	for side in report.get("sides", []):
		if int(side.get("hp_end", 0)) < 0:
			out.append({"check": "battle_hp_negative", "detail": "%s ended a battle with %d hp." % [side.get("faction", "?"), side.get("hp_end", 0)]})
		if int(side.get("fighters_lost", 0)) > int(side.get("fighters_start", 0)):
			out.append({"check": "battle_losses", "detail": "%s lost more fighters than it brought." % side.get("faction", "?")})
	return out


static func _battle_summary(battles: Array, per_game: Array) -> Dictionary:
	var ends := {}
	for e in BATTLE_ENDS:
		ends[e] = 0
	var kinds := {"province": 0, "border": 0}
	var rounds := 0
	var defended := 0
	var defender_wins := 0
	for b in battles:
		ends[b.end] = int(ends.get(b.end, 0)) + 1
		kinds[b.kind] = int(kinds.get(b.kind, 0)) + 1
		rounds += int(b.rounds)
		if not str(b.defender).is_empty():
			defended += 1
			if b.winner == b.defender:
				defender_wins += 1
	return {"total": battles.size(), "per_game": stats_of(per_game),
		"avg_rounds": float(rounds) / maxi(1, battles.size()), "ends": ends, "kinds": kinds,
		"defended": defended, "defender_wins": defender_wins}


## Chosen "why" factors (the 1-3 a battle summary cites) counted by factor and faction, most cited first.
static func _why_summary(battles: Array) -> Array:
	var counts := {}
	for b in battles:
		var seen := {}
		for f in b.factors:
			var key := "%s|%s" % [f.id, f.faction]
			if seen.has(key):
				continue
			seen[key] = true
			if not counts.has(key):
				counts[key] = {"id": f.id, "faction": f.faction, "count": 0, "for_winner": 0,
					"label": "%s (%s)" % [_factor_name(f.id), faction_name(f.faction)]}
			counts[key].count += 1
			if f.favors_winner:
				counts[key].for_winner += 1
	var out: Array = counts.values()
	out.sort_custom(func(a, b):
		if a.count != b.count:
			return a.count > b.count
		return a.label < b.label)
	return out


static func _factor_name(id: String) -> String:
	match id:
		"rout":
			return "enemy broke (rout)"
		"numbers":
			return "bigger force"
		"luck":
			return "luck"
		"commander":
			return "commander damage"
		"morale_commander":
			return "commander kept the line"
		"morale_Inspire":
			return "Inspire morale"
		"terrain":
			return "terrain"
		"fort":
			return "fort"
		"walls":
			return "walls"
		"cover":
			return "cover of the walls"
		"round_cap":
			return "round cap"
	var spell := MagicLog.spell_of(id)  # M5-11: a battle spell or a blessing ("spell_sunlance", "morale_spell_dawn_blessing")
	if not spell.is_empty() and not MagicRules.spell_data(spell).is_empty():
		return "%s%s" % [MagicRules.spell_name(spell), " morale" if id.begins_with("morale_") else ""]
	return id


static func _error(result: Dictionary, turn: int, detail: String) -> void:
	result.errors.append({"seed": result.seed, "turn": turn, "detail": detail})


static func _bump(counts: Dictionary, key: String) -> void:
	counts[key] = int(counts.get(key, 0)) + 1


static func _pct(n, total) -> String:
	return "0%" if int(total) == 0 else "%d%%" % roundi(100.0 * float(n) / float(total))


static func _num(v) -> String:
	var f := float(v)
	return str(int(f)) if is_equal_approx(f, roundf(f)) else "%.1f" % f


## "Royal Armories 12, Heavy Tithes 8" (most taken first), or "none".
static func _mandate_counts(counts: Dictionary) -> String:
	if counts.is_empty():
		return "none"
	var keys: Array = counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b] if counts[a] != counts[b] else str(a) < str(b))
	return ", ".join(keys.map(func(k): return "%s %d" % [RulerRules.mandate_name(str(k)), counts[k]]))


static func _counts(counts: Dictionary) -> String:
	if counts.is_empty():
		return "none"
	var keys: Array = counts.keys()
	keys.sort()
	var parts := []
	for k in keys:
		parts.append("%s %d" % [k, counts[k]])
	return ", ".join(parts)
