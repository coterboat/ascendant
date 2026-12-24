class_name FirstGameData
## 12-23 (docs/cloud-run-1223-firstgame.md): the guided first games. EVERY WORD the guide says is in this one file, with the boards the
## games are played on, so its voice, its name and its lines can be changed here and nowhere else.
##
## SCENARIOS   the three guided games: who plays, the systems on, what stands where on turn 1 (FirstGameSetup.prepare)
## STEPS       each game's steps, in order. A step is one thing to learn, taught by doing it:
##   "id"      its name in GuideScript, which knows when it is relevant, when it is done and what to point at
##   "say"     what the card says: one or two short sentences. {names} are filled in by GuideScript.words
##   "more"    the hover: the why. "codex": the page the card's "More" opens
##   "after"   ids that must be done or skipped before this one is offered (it still ticks if done early)
## IDLE        what the card says while no step is due yet: the nearest goal
## HINTS       the first-time hints of a normal game (GuideHints), one each, once
##
## The rule for every line: glance first, detail on hover, the rest in the Codex.

const MAP := "first_march"
const GUIDE_NAME := "The Herald"
const GUIDE_IMAGE := "oath_sworn"  # a NoticeArt medallion: the guide's face
const MAX_SAY := 170  # characters: two short sentences (tests/test_first_game_script.gd holds every line to it)

const SCENARIOS := {
	"crown": {
		"human": "kingdom", "rival": "beasts", "level": "easy", "seed": 1223,
		"title": "First game",
		"line": "A small map, one weak rival, and a guide. About 10 turns.",
		"tip": "The Aurel Crown against a weak Thornmane warband on a small map. The Herald teaches one thing at a time, each by doing it, and you can skip any of it. 15 to 20 minutes.",
		"systems": ["rulers", "paths", "sieges", "independents", "officers"],
		"sides": {
			"kingdom": {"gold": 40, "lands": ["larkrise"], "ruler_at": "larkrise", "armies": [
				{"at": "larkrise", "led": true, "units": ["spearmen", "crossbowmen", "knights"]},
				{"led": false, "units": ["spearmen", "spearmen", "spearmen", "spearmen", "crossbowmen", "crossbowmen"]}]},
			"beasts": {"gold": 0, "armies": [{"led": true, "units": ["tuskers", "fangthrowers"]}]},
		},
		"forts": {"fangridge": 1},
		"garrisons": {"millbrook": ["free_spears", "hill_slingers"],
			"oldwatch": ["hill_slingers", "free_spears", "hill_slingers", "free_spears"], "ashmoor": ["free_spears", "hill_slingers"],
			"briarfold": ["wildkin", "hill_slingers"]},
	},
}


## {scenario: [steps]}. See the header. "from" is the first turn a step is offered on, so no turn teaches too much at once.
const STEPS := {
	"crown": [
		{"id": "read", "say": "This banner is your army, {main}. Click it to see who marches under it.",
			"more": "The number on a banner counts its fighters. The card shows each unit, who leads them and what they can do next.", "codex": "army"},
		{"id": "march", "say": "Take {target}. Press March on the card, then click {target} on the map.",
			"more": "A small Free Hold guards it. The card shows who should win before you commit. The march is only a plan until you end the turn: the tray at the bottom takes it back.", "codex": "move"},
		{"id": "seal", "say": "Your order waits in the tray. Press End turn: both sides then move at the same moment.",
			"more": "Nobody sees the other's orders first. All of them are carried out together, in one fixed order.", "codex": "orders", "after": ["march"]},
		{"id": "result", "from": 2, "say": "{fought} Press Watch on the map to see the fight, or Skip to go on.",
			"more": "Every battle you fight can be watched this turn. The Chronicle, at the top, keeps what happened and why.", "codex": "battle_rounds"},
		{"id": "recruit", "from": 2, "say": "You have {gold} gold. Click {capital}, press Recruit, and buy one Spearmen unit.",
			"more": "You pay now and the unit joins your army there when the turn ends. Every province you hold pays gold each turn.", "codex": "recruit"},
		{"id": "hire", "from": 2, "say": "{unled} has {units} units and no leader, so it loses heart in battle. Hire a commander here.",
			"more": "{command_rule}", "codex": "hired_commanders"},
		{"id": "research", "from": 3, "say": "Press Research, top left, and choose one thing to learn. It costs no gold.",
			"more": "Your land earns research points every turn. What you learn stays with you for the whole game.", "codex": "research_order"},
		{"id": "queue", "from": 3, "say": "Now queue a second thing behind it, so your scholars never sit idle.",
			"more": "When the first is done, the next begins by itself. You can change the order at any time.", "codex": "research_order", "after": ["research"]},
		{"id": "rest", "from": 2, "say": "{hurt} is wounded. Give it no march this turn and it mends; in a fort like {capital} it mends twice as fast.",
			"more": "An army that stays put heals every turn in your own fort, and every second turn on your open land. On foreign ground it does not heal.", "codex": "rest"},
		{"id": "split", "from": 4, "say": "{over} has {units} units, but its leader can only hold {command}. Click it and press Split to make two armies of it.",
			"more": "Tick units on the card first to choose who goes; with none ticked, half goes. A split happens at once and costs no turn. Two armies can hold two places, or march together and fight as one side.", "codex": "muster"},
		{"id": "merge", "from": 5, "say": "Two of your armies stand at {together}. Click one and press Merge all to make them one, or keep both.",
			"more": "Merging is as free as splitting. Watch the count its leader can hold.", "codex": "muster", "after": ["split"]},
		{"id": "guard", "from": 2, "say": "{capital} will stand empty. Leave an army there, or recruit one: if it falls, you lose.",
			"more": "An empty capital falls to the first army that walks in. One with anyone inside has walls to hide behind.", "codex": "capital"},
		{"id": "gather", "from": 3, "say": "{fort} is better held. Bring {far} up to {near}, beside your other army.",
			"more": "Armies that arrive together fight as one side. One at a time, each meets the whole garrison alone.", "codex": "move", "after": ["march"]},
		{"id": "fort", "from": 3, "say": "Now take {fort} and its fort. March both armies there on the same turn: they fight as one.",
			"more": "A fort is worth more than its gold. Your wounded mend there every turn, and you can recruit there, close to the front.", "codex": "fort_levels", "after": ["gather"]},
		{"id": "advance", "from": 4, "say": "{next} lies between you and {enemy}. Rest first if you are hurt, then march on it.",
			"more": "Two armies side by side are safer than one. Your next recruits can come from the fort you just took.", "codex": "move", "after": ["fort"]},
		{"id": "siege", "from": 4, "say": "{enemy} has walls. March your armies in and you besiege it: the walls fall a little every turn you stay.",
			"more": "More troops bring walls down faster, up to a limit. A Siege Ram, bought where you recruit, helps too.", "codex": "siege", "after": ["fort"]},
		{"id": "win", "from": 4, "say": "Tick Storm now on the army's card when the odds look good. Take {enemy} and you win.",
			"more": "Walls still standing help the defenders, so waiting makes a storm easier. Once the walls are at zero you fight on even ground.", "codex": "storm", "after": ["siege"]},
	],
}

## What the card says when no step is due: the nearest goal. "idle" by what is true now (GuideScript.idle).
const IDLE := {
	"ordered": "Your orders are in. Press End turn when you are ready.",
	"land": "Take more land: each province pays you gold every turn. Then End turn.",
	"spend": "You have {gold} gold. Recruit more at {muster}, nearer the front, or save it. Then End turn.",
	"lead": "{unled} has {units} units and no leader. Hire one where it stands.",
	"push": "March everyone you can spare on {enemy}. Take it and you win.",
}

## How the last battle went, for {fought}.
const FOUGHT := {"won": "You won at {place}.", "lost": "You lost the fight at {place}."}

## The words beside the pointer, by what it points at. Two to four words.
const POINTS := {
	"army": "Click this army", "march": "Press March", "target": "Click here", "seal": "End the turn", "watch": "Watch the battle",
	"capital": "Click your capital", "muster": "Recruit here", "recruit": "Press Recruit", "unit": "Buy one", "hire": "Hire a leader", "research": "Open Research",
	"pick": "Pick one", "queue": "Queue another", "chip": "Tick some units", "split": "Press Split", "merge": "Press Merge all", "fort": "Take this fort",
	"enemy": "Take this capital", "storm": "Tick Storm now", "bring": "Bring the others", "close": "Back to the map",
}

## The card's own words.
const CARD := {
	"count": "{done} of {all}", "why": "Why?", "skip": "Skip", "stop": "Stop the guide", "resume": "Guide me again",
	"why_tip": "Click for the whole rule in the Codex.",
	"skip_tip": "Leave this one out and go on to the next.",
	"stop_tip": "Play on without the guide. The button stays here if you want it back.",
	"resume_tip": "The guide goes on from where you left it.",
	"goal": "Your goal: take {enemy}. Keep {capital}.",
}

## The panel that opens each game (the announcement panel's own form: a title and at most two lines).
const WELCOME := {
	"crown": {"title": "Your first march", "image": "province_taken",
		"lines": ["Take {enemy}, at the far end of the map, and you win. Lose {capital} and you lose.", "I will show you one thing at a time. Skip whatever you like."]},
}

## The card at the end: what the other factions do differently, and a full game as any of them.
const FAREWELL := {
	"won": "{enemy} is yours. You have won.", "lost": "{capital} has fallen. It happens to every crown once.",
	"again": "Play it again", "results": "See the results", "title": "Back to title", "play": "Play {faction}", "lesson": "Their first lesson",
	"head": "Now a full game. Whom will you lead?",
	"factions": {
		"kingdom": ["Order and walls.", "Leaders with large commands, and armies that hold their ground."],
		"beasts": ["Hunger.", "An army that wins a battle feeds and mends at once, so they want to keep fighting."],
		"candlewake": ["The dead, by candlelight.", "Every army carries a flame. Victory feeds it, quiet turns dim it, and the fallen rise to serve."],
	},
}

## The title menu's and the new game screen's words.
const MENU := {"button": "First game", "tip": "A small map, one weak rival and a guide who teaches one thing at a time. 15 to 20 minutes."}

## The first-time hints of a normal game (GuideHints): each once, at the moment it first matters.
const HINTS := {
	"over_command": {"title": "Too many for one leader", "text": "{army} has {units} units and its leader holds {command}. It fights with less heart until you split it or hire a better leader."},
	"over_unled": {"title": "Nobody leads them", "text": "{army} has {units} units and no commander. Hire one at {place}, or it fights with less heart."},
	"wounded": {"title": "Wounded", "text": "{army} is hurt. Without a march it mends: every turn in a fort of yours, every second turn on your open land."},
	"queue_empty": {"title": "Nothing left to research", "text": "{node} is done and nothing waits behind it. Open Research and queue two or three."},
}


static func scenario_for(faction_id: String) -> String:
	for id in SCENARIOS:
		if String(SCENARIOS[id].human) == faction_id:
			return String(id)
	return ""
