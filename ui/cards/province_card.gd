class_name ProvinceCard
extends CardBase
## UX-3 (design/UX_WAR_TABLE.md §3.2): the province card. Click land and you manage the land: its fort and its recruitment.
## Top to bottom:
##   - the header: the province's name on its terrain, with its owner's banner;
##   - the actions, on a province you can act in: Recruit (opens the Recruit section, RecruitSection: the capital's list, the
##     fort recruit section and the ruler's), Fortify (FortifyControls, today's fort panel flow) and the Fort panel (opens the
##     whole fort panel under the fort line: the siege, the garrison, Storm and Sally);
##   - the facts, each with its breakdown on hover and its codex link: owner, garrison, terrain, income, capital, the fort
##     (its level, walls, recruits a turn and how many are ordered), neighbours, vision under fog, and the enchantments on it;
##   - the armies here, each a button that selects it, with its portraits (UnitStrip).
## What each section shows is what the side panel showed: it was moved here, not rewritten, so every tooltip and codex link is
## the one it had. Sections the card builds closed are built all the same and hidden until their button opens them
## (SelectionCards.open_section), so a button's state survives the card being rebuilt by an order.

var province_id := ""
var actions: HFlowContainer = null
var recruit_button: Button = null
var fort_button: Button = null
var recruit_section: RecruitSection = null
var fort_panel: FortPanel = null
var fortify: FortifyControls = null
var rite_button: Button  # 12-23: begins the Ascension, null where it is not offered
var defend_button: Button = null  # 12-22: Raise defense (province defense), only in your own land
var fortify_button: Button = null  # the action row's Fortify toggle: opens the build button (FortifyControls) under the row
var armies_box: VBoxContainer = null

## UI-FIT (#237): the header strip's height and its banner's: a squeezed card at 125% keeps its facts down to the fort in view.
const HEADER_H := 64.0
const LANDMARK_PX := 52  # 12-30: a landmark's picture beside the province's name
const BANNER_H := 46.0


static func make(host: MapScreen, pid: String) -> ProvinceCard:
	var card := ProvinceCard.new()
	card.map = host
	card.province_id = pid
	card._build()
	return card


func _init() -> void:
	super()
	name = "ProvinceCard"


## "Recruits from turn 9": a captured fort's wait in the fewest words (the plate on the map and the card's button say the same).
static func recruit_wait_words(wait: Dictionary) -> String:
	return "Recruits from turn %d" % int(wait.get("from", 0))


func _build() -> void:
	var p: Province = state.find_province(province_id) if state else null
	if p == null:
		add_heading("No province selected", 22)
		add_text("Click a province on the map to see its terrain, income, owner and armies.\nHover any number to see where it comes from.",
			"", UiPalette.TEXT_SECONDARY)
		return
	_add_header(p)
	# The line keeps a fixed slot only while a section with order buttons is open under it (at rest the facts keep the room).
	var cards := map.cards
	add_status([MapScreen.about_province(p.id)], orders != null and cards != null and (cards.section_open("recruit") or cards.section_open("fort") or cards.section_open("fortify")))
	_add_actions(p)
	_add_facts(p)
	_add_armies(p)


# --- the header and the actions --------------------------------------------------------------------

## The selected province's header: its name on a strip painted with its terrain tile, with its owner's
## banner at the right (no banner for a neutral province).
func _add_header(p: Province) -> void:
	var header := PanelContainer.new()
	header.name = "ProvinceHeader"
	var tex := Art.terrain(p.terrain)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.region_rect = Rect2(0, 0, 512, 160)
		sb.modulate_color = Color(0.72, 0.72, 0.72)
		sb.set_content_margin_all(8)
		sb.content_margin_left = 14
		header.add_theme_stylebox_override("panel", sb)
	else:
		var flat := StyleBoxFlat.new()
		flat.bg_color = UiPalette.terrain_color(p.terrain).darkened(0.3)
		flat.set_content_margin_all(8)
		header.add_theme_stylebox_override("panel", flat)
	add_child(header)
	# While recruiting, the rows have its room ("Recruit at Crownkeep" says where): at 125% it left a row and a half of units in sight (players,
	# round 3). Left out, not scrolled past: a scroll two slow frames later slid the rows from under the click (round 5, two of three).
	header.visible = map.cards == null or not map.cards.section_open("recruit")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	header.add_child(row)
	var painting := Art.landmark_disc(p.landmark, LANDMARK_PX * 2)  # 12-30: the landmark's own picture, the one its mark on the map wears
	if painting != null:
		var face := TextureRect.new()
		face.name = "LandmarkPicture"
		face.texture = painting
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.custom_minimum_size = Vector2(LANDMARK_PX, LANDMARK_PX)
		face.tooltip_text = TooltipText.plain(RulerRules._cap(String(NeutralRules.pays(state, p).get("name", ""))), NeutralRules.prize_line(state, p))
		CodexLink.attach(face, NeutralRules.LANDMARK_CODEX, map.request_codex)
		row.add_child(face)
	var title := Label.new()
	title.name = "ProvinceName"
	title.text = p.name
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", UiFonts.name())
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	title.add_theme_color_override("font_outline_color", UiPalette.KEYLINE_INK)
	title.add_theme_constant_override("outline_size", 8)
	row.add_child(title)
	if not p.owner.is_empty():
		var banner := Art.banner_card(p.owner, BANNER_H)
		banner.name = "OwnerBanner"
		row.add_child(banner)
	header.custom_minimum_size = Vector2(0, HEADER_H)


## The actions on this province: Recruit, Fortify, the fort panel. Each only where the viewer can use it.
func _add_actions(p: Province) -> void:
	# Recruit is offered wherever the rules let this faction recruit (its capital, a fort of its own, and the province its ruler stands in
	# with Warband Muster, which the side panel offered too); Fortify and the fort panel decide for themselves.
	var can_act := orders != null and state.find_faction(viewing_faction_id) != null
	var cards := map.cards
	actions = HFlowContainer.new()
	actions.name = "ProvinceActions"
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 6)
	if can_act and RecruitSection.available(map, province_id):
		recruit_button = action_button("RecruitButton", "Recruit", "recruit",
			TooltipText.plain("Recruit", "Buy units here. They are paid, and join your armies, when the turn ends. Opens the recruit list for %s: every unit with its price, and the gold you have left after your orders. %s" % [
				p.name, RulesCodex.text("recruit")]), "recruit")
		recruit_button.toggle_mode = true
		recruit_button.button_pressed = cards.section_open("recruit")
		recruit_button.toggled.connect(func(on: bool): cards.open_section("recruit", on))
		actions.add_child(recruit_button)
	if can_act and ArmySetupRows.places(map.board_state(), viewing_faction_id).has(province_id):  # 12-30: who leads whom here, on one page
		var setup := action_button("ArmySetupButton", "Army setup", "", TooltipText.plain("Army setup (T)", ArmySetup.TOOLTIP), MusterRules.CODEX)
		setup.pressed.connect(func(): map.army_setup.open(province_id))
		actions.add_child(setup)
	# Playtest note 9 (12-22, the owner: "It's also not immediately obvious that you can't start recruiting upon capturing a fort."): a fort
	# just taken says when it takes recruits, in the Recruit button's own place, greyed, with the rules' sentence on hover. The turn
	# comes from the rules (SiegeRules.recruit_wait), never from a number written here.
	var wait: Dictionary = SiegeRules.recruit_wait(state, viewing_faction_id, province_id) if can_act else {"turns": 0}
	# A ruler with Warband Muster recruits where it stands, fort or no fort: at a keep just taken the button stays its own (players, round 1, t7:
	# "he can muster 2 on bare land anywhere").
	var info := orders.ruler_recruit_info() if can_act else {}
	if int(wait.turns) > 0 and not (bool(info.get("ok", false)) and String(info.get("province", "")) == province_id):
		if recruit_button == null:
			recruit_button = action_button("RecruitButton", "Recruit", "recruit", "", "recruit")
			actions.add_child(recruit_button)
		recruit_button.set_pressed_no_signal(false)  # a held toggle that stops being one says it was let go, and that filled the panel twice
		recruit_button.toggle_mode = false
		recruit_button.disabled = true
		recruit_button.text = recruit_wait_words(wait)
		recruit_button.tooltip_text = TooltipText.plain("No recruits here yet", String(wait.text))
		link_key(recruit_button, "empty_fort")
	if can_act and RiteRules.is_site(state, province_id):
		_add_rite_button(p)
	var panel := FortPanel.make(map, province_id, false, cards.section_open("fort"))
	if panel != null:
		fort_panel = panel
		fort_button = action_button("FortPanelButton", "Fort panel", "walls",
			TooltipText.plain("Fort panel", "The whole fort at %s: the siege, who is inside the walls and who is outside, the walls and when they fall, the garrison's odds, and the Storm, Sally and relief choices. %s" % [
				p.name, RulesCodex.text("fort_levels")]), "fort_levels")
		fort_button.toggle_mode = true
		fort_button.button_pressed = cards.section_open("fort")
		fort_button.toggled.connect(func(on: bool): cards.open_section("fort", on))
		actions.add_child(fort_button)
	# Fortify spends gold in one click, so its button is not the card's first action. Newcomer playtest (12-09, turn 25): a click meant
	# for an army's plate landed on its province, and the player's next click, where the army card's March sits, hit the province
	# card's "Fortify: build a palisade" in the same spot and queued 30 gold of palisade. A Fortify toggle in the action row (like
	# Recruit) now opens the build button under the row; once ordered, the order's line shows there without asking.
	fortify = FortifyControls.make(map, province_id)
	var fortify_ordered := fortify != null and orders.fortify_index(province_id) >= 0
	if fortify != null and not fortify_ordered:
		fortify_button = action_button("FortifyToggle", "Fortify", "fortify",
			TooltipText.plain("Fortify", "Build or raise a fort at %s: a wall your armies hold, and a place to recruit once it stands. Opens the choice, with its price and the turns it takes; nothing is ordered until you press it there. %s" % [
				p.name, RulesCodex.text("fortify")]), "fortify")
		fortify_button.toggle_mode = true
		fortify_button.button_pressed = cards.section_open("fortify")
		fortify_button.toggled.connect(func(on: bool): cards.open_section("fortify", on))
		actions.add_child(fortify_button)
	if actions.get_child_count() > 0:
		add_child(actions)
		pinned_nodes.append(actions)
	else:
		actions.free()
		actions = null
	if fortify != null:
		fortify.visible = fortify_ordered or cards.section_open("fortify")
		add_child(fortify)
		pinned_nodes.append(fortify)
	if can_act and RecruitSection.available(map, province_id):
		recruit_section = RecruitSection.make(map, province_id)
		recruit_section.visible = cards.section_open("recruit")
		add_child(recruit_section)


# --- the facts ---------------------------------------------------------------------------------------

func _add_facts(p: Province) -> void:
	var garrison := state.garrison_at(p.id)  # IND-1 (#142): the Free Holds garrison you must beat to take it
	var owner_name := "Nobody (neutral)" if p.owner.is_empty() else state.find_faction(p.owner).faction_name
	if garrison != null:
		owner_name = "Neutral, held by %s" % TurnReportText.army_name(state, garrison.id)
	var seats := map.seat_order()
	var owner_seat := UiPalette.seat_index(state, p.owner, seats)
	var owner_help := RulesCodex.text("neutral")
	if not p.owner.is_empty():
		var mark := "" if owner_seat < 0 else " It is Player %d, drawn in %s with a %s emblem." % [
			owner_seat + 1, UiPalette.seat_color_name(owner_seat), SeatEmblem.shape_of(owner_seat)]
		owner_help = "The faction that holds %s and earns its income.%s %s" % [p.name, mark, RulesCodex.text("capture")]
	var owner_label := add_text("Owner: %s" % owner_name, TooltipText.plain("Owner", owner_help))
	owner_label.name = "OwnerLabel"
	owner_label.add_theme_color_override("font_color", UiPalette.owner_color(state, p.owner, seats).lightened(0.3))
	link(owner_label, TooltipText.owner_kind(p.owner))
	if garrison != null:
		var n := garrison.units.size()
		var who := TurnReportText.army_name(state, garrison.id)
		var garrison_label := add_text("Garrison: %s, %d %s%s" % [who.trim_prefix("the "), n, "unit" if n == 1 else "units",
			" and a Hold Captain" if garrison.commander != null else ""], TooltipText.plain("Garrison of the %s" % IndependentData.FACTION_NAME,
			"To take %s you must beat %s: moving in starts a battle where it holds the ground. Select one of your armies next to it to see your odds. %s" % [
				p.name, who, RulesCodex.text("independents")]), UiPalette.TEXT_SECONDARY)
		garrison_label.name = "GarrisonLabel"
		link(garrison_label, "independents")
	# 12-22 (NeutralRules): one line for the kind of holder, its strength and trait, and the province's prize
	var neutral_line := NeutralRules.line(state, p)
	if not neutral_line.is_empty():
		var neutral_key := NeutralRules.CODEX
		if NeutralRules.hosts(state):
			neutral_key = NeutralRules.LANDMARK_CODEX
		elif not p.prize.is_empty() and garrison == null:
			neutral_key = NeutralRules.PRIZE_CODEX
		var neutral_label := add_text(neutral_line, TooltipText.plain(RulesCodex.entry(neutral_key).title, "%s\n\n%s" % [NeutralRules.line(state, p, true), RulesCodex.text(neutral_key)]),
			UiPalette.GILT if NeutralRules.has_site(p) else UiPalette.TEXT_SECONDARY)
		neutral_label.name = "NeutralLabel"
		link_key(neutral_label, neutral_key)
	_add_rite_line(p)
	# Terrain, capital and fort explain themselves with their codex entries' own words.
	var terrain_kind := TooltipText.terrain_kind(p.terrain)
	var terrain_label := add_text("Terrain: %s" % p.terrain.capitalize(), TooltipText.plain("Terrain: %s" % p.terrain.capitalize(),
		TooltipText.codex_text(terrain_kind)))
	terrain_label.name = "TerrainLabel"
	link(terrain_label, terrain_kind)
	var income := Breakdown.province_income(state, p.id)
	# The total its owner earns (Heavy Tithes and Royal Court included, M2); the tooltip breaks it down.
	var income_tip := TooltipText.from_breakdown(income)
	if FogView.active(state) and not p.owner.is_empty() and p.owner != viewing_faction_id and RulerRules.has_rulers(state):
		income_tip += "\n\n" + TooltipText.wrap_text("Under fog this counts only the mandates of theirs you know: they may earn more here.")
	var income_label := add_text("Income: %d gold per turn" % int(income.total), income_tip, UiPalette.GILT)
	income_label.name = "IncomeLabel"
	link(income_label, "province_income", income)
	if ProsperityRules.on(state):  # 12-30: what the Crown builds and the Clans eat
		var ripe := add_text(ProsperityRules.card_text(state, p), TooltipText.plain(ProsperityRules.card_text(state, p), ProsperityRules.card_tip(state, p)), MapLens.PROSPERITY)
		ripe.name = "ProsperityLabel"
		link(ripe, LivelihoodRules.CODEX)
	_add_den_row(p)  # 12-30: who lives in stripped land, and where they can raid
	_add_wax_row(p)  # 12-31: the Great Candle, a pillar, and the snuffers
	var capital_text := "No"
	var capital_tip := TooltipText.codex_text("capital")
	if p.is_capital:
		# Maps: a map with more capitals than players (Noonfork in a two-player game) leaves one free: nobody's seat
		capital_text = "Free: no player's"
		capital_tip = "A free capital: this map has more capitals than the game has players, so nobody rules from here. Whoever holds it earns its %d gold a turn; taking it wins nothing more.\n\n%s" % [p.income, capital_tip]
		for f in state.factions:
			if f.capital == p.id:
				capital_text = "Yes, the capital of %s" % f.faction_name
				capital_tip = TooltipText.codex_text("capital")
	var stake := Forecast.capital_stake_text(state, viewing_faction_id)
	var vf := state.find_faction(viewing_faction_id)
	if vf != null and vf.capital == p.id and not stake.is_empty():
		# Newcomer round 5: what is at stake, on the capital's own fact line (as long as the line it replaces, so the card keeps its
		# facts in view at 125%: tests/test_table_geometry.gd).
		capital_text = "yours; losing it puts you out" if EliminationRules.in_play(state) else "yours; losing it loses the game"
		capital_tip = "%s %s" % [stake, capital_tip]
	var capital_label := add_text("Capital: %s" % capital_text, TooltipText.plain("Capital", capital_tip))
	capital_label.name = "CapitalLabel"
	link(capital_label, "capital")
	if state.sieges:
		_add_fort_block(p)  # M3c S-3: the level, the chip, then the fort section
	else:
		var fort_label := add_text("Fort: %s" % ("Yes" if p.has_fort else "No"), TooltipText.plain("Fort", TooltipText.codex_text("fort")))
		fort_label.name = "FortLabel"
		link(fort_label, "fort")
	_add_defense_row(p)  # 12-22 (province defense): one line, and Raise defense on it in your own land
	var names := []
	for n in p.neighbors:
		var np := state.find_province(n)
		names.append(np.name if np else n)
	var neighbors_label := add_text("Neighbors: %s" % ", ".join(names), TooltipText.plain("Neighbors",
		"The provinces joined to %s by a road. %s" % [p.name, RulesCodex.text("move")]))
	neighbors_label.name = "NeighborsLabel"
	link(neighbors_label, "neighbors")
	if FogView.active(state):
		_add_vision_line(p)  # M5-2: in clear sight, glimpsed or out of sight, and why
	_add_enchantment_lines(p)  # M5-6: wards, curses and Far Sight on it
	_add_wake_lines(p)  # CW-3: the Wake on it
	_add_dead_line(p)  # 12-22: the dead that lie here


## 12-23 (the Ascension, RiteRules): what a Noonmark is for, or the rite that runs here: one gilt line, the rule on hover.
func _add_rite_line(p: Province) -> void:
	if not RiteRules.is_site(state, p.id):
		return
	var text := "Noonmark: a ruler can ascend here"
	var tip := RiteRules.rule_text(state) + " No fort can be built here."
	var colour := UiPalette.GILT
	for fid in RiteRules.running(state):
		if String(RiteRules.rite_of(state, fid).province) == p.id:
			var c := RiteRules.countdown(state, viewing_faction_id, fid)
			if c.is_empty():  # the game is over, and this map is what it ended on
				if String(fid) == RiteRules.winner(state):
					text = "%s ascended here" % Serial.cap(EliminationRules.the_name(state, fid))
				continue
			text = "%s ascend here: %d %s left" % ["You" if c.mine else Serial.cap(EliminationRules.the_name(state, fid)),
				int(c.left), "turn" if int(c.left) == 1 else "turns"]
			tip = "%s. %s" % [c.title, c.text]
			colour = UiPalette.GILT if c.mine else UiPalette.NEGATIVE.lightened(0.2)
	var label := add_text(text, TooltipText.plain("The Ascension", tip), colour)
	label.name = "RiteLabel"
	link_key(label, RiteRules.CODEX)


## "Begin the Oath of Noon": offered on a Noonmark of yours once your ruler stands there or you have earned it; greyed with the reason.
func _add_rite_button(p: Province) -> void:
	if p.owner != viewing_faction_id or not RiteRules.rite_of(state, viewing_faction_id).is_empty():
		return
	var ruler := RulerRules.ruler_army(state, viewing_faction_id)
	if not bool(RiteRules.earned(state, viewing_faction_id).earned) and (ruler == null or ruler.location != p.id):
		return
	var ordered := orders.rite_index() >= 0
	var why := "" if ordered else orders.rite_reason()
	var name := RiteRules.rite_name(viewing_faction_id)
	rite_button = action_button("RiteButton", "%s begins" % RulerRules._cap(name.trim_prefix("the ")) if ordered else "Begin %s" % name, "mandate",
		TooltipText.plain("Begin %s" % name, "%s%s" % ["Ordered. Press again to take it back. " if ordered else ("" if why.is_empty() else why + " "), RiteRules.preview_text(state, viewing_faction_id)]), RiteRules.CODEX)
	rite_button.disabled = not why.is_empty()
	rite_button.pressed.connect(func(): map.toggle_rite())
	actions.add_child(rite_button)


## 12-31 (WaxRules): the Great Candle on the Candlewake's capital, a pillar where one is, and for a rival beside it the button that snuffs the Wake.
func _add_wax_row(p: Province) -> void:
	if not WaxRules.on(state):
		return
	var candle := WaxRules.candle_text(state, p, viewing_faction_id)
	if not candle.is_empty():
		var line := add_text(candle, TooltipText.plain("The Great Candle", WaxRules.candle_tip(state)), UiPalette.GILT)
		line.name = "CandleLabel"
		link_key(line, WaxRules.CODEX)
	var pillar := WaxRules.pillar_text(state, p, viewing_faction_id)
	if not pillar.is_empty():
		var line := add_text(pillar, TooltipText.plain("A pillar of wax", RulesCodex.text(WaxRules.CODEX)), UiPalette.GILT)
		line.name = "PillarLabel"
		link_key(line, WaxRules.CODEX)
	if orders == null or p.owner != WaxRules.waxen(state) or viewing_faction_id == p.owner:
		return
	var ordered := orders.wax_index(WaxOrder.SNUFF, "", p.id) >= 0
	var why := "" if ordered else orders.wax_reason(WaxOrder.SNUFF, "", p.id)
	if not ordered and not why.is_empty() and not p.neighbors.any(func(n): return state.find_province(String(n)).owner == viewing_faction_id):
		return  # far from any land of yours: nothing to say
	var b := action_button("SnuffButton", "Snuffing the Wake" if ordered else "Snuff the Wake (%d gold)" % int(WaxRules.rule(state).snuff.cost), "magic",
		TooltipText.plain("Snuff the Wake", "%s%s" % ["Ordered. Press again to take it back. " if ordered else ("" if why.is_empty() else why + " "),
			WaxRules.order_text(state, WaxOrder.new(WaxOrder.SNUFF, "", p.id))]), WaxRules.CODEX)
	b.disabled = not why.is_empty()
	b.pressed.connect(func(): map.toggle_wax(WaxOrder.SNUFF, "", p.id))
	if actions == null:  # a rival's land has no actions of its own
		add_child(b)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	else:
		actions.add_child(b)


## 12-30 (dens, DenRules): on stripped land of the Clans, "Den: 3 of 4 Hearthkin, 4 next turn"; and on your own, a button for each province next to it they
## could raid, with what they would eat there. One click sends them, another click on the same one (or the tray) takes it back.
func _add_den_row(p: Province) -> void:
	if not DenRules.is_den(state, p):
		return
	var line := add_text(DenRules.card_text(state, p), TooltipText.plain("The den", DenRules.card_tip(state, p)), UiPalette.TEXT_PRIMARY)
	line.name = "DenLabel"
	link_key(line, DenRules.CODEX)
	if p.owner != viewing_faction_id or orders == null:
		return
	var at := orders.raid_index(p.id)
	var row := HFlowContainer.new()
	row.name = "RaidRow"
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	for t: Province in DenRules.targets(state, p):
		var ordered: bool = at >= 0 and orders.orders()[at].to == t.id
		var plan := orders.raid_forecast(p.id, t.id)
		var b := Button.new()
		b.name = "Raid_%s" % t.id
		b.toggle_mode = true
		b.button_pressed = ordered
		b.text = "%s %s +%d" % ["Raiding" if ordered else "Raid", t.name, int(DenRules.bite(state, p.owner, t).gold)]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", UiPalette.TYPE_BODY)
		if ordered:
			b.add_theme_color_override("font_pressed_color", UiPalette.GILT)
		b.tooltip_text = TooltipText.plain("Raid %s" % t.name, "%s%s" % ["Ordered: click to take it back. " if ordered else "", plan.text])
		link_key(b, DenRules.CODEX)
		var from := p.id
		var to: String = t.id
		b.pressed.connect(func(): map.toggle_raid(from, to))
		row.add_child(b)
	if row.get_child_count() > 0:
		add_child(row)
	else:
		row.free()


## 12-22 (province defense, DefenseRules): one row on an owned province's card. The line "Defense: Watch 2 of 4 · 3 next turn" (the
## growth, or the raise you queued), its detail on hover and the Codex behind it; and, in your own land, the button "Raise (5 gold)" at
## its end: one click queues the Defend order (cancelled in the tray like any order), and it greys with the reason when it can't be given
## or is already ordered. It sits in the facts, not the action row, so the card is no taller than one line more.
func _add_defense_row(p: Province) -> void:
	if not DefenseRules.in_play(state) or p.owner.is_empty():
		return
	var own := p.owner == viewing_faction_id and orders != null and state.find_faction(viewing_faction_id) != null
	var ordered := own and orders.defend_index(p.id) >= 0
	var row := HBoxContainer.new()
	row.name = "DefenseRow"
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var defense_label := add_text(_defense_text(p, ordered),
		TooltipText.plain("Defense", DefenseRules.detail(state, p)), UiPalette.TEXT_PRIMARY, row)
	defense_label.name = "DefenseLabel"
	defense_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	link(defense_label, "province_defense")
	if not own or not DefenseRules.contester(state, p).is_empty():
		return  # contested land: a raise would come too late, so no button
	var why := "" if ordered else orders.defend_reason(p.id)
	defend_button = Button.new()
	defend_button.name = "DefendButton"
	defend_button.text = "Ordered" if ordered else "Raise (%d gold)" % DefenseData.COST
	defend_button.focus_mode = Control.FOCUS_NONE
	defend_button.add_theme_font_size_override("font_size", UiPalette.TYPE_BODY)
	defend_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	defend_button.disabled = ordered or not why.is_empty()
	defend_button.tooltip_text = TooltipText.plain("Raise defense", "%s%s" % [
		"Ordered: %d next turn. Cancel it in your orders. " % DefenseRules.next_level(state, p, 1) if ordered else ("" if why.is_empty() else why + " "),
		"One more levy fighter here from next turn, for %d gold, paid with your recruits. %s" % [DefenseData.COST, DefenseRules.detail(state, p)]])
	link_key(defend_button, "province_defense")
	var pid := p.id
	defend_button.pressed.connect(func(): map.queue_defend(pid))
	row.add_child(defend_button)


## "Defense 2 of 4 (Watch) · 3 next turn", or "Defense ? (Watch, out of sight)": short enough for one line beside the button.
func _defense_text(p: Province, ordered: bool) -> String:
	var name := DefenseData.levy_name(p.owner)
	if DefenseRules.is_unknown(state, p):
		return "Defense ? (%s, out of sight)" % name
	var now := DefenseRules.level(state, p)
	var next := DefenseRules.next_level(state, p, 1 if ordered else 0)
	var text := "Defense %d of %d (%s)" % [now, DefenseRules.cap(state, p), name]
	var by := DefenseRules.contester(state, p)
	if not by.is_empty():
		return "%s · contested by %s" % [text, TurnReportText.faction_short(state, by)]
	return text if next == now or p.owner != viewing_faction_id else "%s · %d next turn" % [text, next]


## M3c S-3: "Fort: Keep" (linked to the level's own entry), then the fort section (FortPanel) in a frame: its summary (the walls,
## the recruits a turn and how many are ordered, a construction, a siege that stands) always, the rest when the Fort panel is open.
## UI-FIT (#237): the board's fort chip is not repeated here: beside this line it said the level again, and its walls bar sat over
## the section's bigger one. The plates keep it.
func _add_fort_block(p: Province) -> void:
	var level_key: String = String(SiegeRules.level_data(p.fort_level).id) if p.fort_level > 0 else "fort_levels"
	var text := "Fort: %s" % (SiegeRules.level_name(p.fort_level) if p.fort_level > 0 else "none")
	var fort_label := add_text(text, TooltipText.plain(text, RulesCodex.text(level_key)), UiPalette.TEXT_PRIMARY)
	fort_label.name = "FortLabel"
	CodexLink.attach(fort_label, level_key, map.request_codex)
	if fort_panel == null:
		return
	var frame := PanelContainer.new()
	frame.name = "FortFrame"
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_RAISED
	style.border_color = UiPalette.PANEL_BORDER
	style.border_width_left = 3
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	frame.add_theme_stylebox_override("panel", style)
	frame.add_child(fort_panel)
	add_child(frame)


## M5-2: "Vision: Glimpsed", "Vision: Out of sight (last seen 2 turns ago)": the province's sight level for the
## viewer, with why it is seen or what is remembered of it on hover.
func _add_vision_line(p: Province) -> void:
	var level := FogView.vision_level(state, viewing_faction_id, p.id, map.fog_memory)
	var text := "Vision: %s" % String(FogView.LEVEL_TITLES.get(level, level))
	var seen_turn := int(map.fog_memory.get("provinces", {}).get(p.id, {}).get("seen_turn", -1))
	if level == FogRules.VEILED and seen_turn > 0:
		text += " (last seen %s)" % FogView._ago(state, seen_turn)
	var l := add_text(text, TooltipText.plain(String(FogView.LEVEL_TITLES.get(level, level)),
		"%s %s" % [FogView.province_text(state, viewing_faction_id, p.id, map.fog_memory), RulesCodex.text(String(FogView.LEVEL_CODEX.get(level, "sight")))]),
		UiPalette.TEXT_SECONDARY)
	l.name = "VisionLabel"
	CodexLink.attach(l, String(FogView.LEVEL_CODEX.get(level, "sight")), map.request_codex)


## M5-6: the enchantments on a province (§6.4, §11.2), each with who cast it, what it does and through which turn,
## from the state shown (under fog, the view: only the ones you can see).
func _add_enchantment_lines(p: Province) -> void:
	if not MagicRules.has_magic(state):
		return
	for e in state.enchantments:
		if String(e.province) != p.id or String(e.kind) == "blessing":
			continue
		var what := EnchantmentBadges.effect_text(state, e)  # M5-8: the badge's words
		var who := MagicRules._faction_display(state, String(e.faction))
		var line := add_text("%s (%s), through turn %d" % [MagicRules.spell_name(String(e.ritual)), who, int(e.until_turn)],
			TooltipText.plain(MagicRules.spell_name(String(e.ritual)), "%s %s" % [what, RulesCodex.text(String(e.kind))]),
			UiPalette.GILT)
		line.name = "Enchantment_%s" % String(e.ritual).validate_node_name()
		CodexLink.attach(line, MagicRules.spell_codex(String(e.ritual)), map.request_codex)


## CW-3 (#254, design/CANDLEWAKE.md §3.4): the marks on a province, in MarkRules' words: its stage and what it does, when the
## next one comes and when the dead rise, or a cold wake fading. Public, like owners and terrain; none on unmarked land.
func _add_wake_lines(p: Province) -> void:
	var lines := MarkRules.province_text(state, p.id)
	for i in lines.size():
		var line := add_text(String(lines[i]), TooltipText.plain("The Wake", RulesCodex.text(MarkRules.CODEX)), UiPalette.TEXT_SECONDARY)
		line.name = "Wake_%d" % i
		CodexLink.attach(line, MarkRules.CODEX, map.request_codex)


## 12-22: the dead that lie here (DeadRules), in a game whose rules leave them on the land. Public, like the Wake.
func _add_dead_line(p: Province) -> void:
	var text := DeadRules.province_text(state, p.id, viewing_faction_id)
	if text.is_empty():
		return
	var line := add_text(text, TooltipText.plain("The unburied", RulesCodex.text(DeadRules.CODEX)), UiPalette.GILT)
	line.name = "Dead"
	CodexLink.attach(line, DeadRules.CODEX, map.request_codex)


# --- the armies here ---------------------------------------------------------------------------------

## "Armies here", each a button that selects it (and the card of that army opens), with its portraits.
func _add_armies(p: Province) -> void:
	add_child(HSeparator.new())
	add_heading("Armies here", 20)
	armies_box = VBoxContainer.new()
	armies_box.name = "ArmiesHere"
	armies_box.add_theme_constant_override("separation", 6)
	add_child(armies_box)
	var any := false
	# Players, round 1 (Clans, t13): "≈25 fighters" four times over, one row an army, where the sight is one of 25 in all. One row a sight.
	var sights := {}
	for a in state.armies:
		if a.location == p.id and a.ruler == null and FogView.is_stand_in(a):
			var said := FogView.army_heading(state, a)
			sights[said] = int(sights.get(said, 0)) + 1
	for a in state.armies:
		if a.location != p.id:
			continue
		any = true
		var said := FogView.army_heading(state, a) if a.ruler == null and FogView.is_stand_in(a) else ""
		if said.is_empty():
			_add_army_row(a)
		elif sights.has(said):
			_add_army_row(a, int(sights[said]))
			sights.erase(said)
	if not any and FogView.active(state) and FogView.vision_level(state, viewing_faction_id, p.id, map.fog_memory) in [FogRules.VEILED, FogView.NEVER]:
		var unknown := add_text("None that you know of: you can't see %s now." % p.name, TooltipText.plain("Out of sight",
			FogView.province_text(state, viewing_faction_id, p.id, map.fog_memory)), UiPalette.TEXT_SECONDARY, armies_box)
		unknown.name = "NoArmiesKnown"
		link(unknown, "remembered")
	elif not any:
		var none := add_text("No armies here.", TooltipText.plain("No armies", RulesCodex.text("undefended")), UiPalette.TEXT_SECONDARY, armies_box)
		link(none, "no_armies")


func _add_army_row(a: Army, armies: int = 1) -> void:
	var row := ArmyRow.make(map, a)
	armies_box.add_child(row)
	if armies > 1:
		var more := add_text("in %d armies" % armies, TooltipText.plain("One sight, %d armies" % armies, "You glimpse them together: the number is all their fighters, not each army's."), UiPalette.TEXT_SECONDARY, armies_box)
		more.add_theme_font_size_override("font_size", 14)
