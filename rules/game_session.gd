class_name GameSession
extends RefCounted
## Hotseat game flow for M1 (#7) and the win condition (#8). Pure rules code: no nodes, no scenes.
## The UI (handoff screen, turn report panel, battle report viewer, victory screen) drives this
## object; everything here is deterministic from the starting state, the seat order and the game
## seed, so a whole game can be replayed from record().
##
##   var session := GameSession.new(GameState.new(seed), ["kingdom", "beasts"], seed)
##
## Phases (phase()):
##   ORDERS     the current player (current_player()) queues orders with queue_move / queue_recruit /
##              queue_order and withdraws them with cancel_order. Orders are checked by OrderBook, so a
##              rejection carries the rules code's plain-language reason. Only the current player's
##              orders are visible (current_orders()); nothing returns another player's pending orders.
##   HANDOFF    after end_turn(): the UI hides the map and orders and shows handoff_text()
##              ("Pass the computer to player 2, who plays Thornmane Clans."). acknowledge_handoff()
##              (alias begin_turn()) starts that player's ORDERS phase.
##   GAME_OVER  a capital fell and at most one faction stands (VictoryCheck). victory() has the summary; every action is
##              rejected.
##   INVALID    the session could not start; setup_errors() says why; every action is rejected.
##
## Three seats (the owner's 12-09 ask, on a map with three capitals): a seat whose faction is out (EliminationRules) is skipped
## from the turn after it went out: it never gives orders again, the game goes on until one faction stands (VictoryCheck).
##
## Turn cycle: seat 1 ORDERS -> end_turn -> HANDOFF -> seat 2 ORDERS -> ... -> the last seat's
## end_turn resolves the turn (TurnResolver.resolve with every seat's orders, the turn seed and the
## battle resolver) -> turn_report() holds the new events -> HANDOFF to seat 1, or GAME_OVER.
## Actions return "" when they worked, otherwise a plain-language reason to show the player.
##
## Turn seeds: turn_seed(game_seed, turn) = game_seed * 1000003 + turn, where `turn` is the state's
## current_turn before resolving (0 for the first turn). This is TurnResolver.seed_for_turn's formula,
## so when the game seed equals the state's seed_value both give the same seed. 64-bit overflow wraps,
## which is deterministic.
##
## Turn report: the events TurnResolver.resolve returned for the last resolved turn (each has "type",
## "phase", "provinces" to focus the map, "text", "codex"), plus, on the final turn, one "game_over"
## event in phase "victory" carrying the victory summary text.
##
## Computer seats (#35, design/M2_RULER.md 6.2): the optional `computer_seats` ({faction id: "easy" or
## "normal"}) marks seats the computer plays; every other seat is human. The session itself never runs
## the AI: AISeat (ai/ai_seat.gd) plays a computer seat's ORDERS phase through the same queue_order /
## end_turn calls a person uses, so the same checks apply and its orders land in history() like anyone's.
## Handoffs happen only where a cover is needed: before a human seat, and only when the game has more
## than one human seat. Otherwise end_turn() (and the resolution) go straight to the next seat's ORDERS
## phase. With no computer seats every seat is human, so a hotseat game flows exactly as before.
## Temperaments (#184): the optional `computer_temperaments` ({faction id: "normal" or "aggressive"}) gives a computer
## seat its style; AISeat hands it to the seat's AIPlayer. Only seats that play one other than "normal" are kept (and
## recorded, as "temperaments"), so a game whose computers all play "normal" is the same game, record and all, as one
## started without them.
##
## Saved games (SaveGame): a save holds record(); from_record() turns it back into a playable session at
## the start of the saved turn (a game with two people behind the handoff cover). Orders queued during a
## turn are not in record(), so they are not saved.
##
## Fog of war (M5-1, design/M5_MAGIC_FOG.md §2.1, §2.5-§2.8): truth stays behind named doors. Every player-facing
## surface and the computer read the per-viewer accessors: state_for(viewer) (alias view_state), turn_report_for,
## view_before, memory and intel. With fog off, state_for returns state() and turn_report_for returns turn_report(),
## so nothing changes. With fog on, each seat's memory and intel are kept up after every resolved turn (FogRules
## remember and learn) and rebuilt by the replay from_record() already runs, so a save holds no new keys; views and
## filtered reports are built when asked and cached until the next turn resolves. The truth accessors are state(),
## turn_report(), battle_events(), builds(), record(), history() and victory(); FogRules.OBSERVER sees the truth
## through the per-viewer accessors too.

enum Phase { ORDERS, HANDOFF, GAME_OVER, INVALID }

const PHASE_NAMES := ["orders", "handoff", "game_over", "invalid"]
## Report phases in display order: the resolver's phases, then the victory event. "sacrifice" and
## "rulers" (M2) only have events in a game with rulers: sacrifices (TurnResolver._sacrifice_phase), and
## healing and successors (TurnResolver._rulers_phase).
const REPORT_PHASES := ["sacrifice", "orders", "movement", "battles", "capture", "recruitment", "income", "rulers", "victory"]
## The report phases of a game with paths (M4): TurnResolver.PATH_PHASES, then the victory event.
const PATH_REPORT_PHASES := ["sacrifice", "orders", "movement", "battles", "capture", "recruitment", "income", "research", "rulers", "victory"]
## The report phases of a game with magic (M5, design/M5_MAGIC_FOG.md §9): PATH_REPORT_PHASES with "rituals" after
## "orders" and "enchantments" before "victory" (report_phases adds them; M5-6's phases fill them).
const MAGIC_REPORT_PHASES := ["sacrifice", "orders", "rituals", "movement", "battles", "capture", "recruitment", "income", "research", "rulers", "enchantments", "victory"]
const BATTLE_TYPES := ["battle", "border_battle"]
## RulesCodex entries this flow links to (handoff screen, victory screen, final report).
const CODEX_KEYS := ["hotseat", "handoff", "victory", "simultaneous_capture", "computer_opponent"]
## The levels a computer seat can play at: AIPlayer.DIFFICULTIES (tests/test_ai_seat.gd checks they match).
const COMPUTER_LEVELS := ["easy", "normal"]
## The temperaments a computer seat can play with (#184): AIPlayer.TEMPERAMENTS (tests/test_ai_temperament.gd checks they
## match). The first is every computer's unless the game says otherwise.
const COMPUTER_TEMPERAMENTS := ["normal", "aggressive"]
## Players in a game on the default map: always two, any two of the three factions (CW-0, #251; design/CANDLEWAKE.md §1.1, §13).
## A map with more capitals seats more (FactionData.max_seats: Noonfork seats three, the owner's 12-09 ask over §13).
const SEATS := FactionData.SEATS
## How from_record() names a missing part of a saved game.
const LOAD_PARTS := {"start_state": "starting map", "players": "list of players", "game_seed": "game seed"}

var _state: GameState
var _start_dict := {}
var _players: Array = []  # faction ids in seat order
var _game_seed: int = 0
var _battle_resolver: BattleResolver = null
var _phase: Phase = Phase.ORDERS
var _seat := 0  # index into _players: whose turn it is (ORDERS) or who is next (HANDOFF)
var _books := {}  # faction id -> OrderBook holding only that faction's orders
var _history: Array = []  # one record per resolved turn: {"turn", "seed", "orders"}
var _report: Array = []
var _report_turn := 0
var _battles := 0
var _victory := {}
var _setup_errors: Array = []
var _start_builds := {}  # faction id -> RulerRules.build_of at the start; {} in a game without rulers
var _computer := {}  # faction id -> level, for the seats the computer plays
var _temperaments := {}  # #184: faction id -> temperament, for the computer seats that play one other than "normal"
var _removed: Array = []  # M2-6: texts of the orders the last queue_order / cancel_order removed
# --- fog of war (M5-1): kept only in a game with fog -------------------------------------------------
var _before: GameState = null  # the true state at the start of the last resolved turn (null before turn 1)
var _fog_memory := {}  # faction id -> its memory now (FogRules.remember)
var _fog_intel := {}  # faction id -> its intel now (FogRules.learn)
var _fog_memory_before := {}  # faction id -> its memory at the start of the last resolved turn
var _fog_intel_before := {}  # faction id -> its intel at the start of the last resolved turn
var _fog_cache := {}  # "state|<viewer>", "before|<viewer>", "report|<viewer>" -> built views and reports
var _fog_sight := {}  # faction id -> its sight of the current state (FogRules.sight), kept for the next turn
# --- three seats (newcomer round 6): rival-against-rival battles each seat saw or heard of ---------------------------------
var _rival_battles := {}  # faction id -> {"a|b" (ids sorted): {"turn", "province", "winner", "count"}}; never saved, rebuilt by from_record's replay
var _rival_captures := {}  # faction id -> {"taker|loser": {"turn", "province", "count"}}; never saved, rebuilt by from_record's replay


func _init(state: GameState = null, players: Array = [], game_seed: int = 0, battle_resolver: BattleResolver = null,
		computer_seats: Dictionary = {}, computer_temperaments: Dictionary = {}) -> void:
	_game_seed = game_seed
	_battle_resolver = battle_resolver
	if state == null:
		_setup_errors.append("There is no game to play: the starting state is missing.")
	else:
		var copy_errors := []
		_state = state.deep_copy(copy_errors)
		if _state == null:
			_setup_errors.append_array(copy_errors)
	if _state != null:
		_check_players(players)
		_check_computer_seats(players, computer_seats)
		_check_temperaments(players, computer_seats, computer_temperaments)
	if not _setup_errors.is_empty():
		_phase = Phase.INVALID
		return
	_players = players.duplicate()
	for fid in computer_seats:
		_computer[String(fid)] = String(computer_seats[fid])
	for fid in computer_temperaments:
		if String(computer_temperaments[fid]) != COMPUTER_TEMPERAMENTS[0]:
			_temperaments[String(fid)] = String(computer_temperaments[fid])
	for fid in _computer:
		if LivelihoodRules.raids(_state, fid):
			_temperaments[fid] = "aggressive"  # 12-30: a people that lives by plunder plays so whatever its seat rolled (AIPlayer.plan_orders); its tag and its saves say so
	_start_dict = _state.to_dict()
	for f in _state.factions:
		if f.has_ruler():
			_start_builds[f.id] = RulerRules.build_of(_state, f.id)
	for fid in _players:
		_books[fid] = OrderBook.new()
	if _state.fog:
		for fid in _players:
			_fog_memory[fid] = FogRules.new_memory(_state, fid)
			_fog_intel[fid] = FogRules.new_intel(_state, fid)


## The report phases of `state`'s game, in display order (M3c, design/M3C_SIEGES.md §6): TurnResolver.phases
## (with "sieges" after "battles" in a game with sieges, and "research" in a game with paths), then "victory".
static func report_phases(state: GameState) -> Array:
	var out: Array = TurnResolver.phases(state) + ["victory"]
	if state != null and state.magic:  # M5-5: MAGIC_REPORT_PHASES' two magic phases, wherever TurnResolver lacks them
		if not out.has("rituals"):
			out.insert(out.find("orders") + 1, "rituals")
		if not out.has("enchantments"):
			out.insert(out.find("victory"), "enchantments")
	return out


## Seed for resolving `turn` (the state's current_turn before resolving) in a game with `game_seed`.
static func turn_seed(game_seed: int, turn: int) -> int:
	return game_seed * 1000003 + turn


# --- reading the session --------------------------------------------------------------------------

func phase() -> Phase:
	return _phase


func phase_name() -> String:
	return PHASE_NAMES[_phase]


func is_over() -> bool:
	return _phase == Phase.GAME_OVER


func setup_errors() -> Array:
	return _setup_errors.duplicate()


## Faction ids in seat order (seat 1 first).
func players() -> Array:
	return _players.duplicate()


## {faction id: level} for the seats the computer plays ({} in a hotseat game).
func computer_seats() -> Dictionary:
	return _computer.duplicate()


func is_computer(faction_id: String) -> bool:
	return _computer.has(faction_id)


## The level ("easy" or "normal") the computer plays `faction_id` at, or "" for a human seat.
func computer_level(faction_id: String) -> String:
	return String(_computer.get(faction_id, ""))


## #184: the temperament the computer plays `faction_id` with ("normal" or "aggressive"), or "" for a human seat.
func computer_temperament(faction_id: String) -> String:
	if not _computer.has(faction_id):
		return ""
	return String(_temperaments.get(faction_id, COMPUTER_TEMPERAMENTS[0]))


## #184: {faction id: temperament} for the computer seats that play one other than "normal" ({} when none does).
func computer_temperaments() -> Dictionary:
	return _temperaments.duplicate()


## How many seats people play that are still in the game (three-seat games: a seat that is out plays no more; EliminationRules).
## With nobody left at the table but the computer, the game plays on as watch mode does.
func human_seats() -> int:
	var n := 0
	for fid in _players:
		if not _computer.has(fid) and not is_out(fid):
			n += 1
	return n


## Whether `faction_id` is out of the game (EliminationRules): its seat is skipped and it gives no more orders.
func is_out(faction_id: String) -> bool:
	return EliminationRules.is_out(_state, faction_id)


## The seats still in the game, in seat order (every seat in a two-seat game).
func standing_players() -> Array:
	return _players.filter(func(fid): return not is_out(String(fid)))


## The factions that are out, in the order they went out: EliminationRules.fallen_order ([] while nobody is).
func fallen_order() -> Array:
	return EliminationRules.fallen_order(_state) if _state != null else []


## True while a computer seat is giving orders (AISeat plays it).
func is_computer_turn() -> bool:
	return _phase == Phase.ORDERS and is_computer(current_player())


## Faction id of the player whose turn it is (ORDERS) or who is next (HANDOFF). "" otherwise.
func current_player() -> String:
	if _phase == Phase.ORDERS or _phase == Phase.HANDOFF:
		return _players[_seat]
	return ""


## Display name of current_player()'s faction.
func current_player_name() -> String:
	var fid := current_player()
	return "" if fid.is_empty() else TurnResolver._faction_name(_state, fid)


## 1-based seat of current_player(), or 0.
func current_seat() -> int:
	return _seat + 1 if not current_player().is_empty() else 0


## The 1-based turn being ordered. After the game ends, the turn it ended on.
func turn_number() -> int:
	if _state == null:
		return 0
	return _report_turn if _phase == Phase.GAME_OVER else _state.current_turn + 1


## A copy of the current game state (the start-of-turn state while players give orders).
## The live state is never handed out, so the UI can't change it by accident.
func state() -> GameState:
	return _state.deep_copy() if _state != null else null


# --- the per-viewer accessors (M5-1, fog of war, §2.1) -------------------------------------------------

## The game as `viewer` (a faction id, or FogRules.OBSERVER) sees it at the start of the current turn: its view
## (FogRules.view_state) in a game with fog, otherwise state(). A copy, as state() is. null for a faction that is not
## in this game.
func state_for(viewer: String) -> GameState:
	if _state == null:
		return null
	if not _state.fog or viewer == FogRules.OBSERVER or is_out(viewer):
		return state()  # three seats: for a faction that is out the fog lifts, as it does for everyone at the end
	if _state.find_faction(viewer) == null:
		return null
	var key := "state|" + viewer
	if not _fog_cache.has(key):
		_fog_cache[key] = FogRules.view_state(_state, viewer, _fog_memory.get(viewer, {}), _fog_intel.get(viewer, {}))
	var view: GameState = _fog_cache[key]
	return view.deep_copy() if view != null else null


## The same as state_for (§10.1 names it so for the computer).
func view_state(viewer: String) -> GameState:
	return state_for(viewer)


## The game as `viewer` saw it at the start of the last resolved turn (§2.8): what its playback of that turn starts
## from. With fog off, the true state then. null before the first turn is resolved.
func view_before(viewer: String) -> GameState:
	if _before == null:
		return null
	if not _before.fog or viewer == FogRules.OBSERVER or is_out(viewer):
		return _before.deep_copy()
	if _before.find_faction(viewer) == null:
		return null
	var key := "before|" + viewer
	if not _fog_cache.has(key):
		_fog_cache[key] = FogRules.view_state(_before, viewer, _fog_memory_before.get(viewer, {}), _fog_intel_before.get(viewer, {}))
	var view: GameState = _fog_cache[key]
	return view.deep_copy() if view != null else null


## The last resolved turn's report as `viewer` sees it (§2.8): turn_report() in a game without fog, or for the
## observer; otherwise {"turn", "header", "events": FogRules.report_for(...), "fog": true, "viewer"}, with the
## game_over event whole for everyone (the fog lifts).
func turn_report_for(viewer: String) -> Dictionary:
	if _state == null or not _state.fog or viewer == FogRules.OBSERVER or is_out(viewer):
		return turn_report()
	var plain := turn_report()
	plain["fog"] = true
	plain["viewer"] = viewer
	if _before == null or _state.find_faction(viewer) == null:
		plain["events"] = []
		return plain
	var key := "report|" + viewer
	if not _fog_cache.has(key):
		# One pass gives the report and both views (FogRules.turn_for); its memory and intel are the ones kept.
		var turn := FogRules.turn_for(_report, viewer, _before, _state, _fog_memory_before.get(viewer, {}),
			_fog_intel_before.get(viewer, {}))
		_fog_cache[key] = turn.events
		_fog_cache["before|" + viewer] = turn.view_before
		if not _fog_cache.has("state|" + viewer):
			_fog_cache["state|" + viewer] = turn.view_after
	plain["events"] = _fog_cache[key].duplicate(true)
	return plain


## What `viewer` remembers of the rivals' armies out of its sight (FogRules.remember, §2.5): a copy, {} without fog.
func memory(viewer: String) -> Dictionary:
	return _fog_memory.get(viewer, {}).duplicate(true)


## What `viewer` knows of each rival's build (FogRules.learn, §2.6): a copy, {} without fog.
func intel(viewer: String) -> Dictionary:
	return _fog_intel.get(viewer, {}).duplicate(true)


## The current player's queued orders, in the order given. Empty outside the ORDERS phase, so the
## handoff screen can never show them. There is deliberately no way to read another seat's orders.
func current_orders() -> Array:
	if _phase != Phase.ORDERS:
		return []
	return _books[current_player()].orders_for(current_player())


## Plain-language lines for current_orders(), for the orders list.
func current_order_texts() -> Array:
	var out := []
	for o in current_orders():
		out.append(describe_order(current_player(), o))
	return out


## One order in plain language, using display names only, with the army as the map and the turn report name
## it (TurnReportText.army_title):
##   "Move the Crown's 1st (Spearmen, Crossbowmen, Knights and Knight Captain) from Crownkeep to Westwatch."
##   "Recruit Spearmen at Crownkeep for 8 gold."
func describe_order(faction_id: String, order) -> String:
	var board := _board_for(faction_id)  # ARM-1: with musters queued, an army they form is on the board its orders are about
	if order is MoveOrder:
		var army := board.find_army(order.army_id)
		var to := TurnResolver._province_name(board, order.to)
		if army == null:  # as the order check says it (TurnResolver.check_move's "unknown_army")
			return "Move an army that is not on the map to %s." % to
		var who := "%s from %s" % [TurnReportText.army_title(board, army, false), TurnResolver._province_name(board, army.location)]
		if order.is_road_move() and TurnResolver.road_rule(board, faction_id, order) == "forest_stride":  # M4-2
			return "Move %s to %s through the forest of %s (Forest Stride)." % [who, to, TurnResolver._province_name(board, order.via)]
		if order.is_road_move():  # King's Roads (M2-4)
			return "Move %s to %s by the King's Roads through %s." % [who, to, TurnResolver._province_name(board, order.via)]
		return "Move %s to %s." % [who, to]
	if order is RecruitOrder:
		var faction := board.find_faction(faction_id)
		var ut: UnitType = TurnResolver.recruitable_type(faction, order.unit_type_id, _state) if faction else null
		if ut == null:
			return "Recruit %s." % TurnResolver._unit_type_name(board, order.unit_type_id)
		# The price the recruitment phase charges (Muster Grounds included, M2-4).
		var price := TurnResolver.recruit_cost(board, faction_id, ut.id)
		if order.is_with_ruler():  # Warband Muster (M2-4)
			return "Recruit %s with %s for %d gold." % [ut.name, RulerRules.current_name(board, faction_id), price]
		var where := TurnResolver.recruit_at(board, faction, order)  # M3c: a recruit at a fort names it
		return "Recruit %s at %s for %d gold." % [ut.name, TurnResolver._province_name(board, faction.capital if where.is_empty() else where), price]
	if order is RiteOrder:  # 12-23: the Ascension
		return "Begin %s: if your ruler still stands there when the turn ends, everyone is told and the count starts." % RiteRules.rite_name(faction_id)
	if order is WaxOrder:  # 12-31: the wax economy
		return WaxRules.order_text(board, order)
	if order is RaidOrder:  # 12-30: a den's raid
		var den := board.find_province(order.from)
		var target := board.find_province(order.to)
		return DenRules.raid_text(board, den, target) if den != null and target != null else "Raid a province that is not on the map."
	if order is DefendOrder:  # 12-22: province defense
		var dp := board.find_province(order.province)
		return "Raise the defense of %s by 1 for %d gold (to %d next turn)." % [TurnResolver._province_name(board, order.province),
			DefenseData.COST, DefenseRules.next_level(board, dp, 1) if dp != null else 1]
	if order is FortifyOrder:  # M3c
		var to := SiegeRules.fortify_level(board, order.province)
		return "Fortify %s: build %s there for %d gold (%d turns of work)." % [TurnResolver._province_name(board, order.province),
			SiegeRules.fort_phrase(to), int(SiegeRules.level_data(to).cost), int(SiegeRules.level_data(to).turns)]
	if order is SiegeOrder:  # M3c
		if order.is_storm():
			return "Storm the walls of %s with every army of yours there." % TurnResolver._province_name(board, order.province)
		var army := board.find_army(order.army_id)
		if army == null:  # as the order check says it
			return "Sally out with an army that is not on the map."
		var who := TurnReportText.army_title(board, army, false)
		var where := TurnResolver._province_name(board, army.location)
		if not order.with_army.is_empty():
			var relief := board.find_army(order.with_army)
			return "Sally out of %s with %s, together with the relief from %s." % [where, who,
				TurnResolver._province_name(board, relief.location) if relief else "an army that is not on the map"]
		return "Sally out of %s with %s against the siege lines." % [where, who]
	if order is SacrificeOrder:  # M2-6
		var mid: String = order.mandate_id
		return "Sacrifice: %s gives up %d power for %s (%d, +%d for a mid-game sacrifice)." % [
			RulerRules._cap(RulerRules.current_name(board, faction_id)), RulerRules.sacrifice_cost(mid),
			RulerRules.mandate_name(mid), RulerRules.mandate_cost(mid), MandateData.SACRIFICE_PREMIUM]
	if order is ResearchOrder:  # M4: the research target (shown only to its own player)
		var fc := Forecast.research(board, faction_id, [order])
		if not fc.ok:
			return "Research %s." % AscensionRules.node_name(order.node_id)
		return "Research %s next (%d research, done at the end of %s)." % [fc.name, fc.cost,
			"this turn" if int(fc.eta) == 1 else ("turn %d" % int(fc.done_turn) if int(fc.eta) > 0 else "no turn at this pace")]
	if order is SpellbookOrder:  # M5-5: the battle spellbook, in order, with the spells switched off
		return "Set your battle spellbook: %s." % MagicRules.spellbook_text(order.order, order.off)
	if order is CastOrder:  # M5-5
		var army := board.find_army(order.army_id)
		var who := "%s at %s" % [TurnReportText.army_title(board, army, false), TurnResolver._province_name(board, army.location)] \
			if army != null else "an army that is not on the map"
		var on := " on %s" % TurnResolver._province_name(board, order.target) if not order.target.is_empty() else ""
		var paid := "in blood" if order.pay == CastOrder.BLOOD else "for %d gold" % int(MagicRules.price(board, faction_id, order.ritual, order.size).gold)
		return "Cast %s%s from %s, %s." % [MagicRules.spell_name(order.ritual), on, who, paid]
	if order is MusterOrder:  # ARM-1: on the board the earlier musters leave, so the unit places mean the units they will be
		var prior := []
		for o in current_orders() if faction_id == current_player() else []:
			if is_same(o, order):
				break
			prior.append(o)
		return MusterRules.order_text(RulerRules.state_after_orders(_state, faction_id, prior), faction_id, order)
	return "An order this game does not know."


## The board `faction_id`'s queued orders are about: the state, or (ARM-1) with its queued musters applied, which are
## hoisted before every other order (RulerRules.state_after_orders). Only the current player's orders are ever queued.
func _board_for(faction_id: String) -> GameState:
	if _phase != Phase.ORDERS or faction_id != current_player():
		return _state
	var queued := current_orders()
	if not MusterRules.has_musters(queued):
		return _state  # no musters: the text is exactly what it always was
	return RulerRules.state_after_orders(_state, faction_id, queued)


## What the handoff screen shows. "" outside the HANDOFF phase.
func handoff_text() -> String:
	if _phase != Phase.HANDOFF:
		return ""
	var text := "Pass the computer to player %d, who plays %s." % [_seat + 1, current_player_name()]
	if _seat == 0 and _report_turn > 0:
		text = "Turn %d is resolved. %s The turn %d results are waiting." % [_report_turn, text, _report_turn]
	return text + " Continue only when nobody else can see the screen."


## {"seat", "faction", "faction_name", "text", "codex"} for the handoff screen, or {} outside HANDOFF.
func handoff_info() -> Dictionary:
	if _phase != Phase.HANDOFF:
		return {}
	return {"seat": _seat + 1, "faction": current_player(), "faction_name": current_player_name(),
		"text": handoff_text(), "codex": "handoff"}


## The last resolved turn's report: {"turn", "header", "events"}. Events are copies.
func turn_report() -> Dictionary:
	var header := "Turn %d results" % _report_turn if _report_turn > 0 else "No turns have been resolved yet."
	return {"turn": _report_turn, "header": header, "events": _report.duplicate(true)}


## Only the battle events of the last report (for opening the battle report viewer).
func battle_events() -> Array:
	return _report.filter(func(e): return BATTLE_TYPES.has(e.type)).duplicate(true)


## The victory summary (see VictoryCheck.summary), or {} while the game is running.
func victory() -> Dictionary:
	return _victory.duplicate(true)


func winner() -> String:
	return _victory.get("winner", "")


func turns_played() -> int:
	return _history.size()


func battles_fought() -> int:
	return _battles


## One JSON-safe record per resolved turn: {"turn": 1-based, "seed": int64 as a string,
## "orders": {faction id: [order dicts]}}.
func history() -> Array:
	return _history.duplicate(true)


## Ticket 02: what `faction_id` itself ordered in the last resolved turn, as recorded: its own orders only (a per-viewer accessor: the screens
## read this and never history(), which holds every faction's orders, so a fog game's screen can't read a rival's). [] before any turn.
func last_orders_of(faction_id: String) -> Array:
	if _history.is_empty():
		return []
	var orders: Dictionary = _history[_history.size() - 1].get("orders", {})
	return (orders.get(faction_id, []) as Array).duplicate(true)


## Each faction's ruler build at the start of the game (M2): {faction id: {"ruler", "ruler_name",
## "kept_power", "mandates", "mandate_names", "status", "generation"}}. {} in a game without rulers.
func builds() -> Dictionary:
	return _start_builds.duplicate(true)


## Everything replay() needs to rebuild this game: JSON-safe. A game with rulers also carries
## "builds" (see builds()) for reports; replay() doesn't need it, since builds live in "start_state".
## A game with computer seats adds "ai": {faction id: level}, and #184 "temperaments" (computer_temperaments) when a
## computer plays one other than "normal". replay() never runs the AI: its orders are in history() like anyone's.
func record() -> Dictionary:
	var rec := {"start_state": _start_dict.duplicate(true), "players": _players.duplicate(),
		"game_seed": Serial.int64_to_str(_game_seed), "history": history()}
	if not _start_builds.is_empty():
		rec["builds"] = builds()
	if not _computer.is_empty():
		rec["ai"] = _computer.duplicate()
	if not _temperaments.is_empty():
		rec["temperaments"] = _temperaments.duplicate()
	return rec


# --- actions --------------------------------------------------------------------------------------

## Queues an order for the current player. "" when accepted, otherwise why it was rejected. A Sacrifice
## order can make other queued orders fail (fewer recruits with the Ninth Fang at a lower ability rank):
## they are removed, and removed_orders() says which and why.
func queue_order(order) -> String:
	_removed = []
	var why := _not_ordering("give orders")
	if not why.is_empty():
		return why
	var book: OrderBook = _books[current_player()]
	why = book.submit(_state, current_player(), order)
	_removed = book.last_dropped().map(func(d): return String(d.text))
	return why


## Queues a Sacrifice order (M2-6, design/M2_RULER.md §2.4) for the current player: the ruler gives up
## power for `mandate_id`. "" when accepted, otherwise why it was rejected.
func queue_sacrifice(mandate_id: String) -> String:
	return queue_order(SacrificeOrder.new(mandate_id))


## Plain lines for the orders the last queue_order or cancel_order removed because they no longer
## pass ("Road move to Westwatch removed: you no longer have King's Roads."); [] when none were.
func removed_orders() -> Array:
	return _removed.duplicate()


## Queues a ResearchOrder (M4, design/M4_ASCENSION.md §2.2) for the current player: make `node_id` the
## research target. It replaces a research order already queued this turn. "" when accepted.
func queue_research(node_id: String) -> String:
	return queue_order(ResearchOrder.new(node_id))


## 12-22 research queue: the current player's whole research plan in one order: `plan`[0] becomes the target and the rest
## waits behind it, in order (ResearchOrder.for_plan; AscensionRules.check_research_order). "" when accepted. An empty plan
## is refused: research always saves toward something once it has started.
func queue_research_plan(plan: Array) -> String:
	if plan.is_empty():
		return "A research plan needs at least one thing to research."
	return queue_order(ResearchOrder.for_plan(plan))


## The current player's research plan as it stands with the orders given so far: [target, then the queue] (AscensionRules.plan).
func research_plan() -> Array:
	if _phase != Phase.ORDERS:
		return []
	return AscensionRules.plan(_state, current_player(), current_orders())


## Adds `node_id` to the end of the current player's research plan. "" when accepted, otherwise why not.
func enqueue_research(node_id: String) -> String:
	var why := _not_ordering("queue research")
	if not why.is_empty():
		return why
	var check := AscensionRules.check_enqueue(_state, current_player(), node_id, current_orders())
	if not check.is_empty():
		return String(check.reason)
	return queue_research_plan(research_plan() + [node_id])


func queue_move(army_id: String, to: String) -> String:
	return queue_order(MoveOrder.new(army_id, to))


func queue_recruit(unit_type_id: String) -> String:
	return queue_order(RecruitOrder.new(unit_type_id))


## M3c (games with sieges): queue a Fortify order for `province_id`, a storm of the fort at `province_id`, or a
## sally by `army_id` (tied to the relief army `relief_id` when it is given). "" when accepted.
func queue_fortify(province_id: String) -> String:
	return queue_order(FortifyOrder.new(province_id))


## 12-23 (games with the Ascension): queue the order to begin it where your ruler stands. "" when accepted.
func queue_rite() -> String:
	return queue_order(RiteOrder.new())


## 12-31 (games with the wax economy): queue a WaxOrder. "" when accepted.
func queue_wax(action: String, army_id: String, province_id: String = "") -> String:
	return queue_order(WaxOrder.new(action, army_id, province_id))


## 12-30 (games with dens): queue a raid from the den at `from` on `to`. "" when accepted.
func queue_raid(from: String, to: String) -> String:
	return queue_order(RaidOrder.new(from, to))


## 12-22 (games with province defense): queue a Defend order for `province_id`. "" when accepted.
func queue_defend(province_id: String) -> String:
	return queue_order(DefendOrder.new(province_id))


func queue_storm(province_id: String) -> String:
	return queue_order(SiegeOrder.storm(province_id))


func queue_sally(army_id: String, relief_id: String = "") -> String:
	return queue_order(SiegeOrder.sally(army_id, relief_id))


## M5-5 (games with magic): queue a cast of `ritual` by the army `army_id` on `target` ("" for the Blood Moon), paid
## in gold or, under Tithe of Blood, in blood; `size` is Call the Pack's wolves; CW-5: `target_army` the army of yours a
## one-army ritual lands on (Kindle, Candlemass; "" for the lowest-numbered it fits). Or set the battle spellbook: every
## battle spell in `order`, with `off` switched off. "" when accepted.
func queue_cast(ritual: String, army_id: String, target: String, pay: String = CastOrder.GOLD, size: int = 0, target_army: String = "") -> String:
	return queue_order(CastOrder.new(ritual, army_id, target, pay, size, target_army))


func queue_spellbook(order: Array, off: Array = []) -> String:
	return queue_order(SpellbookOrder.new(order, off))


## Withdraws the current player's order at `index` (0-based, as in current_orders()). The other orders
## are then checked again (M2-6): cancelling a sacrifice removes the orders that relied on it, and
## removed_orders() says which and why.
func cancel_order(index: int) -> String:
	_removed = []
	var why := _not_ordering("cancel orders")
	if not why.is_empty():
		return why
	var fid := current_player()
	var count: int = _books[fid].orders_for(fid).size()
	if index < 0 or index >= count:
		return "There is no order number %d to cancel. You have %d %s queued." % [index + 1, count,
			"order" if count == 1 else "orders"]
	_removed = _books[fid].cancel(_state, fid, index).map(func(d): return String(d.text))
	return ""


## Ticket 01: the number the current player's order at `index` wears this turn (OrderBook.number_of): it stays when other orders
## are cancelled. 0 for a realm order or no order.
func order_number(index: int) -> int:
	var fid := current_player()
	if not _books.has(fid):
		return 0
	var list: Array = _books[fid].orders_for(fid)
	return _books[fid].number_of(fid, list[index]) if index >= 0 and index < list.size() else 0


## Ticket 01: the numbers of the current player's orders cancelled this turn that still stand as gaps (OrderBook.number_gaps).
func order_number_gaps() -> Array:
	var fid := current_player()
	return _books[fid].number_gaps(fid) if _books.has(fid) else []


## Ticket 01: the current player's order at `index` takes `number` (a changed road move keeps its number; OrderBook.keep_number).
func keep_order_number(index: int, number: int) -> bool:
	var fid := current_player()
	return _books.has(fid) and _books[fid].keep_number(fid, index, number)


## Ends the current player's turn: hands off to the next seat, or resolves the turn after the last. A person who ends the
## turn with nothing being researched and no research order queued gets carry_on_research()'s order first.
func end_turn() -> String:
	var why := _not_ordering("end the turn")
	if not why.is_empty():
		return why
	carry_on_research()
	var next := _next_seat(_seat + 1)
	if next < _players.size():
		_seat = next
		_phase = Phase.HANDOFF if _needs_handoff(_seat) else Phase.ORDERS
		return ""
	return _resolve_turn()


## Newcomer round 1 (research picks piled up unseen): the node a person's research carries on to when they end this turn
## with nothing chosen (AscensionRules.carry_on: the next along the line they researched last, never a lock-in), or "" when
## nothing would be queued (a research order is queued, a target is set, the line is finished, or a computer seat, which
## plans its own research). Read only: the research chip says it before the turn ends.
func carried_research() -> String:
	if _phase != Phase.ORDERS or is_computer(current_player()):
		return ""
	var fid := current_player()
	if AscensionRules.queued_research(_books[fid].orders_for(fid), _state, fid) != null:
		return ""
	return AscensionRules.carry_on(_state, fid)


## Queues carried_research() as an ordinary ResearchOrder, so it is checked, recorded and replayed like any order the
## player gives. Returns the node queued, or "". end_turn calls it.
func carry_on_research() -> String:
	var nid := carried_research()
	if nid.is_empty() or not queue_order(ResearchOrder.new(nid, true)).is_empty():
		return ""
	return nid


## Newcomer round 2 (research went on by itself for ten turns unnoticed): the first time `faction_id`'s research was carried on by
## itself (carry_on_research), from the history: {"turn" (the turn it was carried on in), "node"}, or {} when it never was.
func first_auto_research(faction_id: String) -> Dictionary:
	for entry in _history:
		for o in (entry.get("orders", {}) as Dictionary).get(faction_id, []):
			if o is Dictionary and String(o.get("type", "")) == ResearchOrder.TYPE and bool(o.get("auto", false)):
				return {"turn": int(entry.get("turn", 0)), "node": String(o.get("node", ""))}
	return {}


## The next player confirms they have the computer: their ORDERS phase starts.
func acknowledge_handoff() -> String:
	match _phase:
		Phase.HANDOFF:
			_phase = Phase.ORDERS
			return ""
		Phase.ORDERS:
			return "There is nothing to hand over: it is already player %d's turn (%s)." % [_seat + 1, current_player_name()]
	return _closed_reason("start a turn")


func begin_turn() -> String:
	return acknowledge_handoff()


# --- replay ---------------------------------------------------------------------------------------

## Rebuilds a game from record() (or the same data after a JSON round-trip) by resolving every turn
## again with its recorded orders and seed. Returns {"state": GameState or null, "events": the last
## turn's resolver events, "errors": plain-language problems}. Malformed data never raises a script
## error (#49): a record, starting state or turn that can't be read gives state null and the reason;
## an order that can't be read is skipped and reported ("Turn 3: Order 2 for 'kingdom' should be ..."),
## so errors next to a state mean the replay may differ from the game that was recorded.
## M3-1: `up_to_turn` (1-based, as players count turns) stops after resolving that turn, so "state" is
## the state after it and "events" are its events (BattleLog.regenerate); 0 replays every turn.
static func replay(game_record, battle_resolver: BattleResolver = null, up_to_turn := 0) -> Dictionary:
	var errors := []
	if not Serial.check(game_record, TYPE_DICTIONARY, errors, "the replay"):
		return {"state": null, "events": [], "errors": errors}
	if not game_record.has("start_state"):
		return {"state": null, "events": [], "errors": ["This replay has no starting state."]}
	var state := GameState.from_dict(game_record.start_state, errors)
	if state == null:
		return {"state": null, "events": [], "errors": errors}
	var history = Serial.expect_dicts(game_record, "history", errors, "the replay", "turn")
	if history == null:
		return {"state": null, "events": [], "errors": errors}
	var events: Array = []
	for i in history.size():
		if up_to_turn > 0 and i >= up_to_turn:
			break
		var entry: Dictionary = history[i]
		var orders_data = Serial.expect(entry, "orders", TYPE_DICTIONARY, errors, "turn %d of the replay" % (i + 1), {})
		if orders_data == null:
			return {"state": null, "events": [], "errors": errors}
		var order_errors := []
		var orders := OrderBook.orders_from_dict(orders_data, order_errors)
		for e in order_errors:
			errors.append("Turn %d: %s" % [i + 1, e])
		# ARM-1 (§1): a malformed muster is an error that stops the replay, never an order skipped.
		var bad_musters := OrderBook.malformed_musters(orders)
		if not bad_musters.is_empty():
			errors.append_array(bad_musters.map(func(m): return "Turn %d: %s" % [i + 1, m]))
			return {"state": null, "events": [], "errors": errors}
		var result := TurnResolver.resolve(state, orders, Serial.to_int(entry.get("seed", 0)), battle_resolver)
		if result.new_state == null:
			errors.append_array(result.get("errors", []))
			return {"state": null, "events": [], "errors": errors}
		state = result.new_state
		events = result.events
	return {"state": state, "events": events, "errors": errors}


# --- loading a saved game -------------------------------------------------------------------------

## Rebuilds a playable session from record() (or the same data after a JSON round trip): what loading a
## saved game does (SaveGame). The record's starting state, seats, game seed and computer seats start a
## new session, then every recorded turn is resolved again with its recorded orders through the same
## path end_turn() takes, so history(), turn_report(), battles_fought() and victory() come back as they
## were. The session stands at the start of the next turn with seat 1 to act. Orders queued during that
## turn were never part of the record, so they are not restored. In a game with more than one human
## seat it starts behind the handoff cover, even on turn 1, so a loaded hotseat game never opens on a
## player's orders.
## Returns {"session": GameSession or null, "errors": plain-language reasons}. Unlike replay(), every
## problem stops the load (an order that can't be read, a turn seed that is not the game's, a turn after
## the game was won): playing on from a damaged record would not be the game that was saved.
static func from_record(game_record, battle_resolver: BattleResolver = null) -> Dictionary:
	var errors := []
	if not Serial.check(game_record, TYPE_DICTIONARY, errors, "the saved game"):
		return {"session": null, "errors": errors}
	for key in ["start_state", "players", "game_seed"]:
		if game_record.get(key) == null:
			return {"session": null, "errors": ["The saved game is missing its %s." % LOAD_PARTS[key]]}
	var state := GameState.from_dict(game_record.start_state, errors)
	var players = Serial.expect(game_record, "players", TYPE_ARRAY, errors, "the saved game", [])
	var ai = Serial.expect(game_record, "ai", TYPE_DICTIONARY, errors, "the saved game", {})
	var temperaments = Serial.expect(game_record, "temperaments", TYPE_DICTIONARY, errors, "the saved game", {})  # #184
	var history = Serial.expect_dicts(game_record, "history", errors, "the saved game", "turn")
	if state == null or players == null or ai == null or temperaments == null or history == null:
		return {"session": null, "errors": errors}
	var seats := []
	for fid in players:
		seats.append(str(fid))
	var computer := {}
	for fid in ai:
		computer[str(fid)] = str(ai[fid])
	var styles := {}
	for fid in temperaments:
		styles[str(fid)] = str(temperaments[fid])
	var game_seed := Serial.to_int(game_record.game_seed)
	var session := GameSession.new(state, seats, game_seed, battle_resolver, computer, styles)
	if session.phase() == Phase.INVALID:
		return {"session": null, "errors": session.setup_errors()}
	for i in history.size():
		var entry: Dictionary = history[i]
		if session.is_over():
			return {"session": null, "errors": ["The saved game goes on after it was already won on turn %d." % session.turns_played()]}
		var expected := turn_seed(game_seed, session._state.current_turn)
		if entry.get("seed") == null or Serial.to_int(entry.seed) != expected:
			return {"session": null, "errors": ["Turn %d of the saved game was played with a different seed than the game's own, so the save has been changed or damaged." % (i + 1)]}
		var orders_data = Serial.expect(entry, "orders", TYPE_DICTIONARY, errors, "turn %d of the saved game" % (i + 1), {})
		if orders_data == null:
			return {"session": null, "errors": errors}
		var order_errors := []
		var orders := OrderBook.orders_from_dict(orders_data, order_errors)
		for fid in orders:
			if not seats.has(fid):
				order_errors.append("It has orders for a faction that has no seat in this game.")
				break
		if not order_errors.is_empty():
			return {"session": null, "errors": order_errors.map(func(e): return "Turn %d: %s" % [i + 1, e])}
		var given := {}
		var recorded := {}
		for fid in seats:
			given[fid] = orders.get(fid, [])
			recorded[fid] = given[fid].map(func(o): return o.to_dict())
		var why := session._resolve_orders(given, recorded)
		if not why.is_empty():
			return {"session": null, "errors": ["Turn %d: %s" % [i + 1, why]]}
	# A new game opens on seat 1's orders; a loaded one with two people at the computer opens on the cover.
	if session._phase == Phase.ORDERS and session._seat == session._next_seat(0) and session._needs_handoff(session._seat):
		session._phase = Phase.HANDOFF
	return {"session": session, "errors": []}


# --- internals ------------------------------------------------------------------------------------

func _check_players(players: Array) -> void:
	var most := FactionData.max_seats(_state.map_id)
	if players.size() < 2:
		_setup_errors.append("A hotseat game needs at least two players.")
	elif players.size() > most:
		if most == SEATS:
			_setup_errors.append("A game has two players, one for each of two factions, but this one has %d." % players.size())
		else:
			_setup_errors.append("A game on %s has two to %d players, one for each faction, but this one has %d." % [
				MapRegistry.display_name(_state.map_id), most, players.size()])
	var seen := {}
	for i in players.size():
		var fid := str(players[i])
		var f := _state.find_faction(fid)
		if f == null:
			_setup_errors.append("Player %d is set to a faction that is not in this game." % (i + 1))
		elif seen.has(fid):
			_setup_errors.append("Two players are set to %s. Each faction can have only one player." % f.faction_name)
		seen[fid] = true


func _resolve_turn() -> String:
	var orders := {}
	var recorded := {}
	for fid in _players:
		orders[fid] = _books[fid].orders_for(fid)
		recorded[fid] = _books[fid].to_dict().get(fid, [])
	return _resolve_orders(orders, recorded)


## Resolves the turn with `orders` ({faction id: orders}) and records `recorded` (their dicts) in the
## history: end_turn() after the last seat, and from_record() for every saved turn.
func _resolve_orders(orders: Dictionary, recorded: Dictionary) -> String:
	var turn := _state.current_turn
	var seed_value := turn_seed(_game_seed, turn)
	var result := TurnResolver.resolve(_state, orders, seed_value, _battle_resolver)
	if result.new_state == null:
		return "This turn could not be resolved: %s" % " ".join(result.get("errors", []))
	_before = _state
	_state = result.new_state
	_history.append({"turn": turn + 1, "seed": Serial.int64_to_str(seed_value), "orders": recorded})
	var events: Array = result.events
	if _state.fog:
		_fog_turn(events)
	elif _players.size() >= 3:
		for fid in _players:
			_note_rival_battles(fid, events, turn + 1)
	if _players.size() >= 3:
		for fid in _players:
			_note_rival_captures(fid, _before, _state, turn + 1)
	for e in events:
		if BATTLE_TYPES.has(e.type):
			_battles += 1
	_report_turn = turn + 1
	for fid in _players:
		_books[fid].clear()
	var check := VictoryCheck.check(_state, _players)
	if check.over:
		_victory = VictoryCheck.summary(_state, _players, check, _report_turn, _history.size(), _battles)
		events.append(_victory.event.duplicate(true))
		_phase = Phase.GAME_OVER
	else:
		_seat = _next_seat(0)  # three-seat games: the first seat still in the game
		_phase = Phase.HANDOFF if _needs_handoff(_seat) else Phase.ORDERS
	_report = events
	return ""


## M5-1: after a turn resolves in a fog game, each seat's memory and intel move on (FogRules.remember and learn on the
## events it is shown); views and filtered reports are rebuilt when next asked for.
func _fog_turn(events: Array) -> void:
	_fog_cache = {}
	_fog_memory_before = _fog_memory
	_fog_intel_before = _fog_intel
	_fog_memory = {}
	_fog_intel = {}
	for fid in _players:
		var sights := {"before": _fog_sight[fid] if _fog_sight.has(fid) else FogRules.sight(_before, fid), "after": FogRules.sight(_state, fid)}
		_fog_sight[fid] = sights.after
		var memory: Dictionary = _fog_memory_before.get(fid, {})
		_fog_memory[fid] = FogRules.remember(memory, fid, _before, _state, events, sights)
		var shown := FogRules.filter_events(events, fid, _before, _state, null, sights)
		_fog_intel[fid] = FogRules.learn(_fog_intel_before.get(fid, {}), fid, shown, _state, sights.after)
		if _players.size() >= 3:
			_note_rival_battles(fid, shown, _before.current_turn + 1)


## Three seats (newcomer round 6: "it felt like 2 against 1"): the battles between two other factions that `viewer` was shown this turn
## (`events`: its own report's, fog-filtered in a game with fog), kept per pair: the latest one and how many. Bookkeeping for the screens
## only: never in a state, a record or a digest.
func _note_rival_battles(viewer: String, events: Array, turn: int) -> void:
	for e in events:
		if not BATTLE_TYPES.has(String(e.get("type", ""))):
			continue
		var sides := []
		for fid in e.get("factions", []):
			if String(fid) != viewer and not IndependentData.is_independent(String(fid)) and not sides.has(String(fid)):
				sides.append(String(fid))
		if sides.size() < 2 or Array(e.get("factions", [])).has(viewer):
			continue
		sides.sort()
		if not _rival_battles.has(viewer):
			_rival_battles[viewer] = {}
		var key := "%s|%s" % [sides[0], sides[1]]
		var was: Dictionary = _rival_battles[viewer].get(key, {})
		var provinces: Array = e.get("provinces", [])
		_rival_battles[viewer][key] = {"turn": turn, "province": String(provinces[0]) if not provinces.is_empty() else "",
			"winner": String(e.get("numbers", {}).get("winner", "")), "count": int(was.get("count", 0)) + 1}


## Newcomer round 10 (t18: the Clans took three Candlewake provinces in one turn, and the Standings said no fight between them had been
## seen): the provinces one rival of `viewer` took from the other this turn, kept per pair (taker first) with how many and the latest.
## Province owners are public (FogRules: every seat sees who owns a province, fog or not), so every seat sees the same land change hands;
## only pairs without `viewer` are kept. Bookkeeping for the screens only: never in a state, a record or a digest.
func _note_rival_captures(viewer: String, before: GameState, after: GameState, turn: int) -> void:
	if before == null or after == null:
		return
	for p in after.provinces:
		var was := before.find_province(p.id)
		if was == null or was.owner == p.owner or was.owner.is_empty() or p.owner.is_empty():
			continue
		if was.owner == viewer or p.owner == viewer or IndependentData.is_independent(was.owner) or IndependentData.is_independent(p.owner):
			continue
		if not _rival_captures.has(viewer):
			_rival_captures[viewer] = {}
		var key := "%s|%s" % [p.owner, was.owner]
		var old: Dictionary = _rival_captures[viewer].get(key, {})
		_rival_captures[viewer][key] = {"turn": turn, "province": p.id, "count": int(old.get("count", 0)) + 1}


## The provinces one rival of `viewer` took from the other (a game of three): {"taker|loser": {"turn", "province" (the latest),
## "count"}}. A copy; {} in a game of two or before any.
func rival_captures(viewer: String) -> Dictionary:
	return _rival_captures.get(viewer, {}).duplicate(true)


## The battles between two rivals of `viewer` it saw or heard of (a game of three): {"a|b": {"turn", "province", "winner", "count"}}, the
## latest per pair. A copy; {} in a game of two or before any.
func rival_battles(viewer: String) -> Dictionary:
	return _rival_battles.get(viewer, {}).duplicate(true)


## The first seat from `from` (0-based) that is still in the game, or the seat count when none is (three-seat games skip a
## seat that is out; in a two-seat game this is always `from`).
func _next_seat(from: int) -> int:
	var i := from
	while i < _players.size() and is_out(String(_players[i])):
		i += 1
	return i


## Whether the seat at `seat_index` starts its turn behind a handoff cover: only a human seat, and only
## when another person shares the computer. A computer seat, or the only human, needs no cover.
func _needs_handoff(seat_index: int) -> bool:
	return not is_computer(_players[seat_index]) and human_seats() > 1


func _check_computer_seats(players: Array, computer_seats: Dictionary) -> void:
	for fid in computer_seats:
		var seat := players.find(String(fid))
		if seat < 0:
			_setup_errors.append("The computer is set to play a faction that has no seat in this game.")
			continue
		if not COMPUTER_LEVELS.has(String(computer_seats[fid])):
			_setup_errors.append("Player %d is set to be played by the computer at a level this game does not have. The levels are Easy and Normal." % (seat + 1))


## #184: a temperament is for a seat the computer plays, and one AIPlayer knows.
func _check_temperaments(players: Array, computer_seats: Dictionary, temperaments: Dictionary) -> void:
	var computers := computer_seats.keys().map(func(k): return String(k))
	for fid in temperaments:
		var seat := players.find(String(fid))
		if seat < 0 or not computers.has(String(fid)):
			_setup_errors.append("A computer style is set for a faction the computer does not play in this game.")
			continue
		if not COMPUTER_TEMPERAMENTS.has(String(temperaments[fid])):
			_setup_errors.append("Player %d is set to a computer style this game does not have. The styles are Steady and Aggressive." % (seat + 1))


## "" in the ORDERS phase, otherwise why `action` isn't possible now.
func _not_ordering(action: String) -> String:
	if _phase == Phase.ORDERS:
		return ""
	if _phase == Phase.HANDOFF:
		return "You can't %s right now: the computer is being passed to player %d (%s), who needs to start their turn first." % [
			action, _seat + 1, current_player_name()]
	return _closed_reason(action)


func _closed_reason(action: String) -> String:
	if _phase == Phase.GAME_OVER:
		return "The game is over, so you can't %s. Start a new game to play again." % action
	return "This game could not start, so you can't %s. %s" % [action, " ".join(_setup_errors)]
