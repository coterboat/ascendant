class_name HostData
## The guardian hosts (12-23, docs/cloud-run-1222-neutrals.md "Design": the owner's "unique armies with set randomized army sets
## that'll always be a challenge"). Data only. A host is what holds a neutral province in a game made with Neutrals set to
## Landmarks (NeutralData.LANDMARKS): a named set piece with a fixed CORE and SLOTS more fighters dealt from its own POOL by the
## game's seed, so two games' Noonwatches differ and both are Noonwatches. In every other game the kinds of NeutralData stand.
## A host's id is the province's Province.hold ("" is the Free Hold of its land, HOLD here).
##
##   core, pool, slots   its fighters: the core always, then `slots` of the pool ("rich_slots" from NeutralData.RICH_FROM gold)
##   captain             a Hold Captain leads it
##   tier                1-4, shown on the map
##   mend                what comes back at each turn's end while it stands: "" nothing, "living" (its living are whole), "one" (one
##                       fallen returns), "half" (each wounded fighter gets half of what it lacks, and half the fallen return,
##                       rounded up: worn down by two attacks close together, whole again if left alone), "all"
##   spoils              whether beating it is a win that relights a flame and feeds Harvest. A sure win feeds nobody (the
##                       province defense lane's finding, docs/cloud-run-1222-provdef.md): the small hosts have none.
##   strongbox           gold its breaker takes, once
##   restless            turns after which, unbroken, it marches nowhere but grows: +1 fighter from its pool every RESTLESS_EVERY
##                       turns from turn RESTLESS_FROM, up to RESTLESS_MOST (the clock on a wall nobody attacks). Only where true.
const RESTLESS_FROM := 12
const RESTLESS_EVERY := 4
const RESTLESS_MOST := 3

## The fighters the hosts add (stats by FactionData's breakpoint rules, as NeutralData.UNIT_TYPES; "look": the figure worn until
## their art is judged). The two unique leaders are single great fighters at the head of their host's core, never in a pool
## (not commanders: a faction has one commander type, and the fog's and the reports' lookups go by it).
const UNIT_TYPES: Array[Dictionary] = [
	{"id": "stonewardens", "name": "Stonewardens", "hp": 14, "attack": 11, "defense": 10, "morale": 12, "trait": "Shield Wall", "look": "free_spears"},
	{"id": "barrow_watch", "name": "Barrow Watch", "hp": 12, "attack": 11, "defense": 8, "morale": 13, "trait": "", "look": "free_spears"},
	{"id": "archive_keepers", "name": "Archive Keepers", "hp": 9, "attack": 13, "defense": 5, "morale": 11, "trait": "Volley", "look": "hill_slingers"},
]
const LEADERS: Array[Dictionary] = [
	{"id": "last_marshal", "name": "the Last Marshal", "hp": 30, "attack": 13, "defense": 11, "morale": 13, "trait": "Shield Wall", "look": "hold_captain"},
	{"id": "old_antler", "name": "Old Antler", "hp": 44, "attack": 15, "defense": 8, "morale": 13, "trait": "Charge", "look": "wildkin"},
]

const HOLD := "hold"
const HOSTS := {
	HOLD: {"name": "Free Hold", "tier": 1, "mend": "", "spoils": false, "strongbox": 0},  # its fighters are IndependentData's, by land and gold
	"toll": {"name": "Toll Company", "core": ["tollmen", "tollmen"], "pool": ["tollmen", "hill_slingers"], "slots": 1, "rich_slots": 2,
		"captain": false, "tier": 1, "mend": "", "spoils": false, "strongbox": 12},
	"den": {"name": "Wildkin Den", "core": ["wildkin", "wildkin", "elkhorns"], "pool": ["wildkin", "elkhorns", "hill_slingers"], "slots": 2, "rich_slots": 3,
		"captain": false, "tier": 2, "mend": "living", "spoils": false, "strongbox": 0},
	"town": {"name": "Hearth Town", "core": ["town_watch", "town_watch", "town_watch"], "pool": ["town_watch", "free_spears", "hill_slingers"],
		"slots": 4, "rich_slots": 4, "captain": true, "tier": 3, "mend": "one", "spoils": true, "strongbox": 0},
	"stonewardens": {"name": "Stonewardens", "core": ["stonewardens", "stonewardens", "stonewardens"],
		"pool": ["stonewardens", "town_watch", "hill_slingers", "free_spears", "elkhorns"], "slots": 4, "rich_slots": 4,
		"captain": true, "tier": 3, "mend": "half", "spoils": true, "strongbox": 0, "restless": true},
	"keepers": {"name": "the Archive's Keepers", "core": ["archive_keepers", "archive_keepers", "town_watch"],
		"pool": ["archive_keepers", "town_watch", "free_spears", "hill_slingers", "stonewardens"], "slots": 4, "rich_slots": 4,
		"captain": true, "tier": 3, "mend": "half", "spoils": true, "strongbox": 0, "restless": true},
	"barrow": {"name": "the Barrow Watch", "core": ["barrow_watch", "barrow_watch", "barrow_watch"],
		"pool": ["barrow_watch", "hill_slingers", "wildkin", "free_spears", "town_watch"], "slots": 4, "rich_slots": 4,
		"captain": true, "tier": 3, "mend": "half", "spoils": true, "strongbox": 0, "restless": true},
	"noonwatch": {"name": "Noonwatch", "core": ["noonwardens", "noonwardens", "noonwardens", "noonwardens", "noonwardens", "noonwardens"],
		"pool": ["noonwardens", "town_watch", "elkhorns", "hill_slingers"], "slots": 7, "rich_slots": 7,
		"captain": true, "tier": 4, "mend": "half", "spoils": true, "strongbox": 0, "restless": true},
	"marshal": {"name": "the Last Marshal's host", "core": ["last_marshal", "noonwardens", "noonwardens", "noonwardens", "noonwardens", "noonwardens", "noonwardens", "noonwardens", "noonwardens"],
		"pool": ["noonwardens", "town_watch", "elkhorns", "hill_slingers", "stonewardens"], "slots": 9, "rich_slots": 9,
		"captain": true, "tier": 4, "mend": "half", "spoils": true, "strongbox": 20, "restless": true, "unique": true},
	"antler": {"name": "Old Antler's herd", "core": ["old_antler", "elkhorns", "elkhorns", "elkhorns", "elkhorns"], "pool": ["elkhorns", "wildkin"], "slots": 0, "rich_slots": 0,
		"captain": false, "tier": 3, "mend": "living", "spoils": true, "strongbox": 0, "unique": true},
}


static func row(host_id: String) -> Dictionary:
	return HOSTS.get(host_id if not host_id.is_empty() else HOLD, {})


## The unit type ids `host_id` stands with in a province of this terrain and income, dealt by `deal_seed` (the same seed, the
## same host), plus `extra` more from its pool (the distance from a capital, a restless host's growth).
static func deal(host_id: String, terrain: String, income: int, deal_seed: int, extra: int = 0) -> Array:
	var r := row(host_id)
	if not r.has("core"):
		return IndependentData.garrison_units(terrain, income)
	var out: Array = Array(r.core).duplicate()
	var pool: Array = r.pool
	var n: int = int(r.rich_slots if income >= NeutralData.RICH_FROM else r.slots) + maxi(0, extra)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("host:%s:%d" % [host_id, deal_seed])
	for i in n:
		out.append(String(pool[rng.randi_range(0, pool.size() - 1)]))
	return out


static func has_captain(host_id: String, income: int) -> bool:
	var r := row(host_id)
	return bool(r.captain) if r.has("captain") else IndependentData.has_captain(income)


static func tier(host_id: String, income: int) -> int:
	var r := row(host_id)
	if not r.has("core"):
		return 1 if IndependentData.garrison_size(income) <= IndependentData.BASE_SIZE else 2
	return int(r.tier)


## What a host is called on this ground: its own name; a Free Hold keeps its land's.
static func host_name(host_id: String, terrain: String) -> String:
	var r := row(host_id)
	return String(r.name) if r.has("core") else IndependentData.garrison_kind(terrain)


## The figure a host fighter wears ("free_spears" for "stonewardens"), or its own id.
static func look(unit_type_id: String) -> String:
	for u in UNIT_TYPES + LEADERS:
		if String(u.id) == unit_type_id:
			return String(u.look)
	return unit_type_id
