extends "res://tests/test_case.gd"
## CW-6 (design/CANDLEWAKE.md §8.7, §8.8; docs/cloud-run-1209.md, the bar's line 3): the computer plays the Candlewake's four
## rituals, follows a Golden or Red Wake plan, and the other side plays against a flame it can read. What is proved:
##   1. Bonfire Night before the main army's battle; Kindle on the army that attacks (the hottest first), then on one that would
##      drop a flame, then on one that would gutter; Candlemass on the main army about to attack or on a wounded army; Raise the
##      Snuffed with an enemy in reach. Each is cast only when its rule applies, and its note says why in plain words.
##   2. Each Candlewake preset leans to a side with a reason; each side's research and sacrifices follow its plan, and the Oath's
##      note says so. Every Crown and Clans plan reads as it did.
##   3. Against the Candlewake: a guttering or cold army is the better fight; a hot army outside its harbours is waited out (it
##      cools with no battle), one in a harbour (a fort, the Wake, a cold wake) never is. Nothing of it runs in a Crown–Clans game.
##   4. Two Candlemass blessings in one province give a rival's fog view two ids (the view loads).
## Every number comes from the data, the rules and the AI's own constants.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const SNUFFED := ["wake_thicker_tallow", "wake_sitting_up_early", "wake_oath_snuffed"]
const KEPT := ["wake_thicker_tallow", "wake_sitting_up_early", "wake_oath_kept"]
const WICK := ["draw_the_warmth", "kindle"]
const WAX := ["wax_skin", "raise_the_snuffed"]


# --- helpers ----------------------------------------------------------------------------------------

## A magic game of the Crown and the Candlewake (`build` theirs: a preset id or {"ruler", "mandates"}), with `nodes` researched
## by the Candlewake, 200 gold each. Every army but the rulers' is taken off the map.
func _game(nodes: Array = [], build: Variant = {"ruler": "half_death", "mandates": []}) -> GameState:
	var errors := []
	var s := GameState.create(23, [CROWN, WAKE], {"magic": true}, {WAKE: build, CROWN: "warrior_king"}, errors)
	assert_eq(errors, [], "the magic game starts")
	if not nodes.is_empty():
		s = AscensionRules.with_nodes(s, WAKE, nodes)
		assert_true(s != null, "the nodes apply: %s" % [nodes])
	for f in s.factions:
		f.gold = 200
	for a in s.armies.duplicate():
		if a.ruler == null:
			s.armies.erase(a)
	return s


func _army(s: GameState, fid: String, at: String, types: Array, flame: int = -2) -> Army:
	var f := s.find_faction(fid)
	var a := Army.new()
	a.id = s.new_army_id(fid)
	a.owner = fid
	a.location = at
	for t in types:
		var ut := TurnResolver.recruitable_type(f, String(t), s)
		assert_true(ut != null, "%s can field %s" % [fid, t])
		var u := Unit.new(ut, fid)
		u.current_hp = RulerRules.unit_max_hp(s, u)
		a.units.append(u)
	WickRules.light(s, a)
	if flame >= -1:
		a.flame = flame
	s.armies.append(a)
	return a


func _many(type_id: String, n: int) -> Array:
	var out := []
	for i in n:
		out.append(type_id)
	return out


func _home(s: GameState, fid: String = WAKE) -> String:
	return s.find_faction(fid).capital


## The lowest-id neighbour of `pid` that is no capital and nobody's.
func _open_next_to(s: GameState, pid: String) -> String:
	var ids: Array = Array(s.find_province(pid).neighbors).duplicate()
	ids.sort()
	for n in ids:
		var p := s.find_province(String(n))
		if not p.is_capital and p.owner.is_empty():
			return String(n)
	return ""


## The rituals a brain of `fid` plans on `state` when its other plans are `moves` ({army id: destination}). {"casts", "notes", "ai"}.
func _rituals(state: GameState, fid: String, moves: Dictionary = {}) -> Dictionary:
	var ai := AIPlayer.new()
	ai.configure(23, 1 if fid == WAKE else 0)
	ai._begin(AIFog.trusted_view(state), fid, SeededRNG.new(1), "normal")
	for id in moves:
		ai._moves[id] = moves[id]
		ai._busy[id] = true
	ai._magic.plan()
	return {"casts": ai._magic.casts.duplicate(), "notes": ai.last_plan_notes(), "ai": ai}


func _cast_of(casts: Array, ritual: String):
	for o in casts:
		if o.ritual == ritual:
			return o
	return null


func _note_with(notes: Array, start: String) -> String:
	for n in notes:
		if String(n).begins_with(start):
			return String(n)
	return ""


func _sp(id: String) -> Dictionary:
	return MagicData.PREVIEW_SPELLS[id]


# --- 1. the rituals (§8.7) --------------------------------------------------------------------------------

func test_kindle_warms_the_army_that_attacks_this_turn_before_one_that_holds() -> void:
	var s := _game(WICK)
	var home := _home(s)
	var next := _open_next_to(s, home)
	assert_false(next.is_empty(), "an open province next to the capital")
	_army(s, CROWN, next, ["spearmen"])
	var warm := _army(s, WAKE, home, _many("wickwardens", 8), 2)
	var cold := _army(s, WAKE, home, _many("wickwardens", 2), 1)
	var r := _rituals(s, WAKE, {warm.id: next})
	var k = _cast_of(r.casts, "kindle")
	assert_true(k != null, "Kindle is cast: %s" % [r.casts.map(func(o): return o.ritual)])
	assert_eq(k.target_army, warm.id, "on the army that attacks, not the colder one that holds in the harbour")
	assert_eq(k.target, home, "where it stands when the rituals land, before it marches")
	assert_eq(MagicRules.check_cast(s, WAKE, k), {}, "a legal order")
	var note := _note_with(r.notes, "Casting Kindle")
	assert_true(note.contains("attacks %s this turn" % s.find_province(next).name) and note.contains("from flame 2 to 3"), note)
	assert_true(note.contains("+2 attack"), "it says what the flame does in the battle: %s" % note)
	# Holding in the harbour, nothing drops and nothing fights: no Kindle (cold's flame 1 is kept there).
	assert_true(_cast_of(_rituals(s, WAKE).casts, "kindle") == null, "nothing to warm when every army keeps its flame")
	assert_true(cold.flame == 1)


func test_kindle_keeps_the_hottest_army_that_would_drop_a_flame_and_relights_one_that_would_gutter() -> void:
	var s := _game(WICK)
	var home := _home(s)
	var next := _open_next_to(s, home)
	var out_hot := _army(s, WAKE, next, _many("wickwardens", 3), 2)
	var out_cold := _army(s, WAKE, next, _many("wickwardens", 3), 1)
	var r := _rituals(s, WAKE)
	var k = _cast_of(r.casts, "kindle")
	assert_true(k != null, "an army that would drop a flame gets Kindle")
	assert_eq(k.target_army, out_hot.id, "the hottest first: %s over %s" % [out_hot.id, out_cold.id])
	var note := _note_with(r.notes, "Casting Kindle")
	assert_true(note.contains("would drop from flame 2 to 1") and note.contains("keeps it at 2"), note)
	# At flame 0 in a harbour its regulars would gutter: Kindle relights it.
	var g := _game(WICK)
	var guttering := _army(g, WAKE, _home(g), _many("wickwardens", 3), 0)
	var r2 := _rituals(g, WAKE)
	var k2 = _cast_of(r2.casts, "kindle")
	assert_true(k2 != null and k2.target_army == guttering.id, "the guttering army in the harbour is relit")
	assert_true(_note_with(r2.notes, "Casting Kindle").contains("would gutter"), _note_with(r2.notes, "Casting Kindle"))


func test_bonfire_night_before_the_main_armys_battle_and_never_twice() -> void:
	var s := _game(SNUFFED + WICK + ["bonfire_night"])
	var home := _home(s)
	var next := _open_next_to(s, home)
	_army(s, CROWN, next, ["spearmen"])
	var main := _army(s, WAKE, home, _many("wickwardens", 8), 2)
	var r := _rituals(s, WAKE, {main.id: next})
	var b = _cast_of(r.casts, "bonfire_night")
	assert_true(b != null, "Bonfire Night before the main army attacks: %s" % [r.casts.map(func(o): return o.ritual)])
	assert_eq(b.target, "", "a global ritual")
	var note := _note_with(r.notes, "Casting Bonfire Night")
	assert_true(note.contains("attacks this turn") and note.contains("flame 2 fights as 3"), note)
	assert_true(_cast_of(_rituals(s, WAKE).casts, "bonfire_night") == null, "not without a battle this turn")
	var up := s.deep_copy()
	var fx := MagicRules.ritual_effect(up, WAKE, CastOrder.new("bonfire_night", RulerRules.ruler_army(up, WAKE).id, ""))
	assert_eq(fx.outcome, MagicRules.CAST, "the night is up: %s" % fx.get("reason", ""))
	assert_true(_cast_of(_rituals(up, WAKE, {main.id: next}).casts, "bonfire_night") == null, "never while one is up")


func test_candlemass_on_the_main_army_about_to_attack_then_on_a_wounded_army() -> void:
	var s := _game(KEPT + WAX + ["candlemass"], {"ruler": "mother_tallow", "mandates": []})
	var home := _home(s)
	var next := _open_next_to(s, home)
	var hurt := _army(s, WAKE, home, _many("wickwardens", 3), 1)
	for u in hurt.units:
		u.current_hp = 2
	var r := _rituals(s, WAKE)
	var c = _cast_of(r.casts, "candlemass")
	assert_true(c != null, "a wounded army is blessed: %s" % [r.casts.map(func(o): return o.ritual)])
	assert_eq(c.target_army, hurt.id)
	var note := _note_with(r.notes, "Casting Candlemass")
	assert_true(note.contains("hit points short") and note.contains("heals it %d a turn" % int(_sp("candlemass").value)), note)
	# The main army about to attack comes first.
	_army(s, CROWN, next, ["spearmen"])
	var main := _army(s, WAKE, home, _many("wickwardens", 8), 2)
	var r2 := _rituals(s, WAKE, {main.id: next})
	var c2 = _cast_of(r2.casts, "candlemass")
	assert_true(c2 != null and c2.target_army == main.id, "the main army that attacks first")
	assert_true(_note_with(r2.notes, "Casting Candlemass").contains("will attack this turn"), _note_with(r2.notes, "Casting Candlemass"))
	# Nobody hurt and no battle: nothing to bless.
	var calm := _game(KEPT + WAX + ["candlemass"], {"ruler": "mother_tallow", "mandates": []})
	_army(calm, WAKE, _home(calm), _many("wickwardens", 3), 1)
	assert_true(_cast_of(_rituals(calm, WAKE).casts, "candlemass") == null, "no Candlemass with nothing for it to do")


func test_raise_the_snuffed_beside_a_caster_with_an_enemy_in_reach() -> void:
	var s := _game(KEPT + WAX, {"ruler": "mother_tallow", "mandates": []})
	var home := _home(s)
	assert_true(_cast_of(_rituals(s, WAKE).casts, "raise_the_snuffed") == null, "no enemy in reach, no band")
	_army(s, CROWN, _open_next_to(s, home), ["spearmen"])
	var r := _rituals(s, WAKE)
	var o = _cast_of(r.casts, "raise_the_snuffed")
	assert_true(o != null, "a band rises with an enemy next door")
	assert_eq(o.target, home)
	assert_true(o.size >= int(_sp("raise_the_snuffed").count), "at least the spell's count: %d" % o.size)
	assert_eq(MagicRules.check_cast(s, WAKE, o), {}, "a legal order")
	assert_true(_note_with(r.notes, "Casting Raise the Snuffed").contains("Snuffed"), _note_with(r.notes, "Casting Raise the Snuffed"))


func test_the_ritual_plan_is_the_same_every_time_and_crown_clans_plans_never_see_these_rituals() -> void:
	var s := _game(SNUFFED + WICK + ["bonfire_night"])
	var home := _home(s)
	var next := _open_next_to(s, home)
	_army(s, CROWN, next, ["spearmen"])
	var main := _army(s, WAKE, home, _many("wickwardens", 8), 2)
	var one := _rituals(s, WAKE, {main.id: next})
	var two := _rituals(s, WAKE, {main.id: next})
	assert_eq(one.casts.map(func(o): return o.to_dict()), two.casts.map(func(o): return o.to_dict()), "deterministic")
	assert_eq(one.notes, two.notes)
	for ritual in ["bonfire_night", "kindle", "candlemass", "raise_the_snuffed"]:
		assert_true(AIMagic.PRIORITY.has(ritual), "%s is in the plan" % ritual)
		for fid in [CROWN, CLANS]:
			assert_false(MagicRules.arcana_ids(fid).has(ritual), "%s can never know %s" % [fid, ritual])


# --- 2. the Golden and Red Wake plans ---------------------------------------------------------------------

func test_each_candlewake_preset_leans_to_a_side_with_a_reason() -> void:
	for preset in BuildPresetData.PREVIEW_PRESETS[WAKE]:
		var id := String(preset.id)
		var odds := AIPaths.branch_odds(id, WAKE)
		assert_eq(odds.size(), 2, "%s plans both sides" % id)
		assert_ne(int(odds.golden_wake), int(odds.red_wake), "%s leans one way: %s" % [id, odds])
		for side in ["golden_wake", "red_wake"]:
			var plan := AIPaths.side_plan_for(id, WAKE, side)
			assert_false(String(plan.why).is_empty(), "%s on %s has a reason" % [id, side])
	assert_true(int(AIPaths.branch_odds("ninth_chandlers_vigil", WAKE).golden_wake) > 50, "the Vigil lives on gold: Golden")
	assert_true(int(AIPaths.branch_odds("the_long_procession", WAKE).red_wake) > 50, "Half-Death marches: Red")
	# A custom build keeps even odds; Crown and Clans plans have no sides and keep their sacrifices.
	assert_eq(AIPaths.branch_odds("", WAKE), {"golden_wake": 50, "red_wake": 50})
	for id in AIPaths.AI_PATHS:
		if String(AIPaths.AI_PATHS[id].faction) != WAKE:
			assert_false(AIPaths.AI_PATHS[id].has("sides"), "%s has no sides" % id)
			assert_eq(AIPaths.side_sacrifices(id, String(AIPaths.AI_PATHS[id].faction), "living_iron", ["a", "b"]), ["a", "b"])


func test_the_golden_wake_researches_a_sooner_wake_and_the_red_wake_its_momentum() -> void:
	for magic in [false, true]:
		var gold := AIPaths.sequence(WAKE, "harvest_moot", "golden_wake", magic)
		var red := AIPaths.sequence(WAKE, "harvest_moot", "red_wake", magic)
		assert_eq(gold[0], "wake_sitting_up_early", "Golden: the sooner Wake first (magic %s)" % magic)
		assert_eq(red[0], "wake_thicker_tallow", "Red: Thicker Tallow first (magic %s)" % magic)
		assert_true(gold.find("wake_oath_kept") < gold.find("wake_golden_wake") and not gold.has("wake_oath_snuffed"))
		assert_true(red.find("wake_oath_snuffed") < red.find("wake_red_wake") and not red.has("wake_oath_kept"))
		assert_true(red.find("wake_hungry_gleaners") < red.find("wake_brighter_flare"), "Red: Hungry Gleaners before Brighter Flare")
		for seq in [gold, red]:
			var seen := {}
			for nid in seq:
				assert_false(seen.has(nid), "no node twice: %s" % nid)
				seen[nid] = true
		if magic:
			assert_true(red.has("bonfire_night") and not red.has("candlemass"), "Red: Bonfire Night")
			assert_true(gold.has("candlemass") and not gold.has("bonfire_night"), "Golden: Candlemass")
			assert_true(red.find("draw_the_warmth") < red.find("wax_skin"), "Red: the Wick first")
			assert_true(gold.find("wax_skin") < gold.find("draw_the_warmth"), "Golden: Wax first")
	# Every step of each plan can be taken in order.
	for side in ["golden_wake", "red_wake"]:
		var s := _game([], "harvest_moot")
		for nid in AIPaths.sequence(WAKE, "harvest_moot", side, true):
			assert_eq(AscensionRules.check_research(s, WAKE, String(nid)), {}, "%s: %s can be researched next" % [side, nid])
			s = AscensionRules.with_nodes(s, WAKE, [nid])


func test_sacrifices_follow_the_side_economy_for_golden_momentum_for_red() -> void:
	var picks: Array = BuildPresetData.PREVIEW_PRESETS[WAKE][0].ai_sacrifices
	var gold := AIPaths.side_sacrifices("the_long_procession", WAKE, "golden_wake", picks)
	var red := AIPaths.side_sacrifices("the_long_procession", WAKE, "red_wake", picks)
	assert_eq(gold.slice(0, 2), AIPaths.SIDE_PLANS.golden_wake.sacrifices, "gold mandates first")
	assert_eq(red.slice(0, 2), AIPaths.SIDE_PLANS.red_wake.sacrifices, "Kindling and Veteran Levies first")
	for m in picks:
		assert_true(gold.has(m) and red.has(m), "the preset's own picks follow")
	for m in gold + red:
		assert_false(RulerRules.mandate_data(String(m)).is_empty(), "%s is a mandate" % m)


func test_the_oath_note_says_the_plan_and_its_reason() -> void:
	var s := _game([], "ninth_chandlers_vigil")
	var ai := AIPlayer.new()
	ai.configure(23, 1)
	ai._begin(AIFog.trusted_view(s), WAKE, SeededRNG.new(1), "normal")
	var note := String(ai._research_done_note("wake_oath_kept"))
	assert_true(note.contains(String(AIPaths.SIDE_PLANS.golden_wake.aim)), note)
	assert_true(note.contains(String(AIPaths.side_plan_for("ninth_chandlers_vigil", WAKE, "golden_wake").why)), note)
	assert_true(note.contains("%d%%" % int(AIPaths.branch_odds("ninth_chandlers_vigil", WAKE).golden_wake)), note)


# --- 3. against the Candlewake (§8.8) ---------------------------------------------------------------------

func _crown_brain(s: GameState) -> AIPlayer:
	var ai := AIPlayer.new()
	ai.configure(23, 0)
	ai._begin(AIFog.trusted_view(s), CROWN, SeededRNG.new(1), "normal")
	return ai


func test_a_guttering_or_cold_army_is_the_better_fight() -> void:
	var s := _game()
	var next := _open_next_to(s, _home(s))
	var g := _army(s, WAKE, next, ["wickwardens"], 0)
	var c := _army(s, WAKE, next, ["wickwardens"], 1)
	var h := _army(s, WAKE, next, ["wickwardens"], 3)
	var ai := _crown_brain(s)
	assert_true(ai._wick.against, "the Crown plays against a flame")
	assert_eq(ai._wick.target_weight([g]), AIWick.GUTTER_WORTH)
	assert_eq(ai._wick.target_weight([c]), AIWick.COLD_WORTH)
	assert_eq(ai._wick.target_weight([h]), 1.0)
	assert_eq(ai._wick.target_weight([h, g]), AIWick.GUTTER_WORTH, "the coldest army there counts")
	var unknown := Army.new()
	unknown.flame = -1
	assert_eq(ai._wick.target_weight([unknown]), 1.0, "an unknown flame (fog) counts as nothing")


func test_a_hot_army_outside_its_harbours_is_waited_out_and_one_in_a_harbour_never_is() -> void:
	var s := _game()
	var home := _home(s)
	var next := _open_next_to(s, home)
	var out := _army(s, WAKE, next, _many("wickwardens", 4), 3)
	var ai := _crown_brain(s)
	var wait := String(ai._wick.wait_out(next, [out], 0.6))
	assert_true(wait.begins_with("Waiting out the flame"), wait)
	assert_true(wait.contains("flame 3") and wait.contains("drops to flame %d" % (3 - WickRules.idle_loss(s, WAKE))), wait)
	assert_eq(ai._wick.wait_out(next, [out], AIWick.WAIT_SURE), "", "at sure odds a fight is worth it now")
	var cold := _army(s, WAKE, next, ["wickwardens"], AIWick.HOT - 1)
	assert_eq(_crown_brain(s)._wick.wait_out(next, [cold], 0.6), "", "a cool army isn't waited out")
	# In a harbour of its own (its capital: a fort and its Wake) it keeps its flame however long we wait.
	assert_true(WickRules.harbour(s, WAKE, home))
	var safe := _army(s, WAKE, home, _many("wickwardens", 4), 3)
	assert_eq(_crown_brain(s)._wick.wait_out(home, [safe], 0.6), "", "a harbour keeps its flame: no waiting")
	# A cold wake still harbours it: the same rule reads WickRules.harbour, which counts one (MarkRules.harbour).
	var scar_at := next
	var marked := s.deep_copy()
	marked.find_province(scar_at).owner = CROWN
	var st := MarkData.stage_count(WAKE) - 1
	marked.marks[scar_at] = {"scar": {"faction": WAKE, "stage": st, "until_turn": MarkRules.end_clock(marked) + 3}}
	assert_true(MarkRules.harbour(marked, WAKE, scar_at), "the cold wake is a harbour of theirs on land the Crown holds")
	assert_eq(_crown_brain(marked)._wick.wait_out(scar_at, [marked.find_army(out.id)], 0.6), "", "a cold wake still harbours it")


func test_none_of_it_runs_in_a_crown_clans_game() -> void:
	var s := GameState.with_magic(7, {CROWN: "regents_court", CLANS: "blood_of_the_fang"})
	var ai := AIPlayer.new()
	ai.configure(7, 0)
	ai._begin(AIFog.trusted_view(s), CROWN, SeededRNG.new(1), "normal")
	assert_false(ai._wick.against or ai._wick.on, "no seated faction keeps a flame")
	assert_eq(ai._wick.target_weight(s.armies), 1.0)
	assert_eq(ai._wick.wait_out(s.find_faction(CLANS).capital, s.armies, 0.1), "")


# --- 4. the fog view --------------------------------------------------------------------------------------

func test_two_candlemass_blessings_in_one_province_give_a_rival_view_two_ids() -> void:
	var s := _game(KEPT + WAX + ["candlemass"], {"ruler": "mother_tallow", "mandates": []})
	s.fog = true
	var crown_home := _home(s, CROWN)
	var near := _open_next_to(s, crown_home)
	s.find_province(near).owner = WAKE  # Candlemass is cast on a province of ours
	var a := _army(s, WAKE, near, _many("wickwardens", 2), 1)
	var b := _army(s, WAKE, near, _many("wickwardens", 2), 1)
	var mage := _army(s, WAKE, near, ["chandlers_apprentices"])
	for target in [a, b]:
		var fx := MagicRules.ritual_effect(s, WAKE, CastOrder.new("candlemass", mage.id, near, CastOrder.GOLD, 0, target.id))
		assert_eq(fx.outcome, MagicRules.CAST, "Candlemass on %s: %s" % [target.id, fx.get("reason", "")])
	# The Crown heard of the Candlewake's research as a played game's reports name it (the Oath is public once sworn).
	var intel := FogRules.new_intel(s, CROWN)
	intel[WAKE]["nodes"] = AscensionRules.researched(s, WAKE).map(func(n): return {"node": String(n), "turn": AscensionRules.researched_turn(s, WAKE, String(n))})
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), intel)
	assert_true(view != null, "the Crown's view loads")
	if view != null:
		var ids := view.enchantments.filter(func(e): return String(e.ritual) == "candlemass").map(func(e): return String(e.id))
		assert_eq(ids.size(), 2, "both blessings are seen: %s" % [ids])
		if ids.size() == 2:
			assert_ne(ids[0], ids[1], "with two ids")


# --- 5. a guttering band marches with the host --------------------------------------------------------

func test_a_guttering_band_counts_the_host_it_ends_the_turn_beside_when_it_judges_a_march() -> void:
	var s := _game()
	var home := _home(s)
	var next := _open_next_to(s, home)
	var beyond := _open_next_to(s, next)
	assert_false(beyond.is_empty(), "a province two moves out")
	_army(s, CROWN, beyond, _many("spearmen", 3))
	var band := _army(s, WAKE, home, ["wickwardens"], 0)
	for u in band.units:
		u.current_hp = 1
	var host := _army(s, WAKE, home, _many("wickwardens", 10), 2)
	var ai := AIPlayer.new()
	ai.configure(23, 1)
	ai._begin(AIFog.trusted_view(s), WAKE, SeededRNG.new(1), "normal")
	var mine_band: Army = ai._state.find_army(band.id)
	assert_false(ai._wick.marching([mine_band], next), "alone, a guttering band wins no fight: it stays in its harbour")
	ai._moves[host.id] = next
	ai._busy[host.id] = true
	assert_true(ai._wick.marching([mine_band], next), "beside the host that ends there, the fight two moves on is one they win")
	assert_true(ai._wick.worth_ending([mine_band], next), "so the band goes with it rather than gutter at home")


# --- 6. a siege camp is no harbour: the Candlewake storm sooner -------------------------------------------

func test_a_candlewake_siege_storms_at_the_race_odds_because_waiting_burns_its_flame() -> void:
	var s := _game([], {"ruler": "half_death", "mandates": []})
	s.sieges = true
	var fort := _home(s, CROWN)
	var host := _army(s, WAKE, fort, _many("wickwardens", 6), 2)
	var ai := AIPlayer.new()
	ai.configure(23, 1)
	ai._begin(AIFog.trusted_view(s), WAKE, SeededRNG.new(1), "normal")
	var ours: Array = [ai._state.find_army(host.id)]
	assert_true(ai._wick.burns_waiting(ours, fort), "a siege camp at the Crown's capital is no harbour of ours")
	assert_false(ai._wick.burns_waiting(ours, _home(s)), "our own capital is")
	if not SiegeRules.garrison(ai._state, fort).is_empty():
		assert_false(ai._wick.shelter_at(fort), "a held fort is besieged, not taken, by ending there: no shelter")
	assert_eq(ai._sieges._storm_need(fort, [], ours), ai._risk(AISieges.RACE_STORM_WIN), "a race against its own flame")
	assert_eq(ai._sieges._storm_need(fort, []), ai._risk(AISieges.CAPITAL_STORM_WIN), "without armies named, as before")
	var mages := _army(s, WAKE, fort, ["chandlers_apprentices"])
	var ai2 := AIPlayer.new()
	ai2.configure(23, 1)
	ai2._begin(AIFog.trusted_view(s), WAKE, SeededRNG.new(1), "normal")
	assert_false(ai2._wick.burns_waiting([ai2._state.find_army(mages.id)], fort), "mages alone have no regulars to burn")
	# The Crown keeps no flame: its storms need what they did.
	var crown := AIPlayer.new()
	crown.configure(23, 0)
	crown._begin(AIFog.trusted_view(s), CROWN, SeededRNG.new(1), "normal")
	var spear := _army(s, CROWN, _home(s), ["spearmen"])
	assert_false(crown._wick.burns_waiting([spear], _home(s)))
