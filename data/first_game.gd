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
		"human": "kingdom", "rival": "beasts", "level": "easy", "seed": 1223, "second": true,  # seat 2 is the blue one, as the Crown's banner is
		"title": "First game",
		"line": "A small map, one weak rival, and a guide. About 10 turns.",
		"tip": "The Aurel Crown against a weak Thornmane warband on a small map. The Herald teaches one thing at a time, each by doing it, and you can skip any of it. 15 to 20 minutes.",
		"systems": ["rulers", "paths", "sieges", "independents", "officers"],
		"sides": {
			"kingdom": {"gold": 40, "lands": ["larkrise"], "ruler_at": "larkrise", "armies": [
				{"at": "larkrise", "led": true, "units": ["spearmen", "crossbowmen", "knights"]},
				{"led": false, "units": ["spearmen", "spearmen", "spearmen", "spearmen", "crossbowmen", "crossbowmen"]}]},
			"beasts": {"gold": 10, "armies": [{"led": true, "units": ["tuskers", "tuskers", "fangthrowers"]}]},
		},
		"forts": {"fangridge": 2},
		"garrisons": {"millbrook": ["free_spears", "hill_slingers"],
			"oldwatch": ["hill_slingers", "free_spears", "hill_slingers", "free_spears"], "ashmoor": ["free_spears", "hill_slingers"],
			"briarfold": ["wildkin", "hill_slingers"]},
		"incomes": {"fangridge": 5},
	},
	"clans": {
		"human": "beasts", "rival": "kingdom", "level": "easy", "seed": 5,
		"title": "The Clans' first hunt",
		"line": "About five turns: what is different about the Thornmane Clans.",
		"tip": "The Thornmane Clans against a small Crown garrison, on the first game's map. Only what is different about them: a pack that wins is a pack that feeds. About five turns.",
		"systems": ["rulers", "paths", "sieges", "independents", "officers"],
		"sides": {
			"beasts": {"gold": 40, "lands": ["ashmoor", "briarfold"], "ruler_at": "fangridge", "armies": [
				{"at": "ashmoor", "led": true, "units": ["tuskers", "tuskers", "fangthrowers", "war_bear"], "hurt": 0.4},
				{"at": "briarfold", "led": false, "leader": "fang_sworn", "units": ["tuskers", "fangthrowers", "fangthrowers"]}]},
			"kingdom": {"gold": 0, "armies": [{"led": true, "units": ["spearmen", "spearmen", "spearmen", "crossbowmen", "crossbowmen"]}]},
		},
		"forts": {"crownkeep": 2},
		"garrisons": {"millbrook": ["free_spears", "hill_slingers"], "larkrise": ["hill_slingers", "free_spears", "hill_slingers"],
			"oldwatch": ["hill_slingers", "free_spears", "hill_slingers"]},
		"incomes": {"crownkeep": 4},
	},
	"candlewake": {
		"human": "candlewake", "rival": "kingdom", "level": "easy", "seed": 1225, "preset": "ninth_chandlers_vigil",
		"title": "The Candlewake's first vigil",
		"line": "Five or six turns: what is different about the Candlewake.",
		"tip": "The Candlewake against a small Crown garrison, on the first game's map. Only what is different about them: the flame every army carries, and who keeps it lit. Five or six turns.",
		"systems": ["rulers", "paths", "sieges", "independents", "officers"],
		"sides": {
			"candlewake": {"gold": 40, "lands": ["ashmoor", "briarfold"], "ruler_at": "briarfold", "armies": [
				{"at": "ashmoor", "led": true, "units": ["wickwardens", "gleaners", "hundred_wick"]},
				{"at": "ashmoor", "led": false, "units": ["wickwardens", "wickwardens", "gleaners"]}]},
			"kingdom": {"gold": 0, "armies": [{"led": true, "units": ["spearmen", "crossbowmen", "crossbowmen"]}]},
		},
		"forts": {"crownkeep": 2},
		"garrisons": {"millbrook": ["free_spears", "hill_slingers"], "larkrise": ["hill_slingers", "free_spears", "hill_slingers"],
			"oldwatch": ["hill_slingers", "free_spears", "hill_slingers"]},
		"incomes": {"crownkeep": 4},
	},
}


## {scenario: [steps]}. See the header. "from" is the first turn a step is offered on, so no turn teaches too much at once.
const STEPS := {
	"crown": [
		{"id": "read", "say": "This banner is your army, {main}. Click it to see who marches under it.",
			"more": "The number on a banner counts its fighters. The card shows each unit, who leads them and what they can do next.", "codex": "army"},
		{"id": "march", "say": "Take {target}. Press March on the card, then click {target} on the map.",
			"more": "A small Free Hold guards it. The card shows your odds first: 20/24 means the fight was tried 24 times and you won 20. The tray at the bottom takes an order back.", "codex": "move"},
		{"id": "seal", "say": "Your order waits in the tray. Press End turn: both sides then move at the same moment.",
			"more": "Nobody sees the other's orders first. All of them are carried out together, in one fixed order.", "codex": "orders", "after": ["march"]},
		{"id": "result", "from": 2, "say": "{fought} Press Watch on the map to see the fight, or Skip to go on.",
			"more": "Every battle you fight can be watched this turn. The Chronicle, at the top, keeps what happened and why.", "codex": "battle_rounds"},
		{"id": "hire", "from": 2, "say": "Your army at {unled_place} has {units} units and no leader, so it can't march. Click {capital}, press Recruit and hire a commander who can lead them.",
			"more": "Units march only when a commander or your ruler leads them. {command_rule}", "codex": "led_march"},
		{"id": "recruit", "from": 2, "say": "You have {gold} gold left. Buy one Spearmen unit here too: it joins the army when the turn ends.",
			"more": "Every province you hold pays gold each turn. Gold lying idle wins nothing, but a leader can only hold so many units.", "codex": "recruit", "after": ["hire"]},
		{"id": "research", "from": 3, "say": "Press Research, top left, and choose one thing to learn. It costs no gold.",
			"more": "Your land earns research points every turn. What you learn stays with you for the whole game.", "codex": "research_order"},
		{"id": "queue", "from": 3, "say": "Now queue a second thing behind it, so your scholars never sit idle.",
			"more": "When the first is done, the next begins by itself. You can change the order at any time.", "codex": "research_order", "after": ["research"]},
		{"id": "rest", "from": 2, "say": "{hurt} is wounded. Left without a march it mends: every turn in a fort like {capital}, every second turn out on your land.",
			"more": "An army that stays put heals every turn in your own fort, and every second turn on your open land. On foreign ground it does not heal.", "codex": "rest"},
		{"id": "split", "from": 4, "say": "{over} has {units} units and its leader can lead {command}. Click it, scroll down and press Split to make two armies of it.",
			"more": "Tick units on the card first to choose who goes; with none ticked, half goes. A split happens at once and costs no turn. Units march only when led, so the new army holds the land you took until a leader comes.", "codex": "muster"},
		{"id": "merge", "from": 4, "say": "{join_why} At {together}, click {join} and press Merge into, or keep both.",
			"more": "Merging is as free as splitting. Watch the count its leader can hold. Units march only when a commander or your ruler leads them.", "codex": "muster", "after": ["split"]},
		{"id": "guard", "from": 2, "say": "Good. Now {capital} needs a new garrison: recruit a unit there. If it falls, you lose.",
			"more": "An empty capital falls to the first army that walks in. One with anyone inside has walls to hide behind.", "codex": "capital"},
		{"id": "gather", "from": 3, "say": "{fort} has a stronger garrison. Bring {far} up to {near}, beside your other army.",
			"more": "Armies that arrive together fight as one side. One at a time, each meets the whole garrison alone.", "codex": "move", "after": ["march"]},
		{"id": "fort", "from": 3, "say": "Now take {fort} and its fort. March both armies there on the same turn: they fight as one.",
			"more": "A fort is worth more than its gold. Your wounded mend there every turn, and you can recruit there, close to the front.", "codex": "fort_levels", "after": ["gather"]},
		{"id": "ruler", "from": 5, "say": "{ruler} is your ruler. March him up to your armies: he mends those beside him, and he fights.",
			"more": "\"Kept\", at the top, is the power he keeps for himself: it makes him stronger. The rest bought laws for the realm, like the roads that carry an army two provinces through your own land. If he falls you have not lost: he returns.", "codex": "ruler", "after": ["fort"]},
		{"id": "advance", "from": 4, "say": "{next} lies between you and {enemy}. Rest first if you are badly hurt, then march both armies on it together.",
			"more": "Two armies side by side are safer than one. Your next recruits can come from the fort you just took.", "codex": "move", "after": ["fort"]},
		{"id": "siege", "from": 4, "say": "{enemy} has walls. March everyone in: camp there and the walls fall each turn, or tick Storm to fight at once.",
			"more": "More troops bring walls down faster, up to a limit. A Siege Ram, bought where you recruit, helps too.", "codex": "siege", "after": ["fort"]},
		{"id": "win", "from": 4, "say": "You are strong enough: press the Storm button over {enemy}, then End turn. Take {enemy} and you win.",
			"more": "Walls still standing help the defenders, so waiting makes a storm easier. Once the walls are at zero you fight on even ground.", "codex": "storm", "after": ["siege"]},
	],
	"clans": [
		{"id": "read", "say": "The pack is out at Ashmoor, still hurt from its last fight. Click {main} to see.",
			"more": "The Clans hit hard and wear little armour. They take wounds in every fight, and that is their way.", "codex": "army"},
		{"id": "hunt", "say": "Do not rest them. March on {target}: a pack that wins a fight feeds, and some of its wounds close at once.",
			"more": "Other peoples mend by standing still. The Clans mend a tenth of their health the moment a battle is won, against a rival or a Free Hold.", "codex": "rest"},
		{"id": "pair", "say": "Your second pack waits at {far_place}. Send it to {target} too: two packs on one prey fight as one, and both feed.",
			"more": "Every army on the winning side feeds, so hunt together. Click the second pack, press March, then the same place.", "codex": "move", "after": ["hunt"]},
		{"id": "seal", "say": "Press End turn, and watch what the win does for them.",
			"more": "Orders wait until you end the turn. Then both sides move at the same moment.", "codex": "orders", "after": ["hunt"]},
		{"id": "feed", "from": 2, "say": "{fed} Hunt again while they are fresh: march them all on {next}.",
			"more": "A win mends as much as a whole turn's rest in a fort, and you take land as well. Pick prey they can beat, and keep moving.", "codex": "rest", "after": ["seal"]},
		{"id": "siege", "from": 3, "say": "{enemy} is next. March in and you besiege its walls. The pack does not feed while it waits, so storm when the odds look fair.",
			"more": "The walls fall a little every turn you camp there, but nobody eats until a battle is won.", "codex": "siege", "after": ["feed"]},
		{"id": "win", "from": 3, "say": "The odds look fair: press the Storm button over {enemy}, then End turn. Take {enemy} and you win.",
			"more": "Waiting brings the walls down and brings the Crown more soldiers. The Clans like to go early.", "codex": "storm", "after": ["siege"]},
	],
	"candlewake": [
		{"id": "read", "say": "Every army of yours carries a flame. Click {main}: its card says how high it burns.",
			"more": "The flame runs from 0 to 3. The higher it burns, the harder the army hits. At 0 the host begins to melt.", "codex": "wick"},
		{"id": "merge", "say": "{unled_host} has nobody to lead it. Click it and press Merge into, so one leader gathers the whole host.",
			"more": "Merging is free, and takes the lower of the two flames. Watch how many units the leader can hold.", "codex": "muster"},
		{"id": "hunt", "say": "{main} burns at {flame}, and only victory feeds a flame. March on {target}.",
			"more": "An army that wins a battle burns one higher. A turn without a battle costs it one, unless it waits in a fort of yours.", "codex": "wick"},
		{"id": "vigil", "say": "{ruler} keeps the Vigil: beside her no flame goes out. Send her to {target} as well.",
			"more": "Your armies in her province never burn below 1. She marches as an army of her own, so she needs her own order.", "codex": "ability_vigil", "after": ["hunt"]},
		{"id": "seal", "say": "Press End turn, and see the flame rise.",
			"more": "Orders wait until you end the turn. Then both sides move at the same moment.", "codex": "orders", "after": ["hunt"]},
		{"id": "burn", "from": 2, "say": "{main} burns at {flame} now. {waiting} March on {next}, and bring {ruler}.",
			"more": "A fort you own is a harbour: an army that waits there keeps its flame. Anywhere else, a quiet turn costs one.", "codex": "harbour", "after": ["seal"]},
		{"id": "siege", "from": 3, "say": "{enemy} is next. March in and its walls fall each turn, but a camp is no harbour: the flame dims. Bring {ruler}, who keeps it alight.",
			"more": "Beside her the flame never burns below 1. Storm when the odds over the fort turn fair; until then hold the siege and send more, or feed the flame on a Free Hold nearby.", "codex": "harbour", "after": ["burn"]},
		{"id": "win", "from": 3, "say": "{main} burns at {flame} and the odds look fair: press the Storm button over {enemy}, then End turn. Take {enemy} and you win.",
			"more": "A win raises the flame again, so a storm that succeeds leaves the host hotter than it was.", "codex": "storm", "after": ["siege"]},
	],
}

## What the card says when no step is due: the nearest goal. "idle" by what is true now (GuideScript.idle).
const IDLE := {
	"empty": "{capital} stands empty again. Recruit a unit there before you end the turn.",
	"breach": "The walls of {enemy} are down. End turn: the fight for it comes by itself.",
	"wait": "The walls of {enemy} stand at {walls} and fall each turn you camp. End turn and hold the siege.",
	"ordered": "Your orders are in. Press End turn when you are ready.",
	"land": "Take more land: each province pays you gold every turn. Then End turn.",
	"spend": "You have {gold} gold. Recruit as many as you can use at {muster}, then End turn.",
	"danger": "Your camp at {enemy} is too thin: if the garrison comes out to fight, you likely lose it. Send more men this turn, or march away.",
	"spend_siege": "The walls of {enemy} stand at {walls} and fall each turn you camp. Meanwhile, recruit at {muster} with your {gold} gold.",
	"camp": "The walls of {enemy} stand at {walls} and fall each turn you camp. Bring more men, then End turn.",
	"ruler_too": "The walls of {enemy} stand at {walls}. Your ruler fights too: march him to the camp and look at the odds again.",
	"lead": "{unled} has {units} units and no leader. Hire one where it stands.",
	"lead_front": "Nobody at {muster} could lead new soldiers out. Hire a commander there first.",
	"push": "Move everyone you can spare toward {enemy}, by way of {next}. Take it and you win.",
}

## How the last battle went, for {fought}.
## What the pack's last win did for it, for {fed}.
const FED := {"fed": "The pack fed: {healed} hit points back at once.", "won": "The pack won and lost little.", "none": "No prey yet."}
const WAITING := {"harbour": "This fort would keep the flame, but only a win raises it.", "open": "Wait a turn out here and it dims."}  # {waiting}: by where the host stands
const FOUGHT := {"won": "You won at {place}.", "lost": "You lost the fight at {place}."}

## The words beside the pointer, by what it points at. Two to four words.
const POINTS := {
	"army": "Click this army", "stack": "More armies here: open them", "march": "Press March", "target": "Click here", "way": "This way first", "seal": "End the turn", "watch": "Watch the battle",
	"capital": "Click your capital", "muster": "Recruit here", "recruit": "Press Recruit", "ruler": "Click your ruler", "unit": "Buy one", "hire": "He leads 6", "research": "Open Research",
	"pick": "Pick one", "queue": "Queue another", "chip": "Tick some units", "split": "Press Split", "merge": "Press Merge", "fort": "Take this fort",
	"enemy": "Take this capital", "storm": "Press Storm", "bring": "Bring the others", "close": "Back to the map",
}

## The card's own words.
const CARD := {
	"count": "{done} done", "why": "Why?", "less": "Less", "page": "Codex", "skip": "Skip", "stop": "Stop the guide", "resume": "Guide me again",
	"why_tip": "Tells you the reason, here on the card.", "page_tip": "Opens the page about it in the Codex.",
	"skip_tip": "Leave this one out and go on to the next.",
	"stop_tip": "Play on without the guide. The button stays here if you want it back.",
	"resume_tip": "The guide goes on from where you left it.",
	"goal": "Your goal: take {enemy}. Keep {capital}.",
}

## The panel that opens each game (the announcement panel's own form: a title and at most two lines).
const WELCOME := {
	"crown": {"title": "Your first march", "image": "province_taken",
		"lines": ["Your land is blue, theirs is red. Take {enemy} and you win. Lose {capital} and you lose.", "I will show you one thing at a time. Skip whatever you like."]},
	"clans": {"title": "The first hunt", "image": "battle_won",
		"lines": ["The Clans do not rest. They win, and they eat.", "Take {enemy} and you win."]},
	"candlewake": {"title": "The first vigil", "image": "battle_won",
		"lines": ["The dead march by candlelight, and only victory feeds the flame.", "Take {enemy} and you win."]},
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
	"unled_march": {"title": "Nobody leads them", "text": "{army} has no commander, so it can't march. {help} Your ruler can lead one army too."},
	"over_unled": {"title": "Nobody leads them", "text": "{army} has {units} units and no commander. Hire one at {place}, or it fights with less heart."},
	"wounded": {"title": "Wounded", "text": "{army} at {place} is hurt. The fallen are gone, but the wounded mend while it does not march: every turn in your fort, every second turn on your open land."},
	"queue_empty": {"title": "Nobody chose what comes next", "text": "{node} is done and nothing was queued, so your scholars carry on by themselves. Open Research, press Research on one, then Queue on what should follow."},
}


static func scenario_for(faction_id: String) -> String:
	for id in SCENARIOS:
		if String(SCENARIOS[id].human) == faction_id:
			return String(id)
	return ""
