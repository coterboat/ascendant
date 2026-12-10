extends "res://tests/test_case.gd"
## The bar's line 2 (docs/cloud-run-1209.md: "the Candlewake are a core faction"): complete to the others' standard. Every
## Candlewake item, enumerated FROM THE DATA (FactionData, PathData, MagicData, MarkData, RulerData, MandateData,
## BuildPresetData, FortData), so a new row is caught here without anyone editing this file, has its explanation:
##   tip     a non-empty plain-words tooltip or forecast, from the function the UI calls for it;
##   codex   a RulesCodex entry that exists (its own, or the codex key the UI attaches);
##   report  a turn-report line for the events it makes (the event's text, and TurnReportText.line on it), where it makes any.
## Each category also spot-checks its Crown counterpart through the same functions ("to the others' standard"), so the test
## proves parity, not only presence. The Wake and the Wick have no Crown counterpart (the Crown marks no land and burns no
## flame); their parity is that every one of their events carries a codex key and a sentence, as the Crown's do.
##
## A check that genuinely fails today is listed in KNOWN_GAPS, by name, with why: the test notes it (the runner prints the
## notes) instead of failing, and fails once it is fixed, so the list is taken down as the gaps close. The per-feature tests
## (test_cw2_explain, test_cw3_wake, test_cw5_magic, test_codex_factions, test_cw_gaps, test_newcomer6_teach,
## test_newcomer7_foe) check what each explanation says; this one checks that every item has one.

const CROWN := "kingdom"
const WAKE := "candlewake"

## "<item>/<check>": why it is a gap. Each one is noted in the run; a listed gap that is no longer one fails the test.
const KNOWN_GAPS := {
	# The Vigil lifts a flame in the Wick step, and the report's line is the plain flame_changed sentence ("... burns hotter:
	# flame 1."): the event carries why == "vigil" and links the Wick's codex entry, but its words never name the Vigil, so the
	# reader can't tell Mother Tallow did it. (The Harvest's line names "Half-Death's Harvest".)
	"ruler mother_tallow/report names its ability": "the flame_changed line of a Vigil lift doesn't say 'Vigil'",
}

## The Crown's counterparts the parity checks read, by category.
const CROWN_UNIT := "spearmen"
const CROWN_RULER := "aurel_king"
const CROWN_MANDATE := "royal_armories"
const CROWN_PATH := ["crown_drillyard", "crown_charters", "crown_oath_dawn", "crown_celestial_host"]
const CROWN_RITUAL := "dawn_blessing"

var _counts := {}


# --- helpers ----------------------------------------------------------------------------------------------------------------

## One check of one item. Not on KNOWN_GAPS: it must hold. On KNOWN_GAPS: it is noted, and it must still be a gap.
func _hold(item: String, check: String, ok: bool, detail: String = "") -> void:
	var key := "%s/%s" % [item, check]
	if KNOWN_GAPS.has(key):
		assert_false(ok, "%s is on KNOWN_GAPS but holds now: take it off the list" % key)
		_notes.append("known gap: %s: %s" % [key, KNOWN_GAPS[key]])
	else:
		assert_true(ok, "%s %s" % [key, detail])


func _codex(item: String, key: String) -> void:
	_hold(item, "codex", RulesCodex.ENTRIES.has(key) and not RulesCodex.text(key).strip_edges().is_empty(), "(codex key '%s')" % key)


func _tip(item: String, text: String, must_contain: String = "") -> void:
	_hold(item, "tip", not text.strip_edges().is_empty() and (must_contain.is_empty() or text.contains(must_contain)),
		"(tip '%s' should name '%s')" % [text.left(160), must_contain])


## The event's own sentence and its turn-report line (as `viewer` reads it) are both non-empty, and it links a codex entry.
func _report(item: String, s: GameState, e: Dictionary, events: Array = [], must_contain: String = "", viewer: String = WAKE) -> void:
	var line := TurnReportText.line(e, events if not events.is_empty() else [e], s, viewer)
	_hold(item, "report", not String(e.get("text", "")).is_empty() and not line.strip_edges().is_empty()
		and (must_contain.is_empty() or line.contains(must_contain)), "(%s line '%s' should name '%s')" % [e.get("type", ""), line, must_contain])
	if e.has("codex"):
		_codex(item + " event", String(e.codex))


func _count(category: String, n: int) -> void:
	_counts[category] = n
	_notes.append("%s: %d items" % [category, n])
	assert_true(n > 0, "%s: the data lists some" % category)


func _game(ruler: String = "half_death", flags: Dictionary = {"magic": true}, seats: Array = [CROWN, WAKE], map_id: String = "") -> GameState:
	var errors := []
	var builds := {WAKE: {"ruler": ruler, "mandates": []}, CROWN: {"ruler": CROWN_RULER, "mandates": []}}
	if seats.has("beasts"):
		builds["beasts"] = "fang_chieftain"
	var s := GameState.create(23, seats, flags, builds if map_id.is_empty() else {}, errors, map_id)
	assert_eq(errors, [], "the game starts")
	for f in s.factions:
		f.gold = 500
	return s


func _with(s: GameState, fid: String, nodes: Array) -> GameState:
	var out := AscensionRules.with_nodes(s, fid, nodes)
	assert_true(out != null, "%s researched: %s" % [fid, nodes])
	return out


func _resolve(s: GameState, orders: Dictionary) -> Dictionary:
	var r := TurnResolver.resolve(s, orders, TurnResolver.seed_for_turn(s))
	assert_true(r.new_state != null, "the turn resolves: %s" % [r.get("errors", [])])
	return r


func _of(r: Dictionary, type: String) -> Array:
	return r.events.filter(func(e): return String(e.type) == type)


func _trait_key(trait_id: String) -> String:
	return "trait_" + trait_id.to_lower().replace(" ", "_")


## A path's nodes in a legal research order (the tiers first, then the Oath, then its transformation) up to `node_id`.
func _path_to(fid: String, node_id: String) -> Array:
	var nodes: Array = AscensionRules.path_data(fid).nodes
	var n := AscensionRules.node_data(node_id)
	var out := []
	match String(n.kind):
		PathData.TIER2:
			out = Array(n.requires)
		PathData.OATH:
			for m in nodes:  # requires_any of the ordinary nodes: the first ones
				if out.size() < int(n.requires_any) and PathData.ORDINARY.has(String(m.kind)) and Array(m.requires).is_empty():
					out.append(String(m.id))
		PathData.TRANSFORMATION:
			for r in n.requires:
				out += _path_to(fid, String(r))
				out.append(String(r))
	return out


# --- units (the host, the candlebeasts, the commander, the paths' units and looks, the mage, the Snuffed, the ram) -------------

func test_every_unit_has_its_tooltip_codex_and_recruit_line() -> void:
	var s := _game("half_death", {"magic": true, "sieges": true})
	var f := s.find_faction(WAKE)
	var row := FactionData.row(WAKE)
	var orders := []
	var ids := []
	for u in row.unit_types:
		var id := String(u.id)
		ids.append(id)
		var ut := TurnResolver.recruitable_type(f, id, s)
		assert_true(ut != null, "%s is on the roster" % id)
		if ut == null:
			continue
		var item: String = "unit " + id
		_tip(item, Breakdown.unit_type_short(ut), ut.get_trait_desc())
		_hold(item, "trait words", not ut.get_trait_desc().is_empty(), "(trait %s has words)" % ut.trait_id)
		_codex(item, _trait_key(ut.trait_id))
		if MarkRules.is_poured(ut):  # the candlebeasts: their family line, their codex, the refusal's reason elsewhere
			_tip(item + " (poured)", Breakdown.unit_type_short(ut), MarkRules.family_line(ut))
			_codex(item, String(MarkData.row(WAKE).poured.codex))
			var away := s.find_province(s.find_province(f.capital).neighbors[0])
			_tip(item + " (refused)", MarkRules.pour_reason(s, WAKE, ut, away.id), String(MarkData.row(WAKE).poured.many))
		orders.append(RecruitOrder.new(id))
	# The commander.
	var cmd := TurnResolver.recruitable_type(f, String(row.commander.id), s)
	_tip("unit " + String(row.commander.id), Breakdown.unit_type_short(cmd), cmd.get_trait_desc())
	_codex("unit " + String(row.commander.id), _trait_key(cmd.trait_id))
	_codex("unit " + String(row.commander.id), "commander")
	# The siege engine (FortData.ENGINES: the Guttering Ram).
	var ram := SiegeRules.engine_type(WAKE)
	assert_true(ram != null, "the Candlewake have an engine")
	_tip("unit " + ram.id, "%s: %s" % [ram.trait_id, ram.get_trait_desc()], "")
	_codex("unit " + ram.id, SiegeRules.engine_codex(ram.id))
	# The recruit line: one turn, every roster unit recruited at the capital (its Deep Wake pours the candlebeasts).
	var r := _resolve(s, {WAKE: orders})
	var rec := _of(r, "recruited")
	for id in ids:
		var e: Array = rec.filter(func(x): return TurnReportPanel.recruited_unit(x) == id)
		_hold("unit " + String(id), "report", not e.is_empty(), "(no recruited event: %s)" % [_of(r, "order_rejected").map(func(x): return x.text)])
		if not e.is_empty():
			var name := String(TurnResolver.recruitable_type(f, String(id), s).name)
			_report("unit " + String(id), r.new_state, e[0], r.events, name.left(name.length() - 1))
	_codex("unit recruit event", "recruit")
	# The Crown's counterpart, through the same functions.
	var c := TurnResolver.recruitable_type(s.find_faction(CROWN), CROWN_UNIT, s)
	_tip("crown unit " + CROWN_UNIT, Breakdown.unit_type_short(c), c.get_trait_desc())
	_codex("crown unit " + CROWN_UNIT, _trait_key(c.trait_id))
	var cr := _resolve(s, {CROWN: [RecruitOrder.new(CROWN_UNIT)]})
	_report("crown unit " + CROWN_UNIT, cr.new_state, _of(cr, "recruited")[0], cr.events, "Spearm", CROWN)
	_count("units (host, candlebeasts)", ids.size())


func test_every_path_unit_and_look_is_explained() -> void:
	var base := _game()
	var n := 0
	for node in AscensionRules.path_data(WAKE).nodes:
		if String(node.kind) != PathData.TRANSFORMATION:
			continue
		var nid := String(node.id)
		var s := _with(base, WAKE, _path_to(WAKE, nid) + [nid])
		var f := s.find_faction(WAKE)
		var fx: Dictionary = node.effects
		# The new unit the transformation adds (PathData.PREVIEW_NEW_UNITS).
		if fx.has("new_unit"):
			n += 1
			var id := String(fx.new_unit)
			var item: String = "path unit " + id
			var ut := TurnResolver.recruitable_type(f, id, s)
			assert_true(ut != null, "%s joins the roster after %s" % [id, nid])
			if ut != null:
				_tip(item, Breakdown.unit_type_short(ut), ut.get_trait_desc())
				_codex(item, _trait_key(ut.trait_id))
				_tip(item + " (named in the transformation)", AscensionRules.transformed_text(s, WAKE, nid, s.current_turn, true), ut.name)
			_codex(item, String(node.codex))
		# The looks it renames (Combwardens, Red Gleaners): the roster says the new name, the transformation's words say it.
		for type_id in fx.get("rename", {}):
			n += 1
			var item: String = "path look %s (%s)" % [fx.rename[type_id], type_id]
			var ut := TurnResolver.recruitable_type(f, String(type_id), s)
			_hold(item, "renamed", ut != null and ut.name == String(fx.rename[type_id]), "(roster name %s)" % (ut.name if ut else "none"))
			if ut != null:
				_tip(item, Breakdown.unit_type_short(ut), ut.get_trait_desc())
			_tip(item + " (preview)", AscensionRules.effect_preview(base, WAKE, nid), String(fx.rename[type_id]))
			_tip(item + " (report)", AscensionRules.transformed_text(s, WAKE, nid, s.current_turn, false), String(fx.rename[type_id]))
			_codex(item, String(node.codex))
	_count("path units and looks", n)


func test_the_mage_and_the_summoned_are_explained() -> void:
	var s := _with(_game(), WAKE, ["draw_the_warmth"])
	var mage := MagicRules.mage_type(WAKE)
	assert_true(mage != null, "the Candlewake have a mage")
	_tip("unit " + mage.id, Breakdown.unit_type_short(mage), mage.get_trait_desc())
	_tip("unit " + mage.id + " (card)", MagicView.mage_card(s, WAKE), "Draw the Warmth")
	_codex("unit " + mage.id, "mage_candlewake")
	_codex("unit " + mage.id, _trait_key(mage.trait_id))
	_tip("unit " + mage.id + " (research line)", MagicRules.done_text(s, WAKE, "draw_the_warmth", s.current_turn), mage.name)
	var n := 1
	for sid in MagicData.PREVIEW_SUMMONS:
		var sd: Dictionary = MagicData.PREVIEW_SUMMONS[sid]
		if String(sd.get("faction", "")) != WAKE:
			continue
		n += 1
		var ut := MagicRules.summon_type(String(sid))
		_tip("unit " + String(sid), Breakdown.unit_type_short(ut), ut.get_trait_desc())
		_codex("unit " + String(sid), String(sd.codex))
		_codex("unit " + String(sid), _trait_key(ut.trait_id))
	# The Crown's mage, the same way.
	var c := MagicRules.mage_type(CROWN)
	_tip("crown mage", Breakdown.unit_type_short(c), c.get_trait_desc())
	_codex("crown mage", _trait_key(c.trait_id))
	_count("mage and summoned", n)


# --- rulers and their abilities ---------------------------------------------------------------------------------------------

func test_every_ruler_and_ability_is_explained() -> void:
	var n := 0
	for rd in RulerData.PREVIEW_RULERS:
		if String(rd.faction) != WAKE:
			continue
		n += 1
		var rid := String(rd.id)
		var item: String = "ruler " + rid
		_tip(item, "%s %s" % [String(RulerRules.ruler_data(rid).get("flavour", "")), RulerRules.kind_line(rid)], "")
		_tip(item + " ability", RulerRules.ability_text(rid, 1), RulerRules.ruler_name(rid, 1))
		_tip(item + " ability short", RulerRules.ability_short(rid, 1), "")
		_tip(item + " succession", RulerRules.succession_text(rid, 5, 1, "the Long Vigil"), "")
		_tip(item + " magic", MagicRules.ruler_line(rid, 5), "")
		_codex(item, "ruler_" + rid)
		_codex(item, "ability_" + String(rd.ability))
		_codex(item, "succession_" + String(rd.kind))
	# The abilities' report lines: Half-Death's Harvest and Mother Tallow's Vigil, each staged and resolved.
	_harvest_line()
	_vigil_line()
	# The Crown's ruler, the same way.
	_tip("crown ruler", RulerRules.ability_text(CROWN_RULER, 1), RulerRules.ruler_name(CROWN_RULER, 1))
	_codex("crown ruler", "ruler_" + CROWN_RULER)
	_codex("crown ruler", "ability_" + String(RulerRules.ruler_data(CROWN_RULER).ability))
	_count("rulers", n)


## Half-Death wins a battle against a Crown army: the Harvest's line names it.
func _harvest_line() -> void:
	var s := _game("half_death", {"rulers": true})
	var ruler := RulerRules.ruler_army(s, WAKE)
	var a := s.find_army("candlewake-1")
	var crown := s.find_army("kingdom-1")
	# A weak Crown army next door, alone; the host and Half-Death march on it.
	var target := ""
	for pid in s.find_province(ruler.location).neighbors:
		if s.find_province(pid).owner.is_empty() and not s.find_province(pid).has_fort:
			target = pid
			break
	crown.location = target
	while crown.units.size() > 1:
		crown.units.pop_back()
	if crown.ruler != null:
		crown.ruler = null
	var orders := [MoveOrder.new(ruler.id, target)]
	if a != null and a != ruler:
		orders.append(MoveOrder.new(a.id, target))
	var r := _resolve(s, {WAKE: orders})
	var h := _of(r, "harvest")
	_hold("ruler half_death", "report", not h.is_empty(), "(no harvest: %s)" % [r.events.map(func(e): return e.type)])
	if not h.is_empty():
		_report("ruler half_death", r.new_state, h[0], r.events, "Harvest")
		_hold("ruler half_death", "report names its ability", TurnReportText.line(h[0], r.events, r.new_state, WAKE).contains("Harvest"))


## Mother Tallow stands with an army at flame 0: the Vigil lifts it, and the line says so.
func _vigil_line() -> void:
	var s := _game("mother_tallow", {"rulers": true})
	var ruler := RulerRules.ruler_army(s, WAKE)
	var a := s.find_army("candlewake-1")
	if a == ruler:
		a = null
	for x in s.armies:
		if x.owner == WAKE and x != ruler and x.flame >= 0:
			a = x
	assert_true(a != null, "an army of the Candlewake's beside the ruler")
	a.location = ruler.location
	a.flame = 0
	var r := _resolve(s, {})
	var lifted: Array = _of(r, "flame_changed").filter(func(e): return String(e.numbers.get("why", "")) == "vigil")
	_hold("ruler mother_tallow", "report", not lifted.is_empty(), "(no Vigil lift: %s)" % [_of(r, "flame_changed").map(func(e): return e.numbers)])
	if not lifted.is_empty():
		_report("ruler mother_tallow", r.new_state, lifted[0], r.events)
		_hold("ruler mother_tallow", "report names its ability",
			TurnReportText.line(lifted[0], r.events, r.new_state, WAKE).contains("Vigil"))


# --- mandates and presets ------------------------------------------------------------------------------------------------------

func test_every_mandate_is_explained_and_sacrificed_in_the_report() -> void:
	var n := 0
	var mids := MandateData.PREVIEW_MANDATES.filter(func(m): return String(m.faction) == WAKE).map(func(m): return String(m.id))
	for mid in mids + [CROWN_MANDATE]:
		var md := RulerRules.mandate_data(mid)
		var fid := String(md.faction) if String(md.faction) != "" else CROWN
		var item: String = ("crown mandate " if mid == CROWN_MANDATE else "mandate ") + mid
		if mid != CROWN_MANDATE:
			n += 1
		_tip(item, String(md.effect), "")
		_codex(item, String(md.codex))
		var s := _game("half_death", {"rulers": true})
		_tip(item + " (now)", Forecast.mandate_now(s, fid, mid), "")
		var fc := Forecast.sacrifice(s, fid, mid)
		_tip(item + " (sacrifice forecast)", String(fc.get("text", "")), "")
		var r := _resolve(s, {fid: [SacrificeOrder.new(mid)]})
		var e: Array = _of(r, "sacrificed")
		_hold(item, "report", not e.is_empty(), "(no sacrificed event: %s)" % [_of(r, "order_rejected").map(func(x): return x.text)])
		if not e.is_empty():
			_report(item, r.new_state, e[0], r.events, String(md.name), fid)
	_count("mandates", n)


func test_every_preset_has_its_tooltip_and_codex() -> void:
	var screen := BuildScreen.new()
	var n := 0
	for fid in [WAKE, CROWN]:
		for p in RulerRules.presets_for(fid):
			var item: String = ("preset " if fid == WAKE else "crown preset ") + String(p.id)
			if fid == WAKE:
				n += 1
			_tip(item, screen._preset_tooltip(p), String(p.name))
			_codex(item, "build_presets")
			_codex(item, "ruler_" + String(p.ruler))
			for mid in p.mandates:
				_codex(item + " mandate " + String(mid), String(RulerRules.mandate_data(String(mid)).codex))
	# A preset makes no event of its own: the build it gives is in the victory line's builds (test_victory_and_elimination).
	screen.free()
	_count("presets", n)


# --- research: the Pouring, both Oaths and the transformations; the arcana ----------------------------------------------------

func test_every_research_node_has_its_forecast_codex_and_report_line() -> void:
	var base := _game()
	var n := 0
	for fid in [WAKE, CROWN]:
		var path := AscensionRules.path_data(fid)
		_codex("path " + fid, String(path.codex))
		for node in path.nodes:
			var nid := String(node.id)
			if fid == CROWN and not CROWN_PATH.has(nid):
				continue
			var item: String = ("node " if fid == WAKE else "crown node ") + nid
			if fid == WAKE:
				n += 1
			var before := _with(base, fid, _path_to(fid, nid))
			_tip(item, String(node.text), "")
			_tip(item + " (preview)", AscensionRules.effect_preview(before, fid, nid), "")
			var fc := Forecast.research(before, fid, [], nid)
			_tip(item + " (forecast)", String(fc.get("text", "")), "")
			_codex(item, String(node.codex))
			var after := _with(before, fid, [nid])
			match String(node.kind):
				PathData.OATH:
					_tip(item + " (report)", AscensionRules.sworn_text(after, fid, nid), String(AscensionRules.branch_ref(String(node.branch))))
					_codex(item, "oath")
					var econ := AscensionRules.economy_rule_data(nid)
					if not econ.is_empty():
						_codex(item + " rule " + String(econ.name), String(econ.codex))
				PathData.TRANSFORMATION:
					_tip(item + " (report)", AscensionRules.transformed_text(after, fid, nid, after.current_turn, false), "")
					_codex(item, "transformation")
					var pr: Dictionary = node.effects.get("province_rule", {})
					if not pr.is_empty():
						var rules: Dictionary = PathData.PREVIEW_PROVINCE_RULES if fid == WAKE else PathData.PROVINCE_RULES
						_codex(item + " rule " + String(pr.id), String(rules.get(String(pr.id), {}).get("codex", "")))
				_:
					_tip(item + " (report)", AscensionRules.done_text(after, fid, nid), String(node.name))
	_count("research nodes (the Pouring)", n)


func test_the_research_report_lines_come_from_a_real_turn() -> void:
	# One node researched in a real turn: its research_done line reads as the panel prints it, like the Crown's.
	for fid in [WAKE, CROWN]:
		var s := _game()
		var first := String(AscensionRules.path_data(fid).nodes[0].id)
		var f := s.find_faction(fid)
		f.research_points = AscensionRules.node_cost(first)
		var r := _resolve(s, {fid: [ResearchOrder.new(first)]})
		var done := _of(r, "research_done")
		_hold(("" if fid == WAKE else "crown ") + "node " + first, "report (real turn)", not done.is_empty(), "(%s)" % [r.events.map(func(e): return e.type)])
		if not done.is_empty():
			_report(("" if fid == WAKE else "crown ") + "node " + first, r.new_state, done[0], r.events,
				AscensionRules.node_name(first), fid)


# --- spells and rituals: Wick and Wax --------------------------------------------------------------------------------------------

func test_every_school_spell_and_mastery_is_explained() -> void:
	var s := _game()
	var n := 0
	for school in MagicData.PREVIEW_FACTION_SCHOOLS[WAKE]:
		var sd: Dictionary = MagicData.PREVIEW_SCHOOLS[school]
		_codex("school " + school, String(sd.codex))
		_tip("school " + school, MagicRules.school_ref(school), String(sd.name))
	for node in MagicData.PREVIEW_ARCANA[WAKE]:
		n += 1
		var nid := String(node.id)
		var item: String = "arcana " + nid
		_tip(item, String(node.text), "")
		_codex(item, String(node.codex))
		var after := _with(s, WAKE, _arcana_to(WAKE, nid) + [nid])
		_tip(item + " (report)", MagicRules.done_text(after, WAKE, nid, after.current_turn), String(node.name))
		if String(node.kind) == MagicData.MASTERY_KIND:
			_codex(item, "mastery")
			continue
		var sp := MagicRules.spell_data(nid)
		_tip(item + " (spell words)", String(sp.text), "")
		_codex(item, "spell_kind_" + String(sp.kind) if MagicRules.is_battle_spell(nid) and RulesCodex.ENTRIES.has("spell_kind_" + String(sp.kind)) else
			("ritual" if not MagicRules.is_battle_spell(nid) else "field_spell"))
		if String(node.tier) == "III":
			_codex(item, "greater_working")
	# The Crown's sunlance, the same way.
	var c := MagicRules.arcana_node("sunlance")
	_codex("crown arcana sunlance", String(c.codex))
	_tip("crown arcana sunlance", MagicRules.done_text(_with(s, CROWN, ["sunlance"]), CROWN, "sunlance", s.current_turn), "Sunlance")
	# The rulers' magic lines.
	for rid in MagicData.PREVIEW_RULER_MAGIC:
		_tip("ruler magic " + rid, MagicRules.ruler_line(rid, 5), "")
	_count("arcana (spells and masteries)", n)


## The arcana a node needs, in order (its requires, theirs first; an Oath it needs comes with its two ordinary nodes).
func _arcana_to(fid: String, nid: String) -> Array:
	var out := []
	var n := MagicRules.arcana_node(nid)
	if n.is_empty():
		n = AscensionRules.node_data(nid)
		if String(n.get("kind", "")) == PathData.OATH:
			return _path_to(fid, nid)
		return []
	for r in n.get("requires", []):
		for x in _arcana_to(fid, String(r)) + [String(r)]:
			if not out.has(x):
				out.append(x)
	return out


func test_every_ritual_cast_has_its_forecast_and_report_line() -> void:
	var n := 0
	for sid in MagicData.PREVIEW_SPELLS:
		var sp: Dictionary = MagicData.PREVIEW_SPELLS[sid]
		if bool(sp.battle) or not MagicData.PREVIEW_SCHOOLS.has(String(sp.school)):
			continue
		n += 1
		var item: String = "ritual " + sid
		var ruler := "half_death" if MagicData.PREVIEW_RULER_MAGIC.half_death.schools.has(String(sp.school)) else "mother_tallow"
		var s := _with(_game(ruler), WAKE, _arcana_to(WAKE, sid) + [sid])
		var caster := RulerRules.ruler_army(s, WAKE)
		var home := s.find_faction(WAKE).capital
		caster.location = home
		for a in s.armies:
			if a.owner == WAKE and a != caster:
				a.location = home
				a.flame = 1
		var target := "" if String(sp.target) == "none" else home
		var order := CastOrder.new(sid, caster.id, target, CastOrder.GOLD, int(sp.get("count", 0)) if sp.has("summon") else 0)
		var check := MagicRules.check_cast(s, WAKE, order)
		_hold(item, "castable", check.is_empty(), "(%s)" % [check])
		var fx := MagicRules.ritual_effect(s.deep_copy([]), WAKE, order) if check.is_empty() else {}
		if not fx.is_empty():
			_tip(item + " (forecast)", " ".join(PackedStringArray(MagicRules.forecast_lines(s, WAKE, fx, s.deep_copy([]), [order]))), "")
		_tip(item + " (price)", MagicRules.price_words(sid), "")
		_codex(item, String(sp.codex))
		var r := _resolve(s, {WAKE: [order]})
		var cast := _of(r, "ritual_cast")
		_hold(item, "report", not cast.is_empty(), "(%s)" % [_of(r, "order_rejected").map(func(x): return x.text)])
		if not cast.is_empty():
			_report(item, r.new_state, cast[0], r.events, String(sp.name))
	# The Crown's Dawn Blessing, the same way.
	var c := _with(_game(), CROWN, ["sunlance", CROWN_RITUAL])
	var host := c.find_army("kingdom-1")  # an Adept joins the Crown's start army at its capital, and casts from it
	host.location = c.find_faction(CROWN).capital
	host.units.append(Unit.new(MagicRules.mage_type(CROWN), CROWN))
	var corder := CastOrder.new(CROWN_RITUAL, host.id, host.location)
	if MagicRules.check_cast(c, CROWN, corder).is_empty():
		var cr := _resolve(c, {CROWN: [corder]})
		var cc := _of(cr, "ritual_cast")
		_hold("crown ritual " + CROWN_RITUAL, "report", not cc.is_empty())
		if not cc.is_empty():
			_report("crown ritual " + CROWN_RITUAL, cr.new_state, cc[0], cr.events, "Dawn Blessing", CROWN)
	else:
		_notes.append("parity: the Crown's %s can't be cast from the start position (%s); its codex is checked instead" % [
			CROWN_RITUAL, MagicRules.check_cast(c, CROWN, corder)])
		_codex("crown ritual " + CROWN_RITUAL, "spell_" + CROWN_RITUAL)
	_count("rituals", n)


# --- the Wake: stages, scars, the Risen; flame and the Wick; Harvest -------------------------------------------------------------

func test_every_wake_stage_has_its_card_line_codex_and_report_line() -> void:
	var s := _game("half_death", {"rulers": true})
	var home := s.find_faction(WAKE).capital
	var stages: Array = MarkData.row(WAKE).stages
	for i in stages.size():
		var st: Dictionary = stages[i]
		var item: String = "wake stage " + String(st.id)
		var e := MarkRules.end_clock(s)
		s.marks[home] = {"mark": {"faction": WAKE, "since_turn": e - 1 - MarkRules.threshold(s, WAKE, i + 1)}}
		assert_eq(MarkRules.stage_now(s, home), i + 1, "%s staged" % item)
		var lines := MarkRules.province_text(s, home)
		_tip(item, "\n".join(PackedStringArray(lines)), "")
		_hold(item, "card names it", not lines.is_empty() and String(lines[0]).to_lower().contains(String(st.name).to_lower()),
			"(%s)" % [lines])
		_tip(item + " (a rival's words)", FoePrimer.wake_words(s, home, CROWN), "")
		_codex(item, MarkRules.CODEX)
		var ev := MarkRules.stage_event(s, WAKE, home, i + 1)
		_report(item, s, ev, [], String(st.name))
	for key in ["the_wake", "marks_on_the_land", "long_vigil", "harbour"]:
		_codex("wake", key)
	# The scar, the relight and the Risen.
	_report("wake scar", s, MarkRules.scar_event(s, WAKE, home, 2, s.current_turn + 4))
	_report("wake relight", s, MarkRules.relit_event(s, WAKE, home, 2))
	_count("wake stages", stages.size())


func test_the_risen_rise_with_their_card_line_and_report_line() -> void:
	var s := _game("half_death", {"rulers": true})
	var home := s.find_faction(WAKE).capital
	var risen := MarkRules.risen_rule(s, WAKE)
	assert_false(risen.is_empty(), "the Candlewake's dead rise")
	var lines := MarkRules.province_text(s, home)
	_hold("risen", "tip", lines.any(func(l): return String(l).contains("the dead rise here")), "(%s)" % [lines])
	_codex("risen", MarkRules.CODEX)
	# Played until they rise at the Long Vigil (its Deep Wake from the start), nobody ordering anything.
	var found := []
	var state := s
	for t in int(risen.every) + 2:
		var r := _resolve(state, {})
		found = _of(r, "risen")
		state = r.new_state
		if not found.is_empty():
			_report("risen", state, found[0], r.events, "the dead rose")
			break
	_hold("risen", "report", not found.is_empty(), "(none rose in %d turns)" % (int(risen.every) + 2))
	_count("risen", 1)


func test_flame_wick_and_guttering_are_explained() -> void:
	var s := _game("half_death", {"rulers": true})
	var a := s.find_army("candlewake-1")
	for flame in range(0, WickRules.cap(s, WAKE) + 1):
		a.flame = flame
		_tip("flame %d" % flame, WickRules.flame_text(s, a), "Flame %d" % flame)
	_hold("flame", "forecast", not Forecast.wick(s, WAKE).is_empty() and Forecast.wick(s, WAKE).all(func(x): return not String(x.text).is_empty()))
	for key in ["wick", "harbour", "guttering", "fighting_the_candlewake"]:
		_codex("flame", key)
	for kind in ["flame", "wick", "harbour", "guttering", "wake", "deep_wake"]:
		_codex("flame ui " + kind, TooltipText.codex_for(kind))
	for type in WickRules.EVENT_TYPES:
		_codex("wick event " + type, String(WickRules.CODEX[type]))
	_report("flame changed", s, WickRules.flame_event(s, a, 1, 2, "won"), [], "flame 2")
	_report("guttered", s, WickRules.gutter_event(s, a, 2, 4), [], "guttering")
	# A real turn: an army idle outside a harbour loses flame, and the line says so.
	var away := ""
	for pid in s.find_province(a.location).neighbors:
		if s.find_province(pid).owner.is_empty() and not MarkRules.harbour(s, WAKE, pid):
			away = pid
			break
	a.location = away
	a.flame = 2
	var r := _resolve(s, {})
	var fc := _of(r, "flame_changed")
	_hold("flame", "report (real turn)", not fc.is_empty(), "(%s)" % [r.events.map(func(e): return e.type)])
	if not fc.is_empty():
		_report("flame", r.new_state, fc[0], r.events, "flame 1")
	# The Crown's armies have no flame, and their forecasts say nothing of it (the parity is that a Crown reader isn't told).
	assert_eq(WickRules.flame_text(s, s.find_army("kingdom-1")), "", "a Crown army has no flame to explain")
	_count("flame steps", WickRules.cap(s, WAKE) + 1)


func test_harvest_is_explained() -> void:
	var s := _game("half_death", {"rulers": true})
	_tip("harvest", RulerRules.ability_text("half_death", 1), "Wickwardens rise")
	_codex("harvest", String(WickRules.CODEX.harvest))
	_report("harvest", s, WickRules.harvest_event(s, s.find_army("candlewake-1"), "wickwardens", 1, true), [], "Harvest")
	_count("harvest", 1)


# --- victory and elimination ---------------------------------------------------------------------------------------------------

func test_victory_and_elimination_lines_name_the_candlewake_like_the_crown() -> void:
	for winner in [WAKE, CROWN]:
		var loser := CROWN if winner == WAKE else WAKE
		var s := _game("half_death", {"rulers": true})
		s.find_province(s.find_faction(loser).capital).owner = winner
		var result := VictoryCheck.check(s, [CROWN, WAKE])
		assert_true(result.over, "%s's capital fell" % loser)
		var sum := VictoryCheck.summary(s, [CROWN, WAKE], result, s.current_turn, s.current_turn, 0)
		var item: String = ("" if winner == WAKE else "crown ") + "victory"
		_report(item, s, sum.event, [], String(FactionData.row(winner).name), winner)
		_tip(item + " (warning)", EliminationRules.stake_words(s), "")
		_tip(item + " (builds)", VictoryCheck.builds_text(s, [CROWN, WAKE]), RulerRules.ruler_name("half_death", 1))
	for key in ["victory", "last_standing", "simultaneous_capture", "faction_out", "standings"]:
		_codex("victory", key)
	# Elimination in a three-seat game: the Candlewake out, and the Crown out, read the same way.
	var t := _game("half_death", {}, [CROWN, "beasts", WAKE], "noonfork")
	for out in [WAKE, CROWN]:
		var by := "beasts"
		var text := EliminationRules.out_text(t, out, by, 2, 3)
		var item: String = ("" if out == WAKE else "crown ") + "elimination"
		_tip(item, text, String(FactionData.row(out).name))
		_tip(item + " (capital named)", text, TurnResolver._province_name(t, t.find_faction(out).capital))
	_codex("elimination", EliminationRules.CODEX)
	_count("victory and elimination", 2)
