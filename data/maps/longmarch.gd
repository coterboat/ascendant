## Longmarch (12-23, docs/cloud-run-1222-neutrals.md): a fixed test map for three of a different shape from Noonfork and Highnoon: a
## ring with no middle, 21 provinces, each third alike (MapRegistry turns one third twice). Each player has two fronts. The only
## road between two neighbours runs through one gate (X: hills 8, the map's only forts beside the capitals, a Hearth Town), so
## capitals are 6 moves apart and every war is fought at a chokepoint. The middle of the land is high ground no road crosses.
## Each third: capital plains 12; L1 hills 6 (a Toll Company) -> L2 forest 7 (a Wildkin Den) -> the gate before it; R1 plains 9 (a
## rich Free Hold) -> R2 hills 6 (a Free Hold) -> its own gate; H forest 6 behind the capital, a Noonmark under its Noonwatch: a
## prize that is each player's own to break, not contested. It names its own holders and prizes (NeutralData).
extends RefCounted

const ID := "longmarch"
const NAME := "Longmarch"
const DESCRIPTION := "A long map for three with no middle: 21 provinces in a ring. Each player has two fronts, and the only road to each neighbour runs through one walled gate town, six moves from capital to capital. Each player's Noonmark lies behind their own capital."

const PROVINCES: Array[Dictionary] = [
	{"id": "crownkeep", "name": "Crownkeep", "terrain": "plains", "income": 12, "neighbors": ["lowlark", "goldrow", "kingsnoon"], "is_capital": true, "has_fort": true},
	{"id": "lowlark", "name": "Lowlark", "terrain": "hills", "income": 6, "neighbors": ["crownkeep", "alderdeep", "kingsnoon"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "goldrow", "name": "Goldrow", "terrain": "plains", "income": 9, "neighbors": ["crownkeep", "stonerow", "kingsnoon"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "alderdeep", "name": "Alderdeep", "terrain": "forest", "income": 7, "neighbors": ["lowlark", "westgate"], "is_capital": false, "has_fort": false, "hold": "den"},
	{"id": "stonerow", "name": "Stonerow", "terrain": "hills", "income": 6, "neighbors": ["goldrow", "northgate"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "kingsnoon", "name": "Kingsnoon", "terrain": "forest", "income": 6, "neighbors": ["crownkeep", "lowlark", "goldrow"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "noonmark"},
	{"id": "northgate", "name": "Northgate", "terrain": "hills", "income": 8, "neighbors": ["stonerow", "briardeep"], "is_capital": false, "has_fort": true, "hold": "town"},
	{"id": "fangridge", "name": "Fangridge", "terrain": "plains", "income": 12, "neighbors": ["grimlow", "redrow", "fangnoon"], "is_capital": true, "has_fort": true},
	{"id": "grimlow", "name": "Grimlow", "terrain": "hills", "income": 6, "neighbors": ["fangridge", "briardeep", "fangnoon"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "redrow", "name": "Redrow", "terrain": "plains", "income": 9, "neighbors": ["fangridge", "tuskrow", "fangnoon"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "briardeep", "name": "Briardeep", "terrain": "forest", "income": 7, "neighbors": ["grimlow", "northgate"], "is_capital": false, "has_fort": false, "hold": "den"},
	{"id": "tuskrow", "name": "Tuskrow", "terrain": "hills", "income": 6, "neighbors": ["redrow", "southgate"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "fangnoon", "name": "Fangnoon", "terrain": "forest", "income": 6, "neighbors": ["fangridge", "grimlow", "redrow"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "noonmark"},
	{"id": "southgate", "name": "Southgate", "terrain": "hills", "income": 8, "neighbors": ["tuskrow", "gloamdeep"], "is_capital": false, "has_fort": true, "hold": "town"},
	{"id": "vigilmere", "name": "Vigilmere", "terrain": "plains", "income": 12, "neighbors": ["chimelow", "palerow", "vigilnoon"], "is_capital": true, "has_fort": true, "home": "candlewake"},
	{"id": "chimelow", "name": "Chimelow", "terrain": "hills", "income": 6, "neighbors": ["vigilmere", "gloamdeep", "vigilnoon"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "palerow", "name": "Palerow", "terrain": "plains", "income": 9, "neighbors": ["vigilmere", "waxrow", "vigilnoon"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "gloamdeep", "name": "Gloamdeep", "terrain": "forest", "income": 7, "neighbors": ["chimelow", "southgate"], "is_capital": false, "has_fort": false, "hold": "den"},
	{"id": "waxrow", "name": "Waxrow", "terrain": "hills", "income": 6, "neighbors": ["palerow", "westgate"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "vigilnoon", "name": "Vigilnoon", "terrain": "forest", "income": 6, "neighbors": ["vigilmere", "chimelow", "palerow"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "noonmark"},
	{"id": "westgate", "name": "Westgate", "terrain": "hills", "income": 8, "neighbors": ["waxrow", "alderdeep"], "is_capital": false, "has_fort": true, "hold": "town"},
]

## The three thirds, each type of province by id, in the order the wheel turns (third k is third 0 turned k * 120 degrees).
const THIRDS: Array[Dictionary] = [
	{"cap": "crownkeep", "L1": "lowlark", "R1": "goldrow", "L2": "alderdeep", "R2": "stonerow", "H": "kingsnoon", "X": "northgate"},
	{"cap": "fangridge", "L1": "grimlow", "R1": "redrow", "L2": "briardeep", "R2": "tuskrow", "H": "fangnoon", "X": "southgate"},
	{"cap": "vigilmere", "L1": "chimelow", "R1": "palerow", "L2": "gloamdeep", "R2": "waxrow", "H": "vigilnoon", "X": "westgate"},
]

## Where each type sits in its third: Vector2(radius, degrees off the third's axis), a capital at 1. Highnoon's board.
const SHAPE := {"cap": Vector2(1.0, 0.0), "L1": Vector2(0.95, -22.0), "R1": Vector2(0.95, 22.0), "L2": Vector2(0.8, -42.0), "R2": Vector2(0.8, 42.0), "H": Vector2(0.62, 0.0), "X": Vector2(0.66, 60.0)}
const BOARD := Vector2(1070, 860)
const CENTRE := Vector2(535, 470)
const SCALE := Vector2(465, 430)
const AXIS_DEG := -90.0
const EXTENT := Vector2(1300, 1060)
