class_name LeaderData
## 12-31 (docs/design-notes/leaders-1230.md, step 1): named leaders. In a game with GameState.leaders on, each of the six rulers has one
## signature, a rule that works only while they live, and two mandates nobody else can take. Off (the default), nothing here is read.
## Const data only; LeaderRules (rules/leader_rules.gd) is the rule.

const CODEX := "leaders"

## ruler id -> its signature and its two own mandates.
##   name, text    the signature's name and its rule in one sentence, as the ruler's card on the build screen says it
##   short         a few words for a tight place
##   own           the two mandates only this ruler can take
##   old           true: today's ability already is the signature, and `text` adds to it
const LEADERS := {
	"aurel_king": {"name": "Knights' Oath", "own": ["royal_armories", "kings_levy"],
		"text": "Every commander you hire leads 2 more units. In a game without hired commanders, each gives +1 morale instead.",
		"short": "commanders lead 2 more units"},
	"ever_regent": {"name": "the Sunstone", "own": ["open_court", "fealty_by_law"],
		"text": "Mending Light also heals your troops in your own forts next to the Ever-Regent. In a game with magic it casts Sunlance in battle from turn 1.",
		"short": "heals in the forts next door too"},
	"thornmane_avatar": {"name": "the Wild Walks", "own": ["blood_frenzy", "old_fear"],
		"text": "Where the Great Thornmane fights, the wild fights too: your whole side has a forest's +2 defense, even when you attack.",
		"short": "his side always has forest cover"},
	"fang_chieftain": {"name": "the Warband Answers", "own": ["muster_grounds", "red_raid"],
		"text": "Warband Muster reaches further: the Ninth Fang can also hire a commander where it stands, not only soldiers.",
		"short": "hires commanders in the field"},
	"half_death": {"name": "the Waking Step", "own": ["the_dead_walk", "stopped_clocks"],
		"text": "A province you capture with Half-Death there is in Deep Wake at once: it shelters your flames and its dead begin to rise, with no wait.",
		"short": "land he takes is in Deep Wake at once"},
	"mother_tallow": {"name": "the Sheltering Hands", "own": ["tallow_levy", "lamps_behind"],
		"text": "Your armies with Mother Tallow do not burn down on a quiet turn, wherever she stands.",
		"short": "armies with her stay lit"},
}

## The mandates this makes, beside the ones the game had (Royal Armories, Blood Frenzy, Muster Grounds and Tallow Levy keep their rows in
## data/mandates.gd; Sworn Vassals is on nobody's list in such a game, Fealty by Law being its slower form). Rows as MandateData's, with
##   leader        the ruler id that can take it
const MANDATES: Array[Dictionary] = [
	{"id": "kings_levy", "name": "King's Levy", "faction": "kingdom", "leader": "aurel_king", "cost": 3, "area": "economy",
		"effect": "Knights cost 16 gold instead of 20.", "codex": "mandate_kings_levy", "unit_cost": {"knights": 16}},
	{"id": "open_court", "name": "Open Court", "faction": "kingdom", "leader": "ever_regent", "cost": 2, "area": "economy",
		"effect": "The Ever-Regent holds court in any fort of yours, not only the capital: 2 research for a turn it ends there. In a game without research, 2 gold.",
		"codex": "mandate_open_court"},
	{"id": "fealty_by_law", "name": "Fealty by Law", "faction": "kingdom", "leader": "ever_regent", "cost": 3, "area": "map",
		"effect": "Every other turn, one neutral province next to your land swears fealty and joins you. A province with a fort, a landmark or a prize never does.",
		"codex": "mandate_fealty_by_law"},
	{"id": "old_fear", "name": "Old Fear", "faction": "beasts", "leader": "thornmane_avatar", "cost": 2, "area": "battle",
		"effect": "Dread takes 2 morale from every enemy side instead of 1, while the Great Thornmane stands in the battle.",
		"codex": "mandate_old_fear"},
	{"id": "red_raid", "name": "Red Raid", "faction": "beasts", "leader": "fang_chieftain", "cost": 3, "area": "economy",
		"effect": "When you win a battle the Ninth Fang fought in and lived through, you gain 2 gold for every enemy fighter lost in it.",
		"codex": "mandate_red_raid"},
	{"id": "the_dead_walk", "name": "The Dead Walk", "faction": "candlewake", "leader": "half_death", "cost": 3, "area": "battle",
		"effect": "Your armies march without a leader, and your side has +2 morale in a battle where nobody leads it. With wax paying for everything, only the march.",
		"codex": "mandate_the_dead_walk"},
	{"id": "stopped_clocks", "name": "Stopped Clocks", "faction": "candlewake", "leader": "half_death", "cost": 3, "area": "economy",
		"effect": "While Half-Death lives, every rival province he stands in or next to pays its owner 2 less each turn.",
		"codex": "mandate_stopped_clocks"},
	{"id": "lamps_behind", "name": "Lamps Behind", "faction": "candlewake", "leader": "mother_tallow", "cost": 2, "area": "map",
		"effect": "Land you take shelters your flames for the next 2 turns, as a harbour does.",
		"codex": "mandate_lamps_behind"},
]

## Shared mandates nobody's list has in such a game: Sworn Vassals took land every turn for everybody who bought it.
const RETIRED := ["sworn_vassals"]

## Deep research gives some mandates' rules. A node that would give another leader's own gives this common one instead.
const RESEARCH_INSTEAD := {"muster_grounds": "veteran_levies", "tallow_levy": "iron_discipline"}

## What a preset changes in such a game, by its id: a build that held a mandate now somebody's own gets another, and every leader's
## computer buys the leader's own. The ids stay, so the computer's path and magic plans (AIPaths) hold.
const PRESETS := {
	"warrior_king": {"ai_sacrifices": ["kings_levy", "royal_armories", "veteran_levies"]},
	"regents_court": {"mandates": ["heavy_tithes", "fealty_by_law"], "ai_sacrifices": ["kings_roads", "open_court"]},
	"beast_god_unbound": {"ai_sacrifices": ["old_fear", "blood_frenzy", "iron_discipline"]},
	"clan_moot": {"mandates": ["iron_discipline", "muster_grounds", "red_raid"]},
	"blood_of_the_fang": {"mandates": ["iron_discipline", "red_raid"], "ai_sacrifices": ["drilled_ranks", "veteran_levies"]},
	"the_long_procession": {"ai_sacrifices": ["the_dead_walk", "stopped_clocks", "kindling"]},
	"harvest_moot": {"mandates": ["kindling", "the_dead_walk"], "ai_sacrifices": ["stopped_clocks", "iron_discipline"]},
	"ninth_chandlers_vigil": {"mandates": ["tallow_levy", "heavy_tithes", "lamps_behind"], "ai_role": "field"},
}

# --- the numbers -------------------------------------------------------------------------------------

const OATH_UNITS := 2  # Knights' Oath: units more for each hired commander
const OATH_MORALE := 1  # ... and the morale it is in a game without hired commanders
const WILD_DEFENSE := 2  # The Wild Walks: a forest's defense (AutoBattleResolver.TERRAIN)
const DREAD_MORE := 1  # Old Fear
const RAID_GOLD := 2  # Red Raid, for each enemy fighter lost
const UNLED_MORALE := 2  # The Dead Walk
const CLOCKS_GOLD := 2  # Stopped Clocks
const LAMP_TURNS := 2  # Lamps Behind
const COURT := 2  # Open Court, research (or gold)
const FEALTY_EVERY := 2  # Fealty by Law

## The battle parts a signature or an own mandate adds, by key ("leader_..." in a battle's log): the name the report gives it, and why.
const PARTS := {
	"leader_knights_oath": {"name": "Knights' Oath", "note": "King Corvane's signature", "codex": CODEX},
	"leader_wild_walks": {"name": "The Wild Walks", "note": "the Great Thornmane's signature: forest cover for his whole side while he stands", "codex": CODEX},
	"leader_dead_walk": {"name": "The Dead Walk", "note": "mandate: nobody leads this side", "codex": "mandate_the_dead_walk"},
}
