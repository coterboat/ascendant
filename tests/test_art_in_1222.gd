extends "res://tests/test_case.gd"
## The art the owner approved in the Review Table on 12-22 is in the game (docs/cloud-run-1222-artin.md): each installed file is found
## by the code that shows it, and the screen that shows it wears it. One test per kind: the Candlewake's portraits (army card, ruler
## card), its banner, the codex plates, its six spell and ritual icons, the notice medallions of the Wake's event types and of
## "faction out" (per faction), and its fort and fortress on Noonfork. The lists are the review batches' own targets, so a file
## that goes missing, or loses its reader, fails here by name.

const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"

## cw_portraits_alt and cw_from_canon: unit and commander portraits (assets/portraits/candlewake/<id>.webp).
const PORTRAITS := ["amber_saints", "chandlers_apprentices", "gleaners", "guttering_bear", "hundred_wick", "lamplighter",
	"pyre_walkers", "snuffed", "wax_hounds", "wickwardens"]
## The look a Wake's transformation gives a unit it renames: [unit, transformation].
const LOOKS := [["gleaners", "wake_red_wake"], ["wickwardens", "wake_golden_wake"]]
const RULERS := ["half_death", "mother_tallow"]
## cw_from_canon: codex plates by RulesCodex key.
const PLATES := ["long_vigil", "fighting_the_candlewake", "the_wake", "path_candlewake", "wick"]
## cw_spell_icons_alt.
const ICONS := ["candlemass", "raise_the_snuffed", "wax_skin", "bonfire_night", "draw_the_warmth", "kindle"]
## chronicle_new_kinds_notices and faction_out_notices: faction -> the event types it has a medallion for.
const NOTICES := {
	WAKE: ["flame_changed", "guttered", "harvest", "mark_stage", "risen", "scar_consumed", "scar_formed", "faction_out"],
	CROWN: ["mark_stage", "scar_consumed", "scar_formed", "faction_out"],
	CLANS: ["mark_stage", "scar_consumed", "scar_formed", "faction_out"],
}


func _is_portrait(tex: Texture2D, what: String) -> void:
	assert_true(tex != null, "%s is found" % what)
	if tex != null:
		assert_eq(Vector2i(tex.get_size()), Vector2i(384, 512), "%s is 384x512" % what)


func test_the_candlewakes_portraits_are_found_and_the_army_card_wears_them() -> void:
	for id in PORTRAITS:
		assert_eq(Art.unit_faction(id), WAKE, "%s is the Candlewake's" % id)
		_is_portrait(Art.portrait(id), id)
	for look in LOOKS:
		_is_portrait(Art.variant_portrait(look[0], WAKE, look[1]), "%s in %s" % look)
	for id in RULERS:
		_is_portrait(Art.ruler_portrait(id), id)
		assert_true((RulerData.RULERS + RulerData.PREVIEW_RULERS).any(func(r): return String(r.id) == id), "%s is a ruler in the data" % id)
	# The army card: a Candlewake army of every unit it can field shows each one's portrait, not the placeholder.
	var errors := []
	var s := GameState.create(7, [WAKE, CROWN], {}, {}, errors)
	assert_eq(errors, [], "a Candlewake game is created")
	var army: Army = s.armies.filter(func(a): return a.owner == WAKE)[0]
	var fielded := ["wickwardens", "gleaners", "hundred_wick", "chandlers_apprentices", "snuffed", "wax_hounds", "guttering_bear"]
	army.units.clear()
	for id in fielded:
		army.units.append(Unit.new(_type(s, id), WAKE))
	var screen: MapScreen = load(MAP_SCENE).instantiate()
	screen.set_state(s, WAKE)
	screen.select_army(army.id)
	for id in fielded:
		var row := screen.details.find_child("UnitRow_%s" % id, true, false)
		assert_true(row != null, "the army card has a row for %s" % id)
		if row != null:
			var card := row.get_child(0) as Art.PortraitCard
			assert_true(card != null and card.has_art(), "%s's row shows its portrait, not the placeholder" % id)
	if army.commander:
		var crow := screen.details.find_child("UnitRow_%s" % army.commander.type.id, true, false)
		assert_true(crow != null and (crow.get_child(0) as Art.PortraitCard).has_art(), "the Lamplighter's row shows its portrait")
	screen.free()
	# The one unit still without a portrait (rejected 12-22, redone in review/cw_portraits_redo): the placeholder, and no error.
	if Art.portrait("tallow_stag") == null:
		var card := Art.portrait_card("tallow_stag", Vector2(96, 128), WAKE)
		assert_false(card.has_art(), "the Tallow Stag keeps the placeholder until its redo is accepted")
		card.free()


## Any unit type of the Candlewake's by id, from wherever the data keeps it (its roster, its summons, its Wakes' new units).
func _type(s: GameState, id: String) -> UnitType:
	var t: UnitType = TurnResolver.recruitable_type(s.find_faction(WAKE), id)
	if t != null:
		return t
	var row := {}
	for u in FactionData.row(WAKE).unit_types:
		if String(u.id) == id:
			row = u
	if row.is_empty():
		row = MagicData.PREVIEW_SUMMONS.get(id, {"id": id, "name": id.capitalize(), "hp": 5, "attack": 5, "defense": 5, "morale": 5, "cost": 1})
	return UnitType.from_dict(row)


func test_the_candlewakes_banner_and_the_codex_plates_are_found() -> void:
	var banner := Art.banner(WAKE)
	assert_true(banner != null, "the Candlewake's banner is found")
	if banner != null:
		assert_eq(Vector2i(banner.get_size()), Vector2i(256, 384), "256x384, like the others")
		var card := Art.banner_card(WAKE, 120.0)
		assert_true(card.has_art(), "the banner card flies it, not the grey pennant")
		card.free()
	for key in PLATES:
		assert_true(RulesCodex.ENTRIES.has(key), "%s is a codex page" % key)
		assert_true(Art.codex_plate(key) != null, "%s's plate is found" % key)


func test_the_candlewakes_spells_wear_their_icons() -> void:
	assert_eq(SpellIcons.preview_keys().size(), ICONS.size(), "the Candlewake's six")
	for id in ICONS:
		assert_true(MagicData.PREVIEW_SPELLS.has(id), "%s is a spell or ritual of the Candlewake's" % id)
		var tex := SpellIcons.texture(id)
		assert_true(tex != null, "%s's icon is found" % id)
		if tex != null:
			assert_eq(Vector2i(tex.get_size()), Vector2i(256, 256), "%s is 256x256" % id)
		var rect := SpellIcons.rect(id, 22)
		assert_true(rect != null, "%s gets an icon beside its name" % id)
		if rect != null:
			rect.free()
		assert_eq(SpellIcons.of_codex(String(MagicData.PREVIEW_SPELLS[id].codex)), id, "its codex page leads to it")
	assert_false(SpellIcons.keys().has("kindle"), "the shipped set (keys) is as it was")
	assert_true(SpellIcons.texture("spearmen") == null, "a key outside both sets still has none")


func test_the_new_event_types_wear_their_own_medallions_per_faction() -> void:
	var saved := NoticeArt.viewer
	for fid in NOTICES:
		NoticeArt.viewer = fid
		for type in NOTICES[fid]:
			assert_true(ChronicleModel.OWN_ART.has(type), "%s is an event type with art of its own" % type)
			assert_eq(NoticeArt.own_path(type), "res://assets/ui/notices/%s/%s.png" % [fid, type], "%s's viewer wears its own %s" % [fid, type])
			var m := NoticeMedallion.new({"id": "t1.e0", "kind": "land", "image": "terrain_changed", "art": type}, NoticeMedallion.SIZE_CARD, false)
			assert_true(m.has_art(), "the medallion has painted art")
			assert_true(NoticeArt.own_texture(type, 44) != null, "%s/%s loads as a disc" % [fid, type])
			m.free()
	# Where a faction has no picture for a type, or nobody is at the controls, the borrowed image stands as before.
	NoticeArt.viewer = CROWN
	assert_eq(NoticeArt.own_path("harvest"), "", "the Crown has no Harvest medallion")
	assert_false(NoticeArt.path_for("recruits_raised", "battles").is_empty(), "so the Harvest keeps the picture it borrows")
	NoticeArt.viewer = ""
	assert_eq(NoticeArt.own_path("faction_out"), "", "watch mode wears the standard set")
	assert_eq(NoticeArt.own_path(""), "", "an announcement with no art of its own")
	NoticeArt.viewer = saved
	# The Chronicle hands the type on: a faction going out on Noonfork is told with `art`, to every viewer.
	var errors := []
	var s := GameState.create(4242, [CROWN, CLANS, WAKE], {}, {}, errors, NOON)
	var cap := s.find_faction(CLANS).capital
	var kept: Array[Army] = []
	for a in s.armies:
		if not (a.location == cap and a.owner == CLANS):
			kept.append(a)
	s.armies = kept
	s.find_province(cap).owner = WAKE
	s.marks.erase(cap)
	var r := TurnResolver.resolve(s, {}, 77, StubBattleResolver.new())
	for viewer in [CROWN, CLANS, WAKE]:
		var outs := ChronicleModel.build({"turn": 1, "events": r.events}, r.new_state, viewer).filter(func(i): return String(i.type) == "faction_out")
		assert_eq(outs.size(), 1, "%s reads it" % viewer)
		if outs.size() == 1:
			assert_eq(String(outs[0].art), "faction_out", "and the card says which medallion is its own")
			assert_true(ChronicleModel.IMAGES.has(String(outs[0].image)), "its borrowed image is still one of the standard set")
	for item in ChronicleModel.build({"turn": 1, "events": r.events}, r.new_state, CROWN):
		if not ChronicleModel.OWN_ART.has(String(item.type)):
			assert_eq(String(item.get("art", "")), "", "%s has no art of its own" % item.type)


func test_the_candlewakes_fort_and_fortress_stand_on_noonfork() -> void:
	const Models := preload("res://world3d/models.gd")
	const WorldView := preload("res://world3d/world_view.gd")
	const Terrain3D := preload("res://world3d/terrain3d.gd")
	for kind in ["fort", "fortress"]:
		var row := Models.building_row(kind, WAKE)
		assert_eq(String(row.get("model", "")), "res://assets/models/buildings/%s_candlewake.glb" % kind, "the model table has the Candlewake's %s" % kind)
		var glb := Models.building_model(kind, WAKE)
		assert_false(glb.is_empty(), "its model loads")
		if not glb.is_empty():
			assert_true(glb["tex"] != null, "with its texture")
		assert_eq((row.get("court", []) as Array).size(), 4, "it has a yard for the garrison")
		assert_eq((row.get("gate_z", []) as Array).size(), 2, "and a gate")
	# Noonfork made Vigilmere for the Candlewake: it wears their fortress, and the forts nearest it their fort.
	var noon = Terrain3D.build(6.0, 7, NOON)
	assert_eq(WorldView.map_homes(noon), {WAKE: "vigilmere"})
	var worn := {}
	for i in noon.ids.size():
		if noon.has_fort[i] and not noon.is_capital[i]:
			worn[WorldView.nearest_capital_faction(noon, i)] = true
	assert_true(worn.has(WAKE), "a fort near Vigilmere wears the Candlewake's kit (%s)" % str(worn.keys()))
	assert_true(worn.has(CROWN) and worn.has(CLANS), "the others keep the Crown's and the Clans'")
	# The Twin Isle has no capital of theirs: nothing changes there.
	var isle = Terrain3D.build(6.0, 7, "")
	assert_eq(WorldView.map_homes(isle), {})
	for i in isle.ids.size():
		assert_true([CROWN, CLANS].has(WorldView.nearest_capital_faction(isle, i)), "%s: the Crown's or the Clans' kit, as before" % isle.ids[i])
