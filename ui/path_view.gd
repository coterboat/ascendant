class_name PathView
## The words and numbers of the research panel, the lock-in preview, the HUD chip, the enemy's path and the
## victory screen's paths (M4-4, #69; design/M4_ASCENSION.md §5, §9.1, §9.2). A UI model only: pure static
## functions over a GameState that read AscensionRules, Forecast and Breakdown and do no rules math of their
## own, so every number on screen is the number the research phase, the income phase and recruitment use.
## It builds no nodes, so the screens stay thin and everything here is tested headless.
##
## Privacy (§3.3, §15 call 10): a faction's research target is its own. Every function that could name it
## takes `own` (the viewer is that faction) and, for anyone else, reads only what is public: the nodes
## researched (with their turns), the sworn side, what it closed, and research per turn.
##
##   view_state(state, fid, orders)        the state this turn's orders are checked against (a queued
##                                         sacrifice applied, a queued research order as the target)
##   card(state, fid, nid, orders, own)    one node card: state, plain reason, cost, ETA, effect, breakdown
##   columns(state, fid, orders, own)      the path tree in four columns (tier I, tier II, Oaths, transformations)
##   sidebar(state, fid, orders, own)      research per turn, the pool, the target and each side's path ETA
##   chip(state, fid, orders)              the top bar chip's text, tooltip breakdown and attention flag
##   preview(state, fid, nid, orders)      the lock-in preview of the side `nid` is on (§5)
##   victory_lines(state)                  each faction's path, in the order taken, for the victory screen
##   needs_you(state, fid)                 "Pick what to research next: nothing is being researched. ..." or ""

const COLUMNS := [
	{"kind": PathData.TIER1, "title": "Tier I", "codex": "path_node"},
	{"kind": PathData.TIER2, "title": "Tier II", "codex": "path_node"},
	{"kind": PathData.OATH, "title": "Oaths: the fork", "codex": "oath"},
	{"kind": PathData.TRANSFORMATION, "title": "Transformations", "codex": "transformation"},
]
## The unit stats the preview's roster table shows, in order, with their headings and codex entries.
const STATS := ["hp", "attack", "defense", "morale", "cost"]
const STAT_HEADS := {"hp": "Hit points", "attack": "Attack", "defense": "Defense", "morale": "Morale", "cost": "Cost"}
const STAT_CODEX := {"hp": "stat_hit_points", "attack": "stat_attack", "defense": "stat_defense", "morale": "stat_morale",
	"cost": "stat_cost"}
## The fork colours of the placeholder frames (§12.3; PathData.BRANCHES "colour").
const FORK_COLOURS := {"gilt": Color("#E6B84E"), "iron": Color("#8A96A3"), "moss": Color("#6FA04B"), "crimson": Color("#C0303A"),
	"honey": Color("#E0B65A"), "cherry": Color("#C93A5B")}  # CW-4: the Candlewake's Golden Wake and Red Wake
## What the glyph on a fork's frame is, in words (tooltips).
const FORK_GLYPHS := {"gilt": "a gilt sun ring", "iron": "riveted iron", "moss": "a vine", "crimson": "a blood edge",
	"honey": "golden wax pooling", "cherry": "a wick flame"}


# --- the state the orders are checked against -----------------------------------------------------------

## The state `fid`'s orders this turn are checked against: the start-of-turn state with a queued Sacrifice
## applied (RulerRules.state_after_orders) and a queued, legal ResearchOrder as the target. `state` itself
## when neither is queued. Only for the faction's own screens (it reads the private target).
static func view_state(state: GameState, fid: String, orders: Array = []) -> GameState:
	var view := RulerRules.state_after_orders(state, fid, orders)
	var oath := AscensionRules.queued_oath(orders, state, fid)
	if oath != null and view.find_faction(fid).oath_target != oath.node_id and AscensionRules.check_research(view, fid, oath.node_id).is_empty():
		view = state.deep_copy([]) if view == state else view
		AscensionRules.set_target(view, fid, oath.node_id)
	var queued := AscensionRules.queued_research(orders, state, fid)
	if queued == null or AscensionRules.research_target(view, fid) == queued.node_id:
		return view
	if not AscensionRules.check_research(view, fid, queued.node_id).is_empty():
		return view
	if view == state:
		view = state.deep_copy([])
	AscensionRules.set_target(view, fid, queued.node_id)
	return view


## The node the faction's queued ResearchOrder names, or "".
static func queued_node(orders: Array) -> String:
	var q := AscensionRules.queued_research(orders)
	return q.node_id if q != null else ""


## A node's effect, then what it would change now, said once when the two are the same words ("When your armies capture a province, you take
## gold ... If researched: when your armies capture a province, you take gold ...": players, rounds 1 and 2).
static func with_preview(effect: String, preview: String) -> String:
	if preview.is_empty() or effect.to_lower().trim_suffix(".") == preview.to_lower().trim_suffix("."):
		return effect
	return "%s If researched: %s." % [effect, preview]


# --- node cards -----------------------------------------------------------------------------------------

## One node card. `own` is the faction's own panel; otherwise only public facts are read (researched or not,
## closed), never "researching", "available" or an ETA, which could give the target away.
## Returns {"node", "name", "kind", "kind_name", "cost", "branch", "state" (an AscensionRules state, or
## "unresearched" for the enemy), "state_line", "reason", "effect" (one line), "detail" (the full effect with
## the faction's numbers now), "eta", "done_turn", "number_text" (cost and ETA), "breakdown" (behind
## number_text), "codex", "can_research", "is_oath", "queued", "colour"}.
static func card(state: GameState, fid: String, nid: String, orders: Array = [], own: bool = true) -> Dictionary:
	var out := _card(state, fid, nid, orders, own)
	if not DeepResearch.is_node(nid):
		return out
	# 12-22 (Research: Deep): a deep node's card adds its step, its road and the short line the small card shows; its effect is
	# the node's own sentence, and a card that is not open to research explains its price with Breadth.
	var n := DeepResearch.node(nid)
	var road := DeepResearch.road(fid, String(n.road))
	out["step"] = String(n.step)
	out["road"] = String(n.road)
	out["short"] = String(n.short)
	out["colour_html"] = String(road.get("colour", ""))
	out["is_deep_oath"] = String(n.step) == DeepPathData.OATH
	out["currency"] = DeepResearch.renown_name(fid) if DeepResearch.paid_by_deeds(state, fid, nid) else ""
	if not String(out.currency).is_empty():  # 12-23 (two tracks): priced in the deed currency, never in research
		out.cost = DeepResearch.mark(state, fid, nid)
		out.eta = 0
		out.breakdown = {"title": "Cost of %s" % String(n.name), "description": String(DeepPathData.OATH_TRACK[fid].text),
			"lines": [{"label": "%s %s" % [DeepResearch._a(DeepResearch.step_name(nid)), DeepResearch.step_name(nid)], "value": int(out.cost),
				"note": "in %s, which your deeds earn; you have %d" % [String(out.currency), DeepResearch.level(state, fid) if own else 0]}],
			"total_label": "%s it costs" % String(out.currency), "total": int(out.cost), "codex": "oath_track"}
	out.detail = String(n.text) if own else their(String(n.text))
	if DeepResearch.only_spells(nid) and not MagicRules.has_magic(state):  # 12-30: the first games: a spell nobody can cast is not sold as one
		out.short = "Opens the road" if String(n.step) == DeepPathData.OPENING else "Counts for the road"
		out.detail = "It teaches spells, and this game is played without magic: here it only %s." % ("opens %s" % String(n.road_name) if String(n.step) == DeepPathData.OPENING
			else "counts toward %s" % String(n.road_name))
	if out.is_deep_oath:
		out.detail += " " + DeepResearch.closes_text(fid, nid)
	var opens := DeepResearch.breadth_if_opened(state, fid, nid) if own and String(n.step) == DeepPathData.OPENING else 0
	out["opens_breadth"] = opens
	if opens > 0 and String(out.state) != AscensionRules.RESEARCHED:
		out.detail += " It opens another road: everything you research after it costs %d more (Breadth)." % opens
	if not bool(out.can_research) and String(out.state) != AscensionRules.RESEARCHING:
		out.breakdown = {"title": "Cost of %s" % String(n.name), "description": String(out.breakdown.get("description", "")),
			"lines": DeepResearch.price_lines(state, fid, nid), "total_label": "Research it costs",
			"total": DeepResearch.price(state, fid, nid), "codex": "deep_research"}
	return out


static func _card(state: GameState, fid: String, nid: String, orders: Array = [], own: bool = true) -> Dictionary:
	var view := view_state(state, fid, orders) if own else state
	var n := AscensionRules.node_data(nid)
	var name := AscensionRules.node_name(nid)
	var cost := AscensionRules.price(state, fid, nid)
	var side := String(n.get("branch", ""))
	var out := {"node": nid, "name": name, "kind": AscensionRules.node_kind(nid), "kind_name": AscensionRules.kind_name(nid),
		"cost": cost, "branch": side, "state": "", "state_line": "", "reason": "", "effect": String(n.get("text", "")),
		"detail": "", "eta": 0, "done_turn": 0, "number_text": "", "breakdown": {}, "codex": String(n.get("codex", "path_node")),
		"can_research": false, "is_oath": AscensionRules.is_oath(nid), "queued": own and orders.any(func(o): return o is ResearchOrder and o.node_id == nid),
		"colour": String(AscensionRules.branch_data(side).get("colour", ""))}
	var st := AscensionRules.node_state(view, fid, nid)
	var done_turn := AscensionRules.researched_turn(view, fid, nid)
	# 12-22 (too much text): what the card's face says. "short": one effect line (a transformation: what it brings; an Oath: its
	# rule, without "Swears to..."). "glance": state and cost in one line. Everything else is the card's hover.
	var short := String(out.effect)
	if AscensionRules.node_kind(nid) == PathData.TRANSFORMATION:
		short = Herald.brings(fid, nid, {}, "", not own)
	elif out.is_oath:
		short = Herald._after_first_sentence(short)
	out["short"] = short if own else their(short)
	out["glance"] = "Not researched"
	if not own:
		out.effect = their(String(out.effect))
		out.detail = out.effect
		out.breakdown = cost_breakdown(nid, "", state.pace)
		out.number_text = "%d research" % cost
		match String(st.state):
			AscensionRules.RESEARCHED:
				out.state = AscensionRules.RESEARCHED
				out.state_line = "Researched on turn %d" % done_turn
				out.glance = "Researched, turn %d" % done_turn
				out.breakdown = cost_breakdown(nid, "They finished it at the end of turn %d." % done_turn, state.pace)
			AscensionRules.CLOSED:
				out.state = AscensionRules.CLOSED
				out.reason = their_closed_reason(view, fid)
				out.state_line = "Closed: they swore the other Oath"
				out.glance = "Closed"
				out.breakdown = cost_breakdown(nid, String(out.reason), state.pace)
			_:
				out.state = "unresearched"
				out.state_line = "Not researched"
				out.reason = "What they research next is their secret, as yours is to them."
		return out
	out.state = String(st.state)
	out.reason = String(st.reason)
	var fc := Forecast.research(state, fid, orders, nid)
	match out.state:
		AscensionRules.RESEARCHED:
			out.state_line = "Researched on turn %d" % done_turn
			out.detail = "%s: %s." % [name, _cap(AscensionRules._effects_now(view, fid, nid, false))] if not DeepResearch.is_node(nid) else String(n.get("text", ""))
			out.breakdown = cost_breakdown(nid, "%s Its effect works now." % String(out.reason), state.pace)
			out.number_text = "%d research, paid" % cost
			out.glance = "Researched, turn %d" % done_turn
		AscensionRules.CLOSED:
			out.state_line = "Closed for the rest of the game" if not (AscensionRules.is_arcana(nid) and DeepResearch.is_deep(state, fid)) \
				else "Not researched here"  # in a game of roads a spell comes with a road's node: it said "closed" and "research that" in one card (players, round 4)
			out.glance = "Closed"
			out.detail = out.effect
			out.breakdown = cost_breakdown(nid, out.reason, state.pace)
			out.number_text = "%d research" % cost
		AscensionRules.NEEDS:
			out.state_line = _needs_line(view, fid, nid)
			var any := int(n.get("requires_any", 0))
			var needs := String(out.state_line) if String(st.code) != "needs_two" else "Needs %s" % TooltipText.count(maxi(1, any - ordinary_done(view, fid)), "more node", "more nodes")
			out.glance = needs
			out.detail = with_preview(String(out.effect), AscensionRules.effect_preview(view, fid, nid))
			out.breakdown = cost_breakdown(nid, out.reason, state.pace)
			out.number_text = "%d research" % cost
		_:
			out.can_research = true
			out.eta = int(fc.eta)
			out.done_turn = int(fc.done_turn)
			out.detail = with_preview(String(out.effect), AscensionRules.effect_preview(view, fid, nid))
			out.breakdown = Breakdown.research_progress(state, fid, orders, nid)
			out.number_text = "%d research · %s" % [cost, eta_words(int(fc.eta), int(fc.done_turn), view.current_turn)]
			var when := "never" if int(fc.eta) < 0 else ("this turn" if int(fc.eta) == 1 else "turn %d" % int(fc.done_turn))
			out.glance = "%s%s" % ["Researching · " if out.state == AscensionRules.RESEARCHING else "Done ", when]
			if out.state == AscensionRules.RESEARCHING:
				out.state_line = "Researching%s" % (" (chosen this turn)" if out.queued else "")
				out.can_research = false
			else:
				out.state_line = "Available: %s if researched next" % eta_short(int(fc.eta))
	return out


## The cards in four columns: [{"kind", "title", "codex", "cards": [card]}], each column in data order.
static func columns(state: GameState, fid: String, orders: Array = [], own: bool = true) -> Array:
	var out := []
	for c in COLUMNS:
		var col: Dictionary = c.duplicate()
		col["cards"] = []
		for nid in AscensionRules.node_ids(fid):
			if AscensionRules.node_kind(nid) == String(c.kind):
				col.cards.append(card(state, fid, nid, orders, own))
		out.append(col)
	return out


## 12-22 (Research: Deep): the deep tree as rows, for a faction that researches one: the Common Lore, then a row a road.
## [{"road" ("" for the Common Lore), "title", "identity", "kind" ("transformation" | "great_work" | ""), "colour" (html),
## "sworn" (this is the road the faction swore), "codex", "cards": [card]}].
static func deep_rows(state: GameState, fid: String, orders: Array = [], own: bool = true) -> Array:
	var tree := DeepResearch.tree(fid)
	var view := view_state(state, fid, orders) if own else state
	var sworn := DeepResearch.sworn_road(view, fid)
	var rows := [{"road": "", "title": "Common Lore", "identity": "open to every road", "kind": "", "colour": "", "sworn": false,
		"codex": "deep_research", "cards": []}]
	for n in tree.get("common", []):
		rows[0].cards.append(card(state, fid, String(n.id), orders, own))
	for r in tree.get("roads", []):
		var row := {"road": String(r.id), "title": String(r.name), "identity": String(r.identity), "kind": String(r.kind),
			"colour": String(r.colour), "sworn": sworn == String(r.id), "codex": String(r.codex), "cards": []}
		for n in r.nodes:
			row.cards.append(card(state, fid, String(n.id), orders, own))
		rows.append(row)
	return rows


## "done at the end of this turn", "done at the end of turn 7 (3 turns)", "never at this pace".
static func eta_words(eta: int, done_turn: int, current_turn: int) -> String:
	if eta < 0:
		return "never at this pace"
	if eta == 1:
		return "done at the end of this turn"
	return "done at the end of turn %d (%d turns)" % [done_turn, eta]


static func eta_short(eta: int) -> String:
	if eta < 0:
		return "never at this pace"
	return "1 turn" if eta == 1 else "%d turns" % eta


## "Needs Drillyard" or "Needs any 2 ordinary nodes (1 so far)".
static func _needs_line(state: GameState, fid: String, nid: String) -> String:
	var n := AscensionRules.node_data(nid)
	for r in n.get("requires", []):
		if not AscensionRules.has_node(state, fid, String(r)):
			return "Needs %s" % AscensionRules.node_name(String(r))
	var any := int(n.get("requires_any", 0))
	if any <= 0:  # "Needs any 0 ordinary nodes (0 so far)" (players, round 4)
		return _cap(String(AscensionRules.node_state(state, fid, nid).get("reason", "It needs an earlier step of its road first.")))
	return "Needs any %d ordinary nodes (%d so far)" % [any, ordinary_done(state, fid)]


static func ordinary_done(state: GameState, fid: String) -> int:
	var done := 0
	for nid in AscensionRules.researched(state, fid):
		if AscensionRules.is_ordinary(nid):
			done += 1
	return done


## A node's cost as a breakdown (one line), with `note` as its description: the panel's numbers on cards
## that are not open to research (researched, closed, needs) still explain themselves.
static func cost_breakdown(nid: String, note: String = "", pace: String = PaceData.shown) -> Dictionary:
	var desc := note if not note.is_empty() else RulesCodex.text("path_node")
	return {"title": "Cost of %s" % AscensionRules.node_name(nid), "description": desc,
		"lines": [{"label": "A %s node" % AscensionRules.kind_name(nid), "value": AscensionRules.node_cost(nid, pace),
			"note": "research points, from your land"}],
		"total_label": "Research it costs", "total": AscensionRules.node_cost(nid, pace), "codex": "path_node"}


## Why the enemy's other side is closed, in public words: "The Aurel Crown swore the Oath of the Dawn on
## turn 5, so the Oath of the Forge and Living Iron are closed to them for the rest of the game."
static func their_closed_reason(state: GameState, fid: String) -> String:
	var sworn := AscensionRules.branch(state, fid)
	if sworn.is_empty():
		return ""
	var oath := String(AscensionRules.branch_data(sworn).get("oath", ""))
	var other := AscensionRules.other_branch(fid, sworn)
	return "%s swore %s on turn %d, so %s and %s are closed to them for the rest of the game." % [
		_cap(_the(state, fid)), AscensionRules.node_ref(oath), AscensionRules.researched_turn(state, fid, oath),
		AscensionRules.node_ref(String(AscensionRules.branch_data(other).get("oath", ""))), AscensionRules.branch_ref(other)]


## A node's one-line effect as the other player reads it ("your" becomes "their").
static func their(text: String) -> String:
	var out := text
	for pair in [["Your ", "Their "], [" your ", " their "], ["you own", "they own"], [" you ", " they "]]:
		out = out.replace(pair[0], pair[1])
	return out


# --- the sidebar ------------------------------------------------------------------------------------------

## The panel's right side. Own: research per turn, the pool, the target and its forecast, and each open
## side's path ETA. Enemy: research per turn, the sworn side and its people, and that the target is secret.
## Returns {"rate": breakdown, "rate_text", "pool", "pool_text", "progress": breakdown, "target", "target_name",
## "cost", "forecast" (Forecast.research), "target_text", "routes": [{"branch", "text", "breakdown", "eta"}],
## "people", "sworn_text", "complete"}.
## `carried` (AscensionRules.carry_on, as the chip's "auto"): with nothing chosen, the node End turn will research by itself; the target
## text then says so, and how to change it (newcomer round 3: "Nothing is being researched" sat beside the chip's "Sanctum Ward · auto").
static func sidebar(state: GameState, fid: String, orders: Array = [], own: bool = true, carried: String = "") -> Dictionary:
	var rate := Breakdown.research_rate(state, fid)
	var out := {"rate": rate, "rate_text": "Research per turn: %d" % int(rate.total), "pool": 0, "pool_text": "",
		"progress": {}, "target": "", "target_name": "", "cost": 0, "forecast": {}, "target_text": "", "routes": [],
		"people": AscensionRules.people_name(state, fid), "sworn_text": sworn_text(state, fid, own),
		"complete": AscensionRules.all_complete(state, fid), "carried": ""}  # M5-5: the arcana too, in a magic game
	out["rate_glance"] = "%d a turn" % int(rate.total)
	out["target_glance"] = ""
	if not own:
		return out
	var view := view_state(state, fid, orders)
	var fc := Forecast.research(state, fid, orders)
	var auto := false
	if String(fc.get("target", "")).is_empty() and not carried.is_empty():
		var cfc := Forecast.research(state, fid, orders, carried)
		if bool(cfc.get("ok", false)):
			fc = cfc
			auto = true
	var pool := AscensionRules.research_points(view, fid)
	out.pool = pool
	out.pool_text = "Research saved: %d" % pool
	out.rate_glance = "%d a turn · %d saved" % [int(rate.total), pool]
	out.progress = Breakdown.research_progress(state, fid, orders)
	out.forecast = fc
	out.target = String(fc.get("target", ""))
	out.target_name = String(fc.get("name", ""))
	out.cost = int(fc.get("cost", 0))
	out.target_text = String(fc.get("text", ""))
	out.carried = String(fc.target) if auto else ""
	if not String(out.target).is_empty() and bool(fc.get("ok", false)):
		out.target_glance = "Never at this pace" if int(fc.eta) < 0 else ("Done this turn" if int(fc.eta) == 1 else "Done turn %d, in %d turns" % [int(fc.done_turn), int(fc.eta)])
	if auto:
		out.target_text = "You have not picked anything, so when you end the turn your research carries on by itself with %s, next along the line you researched last (the top bar's \"auto\"). %s To change it, press Research this on another card." % [
			String(fc.name), out.target_text]
	for side in AscensionRules.branches_for(fid):  # CW-4: the preview's sides too (the Candlewake's Pouring)
		var r := route(view, fid, side)
		if not r.is_empty():
			out.routes.append(r)
	return out


## One side's path ETA (§9.1): "Celestial Host: 50 to go (Oath 20 + 30), about 5 turns at 9 a turn", with a
## breakdown of what is still to research, minus what is saved. {} when the side is closed or transformed.
static func route(state: GameState, fid: String, side: String) -> Dictionary:
	var road := AscensionRules.road_need(state, fid, side)  # M5-8: one function, shared with the Magic tab's delay
	if road.is_empty():
		return {}
	var lines: Array = road.lines
	var parts: Array = road.parts
	var need := int(road.need)
	var pool := AscensionRules.research_points(state, fid)
	var saved := mini(pool, need)
	lines.append({"label": "Research saved now", "value": -saved, "note": "spare points are never lost"})
	var to_go := need - saved
	var rate := int(AscensionRules.research_rate(state, fid).rate)
	var turns := AscensionRules.eta(need, pool, rate)
	var when := "never at this pace" if turns < 0 else "about %s at %d a turn" % [eta_short(turns), rate]
	var name := AscensionRules.branch_name(side)
	var text := "%s: %d to go (%s), %s" % [name, to_go, " + ".join(parts), when]
	var desc := "Everything still to research to become %s, as the board stands now: %s. Capturing or losing a province changes the pace by %d a turn, so this is a guide." % [
		AscensionRules.branch_ref(side), when, int(PathData.RESEARCH.province)]
	return {"branch": side, "text": text, "eta": turns, "to_go": to_go,
		"glance": "%s: %d to go · %s" % [name, to_go, "never" if turns < 0 else eta_short(turns)],
		"breakdown": {"title": "The road to %s" % AscensionRules.branch_ref(side), "description": desc, "lines": lines,
			"total_label": "Research still to go", "total": to_go, "codex": "transformation"}}


## "Sworn to the Celestial Host (the Oath of the Dawn, turn 5); became it on turn 8." or "No Oath sworn yet."
static func sworn_text(state: GameState, fid: String, own: bool) -> String:
	var side := AscensionRules.branch(state, fid)
	if DeepResearch.is_deep(state, fid):  # 12-22 (Research: Deep): the road sworn, of four
		var road := DeepResearch.sworn_road(state, fid)
		if road.is_empty():
			return "No Oath sworn yet: all four roads are open. One Oath closes the far half of the other three." if own else "No Oath sworn yet."
		var oath := DeepResearch.road_node(fid, road, DeepPathData.OATH)
		return "Sworn to %s (%s, turn %d): %s %s." % [String(DeepResearch.road(fid, road).name), AscensionRules.node_name(oath),
			AscensionRules.researched_turn(state, fid, oath), "you are" if own else "they are", DeepResearch.identity(state, fid)]
	if side.is_empty():
		return "No Oath sworn yet: both sides of the fork are open." if own else "No Oath sworn yet."
	var oath := String(AscensionRules.branch_data(side).get("oath", ""))
	var trans := String(AscensionRules.branch_data(side).get("transformation", ""))
	var text := "Sworn to %s (%s, turn %d)" % [AscensionRules.branch_ref(side), AscensionRules.node_ref(oath),
		AscensionRules.researched_turn(state, fid, oath)]
	if AscensionRules.has_node(state, fid, trans):
		text += "; became %s on turn %d" % [AscensionRules.branch_ref(side), AscensionRules.researched_turn(state, fid, trans)]
	return text + "."


# --- the HUD chip -------------------------------------------------------------------------------------------

## The top bar chip (§9.1): {"text" (two short lines), "breakdown", "attention" (nothing chosen and nothing to carry on to:
## the player must pick), "carried" (the node research carries on to, or ""), "tooltip" (what the chip means now, plain),
## "codex"}. "Research: Arbalests" / "12/15 · this turn"; with nothing chosen, `carried` (GameSession.carried_research, the
## node End turn queues) reads "Research: Arbalests" / "12/15 · this turn · auto"; with nothing to carry on to, "Research:
## pick one" / "14 points saved" (newcomer round 1: "14 waiting" read as fourteen picks waiting, not saved points).
static func chip(state: GameState, fid: String, orders: Array = [], carried: String = "") -> Dictionary:
	var fc := Forecast.research(state, fid, orders)
	var progress := Breakdown.research_progress(state, fid, orders)
	var target := String(fc.get("target", ""))
	var pool := AscensionRules.research_points(state, fid)
	if AscensionRules.all_complete(state, fid):  # M5-5: in a magic game, the arcana too; research is then sold
		var done := "nothing left" if MagicRules.has_magic(state) else "path complete"
		return {"text": "Research\n%s" % done, "breakdown": progress, "attention": false, "carried": "", "tooltip": "",
			"codex": "research_sold" if MagicRules.has_magic(state) else "research"}
	var auto := false
	if target.is_empty() and not carried.is_empty():
		var cfc := Forecast.research(state, fid, orders, carried)
		if cfc.get("ok", false):
			fc = cfc
			target = carried
			auto = true
	if target.is_empty() or not fc.get("ok", false):
		return {"text": "Research: pick one\n%s saved" % _count(pool, "point"), "breakdown": progress, "attention": true, "carried": "",
			"tooltip": "Nothing is being researched. Your research points are not lost: they are saved (%d now, %d more a turn), but nothing new is learned until you pick what to research next. Click to choose." % [
				pool, int(AscensionRules.research_rate(state, fid).rate)], "codex": "research_order"}
	var when := "never" if int(fc.eta) < 0 else ("this turn" if int(fc.eta) == 1 else "turn %d" % int(fc.done_turn))
	var tip := ""
	if auto:
		tip = "You have not picked anything, so when you end the turn your research carries on along the line you researched last: %s. Pick something else in the research panel to change it. An Oath or a transformation is never picked for you." % AscensionRules.node_name(carried)
	var plan := AscensionRules.plan(state, fid, orders)  # 12-22: what is queued behind it
	var then := " · then: %s" % AscensionRules.node_name(String(plan[1])) if plan.size() > 1 and not auto else ""
	if not then.is_empty():
		tip = "Queued after %s: %s. Each starts the turn the one before it is done, and spare points carry over. Open the panel to change the order." % [
			String(fc.name), AscensionRules.queue_names(plan.slice(1))]
	return {"text": "Research: %s\n%d/%d · %s%s%s" % [String(fc.name), mini(pool, int(fc.cost)), int(fc.cost), when, " · auto" if auto else "", then],
		"breakdown": progress, "attention": false, "carried": carried if auto else "", "tooltip": tip, "codex": "research"}


static func _count(n: int, word: String) -> String:
	return "%d %s" % [n, word if n == 1 else word + "s"]


# --- the research queue (12-22) ---------------------------------------------------------------------------------

const ORDINALS := ["1st", "2nd", "3rd"]


static func _nth(i: int) -> String:
	return ORDINALS[i] if i < ORDINALS.size() else "%dth" % (i + 1)


## A card's Queue button: {"show", "ok", "text", "title", "tooltip"}. Shown once something is being researched (the plan is not
## empty), on a node that is not the target, researched or closed: "Queue" when it may wait at the end of the plan, greyed with the
## rules' reason when it may not; "In queue: 2nd" on a node that already waits.
static func queue_offer(state: GameState, fid: String, nid: String, orders: Array = []) -> Dictionary:
	var out := {"show": false, "ok": false, "text": "", "title": "", "tooltip": ""}
	var plan := AscensionRules.plan(state, fid, orders)
	if plan.is_empty() or String(plan[0]) == nid:
		return out
	var st := String(AscensionRules.node_state(state, fid, nid).state)
	if st == AscensionRules.RESEARCHED or st == AscensionRules.CLOSED:
		return out
	var at := plan.find(nid)
	if at > 0:
		out.show = true
		out.text = "In queue: %s" % _nth(at - 1)
		out.title = "%s is queued" % AscensionRules.node_name(nid)
		out.tooltip = "It starts by itself when what is ahead of it is done. Change the order, or take it out, under Then on the right."
		return out
	var check := AscensionRules.check_enqueue(state, fid, nid, orders)
	if not check.is_empty() and st == AscensionRules.NEEDS:
		return out  # what it needs is neither researched nor queued: the card already says what it needs
	out.show = true
	out.ok = check.is_empty()
	out.text = "Queue"
	out.title = "Queue %s" % AscensionRules.node_name(nid)
	out.tooltip = String(check.get("reason", "")) if not out.ok else \
		"Researched after %s: it starts by itself the turn that is done, and spare points carry over.%s" % [
			AscensionRules.node_name(String(plan[plan.size() - 1])),
			" Queued, an Oath is sworn when its turn comes, and closes the other side for good: look at its preview first." if AscensionRules.is_oath(nid) else ""]
	return out


## The sidebar's "Then" rows, one per queued node: [{"node", "name", "text" ("1. Arbalests · turn 9"), "tooltip", "actions":
## [{"key" ("sooner", "later", "remove"), "text", "title", "tooltip", "plan" (the plan after the click; [] when it can't be done)}]}].
static func queue_rows(state: GameState, fid: String, orders: Array = []) -> Array:
	var plan := AscensionRules.plan(state, fid, orders)
	var fc := Forecast.research_plan(state, fid, orders)
	var out := []
	for i in range(1, plan.size()):
		var nid := String(plan[i])
		var name := AscensionRules.node_name(nid)
		var when := "never at this pace" if int(fc[i].eta) < 0 else "about turn %d" % int(fc[i].done_turn)
		var sooner := plan.duplicate()
		sooner[i] = plan[i - 1]
		sooner[i - 1] = nid
		var later := plan.duplicate()
		if i + 1 < plan.size():
			later[i] = plan[i + 1]
			later[i + 1] = nid
		else:
			later = []
		var removed := plan.duplicate()
		removed.remove_at(i)
		var actions := []
		for act in [["sooner", "Up", "Sooner", "Research %s before %s." % [name, AscensionRules.node_name(String(plan[i - 1]))], sooner],
				["later", "Dn", "Later", "Research %s after the one below it." % name, later],
				["remove", "X", "Remove", "Take %s out of the queue. Nothing is lost: research points are one pool." % name, removed]]:
			var next: Array = act[4]
			var why := ""
			if not next.is_empty():
				var check := AscensionRules.check_research(state, fid, String(next[0]))
				if check.is_empty():
					check = AscensionRules.check_queue(state, fid, String(next[0]), next.slice(1))
				why = String(check.get("reason", ""))
			actions.append({"key": act[0], "text": act[1], "title": act[2], "tooltip": act[3] if why.is_empty() else why,
				"plan": next if why.is_empty() else []})
		if DeepResearch.paid_by_deeds(state, fid, String(plan[i - 1])) or DeepResearch.paid_by_deeds(state, fid, nid):
			# an Oath bought with deeds holds no research up, so no turn can be counted from it
			out.append({"node": nid, "name": name, "text": "%d. %s" % [i, name], "tooltip": "Paid in %s, which your deeds earn, beside your research." % DeepResearch.renown_name(fid) \
				if DeepResearch.paid_by_deeds(state, fid, nid) else "%d research. It does not wait for %s, which is paid in %s." % [int(fc[i].cost),
					AscensionRules.node_name(String(plan[i - 1])), DeepResearch.renown_name(fid)], "actions": actions})
			continue
		out.append({"node": nid, "name": name, "text": "%d. %s · %s" % [i, name, when.trim_prefix("about ")],
			"tooltip": "%s research. Done %s if your research per turn stays as it is; it starts when %s is done, with the points left over." % [
				int(fc[i].cost), when, AscensionRules.node_name(String(plan[i - 1]))], "actions": actions})
	return out


## The turn report's "needs you" line (§9.5): "Pick what to research next: nothing is being researched. ..." when the
## faction has no target, something is left to research and nothing to carry on to (AscensionRules.carry_on: then End turn
## keeps research going by itself, so it needs no one); "" otherwise. Own faction only.
static func needs_you(state: GameState, fid: String) -> String:
	if not AscensionRules.has_paths(state) or state.find_faction(fid) == null:
		return ""
	if not AscensionRules.research_target(state, fid).is_empty() or AscensionRules.all_complete(state, fid):
		return ""
	if not AscensionRules.carry_on(state, fid).is_empty():
		return ""
	if AscensionRules.path_complete(state, fid):  # "Pick one", every turn, with a finished path and nothing in it to pick (players, round 6)
		return "Your path is complete. Only spells are left to research: open Magic in the top bar. Your %d research points are saved until then." % AscensionRules.research_points(state, fid)
	return "Pick what to research next: nothing is being researched. Your %d research points are saved, not lost, and you gain %d a turn, but nothing new is learned until you pick. Click Research in the top bar." % [
		AscensionRules.research_points(state, fid), int(AscensionRules.research_rate(state, fid).rate)]


# --- the lock-in preview (§5) --------------------------------------------------------------------------------

## The lock-in preview of the side of the fork `nid` (an Oath or a transformation) is on, built on
## AscensionRules.with_nodes: a copy of the state with the side's Oath and transformation applied (those not
## yet researched), then the transformation's first research-phase province rules (the Wild's first growth,
## the first heal), exactly as the research phase of the turn it completes would leave the board if nothing
## else changes. The screen does no math of its own. Returns {"ok", "node", "oath", "transformation",
## "branch", "other", "mode" ("oath" before the Oath, "transformation" after it), "header", "when",
## "when_breakdown", "gain": [line], "lose": [line], "units": [row], "map_units": [line], "economy": line,
## "look": {"changed", "new_unit", "colour", "glyph"}, "can_confirm", "confirm_text", "reason", "before", "after"}.
## A line is {"text", "breakdown" (or {}), "tooltip", "codex"}. A row is {"type", "name", "was_name", "new",
## "trait", "cells": {stat: {"before", "after", "changed", "better", "before_bd", "after_bd"}}}.
static func preview(state: GameState, fid: String, nid: String, orders: Array = []) -> Dictionary:
	var side := String(AscensionRules.node_data(nid).get("branch", ""))
	var out := {"ok": false, "node": nid, "branch": side}
	if side.is_empty() or not AscensionRules.has_paths(state) or String(AscensionRules.branch_data(side).get("faction", "")) != fid:
		out["reason"] = "Only the Oaths and transformations of your own path have a lock-in preview."
		return out
	var before := view_state(state, fid, orders)
	var oath := String(AscensionRules.branch_data(side).oath)
	var trans := String(AscensionRules.branch_data(side).transformation)
	var other := AscensionRules.other_branch(fid, side)
	var other_oath := String(AscensionRules.branch_data(other).oath)
	var other_trans := String(AscensionRules.branch_data(other).transformation)
	var sworn := AscensionRules.has_node(before, fid, oath)
	var ids := []
	for id in [oath, trans]:
		if not AscensionRules.has_node(before, fid, id):
			ids.append(id)
	var after := after_state(before, fid, ids)
	var first_spread := AscensionRules.wild_spread_picks(AscensionRules.with_nodes(before, fid, ids), fid) if not ids.is_empty() else []
	out.ok = true
	out.oath = oath
	out.transformation = trans
	out.other = other
	out.mode = "transformation" if sworn else "oath"
	out.before = before
	out.after = after
	var fx := AscensionRules.node_effects(trans)

	# 1. The header and 2. when.
	var oath_fc := Forecast.research(state, fid, orders, oath)
	var trans_fc := Forecast.research(state, fid, orders, trans)
	if sworn:
		out.header = "Become %s? You swore %s on turn %d, so this is the road you are on: nothing more is closed." % [
			AscensionRules.branch_ref(side), AscensionRules.node_ref(oath), AscensionRules.researched_turn(before, fid, oath)]
		out.when = _when_trans(before, trans, trans_fc)
		out.when_breakdown = Breakdown.research_progress(state, fid, orders, trans) if trans_fc.get("ok", false) else cost_breakdown(trans, String(trans_fc.get("reason", "")), state.pace)
	else:
		out.header = "Swear %s? It leads to %s and closes %s for the rest of the game." % [AscensionRules.node_ref(oath),
			AscensionRules.branch_ref(side), AscensionRules.branch_ref(other)]
		out.when = _when_oath(before, fid, oath, side, oath_fc)
		out.when_breakdown = Breakdown.research_progress(state, fid, orders, oath) if oath_fc.get("ok", false) else cost_breakdown(oath, String(oath_fc.get("reason", "")), state.pace)

	# 3. You gain.
	var gain := []
	if not sworn:
		gain.append(_economy_line(before, after, fid, oath, true))
	for type_id in fx.get("rename", {}):
		gain.append(_changed_unit_line(before, after, fid, String(type_id), String(fx.rename[type_id]), trans))
	var new_id := String(fx.get("new_unit", ""))
	if not new_id.is_empty():
		gain.append(_new_unit_line(after, fid, new_id, trans))
	gain.append(_province_rule_line(after, fid, trans, first_spread))
	var opens := String(fx.get("opens_mandate", ""))
	if not opens.is_empty():
		var sb := Breakdown.sacrifice_cost(opens)
		gain.append({"text": "%s can be bought by sacrifice (%d power): %s" % [RulerRules.mandate_name(opens), int(sb.total),
			String(RulerRules.mandate_data(opens).get("effect", ""))], "breakdown": sb, "tooltip": "",
			"codex": String(RulerRules.mandate_data(opens).get("codex", "mandates"))})
	out.gain = gain

	# 4. You lose access to.
	var lose := []
	if sworn:
		lose.append({"text": "Nothing more: %s closed when you swore %s on turn %d." % [AscensionRules.branch_ref(other),
			AscensionRules.node_ref(oath), AscensionRules.researched_turn(before, fid, oath)], "breakdown": {},
			"tooltip": TooltipText.plain("The fork", RulesCodex.text("fork")), "codex": "fork", "rule": true})
	else:
		lose.append(_economy_line(before, AscensionRules.with_nodes(before, fid, [other_oath]), fid, other_oath, false))
		var ofx := AscensionRules.node_effects(other_trans)
		var bits := []
		for type_id in ofx.get("rename", {}):
			bits.append("your %s never become %s" % [AscensionRules.base_unit_name(fid, String(type_id)), String(ofx.rename[type_id])])
		var other_new := String(ofx.get("new_unit", ""))
		if not other_new.is_empty():
			var d: Dictionary = AscensionRules.new_unit_data(other_new)
			bits.append("no %s (%d hp, attack %d, defense %d, %d gold, %s)" % [String(d.name), int(d.hp), int(d.attack),
				int(d.defense), int(d.cost), String(d.trait)])
		var orule: Dictionary = ofx.get("province_rule", {})
		if not orule.is_empty():
			bits.append("no %s" % String(AscensionRules.province_rule_data(String(orule.id)).get("name", "")).trim_prefix("the "))
		lose.append({"text": "%s: %s." % [AscensionRules.node_name(other_trans), ", ".join(bits)], "breakdown": cost_breakdown(other_trans,
			String(AscensionRules.node_data(other_trans).get("text", "")), state.pace), "tooltip": "",
			"codex": String(AscensionRules.node_data(other_trans).get("codex", "transformation"))})
		var other_opens := String(ofx.get("opens_mandate", ""))
		if not other_opens.is_empty():
			lose.append({"text": "%s never opens for sacrifice." % RulerRules.mandate_name(other_opens), "breakdown": {},
				"tooltip": TooltipText.plain(RulerRules.mandate_name(other_opens), String(RulerRules.mandate_data(other_opens).get("effect", ""))),
				"codex": String(RulerRules.mandate_data(other_opens).get("codex", "mandates"))})
	var forswears := String(fx.get("forswears", ""))
	if not forswears.is_empty():
		var kept := " You have it, so you keep it." if RulerRules.has_mandate(before, fid, forswears) else " Mandates you already have stay."
		lose.append({"text": "%s can no longer be bought by sacrifice.%s" % [RulerRules.mandate_name(forswears), kept], "breakdown": {},
			"tooltip": TooltipText.plain("Forsworn: %s" % RulerRules.mandate_name(forswears), "%s %s" % [
				String(RulerRules.mandate_data(forswears).get("effect", "")), RulesCodex.text("forsworn")]), "codex": "forsworn"})
	out.lose = lose

	# 5. Your units, before and after.
	var rows := []
	var fa := after.find_faction(fid)
	for ut in fa.unit_types:
		if ut.is_ruler:
			continue
		var is_new: bool = ut.id == new_id
		var row := {"type": ut.id, "name": ut.name, "was_name": AscensionRules.base_unit_name(fid, ut.id) if fx.get("rename", {}).has(ut.id) else "",
			"new": is_new, "commander": ut.is_commander, "trait": ut.trait_id, "cells": {}}
		for stat in STATS:
			var a := Breakdown.unit_stat(after, fid, ut.id, stat)
			var b := Breakdown.unit_stat(before, fid, ut.id, stat) if not is_new else {}
			var changed := not is_new and int(a.total) != int(b.total)
			var up := not is_new and int(a.total) > int(b.total)
			row.cells[stat] = {"after": int(a.total), "before": int(b.get("total", 0)), "changed": changed, "up": up,
				"better": up != (stat == "cost"), "after_bd": a, "before_bd": b}
		rows.append(row)
	out.units = rows
	var map_units := []
	for type_id in fx.get("rename", {}):
		var count := 0
		for army in before.armies:
			if army.owner != fid:
				continue
			for u in army.units:
				if u.type.id == String(type_id):
					count += 1
		if count == 0:
			continue
		var hb := RulerRules.unit_stats(before, fid, String(type_id))
		var ha := RulerRules.unit_stats(after, fid, String(type_id))
		var bits := []
		for stat in ["hp", "attack", "defense", "morale"]:
			var d := int(ha[stat]) - int(hb[stat])
			if d != 0:
				bits.append("%+d %s" % [d, "hp" if stat == "hp" else stat])
		map_units.append({"text": "Your %s on the map (%s) become %s at once: %s each, now and for every recruit." % [
			AscensionRules.base_unit_name(fid, String(type_id)), TooltipText.count(count, "unit"), String(fx.rename[type_id]), ", ".join(bits) if not bits.is_empty() else "the same numbers"],
			"breakdown": Breakdown.unit_stat(after, fid, String(type_id), "hp"), "tooltip": "", "codex": "transformation"})
	out.map_units = map_units

	# The economy: income per turn before and after, as the board stands now.
	var ib := Breakdown.income(before, fid)
	var ia := Breakdown.income(after, fid)
	var econ_text := "Income per turn: %d now, %d once you are %s (as the board stands now%s)." % [int(ib.total), int(ia.total),
		AscensionRules.branch_ref(side), ", after the Wild's first growth" if not first_spread.is_empty() else ""]
	out.economy = {"text": econ_text, "breakdown": ia, "before_breakdown": ib, "tooltip": "", "codex": "income",
		"before": int(ib.total), "after": int(ia.total)}

	# 6. How they will look: placeholders until the portraits land (§12.3).
	var colour := String(AscensionRules.branch_data(side).get("colour", ""))
	var changed_id := ""
	for type_id in fx.get("rename", {}):
		changed_id = String(type_id)
	out.look = {"changed": changed_id, "changed_name": String(fx.get("rename", {}).get(changed_id, "")),
		"changed_was": AscensionRules.base_unit_name(fid, changed_id), "new_unit": new_id,
		"new_name": String(AscensionRules.new_unit_data(new_id).get("name", "")), "colour": colour,
		"glyph": String(FORK_GLYPHS.get(colour, ""))}

	# 7. The confirm step.
	var target := trans if sworn else oath
	var check := AscensionRules.check_research(before, fid, target)
	out.target = target
	out.can_confirm = check.is_empty() and AscensionRules.research_target(before, fid) != target
	out.confirm_text = "Research %s" % AscensionRules.node_name(trans) if sworn else "Swear the Oath"
	out.reason = String(check.get("reason", ""))
	if check.is_empty() and not out.can_confirm:
		out.reason = "You are already researching %s." % AscensionRules.node_name(target)
	return out


## `before` with `ids` (the side's Oath and transformation not yet researched) applied by with_nodes, then
## the transformation's first research-phase province rules (§3.4: they run in the turn it completes).
static func after_state(before: GameState, fid: String, ids: Array) -> GameState:
	var after := AscensionRules.with_nodes(before, fid, ids)
	if not ids.is_empty():
		AscensionRules.province_rules_step(after, fid)
	return after


static func _when_oath(state: GameState, fid: String, oath: String, side: String, fc: Dictionary) -> String:
	var trans := String(AscensionRules.branch_data(side).transformation)
	var lock := "Nothing is closed until the Oath is done; until then you can change your research freely."
	if not fc.get("ok", false):
		return "Not yet: %s %s" % [String(fc.get("reason", "")), lock]
	var rate := int(fc.rate)
	var text := "Oath: %d research, %s at %d a turn." % [int(fc.cost), eta_words(int(fc.eta), int(fc.done_turn), state.current_turn), rate]
	var then: Dictionary = fc.get("then", {})
	if not then.is_empty() and int(then.get("done_turn", -1)) > 0:
		text += " %s then needs %d more: about turn %d." % [_cap(AscensionRules.branch_ref(side)), AscensionRules.node_cost(trans, state.pace),
			int(then.done_turn)]
	return "%s %s" % [text, lock]


static func _when_trans(state: GameState, trans: String, fc: Dictionary) -> String:
	if AscensionRules.has_node(state, String(AscensionRules.node_data(trans).faction), trans):
		return "Done: you became %s on turn %d." % [AscensionRules.branch_ref(String(AscensionRules.node_data(trans).branch)),
			AscensionRules.researched_turn(state, String(AscensionRules.node_data(trans).faction), trans)]
	if not fc.get("ok", false):
		return "Not yet: %s" % String(fc.get("reason", ""))
	return "%s: %d research, %s at %d a turn." % [AscensionRules.node_name(trans), int(fc.cost),
		eta_words(int(fc.eta), int(fc.done_turn), state.current_turn), int(fc.rate)]


## An Oath's economy rule with the faction's numbers now. `gain` false: the side it closes.
static func _economy_line(before: GameState, after: GameState, fid: String, oath: String, gain: bool) -> Dictionary:
	var rule := AscensionRules.economy_rule_name(oath)
	var effect := AscensionRules.effect_preview(before, fid, oath)
	var codex_key := String(AscensionRules.economy_rule_data(oath).get("codex", "oath"))
	var bd := Breakdown.income(after, fid)
	var fx := AscensionRules.node_effects(oath)
	if fx.has("blood_levy"):
		# Blood Levy changes prices, not income: its breakdown is a regular unit's price.
		var f := after.find_faction(fid)
		for ut in f.unit_types:
			if not ut.is_commander and not ut.is_ruler:
				bd = Breakdown.unit_stat(after, fid, ut.id, "cost")
				break
	var text := "%s: %s." % [_cap(AscensionRules.node_ref(oath)), effect] if gain \
		else "%s and %s: %s." % [_cap(AscensionRules.node_ref(oath)), rule, effect]
	return {"text": text.replace("..", "."), "breakdown": bd, "tooltip": "", "codex": codex_key}


static func _changed_unit_line(before: GameState, after: GameState, fid: String, type_id: String, new_name: String, trans: String) -> Dictionary:
	var hb := RulerRules.unit_stats(before, fid, type_id)
	var ha := RulerRules.unit_stats(after, fid, type_id)
	var bits := []
	var bd := {}
	for stat in STATS:
		if int(ha[stat]) != int(hb[stat]):
			bits.append("%s %d (was %d)" % [String(STAT_HEADS[stat]).to_lower(), int(ha[stat]), int(hb[stat])])
			if bd.is_empty():
				bd = Breakdown.unit_stat(after, fid, type_id, stat)
	var f := after.find_faction(fid)
	var ut := TurnResolver.recruitable_type(f, type_id)
	return {"text": "Your %s become %s: %s. %s stays." % [AscensionRules.base_unit_name(fid, type_id), new_name,
		", ".join(bits), ut.trait_id if ut else ""], "breakdown": bd, "tooltip": "",
		"codex": String(AscensionRules.node_data(trans).get("codex", "transformation"))}


static func _new_unit_line(after: GameState, fid: String, new_id: String, trans: String) -> Dictionary:
	var us := RulerRules.unit_stats(after, fid, new_id)
	var f := after.find_faction(fid)
	var ut := TurnResolver.recruitable_type(f, new_id)
	var cap := after.find_province(f.capital)
	var trait_text := ut.trait_description if ut else ""
	var trait_key := AutoBattleResolver.codex_id_for_trait(ut.trait_id) if ut else ""
	var codex_key := trait_key if RulesCodex.ENTRIES.has(trait_key) else String(AscensionRules.node_data(trans).get("codex", "transformation"))
	return {"text": "New unit: %s (%d hp, attack %d, defense %d, morale %d, %d gold), recruited at %s. %s: %s" % [String(us.name),
		int(us.hp), int(us.attack), int(us.defense), int(us.morale), int(us.cost), cap.name if cap else "your capital",
		ut.trait_id if ut else "", trait_text], "breakdown": Breakdown.unit_stat(after, fid, new_id, "cost"), "tooltip": "", "codex": codex_key}


static func _province_rule_line(after: GameState, fid: String, trans: String, first_spread: Array) -> Dictionary:
	var rule := AscensionRules.province_rule(after, fid)
	var text := AscensionRules.province_rule_sentence(after, fid, true)
	if not first_spread.is_empty():
		text += " The first to grow: %s." % String(first_spread[0].name)
	var codex_key := String(rule.get("codex", "transformation"))
	return {"text": text, "breakdown": {}, "rule": true, "tooltip": TooltipText.plain(String(rule.get("name", "")).capitalize(), RulesCodex.text(codex_key)),
		"codex": codex_key if RulesCodex.ENTRIES.has(codex_key) else String(AscensionRules.node_data(trans).get("codex", "transformation"))}


# --- the victory screen ------------------------------------------------------------------------------------

## How many nodes a victory line lists in full; past it the line is the outcome and a count, the list in its hover.
const VICTORY_NODES := 4


## Each faction's path for the victory screen (§9.1): [{"faction", "name", "text", "tooltip"}], "Aurel Crown:
## Drillyard (turn 2), Market Charters (turn 3), the Oath of the Dawn (turn 5), Celestial Host (turn 8).
## Became the Celestial Host." [] without paths.
static func victory_lines(state: GameState) -> Array:
	var out := []
	if not AscensionRules.has_paths(state):
		return out
	for f in state.factions:
		var taken := []
		for nid in AscensionRules.researched(state, f.id):
			if DeepResearch.is_deep(state, f.id) and not DeepResearch.is_node(nid):
				continue  # it came with a road's node, which is on the list (players, round 4: "two researches listed twice")
			taken.append("%s (turn %d)" % [AscensionRules.node_name(nid), AscensionRules.researched_turn(state, f.id, nid)])
		var people := AscensionRules.people_name(state, f.id)
		var side := AscensionRules.branch(state, f.id)
		var outcome := "Became %s." % AscensionRules.branch_ref(side) if not people.is_empty() \
			else ("Sworn to %s, not yet transformed." % AscensionRules.branch_ref(side) if not side.is_empty() else "Swore no Oath.")
		if DeepResearch.is_deep(state, f.id) and not DeepResearch.identity(state, f.id).is_empty():  # "Swore no Oath" over "Oath of the Writ (turn 6)"
			outcome = "Became %s." % DeepResearch.identity(state, f.id)
		var full := "%s: %s. %s" % [f.faction_name, ", ".join(taken) if not taken.is_empty() else "nothing researched", outcome]
		# Newcomer round 2: a long game's list ran past the results page's edge. Past VICTORY_NODES nodes the line is the outcome and
		# how many, deliberately; the whole list, in order with its turns, is the hover.
		var text := full if taken.size() <= VICTORY_NODES else "%s: %s %d researched, the last %s. Hover for the list." % [
			f.faction_name, outcome, taken.size(), String(taken.back())]
		out.append({"faction": f.id, "name": f.faction_name, "text": text, "full": full,
			"tooltip": TooltipText.plain("The path of the %s" % f.faction_name, "%s\n\n%s" % [full, AscensionRules.path_name(f.id).capitalize()])})
	return out


# --- helpers ----------------------------------------------------------------------------------------------

static func _the(state: GameState, fid: String) -> String:
	var f := state.find_faction(fid)
	return "the " + (f.faction_name if f else "enemy")


static func _cap(text: String) -> String:
	return RulerRules._cap(text)


## Newcomer round 2: the plain words of the first carried-on research (the turn-start notice and the turn report say it once): what was picked and why, and how to choose.
static func auto_research_text(node_id: String) -> String:
	return "You hadn't picked anything, so your research carried on by itself: %s, next along the line you researched last. It never picks an Oath or a transformation for you. To choose, click Research at the top left; the chip says \"auto\" while it chooses." % AscensionRules.node_name(node_id)
