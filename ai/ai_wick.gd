class_name AIWick
extends RefCounted
## CW-6 (#257): how the computer plays Wick and the Wake, and how it plays against them (design/CANDLEWAKE.md §2, §3, §8).
##
## Every army of a faction that keeps a flame (WickRules.has_wick) burns at a flame from 0 to its cap: a win feeds it (+1), a turn
## ended without a battle outside a harbour starves it (-1), its regulars fight at flame - 1 attack, and at 0 they gutter (WickRules).
## So each army of ours carries a budget: from a flame of f it can end f - 1 turns away from a fight or a shelter and still keep a
## flame of 1, and a shelter d moves away is reached with f - (d - 1). The rules below spend that budget, in the order of §8:
##
##   * The rough guess counts the flame (attack_part): every regular of an army whose flame is known fights at flame - 1 attack in
##     AIPlayer._power_units, ours and a rival's alike (a rival's only in clear sight under fog: elsewhere its flame is unknown and
##     counts as none). Forecast.battle_odds fights the real battle rules, which count it already.
##   * Fuel (§8.1, cold_moves and AIPlayer._attackers_for): an army at flame COLD or lower needs a fight it wins. A straggler is
##     worth its step, and a Free Holds garrison next door that it beats at the field moves' odds (AIPlayer.HOLD_ATTACK_RATE) is
##     attacked before anything else. A capture that is a fight counts FUEL_WORTH more for a burning army (capture_bonus). A cold
##     army has no flame to keep on any step out, so a fight it wins up to MARCH_REACH moves away is in reach (marching), and it
##     takes land one move from a shelter (worth_ending): the start army is cold, and without this it never left home.
##   * Harbour in time (§8.2, cold_moves, keep_in_time and guard): a cold army with no fight in reach keeps its flame in a shelter
##     (a harbour, WickRules.harbour: a fort of ours, the Wake-Line or Deep Wake, a cold wake of ours; or the province of a ruler of
##     ours with Vigil, whose floor relights it). Away from one it heads for the nearest; in one it stays with the field moves, so it
##     masses with the armies there and marches with them harbour to harbour, or to a fight. No army of ours ends a turn where its
##     flame could no longer reach a shelter before it burns out (in_time) unless a fight is in reach (purposeful: one next door, so a
##     cold army may end one turn cold on its way to a battle), when a place in reach does better (worth_ending, better_end). A fight
##     is always worth it (a win feeds it, a loss destroys it), and so is a siege, a sally and the capital's defence.
##   * Recruit destination (§8.3, into_for): a recruit never cools a hot army. It names the army it joins: one of ours that holds
##     where it is made at exactly the start flame (joining cools nothing), or a new army of its own. A recruit that joined an army
##     at flame 0 would gutter with it, so it never does. Co-located armies fight on one side, each at its own flame (§2.1), so a
##     new army beside a hot one adds the same bodies to the same battle: "unless outnumbered" never needs the cooling.
##   * Harvest (§8.4, harvest_fight): a ruler of ours with Harvest goes where our armies fight this turn, in reach, when the
##     ruler's odds allow (AIPlayer._ruler_spot), a rival's army before a Free Holds garrison.
##   * Vigil (§8.5): Mother Tallow plays her preset's role, home, where the recruits muster; her floor makes the capital a place
##     where a guttering army relights, so the shelter rules send one there.
##   * The Wake (§8.6, capture_bonus): retaking a cold wake of ours relights it at once at the stage it had (MarkRules), so it is
##     worth RELIGHT_WORTH more as a capture; every harbour the Wake makes (the Wake-Line, Deep Wake, a cold wake) is a shelter.
##   * Against the Candlewake (§8.8, deny_step): when a rival's army at flame HOT or more (in sight) can reach a group of ours that
##     would hold under DENY_WIN as defender (the forecast, as the capital's defence is judged), the group denies it the battle: a
##     fort of ours in reach that holds, else the safest neighbour out of every hot army's reach. Waiting starves the flame.
##
##
## cwhost (the host plays to win sooner, not to keep every flame lit; docs/cloud-run-1209.md, the bar's line 4). All three rules
## below play only with one rival left (one_rival): in a game of three the computer plays as before until a rival is out.
##   * One host, not many bands (merges): at the start of the plan, armies of ours that stand in one province (in the field: our
##     capital and forts keep their garrisons army by army, the smallest set that holds, so bands there stay bands) at the same
##     flame become one (a merge takes the lower flame, so at one flame it costs nothing). A small band one flame hotter than the
##     biggest army there (SMALL_BAND of its size or less) joins it too, giving up one flame on a few units so the host moves
##     and fights as one; and while we keep more than ARMIES_PER_LAND armies for each province we hold, any hotter band joins
##     it. Never an army at flame 0 into one that burns (that would gutter the host), nor a burning one into an army at 0, nor
##     an army under a blessing (it would lose it), nor two commanders into one army. The plan is then made on the board with
##     the merges done, the one the rules check it against.
##   * Pressing the win (pressing, press_step, press_joiners), with one rival left: when we clearly outweigh it (PRESS_RATIO times the
##     strength we can see, at least PRESS_LAND of the land, from turn PRESS_TURN), the flame is no longer worth more than the
##     war: every free army marches on the host and the rival's capital whatever it burns down on the way, our armies next to
##     that capital count in the siege and the storm (they march in together), and the host storms it at PRESS_STORM_WIN, since
##     our reserves keep coming and every turn of waiting burns them down; it starts that siege at the stand-off's odds
##     (AISieges.STANDOFF_START_WIN) and stays through the breach at the stay odds.
##   * A cold army doesn't idle (cold_moves, worth_ending, toward_host): an army at flame 0 has nothing left for a harbour to
##     keep (it gutters there as on the road), so it doesn't shuttle between harbours. It goes to Mother Tallow's Vigil when she
##     is within VIGIL_REACH (her floor relights it), else it marches with the host, where the next win relights it.
## AIPlayer calls these behind `on` (our armies keep a flame) and `against` (a rival's do): in a game where no seated faction keeps
## a flame neither is set, nothing here runs and nothing here draws from the seat's RNG, so every Crown–Clans game plays exactly
## as before. Like AISieges and AIFog, the instance is attached to a brain for one plan. Its notes say what it did, in plain words.

## §8.1, §8.2: an army at this flame or lower is cold: it needs a fight it wins this turn, or a shelter.
const COLD := 1
## §8.3, §8.8: a flame this high is worth keeping (recruits don't cool it) and, on a rival's army, worth denying a battle.
const HOT := 2
## §8.8: below these odds as defender against a hot rival army, a group of ours denies it the battle.
const DENY_WIN := 0.45
## §8.1: what a capture that is also a fight (a Free Holds garrison) is worth to a burning army, in the field moves' units (gold
## a turn): about a province's income, so it settles a choice between neighbours without outweighing the road.
const FUEL_WORTH := 6.0
## §8.6: what retaking a cold wake of ours is worth on top of the province (it is a harbour again at once, at the stage it had).
const RELIGHT_WORTH := 8.0
## §8.1: how many moves away a fight a cold army wins still counts as in reach (marching): it ends at most two turns cold on the way.
const MARCH_REACH := 3
## §8.8: what a rival's army is worth attacking for its flame, as a factor on the attack's worth (AIPlayer._attack_armies): a
## guttering army (flame 0) fights at -1 attack and loses hit points every turn, a cold one (1) at none. Hotter, or unknown: 1.
const GUTTER_WORTH := 1.5
const COLD_WORTH := 1.2
## §8.8: below these odds the other side waits out a hot rival army that stands outside its harbours rather than attack it: with
## no battle it drops a flame (two for the Red Wake) at the end of the turn. At these odds or better a fight is worth it now.
const WAIT_SURE_PCT := 80
const WAIT_SURE := WAIT_SURE_PCT / 100.0
## cwhost: while we keep more armies than this for each province we hold, any band hotter than the host there joins it.
const ARMIES_PER_LAND := 0.5
## cwhost: a band at most this share of the host's units, one flame hotter, joins it even under the cap.
const SMALL_BAND := 0.5
## cwhost (pressing): we press the win when our armies are at least this many times the strength (the rough guess) of every
## rival's armies we can see...
const PRESS_RATIO := 1.25
## ...and we hold at least this share of the provinces...
const PRESS_LAND := 0.5
## ...from this turn on (before it, a lead in fighters is only the opening's Free Holds).
const PRESS_TURN := 8
## cwhost (pressing): the storm odds the host takes at a rival capital while we press the win: our reserves keep coming, and
## every turn of waiting at its walls burns the host down.
const PRESS_STORM_PCT := 45
const PRESS_STORM_WIN := PRESS_STORM_PCT / 100.0
## cwhost: how many moves away Mother Tallow's Vigil still draws an army at flame 0 to relight.
const VIGIL_REACH := 3

## 12-22 (DeadRules, only in a game that plays a harvest design with the dead on the land): what one of the dead that would rise where we
## end the turn is worth, in the field moves' units (gold a turn, as a capture is scored): a Wickwarden is 8 gold once.
const RISEN_WORTH := 1.5
## ...at the Procession's 4 gold. Where the price grows ("dear"), it is worth less as it nears half as much again as a Wickwarden's 8, and nothing there.
const DEAD_FAIR := 4
const DEAD_TOO_DEAR := 12
## The most the computer keeps back from the recruits for a body: what a Wickwarden is worth bought. Dearer ones rise only from what is left over.
const DEAD_KEEP_BACK := 8
## What the flame an army loses by waiting among the dead outside a harbour is worth against it, for each point of flame.
const COOL_WORTH := 2.0
## The least worth a wait, or a step into our own land, for the dead alone: two of them rising.
const DEAD_WORTH := 2.0 * RISEN_WORTH
## The other side: the fewest dead a rival's army stays a turn to bury, and how near an army of the raiser must be for it.
const BURY_MIN := 4
const BURY_REACH := 2

var ai = null  # the AIPlayer planning this turn (untyped: the two classes refer to each other)
## Our armies keep a flame (the Candlewake's computer), and a rival's armies keep one (the other side's computer, §8.8).
var on := false
var against := false
var _part := {}  # Unit -> the attack its army's flame gives it (flame - 1), for every army whose flame is known
var _shelters := {}  # province id -> true where an army of ours keeps its flame this turn as things stand (harbour, Vigil)
var _dist := {}  # province id -> moves to the nearest shelter (absent: none can be reached)
var _floors := {}  # province id -> the Vigil floor a ruler of ours gives there
var host_dest := ""  # cwhost: where the main host ends the turn (AIPlayer._field_moves sets it), or ""
var _press := ""  # cwhost: why we press the win this turn (_read_press), or "" when we don't


## Called by AIPlayer._begin on every plan, before the armies are sorted: who keeps a flame in this game.
func attach(p_ai) -> void:
	ai = p_ai
	on = WickRules.has_wick(String(ai._fid))
	against = false
	for f in ai._state.factions:
		if f.id != String(ai._fid) and WickRules.has_wick(f.id):
			against = true
	_part = {}
	_shelters = {}
	_dist = {}
	_floors = {}
	host_dest = ""
	host_goal = ""
	_press = ""


## Called by AIPlayer._collect_armies, on the plan's state and again when a Sacrifice rebases it: the flame parts of the rough
## guess, and (for our armies) the shelters and the moves to the nearest one.
func refresh() -> void:
	_part = {}
	_shelters = {}
	_dist = {}
	_floors = {}
	if ai == null or not (on or against):
		return
	var state: GameState = ai._state
	for a in state.armies:
		if a.flame < 0:
			continue
		var bonus := WickRules.battle_flame(state, a) - 1
		if bonus == 0:
			continue
		for u in a.units:
			if u.type.trait_id != AutoBattleResolver.MAGE and not u.type.summoned:  # the battle rules' own exceptions
				_part[u] = bonus
	if not on:
		return
	_press = _read_press()  # cwhost
	var fid := String(ai._fid)
	var floors := WickRules.vigil_floors(state)
	for key in floors:
		var parts := String(key).split("|")
		if parts.size() == 2 and parts[0] == fid and int(floors[key]) > 0:
			_floors[parts[1]] = int(floors[key])
	var queue := []
	for p in ai._sorted_provinces():
		if WickRules.harbour(state, fid, p.id) or _floors.has(p.id):
			_shelters[p.id] = true
			_dist[p.id] = 0
			queue.append(p.id)
	var i := 0
	while i < queue.size():
		var pid: String = queue[i]
		i += 1
		for n in ai._nbrs.get(pid, []):
			if not _dist.has(n):
				_dist[n] = int(_dist[pid]) + 1
				queue.append(n)


## Lets go of the plan's state (AIPlayer calls it when the plan is done).
func end() -> void:
	ai = null
	_press = ""
	host_dest = ""
	host_goal = ""
	_part = {}
	_shelters = {}
	_dist = {}
	_floors = {}


# --- the flame in the rough guess ------------------------------------------------------------------

## The attack `u` gets from its army's flame (flame - 1), for the rough guess; 0 for a unit of an army with no known flame, a mage,
## a summoned creature, a commander or a ruler (the battle rules give none of them a flame part).
func attack_part(u: Unit) -> int:
	return int(_part.get(u, 0))


# --- our flame's budget ----------------------------------------------------------------------------

## Whether an army of ours that ends this turn at `pid` without a battle keeps its flame there: a harbour as the land will be at the
## end of the turn. Our own land is a harbour as it is (a fort, the Wake-Line or Deep Wake, WickRules.harbour); land we take this
## turn by ending there is one when it has a fort, or when it holds a cold wake of ours, which relights at the stage it had. CW-6:
## a fort with a garrison, in a game with sieges, is not taken by ending there: we besiege it, and a siege camp is no harbour.
func shelter_at(pid: String) -> bool:
	var state: GameState = ai._state
	var p: Province = state.find_province(pid)
	if p == null:
		return false
	if p.owner == String(ai._fid):
		return WickRules.harbour(state, String(ai._fid), pid)
	if (p.has_fort or p.fort_level > 0) and not (state.sieges and not SiegeRules.garrison(state, pid).is_empty()):
		return true  # CW-6: a held fort isn't taken by ending there: its siege camp is no harbour (§2.2)
	var scar := own_scar(pid)
	return not scar.is_empty() and bool(MarkData.stage(String(ai._fid), int(scar.stage)).get("harbour", false))


## Whether `pid` keeps an army of ours from losing flame when it ends the turn there without a battle: a shelter at the end of the
## turn (shelter_at), or the province of a ruler of ours whose Vigil floor holds it.
func keeps_flame(pid: String) -> bool:
	return shelter_at(pid) or _floors.has(pid)


## The flame an army of ours at `flame` has after this turn's Wick step when it ends the turn at `pid` without a battle (§2.2, the
## rules' own transition, WickRules.next_flame): it keeps it in a shelter (shelter_at) and loses the idle loss elsewhere (1; the
## Red Wake's 2), a flame above the row's cap burns down to it, and a Vigil floor there lifts it.
func flame_after(pid: String, flame: int) -> int:
	return WickRules.next_flame(ai._state, String(ai._fid), flame, false, false, shelter_at(pid), false, int(_floors.get(pid, 0)))


## How far an army of ours at `flame` that ends this turn at `pid` without a battle is from running out of time (§8.2): the flame it
## would reach the nearest shelter with, walking on from `pid` (its flame after this turn's Wick step, less the idle loss for each
## turn it still ends outside one on the way), less 1. 0 or more: it keeps a flame of 1 or more and can still reach a shelter with
## one. Below 0: it can't (an army at flame 0 never can, outside Vigil).
func margin(pid: String, flame: int) -> int:
	var after := flame_after(pid, flame)
	var d := 0 if keeps_flame(pid) else int(_dist.get(pid, 99))
	return after - 1 - WickRules.idle_loss(ai._state, String(ai._fid)) * maxi(0, d - 1)


## Whether an army of ours that ends the turn at `pid` fights there: an enemy army stands there (an attack, a siege or a fort we
## storm), or a Free Holds garrison does.
func fights(pid: String) -> bool:
	return not ai._foes_at(pid).is_empty() or ai._holds.has(pid)


## Whether every army of `armies` that keeps a flame of 1 or more is in time at `pid` (margin 0 or more), or fights there. An army
## at flame 0 has nothing left to lose, so it never holds the others back.
func in_time(armies: Array, pid: String) -> bool:
	if not on or fights(pid):
		return true
	for a in armies:
		if a.flame >= 1 and margin(pid, a.flame) < 0:
			return false
	return true


## Whether `armies` ending this turn at `pid`, with no battle there, are where a burning army should be (§8.1, §8.2): `pid` keeps
## their flame (keeps_flame), or brings a fight in reach (purposeful), or is land they take while every one at flame 1 or more stays
## in time (in_time), or, for a cold group (its coldest at COLD), land they take one move from a shelter. A step that only burns
## the flame down, with no fight at its end and nothing taken, is no place to end a turn. A fight always is. A group at flame 0 ends
## a turn outside a harbour only on its way to a fight it wins (marching), or where no harbour can be reached at all.
func worth_ending(armies: Array, pid: String) -> bool:
	if not on or fights(pid):
		return true
	if not armies.any(func(a): return a.flame >= 1):
		# §8.2: at flame 0 there is no flame left to keep, but it still ends no turn outside a harbour it can reach unless it is
		# on its way to a fight it wins (only a win relights it): taking land at 0 is no reason. cwhost: nor is a harbour any
		# better than the road at 0 (it gutters in both), so a step that brings it to the host, where the next win relights it,
		# is worth ending too.
		return keeps_flame(pid) or marching(armies, pid) or not _dist.has(pid) or ((one_rival() or hosting()) and toward_host(armies, pid))
	if keeps_flame(pid) or purposeful(armies, pid) or dead_worth(armies, pid) >= DEAD_WORTH:
		return true
	if (pressing() or hosting()) and toward_host(armies, pid):
		return true  # cwhost: while we press the win, the march on the host and the rival's capital is worth the flame
	var p: Province = ai._state.find_province(pid)
	if p == null or p.owner == String(ai._fid):
		return false
	if in_time(armies, pid):
		return true
	# §8.1, §3: a cold group has no flame to keep on any step out (from COLD it ends at 0 outside a harbour whatever it takes), so
	# land it takes one move from a shelter is worth the step: the Wake grows from held land (its Wake-Line is a harbour), and the
	# shelter is a step back. Further out, only a fight in reach is (purposeful).
	var coldest := 99
	for a in armies:
		if a.flame >= 1:
			coldest = mini(coldest, a.flame)
	return coldest <= COLD and int(_dist.get(pid, 99)) <= 1


## Whether a fight is in reach of `armies` from `pid` (§8.1): one next door to `pid` (they fight it next turn, whatever their flame
## is by then: a win feeds it), or one their coldest army at flame 1 or more still reaches with a flame of 1 or more, losing the idle
## loss for each turn it ends on the way. A fight is a Free Holds garrison or a rival's army that they match by the rough guess (on
## its ground), or a rival's fort or capital (the march's objective: a siege or a storm).
func purposeful(armies: Array, pid: String) -> bool:
	var coldest := 99
	for a in armies:
		if a.flame >= 1:
			coldest = mini(coldest, a.flame)
	if coldest == 99:
		return true
	var after := flame_after(pid, coldest)
	var loss := WickRules.idle_loss(ai._state, String(ai._fid))
	for t in _fights_for(armies):
		var d: int = ai._d(pid, String(t))
		if d == 1 or (d >= 1 and after - loss * (d - 1) >= 1):
			return true
	if coldest <= COLD:
		return marching(armies, pid)
	return false


## Whether cold `armies` (§8.1: flame COLD or lower) ending at `pid` march on a fight they win, with the armies of ours that end the
## turn there too: a Free Holds garrison they beat or a rival's army they match by the rough guess on its ground, at most MARCH_REACH
## moves from `pid`. Such an army has no flame to keep
## on any march (from COLD it ends the first turn out at 0 whatever it does), and only a win lifts it, so §8.1's "a winnable fight
## in reach" is one it reaches by marching, not only one next door; at flame 0 it gutters on the way, so the march is short.
func marching(armies: Array, pid: String) -> bool:
	# CW-6: the fight is judged with the armies of ours that end the turn at `pid` with them (the main army they march beside),
	# as they will fight it: a guttering band at home has nothing to keep there (it gutters in a harbour too), and only a win
	# relights it, so it goes with a host that wins.
	for t in _wins_for(armies + ai._friends_ending_at(pid, armies)):
		var d: int = ai._d(pid, String(t))
		if d >= 1 and d <= MARCH_REACH:
			return true
	return false


## The fights `armies` win by the rough guess: every province with a Free Holds garrison or a rival's army they match on its ground
## (no fort or capital counted for its walls alone). By province id.
func _wins_for(armies: Array) -> Array:
	var out := {}
	for pid in ai._holds:
		if float(ai._ratio(armies, [ai._holds[pid]], 1.0, ai._ground_bonus(String(pid)))) >= 1.0:
			out[String(pid)] = true
	for e in ai._foes:
		if not out.has(e.location) and float(ai._ratio(armies, ai._foes_at(e.location), 1.0, ai._ground_bonus(e.location))) >= 1.0:
			out[e.location] = true
	var ids: Array = out.keys()
	ids.sort()
	return ids


## Where `armies` could have a fight (purposeful): every province with a Free Holds garrison or a rival's army they match by the rough
## guess on its ground, and every rival fort or capital that has a garrison. By province id.
func _fights_for(armies: Array) -> Array:
	var out := {}
	for pid in ai._holds:
		if float(ai._ratio(armies, [ai._holds[pid]], 1.0, ai._ground_bonus(String(pid)))) >= 1.0:
			out[String(pid)] = true
	for e in ai._foes:
		if out.has(e.location):
			continue
		var p: Province = ai._state.find_province(e.location)
		if p != null and p.owner == e.owner and (p.has_fort or p.fort_level > 0 or p.is_capital):
			out[e.location] = true
		elif float(ai._ratio(armies, ai._foes_at(e.location), 1.0, ai._ground_bonus(e.location))) >= 1.0:
			out[e.location] = true
	for f in ai._state.factions:
		var cap: Province = ai._state.find_province(f.capital) if f.id != String(ai._fid) else null
		if cap != null and cap.owner == f.id:
			out[cap.id] = true  # a rival capital: the war's end, held or not
	var ids: Array = out.keys()
	ids.sort()
	return ids


## How far `armies` ending at `pid` fall short of time, all told (0 when every one is in time): the sum of each negative margin.
func _shortfall(armies: Array, pid: String) -> int:
	var out := 0
	for a in armies:
		if a.flame >= 1:
			out += mini(0, margin(pid, a.flame))
	return out


## A place for `armies` (all standing at `here`) worth ending the turn at, instead of `dest` (where the plan sent them, which isn't):
## holding at `here` or a safe step to a neighbour that is no fight. One worth ending at (worth_ending) comes first, the nearest to
## `dest` (so the plan's intent holds), then `here`, then by id; otherwise the one that falls least short of time (in_time). `dest`
## itself when nothing in reach does better.
func better_end(armies: Array, here: String, dest: String) -> String:
	var best := dest
	var best_worth := false
	var best_short := _shortfall(armies, dest)
	var best_d := 0
	var places: Array = [here]
	places.append_array(ai._nbrs.get(here, []))
	for pid in places:
		if pid == dest:
			continue
		if pid != here and (fights(pid) or not ai._safe_at(armies + ai._friends_ending_at(pid, armies), pid)):
			continue
		var worth := worth_ending(armies, pid)
		var short := _shortfall(armies, pid)
		var d: int = ai._d(pid, dest)
		var better := false
		if worth != best_worth:
			better = worth
		elif worth:
			better = best == dest or d < best_d
		else:
			better = short > best_short
		if better:
			best = pid
			best_worth = worth
			best_short = short
			best_d = d
	return best


## Our cold wake at `pid` while it lasts (MarkRules: {"faction", "stage", "until_turn"}), or {}.
func own_scar(pid: String) -> Dictionary:
	var state: GameState = ai._state
	var scar: Dictionary = Dictionary(state.marks.get(pid, {})).get("scar", {})
	if scar.is_empty() or String(scar.get("faction", "")) != String(ai._fid):
		return {}
	return scar if MarkRules.end_clock(state) < int(scar.get("until_turn", 0)) else {}


# --- §8.1-§8.2: the cold armies ------------------------------------------------------------------------

## Our armies that are cold (flame COLD or lower) and have no job yet, grouped by where they stand: [{"loc", "armies"}], by
## province id.
func _cold_groups() -> Array:
	var by := {}
	for a in ai._mine:
		if ai._busy.has(a.id) or a.flame < 0 or a.flame > COLD:
			continue
		if not by.has(a.location):
			by[a.location] = []
		by[a.location].append(a)
	var locs: Array = by.keys()
	locs.sort()
	var out := []
	for loc in locs:
		out.append({"loc": loc, "armies": by[loc]})
	return out


## Planned after the attacks and before the field moves (§8.1, §8.2): each group of cold armies of ours, by where it stands, feeds
## its flame on a Free Holds garrison next door that it beats at the field moves' odds (the surest first), or keeps it: it holds in
## a shelter or steps along the shelters toward the front, or steps into a shelter next door, or toward the nearest one. A group
## with none of these is left to the field moves, and the guard keeps it in time there.
func cold_moves() -> void:
	if not on:
		return
	var claimed := {}
	for g in _cold_groups():
		var here: String = g.loc
		var armies: Array = g.armies
		var who := "%s (%s)" % [ai._army_names(armies), _flames_text(armies)]
		var fuel := _fuel_for(here, armies, claimed)
		if not fuel.is_empty():
			claimed[fuel.pid] = true
			for a in armies:
				ai._move(a, String(fuel.pid))
			_bump("fuel")
			ai._note("Feeding the flame: %s %s the %s at %s (%d%% to win); a win lifts the flame by 1." % [who,
				"attacks" if armies.size() == 1 else "attack", "Free Holds", ai._province_name(String(fuel.pid)), PortableMath.round_i(float(fuel.rate) * 100.0)])
			continue
		if one_rival() and not armies.any(func(a): return a.flame >= 1):
			# cwhost: at flame 0 a harbour keeps nothing (it gutters there as on the road). Mother Tallow's Vigil relights it, so it
			# goes to her when she is in reach; otherwise the field moves take it to the host, where the next win relights it.
			if _floors.has(here):
				for a in armies:
					ai._hold(a)
				_bump("vigil_relights")
				ai._note("Relighting at the Vigil: %s %s at %s, where %s floor lifts %s to flame %d at the end of the turn." % [who,
					"waits" if armies.size() == 1 else "wait", ai._province_name(here), RulerRules.current_name(ai._state, String(ai._fid)),
					"it" if armies.size() == 1 else "them", mini(int(_floors[here]), WickRules.VIGIL_MAX)])
				continue
			var vigil := vigil_near(here)
			var step: String = ai._step_toward(here, vigil, armies) if not vigil.is_empty() else ""
			if not step.is_empty():
				for a in armies:
					ai._move(a, step)
				_bump("vigil_steps")
				ai._note("Going to the Vigil: %s %s to %s, toward %s at %s, whose floor relights an army at flame 0." % [who,
					"goes" if armies.size() == 1 else "go", ai._province_name(step), RulerRules.current_name(ai._state, String(ai._fid)),
					ai._province_name(vigil)])
				continue
			if not host_dest.is_empty() or not String(ai._objective_for(here)).is_empty():
				continue  # left to the field moves: it marches with the host (worth_ending, toward_host)
		if shelter_at(here) or _floors.has(here):
			continue  # left to the field moves, so it masses with the armies there; keep_in_time keeps its flame
		if marching(armies, here):
			continue  # §8.1: on its way to a fight it wins: the field moves take it on, and a win relights it
		var home := _home_step(here, armies)
		if home.is_empty():
			continue
		for a in armies:
			ai._move(a, home)
		_bump("home_steps")
		ai._note("Heading home in time: %s %s to %s, %s, with no fight in reach to win." % [who,
			"goes" if armies.size() == 1 else "go", ai._province_name(home),
			("a harbour, to keep the flame" if armies.any(func(a): return a.flame >= 1) else "a harbour, to wait for a fight it wins") \
				if shelter_at(home) or _floors.has(home) else "toward the nearest harbour"])


## The best fight next door for cold `armies` at `here` (§8.1): a province with a Free Holds garrison that no other group claimed,
## that they beat together at AIPlayer.HOLD_ATTACK_RATE or better (the field moves' odds), with no enemy army in it. The surest
## first, then the richest, then by id. {"pid", "rate"}, or {}.
func _fuel_for(here: String, armies: Array, claimed: Dictionary) -> Dictionary:
	var best := {}
	for n in ai._nbrs.get(here, []):
		if claimed.has(n) or not ai._holds.has(n) or not ai._foes_at(n).is_empty():
			continue
		if DefenseRules.no_spoils and DefenseData.is_levy(ai._holds[n].id):
			continue  # the diagnosis switch: a levy is no fuel
		var rate: float = ai._hold_rate(armies, n)
		if rate < ai._risk(float(AIPlayer.HOLD_ATTACK_RATE[ai._level])):
			continue
		var p: Province = ai._state.find_province(n)
		if best.is_empty() or rate > float(best.rate) + 0.0001 or (absf(rate - float(best.rate)) <= 0.0001 and p.income > int(best.income)):
			best = {"pid": n, "rate": rate, "income": p.income}
	return best


## Away from any shelter: a safe step into a shelter next door, else one step closer to the nearest shelter (ties: by id). "" when
## there is no safe step that helps.
func _home_step(here: String, armies: Array) -> String:
	var best := ""
	var best_d := int(_dist.get(here, 99))
	for n in ai._nbrs.get(here, []):
		if fights(n) or not ai._safe_at(armies + ai._friends_ending_at(n, armies), n):
			continue
		var d := 0 if shelter_at(n) or _floors.has(n) else int(_dist.get(n, 99))
		if d < best_d:
			best = n
			best_d = d
	return best


static func _coldest(armies: Array) -> int:
	var out := 99
	for a in armies:
		if a.flame >= 0:
			out = mini(out, a.flame)
	return out


## The last word on every army of ours that keeps a flame (§8.2), after every other part of the plan: one that ends the turn out
## of time where a place in reach does better (worth_ending) goes there instead (better_end), with the armies it stands with.
## A fight, a siege, a sally and the armies kept home are left as they are.
func guard() -> void:
	if not on:
		return
	var groups := {}  # "<location>|<destination>" -> armies
	var keys := []
	for a in ai._mine:
		if a.flame < 1 or _committed(a):
			continue
		var dest: String = String(ai._moves.get(a.id, a.location))
		var key := "%s|%s" % [a.location, dest]
		if not groups.has(key):
			groups[key] = []
			keys.append(key)
		groups[key].append(a)
	for key in keys:
		var armies: Array = groups[key]
		var here: String = armies[0].location
		var dest: String = String(ai._moves.get(armies[0].id, here))
		var to := keep_in_time(armies, here, dest)
		if to == dest:
			continue
		for a in armies:
			ai._move(a, to)


## Where `armies` (all at `here`, the plan sending them to `dest`) end the turn so they stay in time (§8.2): `dest` when they are in
## time there or nothing in reach does better, otherwise better_end's place, with a note saying why. AIPlayer._field_moves asks it
## for each group of ours, and guard for every army the other parts of the plan placed.
func keep_in_time(armies: Array, here: String, dest: String) -> String:
	if not on or worth_ending(armies, dest):
		return dest
	var to := better_end(armies, here, dest)
	if to == dest:
		return dest
	var it := "it" if armies.size() == 1 else "they"
	var rather := "hold at %s" % ai._province_name(dest) if dest == here else "go on to %s" % ai._province_name(dest)
	var what := "%s (%s) %s %s rather than %s" % [ai._army_names(armies), _flames_text(armies), "holds at" if to == here else "turns to",
		ai._province_name(to), rather]
	if not in_time(armies, dest):
		_bump("home_in_time")
		ai._note("Home in time: %s: from there %s could no longer reach a harbour before %s flame burns out." % [what, it,
			"its" if armies.size() == 1 else "their"])
	else:
		_bump("harbour_holds" if to == here and keeps_flame(to) else "flame_kept")
		ai._note("Keeping the flame: %s: %s would burn its flame down there with no fight in reach to win%s." % [what, it,
			"" if not keeps_flame(to) else ", and %s keeps it" % ai._province_name(to)])
	return to


## Whether `a` has a job the flame doesn't overrule: it fights where it ends the turn (fights), it holds the capital (a harbour),
## or a siege job of AISieges (a sally, a storm, a siege kept).
func _committed(a: Army) -> bool:
	var dest: String = String(ai._moves.get(a.id, a.location))
	if fights(dest) or dest == String(ai._me.capital):
		return true
	return ai._state.sieges and ai._sieges.engaged(a)


## Whether `armies` keep a flame that a turn of waiting at `pid` without a battle burns down (§2.2: a siege camp is no harbour): an
## army of ours with regulars for the flame to touch ends a siege turn at `pid` outside every harbour of ours, so it loses the
## idle loss, or gutters at 0. AISieges storms sooner for it. False for a faction that keeps no flame.
func burns_waiting(armies: Array, pid: String) -> bool:
	if not on or WickRules.harbour(ai._state, String(ai._fid), pid) or _floors.has(pid):
		return false
	return armies.any(func(a): return WickRules.carries_flame(a) and a.units.any(func(u): return not u.type.summoned and u.type.trait_id != AutoBattleResolver.MAGE))


# --- §8.3: where recruits go ----------------------------------------------------------------------------

## The army a recruit of `ut` made at `place` names (RecruitOrder.into, §2.1), so it never cools a hot army and never joins a
## guttering one: "" for a faction that keeps no flame, a commander (it cools nothing), a siege engine or a recruit with the ruler;
## otherwise the lowest-id army of ours that stands at `place` and holds there this turn at exactly the start flame, or a new army
## of its own there (RecruitOrder.NEW_PREFIX and the place's id: one new army a place a turn). `place` "" is the capital.
func into_for(place: String, ut: UnitType) -> String:
	if not on or ut == null or ut.is_commander or SiegeRules.is_engine(ut) or place == RecruitOrder.AT_RULER:
		return ""
	var at: String = place if not place.is_empty() else String(ai._me.capital)
	var start := WickRules.start_flame(ai._state, String(ai._fid))
	for a in ai._mine:  # sorted by id
		if a.location == at and not ai._moves.has(a.id) and a.flame == start:
			return a.id
	return RecruitOrder.NEW_PREFIX + at


## Names the army recruit `order` (of `ut`, made at `place`, a province id) joins: into_for's choice, kept only when the rules accept
## it as it is given (TurnResolver.check_into, the check OrderBook makes); otherwise the order joins as it always did.
func name_army(order: RecruitOrder, place: String, ut: UnitType) -> void:
	if not on or order.is_with_ruler():
		return
	order.into = into_for(place, ut)
	if not order.into.is_empty() and not TurnResolver.check_into(ai._state, String(ai._fid), order, place).is_empty():
		order.into = ""


## The note for this turn's recruits at `place` that form a new army (§8.3, `orders` the recruit orders so far): which hot army of
## ours there they keep from cooling, or which guttering one they keep out of. "" when none forms a new army, or no army of ours
## holds there (a new army is all there could be).
func recruit_note(orders: Array, place: String) -> String:
	if not on:
		return ""
	var group := RecruitOrder.NEW_PREFIX + place
	if not orders.any(func(o): return o is RecruitOrder and o.into == group):
		return ""
	var there: Array = ai._mine.filter(func(a): return a.location == place and not ai._moves.has(a.id) and a.flame >= 0)
	if there.is_empty():
		return ""
	var start := WickRules.start_flame(ai._state, String(ai._fid))
	var hot := there.filter(func(a): return a.flame > start)
	_bump("new_armies")
	if not hot.is_empty():
		return "Recruits at %s form a new army at flame %d: joining %s (%s) would cool %s to flame %d." % [ai._province_name(place), start,
			ai._army_names(hot), _flames_text(hot), "it" if hot.size() == 1 else "them", start]
	var cold := there.filter(func(a): return a.flame < start)
	return "Recruits at %s form a new army at flame %d: %s %s at flame %d, and recruits who joined %s would burn as low." % [
		ai._province_name(place), start, ai._army_names(cold), "burns" if cold.size() == 1 else "burn", _coldest(cold),
		"it" if cold.size() == 1 else "them"]


# --- §8.4: Harvest ------------------------------------------------------------------------------------

## Where our ruler goes to fight for Harvest this turn (§8.4), or "": a ruler of ours with Harvest, in the field (AIPlayer's "field"
## role), goes to a province our armies attack this turn that it can reach in one move, a rival's army before a Free Holds garrison
## (a win over a player raises more), then by id. AIPlayer._ruler_spot still decides whether the odds allow it.
func harvest_fight() -> String:
	if not on or ai._ruler == null:
		return ""
	var f: Faction = ai._me
	if String(RulerRules.ruler_data(f.ruler_type).get("ability", "")) != "harvest":
		return ""
	var here: String = ai._ruler.location
	var best := ""
	var best_player := false
	var targets := {}
	for id in ai._moves:
		targets[String(ai._moves[id])] = true
	var pids: Array = targets.keys()
	pids.sort()
	for pid in pids:
		if pid != here and not ai._nbrs.get(here, []).has(pid):
			continue
		var player: bool = not ai._foes_at(pid).is_empty()
		if not player and not ai._holds.has(pid):
			continue
		if best.is_empty() or (player and not best_player):
			best = pid
			best_player = player
	if not best.is_empty():
		_bump("harvest_fights")
	return best


## Why Harvest is worth the fight, from its data: "a win there raises Wickwardens from the dead (Harvest)".
func harvest_words() -> String:
	var ability := RulerRules.ability_data(ai._me.ruler_type)
	var ut := TurnResolver.recruitable_type(ai._me, String(ability.get("unit", "")))
	return "a win there raises %s from the dead (%s)" % [ut.name if ut != null else "the dead", String(ability.get("name", "Harvest"))]


# --- 12-22: the dead on the land (DeadRules) ---------------------------------------------------------------

## How many of the dead rise at `pid` this turn if an army of ours ends it there and no other of ours already does: 0 in a game whose
## rules leave none on the land.
func _rising_at(pid: String, armies: Array = []) -> int:
	if not on or not DeadRules.lies(ai._state) or DeadRules.count_at(ai._state, pid) <= 0:
		return 0
	return mini(DeadRules.count_at(ai._state, pid), DeadRules.raise_limit(ai._state, pid, "", DeadRules.fighters_in(armies) if not armies.is_empty() else -1))


## What one that rises is worth now, by its price.
func risen_worth() -> float:
	return RISEN_WORTH * clampf(float(DEAD_TOO_DEAR - DeadRules.body_cost(ai._state)) / float(DEAD_TOO_DEAR - DEAD_FAIR), 0.0, 1.0)


## What ending the turn at `pid` for the dead is worth to `armies`, in the field moves' units: the ones that rise, less the flame the
## wait costs outside a harbour. An army at flame 0 has none left to lose.
func dead_worth(armies: Array, pid: String) -> float:
	var rising := _rising_at(pid, armies)
	if rising <= 0:
		return 0.0
	var cools := not keeps_flame(pid) and armies.any(func(a): return a.flame >= 1)
	return risen_worth() * rising - (COOL_WORTH * WickRules.idle_loss(ai._state, String(ai._fid)) if cools else 0.0)


## Where the group `g` goes for the dead this turn, or "": it stays among them, or steps into land of ours next door where they lie,
## when that is worth more than its best capture (`capture_score`, 0 with none) and it is safe there. Not while we press the win.
func dead_step(g: Dictionary, capture_score: float) -> String:
	if not on or not DeadRules.lies(ai._state) or pressing():
		return ""
	var here: String = g.loc
	var best := ""
	var best_worth := maxf(DEAD_WORTH, capture_score) - 0.0001
	for pid in [here] + ai._nbrs.get(here, []):
		var p: Province = ai._state.find_province(pid)
		if p == null or fights(pid) or (pid != here and p.owner != String(ai._fid)):
			continue
		if pid != here and not ai._friends_ending_at(pid, g.armies).is_empty():
			continue  # an army of ours raises them already
		var worth := dead_worth(g.armies, pid)
		if worth > best_worth + 0.0001 and ai._safe_at(g.armies, pid):
			best = pid
			best_worth = worth
	if best.is_empty():
		return ""
	_bump("dead_stays" if best == here else "dead_steps")
	ai._note("%s %s for the dead: %d lie there, and %d rise at the end of the turn." % ["Waiting at" if best == here else "Going to",
		ai._province_name(best), DeadRules.count_at(ai._state, best), _rising_at(best, g.armies)])
	return best


## The gold our planned moves need for the dead that will rise at their ends (DeadRules.body_cost), kept back from the recruits: a body
## is half the price of a soldier bought. 0 where they are free, or none lie.
func dead_gold() -> int:
	if not on or DeadRules.body_cost(ai._state) <= 0 or DeadRules.body_cost(ai._state) > DEAD_KEEP_BACK:
		return 0
	var ends := {}
	for a in ai._mine:
		ends[String(ai._moves.get(a.id, a.location))] = true
	var n := 0
	for pid in ends:
		if not fights(pid):
			n += _rising_at(pid, ai._mine.filter(func(a): return String(ai._moves.get(a.id, a.location)) == pid))
	return n * DeadRules.body_cost(ai._state)


## The other side: whether `g` stays where it stands to bury the dead before a Candlewake army near it raises them.
func bury_here(g: Dictionary) -> bool:
	if not against or not DeadRules.lies(ai._state) or DeadRules.count_at(ai._state, String(g.loc)) < BURY_MIN:
		return false
	var who := DeadRules.raiser(ai._state)
	if not ai._foes.any(func(a): return a.owner == who and ai._d(a.location, String(g.loc)) <= BURY_REACH):
		return false
	_bump("burials")
	ai._note("Burying the %d dead at %s before the Candlewake raise them." % [DeadRules.count_at(ai._state, String(g.loc)), ai._province_name(String(g.loc))])
	return true


# --- §8.6: the Wake -------------------------------------------------------------------------------------

## What a capture of `p` is worth on top of the field moves' value (§8.1, §8.6): FUEL_WORTH when it is a fight (a Free Holds
## garrison), and RELIGHT_WORTH when it holds a cold wake of ours, which relights at once. 0 for a faction that keeps no flame.
func capture_bonus(p: Province) -> float:
	if not on or p == null:
		return 0.0
	var out := 0.0
	if ai._holds.has(p.id) and not (DefenseRules.no_spoils and DefenseData.is_levy(ai._holds[p.id].id)):
		out += FUEL_WORTH
	if not own_scar(p.id).is_empty():
		out += RELIGHT_WORTH
	out += risen_worth() * _rising_at(p.id)  # 12-22: the dead that lie there
	return out


## The capture note when `p` holds a cold wake of ours (§3.4's words): "" otherwise.
func relight_note(p: Province) -> String:
	if not on or p == null:
		return ""
	var scar := own_scar(p.id)
	if scar.is_empty():
		return ""
	_bump("relights")
	return "Retaking %s first: our cold wake there relights at once, at %s." % [p.name, MarkRules.stage_name(String(ai._fid), int(scar.stage))]


# --- §8.8: against the Candlewake ----------------------------------------------------------------------

## What attacking rival armies `held` (all at one province) is worth for their flame (§8.8): GUTTER_WORTH when one burns at 0,
## COLD_WORTH when one burns at 1, else 1. Only a flame we can see counts (under fog a glimpsed army's is unknown, -1). 1 in a game
## where no rival keeps a flame.
func target_weight(held: Array) -> float:
	if not against:
		return 1.0
	var low := 99
	for e in held:
		if e.flame >= 0:
			low = mini(low, e.flame)
	if low == 0:
		return GUTTER_WORTH
	if low == 1:
		return COLD_WORTH
	return 1.0


## Whether to wait out the hot rival armies `held` at `pid` rather than attack them at odds `rate` (§8.8), with the note that
## says why, or "": a rival army at flame HOT or more (in sight) that stands outside every harbour of its own (WickRules.harbour:
## a fort it owns, its Wake-Line or Deep Wake, or a cold wake of its own, which still shelters it) loses the idle loss at the end
## of the turn when it fights no battle, so unless the odds are WAIT_SURE or better a battle now only feeds it. One in a harbour
## keeps its flame however long we wait, so it is never waited out.
func wait_out(pid: String, held: Array, rate: float) -> String:
	if not against or rate >= WAIT_SURE:
		return ""
	var hot := held.filter(func(e): return e.flame >= HOT)
	if hot.is_empty():
		return ""
	for e in hot:
		if WickRules.harbour(ai._state, e.owner, pid):
			return ""
	var top := 0
	for e in hot:
		top = maxi(top, e.flame)
	var after := maxi(0, top - WickRules.idle_loss(ai._state, String(hot[0].owner)))
	_bump("waits")
	return "Waiting out the flame: %s at %s %s at flame %d outside any harbour; with no battle it drops to flame %d at the end of the turn, and our odds now are only %d%%." % [
		ai._army_names(hot), ai._province_name(pid), "burns" if hot.size() == 1 else "burn", top, after, PortableMath.round_i(rate * 100.0)]


## Our free group `g` ({"loc", "armies"}) against a hot rival army (§8.8): when a rival's army at flame HOT or more, in sight, can
## reach `g`'s province this turn and our odds there as defender (AIPlayer._defense_rate, the forecast) are under DENY_WIN, the
## group denies it the battle. It goes to a fort of ours next door that holds at DENY_WIN or better against what can reach it, else
## to the neighbour out of every hot army's reach where it is safest (the friends that end there with it against the threats next
## to it; ties: nearer our capital, then by id). "" when it holds well enough, or there is nowhere to go.
func deny_step(g: Dictionary) -> String:
	if not against:
		return ""
	var here: String = g.loc
	var armies: Array = g.armies
	var threats: Array = ai._threats_to(here)
	var hot := threats.filter(func(e): return e.flame >= HOT)
	if hot.is_empty():
		return ""
	var rate: float = ai._defense_rate(here, armies, threats)
	if rate >= DENY_WIN:
		return ""
	var fort := ""
	var away := ""
	var away_ratio := -1.0
	var cap: String = String(ai._me.capital)
	for n in ai._nbrs.get(here, []):
		var p: Province = ai._state.find_province(n)
		if p == null or not ai._foes_at(n).is_empty() or ai._holds.has(n):
			continue
		var near: Array = ai._threats_to(n)
		var friends: Array = armies + ai._friends_ending_at(n, armies)
		if p.owner == String(ai._fid) and (p.has_fort or p.fort_level > 0) and fort.is_empty():
			if near.is_empty() or float(ai._defense_rate(n, friends, near)) >= DENY_WIN:
				fort = n
				continue
		if near.any(func(e): return e.flame >= HOT):
			continue
		var r := 99.0 if near.is_empty() else float(ai._ratio(friends, near, ai._ground_bonus(n), 1.0))
		var better := r > away_ratio + 0.0001
		if not better and absf(r - away_ratio) <= 0.0001:
			better = int(ai._d(n, cap)) < int(ai._d(away, cap)) or (int(ai._d(n, cap)) == int(ai._d(away, cap)) and n < away)
		if better:
			away = n
			away_ratio = r
	var to := fort if not fort.is_empty() else away
	if to.is_empty():
		return ""
	_bump("denials")
	var flames := []
	for e in hot:
		flames.append(e.flame)
	# A hot army in a harbour of its own (a cold wake too) keeps its flame while it waits: denied, it only gets no battle to feed it.
	var sheltered := hot.all(func(e): return WickRules.harbour(ai._state, e.owner, e.location))
	var it := "it" if hot.size() == 1 else "they"
	var waiting := "%s %s %s flame in %s harbour, but no battle feeds it" % [it, "keeps" if hot.size() == 1 else "keep",
		"its" if hot.size() == 1 else "their", "its" if hot.size() == 1 else "their"] if sheltered else "%s %s down waiting" % [it,
		"burns" if hot.size() == 1 else "burn"]
	ai._note("Denying the battle: %s at %s %s at flame %d and could attack %s, where we would win only %d%%; %s %s to %s%s, so %s." % [
		ai._army_names(hot), ai._places_text(hot), "burns" if hot.size() == 1 else "burn", flames.max(), ai._province_name(here),
		PortableMath.round_i(rate * 100.0), ai._army_names(armies), "pulls back" if armies.size() == 1 else "pull back", ai._province_name(to),
		", behind its walls" if to == fort else ", out of its reach", waiting])
	return to


# --- cwhost: pressing the win, and the host ---------------------------------------------------------------

## Whether one rival is left in the game (cwhost): every rule of the host (merges, pressing, the cold army's march) plays only
## then. In a game of three they handed the war to the third side (60 games on Noonfork: the Crown won 52%, the Clans 20%), so
## there the computer plays as before until a rival is out.
func one_rival() -> bool:
	if ai == null:
		return false
	var n := 0
	for f in ai._sorted_factions():
		if f.id != String(ai._fid):
			n += 1
	return n == 1


## 12-24 (docs/cloud-run-1223-ai.md), games of three: from this turn on a people that keeps a flame gathers to three stacks (the capital's
## garrison, one host, one second band) and its host marches at a rival it can beat every turn it is not mending. 0: never. The bench sets
## it (ASCENDANT_HOSTFROM).
const HOST_BEATS := 1.4  # host_target: the rough strength ratio that is a likely win (AIPlayer._rate_from_ratio: 66%)
static var host_from := 0
## Where the host marches this turn while hosting (host_target), or "".
var host_goal := ""


func hosting() -> bool:
	return on and host_from > 0 and ai != null and ai._level != "easy" and ai._state.current_turn + 1 >= host_from and not one_rival()


## The rival province the host `armies` at `here` marches at: the nearest one it could take by the rough guess, whatever stands there and
## next door counted (AISieges.feasible for a fort), the richest of those as near, then by id. "" when it beats nothing.
func host_target(here: String, armies: Array) -> String:
	var best := ""
	var best_d := 1 << 30
	var best_gold := -1
	for p in ai._sorted_provinces():
		if p.id == here or p.owner == String(ai._fid) or (p.owner.is_empty() and ai._foes_at(p.id).is_empty()):
			continue
		var d: int = ai._d(here, p.id)
		if d > best_d or (d == best_d and p.income <= best_gold):
			continue
		if ai._state.sieges and p.fort_level > 0 and not SiegeRules.garrison(ai._state, p.id).is_empty():
			if not ai._sieges.feasible(p.id, armies):
				continue
		else:
			var foes: Array = ai._foes_at(p.id) + ai._foes_next_to(p.id)
			if not foes.is_empty() and float(ai._ratio(armies, foes, 1.0, ai._ground_bonus(p.id))) < HOST_BEATS:
				continue
		best = p.id
		best_d = d
		best_gold = p.income
	return best


## Whether we press the win this turn (cwhost): one rival is left in the game (in a game of three, pressing one rival hands the
## war to the other), our armies are at least PRESS_RATIO times the strength (the rough guess, which
## counts the flame) of every rival's armies we can see, we hold at least PRESS_LAND of the provinces, and it is turn PRESS_TURN or later. Then the
## flame is worth less than the war, and the host marches and storms (press_words says why). False for a faction with no flame.
func pressing() -> bool:
	return on and not _press.is_empty()


## Why we press the win, for the notes: "our 120 fighters are 1.8 times the strength of the Aurel Crown's 40 fighters we can see,
## and we hold 11 of 14 provinces".
func press_words() -> String:
	return _press


func _read_press() -> String:
	var state: GameState = ai._state
	if state.current_turn < PRESS_TURN:
		return ""
	var fid := String(ai._fid)
	var held := 0
	for p in state.provinces:
		if p.owner == fid:
			held += 1
	if float(held) < PRESS_LAND * float(state.provinces.size()):
		return ""
	if not one_rival():
		return ""
	var ours: int = ai._units(ai._mine).size()
	var words := []
	for f in ai._sorted_factions():
		if f.id == fid:
			continue
		var theirs: Array = ai._foes.filter(func(e): return e.owner == f.id)
		var ratio: float = ai._ratio(ai._mine, theirs, 1.0, 1.0)
		if ratio < PRESS_RATIO:
			return ""
		words.append("%.1f times the strength of the %s's %d fighters we can see" % [minf(ratio, 9.9), f.faction_name, ai._units(theirs).size()])
	if words.is_empty():
		return ""
	return "our %d fighters are %s, and we hold %d of %d provinces" % [ours, RulerRules._and_list(words), held, state.provinces.size()]


## cwhost: our free armies next to `pid` that join a siege or a storm of it while we press the win (pressing): every one, when
## `pid` is a rival capital. [] otherwise, so a siege is judged as before.
func press_joiners(pid: String) -> Array:
	if not pressing() or not ai._is_enemy_capital(pid):
		return []
	return ai._free_next_to(pid)


## cwhost, pressing the win: the step for the host (the main free group `g`, {"loc", "armies"}; `is_main`) toward the rival
## capital `objective`: to the capital
## itself when our siege there holds this turn (AISieges kept it), else a neighbour nearer it with no enemy army in it, where the
## group and the friends ending there at least match what can reach it (the march need not wait for the usual margin: our
## reserves keep coming). Ties by id. "" when we don't press, or there is no such step.
func press_step(g: Dictionary, objective: String, is_main: bool) -> String:
	if not is_main or not pressing() or objective.is_empty() or not ai._is_enemy_capital(objective):
		return ""  # the host marches; a band follows the host (toward_host), never on its own
	var here: String = g.loc
	var armies: Array = g.armies
	var d_here: int = ai._d(here, objective)
	if d_here <= 0:
		return ""
	if d_here == 1:
		return objective if ai._state.sieges and ai._sieges._kept.has(objective) else ""
	for n in ai._nbrs.get(here, []):
		if int(ai._d(n, objective)) != d_here - 1 or not ai._foes_at(n).is_empty() or ai._holds.has(n):
			continue
		var friends: Array = armies + ai._friends_ending_at(n, armies)
		var threats: Array = ai._threats_to(n)
		if threats.is_empty() or float(ai._ratio(friends, threats, ai._ground_bonus(n), 1.0)) >= 1.0:
			_bump("press_steps")
			ai._note("Pressing the win: %s %s from %s to %s, on the way to %s; %s." % [ai._army_names(armies),
				"marches" if armies.size() == 1 else "march", ai._province_name(here), ai._province_name(n), ai._province_name(objective), _press])
			return n
	return ""


## Whether ending the turn at `pid` brings `armies` (all in one province) to the host (cwhost): `pid` is where the main host
## ends the turn (host_dest), or a step nearer it, or a step nearer the host's goal: the rival capital we march on.
func toward_host(armies: Array, pid: String) -> bool:
	if armies.is_empty():
		return false
	var here: String = armies[0].location
	for target in [host_dest, host_goal if hosting() else String(ai._objective_for(here))]:
		if not String(target).is_empty() and (pid == target or int(ai._d(pid, target)) < int(ai._d(here, target))):
			return true
	return false


## The province of a Vigil floor of ours (Mother Tallow) nearest `here`, within VIGIL_REACH moves (ties by id), or "".
func vigil_near(here: String) -> String:
	var best := ""
	var ids: Array = _floors.keys()
	ids.sort()
	for pid in ids:
		var d: int = ai._d(here, String(pid))
		if d <= VIGIL_REACH and (best.is_empty() or d < int(ai._d(here, best))):
			best = String(pid)
	return best


# --- cwhost: one host, not many bands ------------------------------------------------------------------

## The merges of this turn (MusterOrders, in order), planned on the plan's state before anything else: in each province of the
## field (not our capital or a fort of ours, whose garrisons are kept army by army), our armies at one flame join the biggest of them (a merge takes the lower flame, so this costs nothing); then a band hotter than
## the biggest army there that burns (flame 1 or more) joins it when it is one flame hotter and at most SMALL_BAND of its size,
## or at any flame while we keep more than ARMIES_PER_LAND armies for each province we hold. Never flame 0 with a burning army,
## never an army under a blessing (it would lose it), never two commanders into one army. Each order is checked with
## MusterRules on the board the earlier ones leave. [] for a faction that keeps no flame. Its note says what it did.
func merges() -> Array:
	if not on or not (one_rival() or hosting()):
		return []
	var state: GameState = ai._state
	var fid := String(ai._fid)
	var board := state.deep_copy([])
	if board == null:
		return []
	var held := 0
	for p in state.provinces:
		if p.owner == fid:
			held += 1
	var count := 0
	var by := {}
	for a in ai._mine:  # sorted by id; the ruler's army is never in it
		if a.flame < 0 or not WickRules.carries_flame(a):
			continue
		count += 1
		if not by.has(a.location):
			by[a.location] = []
		by[a.location].append(a)
	var crowded := float(count) > ARMIES_PER_LAND * float(maxi(1, held))
	var out := []
	var joined := 0
	var cooled := 0
	var places := []
	var locs: Array = by.keys()
	locs.sort()
	for loc in locs:
		var at: Province = state.find_province(String(loc))
		if at == null or (at.owner == fid and (at.is_capital or at.has_fort or at.fort_level > 0)):
			continue  # our capital and forts keep their garrisons army by army (the smallest set that holds), so bands stay there
		var here: Array = by[loc].filter(func(a): return MagicRules.blessing_of(state, a.id).is_empty())
		if here.size() < 2:
			continue
		# Biggest first (then by id): the host of each flame, and the host of the province.
		here.sort_custom(func(x, y): return x.units.size() > y.units.size() or (x.units.size() == y.units.size() and x.id < y.id))
		var hosts := {}  # flame -> the army that band of that flame joins
		var host_cmd := {}  # army id -> whether it has (or gets) a commander
		var left := []  # one army a flame, after the same-flame merges
		var n0 := out.size()
		for a in here:
			if not hosts.has(a.flame):
				hosts[a.flame] = a
				host_cmd[a.id] = a.commander != null
				left.append(a)
				continue
			var h: Army = hosts[a.flame]
			if _merge_into(board, a, h, host_cmd, out):
				joined += 1
		# Across flames: into the biggest burning host here, never at flame 0.
		var top: Army = null
		for a in left:
			if a.flame >= 1 and (top == null or a.units.size() > top.units.size()):
				top = a
		if top != null:
			var tops := _units_after(board, top)
			for a in left:
				if a == top or a.flame <= top.flame:
					continue
				var size := _units_after(board, a)
				var small: bool = a.flame - top.flame <= 1 and float(size) <= SMALL_BAND * float(tops)
				if not (small or crowded):
					continue
				if _merge_into(board, a, top, host_cmd, out):
					joined += 1
					cooled += 1
		if out.size() > n0:
			places.append(ai._province_name(String(loc)))
	if out.is_empty():
		return []
	_bump("merges", out.size())
	var tail := " (%d of them give up a flame or more to march as one)" % cooled if cooled > 0 else " at the same flame, which costs nothing"
	ai._note("Gathering the host: %d %s join%s the biggest army where %s at %s%s; one host moves and fights as one." % [joined,
		"army" if joined == 1 else "armies", "s" if joined == 1 else "", "it stands" if joined == 1 else "they stand",
		RulerRules._and_list(places.slice(0, 3)) + ("" if places.size() <= 3 else " and %d more places" % (places.size() - 3)), tail])
	return out


## Merges `a` into `h` on `board` (the plan's copy, the earlier merges done) when MusterRules allows it and it leaves no
## commander behind; appends the order to `out`. Whether it did.
func _merge_into(board: GameState, a: Army, h: Army, host_cmd: Dictionary, out: Array) -> bool:
	if a.commander != null and bool(host_cmd.get(h.id, false)):
		return false  # two commanders: the second would stay behind as an army of its own
	var order := MusterOrder.merge(a.id, h.id)
	if not MusterRules.apply(board, String(ai._fid), order).ok:
		return false
	if a.commander != null:
		host_cmd[h.id] = true
	out.append(order)
	return true


## The units of `a` as it stands on `board` (after the merges planned so far).
static func _units_after(board: GameState, a: Army) -> int:
	var b: Army = board.find_army(a.id)
	return b.units.size() if b != null else a.units.size()


# --- words and counters ---------------------------------------------------------------------------------

## "flame 1", "flames 0 and 1": the flames of `armies`.
static func _flames_text(armies: Array) -> String:
	var flames := []
	for a in armies:
		if a.flame >= 0 and not flames.has(a.flame):
			flames.append(a.flame)
	flames.sort()
	if flames.size() == 1:
		return "flame %d" % flames[0]
	return "flames %s" % RulerRules._and_list(flames.map(func(f): return str(f)))


func _bump(key: String, by: int = 1) -> void:
	ai._stats[key] = int(ai._stats.get(key, 0)) + by
