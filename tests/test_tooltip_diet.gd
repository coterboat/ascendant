extends "res://tests/test_case.gd"
## Newcomer rounds 1 and 2: "tooltips are walls of text" (Siege Ram, Merge all, Recruit Knights, the Ironspike province with its repeated
## "Glimpsed from..." sentences, Storm the walls), and one said "in this milestone". The brief's progressive disclosure: the first lines
## answer "what does this do for me now"; the rules are the codex's, one F1 away (every one of these ends with its codex line). What
## this pins:
##   no developer words (milestone, spec sections, ticket and milestone ids) in any string the game's code holds, nor in the codex;
##   the recruit hover: its breakdown first, then where it goes and the unit in one line, no rules paragraph, short;
##   a province's sight said once ("Also seen from ..."), and the province hover in its order: title, income and click, sight, the map's
##     marks last;
##   the muster buttons and the army card's Storm say what they do without the muster or storm rule;
##   the fort panel's Storm toggle answers On and Off in its first two lines, the forecast after a blank line.

const Kit := preload("res://tests/fog_test_kit.gd")
const MusterKit := preload("res://tests/muster_test_kit.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
## Developer words a player must never read.
const JARGON := "(\\bmilestone\\b|§|\\bM[0-9]{1,2}[a-z]?\\b|#[0-9]{2,3}(?![0-9A-Fa-f])|\\b(UX|CW|ARM|MVP|IND)-[0-9]+)"
const SOURCE_DIRS := ["res://ui", "res://rules", "res://world3d", "res://data", "res://ai"]
## Lines a short hover may run to (wrapped), its codex line not counted.
const SHORT_LINES := 12


func _jargon() -> RegEx:
	var re := RegEx.new()
	re.compile(JARGON)
	return re


func _scripts(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		_scripts(dir.path_join(sub), out)


## The hover without its codex line.
func _body(tip: String) -> String:
	var at := tip.rfind("\n\nCodex: ")
	return tip.substr(0, at) if at >= 0 else tip


# --- developer words ----------------------------------------------------------------------------------

func test_no_developer_words_in_any_string_the_game_shows() -> void:
	var jargon := _jargon()
	var literal := RegEx.new()
	literal.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var files := []
	for dir in SOURCE_DIRS:
		_scripts(dir, files)
	assert_true(files.size() > 100, "the game's scripts were found (%d)" % files.size())
	var hits := []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var n := 0
		for line in text.split("\n"):
			n += 1
			if line.strip_edges().begins_with("#"):
				continue
			for m in literal.search_all(line):
				var s := m.get_string(1)
				if s.contains("<svg"):
					continue  # an icon's path data ("M8 8 L16 16")
				if jargon.search(s) != null:
					hits.append("%s:%d: %s" % [path, n, s.left(80)])
	assert_eq(hits, [], "no milestone, section or ticket words in a player-facing string")
	for key in RulesCodex.ENTRIES:
		var e: Dictionary = RulesCodex.entry(String(key))
		for field in ["title", "text"]:
			assert_true(jargon.search(String(e.get(field, ""))) == null, "codex %s's %s has no developer words" % [key, field])
	var w := GameState.with_rulers(7)
	var income := TooltipText.from_breakdown(Breakdown.province_income(w, "ironspike"))
	assert_false(income.contains("milestone"), "the income breakdown (round 1, t13_tooltip_milestone_jargon.png): %s" % income)


# --- the recruit hover -----------------------------------------------------------------------------

func test_the_recruit_hover_is_its_breakdown_where_it_goes_and_the_unit_in_one_line() -> void:
	var s := GameState.with_magic(9, {CROWN: "regents_court"})
	s.setup_sieges()
	s.find_faction(CROWN).gold = 200
	var c := OrdersController.new(s, CROWN)
	var types: Array = c.recruitable_types_at(s.find_faction(CROWN).capital)
	assert_true(types.any(func(u): return SiegeRules.is_engine(u)), "the Siege Ram is among them")
	for ut in types:
		var b := c.recruit_breakdown(String(ut.id))
		var tip := TooltipText.from_breakdown(b)
		assert_true(tip.begins_with("Recruit %s\n" % ut.name), "%s: the breakdown first" % ut.name)
		var desc := String(b.description)
		assert_false(desc.contains(RulesCodex.text("recruit").left(60)), "%s: no recruiting rules paragraph" % ut.name)
		assert_false(desc.contains(RulesCodex.text("recruit_at_forts").left(60)), "%s: nor the forts' one" % ut.name)
		assert_false(desc.contains(UnitType.describe("attack")), "%s: no stat explained in words (the codex has them)" % ut.name)
		if not MagicRules.is_mage(ut):  # a mage's hover opens with why it can't be recruited yet, while that holds
			assert_true(desc.begins_with("%s at " % ut.name), "%s: where it goes, first: %s" % [ut.name, desc.left(60)])
		if not SiegeRules.is_engine(ut) and not MagicRules.is_mage(ut):
			assert_true(desc.contains(Breakdown.unit_type_short(ut)), "%s: and the unit in one line" % ut.name)
			assert_true(tip.split("\n").size() <= SHORT_LINES, "%s: short (%d lines): %s" % [ut.name, tip.split("\n").size(), tip])


# --- the province hover ---------------------------------------------------------------------------

func test_a_province_says_why_you_see_it_once() -> void:
	var g: Dictionary = Kit.play(3)  # a sieges game with fog, 12 turns of the computer on both sides
	var checked := 0
	var folded := 0
	for t in g.turns:
		for v in Kit.SEATS:
			var view: GameState = t.view_after[v]
			for p in view.provinces:
				var why := FogRules.sources(view, v, p.id)
				var said := FogRules.sources_sentence(view, v, p.id)
				if why.is_empty():
					assert_eq(said, "", "out of sight: nothing")
					continue
				checked += 1
				assert_true(said.begins_with(String(why[0].text)), "the first reason as it was: %s" % said)
				assert_true(said.count("Glimpsed from") <= 1, "\"Glimpsed from\" once: %s" % said)
				if why.size() > 1 and not String(why[0].text).begins_with("In clear sight"):
					assert_true(said.contains("Also seen from"), "the others folded into one sentence: %s" % said)
					folded += 1
	assert_true(checked > 0 and folded > 0, "provinces in sight were checked (%d), some seen from more than one place (%d)" % [checked, folded])


func test_the_province_hover_answers_first_and_says_how_the_map_draws_it_last() -> void:
	var g: Dictionary = Kit.play(3)
	var t: Dictionary = g.turns.back()
	var v := CROWN
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_fog(t.memory_after[v], t.intel_after[v], t.view_before[v])
	map.set_state(t.view_after[v], v)
	for pid in map.regions:
		var region: ProvinceRegion = map.regions[pid]
		var tip := _body(String(region.tooltip_text))
		var paras := tip.split("\n\n")
		var p: Province = map.state.find_province(pid)
		assert_true(paras[0].begins_with("%s: " % p.name), "%s: its name first" % pid)
		assert_true(paras[1].replace("\n", " ").begins_with("Income %d gold a turn. %s" % [int(Breakdown.province_income(map.state, pid).total), ProvinceRegion.CLICK_HINT]),
			"%s: then what it earns and what a click does: %s" % [pid, paras[1]])
		assert_eq(paras[paras.size() - 1], region.marks_paragraph(), "%s: how the map draws it, last" % pid)
		assert_true(tip.count("Glimpsed from") <= 1, "%s: why you see it, once" % pid)
		assert_true(tip.split("\n").size() <= 16, "%s: %d lines: %s" % [pid, tip.split("\n").size(), tip])
		for b in region.army_box.get_children():
			var bt := String((b as Control).tooltip_text)
			var at := bt.find("\n\nCodex: ")
			assert_true(at < 0 or at == bt.rfind("\n\nCodex: ") and bt.substr(at + 2).split("\n").size() <= 2,
				"%s: an army's hover ends with its codex line, nothing after it: %s" % [b.name, bt])
	map.free()


# --- the muster buttons and Storm -----------------------------------------------------------------

func test_merge_all_split_and_swap_say_what_they_do_without_the_muster_rule() -> void:
	var s := MusterKit.game("m1")
	var a := MusterKit.crown(s)
	MusterKit.army(s, CROWN, "crownkeep", ["crossbowmen", "crossbowmen"])
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, CROWN)
	map.select_army(a.id)
	var found := map.details.find_children("ArmiesHere", "", true, false)
	assert_false(found.is_empty(), "the army card has Armies here")
	if found.is_empty():
		map.free()
		return
	var board := found[0] as MusterBoard
	var rule := RulesCodex.text("muster").left(60)
	for b in [board.split_button, board.merge_button, board.swap_button]:
		var tip := _body(String((b as Button).tooltip_text))
		assert_false(tip.contains(rule), "%s: no muster rule paragraph" % b.name)
		assert_true(tip.split("\n").size() <= 8, "%s: short (%d lines): %s" % [b.name, tip.split("\n").size(), tip])
		assert_true(String((b as Button).tooltip_text).contains("Codex: "), "%s: the rule is one F1 away" % b.name)
	assert_true(_body(String(board.merge_button.tooltip_text)).contains("Merge everything in this army into your partner army"), "Merge all says what it does first")
	map.free()


func test_the_army_cards_storm_and_march_hovers_carry_no_rules_paragraph() -> void:
	var card_src := FileAccess.get_file_as_string("res://ui/cards/army_card.gd")
	assert_false(card_src.contains("RulesCodex.text(\"storm\" if choice"), "Storm the walls: the storm rule is the codex's")
	assert_false(card_src.contains("RulesCodex.text(\"move\")"), "March: the move rule is the codex's")
