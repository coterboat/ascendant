class_name DefenseData
## Province defense (12-22, the owner's ask while playing: "a way to spend a little bit of gold to get static defense in a
## region. It should also slowly build up over time to a certain level"). The numbers every rule, forecast, codex line and
## screen reads. Pure data, like data/forts.gd. The rules are DefenseRules; only a game with GameState.defense uses any of it.
##
## Every province a faction owns keeps a levy: `level` weak defenders who never leave it. A level is one fighter.

## The level a province reaches by itself, and the most gold can raise it to.
const NATURAL := 2
const CAP := 4
## Turns in a row with nothing happening there (no battle, no enemy army) for one level of natural growth.
const GROW_TURNS := 3
## Gold for one level, and how many levels one province can be raised in a turn.
const COST := 5
const RAISES_A_TURN := 1
## The level of land a faction owns when the game starts.
const START := NATURAL
## What a viewer who can't see a province assumes its level is (a view carries UNKNOWN there).
const UNKNOWN := -1

## A transient levy's army id is this prefix and its province's id ("levy-stonegate"). It is never in GameState.armies.
const ARMY_PREFIX := "levy-"

## One levy fighter. Attack is odd and defense a multiple of 4, as FactionData's breakpoint rules ask.
const STATS := {"hp": 6, "attack": 7, "defense": 4, "morale": 7}

## The stronger levy (GameState.defense_strong, off; the owner after the first bench: "we just need to make levies better"): a fighter
## of a trained regular's grade, so four of them holding the ground are near a starting army in defense, and two beat a lone raider.
const STRONG_STATS := {"hp": 10, "attack": 9, "defense": 8, "morale": 10}

## Each faction's own levy: what the province's levy is called ("the Stonegate Watch") and its fighters. "trait" is a battle trait
## all its fighters carry, "" for none. 12-22 bench: with each faction's basic troop's trait (Shield Wall, Berserk, Pall) the Clans
## won 17% of games of three and the Candlewake 46%: Berserk does nothing for a 6 hit point fighter, the other two work from the
## first blow. So every levy is the same in battle until a twist is found that is worth the same to each. A faction without a row
## gets DEFAULT.
const LEVIES := {
	"kingdom": {"id": "levy_watch", "name": "Watch", "unit": "Watchmen", "trait": "",
		"text": "Townsfolk with spears and a horn, who keep the gate while the army is away."},
	"beasts": {"id": "levy_hearthkin", "name": "Hearthkin", "unit": "Hearthkin", "trait": "",
		"text": "The old, the young and the lamed of the clan, who fight for the den they sleep in."},
	"candlewake": {"id": "levy_tapers", "name": "Tapers", "unit": "Tapers", "trait": "",
		"text": "The keepers of the candles left burning in every window, hard to see through their own smoke."},
}
const DEFAULT := {"id": "levy_folk", "name": "Levy", "unit": "Levies", "trait": "", "text": "Local folk with what they have to hand."}


## The levy row of `faction_id`.
static func row(faction_id: String) -> Dictionary:
	return LEVIES.get(faction_id, DEFAULT)


## "Watch": what `faction_id` calls a province's levy.
static func levy_name(faction_id: String) -> String:
	return String(row(faction_id).name)


## True for the id of a transient levy army.
static func is_levy(army_id: String) -> bool:
	return army_id.begins_with(ARMY_PREFIX)


## Every levy unit type id.
static func type_ids() -> Array:
	var out := [String(DEFAULT.id)]
	for fid in LEVIES:
		out.append(String(LEVIES[fid].id))
	return out
