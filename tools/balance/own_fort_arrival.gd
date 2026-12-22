extends SceneTree
## Ticket 15 (docs/tickets-1210/15-options.md): what happens when an army marches into its own walled fort and a rival army comes,
## staged and measured with the real rules and the real battles. It changes no rule: the other rules a player could be given are
## emulated by staging (the army already inside at the start of the turn; the army held back next door).
##
##   godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --show            the two staged cases, with what the cards say
##   godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --seeds 60        the measurement, as CSV lines ("csv,...")
##   ... -- --seeds 60 --home beasts                                                     the same with the Clans at home
##   godot --headless --path . -s tools/balance/own_fort_arrival.gd -- --games 60        how often it comes up when the computer plays
##                                                                                       itself (Crown against Clans, every system on)
##
## The stage: the home side holds a fort (a palisade or a keep at Stonegate, hills; the citadel at its capital, plains) with a garrison
## of G fighters inside, an army of A fighters one step away, and a rival army of R fighters one step away on the other side. Armies
## are an even mix of the faction's three units, no commander, no ruler, no engines. What is played, per seed:
##   today          the army marches in, the rival marches in (SiegeRules.next_battle: with a garrison "relief_sally", without "empty")
##   inside_storm   the army starts inside (as if it had gone in); the rival marches in, and storms on the next turn (where the walls
##                  are already down by then, a palisade before 20 or more, the battle at the breach comes instead)
##   inside_breach  the same, but the rival sits until the walls are down and the battle at the breach comes
##   inside_sally   the same, but the home side sallies with everyone on the next turn
##   hold_storm     the army stays next door; the rival marches in (an empty fort falls), and storms the garrison on the next turn
##   hold_relief    the army stays next door; the rival marches in; the army relieves the fort on the next turn (today's rule, a turn late)
## Each line gives how often the home side still owns the fort at the end, and the fighters each side lost on average.

const F := preload("res://tests/siege_fixtures.gd")
const Gate := preload("res://tools/cw0_gate.gd")
const GAME_TURNS := 40
const MIX := {
	"kingdom": ["spearmen", "crossbowmen", "spearmen", "crossbowmen", "knights"],
	"beasts": ["tuskers", "fangthrowers", "tuskers", "fangthrowers", "war_bear"],
}
## Where it is staged, by home faction: [fort level, the fort, where the army waits, where the rival waits].
const SITES := {
	"kingdom": [[1, "stonegate", "westwatch", "blackwood"], [2, "stonegate", "westwatch", "blackwood"], [3, "crownkeep", "westwatch", "highcrag"]],
	"beasts": [[1, "blackwood", "ebonpeak", "stonegate"], [2, "blackwood", "ebonpeak", "stonegate"], [3, "fangridge", "ebonpeak", "ironspike"]],
}
const ARMIES := [8, 17, 24, 43]
const GARRISONS := [0, 10, 20]
## The rival's size, as a share of the arriving army's.
const RIVALS := [1.0, 1.5]
const VARIANTS := ["today", "inside_storm", "inside_breach", "inside_sally", "hold_storm", "hold_relief"]
const BREACH_TURNS := 8

var _rejected := 0
var _walls_down := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var home := _arg(args, "--home", "kingdom")
	var rival := "beasts" if home == "kingdom" else "kingdom"
	if args.has("--show"):
		_show(home, rival)
		quit(0)
		return
	if args.has("--games"):
		_frequency(int(_arg(args, "--games", "60")))
		quit(0)
		return
	var seeds := int(_arg(args, "--seeds", "60"))
	print("csv,home,level,garrison,army,rival,variant,seeds,held_pct,home_lost,rival_lost,battle_pct")
	for site in SITES[home]:
		for g in GARRISONS:
			for a in ARMIES:
				for share in RIVALS:
					var r := int(round(a * share))
					for v in VARIANTS:
						var held := 0
						var battles := 0
						var home_lost := 0
						var rival_lost := 0
						for i in seeds:
							var out := _play(home, rival, site, a, g, r, v, i + 1)
							held += 1 if out.held else 0
							battles += 1 if out.battle else 0
							home_lost += a + g - int(out.home_left)
							rival_lost += r - int(out.rival_left)
						print("csv,%s,%d,%d,%d,%d,%s,%d,%.1f,%.2f,%.2f,%.1f" % [home, site[0], g, a, r, v, seeds, 100.0 * held / seeds,
							float(home_lost) / seeds, float(rival_lost) / seeds, 100.0 * battles / seeds])
	print("storms and sallies that became the battle at the breach (the walls were already down): %d" % _walls_down)
	print("other orders rejected: %d (expected 0)" % _rejected)
	quit(0)


static func _arg(args: Array, key: String, fallback: String) -> String:
	var i := args.find(key)
	return String(args[i + 1]) if i >= 0 and i + 1 < args.size() else fallback


static func _units(fid: String, n: int) -> Array:
	var out := []
	for i in n:
		out.append(MIX[fid][i % MIX[fid].size()])
	return out


## The stage on the turn being ordered: the garrison (`home`-1, when g > 0), the army (`home`-2, inside when `inside`), the rival (`rival`-3).
static func _stage(home: String, rival: String, site: Array, a: int, g: int, r: int, inside: bool) -> GameState:
	var specs := []
	if g > 0:
		specs.append(["%s-1" % home, home, site[1], _units(home, g)])
	specs.append(["%s-2" % home, home, site[1] if inside else site[2], _units(home, a)])
	specs.append(["%s-3" % rival, rival, site[3], _units(rival, r)])
	var s := F.state(specs, {site[1]: home, site[2]: home, site[3]: rival})
	F.set_fort(s, site[1], int(site[0]))
	s.current_turn = 5
	return s


func _turn(s: GameState, orders: Dictionary, turn_seed: int, out: Dictionary, fort: String) -> GameState:
	var res := F.resolve(s, orders, true, turn_seed)
	for e in res.events:
		if String(e.type) == "order_rejected":
			# A palisade's 3 walls are down the turn a rival of 20 or more arrives, so a storm or sally ordered next is refused
			# ("the battle there comes on its own") and the battle at the breach is fought instead. Anything else is a staging fault.
			if String(e.text).contains("walls are down"):
				_walls_down += 1
			else:
				_rejected += 1
		if String(e.type) == "battle" and Array(e.provinces) == [fort]:
			out.battle = true
			out.why = String(e.numbers.get("siege", {}).get("why", ""))
			out.text = String(e.text)
	return res.new_state


static func _fighters(s: GameState, fid: String) -> int:
	var n := 0
	for a in s.armies:
		if a.owner == fid:
			n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
	return n


## One game of `variant` on `seed`: {"held", "home_left", "rival_left", "battle", "why", "text"}.
func _play(home: String, rival: String, site: Array, a: int, g: int, r: int, variant: String, game_seed: int) -> Dictionary:
	var fort := String(site[1])
	var out := {"battle": false, "why": "", "text": ""}
	var s := _stage(home, rival, site, a, g, r, variant.begins_with("inside"))
	var army := "%s-2" % home
	var foe := "%s-3" % rival
	var first := {rival: [MoveOrder.new(foe, fort)]}
	if variant == "today":
		first[home] = [MoveOrder.new(army, fort)]
	s = _turn(s, first, game_seed * 31 + 1, out, fort)
	var still := s.find_province(fort).owner == home and s.find_army(foe) != null and _fighters(s, home) > 0
	if still and variant != "today":
		match variant:
			"inside_storm", "hold_storm":
				s = _turn(s, {rival: [SiegeOrder.storm(fort)]}, game_seed * 31 + 2, out, fort)
			"inside_sally":
				var sallies := []
				for x in SiegeRules.garrison(s, fort):
					sallies.append(SiegeOrder.sally(x.id))
				s = _turn(s, {home: sallies}, game_seed * 31 + 2, out, fort)
			"hold_relief":
				s = _turn(s, {home: [MoveOrder.new(army, fort)]}, game_seed * 31 + 2, out, fort)
			"inside_breach":
				for t in BREACH_TURNS:
					if out.battle:
						break
					s = _turn(s, {}, game_seed * 31 + 2 + t, out, fort)
	out["held"] = s.find_province(fort).owner == home
	out["home_left"] = _fighters(s, home)
	out["rival_left"] = _fighters(s, rival)
	return out


## The two staged cases as a player meets them: what the move card and the forecast say before the order, and the battle's own line.
func _show(home: String, rival: String) -> void:
	var site: Array = SITES[home][1]
	var fort := String(site[1])
	for besieged in [false, true]:
		for g in [10, 0]:
			var s := _stage(home, rival, site, 17, g, 17, false)
			if besieged:
				s.find_army("%s-3" % rival).location = fort
				s.find_province(fort).siege_since = 4
			print("\n=== %s, garrison %d, an army of 17 marches in, a rival army of 17 %s ===" % ["a besieged keep (a relief)" if besieged
				else "a keep not besieged", g, "is outside the walls" if besieged else "arrives the same turn"])
			if besieged and g == 0:
				print("(not a case: an enemy army at an empty fort has taken it)")
				continue
			var order := MoveOrder.new("%s-2" % home, fort)
			var card := MoveGlance.build(OrdersController.new(s, home), order.army_id, fort)
			print("card:     %s" % " / ".join(card.get("lines", [])))
			print("forecast: %s" % String(Forecast.move(s, home, order).text))
			print("          %s" % Forecast.arrivals_text(s, home, fort, Forecast.arrival_odds(s, home, [order.army_id], fort)))
			var orders := {home: [order]}
			if not besieged:
				orders[rival] = [MoveOrder.new("%s-3" % rival, fort)]
			var out := {"battle": false, "why": "", "text": ""}
			var after := _turn(s, orders, 32, out, fort)
			print("resolved: battle %s, why \"%s\"; the fort is %s's; fighters left: home %d of %d, rival %d of 17" % [out.battle, out.why,
				after.find_province(fort).owner, _fighters(after, home), 17 + g, _fighters(after, rival)])
			print("report:   %s" % out.text)


## Computer against computer, Crown against Clans in both seat orders, every system on (tools/cw0_gate.gd's configs and builds), up to
## GAME_TURNS turns: the battles at a fort its owner marched into that turn, by what the fort was at the start of the turn.
func _frequency(games: int) -> void:
	var kinds := ["own fort with a garrison, not besieged: an enemy arrived too", "own besieged fort with a garrison: a relief",
		"own fort with nobody inside: an enemy arrived too"]
	var seen := {}
	var won := {}
	var games_with := {}
	var turns := 0
	var fort_battles := 0
	for k in kinds:
		seen[k] = 0
		won[k] = 0
		games_with[k] = 0
	for i in games:
		var seats: Array = ["kingdom", "beasts"] if i % 2 == 0 else ["beasts", "kingdom"]
		var c := Gate._config(seats, 9000 + i, "magic", true, true, true)
		c["builds"] = Gate._computer_builds(seats, int(c.seed))
		var session := GameSession.new(GameScreen.starting_state(c), c.players, int(c.seed), AutoBattleResolver.new(), c.ai)
		var computer := AISeat.new(session, int(c.seed))
		var in_game := {}
		while not session.is_over() and session.turns_played() < GAME_TURNS:
			var before := {}
			var start := session.state()
			for p in start.provinces:
				if p.fort_level > 0 and p.walls > 0 and not p.owner.is_empty():
					before[p.id] = {"owner": p.owner, "garrison": SiegeRules.garrison(start, p.id).size(),
						"besieged": SiegeRules.is_besieged(start, p.id)}
			var played := session.turns_played()
			computer.play(session)
			if session.turns_played() == played:
				break
			turns += 1
			for e in session.turn_report().get("events", []):
				var siege: Dictionary = e.get("numbers", {}).get("siege", {}) if String(e.get("type", "")) == "battle" else {}
				if siege.is_empty():
					continue
				fort_battles += 1
				var was: Dictionary = before.get(String(e.provinces[0]), {})
				var why := String(siege.get("why", ""))
				var kind := ""
				if not was.is_empty() and Array(e.factions).has(was.owner):
					if (why == "relief_sally" or why == "rivals") and int(was.garrison) > 0 and Array(siege.get("from_inside", [])).size() > 0:
						kind = kinds[1] if bool(was.besieged) else kinds[0]
					elif why == "empty" and int(was.garrison) == 0:
						kind = kinds[2]
				if kind.is_empty():
					continue
				seen[kind] += 1
				won[kind] += 1 if String(e.numbers.winner) == String(was.owner) else 0
				in_game[kind] = true
		for k in in_game:
			games_with[k] += 1
	print("%d games, %d turns played, %d battles at forts" % [games, turns, fort_battles])
	for k in kinds:
		print("%s: %d battles in %d of %d games; the owner won %d" % [k, seen[k], games_with[k], games, won[k]])
