class_name NewGameScreen
extends Control
## New game setup (#8): which seat (Player 1, Player 2) plays which faction, whether a person or the
## computer plays it (#35; the computer at Easy or Normal), and the game seed, random by default.
## Start emits start_requested(config) with
##   {"players": [faction ids in seat order], "seed": int}
## plus, only when the computer plays a seat, "ai": {faction id: "easy" or "normal"} and (#184) "temperaments": each computer
## seat's style, rolled from the seed and the seat (AISeat.temperaments_for) and shown on its faction line, Steady or
## Aggressive, with what it means in the tooltip. A seat not in
## "ai" is human, so a hotseat config is exactly {"players", "seed"} as before. This is what
## GameScreen.start_game(config) takes. Every seat may be the computer: then the game is watch mode.
## While any seat is the computer, the computer's explanation (RulesCodex "computer_opponent") takes the
## place of the hotseat one. Factions come from data/factions.gd through the
## rules model (GameState builds the Faction objects); the hotseat explanation is RulesCodex
## "hotseat". The same faction can't be picked twice and the seed must be a whole number: either
## problem is explained in plain words and disables Start. Never changes rules state.
## Player colours follow the seat (UiPalette.seat_color): Player 1 is Vermilion, Player 2 Cobalt, so the
## faction picked for a seat is shown in that seat's colour and swapping seats swaps the colours.
## MVP defaults: Player 1 is a person and Player 2 the computer at Normal, with rulers on. Hotseat is one
## click away (Player 2's picker to Human), and Quick start skips this screen with the same defaults
## (quick_start_config). A rematch (prefill) keeps the last game's choices instead.
## MVP-2 (#163), the defaults flip: all six system boxes start ticked (SYSTEMS), with the preview labels gone, and every
## box stays a choice: untick one and the game plays without it. Each box shows a line of what it adds (the same one the
## first-game guide uses), a tooltip with the whole of it, and a link to its codex entry; the line beside the "Game systems"
## heading says which systems this game plays with and how the boxes lean on each other. A settings file from before the flip gets one
## extra line, once (defaults_label, GameSettings.defaults_notice_due). Launching with `-- --rulers`, `--paths`, `--sieges`,
## `--magic`, `--fog` or `--independents` still forces that system into any game (GameScreen.starting_state).
## Rulers (M2-5, #33): the "Rulers" box. Ticked, config() adds "rulers": true and Start
## opens the BuildScreen on top of this screen: every human seat picks a ruler and mandates in secret,
## computer seats get a seeded preset, and only then is start_requested emitted, with the config plus
## "builds" ({faction id: build}). Back on the build screen returns here and drops those builds.
## Paths (M4-1, #66): the "Paths" box. Paths need rulers, so ticking it ticks the rulers box too, and clearing the rulers
## box clears it. Ticked, config() adds "paths": true (GameScreen.starting_state then uses GameState.with_paths).
## Forts & sieges (M3c S-1a, #98; design/M3C_SIEGES.md §1.3): the "Forts & sieges" box, independent of Rulers and Paths.
## Ticked, config() adds "sieges": true (GameScreen.starting_state then uses GameState.with_sieges).
## Magic (M5-5, #116; design/M5_MAGIC_FOG.md §1.3): the "Magic" box. Magic needs Paths: ticking it ticks Paths and Rulers,
## and clearing Paths (or Rulers) clears it. Ticked, config() adds "magic": true (GameScreen.starting_state then uses
## GameState.with_magic).
## Fog of war (M5-1, #112; design/M5_MAGIC_FOG.md §1.3): the "Fog of war" box, independent of every other box. Ticked,
## config() adds "fog": true (GameScreen.starting_state then calls GameState.setup_fog on whichever game the other boxes make).
## Independents (IND-1, #142): the "Independents" box, independent of every other box. Ticked, config() adds
## "independents": true (GameScreen.starting_state then calls GameState.setup_independents: a Free Holds garrison in
## every neutral province).
## Layout (MVP-1, #141): it fits the default window (1600x900) and 1280x720. The title sits above, the error
## line and the Start and Back buttons below (always on screen), and the body scrolls between them when it is taller than
## the window leaves room for. The six boxes sit in two columns. tests/test_screens_fit.gd checks it at both sizes.
## Builds its children in code, so it works before it is in the tree (headless tests).
##
## API:
##   config() -> Dictionary          {"players", "seed"}, plus "ai" and "temperaments" (#184) for computer seats and
##                                   "rulers": true while the rulers box is ticked; only meaningful when is_valid()
##   is_valid() -> bool
##   error_text() -> String          every problem in plain words, "" when valid
##   set_seed(value: int)            new_seed(avoid) -> int picks a random one (the "New seed" button),
##                                   never `avoid`
##   swap_seats()                    Player 1 and Player 2 trade factions (the "Swap seats" button); who
##                                   plays each seat, a person or the computer, stays with the seat
##   set_seat_kind(seat, kind) -> bool    "human" or "computer"; seat_kind(seat) -> String
##   set_seat_level(seat, level) -> bool  the computer's level, "easy" or "normal"; seat_level(seat)
##   select_faction(seat, faction_id) -> bool   seat is 1-based; false for an unknown seat or faction
##   set_seats(players) -> bool      every seat at once: faction ids in seat order
##   prefill(last_game)              a rematch of last_game ({"players", "seed", "ai", "rulers", "builds"}):
##                                   the same seating, the same human and computer seats at the same
##                                   levels, the rulers box as it was, each human seat's last build as
##                                   its starting build, and a new seed (the victory screen's New game)
##   set_rulers(on), rulers_on()     the "Rulers" box
##   set_paths(on), paths_on()       the "Paths" box (M4-1); ticking it ticks rulers
##   set_sieges(on), sieges_on()     the "Forts & sieges" box (M3c), on its own
##   set_magic(on), magic_on()       the "Magic" box (M5-5); ticking it ticks paths and rulers
##   set_fog(on), fog_on()           the "Fog of war" box (M5-1), on its own
##   set_independents(on), independents_on()   the "Independents" box (IND-1), on its own
##   set_all_systems(on)             every box at once (cleared: the basic game)
##   systems_ticked() -> Array       the SYSTEMS keys whose box is ticked, in screen order
##   default_systems() -> Dictionary (static) the config keys every system starts with: {"rulers": true, ...}
##   quick_start_config(rng, preview) -> Dictionary   Quick start's config (static): a random faction for the person
##                                   in seat 1, the computer at Normal in seat 2, every system on (default_systems)
##                                   with the balanced preset for the person, and a random seed. CW-0: the factions are
##                                   quick_start_factions(preview, default_systems()): with the preview off, the dice are
##                                   exactly as before. #184: the computer's style is its seat's roll ("temperaments")
##   build_screen                    the BuildScreen Start opens while rulers are on (null until then);
##                                   build_screen_open() -> bool
##   seat_faction(seat) -> String, faction_ids() -> Array[String]
##   start() -> bool                 emits start_requested when valid (the Start button, Enter in the seed);
##                                   with rulers on, opens the build screen instead, which emits it later
##   back()                          emits back_requested (the Back button, Esc)
##   set_preview(on), preview_on()   CW-7 (#258): the "Candlewake (preview)" box, off by default (design/CANDLEWAKE.md §12).
##                                   Ticked, the pickers offer the Candlewake too (FactionData.playable(true)); cleared, a
##                                   seat that played them goes back to the Crown or the Clans. Never saved, like the system
##                                   boxes; a rematch of a Candlewake game ticks it again. config() is unchanged: the
##                                   players name the factions, so a Crown-Clans config is exactly what it was.
##                                   preview_changed(on) tells the title (its banners, Quick start and codex follow it).
##   set_map(id) -> bool, map_id()  Maps: the "Map" picker (MapRegistry, the default the Twin Isle first). config() adds "map" only
##                                   off the default map, so a config on the old map is exactly what it was; the line under it is
##                                   the map's description, and on a map with more capitals than players it names the capital this
##                                   seating leaves free and what that one is (a Free Hold with Independents ticked, empty without).
##                                   A rematch keeps the map; Quick start always plays the default map.
## CW-7: three factions to two seats, no mirrors. Each seat's line names its capital as the game will
## (FactionData.capital_shown): the Candlewake take whichever capital their rival leaves free and call it the Long Vigil,
## and the line and tooltip say which province that is.

signal start_requested(config: Dictionary)
signal back_requested
## MVP-3 (#177): the computer's paragraph links its codex entry (the title screen opens the codex there).
signal codex_requested(key: String)
## CW-7 (#258): the Candlewake's preview box was ticked or cleared.
signal preview_changed(on: bool)

## Seats on the default map (FactionData.SEATS). Three seats (the owner's 12-09 ask): a map with three capitals (Noonfork) shows a
## third seat row (MAX_SEATS), the computer at Normal by default; its "Nobody" leaves that capital free, a game of two as before.
const SEAT_COUNT := 2
const MAX_SEATS := 3
const KINDS := ["human", "computer", "open"]  # the seat kind pickers' items, in order ("open" only on the third seat)
const KIND_NAMES := ["Human", "Computer", "Nobody"]
const LEVELS := ["easy", "normal"]  # AIPlayer.DIFFICULTIES, in the level pickers' order
const DEFAULT_LEVEL := "normal"
const DEFAULT_KINDS := ["human", "computer", "computer"]  # MVP: you against the computer (and a second computer on a map for three)
## Three seats: the line under the seats while a third seat plays (RulesCodex "last_standing", "faction_out" in its tooltip).
const THREE_WAY_LINE := "A game of three: a faction whose capital falls is out of the game, its armies gone and its land left empty for anyone to take, and the others play on. The last one standing wins; if the last two fall in the same turn, it is a draw. No alliances: everyone is everyone's rival."
## The land win (LandWin): a rule of its own for games of three. Whether a new one starts with it ticked: docs/cloud-run-1221.md has the
## numbers, and the choice is the owner's (one word here changes it).
const LAND_WIN_DEFAULT := true
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders (OfficerRules), ticked by default on this branch: the owner asked
## for them. false here is the main line's game.
const OFFICERS_DEFAULT := true
const OFFICERS_LINE := "Hired commanders"
## 12-22 (docs/cloud-run-1222-neutrals.md): the set of neutral holders a new game starts on (a NeutralData.SETS id). "" is the game
## before 12-22. 12-30 (Alex: "go ahead and turn those on"): Landmarks, the guarded and the hidden places, in every new game.
const NEUTRALS_DEFAULT := NeutralData.LANDMARKS
## 12-30 (Alex: everything worked on in the next build "in some capacity"): the harvest the Candlewake play in a new game, the Procession: the dead of
## any battle, raised by standing there a quiet turn. "" is Half-Death's as it was. Why this one: docs/design-notes/candlewake-economy-1230.md.
const HARVEST_DEFAULT := "procession"
## 12-23: caster commanders, unticked until they are benched.
const CASTERS_DEFAULT := false
const ASCENSION_LINE := "The Ascension: hold half the land, or finish your path, and from turn 14 your ruler may begin it at a Noonmark. Stand 6 turns there and you win. On a map of more than 20 provinces: turn 20, 8 turns."
const LAND_WIN_LINE := "Win by land: two thirds of the provinces, held at the end of two turns in a row, also wins"
## CW-7 (#258): the preview box. Its line under the seats while ticked, and its tooltip (design/CANDLEWAKE.md §12, goal).
const PREVIEW_NAME := "Candlewake (preview)"
const PREVIEW_LINE := "The Candlewake are a preview: playable, but their numbers may still change before they ship."
const PREVIEW_SEATS := "Preview: the Candlewake's numbers may still change. Any two of the three factions play, never the same one twice."
const PREVIEW_THREE := "Preview: the Candlewake's numbers may still change. A game of three seats all three factions, each on its own capital."
## Each faction's own rule, for its tooltip, and in a few words for its seat line (only the Candlewake have one yet).
const FACTION_RULE_LINES := {
	"candlewake": "Their own rule, Wick: each army burns at a flame from 0 to 3; a win feeds it, a turn without a battle outside a harbour starves it, and the hotter it burns, the harder its regulars hit.",
}
const FACTION_RULE_SHORT := {
	"candlewake": "Wick: a win feeds each army's flame, and waiting outside a harbour starves it.",
}
## MVP-2 (#163): the six system boxes in screen order, with the config key each adds and its name on the screen. Every one
## starts ticked (default_systems); the grid of two columns fills across in this order.
const SYSTEMS := [
	{"key": "rulers", "name": "Rulers"},
	{"key": "paths", "name": "Paths"},
	{"key": "sieges", "name": "Forts & sieges"},
	{"key": "magic", "name": "Magic"},
	{"key": "fog", "name": "Fog of war"},
	{"key": "independents", "name": "Independents"},
]
## MVP-2: the one line a settings file from before the flip gets, once, beside the title.
const DEFAULTS_NOTICE := "New: every system now starts ticked. Untick any you would rather play without."
## What each system adds, in one line under its box (the first-game guide says the same in FirstGameGuide.SYSTEMS).
const SYSTEM_LINES := {
	"rulers": "A ruler for each side; its power buys mandates.",
	"paths": "Research a path of upgrades; its Oaths lock you in.",
	"sieges": "Forts with walls: recruit at any fort, besiege or storm.",
	"magic": "Spells, mages and rituals, learned by research.",
	"fog": "You see only near your land and your armies.",
	"independents": "Free fighters garrison every neutral province.",
}
## Maps: what a free capital is in this game (the line under the map picker, with Independents ticked and without).
const NEW_LAND_LINE := "A land nobody has seen, made from the seed: every seat gets the same terrain, forts, gold and roads, in a shape of its own. New seed makes another; the same seed always makes the same one."
const FREE_CAPITAL_LINE := "nobody's capital, a Free Holds citadel worth 12 gold a turn to whoever takes it, and taking it wins nothing more."
const FREE_CAPITAL_EMPTY := "nobody's capital, standing empty: 12 gold a turn to whoever marches in first, and taking it wins nothing more."
const MAX_SEED_DIGITS := 18  # any 18-digit number fits in a 64-bit int
const MAX_RANDOM_SEED := 999999999
const BACKGROUND := Color("#14131F")
## MVP-1 (#141): the screen's layout. The panel is as tall as the window leaves room for (SCREEN_MARGIN around it); its
## title, error line and Start and Back buttons are pinned, and the body between them scrolls (body_scroll).
const SCREEN_MARGIN := 20
const PANEL_WIDTH := 960.0
const PANEL_PADDING := 24
const NEGATIVE := UiPalette.NEGATIVE  # design/STYLE_BIBLE.md 1.3 "negative"

var body_scroll: ScrollContainer  # the seats, seed and boxes: scrolls when the window is too small for them
var seat_pickers: Array[OptionButton] = []
var kind_pickers: Array[OptionButton] = []  # Human or Computer, per seat
var level_pickers: Array[OptionButton] = []  # Easy or Normal, per seat; shown for computer seats only
var computer_title: Label  # "Playing against the computer": replaces the hotseat title while a seat is the computer
var computer_head: HBoxContainer  # MVP-3: that title with the link to the codex entry beside it
var computer_link: Button  # "How it plays": opens the codex entry "computer_opponent"
var computer_label: Label  # how the computer plays, in place of the hotseat explanation
var _hotseat_title: Label
var seat_labels: Array[Label] = []
var faction_labels: Array[Label] = []
var hotseat_label: Label
var guided_buttons := {}  # 12-23: guided game (FirstGameData.SCENARIOS) -> its button in the title's row
var rematch_label: Label  # shown after prefill(): why the seats are already set
var seed_edit: LineEdit
var new_seed_button: Button
var swap_button: Button
var seat_boxes: Array[VBoxContainer] = []  # each seat's row and line; the third shows only on a map for three
var officers_toggle: CheckBox  # 12-22: hired commanders (OfficerRules)
## 12-22: which province defense (DefenseRules) the game this screen starts plays: DEFENSE_MODES' id. The picker sits on the
## seed's row (it costs no height: the screen is full at 1600x900, tests/test_screens_fit.gd). It starts as
## DefenseRules.DEFAULT says ("levies" or "off"); set_all_systems(false), the basic game, turns it off.
const DEFENSE_MODES := [
	["off", "Defence: off", "No levies: an empty province is walked into."],
	["levies", "Defence: levies", "Every province you own raises a few levy fighters of its own, up to 2, and you can pay 5 gold a level up to 4. They fight whoever marches in."],
	["strong", "Defence: strong levies", "The same, with tougher levy fighters: a full levy beats a small raid and costs an army real losses."],
	["delay", "Defence: contested", "Levies, and beating one does not take the province at once: it is contested, and falls a turn later if the attacker still stands there alone."],
]
var defense_mode := "levies" if DefenseRules.DEFAULT else "off"
var defense_picker: OptionButton
var casters_toggle: CheckBox  # 12-23: caster commanders; counts only with hired commanders and magic
var ending_picker: OptionButton  # 12-23: "Ending: conquest" or "Ending: the Ascension" (RiteData.ENDINGS)
var land_win_toggle: CheckBox  # the land win (LandWin): shown and asked for only with three seats
var three_way_label: Label  # three seats: how a game of three is won and what happens to a faction that falls
var error_label: Label
var start_button: Button
var back_button: Button
var rulers_toggle: CheckBox  # "Rulers": on by default
var rulers_label: Label  # what the box does, shown while it is ticked
var paths_toggle: CheckBox  # M4-1: "Paths": on by default; needs rulers
var sieges_toggle: CheckBox  # M3c: "Forts & sieges": on by default; independent of rulers and paths
var magic_toggle: CheckBox  # M5-5: "Magic": on by default; needs paths
var fog_toggle: CheckBox  # M5-1: "Fog of war": on by default; works with any game
var independents_toggle: CheckBox  # IND-1: "Independents": on by default; works with any game
var neutrals_picker: OptionButton  # 12-22: the set of neutral holders (NeutralData.SETS), under the Independents box; NEUTRALS_DEFAULT first shown
var preview_toggle: CheckBox  # CW-7: "Candlewake (preview)": off by default; offers the Candlewake to the pickers
var pace_picker: OptionButton  # 12-22: the pace of play (PaceData), Standard by default
var research_picker: OptionButton  # 12-22: "Research: Short" (today's tree) or "Research: Deep" (DeepResearch); Short unless picked
var leaders_picker: OptionButton  # 12-31: "Leaders: as always" or "Leaders: named" (LeaderRules)
var economy_picker: OptionButton  # 12-30: "Economy: same for all" or "Economy: by people" (LivelihoodRules.TRIAL)
var upkeep_picker: OptionButton  # 12-23: "Upkeep: off" or "Upkeep: on" (UpkeepRules.TRIAL); off as UpkeepRules.DEFAULT says
var harvest_picker: OptionButton  # 12-22: the harvest design to try (DeadData), "as it is" by default; shown with the preview box ticked
var preview_label: Label  # CW-7: what the preview means, shown while it is ticked
var map_row: HBoxContainer  # the picked map's drawing and line, once a map other than the default is picked
var map_preview: MapPreview
var map_picker: OptionButton  # Maps: which map the game is on (MapRegistry.ids(), the default first)
var map_label: Label  # Maps: the picked map's line, and the capital this seating leaves free
var systems_label: Label  # MVP-2: which systems this game plays with, and how the boxes lean on each other
var defaults_label: Label  # MVP-2: shown once to a settings file from before the flip: every system starts ticked now
var settings_file := ""  # the settings file the defaults notice reads ("" = GameSettings.default_path); tests set it
var build_screen: BuildScreen = null  # opened by Start while rulers are on; built on first use
var _last_builds := {}  # faction id -> the last game's build of a human seat (rematch)
var _model: GameState
var _factions: Array[Faction] = []  # CW-7: every faction row, the preview ones too (FactionData.create_factions): data only
var _rng := RandomNumberGenerator.new()
var _digits := RegEx.create_from_string("^[0-9]+$")


func _init() -> void:
	name = "NewGameScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_model = GameState.new()
	_factions = FactionData.create_factions(FactionData.ids())
	_rng.randomize()
	_build()
	_fill_pickers(FactionData.LEGACY_PAIR)
	for i in MAX_SEATS:
		kind_pickers[i].select(KINDS.find(DEFAULT_KINDS[i]))
	new_seed()


func _ready() -> void:
	# MVP-2: a settings file from before the flip hears once that every system starts ticked now.
	if GameSettings.defaults_notice_due(settings_file):
		defaults_label.visible = true
		GameSettings.mark_defaults_noticed(settings_file)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		# The build screen sits on top of this one: Esc is its Back (or closes its codex).
		if build_screen_open():
			build_screen.handle_cancel()
			return
		back()


# --- API ------------------------------------------------------------------------------------------

func config() -> Dictionary:
	var out := {"players": _seat_ids(), "seed": _seed_value()}
	var ai := {}
	var ids := _seat_ids()
	for i in ids.size():
		if seat_kind(i + 1) == "computer" and not String(ids[i]).is_empty():
			ai[ids[i]] = seat_level(i + 1)
	if not ai.is_empty():
		out["ai"] = ai
		out["temperaments"] = AISeat.temperaments_for(ids, ai, out.seed)  # #184: each computer's style, from the seed
	if rulers_on():
		out["rulers"] = true
	if paths_on():
		out["paths"] = true
	if sieges_on():
		out["sieges"] = true
	if magic_on():
		out["magic"] = true
	if fog_on():
		out["fog"] = true
	if independents_on():
		out["independents"] = true
		if not neutrals().is_empty():
			out["neutrals"] = neutrals()  # 12-22: only with another set than the game's own, so an old config is what it was
	if paths_on() or sieges_on() or magic_on() or fog_on() or independents_on():
		out["healing"] = MendData.default_rules()  # 12-23: the wounded mend when they rest; the bare M1 and M2 games stay byte for byte what they were
		if upkeep_on():
			out["upkeep"] = UpkeepRules.TRIAL  # 12-23: only when picked, so a config without it is what it was
	if not harvest_rule().is_empty() and ids.has("candlewake"):
		out["harvest"] = harvest_rule()  # 12-22: only with the Candlewake seated and a design picked
	if ending() != RiteData.LAND:
		out["ending"] = ending()  # 12-23: only when picked, so a config without it is what it was
	elif land_win_on():
		out["land_win"] = true
	if casters_on():
		out["casters"] = true  # 12-23
	if leaders_on():
		out["leaders"] = true  # 12-31: only when picked, so a config without it is what it was
	if economy_on():
		out["livelihoods"] = LivelihoodRules.TRIAL  # 12-30: only when on, so a config without it is what it was
	if officers_on():
		out["officers"] = true  # 12-22: only when ticked, so an unticked config is what it always was
		out["led_march"] = true  # 12-30 (Alex): with hired commanders, units march only when led
	if pace() != PaceData.QUICK and pace_matters():
		out["pace"] = pace()  # 12-22: only off Quick, so a config without the key is the game as it was before paces
	if defense_on():
		out["defense"] = true  # 12-22: province defense (DefenseRules)
		if defense_mode == "strong":
			out["defense_strong"] = true
		elif defense_mode == "delay":
			out["defense_delay"] = true
	if deep_research():
		out["deep_research"] = true  # 12-22: Research: Deep (DeepResearch); no key is the game as it was
	if oath_track():
		out["oath_track"] = true  # 12-23: Research: Two tracks (the deep trees, the Oath track paid by deeds)
	if map_id() != MapRegistry.DEFAULT:
		out["map"] = map_id()  # Maps: only off the default map, so an old-map config is what it always was
	return out


## 12-22 (docs/design-notes/tech-trees-1222.md): whether Research: Deep is picked. It needs paths, as the pace's research does.
func deep_research() -> bool:
	return research_picker != null and research_picker.selected >= 1 and not research_picker.disabled


## 12-23: whether Research: Two tracks is picked (it plays the deep trees too).
func oath_track() -> bool:
	return research_picker != null and research_picker.selected == 2 and not research_picker.disabled


func set_deep_research(on: bool, tracks: bool = false) -> void:
	if research_picker != null:
		research_picker.select((2 if tracks else 1) if on else 0)
		_refresh()


## 12-22 (docs/cloud-run-1222-pace.md): the pace picked (a PaceData.PRESETS id).
func pace() -> String:
	return PaceData.DEFAULT if pace_picker == null or pace_picker.selected < 0 else String(PaceData.ORDER[pace_picker.selected])


## Whether the pace changes anything in the game as ticked: it sets research costs (paths) and forts' recruits (sieges). Without
## either the picker is greyed and the config carries no pace.
func pace_matters() -> bool:
	return paths_on() or sieges_on()


## Picks pace `id`; "" or a name that isn't one picks Quick, the pace of every game from before paces.
func set_pace(id: String) -> void:
	pace_picker.select(PaceData.ORDER.find(PaceData.resolve(id)))
	_refresh()


## The pace picker's tooltip: one line a preset.
static func pace_tooltip() -> String:
	return TooltipText.plain("Pace", "\n".join(PaceData.ORDER.map(func(id): return PaceData.line(id))))
## 12-22: the set of neutral holders picked (NeutralData.SETS), "" for the game as it ships.
func neutrals() -> String:
	return "" if neutrals_picker == null or neutrals_picker.selected < 0 else String(NeutralData.SETS[neutrals_picker.selected])


## Picks set `id`; a name that isn't one picks the game as it ships.
func set_neutrals(id: String) -> void:
	neutrals_picker.select(maxi(0, NeutralData.SETS.find(id)))
	_refresh_neutrals()


func _refresh_neutrals() -> void:
	neutrals_picker.disabled = not independents_on()
	var line := String(NeutralData.SET_LINES[neutrals()])
	neutrals_picker.tooltip_text = CodexLink.with_link(TooltipText.plain("Neutrals: %s" % String(NeutralData.SET_NAMES[neutrals()]),
		line), NeutralRules.CODEX)  # the kinds, one by one, are the Codex page's (players, round 2: cut in the middle)


## 12-22: the harvest design picked (a DeadData id), "" for the game as it ships.
func harvest_rule() -> String:
	return "" if harvest_picker == null or harvest_picker.selected <= 0 else String(DeadData.RULES.keys()[harvest_picker.selected - 1])


## Picks harvest design `id`; "" or a name that isn't one picks the game as it ships.
func set_harvest(id: String) -> void:
	harvest_picker.select(DeadData.RULES.keys().find(id) + 1)
	_refresh()


## Maps: picks map `id` (MapRegistry; "" the default). False, changing nothing, for a map that isn't one.
func set_map(id: String) -> bool:
	var want := MapRegistry.resolve(id)
	if not MapRegistry.has(want):
		return false
	var idx := MapRegistry.ids().find(want)
	if idx < 0:  # a new land: its kind in the picker, and the seed it is made from
		idx = MapRegistry.ids().size() + MapGen.offered().find(MapGen.kind_of(want))
		seed_edit.text = str(MapGen.seed_of(want))
	map_picker.select(idx)
	_on_map_picked()
	return true


## Three seats: the seats the picked map offers (FactionData.max_seats: two on the default map, three on Noonfork).
func map_seats() -> int:
	return clampi(FactionData.max_seats(map_id()), SEAT_COUNT, MAX_SEATS)


## How many players this setup seats: the map's seats, less a third seat left to "Nobody".
func seat_count() -> int:
	var n := map_seats()
	if n > SEAT_COUNT and seat_kind(n) == "open":
		n -= 1
	return n


## Three seats: a map with a third seat shows its row; a game of three needs every faction, so the Candlewake's preview box is
## ticked for it (their line says why).
func _on_map_picked() -> void:
	var three := map_seats() > SEAT_COUNT
	if three and not preview_on() and seat_kind(MAX_SEATS) != "open":
		set_preview(true)
	else:
		_fill_pickers(_all_ids())


## True when the picker is on a new land (MapGen), made from the seed box's seed.
func new_land() -> bool:
	return map_picker != null and map_picker.selected >= MapRegistry.ids().size()


## A map for three adds Player 3's rows above the picker: the screen scrolls so the picker and the land's picture stay in sight.
func _keep_map_in_sight() -> void:
	if not is_inside_tree():
		return
	for i in 2:  # the wrapped lines above settle their heights over two frames
		await get_tree().process_frame
	if map_row.visible:
		body_scroll.ensure_control_visible(map_row)


## The picked map's id (MapRegistry); a new land's holds the seed, so another seed is another land.
func map_id() -> String:
	if map_picker == null or map_picker.selected < 0:
		return MapRegistry.DEFAULT
	if new_land():
		var kind := String(map_picker.get_item_metadata(map_picker.selected))  # "2", "3m": seats, then the size
		return MapGen.id_for(kind.left(1).to_int(), _seed_value(), kind.substr(1))
	return String(map_picker.get_item_metadata(map_picker.selected))


func is_valid() -> bool:
	return _problems().is_empty()


func error_text() -> String:
	return "\n".join(_problems())


func set_seed(value: int) -> void:
	seed_edit.text = str(value)
	_refresh()


## Picks a new random seed, never `avoid` (the last game's seed, for a rematch), shows it and returns it.
func new_seed(avoid: int = -1) -> int:
	var value := _rng.randi_range(1, MAX_RANDOM_SEED)
	while value == avoid:
		value = _rng.randi_range(1, MAX_RANDOM_SEED)
	set_seed(value)
	return value


## Seats every player at once: `players` holds faction ids in seat order. Returns false, changing
## nothing, unless there is one known faction per seat.
func set_seats(players: Array) -> bool:
	if map_seats() > SEAT_COUNT and players.size() >= SEAT_COUNT and players.size() <= map_seats():
		# three seats: a game of two on a map for three leaves the third seat to nobody, and a game of three fills it
		var third := kind_pickers[MAX_SEATS - 1]
		if players.size() == SEAT_COUNT:
			third.select(KINDS.find("open"))
		elif seat_kind(MAX_SEATS) == "open":
			third.select(KINDS.find(DEFAULT_KINDS[MAX_SEATS - 1]))
	if players.size() != seat_count():
		return false
	var ids := faction_ids()
	for fid in players:
		if not ids.has(String(fid)):
			return false
	for i in players.size():
		seat_pickers[i].select(ids.find(String(players[i])))
	_refresh()
	return true


## A rematch of `last_game` ({"players", "seed"}, GameScreen.config): the same factions in the same
## seats, and a new random seed so the dice fall differently. An unusable seating is left as it is.
## A game with rulers ("rulers" or "builds") ticks the rulers box again, and each human seat's build
## becomes its starting build on the build screen (a computer seat rolls its preset again from the new
## seed). Builds are public once a game starts, so this shows nobody anything new.
func prefill(last_game: Dictionary) -> void:
	_close_builds()
	var players := Array(last_game.get("players", []))
	var ai: Dictionary = last_game.get("ai", {}) if last_game.get("ai") is Dictionary else {}
	if players.any(func(fid): return FactionData.is_preview(String(fid))):
		set_preview(true)  # CW-7: a rematch of a Candlewake game offers them again
	if last_game.has("players"):  # Maps: a rematch is on the same map (first: the map says how many seats there are)
		set_map(GameScreen.map_of(last_game) if MapRegistry.has(GameScreen.map_of(last_game)) else "")
	rematch_label.visible = set_seats(players)
	if rematch_label.visible:
		for i in players.size():
			var fid := String(players[i])
			set_seat_kind(i + 1, "computer" if ai.has(fid) else "human")
			if ai.has(fid):
				set_seat_level(i + 1, String(ai[fid]))
	var builds: Dictionary = last_game.get("builds", {}) if last_game.get("builds") is Dictionary else {}
	_last_builds = {}
	for fid in builds:
		if not ai.has(String(fid)):
			_last_builds[String(fid)] = builds[fid]
	# MVP-2: a rematch plays the systems the last game had, even a game from before the flip that had none (a launch switch
	# forces its system into every game, so it stays).
	if last_game.get("rulers", false) == true or not builds.is_empty():
		set_rulers(true)
	elif last_game.has("players"):
		set_rulers(_forced("rulers"))  # a game without rulers: a rematch without them
	if last_game.get("paths", false) == true:  # M4-1
		set_paths(true)
	elif last_game.has("players"):
		set_paths(_forced("paths"))
	if last_game.get("sieges", false) == true:  # M3c
		set_sieges(true)
	elif last_game.has("players"):
		set_sieges(_forced("sieges"))
	if last_game.get("magic", false) == true:  # M5-5
		set_magic(true)
	elif last_game.has("players"):
		set_magic(_forced("magic"))
	if last_game.get("fog", false) == true:  # M5-1
		set_fog(true)
	elif last_game.has("players"):
		set_fog(_forced("fog"))
	if last_game.has("players"):  # IND-1
		set_independents(last_game.get("independents", false) == true or _forced("independents"))
	if last_game.has("players"):
		set_economy(not String(last_game.get("livelihoods", "")).is_empty())  # 12-30
		set_leaders(last_game.get("leaders", false) == true or _forced("leaders"))  # 12-31
		set_upkeep(not String(last_game.get("upkeep", "")).is_empty())  # 12-23: a rematch keeps the game's choice
	set_harvest(str(last_game.get("harvest", "" if last_game.get("players", []).has("candlewake") else HARVEST_DEFAULT)))  # 12-22: a rematch plays the same harvest design
	if last_game.has("players"):
		set_deep_research(true if last_game.get("deep_research", false) else false, true if last_game.get("oath_track", false) else false)  # 12-22: a rematch plays the same research
		set_pace(str(last_game.get("pace", "")))  # 12-22: a rematch plays the same pace (a game from before paces: Quick)
	set_neutrals(str(last_game.get("neutrals", NEUTRALS_DEFAULT)) if not last_game.is_empty() else NEUTRALS_DEFAULT)  # 12-22: and the same neutrals
	if Array(last_game.get("players", [])).size() > SEAT_COUNT:  # a rematch of a game of three keeps its rule
		set_land_win(last_game.get("land_win", false) == true)
	if last_game.has("players"):  # 12-23: a rematch ends the same way
		set_ending(str(last_game.get("ending", RiteData.LAND)))
	if last_game.has("players"):  # 12-22: a rematch plays the same province defence
		set_defense_mode(mode_of(last_game))
	if last_game.has("players"):  # 12-22: a rematch keeps the game's choice
		set_officers(last_game.get("officers", false) == true)
		casters_toggle.set_pressed_no_signal(last_game.get("casters", false) == true)
	new_seed(int(last_game.get("seed", -1)))


## Player 1 and Player 2 trade factions; with three seats, every faction moves one seat on (Player 3's to Player 1).
func swap_seats() -> void:
	var n := seat_count()
	var picks := []
	for i in n:
		picks.append(seat_pickers[i].selected)
	if n == SEAT_COUNT:
		picks.reverse()
	else:
		picks.push_front(picks.pop_back())
	for i in n:
		seat_pickers[i].select(picks[i])
	_refresh()


var _picks_shown := []  ## each seat's pick at the last _refresh: what a seat had before the person changed it


## A person picked a faction for seat `i` (0-based) from its list. When another seat in the game had it, the two trade, so there is no
## error to clear by hand (players, round 1: "Why not just swap?").
func _take_faction(i: int) -> void:
	var was := int(_picks_shown[i]) if i < _picks_shown.size() else -1
	if i < seat_count() and was >= 0 and was < seat_pickers[i].item_count:
		for j in seat_count():
			if j != i and seat_pickers[j].selected == seat_pickers[i].selected:
				seat_pickers[j].select(was)
	_refresh()


## Sets the faction of `seat` (1-based). Returns false, changing nothing, for an unknown seat or faction.
func select_faction(seat: int, faction_id: String) -> bool:
	var index := faction_ids().find(faction_id)
	if seat < 1 or seat > map_seats() or index < 0:  # three seats: the third only on a map for three
		return false
	seat_pickers[seat - 1].select(index)
	_refresh()
	return true


## Sets who plays `seat` (1-based): "human" or "computer", or on the third seat "open" (nobody). Returns false, changing nothing,
## otherwise.
func set_seat_kind(seat: int, kind: String) -> bool:
	if seat < 1 or seat > map_seats() or not KINDS.has(kind) or KINDS.find(kind) >= kind_pickers[seat - 1].item_count:
		return false
	kind_pickers[seat - 1].select(KINDS.find(kind))
	_refresh()
	return true


## "human" or "computer" for `seat` (1-based), or "".
func seat_kind(seat: int) -> String:
	if seat < 1 or seat > kind_pickers.size():
		return ""
	return KINDS[maxi(kind_pickers[seat - 1].selected, 0)]


## Sets the computer's level for `seat` (1-based): "easy" or "normal". Returns false, changing nothing,
## otherwise. The level is kept while the seat is human, for when it is switched back to the computer.
func set_seat_level(seat: int, level: String) -> bool:
	if seat < 1 or seat > level_pickers.size() or not LEVELS.has(level):
		return false
	level_pickers[seat - 1].select(LEVELS.find(level))
	_refresh()
	return true


## The computer's level picked for `seat` (1-based), or "".
func seat_level(seat: int) -> String:
	if seat < 1 or seat > level_pickers.size():
		return ""
	return LEVELS[maxi(level_pickers[seat - 1].selected, 0)]


## Faction id picked for `seat` (1-based), or "" (for a seat this setup doesn't seat too).
func seat_faction(seat: int) -> String:
	if seat < 1 or seat > seat_count():
		return ""
	return _seat_ids()[seat - 1]


## Every faction that can be picked, in the order the pickers list them: the Crown and the Clans, and the Candlewake while
## the preview box is ticked (CW-7).
func faction_ids() -> Array[String]:
	var out: Array[String] = []
	for fid in FactionData.playable(preview_on()):
		out.append(String(fid))
	return out


## CW-7 (#258): ticks or clears the "Candlewake (preview)" box. Cleared, a seat that played the Candlewake plays the first
## of the Crown and the Clans the other seat leaves free.
func set_preview(on: bool) -> void:
	var was := preview_on()
	preview_toggle.set_pressed_no_signal(on)
	_fill_pickers(_all_ids())
	if was != on:
		preview_changed.emit(on)


func preview_on() -> bool:
	return preview_toggle != null and preview_toggle.button_pressed


## CW-7: fills every faction picker with faction_ids(), keeping `wanted` (faction ids in seat order) where they are still
## offered; a seat whose faction is gone takes the first offered faction no other seat holds.
func _fill_pickers(wanted: Array) -> void:
	var ids := faction_ids()
	var picks := []
	for i in seat_pickers.size():
		var fid := String(wanted[i]) if i < wanted.size() else ""
		picks.append(fid if ids.has(fid) else "")
	for i in picks.size():
		if String(picks[i]).is_empty():
			for fid in ids:
				if not picks.has(fid):
					picks[i] = fid
					break
	for i in seat_pickers.size():
		var picker := seat_pickers[i]
		picker.clear()
		for fid in ids:
			var f := _faction(fid)
			picker.add_item(f.faction_name)
			var idx := picker.item_count - 1
			picker.set_item_metadata(idx, f.id)
			picker.get_popup().set_item_tooltip(idx, _faction_tooltip(f))
		picker.select(ids.find(String(picks[i])))
	_refresh()


## Emits start_requested(config()) when the setup is valid. Returns whether it did. With rulers on, it
## opens the build screen instead (returning true), and start_requested follows once every human seat
## has locked in a build; with no human seat that is at once.
func start() -> bool:
	_refresh()
	if not is_valid():
		return false
	if rulers_on():
		_open_builds()
		return true
	start_requested.emit(config())
	return true


func back() -> void:
	_close_builds()
	back_requested.emit()


## Ticks or clears the "Rulers" box.
func set_rulers(on: bool) -> void:
	rulers_toggle.set_pressed_no_signal(on)
	_refresh()


func rulers_on() -> bool:
	return rulers_toggle.button_pressed


## Ticks or clears the "Paths" box (M4-1). Paths need rulers: ticking it ticks rulers too.
func set_paths(on: bool) -> void:
	paths_toggle.set_pressed_no_signal(on)
	if on:
		rulers_toggle.set_pressed_no_signal(true)
	_refresh()


func paths_on() -> bool:
	return paths_toggle.button_pressed


## Ticks or clears the "Forts & sieges" box (M3c). It needs neither rulers nor paths.
func set_sieges(on: bool) -> void:
	sieges_toggle.set_pressed_no_signal(on)
	_refresh()


func sieges_on() -> bool:
	return sieges_toggle.button_pressed


## Ticks or clears the "Magic" box (M5-5). Magic needs paths: ticking it ticks paths and rulers too.
func set_magic(on: bool) -> void:
	magic_toggle.set_pressed_no_signal(on)
	if on:
		paths_toggle.set_pressed_no_signal(true)
		rulers_toggle.set_pressed_no_signal(true)
	_refresh()


func magic_on() -> bool:
	return magic_toggle.button_pressed


## Ticks or clears the "Fog of war" box (M5-1). It needs no other box.
func set_fog(on: bool) -> void:
	fog_toggle.set_pressed_no_signal(on)
	_refresh()


func fog_on() -> bool:
	return fog_toggle.button_pressed


## Ticks or clears the "Independents" box (IND-1). It needs no other box.
func set_independents(on: bool) -> void:
	independents_toggle.set_pressed_no_signal(on)
	if neutrals_picker != null:
		_refresh_neutrals()
	_refresh()


func independents_on() -> bool:
	return independents_toggle.button_pressed


## 12-23: picks "Upkeep: on" or "Upkeep: off" (UpkeepRules). It counts in any game with a system beyond the rulers, as mending does.
func set_upkeep(on: bool) -> void:
	upkeep_picker.select(1 if on else 0)
	_refresh()


func upkeep_on() -> bool:
	return upkeep_picker != null and upkeep_picker.selected == 1


func set_economy(on: bool) -> void:
	economy_picker.select(1 if on else 0)
	_refresh()


## 12-30: whether the game pays each people its own way. It needs sieges, which keep how long land has been held.
## 12-31 (LeaderRules): named leaders, each with a signature and two mandates of their own. Needs Rulers.
func set_leaders(on: bool) -> void:
	leaders_picker.select(1 if on else 0)
	_refresh()


func leaders_on() -> bool:
	return leaders_picker != null and leaders_picker.selected == 1 and rulers_on()


func economy_on() -> bool:
	return economy_picker != null and economy_picker.selected == 1 and sieges_on()


static func economy_tooltip() -> String:
	return TooltipText.plain("Economy", "By people: %s Same for all: every people earns by the province. It needs Forts & sieges." % LivelihoodRules.rule_text(LivelihoodRules.TRIAL))


## The upkeep picker's tooltip: the rule, in the numbers it plays.
static func upkeep_tooltip() -> String:
	return TooltipText.plain("Upkeep (on trial)", "Off: armies cost nothing to keep. On: big armies cost gold every turn. %s Soldiers are worth what they cost to recruit. It is only ever taken from the turn's income, and nobody deserts." % UpkeepRules.rule_text(UpkeepRules.TRIAL))


## Ticks or clears "Win by land" (LandWin); it counts only with three seats.
func set_land_win(on: bool) -> void:
	land_win_toggle.set_pressed_no_signal(on)


func set_defense(on: bool) -> void:
	set_defense_mode("levies" if on else "off")


## One of DEFENSE_MODES' ids; anything else is "off".
func set_defense_mode(mode: String) -> void:
	defense_mode = "off"
	for i in DEFENSE_MODES.size():
		if String(DEFENSE_MODES[i][0]) == mode:
			defense_mode = mode
			if defense_picker != null:
				defense_picker.select(i)
	if defense_mode == "off" and defense_picker != null:
		defense_picker.select(0)


## The mode a game config plays (its "defense", "defense_strong" and "defense_delay" keys).
static func mode_of(game_config: Dictionary) -> String:
	if not game_config.get("defense", false):
		return "off"
	if game_config.get("defense_delay", false):
		return "delay"
	return "strong" if game_config.get("defense_strong", false) else "levies"


func defense_on() -> bool:
	return defense_mode != "off"


## 12-23: how the game ends (a RiteData.ENDINGS id); the Ascension needs rulers.
func ending() -> String:
	return RiteData.ENDINGS[ending_picker.selected] if ending_picker != null and rulers_on() and ending_picker.selected >= 0 else RiteData.LAND


func set_ending(id: String) -> void:
	ending_picker.select(maxi(0, RiteData.ENDINGS.find(id)))
	_refresh()


func land_win_on() -> bool:
	return land_win_toggle.button_pressed and seat_count() > SEAT_COUNT


## 12-22: ticks or clears "Hired commanders" (OfficerRules).
func set_officers(on: bool) -> void:
	officers_toggle.set_pressed_no_signal(on)


func officers_on() -> bool:
	return officers_toggle.button_pressed


## 12-23: caster commanders: only with hired commanders and magic both ticked.
func casters_on() -> bool:
	return casters_toggle.button_pressed and officers_on() and magic_on()


## Ticks or clears every system box at once: cleared is the basic game (config() adds no system key).
func set_all_systems(on: bool) -> void:
	for toggle in [rulers_toggle, paths_toggle, sieges_toggle, magic_toggle, fog_toggle, independents_toggle]:
		toggle.set_pressed_no_signal(on)
	officers_toggle.set_pressed_no_signal(on and OFFICERS_DEFAULT)  # 12-22: the basic game has no hired commanders
	set_defense(on and DefenseRules.DEFAULT)  # 12-22: off with the rest is the basic game as it always was
	casters_toggle.set_pressed_no_signal(on and CASTERS_DEFAULT)
	upkeep_picker.select(1 if on and not UpkeepRules.DEFAULT.is_empty() else 0)  # 12-23: the basic game has none
	economy_picker.select(1 if on and not LivelihoodRules.DEFAULT.is_empty() else 0)  # 12-30: the basic game has none
	leaders_picker.select(0)  # 12-31: off unless picked
	_refresh()


## The system keys whose box is ticked now, in screen order (SYSTEMS).
func systems_ticked() -> Array:
	var out := []
	for sys in SYSTEMS:
		if bool(call(String(sys.key) + "_on")):
			out.append(String(sys.key))
	return out


## MVP-2 (#163): what every system starts as, as the config keys it adds: all six on. The boxes start from this, and so
## does Quick start.
static func default_systems() -> Dictionary:
	var out := {}
	for sys in SYSTEMS:
		out[String(sys.key)] = true
	return out


## A `-- --<system>` launch switch forces that system into every game (GameScreen.starting_state), so a rematch keeps it.
static func _forced(key: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + key)


func build_screen_open() -> bool:
	return build_screen != null and build_screen.visible


## Quick start's config: the person in seat 1 plays a random faction against the computer at Normal in
## seat 2, with every system on (default_systems: rulers, paths, forts and sieges, magic, fog of war and independents)
## and a random seed. The person gets their faction's balanced preset and the
## computer the preset its seeded dice pick (BuildScreen.computer_build, the same roll AISeat makes), so
## the game starts at once, without the build screen. #184: the computer plays the style its seat rolls from the seed
## (AISeat.temperaments_for), which draws nothing from `rng`. The same as Start with this screen's defaults.
## CW-0 (#251): `preview` is the Candlewake's preview box (CW-7, #258; design/CANDLEWAKE.md §12). The two factions come from quick_start_factions, so
## with the preview off they are the Crown and the Clans and the dice fall exactly as before; with it on, the Candlewake can
## come up once they play every system Quick start turns on.
## 12-23: Quick start's game with `human` in the person's seat (the farewell card of a guided first game). Any faction, the preview one too.
static func full_game_config(human: String, rng: RandomNumberGenerator = null) -> Dictionary:
	return quick_start_config(rng, FactionData.is_preview(human), human)


static func quick_start_config(rng: RandomNumberGenerator = null, preview: bool = false, chosen: String = "") -> Dictionary:
	var dice := rng
	if dice == null:
		dice = RandomNumberGenerator.new()
		dice.randomize()
	var ids := quick_start_factions(preview, default_systems())
	var human: String = ids[dice.randi_range(0, ids.size() - 1)]
	if ids.has(chosen):
		human = chosen
	var others := ids.filter(func(fid): return fid != human)
	var opponent: String = others[dice.randi_range(0, others.size() - 1)]
	var game_seed := dice.randi_range(1, MAX_RANDOM_SEED)
	var builds := {human: RulerRules.preset_build(RulerRules.balanced_preset(human)),
		opponent: BuildScreen.computer_build(opponent, game_seed, 1)}
	var out := {"players": [human, opponent], "seed": game_seed, "ai": {opponent: DEFAULT_LEVEL}, "builds": builds}
	out["temperaments"] = AISeat.temperaments_for(out.players, out.ai, game_seed)  # #184: no draw from `dice`
	out.merge(default_systems())
	out["healing"] = MendData.default_rules()
	out["pace"] = PaceData.DEFAULT  # 12-22: as Start with this screen's defaults
	out["deep_research"] = true  # 12-30: the trees the screen starts on (Research: Two tracks); Quick start and the farewell card still had the short ones
	out["oath_track"] = true
	if not LivelihoodRules.DEFAULT.is_empty():
		out["livelihoods"] = LivelihoodRules.DEFAULT
	if OFFICERS_DEFAULT:
		out["officers"] = true  # the play branch (12-23): hired commanders, as the new game screen's box starts
		out["led_march"] = true  # 12-30: as the screen gives it
	if DefenseRules.DEFAULT:
		out["defense"] = true  # 12-22: province defense, as the new game screen's box starts
	if not HARVEST_DEFAULT.is_empty() and out.players.has("candlewake"):
		out["harvest"] = HARVEST_DEFAULT
	if not NEUTRALS_DEFAULT.is_empty() and out.get("independents", false) == true:
		out["neutrals"] = NEUTRALS_DEFAULT  # 12-30: the landmarks, as the screen's picker starts
	if not UpkeepRules.DEFAULT.is_empty():
		out["upkeep"] = UpkeepRules.DEFAULT
	return out


## The factions Quick start may seat (CW-0): those a player may pick (FactionData.playable, the preview ones only with
## `preview` on) that can play every system in `systems` (GameState.system_problems), in data order.
static func quick_start_factions(preview: bool, systems: Dictionary) -> Array:
	return FactionData.playable(preview).filter(func(fid): return GameState.system_problems(fid, systems).is_empty())


func _open_builds() -> void:
	PaceData.shown = pace()  # 12-22: the Codex quotes the picked pace's numbers
	RulesCodex.shown_harvest = harvest_rule() if _seat_ids().has("candlewake") else ""  # 12-22: the builds in the design's own words
	RulesCodex.shown_upkeep = UpkeepRules.TRIAL if upkeep_on() else ""
	RulesCodex.shown_livelihoods = LivelihoodRules.TRIAL if economy_on() else ""
	LeaderRules.shown = {}  # 12-31: no game on screen yet
	if build_screen == null:
		build_screen = load(BuildScreen.SCENE).instantiate() as BuildScreen
		build_screen.finished.connect(_on_builds_finished)
		build_screen.back_requested.connect(_on_builds_back)
		add_child(build_screen)
	move_child(build_screen, get_child_count() - 1)
	build_screen.begin(config(), _last_builds)


func _close_builds() -> void:
	if build_screen_open():
		build_screen.back()


## Every human seat locked in: the game starts with the builds.
func _on_builds_finished(game_config: Dictionary) -> void:
	start_requested.emit(game_config)


func _on_builds_back() -> void:
	if is_inside_tree():
		start_button.grab_focus.call_deferred()


# --- checks ---------------------------------------------------------------------------------------

## The faction ids of the seats this setup seats (seat_count), in seat order.
func _seat_ids() -> Array:
	return _all_ids().slice(0, seat_count())


## Every seat row's faction id, the third's too while it is hidden or nobody's.
func _all_ids() -> Array:
	var ids := []
	for p in seat_pickers:
		ids.append(String(p.get_item_metadata(p.selected)) if p.selected >= 0 and p.item_count > 0 else "")
	return ids


func _seed_value() -> int:
	var text := seed_edit.text.strip_edges()
	return text.to_int() if _seed_problem(text).is_empty() else 0


func _seed_problem(text: String) -> String:
	var t := text.strip_edges()
	if t.is_empty():
		return "Enter a seed, or press New seed for a random one."
	if _digits.search(t) == null:
		return "The seed must be a whole number made of digits only, like 482913."
	if t.length() > MAX_SEED_DIGITS:
		return "The seed can have at most %d digits." % MAX_SEED_DIGITS
	return ""


func _problems() -> Array[String]:
	var out: Array[String] = []
	var ids := _seat_ids()
	for i in ids.size():
		if String(ids[i]).is_empty():
			out.append("Pick a faction for Player %d." % (i + 1))
		for j in range(i + 1, ids.size()):
			if not String(ids[i]).is_empty() and ids[i] == ids[j]:
				out.append("Player %d and Player %d both picked %s. Each player needs a different faction." % [
					i + 1, j + 1, _faction(ids[i]).faction_name])
	# CW-7: a faction that can't play a ticked system yet says so (GameState.system_problems), once per faction.
	var flags := config_flags()
	for fid in ids:
		if not String(fid).is_empty() and ids.find(fid) == ids.rfind(fid):
			for msg in GameState.system_problems(String(fid), flags):
				out.append(String(msg))
	var seed_problem := _seed_problem(seed_edit.text)
	if not seed_problem.is_empty():
		out.append(seed_problem)
	return out


## The ticked systems as config keys ({"rulers": true, ...}), only those ticked.
func config_flags() -> Dictionary:
	var out := {}
	for key in systems_ticked():
		out[key] = true
	return out


func _refresh() -> void:
	if paths_toggle != null and paths_on() and not rulers_on():
		paths_toggle.set_pressed_no_signal(false)  # M4-1: paths need rulers
	if magic_toggle != null and magic_on() and not paths_on():
		magic_toggle.set_pressed_no_signal(false)  # M5-5: magic needs paths
	if leaders_picker != null:
		leaders_picker.disabled = not rulers_on()  # 12-31
	if economy_picker != null:
		economy_picker.disabled = not sieges_on()  # 12-30: held land is counted only in a game with sieges
	PaceData.shown = pace()  # 12-22: the Codex opened from here quotes the picked pace's numbers
	if pace_picker != null:
		pace_picker.disabled = not pace_matters()
	if research_picker != null:
		research_picker.disabled = not paths_on()
	_picks_shown = seat_pickers.map(func(p): return p.selected)
	var problems := _problems()
	error_label.text = "\n".join(problems)
	error_label.visible = not problems.is_empty()
	start_button.disabled = not problems.is_empty()
	start_button.tooltip_text = "Start the game with these players and this seed. Player 1 gives orders first." if problems.is_empty() \
		else "You can't start yet:\n%s" % "\n".join(problems)
	var seats := seat_count()
	for i in seat_boxes.size():
		seat_boxes[i].visible = i < map_seats()  # three seats: the third row only on a map for three
	var picked := _all_ids()
	for i in seat_pickers.size():  # 12-22: each faction picker wears its faction's look (the interface that player will play in)
		FactionSkin.wear_preview(seat_pickers[i], String(picked[i]) if i < picked.size() else "")
	if three_way_label != null:
		three_way_label.visible = seats > SEAT_COUNT or ending() == RiteData.ASCENSION
		three_way_label.text = (THREE_WAY_LINE + " " if seats > SEAT_COUNT else "") + ASCENSION_LINE if ending() == RiteData.ASCENSION else THREE_WAY_LINE
		land_win_toggle.visible = seats > SEAT_COUNT and ending() == RiteData.LAND  # 12-23: the Ascension takes its place
	if ending_picker != null:
		ending_picker.disabled = not rulers_on()
	var humans := 0
	for i in seats:
		if seat_kind(i + 1) == "human":
			humans += 1
	var to_builds := rulers_on() and humans > 0
	start_button.text = "Choose builds" if to_builds else "Start"
	if to_builds and problems.is_empty():
		start_button.tooltip_text = "Go on to the build screen: each player picks a ruler and mandates in secret%s, and the game starts once every build is locked in. Player 1 gives orders first." % (
			", passing the computer between them" if humans > 1 else "")
	rulers_label.visible = rulers_on()
	var computers := 0
	for i in kind_pickers.size():
		var is_computer := seat_kind(i + 1) == "computer"
		level_pickers[i].visible = is_computer
		if is_computer and i < seats:
			computers += 1
	computer_label.visible = computers > 0
	computer_title.visible = computers > 0
	computer_head.visible = computers > 0
	# Against the computer, passing the computer around doesn't apply: its explanation takes the place.
	hotseat_label.visible = computers == 0
	_hotseat_title.visible = computers == 0
	if computers == seats:
		computer_label.text = "The computer plays every seat, so you will watch: press Next turn to play each turn. %s" % _computer_short()
	elif computers > 0:
		computer_label.text = _computer_short()
	var ids := _seat_ids()
	for i in seat_pickers.size():
		if i >= ids.size():  # three seats: a third seat left to nobody leaves its capital free
			faction_labels[i].text = "Nobody plays this seat: %s stays free (see the map's line)." % _third_capital_name() if map_seats() > i else ""
			faction_labels[i].tooltip_text = ""
			continue
		var f := _faction(ids[i])
		faction_labels[i].text = "Plays in %s. %s" % [UiPalette.seat_color_name(i), _faction_summary(f, ids)] if f else ""
		var style := ""  # #184: the computer's style, the one config() hands the game for this seed and seat
		if f and seat_kind(i + 1) == "computer":
			style = AIPlayer.choose_temperament(_seed_value(), i)
			faction_labels[i].text += " The computer plays this seat at the %s level." % AISeat.level_name(seat_level(i + 1))
			if economy_on() and ids[i] == LivelihoodRules.RAIDERS:
				style = "aggressive"  # 12-30: as AIPlayer.plan_orders plays them whatever the seat rolled
				faction_labels[i].text += " Its style: %s, as raiders are." % AIPlayer.temperament_name(style)
			else:
				faction_labels[i].text += " Its style, from the seed: %s." % AIPlayer.temperament_name(style)
			if rulers_on():
				faction_labels[i].text += " Its build: one of its three presets, picked at random from the seed."
		elif f and rulers_on():
			faction_labels[i].text += " Picks a ruler and mandates on the build screen."
		faction_labels[i].tooltip_text = _faction_tooltip(f, ids) if f else ""
		if not style.is_empty():
			faction_labels[i].tooltip_text += "\n\n" + TooltipText.wrap_text(AIPlayer.temperament_line(style))
		seat_pickers[i].tooltip_text = "Player %d plays %s.\n\n%s" % [i + 1, f.faction_name, _faction_tooltip(f, ids)] if f \
			else "Pick the faction Player %d plays." % (i + 1)
	if preview_label != null:
		preview_label.visible = preview_on()
		preview_label.text = PREVIEW_SEATS if seats == SEAT_COUNT else PREVIEW_THREE
		harvest_picker.visible = preview_on()
		if not harvest_rule().is_empty():
			preview_label.text += " %s (on trial): %s" % [RulerRules._cap(String(DeadData.row(harvest_rule()).name)), String(DeadData.row(harvest_rule()).short)]
		harvest_picker.tooltip_text = TooltipText.plain("Harvest (on trial)", "How the Candlewake take soldiers from the fallen. As it is: Half-Death raises 1 or 2 after a battle it wins. %s" % " ".join(
			DeadData.RULES.values().map(func(r): return "%s: %s" % [RulerRules._cap(String(r.name)), String(r.short)])))
	if swap_button != null:
		swap_button.text = "Swap seats" if seats == SEAT_COUNT else "Rotate seats"
	_refresh_map_label()
	_refresh_systems_label()


## Maps: the picked map's line under the picker, and, on a map with more capitals than this game has players, which capital this
## seating leaves free and what it is in this game.
func _refresh_map_label() -> void:
	if map_label == null:
		return
	var id := map_id()
	map_row.visible = id != MapRegistry.DEFAULT
	new_seed_button.tooltip_text = "Pick a new random seed%s." % (", which makes another land" if new_land() else "")
	map_label.visible = id != MapRegistry.DEFAULT  # the default map's line is the picker's tooltip: its screen keeps its height
	map_label.text = "%s: %s" % [MapRegistry.display_name(id), MapRegistry.description(id)]
	var tip := "%s\n\n%s" % [MapRegistry.display_name(id), TooltipText.wrap_text(MapRegistry.description(id))]
	var free := free_capitals(id, _seat_ids())
	if not free.is_empty():
		var names: Array[String] = []
		for pid in free:
			names.append(MapRegistry.province_name(id, String(pid)))
		var line := "This game leaves %s free: %s" % [_names_list(names),
			FREE_CAPITAL_LINE if independents_on() else FREE_CAPITAL_EMPTY]
		map_label.text += " " + line
		tip += "\n\n" + TooltipText.wrap_text(line)
	map_label.tooltip_text = tip
	if map_row.visible:
		map_preview.show_map(id, _seat_ids())
	map_picker.tooltip_text = TooltipText.plain("Map", "Which map the game is played on. %s" % MapRegistry.description(id))


## Three seats: the name of the capital a third seat would sit at on the picked map ("" on a map for two).
func _third_capital_name() -> String:
	var caps := MapRegistry.capital_ids(map_id())
	var free := free_capitals(map_id(), _seat_ids())
	var pid := String(free[0]) if not free.is_empty() else (String(caps[MAX_SEATS - 1]) if caps.size() >= MAX_SEATS else "")
	return MapRegistry.province_name(map_id(), pid)


## Maps: the capitals of `on_map` that a game of `players` seats nobody at (MapRegistry.capital_ids minus FactionData.capitals_for).
static func free_capitals(on_map: String, players: Array) -> Array:
	var seated := FactionData.capitals_for(players.filter(func(fid): return not String(fid).is_empty()), on_map).values()
	return MapRegistry.capital_ids(on_map).filter(func(pid): return not seated.has(pid))


## MVP-2: the line under the boxes: which systems this game plays with, and how the boxes lean on each other.
func _refresh_systems_label() -> void:
	if systems_label == null:
		return
	var out: Array[String] = []
	for sys in SYSTEMS:
		if not bool(call(String(sys.key) + "_on")):
			out.append(String(sys.name))
	var head := "All six systems are on."
	if out.size() == SYSTEMS.size():
		head = "Playing the basic game, without any system."
	elif not out.is_empty():
		head = "Playing without %s." % _names_list(out)
	systems_label.text = "%s Paths need Rulers, and Magic needs Paths." % head


## "A", "A and B", "A, B and C".
static func _names_list(names: Array[String]) -> String:
	if names.size() <= 1:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names.back()]


func _faction(fid: String) -> Faction:
	for f in _factions:
		if f.id == fid:
			return f
	return null


func _computer_short() -> String:
	return "Same rules as you, and it never sees your orders. Easy makes more mistakes than Normal."  # MVP-3 (#177): one line


## "Capital Crownkeep, 50 gold to start. Spearmen, Crossbowmen and Knights, led by a Knight Captain." CW-7: the capital as
## this seating names it (`players`, faction ids in seat order): "Capital the Long Vigil, ...", then the
## faction's own rule and the preview line when it has them. Units poured only on marked land (the candlebeasts) are named
## after the rest.
func _faction_summary(f: Faction, players: Array = []) -> String:
	var names := []
	var marked := 0
	for ut in f.unit_types:
		if ut.mark_stage.is_empty():
			names.append(ut.name)
		else:
			marked += 1
	var units: String = ", ".join(names)
	if names.size() > 1:
		units = "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names.back()]
	var text := "Capital %s, %d gold to start. %s" % [_capital_phrase(f.id, players, map_id()), f.gold, units]
	if f.commander_type:
		text += ", led by a %s" % f.commander_type.name
	if marked > 0:
		text += ", with candlebeasts poured in Deep Wake"
	text += "."
	if FACTION_RULE_SHORT.has(f.id):
		text += " " + String(FACTION_RULE_SHORT[f.id])
	return text


## "Crownkeep", or "the Long Vigil" for a faction that names the capital it takes (CW-7). It added "(at Fangridge)", a name that is nowhere in
## the game that follows (players, round 3, Candlewake: "Both at Crownkeep?").
static func _capital_phrase(fid: String, players: Array, on_map: String = "") -> String:
	var shown := FactionData.capital_shown(fid, players if players.has(fid) else [fid], on_map)
	return shown if not shown.is_empty() else "unknown"


## CW-7: how a faction without a capital of its own gets one: "The Candlewake take whichever capital their rival leaves
## free and call it the Long Vigil: Fangridge against the Aurel Crown, Crownkeep against the Thornmane Clans." "" for a
## faction with a capital of its own.
static func free_capital_text(fid: String) -> String:
	var r := FactionData.row(fid)
	if r.is_empty() or not String(r.get("capital", "")).is_empty():
		return ""
	var places: Array[String] = []
	for other in FactionData.ids():
		if other != fid and not String(FactionData.row(other).get("capital", "")).is_empty():
			places.append("%s against the %s" % [FactionData.capital_ground(fid, [other, fid]), String(FactionData.row(other).name)])
	var named := String(r.get("capital_name", ""))
	return "The %s take whichever capital their rival leaves free%s: %s." % [String(r.name),
		" and call it %s" % named if not named.is_empty() else "", _names_list(places)]


## CW-7: `players` (faction ids in seat order) names the capital as that seating does; without them, a faction that takes
## the free capital says how (free_capital_text).
func _faction_tooltip(f: Faction, players: Array = []) -> String:
	var lines := PackedStringArray()
	lines.append(f.faction_name + (" (preview)" if FactionData.is_preview(f.id) else ""))
	if FactionData.is_preview(f.id):
		lines.append(TooltipText.wrap_text(PREVIEW_LINE))
	if FACTION_RULE_LINES.has(f.id):
		lines.append(TooltipText.wrap_text(String(FACTION_RULE_LINES[f.id])))
	lines.append(TooltipText.wrap_text("Starting gold %d: %s" % [f.gold, Faction.describe("gold")]))
	var free := free_capital_text(f.id) if map_id() == MapRegistry.DEFAULT else ""
	if players.has(f.id):
		lines.append(TooltipText.wrap_text("Capital %s: %s%s" % [_capital_phrase(f.id, players, map_id()), Province.describe("capital"),
			" " + free if not free.is_empty() else ""]))
	elif not free.is_empty():
		lines.append(TooltipText.wrap_text("Capital: %s %s" % [free, Province.describe("capital")]))
	else:
		lines.append(TooltipText.wrap_text("Capital %s: %s" % [_capital_phrase(f.id, []), Province.describe("capital")]))
	lines.append("")
	var types: Array = f.unit_types.duplicate()
	if f.commander_type:
		types.append(f.commander_type)
	for ut in types:
		lines.append(TooltipText.wrap_text("%s%s: %d hit points, attack %d, defense %d, morale %d, costs %d gold. %s: %s." % [
			ut.name, " (commander)" if ut.is_commander else "", ut.hp, ut.attack, ut.defense, ut.morale, ut.cost,
			ut.trait_id, AutoBattleResolver.TRAIT_SHORT.get(ut.trait_id, ut.get_trait_desc())]))
	return "\n".join(lines)


func _on_seed_submitted(_text: String) -> void:
	start()


# --- nodes ----------------------------------------------------------------------------------------

func _build() -> void:
	var background := ColorRect.new()
	background.name = "Background"
	background.color = BACKGROUND
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# MVP-1 (#141): the panel is as tall as the window leaves room for. The title is pinned above and Start and Back
	# below (so Start is always on screen), and the body between them scrolls when it does not fit: at 1600x900 the
	# default game fits as it stands, at 1280x720 the toggles scroll.
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SCREEN_MARGIN)
	add_child(margin)
	var centered := HBoxContainer.new()
	centered.name = "Centered"
	centered.alignment = BoxContainer.ALIGNMENT_CENTER
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(centered)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL_BG
	style.border_color = UiPalette.PANEL_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(PANEL_PADDING)
	panel.add_theme_stylebox_override("panel", style)
	centered.add_child(panel)

	var frame := VBoxContainer.new()
	frame.name = "Box"
	frame.add_theme_constant_override("separation", 10)
	panel.add_child(frame)

	# The title row also holds the one-time note to a settings file from before the flip, so it costs no height.
	var title_row := HBoxContainer.new()
	title_row.name = "TitleRow"
	title_row.add_theme_constant_override("separation", 24)
	frame.add_child(title_row)
	title_row.add_child(_label("TitleLabel", "New game", 40, UiPalette.GILT))
	defaults_label = _label("DefaultsLabel", DEFAULTS_NOTICE, 17, UiPalette.GILT)
	defaults_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	defaults_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defaults_label.size_flags_vertical = Control.SIZE_SHRINK_END
	defaults_label.visible = false
	title_row.add_child(defaults_label)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(space)
	for id in FirstGameData.SCENARIOS:  # 12-23: the guided first games, one click each, in the title's row, which had the room
		var row: Dictionary = FirstGameData.SCENARIOS[id]
		var b := Button.new()
		b.name = "Guided_%s" % String(id)
		b.text = String(row.title)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", UiPalette.GILT)
		b.tooltip_text = TooltipText.plain(String(row.title), String(row.tip))
		var scenario := String(id)
		b.pressed.connect(func(): start_requested.emit(FirstGameSetup.config(scenario)))
		title_row.add_child(b)
		guided_buttons[scenario] = b
	rematch_label = _label("RematchLabel", "Rematch: the same players in the same seats as the last game, with a new seed. Change anything you like.", 17, UiPalette.GILT)
	rematch_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rematch_label.visible = false
	frame.add_child(rematch_label)
	body_scroll = ScrollContainer.new()
	body_scroll.name = "Scroll"
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(body_scroll)
	var box := VBoxContainer.new()
	box.name = "Body"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	body_scroll.add_child(box)

	var hotseat := RulesCodex.entry("hotseat")
	_hotseat_title = _label("HotseatTitle", String(hotseat.get("title", "")), 20, UiPalette.TEXT_PRIMARY)
	box.add_child(_hotseat_title)
	hotseat_label = _label("HotseatLabel", String(hotseat.get("text", "")), 16, UiPalette.TEXT_SECONDARY)
	hotseat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip(hotseat_label, TooltipText.plain(String(RulesCodex.entry("handoff").get("title", "")), RulesCodex.text("handoff")))
	box.add_child(hotseat_label)
	var computer_entry := RulesCodex.entry("computer_opponent")
	computer_head = HBoxContainer.new()
	computer_head.name = "ComputerHead"
	computer_head.add_theme_constant_override("separation", 16)
	computer_head.visible = false
	box.add_child(computer_head)
	computer_title = _label("ComputerTitle", String(computer_entry.get("title", "")), 20, UiPalette.TEXT_PRIMARY)
	computer_title.visible = false
	computer_head.add_child(computer_title)
	computer_link = Button.new()
	computer_link.name = "ComputerCodexLink"
	computer_link.text = "How it plays, in the codex"
	computer_link.flat = true
	computer_link.focus_mode = Control.FOCUS_NONE
	computer_link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	computer_link.add_theme_font_size_override("font_size", 16)
	computer_link.add_theme_color_override("font_color", UiPalette.LINK)
	computer_link.add_theme_color_override("font_hover_color", UiPalette.GILT)
	computer_link.tooltip_text = TooltipText.plain(String(computer_entry.get("title", "")), "The whole of it: what the computer sees, how Easy and Normal differ, and what it does with fog of war and magic. Opens the codex.")
	computer_link.pressed.connect(func(): codex_requested.emit("computer_opponent"))
	computer_head.add_child(computer_link)
	computer_label = _label("ComputerLabel", "", 16, UiPalette.TEXT_SECONDARY)
	computer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	computer_label.visible = false
	_tooltip(computer_label, CodexLink.with_link(TooltipText.plain(String(computer_entry.get("title", "")),
		RulesCodex.text("computer_opponent")), "computer_opponent"))
	CodexLink.attach(computer_label, "computer_opponent", codex_requested.emit)  # right-click or F1 works here too
	box.add_child(computer_label)

	var seats_head := HBoxContainer.new()
	seats_head.name = "SeatsHead"
	box.add_child(seats_head)
	var seats_heading := _label("SeatsHeading", "Who plays which faction", 24, UiPalette.GILT)
	seats_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seats_head.add_child(seats_heading)
	for i in MAX_SEATS:
		var seat_box := VBoxContainer.new()
		seat_box.name = "Seat%d" % (i + 1)
		seat_box.add_theme_constant_override("separation", 4)
		seat_box.visible = i < SEAT_COUNT  # three seats: the third shows on a map for three (_refresh)
		box.add_child(seat_box)
		seat_boxes.append(seat_box)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		seat_box.add_child(row)
		row.add_child(VictoryScreen.seat_emblem(i))
		var seat_label := _label("SeatLabel", "Player %d" % (i + 1), 24, UiPalette.seat_color(i).lightened(0.3))
		seat_label.custom_minimum_size = Vector2(130, 0)
		_tooltip(seat_label, TooltipText.plain("Player %d" % (i + 1), "%s Player %d plays in %s on the map, in battle reports and on the victory screen. Colours belong to the seat, so swapping seats swaps the colours too." % [
			RulesCodex.text("hotseat"), i + 1, UiPalette.seat_color_name(i)]))
		row.add_child(seat_label)
		seat_labels.append(seat_label)
		var picker := OptionButton.new()
		picker.name = "FactionPicker"
		picker.custom_minimum_size = Vector2(320, 44)
		picker.add_theme_font_size_override("font_size", 22)
		picker.item_selected.connect(func(_index: int): _take_faction(i))
		# The picked faction reads in the seat's colour, the colour it will have in the game.
		for state_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			picker.add_theme_color_override(state_name, UiPalette.seat_color(i).lightened(0.3))
		row.add_child(picker)
		seat_pickers.append(picker)
		row.add_child(_kind_picker(i))
		row.add_child(_level_picker(i))
		var summary := _label("FactionSummary", "", 16, UiPalette.TEXT_SECONDARY)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.mouse_filter = Control.MOUSE_FILTER_PASS
		seat_box.add_child(summary)
		faction_labels.append(summary)

	# CW-7 (#258): the Candlewake's preview box sits on the seats' heading (it costs no height); its line shows under the
	# seats while it is ticked.
	preview_toggle = CheckBox.new()
	preview_toggle.name = "PreviewToggle"
	preview_toggle.text = PREVIEW_NAME
	preview_toggle.add_theme_font_size_override("font_size", 18)
	preview_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain(PREVIEW_NAME, preview_tooltip()), "wick")
	preview_toggle.set_pressed_no_signal(false)
	preview_toggle.toggled.connect(func(on: bool): set_preview(on))
	seats_head.add_child(preview_toggle)
	CodexLink.attach(preview_toggle, "wick", codex_requested.emit)
	# 12-22 (docs/cloud-run-1222-harvest.md): which harvest design the Candlewake play, beside their preview box while it is ticked
	harvest_picker = OptionButton.new()
	harvest_picker.name = "HarvestPicker"
	harvest_picker.add_theme_font_size_override("font_size", 16)
	harvest_picker.add_item("Harvest: as it is")
	for id in DeadData.RULES:
		harvest_picker.add_item("Harvest: %s" % String(DeadData.RULES[id].name))
	harvest_picker.select(DeadData.RULES.keys().find(HARVEST_DEFAULT) + 1)
	harvest_picker.item_selected.connect(func(_i): _refresh())
	harvest_picker.visible = false
	seats_head.add_child(harvest_picker)
	# 12-22 (docs/cloud-run-1222-commanders.md): hired commanders; the box sits at the end of the seed's row (below), so the screen grows no taller
	officers_toggle = CheckBox.new()  # 12-22
	officers_toggle.name = "OfficersToggle"
	officers_toggle.text = OFFICERS_LINE
	officers_toggle.add_theme_font_size_override("font_size", 16)
	officers_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Hired commanders", RulesCodex.text(OfficerRules.CODEX)), OfficerRules.CODEX)
	officers_toggle.set_pressed_no_signal(OFFICERS_DEFAULT)
	CodexLink.attach(officers_toggle, OfficerRules.CODEX, codex_requested.emit)
	preview_label = _label("PreviewLabel", PREVIEW_SEATS, 16, UiPalette.GILT)
	preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip(preview_label, preview_toggle.tooltip_text)
	preview_label.visible = false
	box.add_child(preview_label)
	three_way_label = _label("ThreeWayLabel", THREE_WAY_LINE, 16, UiPalette.GILT)
	three_way_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip(three_way_label, CodexLink.with_link(TooltipText.plain(String(RulesCodex.entry("last_standing").get("title", "")),
		"%s\n\n%s" % [RulesCodex.text("last_standing"), RulesCodex.text("faction_out")]), "last_standing"))
	CodexLink.attach(three_way_label, "last_standing", codex_requested.emit)
	three_way_label.visible = false
	box.add_child(three_way_label)
	land_win_toggle = CheckBox.new()
	land_win_toggle.name = "LandWinToggle"
	land_win_toggle.text = LAND_WIN_LINE
	land_win_toggle.add_theme_font_size_override("font_size", 16)
	land_win_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Win by land", RulesCodex.text(LandWin.CODEX)), LandWin.CODEX)
	land_win_toggle.set_pressed_no_signal(LAND_WIN_DEFAULT)
	land_win_toggle.visible = false
	box.add_child(land_win_toggle)
	CodexLink.attach(land_win_toggle, LandWin.CODEX, codex_requested.emit)

	swap_button = Button.new()
	swap_button.name = "SwapButton"
	swap_button.text = "Swap seats"
	swap_button.custom_minimum_size = Vector2(170, 38)
	swap_button.add_theme_font_size_override("font_size", 18)
	swap_button.tooltip_text = TooltipText.plain("Swap seats", "Player 1 and Player 2 trade factions; each seat keeps its colour and its player. With three players, every faction moves one seat on.")
	swap_button.pressed.connect(swap_seats)
	seats_head.add_child(swap_button)

	var seed_row := HBoxContainer.new()
	seed_row.name = "SeedRow"
	seed_row.add_theme_constant_override("separation", 12)
	box.add_child(seed_row)
	var seed_heading := _label("SeedHeading", "Seed", 24, UiPalette.GILT)
	seed_heading.custom_minimum_size = Vector2(150, 0)
	seed_row.add_child(seed_heading)
	seed_edit = LineEdit.new()
	seed_edit.name = "SeedEdit"
	seed_edit.custom_minimum_size = Vector2(220, 44)
	seed_edit.add_theme_font_size_override("font_size", 22)
	seed_edit.placeholder_text = "A whole number"
	seed_edit.max_length = MAX_SEED_DIGITS + 4
	seed_edit.tooltip_text = TooltipText.plain("Seed", "The seed decides every random roll in the game, such as hits in battle. The same seed, factions and orders always play out exactly the same way, so a game can be replayed or shared. It starts random; type your own to replay a game.")
	seed_edit.text_changed.connect(func(_text: String): _refresh())
	seed_edit.text_submitted.connect(_on_seed_submitted)
	seed_row.add_child(seed_edit)
	new_seed_button = Button.new()
	new_seed_button.name = "NewSeedButton"
	new_seed_button.text = "New seed"
	new_seed_button.custom_minimum_size = Vector2(160, 44)
	new_seed_button.add_theme_font_size_override("font_size", 20)
	new_seed_button.tooltip_text = "Pick a new random seed."
	new_seed_button.pressed.connect(new_seed)
	seed_row.add_child(new_seed_button)
	defense_picker = OptionButton.new()  # 12-22 (docs/cloud-run-1222-provdef.md): which province defence to try
	defense_picker.name = "DefensePicker"
	defense_picker.add_theme_font_size_override("font_size", 16)
	for row in DEFENSE_MODES:
		defense_picker.add_item(String(row[1]))
		defense_picker.get_popup().set_item_tooltip(defense_picker.item_count - 1, TooltipText.wrap_text(String(row[2])))
	defense_picker.tooltip_text = CodexLink.with_link(TooltipText.plain("Province defence", RulesCodex.text("province_defense")), "province_defense")
	defense_picker.item_selected.connect(func(i: int): set_defense_mode(String(DEFENSE_MODES[i][0])))
	CodexLink.attach(defense_picker, "province_defense", codex_requested.emit)
	set_defense_mode(defense_mode)

	# 12-22 (docs/cloud-run-1222-pace.md): the pace of play, on the seed's row, which has the room at 1280x720 (it costs no height); a line a preset in its tooltip
	pace_picker = OptionButton.new()
	pace_picker.name = "PacePicker"
	pace_picker.add_theme_font_size_override("font_size", 16)
	for id in PaceData.ORDER:
		pace_picker.add_item("Pace: %s" % PaceData.pace_name(id))
	pace_picker.select(PaceData.ORDER.find(PaceData.DEFAULT))
	pace_picker.tooltip_text = CodexLink.with_link(pace_tooltip(), "pace")
	CodexLink.attach(pace_picker, "pace", codex_requested.emit)
	pace_picker.item_selected.connect(func(_i): _refresh())
	# 12-22 (docs/design-notes/tech-trees-1222.md): the research tree, beside the pace. Today's unless Deep is picked.
	research_picker = OptionButton.new()
	research_picker.name = "ResearchPicker"
	research_picker.add_theme_font_size_override("font_size", 14)
	research_picker.add_item("Research: Short")  # the row has no room for more at 1280x720 (tests/test_screens_fit.gd)
	research_picker.add_item("Research: Deep")
	research_picker.add_item("Research: Tracks")
	research_picker.fit_to_longest_item = false  # the row has no room for the longest item at 1280x720; the button is as wide as its pick
	research_picker.select(2)  # 12-30 (Alex, after his first evening with it): the new trees are the game; Short is the tree before them
	research_picker.tooltip_text = CodexLink.with_link("Two tracks: 28 steps a faction, four roads and one Oath. Spells come with the roads. The Oath, the Becoming and the Height are paid by deeds, the rest by research.\nDeep: the same trees, with everything paid by research.\nShort: the small tree from before, with its own Magic tab.\nOn a land of more than 18 provinces, the first two cost more in proportion: half again on 27.", "oath_track")
	CodexLink.attach(research_picker, "oath_track", codex_requested.emit)
	research_picker.item_selected.connect(func(_i): _refresh())
	seed_row.add_child(research_picker)  # 12-22/23: on the seed's row, where the pace picker was (the Rules row is full at 1280x720)
	pace_picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seed_row.add_child(pace_picker)  # the play branch: the two pickers that set how long research takes sit together; the Rules row keeps commanders, casters, defence and upkeep

	# Maps: the map picker sits on the seed's row (the default game's screen must fit 1600x900 without scrolling, MVP-1); the
	# picked map's line shows under the row once a map other than the default is picked
	var map_heading := _label("MapHeading", "Map", 24, UiPalette.GILT)
	map_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	seed_row.add_child(map_heading)
	map_picker = OptionButton.new()
	map_picker.name = "MapPicker"
	map_picker.custom_minimum_size = Vector2(240, 44)
	map_picker.add_theme_font_size_override("font_size", 22)
	for id in MapRegistry.ids():
		map_picker.add_item(MapRegistry.display_name(id))
		map_picker.set_item_metadata(map_picker.item_count - 1, id)
		map_picker.get_popup().set_item_tooltip(map_picker.item_count - 1, TooltipText.wrap_text(MapRegistry.description(id)))
	for kind in MapGen.offered():  # M6: a land made from the seed; 12-23: small (as always), medium or large
		map_picker.add_item(MapGen.kind_name(kind))
		map_picker.set_item_metadata(map_picker.item_count - 1, kind)
		map_picker.get_popup().set_item_tooltip(map_picker.item_count - 1, TooltipText.wrap_text("%s provinces. %s" % [MapGen.kind_provinces(kind), NEW_LAND_LINE]))
	map_picker.select(0)
	map_picker.item_selected.connect(func(_index: int):
		_on_map_picked()
		_keep_map_in_sight())
	seed_row.add_child(map_picker)
	casters_toggle = CheckBox.new()  # 12-23
	casters_toggle.name = "CastersToggle"
	casters_toggle.text = "Casters"
	casters_toggle.add_theme_font_size_override("font_size", 16)
	casters_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Caster commanders", RulesCodex.text("caster_commanders")), "caster_commanders")
	casters_toggle.set_pressed_no_signal(CASTERS_DEFAULT)
	CodexLink.attach(casters_toggle, "caster_commanders", codex_requested.emit)
	map_label = _label("MapLabel", "", 16, UiPalette.TEXT_SECONDARY)
	map_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_label.mouse_filter = Control.MOUSE_FILTER_PASS
	map_label.visible = false
	map_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_row = HBoxContainer.new()
	map_row.name = "MapRow"
	map_row.visible = false
	map_row.add_theme_constant_override("separation", 16)
	box.add_child(map_row)
	map_preview = MapPreview.new()
	map_preview.name = "MapPreview"
	map_preview.custom_minimum_size = Vector2(220, 150)
	map_preview.tooltip_text = TooltipText.plain("The land", "Round marks are capitals, in the colors of the players who start there (gray: nobody). Squares are forts. Lines are the roads armies can march. Light green is plains, dark green forest, brown hills.")
	map_row.add_child(map_preview)
	map_row.add_child(map_label)

	# The six boxes in two columns, each with a line of what it adds. Their heading carries a line of which of them this game
	# plays with and how they lean on each other (both link the codex's "Game systems"); what the Rulers box leads to has a
	# line of its own below them.
	var systems_row := HBoxContainer.new()
	systems_row.name = "SystemsRow"
	systems_row.add_theme_constant_override("separation", 16)
	box.add_child(systems_row)
	var systems_tip := CodexLink.with_link(TooltipText.plain("Game systems", RulesCodex.text("game_systems")), "game_systems")
	var systems_heading := _label("SystemsHeading", "Game systems", 24, UiPalette.GILT)
	systems_heading.tooltip_text = systems_tip
	systems_heading.mouse_filter = Control.MOUSE_FILTER_PASS
	systems_row.add_child(systems_heading)
	systems_label = _label("SystemsLabel", "", 16, UiPalette.TEXT_SECONDARY)
	systems_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	systems_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	systems_label.size_flags_vertical = Control.SIZE_SHRINK_END
	systems_label.tooltip_text = systems_tip
	systems_label.mouse_filter = Control.MOUSE_FILTER_PASS
	systems_row.add_child(systems_label)
	var grid := GridContainer.new()
	grid.name = "Toggles"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	rulers_toggle = CheckBox.new()
	rulers_toggle.name = "RulersToggle"
	rulers_toggle.text = "Rulers"
	rulers_toggle.add_theme_font_size_override("font_size", 20)
	rulers_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Rulers",
		"Before the game each player picks a ruler and how much of its power to keep, and spends the rest on mandates for the whole nation. Untick it for the simpler game without rulers. Paths and Magic need Rulers, so unticking it unticks them too. %s" % RulesCodex.text("build_screen")), "build_screen")
	rulers_toggle.set_pressed_no_signal(true)
	rulers_toggle.toggled.connect(func(_on: bool): _refresh())
	_add_system(grid, rulers_toggle, "rulers")
	leaders_picker = OptionButton.new()  # 12-31: at the right end of the box it needs, as the economy's picker is
	leaders_picker.name = "LeadersPicker"
	leaders_picker.add_theme_font_size_override("font_size", 14)
	leaders_picker.add_item("Leaders: as always")
	leaders_picker.add_item("Leaders: named")
	leaders_picker.select(0)
	leaders_picker.tooltip_text = CodexLink.with_link(TooltipText.plain("Leaders", "Named: each of the six leaders plays differently. A leader has a signature, a rule that works only while that leader lives, and two mandates nobody else can take. The leader cards on the next screen say each one. As always: the leaders and mandates of every game before. It needs Rulers."), LeaderData.CODEX)
	leaders_picker.item_selected.connect(func(_i): _refresh())
	rulers_toggle.add_child(leaders_picker)
	leaders_picker.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	leaders_picker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	leaders_picker.grow_vertical = Control.GROW_DIRECTION_BOTH
	CodexLink.attach(leaders_picker, LeaderData.CODEX, codex_requested.emit)
	_build_paths_row(grid)
	_build_sieges_row(grid)
	_build_magic_row(grid)
	_build_fog_row(grid)
	_build_independents_row(grid)
	rulers_label = _label("RulersLabel", "Each player picks a ruler and mandates on the next screen, in secret.", 16, UiPalette.TEXT_SECONDARY)
	rulers_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip(rulers_label, CodexLink.with_link(TooltipText.plain(String(RulesCodex.entry("build").get("title", "")), RulesCodex.text("build")), "build"))
	rulers_label.visible = false
	box.add_child(rulers_label)

	error_label = _label("ErrorLabel", "", 19, NEGATIVE)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	_tooltip(error_label, "Start stays off until this is fixed.")
	frame.add_child(error_label)  # pinned with the buttons, so why Start is off is always on screen

	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 20)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	frame.add_child(buttons)
	# 12-23 (the play branch): the three rules a game can be started with besides the six boxes sit together here, on the pinned
	# row beside Back and Start, which had the room. The pace lane and the commanders lane had each put theirs at an end of the
	# seed's row; together they crowded it and pushed the panel off a 1280 window, and a row of their own in the body made the
	# default screen scroll at 1600x900 (tests/test_screens_fit.gd).
	# The group has a box of its own with a tighter gap than the buttons': with the Casters box and the defence picker the row was
	# 70 px wider than a 1280 window (tests/test_screens_fit.gd).
	var rules_box := HBoxContainer.new()
	rules_box.name = "Rules"
	rules_box.add_theme_constant_override("separation", 10)
	buttons.add_child(rules_box)
	var rules_heading := _label("RulesHeading", "Rules", 20, UiPalette.GILT)
	rules_box.add_child(rules_heading)
	rules_box.add_child(officers_toggle)  # 12-22
	rules_box.add_child(casters_toggle)  # 12-23: the commanders lane's box, beside the rule it belongs to
	defense_picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	defense_picker.fit_to_longest_item = false  # 12-23: as wide as its shortest entry (a longer one is cut, whole in the list and on hover): the ending's picker needs the room at 1280
	defense_picker.clip_text = true
	defense_picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	defense_picker.custom_minimum_size = Vector2(124, 0)
	rules_box.add_child(defense_picker)  # the provdef lane's picker (off, levies, strong levies, contested), moved here from the seed's row
	var rules_gap := Control.new()
	rules_gap.name = "RulesGap"
	rules_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(rules_gap)
	back_button = Button.new()
	back_button.name = "BackButton"
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(120, 56)
	back_button.add_theme_font_size_override("font_size", 22)
	back_button.tooltip_text = "Go back without starting a game (Esc)."
	back_button.pressed.connect(back)
	buttons.add_child(back_button)
	upkeep_picker = OptionButton.new()  # 12-23 (docs/cloud-run-1222-harvest.md): the row has the room, and costs the screen no height
	upkeep_picker.name = "UpkeepPicker"
	upkeep_picker.add_theme_font_size_override("font_size", 16)
	upkeep_picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	upkeep_picker.add_item("Upkeep: off")
	upkeep_picker.add_item("Upkeep: on")
	upkeep_picker.select(0 if UpkeepRules.DEFAULT.is_empty() else 1)
	upkeep_picker.tooltip_text = CodexLink.with_link(upkeep_tooltip(), UpkeepRules.CODEX)
	upkeep_picker.item_selected.connect(func(_i): _refresh())
	CodexLink.attach(upkeep_picker, UpkeepRules.CODEX, codex_requested.emit)
	rules_box.add_child(upkeep_picker)  # the play branch: with the other rules
	ending_picker = OptionButton.new()  # 12-23 (docs/cloud-run-1223-ending.md)
	ending_picker.name = "EndingPicker"
	ending_picker.add_theme_font_size_override("font_size", 16)
	ending_picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for id in RiteData.ENDINGS:
		ending_picker.add_item(String(RiteData.ENDING_NAMES[id]))
		ending_picker.get_popup().set_item_tooltip(ending_picker.item_count - 1, TooltipText.wrap_text(String(RiteData.ENDING_HELP[id])))
	ending_picker.select(RiteData.ENDINGS.find(RiteData.DEFAULT))
	var rite := String(RiteData.ENDING_HELP[RiteData.ASCENSION])
	ending_picker.tooltip_text = CodexLink.with_link(TooltipText.plain("How the game ends",
		"Conquest: take your rival's capital. In a game of three, be the last one standing or hold two thirds of the land. Ascension (needs Rulers): %s%s" % [
			rite.left(1).to_lower(), rite.substr(1)]), RiteRules.CODEX)
	ending_picker.item_selected.connect(func(_i): _refresh())
	CodexLink.attach(ending_picker, RiteRules.CODEX, codex_requested.emit)
	rules_box.add_child(ending_picker)
	start_button = Button.new()
	start_button.name = "StartButton"
	start_button.text = "Start"
	start_button.custom_minimum_size = Vector2(220, 56)
	start_button.add_theme_font_size_override("font_size", 26)
	for state_name in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiPalette.PANEL_RAISED.lightened(0.08 if state_name == "hover" else 0.0)
		sb.border_color = UiPalette.GILT
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		start_button.add_theme_stylebox_override(state_name, sb)
	start_button.pressed.connect(start)
	buttons.add_child(start_button)


## One cell of the two-column grid: the box, and under it a line of what the system adds, in the box's own tooltip.
func _add_system(grid: Container, toggle: CheckBox, key: String) -> void:
	var cell := VBoxContainer.new()
	cell.name = "%sCell" % key.capitalize()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 0)
	cell.add_child(toggle)
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 34)
	cell.add_child(indent)
	var adds := _label("%sAdds" % key.capitalize(), system_line(key), 15, UiPalette.TEXT_SECONDARY)
	adds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	adds.tooltip_text = toggle.tooltip_text
	adds.mouse_filter = Control.MOUSE_FILTER_PASS
	indent.add_child(adds)
	grid.add_child(cell)


## What `key`'s system adds, in a line (under its box).
static func system_line(key: String) -> String:
	return String(SYSTEM_LINES.get(key, ""))


## M4-1: the "Paths" box under the rulers box. Ticking it ticks rulers (paths need them).
func _build_paths_row(box: Container) -> void:
	paths_toggle = CheckBox.new()
	paths_toggle.name = "PathsToggle"
	paths_toggle.text = "Paths"
	paths_toggle.add_theme_font_size_override("font_size", 20)
	paths_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Paths",
		"Each faction researches its path with research points from its land, then swears an Oath that transforms its people. Untick it for a game without paths. Paths need rulers, so ticking it ticks Rulers too, and unticking it unticks Magic. %s" % RulesCodex.text("path")), "path")
	paths_toggle.set_pressed_no_signal(true)
	paths_toggle.toggled.connect(func(on: bool): set_paths(on))
	_add_system(box, paths_toggle, "paths")


## M3c: the "Forts & sieges" box under the paths box. It is independent of Rulers and Paths.
func _build_sieges_row(box: Container) -> void:
	sieges_toggle = CheckBox.new()
	sieges_toggle.name = "SiegesToggle"
	sieges_toggle.text = "Forts & sieges"
	sieges_toggle.add_theme_font_size_override("font_size", 20)
	sieges_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Forts & sieges",
		"Forts have levels and walls, you recruit at any fort you own and can build more, and an army that marches into an enemy fort with a garrison inside besieges it instead of fighting, until it storms the walls or they fall. Untick it for the plain forts of the basic game. It works with or without Rulers and Paths. %s" % RulesCodex.text("fort_levels")), "fort_levels")
	sieges_toggle.set_pressed_no_signal(true)
	sieges_toggle.toggled.connect(func(on: bool): set_sieges(on))
	_add_system(box, sieges_toggle, "sieges")
	economy_picker = OptionButton.new()  # 12-30: at the right end of the box it needs, as the neutrals' picker is (the Rules row is full at 1280x720)
	economy_picker.name = "EconomyPicker"
	economy_picker.add_theme_font_size_override("font_size", 14)
	economy_picker.add_item("Economy: same for all")
	economy_picker.add_item("Economy: by people")
	economy_picker.select(0 if LivelihoodRules.DEFAULT.is_empty() else 1)  # 12-30 (Alex): on in every new game
	economy_picker.tooltip_text = CodexLink.with_link(economy_tooltip(), LivelihoodRules.CODEX)
	economy_picker.item_selected.connect(func(_i): _refresh())
	sieges_toggle.add_child(economy_picker)
	economy_picker.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	economy_picker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	economy_picker.grow_vertical = Control.GROW_DIRECTION_BOTH
	CodexLink.attach(economy_picker, LivelihoodRules.CODEX, codex_requested.emit)


## M5-5: the "Magic" box under the sieges box. Ticking it ticks Paths and Rulers (magic needs them).
func _build_magic_row(box: Container) -> void:
	magic_toggle = CheckBox.new()
	magic_toggle.name = "MagicToggle"
	magic_toggle.text = "Magic"
	magic_toggle.add_theme_font_size_override("font_size", 20)
	magic_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Magic",
		"Research spells, recruit mages and cast rituals. Untick it for a game without magic. Magic needs Paths and Rulers, so ticking it ticks them too, and unticking either unticks it. %s" % RulesCodex.text("magic")), "magic")
	magic_toggle.set_pressed_no_signal(true)
	magic_toggle.toggled.connect(func(on: bool): set_magic(on))
	_add_system(box, magic_toggle, "magic")


## M5-1: the "Fog of war" box under the magic box. It is independent of every other box. Its tooltip is §1.3's, with the
## codex entry one click away.
func _build_fog_row(box: Container) -> void:
	fog_toggle = CheckBox.new()
	fog_toggle.name = "FogToggle"
	fog_toggle.text = "Fog of war"
	fog_toggle.add_theme_font_size_override("font_size", 20)
	fog_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Fog of war", fog_tooltip()), "fog_of_war")
	fog_toggle.set_pressed_no_signal(true)
	fog_toggle.toggled.connect(func(on: bool): set_fog(on))
	_add_system(box, fog_toggle, "fog")


## IND-1: the "Independents" box under the fog box. Its tooltip says what it does, with the codex
## entry one click away.
func _build_independents_row(box: Container) -> void:
	independents_toggle = CheckBox.new()
	independents_toggle.name = "IndependentsToggle"
	independents_toggle.text = "Independents"
	independents_toggle.add_theme_font_size_override("font_size", 20)
	independents_toggle.tooltip_text = CodexLink.with_link(TooltipText.plain("Independents", independents_tooltip()), "independents")
	independents_toggle.set_pressed_no_signal(true)
	independents_toggle.toggled.connect(func(on: bool): set_independents(on))
	_add_system(box, independents_toggle, "independents")
	# 12-22: which neutral holders the game has, under the box's line
	neutrals_picker = OptionButton.new()
	neutrals_picker.name = "NeutralsPicker"
	neutrals_picker.add_theme_font_size_override("font_size", 14)
	for id in NeutralData.SETS:
		neutrals_picker.add_item("Neutrals: %s" % String(NeutralData.SET_NAMES[id]))
		neutrals_picker.get_popup().set_item_tooltip(neutrals_picker.item_count - 1, TooltipText.wrap_text(String(NeutralData.SET_LINES[id])))
	neutrals_picker.select(maxi(0, NeutralData.SETS.find(NEUTRALS_DEFAULT)))
	neutrals_picker.item_selected.connect(func(_i): _refresh_neutrals())
	# at the right end of the box's own row, laid over it, so the screen keeps its height (it fits 1600x900 without scrolling) and
	# the box stays its cell's own child
	independents_toggle.add_child(neutrals_picker)
	neutrals_picker.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	neutrals_picker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	neutrals_picker.grow_vertical = Control.GROW_DIRECTION_BOTH
	CodexLink.attach(neutrals_picker, NeutralRules.CODEX, codex_requested.emit)
	_refresh_neutrals()


## CW-7: the preview box's explanation (design/CANDLEWAKE.md, the goal and §12).
static func preview_tooltip() -> String:
	return "Adds a third faction to the pickers: the Candlewake, a tide that has to keep fighting. %s The land they hold slowly turns to wax (the Wake): a harbour for their armies, and in time the dead rise from it. %s A game is still two players, each a different faction, so either seat may play them against the Crown or the Clans. %s Untick it to play the Crown and the Clans only." % [
		String(FACTION_RULE_LINES.candlewake), free_capital_text("candlewake"), PREVIEW_LINE]


## The independents box's explanation.
static func independents_tooltip() -> String:
	return "Every neutral province starts with a garrison of the %s, local fighters who answer to no ruler. To take a province you must beat its garrison in battle, so expanding costs troops and the richest provinces need a real army. Unticked, neutral provinces are empty and fall to the first army that walks in. It works with every other box." % IndependentData.FACTION_NAME


## The fog box's explanation (design/M5_MAGIC_FOG.md §1.3).
static func fog_tooltip() -> String:
	return "You see exactly only where you own land or have an army; next to that, roughly; beyond, only what you saw last. In hotseat, each player sees only their own view. Untick it to see the whole map. It works with or without Rulers, Paths and Forts & sieges."


## Human or Computer for seat `i` (0-based).
func _kind_picker(i: int) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = "KindPicker"
	picker.custom_minimum_size = Vector2(170, 44)
	picker.add_theme_font_size_override("font_size", 20)
	for k in KIND_NAMES.size():
		if KINDS[k] == "open" and i < SEAT_COUNT:
			continue  # only a third seat can be left to nobody
		picker.add_item(KIND_NAMES[k])
	picker.get_popup().set_item_tooltip(0, "A person plays this seat. With two people, the screen is covered between their turns so nobody sees the other's orders.")
	picker.get_popup().set_item_tooltip(1, "The computer plays this seat, by the same rules as you. It gives its orders at the same time as you, without seeing yours.")
	if picker.item_count > KINDS.find("open"):
		picker.get_popup().set_item_tooltip(KINDS.find("open"), "Nobody plays this seat: a game of two on this map, and this capital stands free for anyone to take.")
	picker.tooltip_text = CodexLink.with_link(TooltipText.plain("Who plays Player %d" % (i + 1),
		"A person, or the computer. %s" % RulesCodex.text("computer_opponent")), "computer_opponent")
	picker.select(0)
	picker.item_selected.connect(func(_index: int): _refresh())
	kind_pickers.append(picker)
	return picker


## Easy or Normal for seat `i` (0-based); hidden while the seat is human.
func _level_picker(i: int) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = "LevelPicker"
	picker.custom_minimum_size = Vector2(140, 44)
	picker.add_theme_font_size_override("font_size", 20)
	for level in LEVELS:
		picker.add_item(AISeat.level_name(level))
	picker.get_popup().set_item_tooltip(0, AISeat.tag_help("this faction", "easy"))
	picker.get_popup().set_item_tooltip(1, AISeat.tag_help("this faction", "normal"))
	picker.tooltip_text = TooltipText.plain("How well the computer plays Player %d" % (i + 1),
		"Easy makes more mistakes: it passes up about one in three of its good attacks and captures, recruits at random and keeps a thinner guard on its capital. Normal plays as well as it can. Neither level cheats.")
	picker.select(LEVELS.find(DEFAULT_LEVEL))
	picker.visible = false
	picker.item_selected.connect(func(_index: int): _refresh())
	level_pickers.append(picker)
	return picker


func _label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _tooltip(l: Label, text: String) -> void:
	l.tooltip_text = text
	l.mouse_filter = Control.MOUSE_FILTER_PASS
