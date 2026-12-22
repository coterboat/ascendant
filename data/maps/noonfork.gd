## Noonfork: a map made for three (the owner's ask, docs/cloud-run-1209.md "12-09 (evening)"). Three capitals round a ring of three
## middle provinces, and every third of the map alike: the registry (MapRegistry) rotates one third twice to place the other two.
## Each third, in its capital's turn round the map (the Crown's at the top, the Clans' at the lower right, the third, made for the
## Candlewake, at the lower left), is the old map's half laid on a wheel:
##   capital  plains 12, a citadel; two roads out:  L hills 6 -> F the fort, hills 8 -> M forest 6 (the middle ring)
##                                                  R plains 9 -> S forest 7 -> M
##   S of one third touches F of the next one round (the seams), and the three M touch each other (the contested middle).
## So each capital is 5 moves from each rival (along a seam: capital, R, S, the rival's F and L, their capital), 3 from the middle
## ring's nearest province and 2 from its own fort, and each third earns 48 gold a turn on the same terrain (2 plains, 2 hills, 2
## forest). tests/test_maps.gd checks all of it from the rows. Ids `crownkeep` and `fangridge` are the Crown's and the Clans' fixed
## capitals (FactionData); `vigilmere` names its "home" faction, the Candlewake (FactionData.capitals_for seats them there first).
## With two players the third capital stands free: nobody's capital, a citadel with 12 gold, held by a Free Holds garrison in a
## game with independents and empty otherwise (GameState.setup_independents).
extends RefCounted

const ID := "noonfork"
const NAME := "Noonfork"
const DESCRIPTION := "Made for three: three capitals round a contested middle, every third of the map alike. With two players, two of its capitals are seated and the third is a free citadel anyone can take."

const PROVINCES: Array[Dictionary] = [
	# id, name, terrain (plains/forest/hills), income, neighbors (ids), is_capital, has_fort; a capital's "home" is the faction
	# that sits there first when its row names no capital of its own (FactionData.capitals_for)
	{"id": "crownkeep", "name": "Crownkeep", "terrain": "plains", "income": 12, "neighbors": ["larkhill", "goldmead"], "is_capital": true, "has_fort": true},
	{"id": "larkhill", "name": "Larkhill", "terrain": "hills", "income": 6, "neighbors": ["crownkeep", "highgate"], "is_capital": false, "has_fort": false},
	{"id": "goldmead", "name": "Goldmead", "terrain": "plains", "income": 9, "neighbors": ["crownkeep", "oakenshaw"], "is_capital": false, "has_fort": false},
	{"id": "highgate", "name": "Highgate", "terrain": "hills", "income": 8, "neighbors": ["larkhill", "hollowcross", "gloamwood"], "is_capital": false, "has_fort": true},
	{"id": "oakenshaw", "name": "Oakenshaw", "terrain": "forest", "income": 7, "neighbors": ["goldmead", "hollowcross", "ravenhold"], "is_capital": false, "has_fort": false},
	{"id": "hollowcross", "name": "Hollowcross", "terrain": "forest", "income": 6, "neighbors": ["highgate", "oakenshaw", "threeways", "midfold"], "is_capital": false, "has_fort": false},
	{"id": "fangridge", "name": "Fangridge", "terrain": "plains", "income": 12, "neighbors": ["grimtor", "redfallow"], "is_capital": true, "has_fort": true},
	{"id": "grimtor", "name": "Grimtor", "terrain": "hills", "income": 6, "neighbors": ["fangridge", "ravenhold"], "is_capital": false, "has_fort": false},
	{"id": "redfallow", "name": "Redfallow", "terrain": "plains", "income": 9, "neighbors": ["fangridge", "bramblewood"], "is_capital": false, "has_fort": false},
	{"id": "ravenhold", "name": "Ravenhold", "terrain": "hills", "income": 8, "neighbors": ["oakenshaw", "grimtor", "threeways"], "is_capital": false, "has_fort": true},
	{"id": "bramblewood", "name": "Bramblewood", "terrain": "forest", "income": 7, "neighbors": ["redfallow", "threeways", "ashgate"], "is_capital": false, "has_fort": false},
	{"id": "threeways", "name": "Threeways", "terrain": "forest", "income": 6, "neighbors": ["hollowcross", "ravenhold", "bramblewood", "midfold"], "is_capital": false, "has_fort": false},
	{"id": "vigilmere", "name": "Vigilmere", "terrain": "plains", "income": 12, "neighbors": ["chimehill", "paleford"], "is_capital": true, "has_fort": true, "home": "candlewake"},
	{"id": "chimehill", "name": "Chimehill", "terrain": "hills", "income": 6, "neighbors": ["vigilmere", "ashgate"], "is_capital": false, "has_fort": false},
	{"id": "paleford", "name": "Paleford", "terrain": "plains", "income": 9, "neighbors": ["vigilmere", "gloamwood"], "is_capital": false, "has_fort": false},
	{"id": "ashgate", "name": "Ashgate", "terrain": "hills", "income": 8, "neighbors": ["bramblewood", "chimehill", "midfold"], "is_capital": false, "has_fort": true},
	{"id": "gloamwood", "name": "Gloamwood", "terrain": "forest", "income": 7, "neighbors": ["paleford", "midfold", "highgate"], "is_capital": false, "has_fort": false},
	{"id": "midfold", "name": "Midfold", "terrain": "forest", "income": 6, "neighbors": ["threeways", "ashgate", "gloamwood", "hollowcross"], "is_capital": false, "has_fort": false},
]

## The three thirds, each type of province by id, in the order the wheel turns (third k is third 0 turned k * 120 degrees).
const THIRDS: Array[Dictionary] = [
	{"cap": "crownkeep", "L": "larkhill", "R": "goldmead", "F": "highgate", "S": "oakenshaw", "M": "hollowcross"},
	{"cap": "fangridge", "L": "grimtor", "R": "redfallow", "F": "ravenhold", "S": "bramblewood", "M": "threeways"},
	{"cap": "vigilmere", "L": "chimehill", "R": "paleford", "F": "ashgate", "S": "gloamwood", "M": "midfold"},
]

## Where each type sits in its third, in the wheel's own units: Vector2(radius, degrees off the third's axis), a capital at 1.
## The wheel is nearly a circle on Noonfork's own board (BOARD, CENTRE, SCALE: 375 across, 345 up; a hair wide so the provinces
## keep room), so the capitals are 611, 650 and 611 units apart on screen, not 624 and 860 as on the old stretched ellipse of the
## 1000 x 600 board (ticket 08). Every two provinces are at least 115 units apart, inside x 70-720, y 35-555.
const SHAPE := {
	"cap": Vector2(1.0, 0.0), "L": Vector2(0.711, -16.0), "R": Vector2(0.711, 16.0),
	"F": Vector2(0.527, -41.5), "S": Vector2(0.527, 41.5), "M": Vector2(0.197, 0.0),
}
const BOARD := Vector2(790, 625) ## the design space this map is drawn on (MapRegistry.board_size): nearly square, the wheel round in it
const CENTRE := Vector2(395, 380) ## (the lower capitals' land, a disc 112 out, must end inside the baked rect, y 700)
const SCALE := Vector2(375, 345)
const AXIS_DEG := -90.0 ## third 0's axis: straight up
