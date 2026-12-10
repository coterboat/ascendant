class_name WarHorn
extends RefCounted
## The war horn (owner-approved polish, 2026-12-10): a horn call and one line when an enemy army you can SEE outclasses yours and can
## reach your capital or your ruler's army this turn ("War horn: the Clans' army ≈38 can reach Crownkeep; yours there 20"),
## and the same horn when your capital is besieged, its walls come down, or it falls.
##
## It adds no new danger rule and no second notice: the threats are Forecast.dangers' (through ChronicleModel.danger_needs's places,
## the capital and the ruler's army), read on the viewer's own view (GameSession.state_for), so it only ever knows what fog lets the
## viewer see; remembered ghosts never count there. The line heads the existing danger notice (GameScreen.announce_dangers), and the
## horn sounds once per threat: again only when that threat grows (more fighters seen) or a new one comes. Pure: tests read it with
## no screen.

## The sound: audio.json's "war_horn" (it reuses the battle's rout horn file: no horn of its own has been recorded).
const EVENT := "war_horn"
const CODEX := "war_horn"
const HOVER_TITLE := "War horn"
const HOVER := "The war horn sounds when an enemy army you can see is stronger than what you have there and can reach your capital or your ruler's army this turn, and when your capital is besieged, its walls come down, or it falls. It sounds once per threat, and again only if that threat grows. The numbers are what you see: ≈ means a glimpse, and there may be more. Right-click for the codex."


## The horn's threats for `viewer` on its own view `state`: [{"key" ("<province>|<rival>"), "line" (the plate's one line), "province",
## "rival", "fighters" (their fighters as seen, for "it grew"), "ours" (yours there), "approx" (a glimpse in it)}], biggest first.
static func threats(state: GameState, viewer: String) -> Array:
	var out := []
	var f := state.find_faction(viewer) if state != null else null
	if f == null:
		return out
	var places := []
	var cap := state.find_province(f.capital)
	if cap != null and cap.owner == viewer:
		places.append(cap.id)
	for a in state.armies:
		if a.owner == viewer and a.ruler != null and not places.has(a.location):
			places.append(a.location)
	for pid in places:
		for d in Forecast.dangers(state, viewer, String(pid)):
			out.append(threat(state, viewer, String(pid), d))
	out.sort_custom(func(x, y): return int(x.fighters) > int(y.fighters) if int(x.fighters) != int(y.fighters) else String(x.key) < String(y.key))
	return out


## One danger (Forecast.dangers' entry at `pid`) as a horn threat (see threats()).
static func threat(state: GameState, viewer: String, pid: String, d: Dictionary) -> Dictionary:
	var rival := String(d.get("faction", ""))
	var seen := seen_size(state, d.get("armies", []))
	var ours := fighters_at(state, viewer, pid)
	var p := state.find_province(pid)
	var f := state.find_faction(viewer)
	var capital := f != null and f.capital == pid
	var ruler := state.armies.any(func(a): return a.owner == viewer and a.location == pid and a.ruler != null)
	var target := p.name if capital else "your ruler at %s" % p.name
	if capital and ruler:
		target = "%s and your ruler" % p.name
	var count := ("≈%d" if bool(seen.approx) else "%d") % int(seen.fighters)
	var army_word := "army" if int(seen.armies) <= 1 else "armies"
	var line := "War horn: %s %s %s can reach %s; yours there %s" % [possessive(state, rival), army_word, count, target,
		str(ours) if ours > 0 else "none"]
	return {"key": "%s|%s" % [pid, rival], "line": line, "province": pid, "rival": rival, "fighters": int(seen.fighters), "ours": ours,
		"approx": bool(seen.approx)}


## "the Clans'", "the Crown's": the faction's short name, as the turn report says it (TurnReportText.faction_short).
static func possessive(state: GameState, fid: String) -> String:
	var name := TurnReportText.faction_short(state, fid)
	if name.is_empty():
		return "an enemy's"
	return name + "'" if name.ends_with("s") else name + "'s"


## What the viewer sees of armies `ids` on its view: {"fighters", "approx" (a glimpse: the size is the plate's ≈ number), "armies"}. A glimpsed
## province's stand-ins share one rounded total (FogView.about), counted once per province; in clear sight (or without fog) every
## fighter counts, the commander and a ruler too.
static func seen_size(state: GameState, ids: Array) -> Dictionary:
	var size := 0
	var approx := false
	var pooled := {}  # province -> true: its glimpsed total is counted
	var armies := 0
	for id in ids:
		var a := state.find_army(String(id))
		if a == null:
			continue
		armies += 1
		if FogView.is_stand_in(a) and String(a.seen.get("level", "")) == FogRules.GLIMPSE:
			approx = true
			if a.ruler != null:
				size += 1
				continue
			if pooled.has(a.location):
				continue
			pooled[a.location] = true
			size += int((a.seen.get("total", {}) as Dictionary).get("shown", a.units.size()))
			continue
		size += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
	return {"fighters": size, "approx": approx, "armies": armies}


## `viewer`'s fighters at `pid`: every unit, commander and ruler of its armies there.
static func fighters_at(state: GameState, viewer: String, pid: String) -> int:
	var n := 0
	for a in state.armies:
		if a.owner == viewer and a.location == pid:
			n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
	return n


## The notice's headline: the biggest threat's line, "(and N more)" when there are others (each is in the notice's text).
static func headline(list: Array) -> String:
	if list.is_empty():
		return ""
	var line := String(list[0].line)
	return line if list.size() == 1 else "%s (and %d more)" % [line, list.size() - 1]


## Whether the horn sounds for `list` given `sounded` (threat key -> the size it last sounded at), and updates `sounded`: true when a
## threat is new or has grown since it last sounded. A threat that went away is forgotten, so if it comes back it sounds again.
static func should_sound(list: Array, sounded: Dictionary) -> bool:
	var sound := false
	var now := {}
	for t in list:
		var key := String(t.key)
		now[key] = true
		if not sounded.has(key) or int(t.fighters) > int(sounded[key]):
			sound = true
			sounded[key] = int(t.fighters)
	for key in sounded.keys():
		if not now.has(key):
			sounded.erase(key)
	return sound


## Plays the horn (GameAudio's SFX bus: the volume and mute settings apply). Nothing headless or outside the game.
static func sound() -> void:
	GameAudio.sfx(EVENT)


## The plate's hover: what the horn means.
static func tooltip() -> String:
	return TooltipText.plain(HOVER_TITLE, HOVER)
