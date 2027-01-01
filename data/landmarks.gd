class_name LandmarkData
## The landmarks (12-23, docs/cloud-run-1222-neutrals.md "Design"; the owner: "special landmarks both on the map and then also
## discoverable through either events, through winning battles, etc."). Data only; rules: NeutralRules. A landmark is a named
## place in a province that pays whoever owns the province. Only in a game made with Neutrals set to Landmarks.
## From Dominions' magic sites: a small rule-bender tied to a province, some hidden until found, one gift each. From Age of
## Wonders' structures: the best ones on the map from turn 1 under a guard you can size up.
##
## A row: "name"; "gives" (the one line for the province card); what it pays its holder each turn ("gold", "research", "deed":
## the tech tree lane's numbers, 3 research or 1 deed; a deed is recorded here and paid once factions have a deed currency);
## "find_research" (once, to whoever finds it); "hidden" and "found_by" ("battle": by whoever wins a battle in the province or
## takes it by one; "hold": by owning it "hold_turns" turn ends running); "speaks_to" (a faction) and "extra" (what that faction
## also gets: "heal" its armies ending a turn there are whole again; "kindle" its armies ending a turn there gain a flame; "ripen" its
## land there gains prosperity sooner, ProsperityRules.years_of: nothing in a game without prosperity, and then its line doesn't say it);
## "teaches" (the tech tree lane's list a holder picks one working from: stored, not yet offered).
## Field names agreed with the tech tree lane (docs/design-notes/tech-trees-1222.md on its branch).
const ROWS := {
	"noonmark": {"name": "Noonmark", "gives": "+4 gold, +3 research a turn", "gold": 4, "research": 3},
	"halfway": {"name": "the Halfway Mountain", "gives": "+8 gold, +3 research a turn", "gold": 8, "research": 3, "teaches": []},
	"counting_stones": {"name": "the Counting Stones", "gives": "+3 research a turn", "research": 3},
	"moot_ground": {"name": "the Old Moot Ground", "gives": "+2 gold a turn; Clans armies resting here heal", "gold": 2, "deed": 1,
		"speaks_to": "beasts", "extra": "heal"},
	"barrowfield": {"name": "the Barrowfield", "gives": "+2 gold a turn; Candlewake armies resting here gain a flame", "gold": 2, "deed": 1,
		"speaks_to": "candlewake", "extra": "kindle"},
	"reliquary": {"name": "the Reliquary", "gives": "+2 gold a turn; Crown land here prospers sooner", "gold": 2,
		"speaks_to": "kingdom", "extra": "ripen"},  # 12-31: no deed: it lies beside every capital, and a deed a turn from turn 2 would hurry every Oath
	"ledger": {"name": "a hold's ledger", "gives": "10 research, once", "find_research": 10, "hidden": true, "found_by": "battle"},
	"noonstone": {"name": "a buried noonstone", "gives": "+1 research a turn", "research": 1, "hidden": true, "found_by": "hold", "hold_turns": 4},
	"elk_run": {"name": "the Elk-run", "gives": "+3 gold a turn", "gold": 3, "hidden": true, "found_by": "battle"},
}
## Designed, not built (the log says why): the Drowned Archive and the sealed stair (a teaching pick and the search order), the
## Long Eye (sight), the Old Mill, the Moot Hall, Old Antler at the Elk-run.


static func row(id: String) -> Dictionary:
	return ROWS.get(id, {})


## `plan` (NeutralData.plan's, for the map's `rows`) with the landmarks laid over it: each province's row gains "landmark" (on
## the map from turn 1) or "hidden" (to be found), and a themed host where the landmark has one. By the holder the rule already
## put there, so every seat's side stays alike:
##   a Noonwatch's province   the Noonmark (the Halfway Mountain, under the Last Marshal's host, where the prize is the High one)
##   a Hearth Town's (a fort) the Barrowfield, under the Barrow Watch
##   a Wildkin Den's          the Old Moot Ground, and the Elk-run hidden in the same woods
##   a hills Free Hold not beside a capital   the Counting Stones, under the Stonewardens
##   a Toll Company's         a buried noonstone, hidden
##   a rich Free Hold beside a capital        the Reliquary (12-31), and a hold's ledger hidden in it; its garrison is what it was
## A game made before 12-31 has no Reliquary and never gets one: what a province has is saved on it (Province.landmark), not dealt again.
static func overlay(rows: Array, plan: Dictionary) -> Dictionary:
	var by_id := {}
	var near := {}  # province id -> moves to the nearest capital
	for p in rows:
		by_id[String(p.id)] = p
	for p in rows:
		if p.is_capital:
			var d := NeutralData._steps(by_id, String(p.id))
			for pid in d:
				near[pid] = mini(int(near.get(pid, 99)), int(d[pid]))
	var out := {}
	for pid in plan:
		var r: Dictionary = plan[pid].duplicate()
		var land: Dictionary = by_id[pid]
		match String(r.hold):
			NeutralData.NOONWATCH:
				if String(r.prize) == NeutralData.HIGH_NOON:
					r["landmark"] = "halfway"
					r["hold"] = "marshal"
				else:
					r["landmark"] = "noonmark"
			NeutralData.TOWN:
				r["landmark"] = "barrowfield"
				r["hold"] = "barrow"
			NeutralData.DEN:
				r["landmark"] = "moot_ground"
			NeutralData.TOLL:
				r["hidden"] = "noonstone"
			NeutralData.HOLD:
				if int(near.get(pid, 0)) >= 2 and String(land.terrain) == "hills":
					r["landmark"] = "counting_stones"
					r["hold"] = "stonewardens"
				elif int(near.get(pid, 0)) == 1 and int(land.income) >= IndependentData.CAPTAIN_FROM:
					r["landmark"] = "reliquary"
					r["hidden"] = "ledger"
		out[pid] = r
	return out
