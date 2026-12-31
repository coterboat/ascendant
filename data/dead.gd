class_name DeadData
## The harvest designs tried on 12-22 (docs/cloud-run-1222-harvest.md): how the Candlewake take soldiers from the fallen. Each row is
## one whole design behind its own switch: a game names the row it plays in GameState.harvest ("" is the game as it ships: Half-Death's
## Harvest of 1 or 2 a won battle, design/CANDLEWAKE.md §4.2). The name is a field of the game's state, saved only when set, so a
## save or a replay always goes through the rule it was played with, and a game without one saves as it always did. DeadRules
## (rules/dead_rules.gd) holds the rules that read these numbers.
##
## Whichever row is on, the dead are the LIVING that fell: every regular and commander of any other side, the Free Holds' too. The
## Candlewake's own are spent wax and leave no body; rulers and summoned creatures leave none either.
##
## A row:
##   "name", "short"   as players read it: the rule's name, and the whole rule in one line (the new game screen, the primer)
##   "unit"            the roster id the dead rise as
##   "per"             (a rule that raises at once) one rises for every this many dead of a battle the Candlewake won
##   "ruler_per"       ...where Half-Death fought, by its ability rank
##   "abroad"          ...true: only where the army beat a rival player, in a province the Candlewake don't own
##   "beside"          ...true: Half-Death's own Harvest goes on as the game ships it, and this comes on top
##   "lie"             (a rule where the dead stay) the turns the dead lie before they are gone; each new battle there starts it again
##   "raise"           ...how many rise in a province in one turn, where an army of the Candlewake ends the turn
##   "ruler_raise"     ...how many more where Half-Death stands, by its ability rank
##   "quiet"           ...true: they rise only in a turn with no battle there, as they are buried only in one
##   "hands"           ...true: of "raise", no more than one for every fighter of theirs that ends the turn there (a scout left behind raises one)
##   "keep_stage"      ...the stage of the Candlewake's own mark at which the dead of a province keep for good (absent: they fade there too)
##   "cost"            ...the gold each one that rises costs, paid as it rises: only as many rise as the treasury can pay
##   "dear"            ...one gold more for each body for every this many fighters in all the raiser's armies as the turn begins (absent: "cost" is the price for good)
##   "second"          ...{"unit", "every"}: one in "every" of those that rise together rises as this unit instead (Gleaners, where they can't be bought either), so the scouts and
##                     the upgrades that name them still have someone to be about
##   "no_buy"          the roster ids that can't be recruited for gold under this rule: they only rise
##   "levy"            how many more rise a turn with Tallow Levy, whose cheaper Wickwardens mean nothing where none can be bought
##   "wax"             the wax economy played with it (a WaxData row, WaxRules): their income, their roster, the Great Candle, pillars
##   "risen"           changes to MarkData's "risen" row (the dead of the Wake's own land), or absent for none
const RULES := {
	# (a) "if it's too low, just give them more after a battle"
	"reaping": {
		"name": "the Reaping",
		"short": "Every battle the Candlewake win raises Wickwardens from the enemy dead, more where Half-Death fights.",
		"unit": "wickwardens",
		"per": 3,
		"ruler_per": [2, 2, 1, 1],
	},
	# 12-23: the Candlewake read low in games of three once the Clans mended (7 of 30 on each map), with as much land, gold and army as their rivals: what
	# they lacked was a won battle that pays. Only against a rival, only on land that isn't theirs, so it rewards marching and never sitting.
	"taken": {
		"name": "the Taken Field",
		"short": "Any Candlewake army that beats a rival on land the Candlewake don't own raises Wickwardens from the enemy dead. Half-Death's Harvest is as it was.",
		"unit": "wickwardens",
		"per": 4,
		"abroad": true,
		"beside": true,
	},
	# (b) "have corpses stay around and use those as resources"
	"unburied": {
		"name": "the Unburied",
		"short": "The fallen of every battle lie where they fell. The Candlewake raise them, for a little gold, by ending a quiet turn there, a rival buries them the same way, and Wickwardens can't be bought.",
		"unit": "wickwardens",
		"lie": 3,
		"quiet": true,
		"hands": true,
		"raise": 3,
		"ruler_raise": [1, 1, 2, 2],
		"cost": 4,
		"no_buy": ["wickwardens"],
		"levy": 1,
	},
	# (c) "they can't recruit and they can only raise"
	"procession": {
		"name": "the Procession",
		"short": "The Candlewake can't buy Wickwardens or Gleaners: their line only rises, for a little gold, from the dead of every battle.",
		"unit": "wickwardens",
		"lie": 3,
		"quiet": true,
		"hands": true,
		"raise": 4,
		"ruler_raise": [2, 2, 3, 3],
		"cost": 4,
		"second": {"unit": "gleaners", "every": 3},
		"no_buy": ["wickwardens", "gleaners"],
		"levy": 1,
	},
	# (c) again, against the choice that fades by turn 7 (all three fresh players): the whole host counts, so a small second army that walks
	# behind the first to collect pays the same price. Every other number is the Procession's.
	"procession_dear": {
		"name": "the Procession, dearer as you grow",
		"short": "The Procession, and each of the dead costs more to raise the bigger the Candlewake's host is.",
		"unit": "wickwardens",
		"lie": 3,
		"quiet": true,
		"hands": true,
		"raise": 4,
		"ruler_raise": [2, 2, 3, 3],
		"cost": 4,
		"dear": 10,
		"second": {"unit": "gleaners", "every": 3},
		"no_buy": ["wickwardens", "gleaners"],
		"levy": 1,
	},
	# 12-31, the wax economy (WaxData): "basic troops should be like really trash, but they should be free". Weak, free, and more of them.
	"procession_wax": {
		"name": "the Procession, for wax",
		"short": "The Candlewake's line rises free from the dead of every battle, and is worth little without something great beside it.",
		"unit": "wickwardens",
		"lie": 3,
		"quiet": true,
		"hands": true,
		"raise": 8,
		"ruler_raise": [2, 2, 3, 3],
		"second": {"unit": "gleaners", "every": 3},
		"no_buy": ["wickwardens", "gleaners"],
		"levy": 2,
		"risen": {"every": 2, "count": 2},
		"wax": "wax",
	},
}


static func row(rule_id: String) -> Dictionary:
	return RULES.get(rule_id, {})
