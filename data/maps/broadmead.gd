## Broadmead (12-23, docs/cloud-run-1222-neutrals.md): a fixed test map for three of a different shape from Noonfork and Highnoon: wide
## open. Highnoon's 28 points with twelve more roads (51), every province small (4 to 6 gold) and held by a small Free Hold or a
## Toll Company, no fort but the capitals, and nothing strong anywhere except the middle: Richmead, plains 12, a High Noonmark
## under the biggest Noonwatch. So land changes hands early and often and there are no chokepoints: the opposite of Longmarch.
## Capitals are 6 moves apart. It names its own holders and prizes (NeutralData).
extends RefCounted

const ID := "broadmead"
const NAME := "Broadmead"
const DESCRIPTION := "A wide open map for three: 28 small, poor provinces with roads every way, no forts but the capitals, weak holders everywhere, and one rich province in the middle under the only strong guard."

const PROVINCES: Array[Dictionary] = [
	{"id": "crownkeep", "name": "Crownkeep", "terrain": "plains", "income": 12, "neighbors": ["larkmead", "kingslea", "goldlea"], "is_capital": true, "has_fort": true},
	{"id": "larkmead", "name": "Larkmead", "terrain": "hills", "income": 5, "neighbors": ["crownkeep", "highlea", "kingslea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "goldlea", "name": "Goldlea", "terrain": "plains", "income": 5, "neighbors": ["crownkeep", "oakenlea", "kingslea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "kingslea", "name": "Kingslea", "terrain": "plains", "income": 4, "neighbors": ["crownkeep", "stillmead", "larkmead", "goldlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "highlea", "name": "Highlea", "terrain": "forest", "income": 5, "neighbors": ["larkmead", "stairmead", "midmead", "stillmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "oakenlea", "name": "Oakenlea", "terrain": "forest", "income": 5, "neighbors": ["goldlea", "sunmead", "hollowmead", "stillmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "stillmead", "name": "Stillmead", "terrain": "plains", "income": 4, "neighbors": ["kingslea", "hollowmead", "midmead", "highlea", "oakenlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "hollowmead", "name": "Hollowmead", "terrain": "hills", "income": 6, "neighbors": ["oakenlea", "ravenlea", "stillmead", "wolfmead", "richmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "sunmead", "name": "Sunmead", "terrain": "hills", "income": 5, "neighbors": ["oakenlea", "ravenlea"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "fangridge", "name": "Fangridge", "terrain": "plains", "income": 12, "neighbors": ["grimmead", "boarlea", "redlea"], "is_capital": true, "has_fort": true},
	{"id": "grimmead", "name": "Grimmead", "terrain": "hills", "income": 5, "neighbors": ["fangridge", "ravenlea", "boarlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "redlea", "name": "Redlea", "terrain": "plains", "income": 5, "neighbors": ["fangridge", "bramblelea", "boarlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "boarlea", "name": "Boarlea", "terrain": "plains", "income": 4, "neighbors": ["fangridge", "wolfmead", "grimmead", "redlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "ravenlea", "name": "Ravenlea", "terrain": "forest", "income": 5, "neighbors": ["grimmead", "sunmead", "hollowmead", "wolfmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "bramblelea", "name": "Bramblelea", "terrain": "forest", "income": 5, "neighbors": ["redlea", "pourmead", "threemead", "wolfmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "wolfmead", "name": "Wolfmead", "terrain": "plains", "income": 4, "neighbors": ["boarlea", "threemead", "hollowmead", "ravenlea", "bramblelea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "threemead", "name": "Threemead", "terrain": "hills", "income": 6, "neighbors": ["bramblelea", "ashlea", "wolfmead", "candlemead", "richmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "pourmead", "name": "Pourmead", "terrain": "hills", "income": 5, "neighbors": ["bramblelea", "ashlea"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "vigilmere", "name": "Vigilmere", "terrain": "plains", "income": 12, "neighbors": ["chimemead", "waxlea", "palelea"], "is_capital": true, "has_fort": true, "home": "candlewake"},
	{"id": "chimemead", "name": "Chimemead", "terrain": "hills", "income": 5, "neighbors": ["vigilmere", "ashlea", "waxlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "palelea", "name": "Palelea", "terrain": "plains", "income": 5, "neighbors": ["vigilmere", "gloamlea", "waxlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "waxlea", "name": "Waxlea", "terrain": "plains", "income": 4, "neighbors": ["vigilmere", "candlemead", "chimemead", "palelea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "ashlea", "name": "Ashlea", "terrain": "forest", "income": 5, "neighbors": ["chimemead", "pourmead", "threemead", "candlemead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "gloamlea", "name": "Gloamlea", "terrain": "forest", "income": 5, "neighbors": ["palelea", "stairmead", "midmead", "candlemead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "candlemead", "name": "Candlemead", "terrain": "plains", "income": 4, "neighbors": ["waxlea", "midmead", "threemead", "ashlea", "gloamlea"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "midmead", "name": "Midmead", "terrain": "hills", "income": 6, "neighbors": ["gloamlea", "highlea", "candlemead", "stillmead", "richmead"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "stairmead", "name": "Stairmead", "terrain": "hills", "income": 5, "neighbors": ["gloamlea", "highlea"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "richmead", "name": "Richmead", "terrain": "plains", "income": 12, "neighbors": ["hollowmead", "threemead", "midmead"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "high_noon"},
]

## The three thirds, each type of province by id, in the order the wheel turns (third k is third 0 turned k * 120 degrees).
const THIRDS: Array[Dictionary] = [
	{"cap": "crownkeep", "L": "larkmead", "R": "goldlea", "B": "kingslea", "F": "highlea", "S": "oakenlea", "M": "stillmead", "I": "hollowmead", "P": "sunmead"},
	{"cap": "fangridge", "L": "grimmead", "R": "redlea", "B": "boarlea", "F": "ravenlea", "S": "bramblelea", "M": "wolfmead", "I": "threemead", "P": "pourmead"},
	{"cap": "vigilmere", "L": "chimemead", "R": "palelea", "B": "waxlea", "F": "ashlea", "S": "gloamlea", "M": "candlemead", "I": "midmead", "P": "stairmead"},
]
const HUB := "richmead"

## Where each type sits in its third: Vector2(radius, degrees off the third's axis), a capital at 1. Highnoon's board.
const SHAPE := {"cap": Vector2(1.0, 0.0), "L": Vector2(0.81, -19.0), "R": Vector2(0.81, 19.0), "B": Vector2(0.69, 0.0), "F": Vector2(0.6, -36.0), "S": Vector2(0.6, 36.0), "M": Vector2(0.42, 0.0), "I": Vector2(0.3, 60.0), "P": Vector2(0.74, 60.0)}
const BOARD := Vector2(1070, 860)
const CENTRE := Vector2(535, 470)
const SCALE := Vector2(465, 430)
const AXIS_DEG := -90.0
const EXTENT := Vector2(1300, 1060)
