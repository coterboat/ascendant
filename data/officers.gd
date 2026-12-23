class_name OfficerData
## 12-22 (docs/cloud-run-1222-commanders.md): hired commanders, the data. Only a game with GameState.officers reads any of it;
## every other game has its faction's one commander type (FactionData's "commander") and nothing here.
##
## KINDS: the commander types a faction gains beside the one it has, in the same fields FactionData gives a commander, plus
## "line", its Codex line. "trait" is either a trait the battle rules already have (AutoBattleResolver's) or one of the three
## march traits below, which are rules of the map (OfficerRules) and change no battle.
## NAMES: the people. A commander takes the next name on its faction's list when it is hired, from a place the game's seed
## picks (OfficerRules.next_name); "address" is how each kind is addressed ("Ser %s").

## The price brake: the first FREE living commanders cost their list price; each one beyond makes the next STEP gold dearer.
const FREE := 2
const STEP := 10
## Hires a faction may order in one turn.
const HIRES_A_TURN := 1

## Command (12-22, Alex: "add army size somehow under commander ... so you don't just have one giant doom stack"). Every leader
## commands so many units; a side in a battle commands the sum of its standing leaders', or COMMAND_NONE with no leader at all. Every
## COMMAND_STEP units beyond that cost the side 1 morale, at most COMMAND_MAX. Units are counted, not hit points; commanders, rulers and
## summoned creatures are not units. The start armies (3 or 4 units and a commander) are well inside it. First set at 1 morale for
## every 4 over, at most 3: tools/balance/command_duel.gd showed that moved no battle (a stack of 12 under one Captain won 37% with
## the rule and 37% without), so it is 1 for every 2, at most 4: a Captain's whole gift (his +2 and Inspire's +2) is gone at 8 over.
const COMMAND := {"banneret": 4, "fang_sworn": 4, "pallbearer": 4, "knight_captain": 6, "warchief": 6, "lamplighter": 6,
	"lord_marshal": 8, "packmother": 8, "wick_trimmer": 8, "sunstone_magister": 3, "briar_seer": 3, "vigil_keeper": 3}
const COMMAND_CHEAP := 4
const COMMAND_USUAL := 6
const COMMAND_DEAR := 8
const COMMAND_OTHER := 6  # a commander of any other kind (the Free Holds' Hold Captain)
const COMMAND_RULER := 10
const COMMAND_NONE := 4
const COMMAND_STEP := 2
const COMMAND_MAX := 4
const OVERSTRETCHED := "Overstretched"

## The march traits. A trait of the map: it does its work at the end of the turn, on the army its commander leads.
const BAGGAGE_TRAIN := "Baggage Train"
const LICK_WOUNDS := "Lick Wounds"
const TRIMMED_WICK := "Trimmed Wick"
const BAGGAGE_HEAL := 2
const LICK_HEAL := 3
const TRIM_FLOOR := 1
const MARCH_TRAITS := {
	BAGGAGE_TRAIN: {
		"text": "At the end of a turn in which its army fought no battle, each wounded unit in that army heals %d hit points, up to its maximum." % BAGGAGE_HEAL,
		"short": "its army heals %d a quiet turn" % BAGGAGE_HEAL,
	},
	LICK_WOUNDS: {
		"text": "At the end of a turn in which her army won a battle, each wounded unit in that army heals %d hit points, up to its maximum." % LICK_HEAL,
		"short": "its army heals %d after a win" % LICK_HEAL,
	},
	TRIMMED_WICK: {
		"text": "Its army's flame never falls below %d, so the army never gutters." % TRIM_FLOOR,
		"short": "its army's flame stays at %d or more" % TRIM_FLOOR,
	},
}

const KINDS := {
	"kingdom": [
		{"id": "banneret", "name": "Banneret", "hp": 16, "attack": 11, "defense": 9, "morale": 10, "cost": 20, "trait": "Shield Wall",
			"line": "A landed knight under his own small banner: the cheapest way to see that a second army does not march unled."},
		{"id": "lord_marshal", "name": "Lord Marshal", "hp": 24, "attack": 11, "defense": 13, "morale": 12, "cost": 50, "trait": BAGGAGE_TRAIN,
			"line": "The Crown's master of roads and wagons. His army mends on the march, wherever it rests a turn."},
	],
	"beasts": [
		{"id": "fang_sworn", "name": "Fang-Sworn", "hp": 20, "attack": 13, "defense": 5, "morale": 10, "cost": 20, "trait": "Berserk",
			"line": "A champion sworn to the blood of the Fang. Cheap, loud, and enough to keep a warband together."},
		{"id": "packmother", "name": "Packmother", "hp": 28, "attack": 13, "defense": 9, "morale": 12, "cost": 45, "trait": LICK_WOUNDS,
			"line": "She feeds the pack from what it kills. An army that wins under her is whole again sooner."},
	],
	"candlewake": [
		{"id": "pallbearer", "name": "Pallbearer", "hp": 14, "attack": 9, "defense": 8, "morale": 10, "cost": 18, "trait": "Pall",
			"line": "It walks behind the host under a wax-stiff pall. It asks little, and the dead follow it."},
		{"id": "wick_trimmer", "name": "Wick-Trimmer", "hp": 20, "attack": 9, "defense": 9, "morale": 12, "cost": 40, "trait": TRIMMED_WICK,
			"line": "It goes from candle to candle with its shears, all night. No flame it tends goes out."},
	],
}
## What the commander each faction already has costs in a game with hired commanders, where it differs from FactionData's price
## (OfficerRules.setup). The 12-22 bench: at 35 the Knight Captain, whose Inspire doubles a leader's morale, won the Crown 62% of
## its duels and the Clans fell to 21% of games of three; so the Captain is dearer and the Clans' leaders cheaper.
## 12-23: with resting and the Pack Feeds in the build the cheap Clans commanders of that first pass (Warchief 30, Fang-Sworn 15,
## Packmother 40) won the Clans 63-67% of their duels, so they are back at their design prices: on Twin Isle, 60 duels a pair, Crown v
## Clans 51% for the Crown, Crown v Candlewake 52%, Clans v Candlewake 60% for the Clans (each about 12 points either way).
const OLD_COSTS := {"knight_captain": 45}
## Caster commanders (12-23, docs/cloud-run-1222-commanders-casters.md; Alex: "spellcaster specific commanders ... the better
## spellcaster they are, the better those spells are"). Only a game with GameState.casters (which needs hired commanders and magic)
## has them. One a people: it casts its people's researched battle spells every round and its rituals, exactly as a mage does
## (MagicRules' caster kind "commander"), at CASTER_MASTERY where a mage has 0; it fights from the second rank, gives its side
## CASTER_MORALE instead of a commander's 2, and commands 3. The Vigil-Keeper also keeps the Vigil in the field: its army's flame
## does not fall on a quiet turn (OfficerRules.keeps_vigil), the ruler's Vigil at the scale of one army.
const CASTER := "Caster"
const CASTER_MASTERY := 1
const CASTER_MORALE := 1
const CASTER_TEXT := "Casts a spell from your spellbook every round instead of attacking, like a mage, and casts your rituals, at mastery +%d where a mage has +0." % CASTER_MASTERY + " Fights from the second rank. Gives its side +%d morale, not a commander's +2." % CASTER_MORALE
const VIGIL_TEXT := " Keeps the Vigil in the field: its army's flame does not fall on a quiet turn. (The ruler's Vigil is another thing: it lifts the flame of every army in the ruler's province.)"
const CASTERS := {
	"kingdom": {"id": "sunstone_magister", "name": "Sunstone Magister", "hp": 16, "attack": 7, "defense": 5, "morale": 10, "cost": 40, "trait": CASTER,
		"line": "An adept of the sunstone who has taken a field command."},
	"beasts": {"id": "briar_seer", "name": "Briar-Seer", "hp": 16, "attack": 7, "defense": 4, "morale": 10, "cost": 40, "trait": CASTER,
		"line": "She reads the thorn and the blood, and the warband follows where she points."},
	"candlewake": {"id": "vigil_keeper", "name": "Vigil-Keeper", "hp": 14, "attack": 7, "defense": 5, "morale": 10, "cost": 40, "trait": CASTER,
		"line": "One who keeps the Vigil in the field: the watch over the flame that the ruler keeps at the Long Vigil."},
}
const KEEPS_VIGIL := "vigil_keeper"
## The Codex line of the commander each faction already has.
const OLD_LINES := {
	"knight_captain": "A captain of the Crown's knights. The line stands straighter while one is behind it.",
	"warchief": "The head of a warband. Every beast and spear in it strikes harder under the Warchief's eye.",
	"lamplighter": "It lights a lamp for every enemy that falls, and the host takes heart from the count.",
}

const NAMES := {
	"kingdom": {
		"address": {"banneret": "Ser %s", "knight_captain": "Ser %s", "lord_marshal": "Marshal %s", "sunstone_magister": "Magister %s"},
		"names": ["Aldric Vane", "Maud Harrow", "Osric Bellamy", "Ysolde Marche", "Godwin Thorpe", "Elsbeth Crane", "Roland Ashby",
			"Hale Wymond", "Edric Stannard", "Linnet Garrow", "Piers Holloway", "Avice Corbet", "Tobias Fenn", "Rohese Dunmore",
			"Lambert Sayle", "Cecily Thackeray", "Warin Lisle", "Emeline Rooke", "Baldric Mowbray", "Sabine Aldous"],
	},
	"beasts": {
		"address": {},
		"names": ["Urska Three-Scars", "Brannoch Greyhide", "Vey of the Low Briar", "Torrun Split-Tusk", "Hesk Longstride",
			"Maruk Bear-Sister", "Odda Red-Paw", "Garn Thornback", "Ilsa Night-Howl", "Krell the Younger", "Sova Ash-Mane",
			"Drogan Half-Ear", "Yrsa Stone-Tooth", "Fenn of the Nine Hounds", "Hrolla Moss-Eye", "Tavik Burr", "Ansa Wolf-Mother",
			"Rukh Briar-Born", "Dagna Cold-Nose", "Morrik Antler"],
	},
	"candlewake": {
		"address": {},
		"names": ["Brother Gutter", "Sister Hush", "Old Snuff", "Brother Tallow-Thumb", "Sister Low-Light", "the Quiet Verger",
			"Brother Drip", "Sister Ember-Last", "Old Wickless", "Brother Ninefold", "Sister Soot", "the Lean Beadle",
			"Brother Sconce", "Sister Smoulder", "Old Candle-End", "Brother Pale", "Sister Noon", "the Bent Sexton",
			"Brother Stub", "Sister Vesper"],
	},
}


## The kinds `faction_id` gains ([] for a faction with none, such as the Free Holds).
static func kinds(faction_id: String) -> Array:
	return KINDS.get(faction_id, [])


static func is_march_trait(trait_id: String) -> bool:
	return MARCH_TRAITS.has(trait_id)
