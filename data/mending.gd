class_name MendData
## 12-23, the owner's words after playing: "Every unit should get health back slowly, more health back in a keep... it takes several turns for
## a low health unit to get all the way up, even resting in a fort. But there should absolutely be ways to improve that." The rules are
## MendRules (rules/mend_rules.gd). A game names what it plays in GameState.healing: "" (no resting: every game before this one, and
## `-- --healing=off`), or "rest" and the levers with it, joined by "+" ("rest+hunt"). It is a field of the game's state, saved only when set,
## so an old save or replay goes through the rules it was played with.

## The share of its maximum hit points a fighter mends in a turn its army rests, in percent, rounded up so a small one mends too.
const FORT_PCT := 15  # in a fort of your own: from a quarter of its health to whole in 3 to 5 turns
const LAND_PCT := 7  # on your own open land: 4 to 11 turns, about twice as long
## The levers: one small rule for each faction that mends faster or in another way. "on": part of a new game (DEFAULT). "text" is the whole
## rule in one line, for the codex; "pct" the share it mends.
const LEVERS := {
	"surgeons": {"faction": "kingdom", "name": "Field Surgeons", "pct": LAND_PCT, "on": true,
		"text": "a Crown army led by a commander keeps surgeons in its camp: it mends while it besieges a fort too, as it would on open land of its own."},
	"hunt": {"faction": "beasts", "name": "The Hunt Feeds", "pct": LAND_PCT, "on": true,
		"text": "a Clans army that wins a battle feeds on it: its fighters still standing mend that turn as if they had rested on their own land, wherever they are."},
	"warm_wax": {"faction": "candlewake", "name": "Warm Wax", "pct": LAND_PCT, "on": true, "flame": 2,
		"text": "a Candlewake army at flame 2 or more is soft enough to close its own wounds: in a turn without a battle it mends as on open land of its own, even on the march and wherever it is."},
}


## What a new game plays: resting, and every lever that is on.
static func default_rules() -> String:
	return "+".join(PackedStringArray(["rest"] + LEVERS.keys().filter(func(k): return bool(LEVERS[k].on))))


## `rules` as GameState.healing keeps it: "off", "" and anything without "rest" are "". Null when a part of it is no rule of this game.
static func parse(rules: String):
	if rules.is_empty() or rules == "off":
		return ""
	var parts := Array(rules.split("+", false))
	if not parts.has("rest") or parts.any(func(p): return p != "rest" and not LEVERS.has(p)):
		return null
	return "+".join(PackedStringArray(["rest"] + LEVERS.keys().filter(func(k): return parts.has(k))))
