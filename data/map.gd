class_name MapData
## Hand-authored map for M1. ~14 provinces, three terrains, symmetric neighbors, incomes.
## Referenced by GameState. Data-driven, no assets loaded here.
## Layout mirrors across the center so the hotseat start is fair. Each capital has 3 neighbors:
##   crownkeep -> westwatch / highcrag / rivermarch   mirrors   fangridge -> ebonpeak / ironspike / bloodfen
##   westwatch -> stonegate  <-> blackwood <- ebonpeak     (northern road)
##   highcrag  -> thornvale  <-> wildmoor  <- ironspike    (central road)
##   rivermarch -> greenglade <-> deepwood <- bloodfen     (southern road)
## thornvale and wildmoor are the center hubs and also touch their side's other two roads.
## The shortest capital-to-capital paths are 5 moves long (there are three: one along each road).
## Incomes, terrain and forts mirror too: each province matches its mirror (e.g. crownkeep and
## fangridge are both plains with a fort and earn 12), so both halves make 53 gold per turn.
## Factions differ through their units, not the map.
## It is the default map of the map registry (MapRegistry.DEFAULT, "isle"): a game on it saves no map key, so every game, record
## and save from before the registry reads exactly as it did. Its layout (WEST, MIRROR) is here for the registry; ui/map_layout.gd
## keeps its old names for them.

const ID := "isle"
const NAME := "The Twin Isle"
const DESCRIPTION := "The first map, made for two: its west and east halves mirror each other, Crownkeep and Fangridge five moves apart."

const PROVINCES: Array[Dictionary] = [
	# id, name, terrain (plains/forest/hills), income, neighbors (ids), is_capital, has_fort
	{"id": "crownkeep", "name": "Crownkeep", "terrain": "plains", "income": 12, "neighbors": ["westwatch", "highcrag", "rivermarch"], "is_capital": true, "has_fort": true},
	{"id": "westwatch", "name": "Westwatch", "terrain": "hills", "income": 6, "neighbors": ["crownkeep", "stonegate"], "is_capital": false, "has_fort": false},
	{"id": "stonegate", "name": "Stonegate", "terrain": "hills", "income": 8, "neighbors": ["westwatch", "thornvale", "blackwood"], "is_capital": false, "has_fort": true},
	{"id": "highcrag", "name": "Highcrag", "terrain": "hills", "income": 5, "neighbors": ["crownkeep", "thornvale"], "is_capital": false, "has_fort": false},
	{"id": "rivermarch", "name": "Rivermarch", "terrain": "plains", "income": 9, "neighbors": ["crownkeep", "greenglade"], "is_capital": false, "has_fort": false},
	{"id": "greenglade", "name": "Greenglade", "terrain": "forest", "income": 7, "neighbors": ["rivermarch", "thornvale", "deepwood"], "is_capital": false, "has_fort": false},
	{"id": "thornvale", "name": "Thornvale", "terrain": "forest", "income": 6, "neighbors": ["highcrag", "stonegate", "greenglade", "wildmoor"], "is_capital": false, "has_fort": false},
	{"id": "deepwood", "name": "Deepwood", "terrain": "forest", "income": 7, "neighbors": ["bloodfen", "wildmoor", "greenglade"], "is_capital": false, "has_fort": false},
	{"id": "wildmoor", "name": "Wildmoor", "terrain": "forest", "income": 6, "neighbors": ["ironspike", "blackwood", "deepwood", "thornvale"], "is_capital": false, "has_fort": false},
	{"id": "blackwood", "name": "Blackwood", "terrain": "hills", "income": 8, "neighbors": ["ebonpeak", "wildmoor", "stonegate"], "is_capital": false, "has_fort": true},
	{"id": "ebonpeak", "name": "Ebonpeak", "terrain": "hills", "income": 6, "neighbors": ["fangridge", "blackwood"], "is_capital": false, "has_fort": false},
	{"id": "ironspike", "name": "Ironspike", "terrain": "hills", "income": 5, "neighbors": ["fangridge", "wildmoor"], "is_capital": false, "has_fort": false},
	{"id": "bloodfen", "name": "Bloodfen", "terrain": "plains", "income": 9, "neighbors": ["fangridge", "deepwood"], "is_capital": false, "has_fort": false},
	{"id": "fangridge", "name": "Fangridge", "terrain": "plains", "income": 12, "neighbors": ["ebonpeak", "ironspike", "bloodfen"], "is_capital": true, "has_fort": true},  # beasts capital
]

## Where each province is drawn, in the 1000 x 600 design space: the west half by hand, each east province at the mirror image
## (x -> 1000 - x) of its west twin (same terrain, income and fort), which makes the fairness visible.
const WEST := {
	"crownkeep": Vector2(95, 300),
	"westwatch": Vector2(215, 130),
	"highcrag": Vector2(235, 300),
	"rivermarch": Vector2(215, 470),
	"stonegate": Vector2(370, 105),
	"thornvale": Vector2(405, 300),
	"greenglade": Vector2(370, 495),
}

## West province -> its east mirror twin.
const MIRROR := {
	"crownkeep": "fangridge",
	"westwatch": "ebonpeak",
	"highcrag": "ironspike",
	"rivermarch": "bloodfen",
	"stonegate": "blackwood",
	"thornvale": "wildmoor",
	"greenglade": "deepwood",
}


## The provinces of map `map_id` (MapRegistry; "" for this, the default map) as fresh Province objects, in the map's order.
static func create_provinces(map_id: String = "") -> Array[Province]:
	var provinces: Array[Province] = []
	for p in MapRegistry.provinces(map_id):
		var province := Province.new()
		province.id = p.id
		province.name = p.name
		province.terrain = p.terrain
		province.income = p.income
		province.neighbors = p.neighbors.duplicate()
		province.is_capital = p.is_capital
		province.has_fort = p.has_fort
		province.prize = String(p.get("prize", ""))  # 12-22: a map that names its own prizes (NeutralData)
		provinces.append(province)
	return provinces

static func get_terrain_description(terrain: String) -> String:
	match terrain:
		"plains": return "Open grassland. Good for movement and farming."
		"forest": return "Dense woodland. Provides ambush cover but slows heavy units."
		"hills": return "Rugged high ground. Defensive bonus, harder to traverse."
		_: return "Unknown terrain."
