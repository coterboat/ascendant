## Highnoon (12-22, docs/cloud-run-1222-neutrals.md; the owner: "larger maps with more varied neutral defenders"): a bigger map for
## three, 28 provinces: Noonfork's wheel with nine provinces to a third and one in the middle. Like Noonfork, every third is alike and
## the registry (MapRegistry) turns one third twice to place the other two. It names its own neutral holders and prizes ("hold",
## "prize": NeutralData), so it has them in every game with independents.
## Each third, round the wheel (the Crown's at the top, the Clans' at the lower right, the third, made for the Candlewake, lower left):
##   capital  plains 12, a citadel; three roads out:
##     L hills 6 (a Toll Company) -> F the fort, hills 8 (a Hearth Town): the road toward the player before you round the wheel
##     R plains 9 (a rich Free Hold) -> S forest 7 (a Wildkin Den): the road toward the player after you
##     B forest 6 (a small Free Hold) -> M hills 5 (a small Free Hold): the road to the middle
##   P plains 8, a Noonmark under its Noonwatch, sits on the seam: it touches this third's S and the next third's F, three moves from
##     both capitals. So the short road between two neighbours runs through a Noonmark, and is shut until someone breaks its guard.
##   I forest 7 (a Free Hold), the inner crossroads on the same seam: it touches S, the next third's F, both thirds' M, and the middle.
##     Until a Noonmark falls every road between two players runs through an I: the chokepoints.
##   The middle, Halfway (hills 8; its Noonmark is the Halfway Mountain), is a High Noonmark under the biggest Noonwatch: four moves from every capital.
## Rival capitals are 6 moves apart, three ways (by the seam's Noonmark, by the inner crossroads, by the middle road), each third
## earns 68 gold a turn with its Noonmark's 8, and the land win needs 19 of the 28. tests/test_maps_highnoon.gd checks all of it.
extends RefCounted

const ID := "highnoon"
const NAME := "Highnoon"
const DESCRIPTION := "A bigger map for three: 28 provinces, capitals six moves apart. A Noonmark lies on the road between each pair of neighbours and a greater one in the middle, each under a guard that takes a built-up army. With two players the third capital is a free citadel."

const PROVINCES: Array[Dictionary] = [
	{"id": "crownkeep", "name": "Crownkeep", "terrain": "plains", "income": 12, "neighbors": ["larkrise", "kingsholt", "goldacre"], "is_capital": true, "has_fort": true},
	{"id": "larkrise", "name": "Larkrise", "terrain": "hills", "income": 6, "neighbors": ["crownkeep", "highwatch"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "goldacre", "name": "Goldacre", "terrain": "plains", "income": 9, "neighbors": ["crownkeep", "oakenmere"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "kingsholt", "name": "Kingsholt", "terrain": "forest", "income": 6, "neighbors": ["crownkeep", "stillmoor"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "highwatch", "name": "Highwatch", "terrain": "hills", "income": 8, "neighbors": ["larkrise", "upstair", "midmeet"], "is_capital": false, "has_fort": true, "hold": "town"},
	{"id": "oakenmere", "name": "Oakenmere", "terrain": "forest", "income": 7, "neighbors": ["goldacre", "sunnail", "hollowmeet"], "is_capital": false, "has_fort": false, "hold": "den"},
	{"id": "stillmoor", "name": "Stillmoor", "terrain": "hills", "income": 5, "neighbors": ["kingsholt", "hollowmeet", "midmeet"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "hollowmeet", "name": "Hollowmeet", "terrain": "forest", "income": 7, "neighbors": ["oakenmere", "ravenwatch", "stillmoor", "wolfmoor", "halfway"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "sunnail", "name": "Sunfield", "terrain": "plains", "income": 8, "neighbors": ["oakenmere", "ravenwatch"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "noonmark"},
	{"id": "fangridge", "name": "Fangridge", "terrain": "plains", "income": 12, "neighbors": ["grimscar", "boarholt", "redmead"], "is_capital": true, "has_fort": true},
	{"id": "grimscar", "name": "Grimscar", "terrain": "hills", "income": 6, "neighbors": ["fangridge", "ravenwatch"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "redmead", "name": "Redmead", "terrain": "plains", "income": 9, "neighbors": ["fangridge", "bramblemere"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "boarholt", "name": "Boarholt", "terrain": "forest", "income": 6, "neighbors": ["fangridge", "wolfmoor"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "ravenwatch", "name": "Ravenwatch", "terrain": "hills", "income": 8, "neighbors": ["grimscar", "sunnail", "hollowmeet"], "is_capital": false, "has_fort": true, "hold": "town"},
	{"id": "bramblemere", "name": "Bramblemere", "terrain": "forest", "income": 7, "neighbors": ["redmead", "pouring", "threemeet"], "is_capital": false, "has_fort": false, "hold": "den"},
	{"id": "wolfmoor", "name": "Wolfmoor", "terrain": "hills", "income": 5, "neighbors": ["boarholt", "threemeet", "hollowmeet"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "threemeet", "name": "Threemeet", "terrain": "forest", "income": 7, "neighbors": ["bramblemere", "ashwatch", "wolfmoor", "candlemoor", "halfway"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "pouring", "name": "Pourfell", "terrain": "plains", "income": 8, "neighbors": ["bramblemere", "ashwatch"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "noonmark"},
	{"id": "vigilmere", "name": "Vigilmere", "terrain": "plains", "income": 12, "neighbors": ["chimescar", "waxholt", "palemead"], "is_capital": true, "has_fort": true, "home": "candlewake"},
	{"id": "chimescar", "name": "Chimescar", "terrain": "hills", "income": 6, "neighbors": ["vigilmere", "ashwatch"], "is_capital": false, "has_fort": false, "hold": "toll"},
	{"id": "palemead", "name": "Palemead", "terrain": "plains", "income": 9, "neighbors": ["vigilmere", "gloammere"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "waxholt", "name": "Waxholt", "terrain": "forest", "income": 6, "neighbors": ["vigilmere", "candlemoor"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "ashwatch", "name": "Ashwatch", "terrain": "hills", "income": 8, "neighbors": ["chimescar", "pouring", "threemeet"], "is_capital": false, "has_fort": true, "hold": "town"},
	{"id": "gloammere", "name": "Gloammere", "terrain": "forest", "income": 7, "neighbors": ["palemead", "upstair", "midmeet"], "is_capital": false, "has_fort": false, "hold": "den"},
	{"id": "candlemoor", "name": "Candlemoor", "terrain": "hills", "income": 5, "neighbors": ["waxholt", "midmeet", "threemeet"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "midmeet", "name": "Midmeet", "terrain": "forest", "income": 7, "neighbors": ["gloammere", "highwatch", "candlemoor", "stillmoor", "halfway"], "is_capital": false, "has_fort": false, "hold": "hold"},
	{"id": "upstair", "name": "Stairfoot", "terrain": "plains", "income": 8, "neighbors": ["gloammere", "highwatch"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "noonmark"},
	{"id": "halfway", "name": "Halfway", "terrain": "hills", "income": 8, "neighbors": ["hollowmeet", "threemeet", "midmeet"], "is_capital": false, "has_fort": false, "hold": "noonwatch", "prize": "high_noon"},
]

## The three thirds, each type of province by id, in the order the wheel turns (third k is third 0 turned k * 120 degrees).
const THIRDS: Array[Dictionary] = [
	{"cap": "crownkeep", "L": "larkrise", "R": "goldacre", "B": "kingsholt", "F": "highwatch", "S": "oakenmere", "M": "stillmoor", "I": "hollowmeet", "P": "sunnail"},
	{"cap": "fangridge", "L": "grimscar", "R": "redmead", "B": "boarholt", "F": "ravenwatch", "S": "bramblemere", "M": "wolfmoor", "I": "threemeet", "P": "pouring"},
	{"cap": "vigilmere", "L": "chimescar", "R": "palemead", "B": "waxholt", "F": "ashwatch", "S": "gloammere", "M": "candlemoor", "I": "midmeet", "P": "upstair"},
]
## The province in the middle of the wheel: its own twin.
const HUB := "halfway"

## Where each type sits in its third, in the wheel's own units: Vector2(radius, degrees off the third's axis), a capital at 1.
## P and I sit on the seam to the next third (60 degrees). Every two provinces are at least 113 units apart on the board.
const SHAPE := {
	"cap": Vector2(1.0, 0.0), "L": Vector2(0.81, -19.0), "R": Vector2(0.81, 19.0), "B": Vector2(0.69, 0.0),
	"F": Vector2(0.60, -36.0), "S": Vector2(0.60, 36.0), "M": Vector2(0.42, 0.0), "I": Vector2(0.30, 60.0), "P": Vector2(0.74, 60.0),
}
const BOARD := Vector2(1070, 860) ## the design space this map is drawn on (MapRegistry.board_size)
const CENTRE := Vector2(535, 470)
const SCALE := Vector2(465, 430)
const AXIS_DEG := -90.0 ## third 0's axis: straight up
const EXTENT := Vector2(1300, 1060) ## the land baked for it (MapRegistry.land_extent): its lowest province, a seam's Noonmark, stands at y 788
