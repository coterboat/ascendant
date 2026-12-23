class_name PaceData
## The pace of play (12-22, docs/cloud-run-1222-pace.md): one table of the numbers that set how fast a game moves, with a preset a
## game picks on the new game screen. Same style as data/forts.gd: const dictionaries only. Two levers, each one a player can read:
##   research   what a node costs, by its kind. The first picks cost the same at every pace (the opening is as brisk as ever);
##              the deep nodes cost more, so the last third of the tree is earned. Standard keeps the whole path at Quick's
##              prices and puts the weight on the spells: computer games are decided around turn 12-16, just when the
##              transformation lands, and a transformation three turns later gave the Crown 58% of 48 games of three (the log).
##   recruits   how many recruits a fort takes a turn, by its level (FortData.LEVELS): gold turns into armies through forts,
##              so a wide front needs forts, not only a rich capital. Only Long uses it: at Standard a citadel's 5 and a keep's 3
##              slowed nothing in computer games and cost the Clans 5 points of games of three (the log), so Standard's forts
##              take what Quick's do.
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
	"quick": {"name": "Quick",
		"research": {"tier1": 10, "tier2": 15, "oath": 20, "transformation": 30,
			"spell_I": 10, "spell_II": 15, "mastery": 20, "spell_III": 25},
		"recruits": [0, 2, 4, 8]},
	"standard": {"name": "Standard",
		"research": {"tier1": 10, "tier2": 15, "oath": 20, "transformation": 30,
			"spell_I": 10, "spell_II": 20, "mastery": 35, "spell_III": 55},
		"recruits": [0, 2, 4, 8]},
	"long": {"name": "Long",
		"research": {"tier1": 10, "tier2": 20, "oath": 30, "transformation": 50,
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


## The research a faction can spend in all at `pace`: the 6 path nodes it can finish (one side of the fork) and its arcana (both
## schools, with the one greater working its Oath leaves open).
static func tree_total(pace: String) -> int:
	var r: Dictionary = row(pace).research
	return 2 * int(r.tier1) + 2 * int(r.tier2) + int(r.oath) + int(r.transformation) \
		+ 2 * (int(r.spell_I) + int(r.spell_II) + int(r.mastery)) + int(r.spell_III)


## The pace in one line, from its own numbers: "Standard: the whole tree costs 285 research (a transformation 30, a greater
## working 55); a citadel takes 8 recruits a turn."
static func line(pace: String) -> String:
	return "%s: the whole tree costs %d research (a transformation %d, a greater working %d); a citadel takes %d recruits a turn." % [
		pace_name(pace), tree_total(pace), research_cost(pace, "transformation", 0), research_cost(pace, "spell_III", 0), recruits(pace, 3)]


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
