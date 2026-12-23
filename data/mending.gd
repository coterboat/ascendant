class_name MendData
## 12-23, the owner's words after playing: "Every unit should get health back slowly, more health back in a keep... it takes several turns for
## a low health unit to get all the way up, even resting in a fort. But there should absolutely be ways to improve that." The rules are
## MendRules (rules/mend_rules.gd). A game names what it plays in GameState.healing: "" (no resting: every game before this one, and
## `-- --healing=off`), or "rest" and the levers with it, joined by "+" ("rest+hunt"). It is a field of the game's state, saved only when set,
## so an old save or replay goes through the rules it was played with.

## The share of its maximum hit points a fighter mends in a turn its army rests, in percent, rounded up so a small one mends too.
## 12-23, his second word on it, on reading that healing made the game quieter: "we want to disincentivize turtling, so maybe we bump down the healing a
## bit." It was 15 in a fort and 7 on open land, every turn.
const FORT_PCT := 10  # in a fort of your own, every turn: from a quarter of its health to whole in 4 to 9 turns
const LAND_EVERY := 2  # on your own open land the same share, but only every second turn (by the turn's number): half as fast for every size of unit
const LEVER_PCT := 5
const PACK_PCT := 10  # the Clans, after each battle they win
## The levers: one small rule for each faction that mends faster or in another way. "on": part of a new game (DEFAULT). "text" is the whole
## rule in one line, for the codex; "pct" the share it mends.
const LEVERS := {
	"surgeons": {"faction": "kingdom", "name": "Field Surgeons", "pct": LEVER_PCT, "on": true,
		"text": "a Crown army led by a commander keeps surgeons in its camp: it mends a little while it besieges a fort too."},
	# The owner, 12-23, on the Clans losing: "we just need to make the clans a little more powerful", and of this: "Healing after winning a battle sounds
	# good. That encourages aggression. That fits into their playstyle."
	"hunt": {"faction": "beasts", "name": "The Pack Feeds", "pct": PACK_PCT, "on": true,
		"text": "when a Clans army wins a battle, against a rival or the Free Holds, its fighters still standing feed at once, before any other battle that turn. Beating nothing but a province's levy feeds nobody."},
	"warm_wax": {"faction": "candlewake", "name": "Warm Wax", "pct": LEVER_PCT, "on": true, "flame": 2,
		"text": "a Candlewake army at flame 2 or more is soft enough to close its own wounds: in a turn without a battle it mends a little, even on the march and wherever it is."},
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
