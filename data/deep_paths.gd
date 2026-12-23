class_name DeepPathData
## "Research: Deep" (12-22, docs/design-notes/tech-trees-1222.md, docs/cloud-run-1222-techtree.md): the deep research trees, a
## proposal behind a new-game switch that is off by default. Same style as data/paths.gd: const dictionaries only. DeepResearch
## (rules/deep_research.gd) reads them; nothing else does math on them. A faction with a row in TREES plays its deep tree in a
## game with the switch on (GameState.deep_research); a faction without one plays today's path and arcana there, as in any game.
##
## A tree is 28 nodes: 4 of Common Lore and four roads of 6 (an Opening, two Works, an Oath, a Becoming and a Height).
##   common nodes   need nothing
##   opening        needs nothing; the first node bought on a road opens it
##   work           needs its road's Opening
##   oath           needs its road's Opening and one of its Works. Swearing it closes the Oath, Becoming and Height of the
##                  faction's other roads for the rest of the game; their Openings and Works stay open
##   becoming       needs its road's Oath: a transformation ("kind" of the road) or a great work that keeps the people as they are
##   height         needs its road's Becoming and both its Works
## Each node: id, name, step, road ("" for Common Lore), grants, effects, short (the card's line), text (the full effect).
##   grants     the nodes of today's game (PathData, MagicData.ARCANA) that come with this one: researched with it, at no price, so
##              every rule, text and picture of today's node works as it does (the Oath of the Dawn, Sunlance, Celestial Host)
##   effects    what the node itself does, read by DeepResearch:
##     heal_fort_div n, heal_land_div n   in the research phase your wounded regular units heal max hp / n in a fort of yours, or
##                                        anywhere else on your own land
##     heal_idle_div n          an army of yours that fought no battle this turn heals max hp / n wherever it stands
##     fort_recruits n          every fort of yours takes n more recruits a turn; keep_recruits n: keeps and citadels only
##     fort_recruits_as_next    a palisade takes recruits as a keep does, and a keep as a citadel does
##     commander_cost n         the faction's commander costs n more (negative: less); commander_cost_div n: 1/n of its price
##     commander_fort_level n   the lowest fort level that hires a commander (FortData: 2 without this)
##     engine_cost n            the faction's siege engine costs n gold
##     owned_sight n            under fog, every province you own sees n provinces out
##     mandate id               the faction has that mandate's rule without holding the mandate; the node costs nothing for a
##                              faction whose ruler already holds it
##     levy_natural n           province defense: the level the levy grows to by itself (DefenseData.NATURAL without this)
##     fort_income n            every province of yours with a fort earns n more gold
##     levy_capture_start n     province defense: land you capture starts with a levy of n
##     capture_wait n           turns after a capture before a fort you took takes recruits (FortData.CAPTURE_WAIT without this)
##     kings_peace n            every province you own with no enemy army in it or next to it earns n more gold
##     palisade_cost n          a Fortify order building a palisade costs n gold
##     heal_win_div n           at the end of a turn in which an army of yours won a battle, its wounded regular units heal max hp / n
##     army_sight n             under fog, every army of yours sees n provinces out
##     trophy_factor n          the faction's Trophies count n times (and so does their cap)
##     swears branch            the node swears that side of today's fork (PathData.BRANCHES) without today's Oath node
##     palisade_recruits n      a palisade of yours takes n more recruits a turn
##   and any effect of today's nodes (PathData: unit, blood_levy, capture_gold, tithe_per_province, ...), which work as they do there
##     ruler_power n            the ruler gains n kept power when the node is researched (never above RulerData.POWER_POOL)

const COMMON := "common"
const OPENING := "opening"
const WORK := "work"
const OATH := "oath"
const BECOMING := "becoming"
const HEIGHT := "height"
const STEPS := [COMMON, OPENING, WORK, OATH, BECOMING, HEIGHT]
const STEP_NAMES := {"common": "Common Lore", "opening": "Opening", "work": "Work", "oath": "Oath", "becoming": "Becoming",
	"height": "Height"}

## What a step costs at each pace (PaceData ids; a pace without a row plays Quick's), and "breadth": what every road opened
## beyond the first adds to the price of everything.
const PRICES := {
	"quick": {"common": 15, "opening": 15, "work": 25, "oath": 20, "becoming": 40, "height": 60, "breadth": 5},
	"standard": {"common": 20, "opening": 20, "work": 35, "oath": 30, "becoming": 60, "height": 90, "breadth": 10},
	"long": {"common": 25, "opening": 25, "work": 45, "oath": 40, "becoming": 80, "height": 120, "breadth": 15},
}

## Research a turn in a deep game: the capital as today, land at half weight (1 for every `land_per` other provinces), the
## ruler holding court (`court`: ending the turn in the capital), and the faction's own source (OWN).
const RESEARCH := {"capital": 5, "land_per": 2, "court": 2}

## Each faction's own source of research. "fort_level": `per` research for every fort of that level or better you hold.
const OWN := {
	"kingdom": {"id": "scriptoria", "name": "Scriptoria", "fort_level": 2, "per": 1,
		"text": "Scriptoria: every keep and citadel you hold yields 1 research a turn."},
	# "per_kill": research for every enemy fighter lost in a battle you win against a rival's army (never the Free Holds or a
	# levy), at most "cap" a battle; "fort": research for a rival's fort you take.
	"beasts": {"id": "trophies", "name": "Trophies", "per_kill": 1, "cap": 5, "fort": 10,
		"text": "Trophies: 1 research for every enemy fighter lost in a battle you win against a rival (at most 5 a battle), and 10 for a rival's fort you take."},
}

const TREES := {
	"kingdom": {
		"common": [
			{"id": "d_crown_field_surgeons", "name": "Field Surgeons", "step": "common", "road": "", "grants": [], "effects": {"heal_fort_div": 4, "heal_land_div": 10}, "short": "Wounded heal in forts", "text": "Your wounded regular units heal a quarter of their maximum hit points each turn in a fort of yours, and a tenth anywhere else on your own land.", "spine": "mending"},
			{"id": "d_crown_quartermasters", "name": "Quartermasters", "step": "common", "road": "", "grants": [], "effects": {"fort_recruits": 1}, "short": "Forts take 1 more recruit", "text": "Every fort of yours takes 1 more recruit a turn.", "spine": "supply"},
			{"id": "d_crown_captains_commissions", "name": "Captains' Commissions", "step": "common", "road": "", "grants": [], "effects": {"commander_cost": -10, "commander_fort_level": 1}, "short": "Cheaper captains, at palisades", "text": "A Knight Captain costs 10 gold less and can be hired at a palisade.", "spine": "command"},
			{"id": "d_crown_beacon_towers", "name": "Beacon Towers", "step": "common", "road": "", "grants": [], "effects": {"owned_sight": 2}, "short": "Your land sees further", "text": "Under fog of war, every province you own sees two provinces out (one without this).", "spine": "watch"},
		],
		"roads": [
			{"id": "dawn", "name": "the Dawn Road", "identity": "the Dawn Crown", "colour": "#d9a520", "kind": "transformation", "codex": "road_crown_dawn", "nodes": [
				{"id": "d_crown_dawn_chapels", "name": "Dawn Chapels", "step": "opening", "road": "dawn", "grants": ["sunlance"], "effects": {}, "short": "Teaches Sunlance", "text": "Teaches Sunlance. Sunstone Adepts can be recruited."},
				{"id": "d_crown_the_dawn_office", "name": "The Dawn Office", "step": "work", "road": "dawn", "grants": ["dawn_blessing"], "effects": {}, "short": "Teaches Dawn Blessing", "text": "Teaches the ritual Dawn Blessing: one army heals every turn while it lasts."},
				{"id": "d_crown_hospitallers", "name": "Hospitallers", "step": "work", "road": "dawn", "grants": [], "effects": {"heal_idle_div": 10}, "short": "Armies heal on the march", "text": "An army of yours that fought no battle this turn heals a tenth of its regular units' maximum hit points wherever it stands, on enemy land too."},
				{"id": "d_crown_oath_of_the_dawn", "name": "Oath of the Dawn", "step": "oath", "road": "dawn", "grants": ["crown_oath_dawn"], "effects": {}, "short": "Capital earns 1 a province", "text": "Swears the Dawn Road. Tithe of Light: your capital earns 1 gold for every province you own."},
				{"id": "d_crown_celestial_host", "name": "Celestial Host", "step": "becoming", "road": "dawn", "grants": ["crown_celestial_host"], "effects": {}, "short": "Sunspears, Seraphs, Hallowed Land", "text": "Your people change: Spearmen become Sunspears, Seraphs join the roster, and your wounded heal 3 hit points a turn on your land (Hallowed Land)."},
				{"id": "d_crown_the_noon_choir", "name": "The Noon Choir", "step": "height", "road": "dawn", "grants": ["sunburst", "sun_mastery"], "effects": {}, "short": "Sunburst and Sun Mastery", "text": "Teaches the greater working Sunburst, and every caster of yours gains Sun Mastery."},
			]},
			{"id": "forge", "name": "the Forge Road", "identity": "the Iron Crown", "colour": "#6f7f8f", "kind": "transformation", "codex": "road_crown_forge", "nodes": [
				{"id": "d_crown_remount_stables", "name": "Remount Stables", "step": "opening", "road": "forge", "grants": ["crown_stables"], "effects": {}, "short": "Knights cost 4 less", "text": "Knights cost 4 gold less."},
				{"id": "d_crown_wardens_of_law", "name": "Wardens of Law", "step": "work", "road": "forge", "grants": ["shield_of_law"], "effects": {}, "short": "Teaches Shield of Law", "text": "Teaches Shield of Law. Sunstone Adepts can be recruited."},
				{"id": "d_crown_siege_foundry", "name": "Siege Foundry", "step": "work", "road": "forge", "grants": [], "effects": {"engine_cost": 8}, "short": "Siege Rams cost 8", "text": "Siege Rams cost 8 gold (18 without this)."},
				{"id": "d_crown_oath_of_the_forge", "name": "Oath of the Forge", "step": "oath", "road": "forge", "grants": ["crown_oath_forge"], "effects": {}, "short": "Hills earn 4 more", "text": "Swears the Forge Road. Deep Mines: every hills province you own earns 4 more gold."},
				{"id": "d_crown_living_iron", "name": "Living Iron", "step": "becoming", "road": "forge", "grants": ["crown_living_iron"], "effects": {}, "short": "Iron Knights, Colossus, Forges", "text": "Your people change: Knights become Iron Knights, the Iron Colossus joins the roster, and your wounded in your forts heal to full each turn (the Forges)."},
				{"id": "d_crown_the_iron_law", "name": "The Iron Law", "step": "height", "road": "forge", "grants": ["sanctum_ward", "bastion", "law_mastery"], "effects": {}, "short": "Sanctum Ward, Bastion, Mastery", "text": "Teaches the ritual Sanctum Ward and the greater working Bastion, and every caster of yours gains Law Mastery."},
			]},
			{"id": "writ", "name": "the Road of Writs", "identity": "the Chartered Crown", "colour": "#3f7fbf", "kind": "great_work", "codex": "road_crown_writ", "nodes": [
				{"id": "d_crown_market_charters", "name": "Market Charters", "step": "opening", "road": "writ", "grants": ["crown_charters"], "effects": {}, "short": "Plains earn 2 more", "text": "Every plains province you own earns 2 more gold."},
				{"id": "d_crown_kings_highways", "name": "King's Highways", "step": "work", "road": "writ", "grants": [], "effects": {"mandate": "kings_roads"}, "short": "Two provinces by road", "text": "Your armies can move two provinces in a turn inside your own land, as with the mandate King's Roads. It costs nothing if your ruler already holds King's Roads."},
				{"id": "d_crown_watch_rolls", "name": "Watch Rolls", "step": "work", "road": "writ", "grants": [], "effects": {"fort_income": 3, "levy_natural": 3}, "short": "Forts earn 3 gold", "text": "Every fort of yours earns 3 more gold (tolls), and in a game with province defense the Watch in your provinces grows to 3 by itself (2 without this)."},
				{"id": "d_crown_oath_of_the_writ", "name": "Oath of the Writ", "step": "oath", "road": "writ", "grants": [], "effects": {"kings_peace": 2}, "short": "Quiet provinces earn 2 more", "text": "Swears the Road of Writs. The King's Peace: every province you own with no enemy army next to it earns 2 more gold."},
				{"id": "d_crown_the_great_charter", "name": "The Great Charter", "step": "becoming", "road": "writ", "grants": [], "effects": {"ruler_power": 3}, "short": "Your ruler gains 3 power", "text": "Your people stay as they are, and your ruler gains 3 kept power (never above 10): strength for the ruler in person, or a mandate by sacrifice."},
				{"id": "d_crown_lords_lieutenant", "name": "Lords Lieutenant", "step": "height", "road": "writ", "grants": [], "effects": {"commander_cost_div": 2, "keep_recruits": 2}, "short": "Commanders cost half", "text": "Commanders cost half, and every keep and citadel of yours takes 2 more recruits a turn."},
			]},
			{"id": "march", "name": "the Road of Marches", "identity": "the Marcher Crown", "colour": "#a0522d", "kind": "great_work", "codex": "road_crown_march", "nodes": [
				{"id": "d_crown_march_wardens", "name": "March Wardens", "step": "opening", "road": "march", "grants": [], "effects": {"palisade_cost": 10}, "short": "Palisades cost 10", "text": "A palisade costs 10 gold (30 without this)."},
				{"id": "d_crown_drillyard", "name": "Drillyard", "step": "work", "road": "march", "grants": ["crown_drillyard"], "effects": {}, "short": "Spearmen +3 hit points", "text": "Spearmen +3 maximum hit points."},
				{"id": "d_crown_arbalests", "name": "Arbalests", "step": "work", "road": "march", "grants": ["crown_arbalests"], "effects": {}, "short": "Crossbowmen +2 attack", "text": "Crossbowmen +2 attack."},
				{"id": "d_crown_oath_of_the_march", "name": "Oath of the March", "step": "oath", "road": "march", "grants": [], "effects": {"capture_wait": 0, "levy_capture_start": 2}, "short": "Captured forts work at once", "text": "Swears the Road of Marches. March Law: a fort you capture takes recruits the turn after, and in a game with province defense land you capture starts with a Watch of 2."},
				{"id": "d_crown_the_ring_of_keeps", "name": "The Ring of Keeps", "step": "becoming", "road": "march", "grants": [], "effects": {"fort_recruits_as_next": true}, "short": "Forts recruit a level up", "text": "Your people stay as they are. A palisade of yours takes recruits as a keep does, and a keep as a citadel does."},
				{"id": "d_crown_the_kings_own", "name": "The King's Own", "step": "height", "road": "march", "grants": [], "effects": {"mandate": "drilled_ranks"}, "short": "Every blow lands more often", "text": "Your fighters hit 70% of the time at base instead of 60%, as with the mandate Drilled Ranks. It costs nothing if your ruler already holds Drilled Ranks."},
			]},
		],
	},
	"beasts": {
		"common": [
			{"id": "d_beasts_lick_wounds", "name": "Lick Wounds", "step": "common", "road": "", "grants": [], "effects": {"heal_win_div": 5}, "short": "Winners heal a fifth", "text": "At the end of a turn in which an army of yours won a battle, each wounded regular unit in it heals a fifth of its maximum hit points.", "spine": "mending"},
			{"id": "d_beasts_living_off_the_land", "name": "Living off the Land", "step": "common", "road": "", "grants": [], "effects": {"fort_recruits": 1}, "short": "Forts take 1 more recruit", "text": "Every fort of yours takes 1 more recruit a turn.", "spine": "supply"},
			{"id": "d_beasts_many_chiefs", "name": "Many Chiefs", "step": "common", "road": "", "grants": [], "effects": {"commander_cost": -10, "commander_fort_level": 1}, "short": "Cheaper chiefs, at palisades", "text": "A Warchief costs 10 gold less and can be hired at a palisade.", "spine": "command"},
			{"id": "d_beasts_crows_and_runners", "name": "Crows and Runners", "step": "common", "road": "", "grants": [], "effects": {"army_sight": 2}, "short": "Armies see two provinces", "text": "Under fog of war, every army of yours sees two provinces out.", "spine": "watch"},
		],
		"roads": [
			{"id": "grove", "name": "the Grove Road", "identity": "the Thorn Clans", "colour": "#4f8f3f", "kind": "transformation", "codex": "road_beasts_grove", "nodes": [
				{"id": "d_beasts_forest_stride", "name": "Forest Stride", "step": "opening", "road": "grove", "grants": ["beasts_forest_stride"], "effects": {}, "short": "Two forests in a turn", "text": "Your armies can move two provinces in a turn through a forest you own into another forest."},
				{"id": "d_beasts_snare_singers", "name": "Snare-Singers", "step": "work", "road": "grove", "grants": ["briar_snare"], "effects": {}, "short": "Teaches Briar Snare", "text": "Teaches Briar Snare. Thornmane Shamans can be recruited."},
				{"id": "d_beasts_the_pack_calls", "name": "The Pack Calls", "step": "work", "road": "grove", "grants": ["call_the_pack"], "effects": {}, "short": "Teaches Call the Pack", "text": "Teaches the ritual Call the Pack: Thornwolves join an army of yours."},
				{"id": "d_beasts_oath_of_the_grove", "name": "Oath of the Grove", "step": "oath", "road": "grove", "grants": ["beasts_oath_grove"], "effects": {}, "short": "Forests earn 2 more", "text": "Swears the Grove Road. Bounty of the Wild: every forest province you own earns 2 more gold."},
				{"id": "d_beasts_thorn_wild", "name": "Thorn Wild", "step": "becoming", "road": "grove", "grants": ["beasts_thorn_wild"], "effects": {}, "short": "Thornthrowers, Briarwardens, spreading forest", "text": "Your people change: Fangthrowers become Thornthrowers, Briarwardens join the roster, and one province you own turns to forest each turn (the Wild Spreads)."},
				{"id": "d_beasts_the_greenwrath_wakes", "name": "The Greenwrath Wakes", "step": "height", "road": "grove", "grants": ["wake_the_greenwrath", "wild_mastery"], "effects": {}, "short": "The Greenwrath and Wild Mastery", "text": "Teaches the greater working Wake the Greenwrath, and every caster of yours gains Wild Mastery."},
			]},
			{"id": "blood", "name": "the Blood Road", "identity": "the Blood Clans", "colour": "#b22222", "kind": "transformation", "codex": "road_beasts_blood", "nodes": [
				{"id": "d_beasts_blood_levy", "name": "Blood Levy", "step": "opening", "road": "blood", "grants": [], "effects": {"blood_levy": 5}, "short": "Recruits a fifth cheaper", "text": "Your regular recruits cost a fifth less and arrive missing a fifth of their hit points."},
				{"id": "d_beasts_blood_letters", "name": "Blood-Letters", "step": "work", "road": "blood", "grants": ["bloodbolt"], "effects": {}, "short": "Teaches Bloodbolt", "text": "Teaches Bloodbolt. Thornmane Shamans can be recruited."},
				{"id": "d_beasts_the_rot_gift", "name": "The Rot-Gift", "step": "work", "road": "blood", "grants": ["bloodrot"], "effects": {}, "short": "Teaches Bloodrot", "text": "Teaches the ritual Bloodrot: a curse that bites an enemy army every turn."},
				{"id": "d_beasts_oath_of_blood", "name": "Oath of Blood", "step": "oath", "road": "blood", "grants": [], "effects": {"swears": "blood_pact", "mandate": "red_harvest"}, "short": "Gold for every kill", "text": "Swears the Blood Road. Red Tithe: after every battle you win you take 1 gold for every enemy fighter lost in it, as with the mandate Red Harvest."},
				{"id": "d_beasts_blood_pact", "name": "Blood Pact", "step": "becoming", "road": "blood", "grants": ["beasts_blood_pact"], "effects": {}, "short": "Bloodtuskers, Bloodsworn, Dread Lands", "text": "Your people change: Tuskers become Bloodtuskers, Bloodsworn join the roster, and invaders of your land have 1 less morale (Dread Lands)."},
				{"id": "d_beasts_the_moon_turns_red", "name": "The Moon Turns Red", "step": "height", "road": "blood", "grants": ["blood_moon", "blood_mastery"], "effects": {}, "short": "Blood Moon and Blood Mastery", "text": "Teaches the greater working Blood Moon, and every caster of yours gains Blood Mastery."},
			]},
			{"id": "raid", "name": "the Raid Road", "identity": "the Raiding Clans", "colour": "#c9822b", "kind": "great_work", "codex": "road_beasts_raid", "nodes": [
				{"id": "d_beasts_raiding_parties", "name": "Raiding Parties", "step": "opening", "road": "raid", "grants": ["beasts_raiding"], "effects": {}, "short": "Captures pay twice income", "text": "When your armies capture a province, you take gold equal to twice its income, once."},
				{"id": "d_beasts_bone_fangs", "name": "Bone Fangs", "step": "work", "road": "raid", "grants": ["beasts_bone_fangs"], "effects": {}, "short": "Fangthrowers +2 attack", "text": "Fangthrowers +2 attack."},
				{"id": "d_beasts_trophy_poles", "name": "Trophy Poles", "step": "work", "road": "raid", "grants": [], "effects": {"trophy_factor": 2}, "short": "Trophies count double", "text": "Trophies count double: 2 research for every enemy fighter lost in a battle you win against a rival, at most 10 a battle."},
				{"id": "d_beasts_oath_of_the_raid", "name": "Oath of the Raid", "step": "oath", "road": "raid", "grants": [], "effects": {"capture_gold": 3}, "short": "Captures pay three times", "text": "Swears the Raid Road. Plunder Rights: when your armies capture a province you take gold equal to three times its income (twice without this)."},
				{"id": "d_beasts_the_great_raid", "name": "The Great Raid", "step": "becoming", "road": "raid", "grants": [], "effects": {"mandate": "feast_of_victory"}, "short": "Winners heal to full", "text": "Your people stay as they are. After each battle you win, every fighter of yours still standing heals to full, as with the mandate Feast of Victory: the raid never stops to rest. It costs nothing if your ruler already holds Feast of Victory."},
				{"id": "d_beasts_horn_of_the_hundred_clans", "name": "Horn of the Hundred Clans", "step": "height", "road": "raid", "grants": [], "effects": {"mandate": "muster_grounds"}, "short": "Every recruit a fifth cheaper", "text": "Every recruit costs a fifth less, as with the mandate Muster Grounds. It costs nothing if your ruler already holds Muster Grounds."},
			]},
			{"id": "moot", "name": "the Moot Road", "identity": "the Moot Clans", "colour": "#8b6f47", "kind": "great_work", "codex": "road_beasts_moot", "nodes": [
				{"id": "d_beasts_war_lodges", "name": "War Lodges", "step": "opening", "road": "moot", "grants": [], "effects": {"palisade_cost": 10, "palisade_recruits": 1}, "short": "Cheap palisades that recruit", "text": "A palisade costs 10 gold (30 without this) and takes 1 more recruit a turn."},
				{"id": "d_beasts_boar_hide", "name": "Boar Hide", "step": "work", "road": "moot", "grants": ["beasts_boar_hide"], "effects": {}, "short": "Tuskers +3 hit points", "text": "Tuskers +3 maximum hit points."},
				{"id": "d_beasts_the_gathering", "name": "The Gathering", "step": "work", "road": "moot", "grants": [], "effects": {"unit": {"war_bear": {"cost": -6}}}, "short": "War Bears cost 6 less", "text": "War Bears cost 6 gold less."},
				{"id": "d_beasts_oath_of_the_moot", "name": "Oath of the Moot", "step": "oath", "road": "moot", "grants": [], "effects": {"tithe_per_province": 1}, "short": "A gold for every province", "text": "Swears the Moot Road. Hearth-Right: your capital earns 1 gold for every province you own."},
				{"id": "d_beasts_the_high_moot", "name": "The High Moot", "step": "becoming", "road": "moot", "grants": [], "effects": {"mandate": "iron_discipline"}, "short": "Never break beside a chief", "text": "Your people stay as they are. Your side never breaks while one of your commanders in the battle stands, as with the mandate Iron Discipline. It costs nothing if your ruler already holds Iron Discipline."},
				{"id": "d_beasts_the_hundred_banners", "name": "The Hundred Banners", "step": "height", "road": "moot", "grants": [], "effects": {"commander_cost_div": 2, "keep_recruits": 2}, "short": "Commanders cost half", "text": "Commanders cost half, and every keep and citadel of yours takes 2 more recruits a turn."},
			]},
		],
	},
}
