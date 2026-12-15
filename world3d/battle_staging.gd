## "Lines that meet" (owner-approved 2026-12-10; newcomer round 4: "two blobs, nothing touching"): how the 3D battle stage stages a
## battle the rules have already resolved, the pure part (no nodes, no random numbers). The stage reads the battle log and stages it;
## it never decides anything the log doesn't say.
##
## THE APPROACH. In the first round each side's figures march forward from a little behind their places into contact: their
## places (`home`) move forward by `close` along the side's facing, so the two front lines' edges meet (BattleFormation leaves
## FRONT_GAP between them), and the march starts `back` behind where the formation stood. The walk runs from the deploy beat to
## round 1's attacks (BattlePlayer.DEPLOY + BANNER), so the playback is no longer than before. The lines stay in contact through the
## rounds (every blow, recoil and fall happens at the contact places). Battles at walls stand as their walls put them (ladders and
## rams are a later job); a battle of three sides or more closes less, so neighbouring spokes never meet.
##
##   var ap := BattleStaging.approach(plan, sides)   {"on", "close", "back", "dur", "fwd": [by side Vector2]}
##
## THE BREAK. A side that breaks runs (the rout beat, as before); when the battle ends, every figure of a losing side still standing
## turns and runs off the field (the aftermath, which fires with the end), instead of fading where it stood.
##
##   var out := BattleStaging.outcome(battle_log)   what the stage shows at the end, from the log alone:
##       {"winner": side index, "how", "sides": [by side: {"start", "fell", "ran", "stood"}], "fighters": [by fighter: "fell" | "ran" | "stood"]}
## A fighter that died lies where it fell; a living fighter of the winner stands (a mutual rout's winner comes back); a living fighter
## of a loser ran (it broke and fled, or it ran when its side lost and its army was destroyed). tests/test_lines_that_meet.gd checks, for
## 50 seeded battles, that this and the stage's own figures equal what the battle rules resolved.

const Formation := preload("res://world3d/battle_formation.gd")

## The gap left between the two front lines' places once they meet (their models' own room is still between them).
const CONTACT := 0.5
## How far behind its place a figure starts its march.
const BACK := 4.0
## A battle of three sides or more closes this share of its spoke gap at most.
const MANY_SHARE := 0.3


## The approach of a battle stood by `plan` (BattleFormation.plan; a walls plan has "walls") with `sides` sides.
static func approach(plan: Dictionary, sides: int) -> Dictionary:
	var off := {"on": false, "close": 0.0, "back": 0.0, "dur": 0.0, "fwd": []}
	if sides < 2 or plan.is_empty() or not (plan.get("walls", {}) as Dictionary).is_empty():
		return off
	var close := Formation.FRONT_GAP * 0.5 - CONTACT * 0.5
	if sides >= 3:
		close = minf(close, float(plan.get("gap", 0.0)) * MANY_SHARE)
	var fwd := []
	for si in sides:
		fwd.append(forward(plan, si))
	return {"on": close > 0.0, "close": close, "back": BACK, "dur": BattlePlayer.DEPLOY + BattlePlayer.BANNER, "fwd": fwd}


## Which way side `si` faces in `plan` (toward the middle): the near side along +axis, the far side along -axis, a side of three or
## more in along its spoke.
static func forward(plan: Dictionary, si: int) -> Vector2:
	var dirs: Array = plan.get("dirs", [])
	if si < dirs.size():
		return -(dirs[si] as Vector2)
	var axis: Vector2 = plan.get("axis", Vector2.RIGHT)
	return axis if si == int(plan.get("near", 0)) else -axis


## What the stage shows when the battle is over, from the log alone (see the header).
static func outcome(battle_log: Dictionary) -> Dictionary:
	var fin := BattleTimeline.build(battle_log).final_state()
	var winner := int(fin.get("winner", -1))
	var end_i := BattleLog.find_event(battle_log, "end")
	var how := String(battle_log.events[end_i].get("how", "")) if end_i >= 0 else ""
	var sides := []
	for si in (battle_log.get("sides", []) as Array).size():
		sides.append({"start": 0, "fell": 0, "ran": 0, "stood": 0})
	var fighters := []
	for f in battle_log.get("fighters", []):
		var si := int(f.side)
		var fs: Dictionary = fin.fighters[int(f.id)]
		var end := "fell" if not bool(fs.alive) else ("stood" if si == winner else "ran")
		fighters.append(end)
		sides[si].start += 1
		sides[si][end] += 1
	return {"winner": winner, "how": how, "sides": sides, "fighters": fighters}
