class_name WaxData
## The wax economy (12-31; docs/design-notes/candlewake-economy-1230.md): the Candlewake live by wax and nothing else. The owner: "Wax should pay
## for literally everything... why would the dead care about gold?" WaxRules reads these numbers. A game plays them when its harvest design
## (GameState.harvest, a DeadData row) names a row here in "wax", so a save is always played by the row it began with: once a row has shipped, a
## changed number is a new row.
##
## A row:
##   "land"        the share of its income, in percent, a province pays them; their capital pays in full
##   "body"        the wax one of the dead gives where it is melted down (their capital, a pillar)
##   "load"        how many of the dead each fighter carries
##   "candle"      the Great Candle's stages: the unspent wax each one takes
##   "pillar"      "cost" wax, "turns" its caster has to stay, "deepens" the turns of Wake it gives its own land and theirs next to it, "loot" the
##                 gold whoever breaks one takes from it
##   "risen"       how many of the dead rise against an invader of Deep Wake; one more from the candle's second stage
##   "snuff"       a rival's answer: "cost" gold, "back" the turns of Wake it takes off, "melts" the wax off the candle
##   "units"       their roster in this game: the horde worse and free, the elites better and dearer
##   "horde"       who the horde is
##   "command"     how many of the horde count as one unit against what a leader commands (OfficerRules): the dead need little telling
##   "lifts"       what each kind of elite does for the whole horde beside it while one of that kind stands: attack, defense, morale. Two of a
##                 kind lift no more than one; different kinds add up
##   "unlit"       the morale a side loses once the last of its elites has fallen with the horde still standing
const RULES := {
	"wax": {
		"land": 65,
		"body": 8,
		"load": 2,
		"candle": [75, 150, 300],
		"pillar": {"cost": 40, "turns": 2, "deepens": 3, "loot": 15},
		"risen": 2,
		"snuff": {"cost": 30, "back": 5, "melts": 10},
		"units": {
			"wickwardens": {"hp": 5, "attack": 7, "defense": 6, "morale": 7},
			"gleaners": {"hp": 7, "attack": 8, "defense": 3, "morale": 5},
			"wax_hounds": {"hp": 9, "attack": 12, "defense": 6, "morale": 10, "cost": 12},
			"tallow_stag": {"hp": 15, "attack": 13, "defense": 6, "morale": 9, "cost": 18},
			"guttering_bear": {"hp": 21, "attack": 13, "defense": 10, "morale": 10, "cost": 24},
			"hundred_wick": {"hp": 30, "attack": 15, "defense": 10, "morale": 11, "cost": 30},
		},
		"horde": ["wickwardens", "gleaners"],
		"command": 3,
		"lifts": {
			"hundred_wick": {"attack": 3},
			"guttering_bear": {"defense": 3},
			"tallow_stag": {"attack": 2},
			"wax_hounds": {"morale": 2},
			"amber_saints": {"defense": 2},
			"pyre_walkers": {"attack": 2},
		},
		"unlit": 5,
	},
}


static func row(rule_id: String) -> Dictionary:
	return RULES.get(rule_id, {})
