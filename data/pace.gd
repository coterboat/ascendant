class_name PaceData
## The pace of play (12-22, docs/cloud-run-1222-pace.md): one table of the numbers that set how fast a game moves, with a preset a
## game picks on the new game screen. Same style as data/forts.gd: const dictionaries only. Two levers, each one a player can read:
##   research   what a node costs, by its kind. The first picks cost the same at every pace (the opening is as brisk as ever);
##              the deep nodes cost more, so the last third of the tree is earned.
##   recruits   how many recruits a fort takes a turn, by its level (FortData.LEVELS): gold turns into armies through forts,
##              so a wide front needs forts, not only a rich capital.
## "quick" is the game as it was before paces, number for number (tests/test_pace.gd holds it to PathData, MagicData and
## FortData), and it is what a game without a pace plays: GameState.pace "" is Quick, so every older save, replay and test keeps
## its numbers. DEFAULT is what the new game screen picks for a new game.
## AscensionRules.node_cost and SiegeRules.recruit_limit read this; nothing else does math on it.

const QUICK := "quick"
const STANDARD := "standard"
const LONG := "long"
## The pace a new game starts at on the new game screen (and the bench plays: tools/autoplay/bench.sh).
const DEFAULT := STANDARD
## The presets, in the picker's order.
const ORDER := [QUICK, STANDARD, LONG]

## Research keys: a path node's kind (PathData: tier1, tier2, oath, transformation), and for the arcana (MagicData.ARCANA)
## "spell_" + its tier (I, II, III) or "mastery". Recruits: by fort level 0-3 (no fort, palisade, keep, citadel).
const PRESETS := {
	"quick": {"name": "Quick", "line": "Quick: the tree is done by the middle of the game, and a citadel takes 8 recruits a turn.",
		"research": {"tier1": 10, "tier2": 15, "oath": 20, "transformation": 30,
			"spell_I": 10, "spell_II": 15, "mastery": 20, "spell_III": 25},
		"recruits": [0, 2, 4, 8]},
	"standard": {"name": "Standard", "line": "Standard: the first picks are as quick, the deep ones cost about twice as much, and a citadel takes 5 recruits a turn.",
		"research": {"tier1": 10, "tier2": 20, "oath": 35, "transformation": 60,
			"spell_I": 10, "spell_II": 20, "mastery": 35, "spell_III": 50},
		"recruits": [0, 2, 3, 5]},
	"long": {"name": "Long", "line": "Long: the deep picks cost nearly three times as much, and a citadel takes 4 recruits a turn.",
		"research": {"tier1": 10, "tier2": 25, "oath": 45, "transformation": 80,
			"spell_I": 10, "spell_II": 25, "mastery": 45, "spell_III": 70},
		"recruits": [0, 2, 3, 4]},
}

## Display only: the pace of the game the screens show (GameScreen and NewGameScreen set it, as RulesCodex.shown_harvest), so
## the Codex and the tooltips that have no game state quote this game's numbers. The rules never read it: they take the pace
## from the state they resolve (GameState.pace).
static var shown: String = ""


## The preset id a stored pace means: "" (a game from before paces) and anything unknown are Quick.
static func resolve(pace: String) -> String:
	return pace if PRESETS.has(pace) else QUICK


static func exists(pace: String) -> bool:
	return PRESETS.has(pace)


static func row(pace: String) -> Dictionary:
	return PRESETS[resolve(pace)]


## "Quick", "Standard", "Long".
static func pace_name(pace: String) -> String:
	return String(row(pace).name)


## What a node of research key `key` costs at `pace`, or `fallback` (the node's own cost) for a key the table doesn't price.
static func research_cost(pace: String, key: String, fallback: int) -> int:
	return int(Dictionary(row(pace).research).get(key, fallback))


## The research key of a node row (PathData's or MagicData.ARCANA's).
static func research_key(node: Dictionary) -> String:
	var kind := String(node.get("kind", ""))
	return "spell_%s" % String(node.get("tier", "")) if kind == "spell" else kind


## How many recruits a fort of `level` takes a turn at `pace` (0 for no fort or a level out of range).
static func recruits(pace: String, level: int) -> int:
	var by_level: Array = row(pace).recruits
	return int(by_level[level]) if level >= 0 and level < by_level.size() else 0
