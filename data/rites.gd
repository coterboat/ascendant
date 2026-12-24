class_name RiteData
## The Ascension's numbers and names (12-23, docs/cloud-run-1223-ending.md; rules: RiteRules). Data only. Names are proposals for the owner.

## How a game ends (GameState.ending): "" by land or the last standing, as it ships; "ascension" by the rite.
const LAND := ""
const ASCENSION := "ascension"
const ENDINGS := [LAND, ASCENSION]
const ENDING_NAMES := {LAND: "Ending: conquest", ASCENSION: "Ending: Ascension"}
const ENDING_HELP := {
	LAND: "The game as it ships: take your rival's capital and you win. In a game of three the last one standing wins, or whoever holds two thirds of the land (\"Win by land\").",
	ASCENSION: "Land alone does not win. A ruler who holds half the land, or has finished their path, may begin the Ascension at a Noonmark. Everyone is told, everyone sees the countdown, and everyone can come and break it. The Noonmarks wake on a turn told from the start; nobody can begin before it. Taking the last rival capital still wins.",
}
## What a new game starts on.
const DEFAULT := LAND

## Turns the rite takes: on a map of at most SMALL_MAP provinces, and on a larger one.
const SMALL_MAP := 20
const TURNS_SMALL := 6
const TURNS_LARGE := 8
## The Noonmarks sleep until this turn: nobody may begin before it, however early they earned it (a fresh player ended a game on turn 16
## by finishing a path on turn 8). WAKE_NOTICE turns ahead it is said under the rivals.
const WAKE_SMALL := 14
const WAKE_LARGE := 20
const WAKE_NOTICE := 5
## Every rite that was broken, whoever held it, has loosened the day: the next one begun takes a turn less, never under this many.
const TURNS_LEAST := 4
## The share of the provinces that earns it (rounded up).
const LAND_NUM := 1
const LAND_DEN := 2
## The part of the ascending faction's gold a turn that goes into the ground while the rite runs, in percent.
const GOLD_PERCENT := 50
## Turns after a broken rite before that faction may begin another.
const REST := 6
## The Free Holds march on the place every MARCH_EVERY turns of the rite; each march is this percent of the ascender's own fighters
## (the last figure again for any march after it), and at least MARCH_LEAST.
const MARCH_EVERY := 2
const MARCH_PERCENT := [10, 15, 20, 25]
const MARCH_LEAST := 4
## The march's fighters, dealt in this order, over and over, with a captain at their head.
const MARCH_UNITS := ["free_spears", "hill_slingers", "wildkin"]

## Each faction's rite: its name, what its people want of the day, and its own strength in it (one rule, three faces).
const RITES := {
	"kingdom": {"name": "the Oath of Noon", "wants": "noon forever", "ends": "The sun climbs to noon and is nailed there.",
		"line": "Each turn 2 Spearmen come to the place to swear the oath, and stay.", "sworn": 2, "sworn_unit": "spearmen"},
	"beasts": {"name": "the Long Hunt", "wants": "a night without end", "ends": "The sun goes down behind the woods, and the hunt begins.",
		"line": "A turn the Clans beat a rival's host of 6 fighters or more, anywhere, counts twice.", "won": 1},
	"candlewake": {"name": "the Last Vigil", "wants": "death finished", "ends": "The sun gutters like a wick, and the dead lie down at last.",
		"line": "Their flames at the place burn full, and do not burn down.", "flame": true},
}
## The smallest rival host whose defeat hastens the Long Hunt: scouts and stragglers do not feed it.
const HUNT_LEAST := 6
const PLAIN_RITE := {"name": "the Ascension", "wants": "the day settled", "ends": "The day is settled.", "line": ""}


static func rite(faction_id: String) -> Dictionary:
	return RITES.get(faction_id, PLAIN_RITE)


static func is_ending(id: String) -> bool:
	return ENDINGS.has(id)
