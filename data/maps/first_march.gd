## The First March (12-23, docs/cloud-run-1223-firstgame.md): the small fixed map of the guided first games (data/first_game.gd,
## rules/first_game_setup.gd). Seven provinces in a row of diamonds, two capitals four moves apart, one fort in the middle:
##
##            larkrise              briarfold
##   crownkeep          oldwatch              fangridge
##            millbrook             ashmoor
##
## It is not in MapRegistry.ids(), so no picker offers it: a game is on it only when a guided game starts it. Like every hand-made
## map it is data only; nothing about a rule or a number of the game changes on it.
extends RefCounted

const ID := "first_march"
const NAME := "The First March"
const DESCRIPTION := "The small map of the guided first games: seven provinces, one fort in the middle, and a rival's capital at the far end."

const PROVINCES: Array[Dictionary] = [
	{"id": "crownkeep", "name": "Crownkeep", "terrain": "plains", "income": 12, "neighbors": ["larkrise", "millbrook"], "is_capital": true, "has_fort": true},
	{"id": "larkrise", "name": "Larkrise", "terrain": "hills", "income": 5, "neighbors": ["crownkeep", "millbrook", "oldwatch"], "is_capital": false, "has_fort": false},
	{"id": "millbrook", "name": "Millbrook", "terrain": "plains", "income": 6, "neighbors": ["crownkeep", "larkrise", "oldwatch"], "is_capital": false, "has_fort": false},
	{"id": "oldwatch", "name": "Oldwatch", "terrain": "hills", "income": 6, "neighbors": ["larkrise", "millbrook", "briarfold", "ashmoor"], "is_capital": false, "has_fort": true},
	{"id": "briarfold", "name": "Briarfold", "terrain": "forest", "income": 5, "neighbors": ["oldwatch", "fangridge"], "is_capital": false, "has_fort": false},
	{"id": "ashmoor", "name": "Ashmoor", "terrain": "plains", "income": 6, "neighbors": ["oldwatch", "fangridge"], "is_capital": false, "has_fort": false},
	{"id": "fangridge", "name": "Fangridge", "terrain": "plains", "income": 12, "neighbors": ["briarfold", "ashmoor"], "is_capital": true, "has_fort": true},
]

const POSITIONS := {
	"crownkeep": Vector2(130, 300),
	"larkrise": Vector2(305, 170),
	"millbrook": Vector2(305, 430),
	"oldwatch": Vector2(480, 300),
	"briarfold": Vector2(660, 150),
	"ashmoor": Vector2(660, 450),
	"fangridge": Vector2(830, 300),
}
const BOARD := Vector2(960, 600)
