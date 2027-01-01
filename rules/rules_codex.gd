class_name RulesCodex
## Plain-language rules text for the in-game codex, tooltips and the turn report.
## Every turn event carries a "codex" key naming one of these entries.
## This text is the player-facing statement of the rules in TurnResolver and AutoBattleResolver
## (the "battle_*" and "trait_*" entries); keep them in sync. The battle and trait entries take their
## numbers from AutoBattleResolver's constants (the trait entries start with its TRAIT_TEXT), so a
## retuned number shows up here by itself. StubBattleResolver is a test-only stand-in and has no
## entry: players never see its rules.

## CW-3: the Candlewake's mark (MarkData), whose numbers the Wake's entry reads.
const _WAKE_ROW := MarkData.ROWS.candlewake
const _LEVERS := MendData.LEVERS  # 12-23: the levers of resting
## CW-4: the Candlewake's host and path, whose numbers the path's entries read.
const _WAKE_UNITS := FactionData.PREVIEW_FACTIONS[0].unit_types
const _POURING := PathData.PREVIEW_PATHS.candlewake.nodes
## 12-22: the hired commanders' kinds (OfficerData), whose prices "hired_commanders" reads.
const _CROWN_KINDS := OfficerData.KINDS.kingdom
const _CLANS_KINDS := OfficerData.KINDS.beasts
const _WAKE_KINDS := OfficerData.KINDS.candlewake
const _COMMAND_RULE := "Every leader commands so many units: a cheap commander %d," % OfficerData.COMMAND_CHEAP + " the usual kind %d," % OfficerData.COMMAND_USUAL + " the dear kind %d," % OfficerData.COMMAND_DEAR + " a ruler %d." % OfficerData.COMMAND_RULER + " Leaders fighting on one side add theirs together, and a side with no leader commands %d." % OfficerData.COMMAND_NONE + " Every %d units beyond that cost the side 1 morale in battle," % OfficerData.COMMAND_STEP + " at most %d. Two led armies are steadier than one great stack under one leader." % OfficerData.COMMAND_MAX

## cwhost (ai/ai_wick.gd): how the Candlewake's computer gathers its host and presses the win, in "The computer and Wick".
const HOST_WORDS := (" With one rival left, it gathers its armies in one province into one host (a merge takes the lower flame, so at one flame it costs nothing; a small band one flame hotter joins too, and any hotter band while it keeps too many armies for its land), never merging an army at flame 0 into one that burns. An army at flame 0 gains nothing from a harbour (it gutters there too), so it goes to Mother Tallow's Vigil when she is in reach, or marches with the host, where the next win relights it. Once its armies are %.1f times the strength it can see of every rival and it holds half the land or more, it presses the win" % AIWick.PRESS_RATIO) + (": every army marches on the host and the rival's capital whatever the flame, and it storms that capital at %d%% odds or better." % AIWick.PRESS_STORM_PCT)

## The sentence of "fighting_the_candlewake" about the shipped Harvest, which a harvest design swaps for its own (DeadRules.codex_text).
const FIGHT_HARVEST := ", and their ruler Half-Death raises the fallen as Wickwardens when it wins in its own province (Harvest)."

const ENTRIES := {
	# --- the basic terms (#8): the map, gold, armies, units and their stats. The map's tooltips link here
	# (TooltipText.CODEX). The terrain and fort numbers match AutoBattleResolver.TERRAIN and FORT_DEFENSE;
	# tests/test_codex_terms.gd checks them. Plain text only (no [url] links): tooltips quote these too.
	"province": {
		"title": "Province",
		"text": "The map is made of provinces. Each has a terrain (plains, forest or hills), an income in gold per turn and an owner: a faction, or nobody if it is neutral. Some have a fort, and each faction has a capital. Provinces joined by a road are neighbors, and armies move from a province to a neighbor. A province becomes yours when your armies are the only ones in it after a turn's battles. It stays yours, paying you its income every turn, until someone else captures it.",
	},
	# --- MVP-1 (#141): the one screen the first-game guide (ui/first_game_guide.gd) links to. Plain text, no links: the
	# codex panel links the other entries' titles by itself.
	"how_to_play": {
		"title": "How to play",
		"text": "A game is a string of turns, and every turn goes the same way.\n"
			+ "1. Read: the Chronicle opens with what happened last turn, one card per announcement, and the medallions down the left edge are the same news. Click a card's place to see it on the board. See The Chronicle.\n"
			+ "2. Plan: the board is the game. Click one of your armies and press March on its card, or click your capital and press Recruit. Every order shows its forecast before you give it, stands on the board with its number and waits in the tray along the bottom, where its cross cancels it. See The Table.\n"
			+ "3. Commit: press End turn, the seal at the bottom right. In your first game it opens the Chronicle's Plan first, your orders as sentences with their forecasts, and you seal them there. See Review before sealing.\n"
			+ "4. Resolve: everyone gives orders at the same time, without seeing anyone else's, and then all of them resolve together in one fixed order (see How a turn resolves). Nobody gets to react to what you chose this turn.\n"
			+ "5. Watch: battles play out on the land, and you can watch the ones you care about from their cards, or skim the rest. See Watching a battle. Then read the next turn and plan again.\n"
			+ "In a game of two, you win by capturing the enemy capital. In a game of three, a faction whose capital falls is out, and you win by being the last one standing or, where Win by land is ticked, by holding two thirds of the provinces at the end of two turns in a row.\n"
			+ "No rule is hidden. Hover any number to see where it comes from, and right-click it (or press F1 while hovering) to open its codex entry. The Codex button in the row under your realm's name opens this book at any time, and the ? beside it lists every key and mouse binding. When you want every number on the board at once, the lenses show it (see Map lenses).",
	},
	# --- UX-9 (#234): the War Table's pieces, one short entry each, linked from How to play.
	"the_table": {
		"title": "The Table",
		"text": "The board fills the screen, and everything else sits on it. Top left, your realm's plaque (gold, income, turn and ruler) with the row of buttons under it: Research, Magic, Ruler, Chronicle, Turn report, Lenses, Codex and ?. Down the left edge, the medallions of this turn's news. Top right, your rivals and the Menu. Click an army or a province and its card opens beside it with what it can do: an army's card marches, splits and merges, a province's card recruits and fortifies. Your orders stand on the board, numbered, and wait in the tray along the bottom with the gold they leave; the seal at the bottom right ends the turn. Esc closes the topmost thing, one at a time.",
	},
	"the_chronicle": {
		"title": "The Chronicle",
		"text": "The column on the right that tells a turn as a story. Read is what happened: one card per announcement, sorted by what matters most to you (or by place, or by kind), each with its place on the board, Watch and Battle report on a battle, and a ? for its rule. Hide the kinds you don't need, pin a card to keep it, dismiss the rest; Full report at its foot is every line of the turn. Plan is what you are about to do: your orders as sentences, each with its forecast, what still needs you, the gold your orders leave, and the seal. It opens by itself when something important happened, and the Chronicle button in the row under your realm's name opens it any time. See Review before sealing.",
	},
	"notice_medallions": {
		"title": "Medallions",
		"text": "The round images down the left edge of the board: one for each of this turn's announcements, newest on top, the same news as the Chronicle's cards. Each kind of news has its own image: a battle won or lost, an army lost, a province taken or lost, a siege, a ruler fallen or returned, research done, a ritual cast, recruits raised, the treasury, and what needs you. Hover one to read its headline, click it to open its card in the Chronicle, right-click it to dismiss it.",
	},
	# --- MVP-2 (#163): the six boxes on the new game screen, all ticked by default. Plain text, no links: the codex panel links
	# the other entries' titles by itself. Each line says what the system adds; its own entry has the rules.
	"game_systems": {
		"title": "Game systems",
		"text": "A new game plays with six systems, and every one starts ticked on the new game screen (Quick start has them all too). Each is a choice: untick a box and the game plays without it, as the simpler game underneath.\n"
			+ "Rulers: each side is led by a ruler, and the power it spends buys mandates for the whole nation. See Ruler.\n"
			+ "Paths: each faction researches a path of upgrades, and swears an Oath that locks it in and transforms its people. Needs rulers. See Paths of ascension.\n"
			+ "Forts & sieges: forts have levels and walls, you recruit at any fort you own, and an army that marches into an enemy fort with a garrison inside besieges it. See Fort levels.\n"
			+ "Magic: spells, mages and rituals, learned by research. Needs paths. See Magic.\n"
			+ "Fog of war: you see exactly only near your land and your armies, and what you saw last beyond. See Fog of war.\n"
			+ "Independents: every neutral province starts with a garrison of free fighters you must beat to take it. See Independents: the Free Holds.\n"
			+ "Ticking a box ticks the ones it needs, and unticking one unticks the ones that need it. A game keeps the systems it started with: a saved game loads with its own, and a rematch starts from the last game's.",
	},
	"neutral": {
		"title": "Neutral provinces",
		"text": "A neutral province belongs to nobody, so its income goes to nobody. At the start every province except the capitals is neutral. On the map it has a slate-grey ring and a shield emblem. There are no neutral armies, so an army that moves into a neutral province captures it without a fight, unless an enemy army arrives there in the same turn.",
	},
	"capital": {
		"title": "Capital",
		"text": "Each faction starts in its capital, marked with a crown on the map. Your capital is the only place you can recruit, and only while you hold it. Capture the enemy capital to win the game: it is captured like any other province. If both capitals fall in the same turn, the game is a draw.",
	},
	"fort": {
		"title": "Fort",
		"text": "Some provinces have a fort, drawn as a small tower on the map. An army holding a province with a fort gets +2 defense in battles there, on top of the terrain. Only the defender gets it, never armies that just arrived. A fort does not change income. In a game with magic, the Crown's Bastion raises a fort for good, at most 2 per faction, ever. In a game with forts and sieges, a fort has a level (a palisade, a keep or a citadel) and walls instead: it is where you recruit, an enemy army that marches in besieges it instead of fighting while its walls stand, and its walls help a stormed garrison. See Fort levels, Walls and Siege.",
	},
	# --- forts and sieges (M3c S-1a, #98; design/M3C_SIEGES.md §9.6): only a game with sieges uses these rules. The
	# numbers come from FortData, so a retuned fort shows up here by itself. Plain text: tooltips quote them.
	"fort_levels": {
		"title": "Fort levels",
		"text": "In a game with forts and sieges, every fort has a level. A palisade has %d walls" % FortData.LEVELS[1].walls
			+ " and takes %d recruits a turn, troops only;" % FortData.LEVELS[1].recruits
			+ " a keep has %d walls" % FortData.LEVELS[2].walls + " and takes %d, commanders and siege engines too;" % FortData.LEVELS[2].recruits
			+ " a citadel has %d walls" % FortData.LEVELS[3].walls + " and takes %d." % FortData.LEVELS[3].recruits
			+ " Every capital starts as a citadel, and Stonegate and Blackwood as keeps. A Fortify order builds a palisade in a province you own, or turns a palisade into a keep; citadels stand only at capitals."
			+ " Walls repair by the level each turn no enemy army is there: a palisade %d," % FortData.LEVELS[1].repair
			+ " a keep %d," % FortData.LEVELS[2].repair + " a citadel %d." % FortData.LEVELS[3].repair,
	},
	"palisade": {
		"title": "Palisade",
		"text": "The first fort level: %d walls," % FortData.LEVELS[1].walls + " %d recruits a turn, troops only," % FortData.LEVELS[1].recruits
			+ " and %d wall strength repaired a turn." % FortData.LEVELS[1].repair
			+ " You build one with a Fortify order in a province you owned at the start of the turn, for %d gold" % FortData.LEVELS[1].cost
			+ " and %d turns of work." % FortData.LEVELS[1].turns
			+ " It is mainly a place to recruit nearer the front: its walls hold off a small raid for a few turns but barely slow a real army, and they make a storm only a little dearer.",
	},
	"keep": {
		"title": "Keep (fort level)",
		"text": "The second fort level: %d walls," % FortData.LEVELS[2].walls
			+ " %d recruits a turn, commanders and siege engines included," % FortData.LEVELS[2].recruits
			+ " and %d wall strength repaired a turn." % FortData.LEVELS[2].repair
			+ " Stonegate and Blackwood start as keeps; anywhere else you build one by fortifying a palisade you own, for %d gold" % FortData.LEVELS[2].cost
			+ " and %d turns of work." % FortData.LEVELS[2].turns + " A keep is the most a fort outside a capital can be.",
	},
	"citadel": {
		"title": "Citadel",
		"text": "The highest fort level, found only at capitals: %d walls," % FortData.LEVELS[3].walls
			+ " %d recruits a turn," % FortData.LEVELS[3].recruits + " and %d wall strength repaired a turn." % FortData.LEVELS[3].repair
			+ " Behind full walls a stormed garrison gets +%d defense." % (FortData.WALLS_DEFENSE_PER_STEP * ((FortData.LEVELS[3].walls + FortData.WALL_STEP - 1) / FortData.WALL_STEP))
			+ " A citadel can't be built anywhere else.",
	},
	"recruit_at_forts": {
		"title": "Recruiting at forts",
		"text": "In a game with forts and sieges you recruit at any fort you own, not only at your capital. Each fort takes only so many recruits a turn, troops, commanders and siege engines all counting: a palisade %d," % FortData.LEVELS[1].recruits
			+ " a keep %d," % FortData.LEVELS[2].recruits + " a citadel %d." % FortData.LEVELS[3].recruits
			+ " Commanders and engines need a keep or a citadel. A fort you capture takes recruits from " + FortData.CAPTURE_WAIT_WORDS[FortData.CAPTURE_WAIT] + " (taken on turn 7, it recruits from turn %d)," % (7 + FortData.CAPTURE_WAIT + 1)
			+ " but a fort of yours that you retake within %d turns of losing it recruits again at once." % FortData.RETAKE_TURNS
			+ " A fort you build takes recruits from the turn after it stands. Nobody can recruit at a fort that was cut off by a siege at the start of the turn. Recruits join the first army of yours there, or form a new one, and every recruit and Fortify order is paid from one pool of gold, in the order you gave them.",
	},
	"fortify": {
		"title": "Fortify",
		"text": "A Fortify order builds the next fort level in a province you owned at the start of the turn: a palisade where there is no fort (%d gold," % FortData.LEVELS[1].cost
			+ " %d turns of work)," % FortData.LEVELS[1].turns + " or a keep where there is a palisade (%d gold," % FortData.LEVELS[2].cost
			+ " %d turns)." % FortData.LEVELS[2].turns
			+ " It is paid with your recruits, from the same gold, and refused at no cost if you can't pay or lose the province that turn. You build one fort at a time, never at a capital, never beyond a keep, and never where an enemy army stands. Work starts the next turn; the new level stands at the end of its last turn of work, at full walls, and takes recruits from the turn after."
			+ " A palisade ordered on turn 7 stands at the end of turn %d" % (7 + FortData.LEVELS[1].turns)
			+ " and takes recruits from turn %d." % (8 + FortData.LEVELS[1].turns),
	},
	"construction": {
		"title": "Construction",
		"text": "A fort being built gets one turn of work each turn no enemy army stands in its province. While an enemy army is there work stops, but nothing done is lost. If the province is captured, the site is razed: the work and the gold are lost, and the province keeps the level it had. The construction chip shows how many turns of work are done.",
	},
	"walls": {
		"title": "Walls",
		"text": "Every fort has walls: a palisade %d," % FortData.LEVELS[1].walls + " a keep %d," % FortData.LEVELS[2].walls
			+ " a citadel %d." % FortData.LEVELS[3].walls
			+ " They drop only by siege damage, and rise only by repair or a finished level. While they stand, an enemy army that marches into the fort with a garrison inside besieges it instead of fighting."
			+ " If the besiegers storm, every fighter of the garrison gets +%d defense" % FortData.WALLS_DEFENSE_PER_STEP
			+ " for every %d wall strength still standing, rounded up." % FortData.WALL_STEP
			+ " At 0 the fort is breached, and the battle there comes on its own.",
	},
	"repair": {
		"title": "Repairing walls",
		"text": "Each turn no army of another faction stands in a fort's province, its walls rise by the fort's level: a palisade +%d," % FortData.LEVELS[1].repair
			+ " a keep +%d," % FortData.LEVELS[2].repair + " a citadel +%d, up to full." % FortData.LEVELS[3].repair
			+ " So a breached fort is whole again in %d turns, whatever its level." % (FortData.LEVELS[1].walls / FortData.LEVELS[1].repair)
			+ " Walls never repair under siege, and a captured fort keeps its walls as they were.",
	},
	"siege": {
		"title": "Siege",
		"text": "An army that ends its move at an enemy fort with standing walls and a garrison inside doesn't fight: it besieges. No order is needed, to besiege or to hold. The siege camp goes up at once, so the walls already drop that turn."
			+ " From the siege's second turn the fort is cut off, if the besiegers have at least half as many troops as the garrison. The garrison can hold, sally out or leave; the besiegers can wait, storm or leave."
			+ " A siege that is kept up always ends: the walls drop by at least %d a turn, and at 0 the fort is breached and the battle there comes on its own." % FortData.SIEGE.camp
			+ " A siege is lifted when the besiegers are gone, and the fort falls when the garrison is gone.",
	},
	"inside_outside": {
		"title": "Inside and outside the walls",
		"text": "1. Walls help most if the enemy storms them: +%d defense" % FortData.WALLS_DEFENSE_PER_STEP
			+ " for every %d wall strength left." % FortData.WALL_STEP
			+ " 2. A sally, a relief army, armies arriving together, and the fight after the breach are all in the open: nobody gets walls or ground, but the garrison's own fighters keep +%d cover from their fort." % FortData.COVER_DEFENSE
			+ " 3. An empty fort falls to whoever walks in. 4. From the turn after a real army besieges a fort, the fort is cut off: nobody can recruit there, and its income goes to the besiegers. A handful of pickets cuts nothing off."
			+ " The garrison is the fort owner's armies that were there at the start of the turn and didn't move, a ruler's army too: they are inside the walls. Everyone else in the province is outside: enemy armies, and the owner's armies that arrive this turn, a relief army. If the owner's armies arrive while no enemy is there, they simply go in; if an enemy is there or arrives too, the whole garrison comes out to fight beside them, in the open."
			+ " A neutral fort is the one exception to an open battle where nobody gets the ground: in a game with independents its Free Holds garrison meets you in the open and holds the ground, so it gets the terrain's bonus, but no walls and no cover.",
	},
	"siege_damage": {
		"title": "Siege damage",
		"text": "Each turn of a siege the walls drop by the besiegers' siege damage: %d for the siege camp," % FortData.SIEGE.camp
			+ " +%d" % FortData.SIEGE.engine + " for every %d troops," % FortData.SIEGE.per_troops
			+ " rounded down, at most +%d," % FortData.SIEGE.troops_max
			+ " and +%d for each siege engine they carry," % FortData.SIEGE.engine
			+ " at most %d," % FortData.SIEGE.engines_max + " and at most one for every %d troops." % FortData.SIEGE.troops_per_engine
			+ " Never more than %d a turn." % FortData.SIEGE.max
			+ " So a raid drops the walls by %d a turn," % FortData.SIEGE.camp
			+ " and %d troops or more" % (FortData.SIEGE.per_troops * FortData.SIEGE.troops_max) + " by %d." % (FortData.SIEGE.camp + FortData.SIEGE.troops_max)
			+ " Troops are the units that fight; commanders, rulers and engines are not troops.",
	},
	"cut_off": {
		"title": "Cut off",
		"text": "From a siege's second turn, while the besiegers have at least half as many troops as the garrison (rounded up), the fort is cut off: nobody can recruit there, not even with a ruler; its base income goes to the besieging faction, and its owner's other income there is lost. It still counts as its owner's for research and victory."
			+ " Besiegers with fewer troops than that are pickets: they still drop the walls, but cut nothing off. Lift the siege and the income returns that turn, and recruiting the next.",
	},
	"storm": {
		"title": "Storm",
		"text": "A Storm order sends every army of yours at an enemy fort against its garrison, your ruler's army too: to keep an army out, move it away. The garrison defends with its walls, +%d defense" % FortData.WALLS_DEFENSE_PER_STEP
			+ " for every %d wall strength left, rounded up, and with its terrain." % FortData.WALL_STEP
			+ " You can storm from the march, with armies that arrive this turn, and a storm is ordered once for each fort. Storming walls that still stand is costly: measured with the real battle rules, it takes about a third more army than winning in the open, and loses about twice as many fighters."
			+ " If no army of yours is there after movement, or the garrison is gone, the storm is called off at no cost. Breached walls can't be stormed: the battle there comes on its own.",
	},
	"sally": {
		"title": "Sally",
		"text": "A Sally order brings one army of your besieged garrison out to attack every army outside the walls. It fights in the open: nobody defends, so nobody gets walls or terrain, but your fighters from inside keep +%d cover." % FortData.COVER_DEFENSE
			+ " If the sally wins, the siege is lifted. If it loses, the armies that came out are destroyed; armies that stayed inside are unharmed, and if none stayed, the besiegers take the fort. An army with a move order is leaving, not sallying. A sally given with a relief army happens only if that relief army reaches the walls; when it does, the whole garrison comes out beside it anyway.",
	},
	"relief": {
		"title": "Relief",
		"text": "A relief army is your army arriving at your own fort while its walls stand and its garrison is inside, with an enemy there or arriving too, besieged or not. It is outside the walls, so they meet in the open, where nobody defends, and the whole garrison, your ruler's army too, comes out to fight beside it: the garrison's fighters keep +%d cover, the arriving army gets none." % FortData.COVER_DEFENSE
			+ " If they win, the enemy is gone, a siege is lifted, and the arriving army goes inside from the next turn. If they lose, the arriving army and the garrison that came out are all destroyed, and the fort falls. With no enemy there, the army simply goes in.",
	},
	"breach": {
		"title": "Breach",
		"text": "At 0 wall strength a fort is breached. If the garrison and the enemy are both still there at the next battles, they fight on their own, with no order, in the open: nobody defends and nobody gets terrain, but the garrison's fighters keep +%d cover among the ruins." % FortData.COVER_DEFENSE
			+ " An army arriving at a breached fort with a garrison fights it at once, with no siege. Storm and sally orders at a breached fort are refused. The walls repair once no enemy army is there.",
	},
	"empty_fort": {
		"title": "Empty forts",
		"text": "A fort with nobody inside falls to the first army that walks in, as any province does, with its level and its walls as they are; any construction there is razed. Its new owner can recruit there from " + FortData.CAPTURE_WAIT_WORDS[FortData.CAPTURE_WAIT] + ". If its owner's army and an enemy arrive together, they meet in the open and the winner holds it. A fort only delays an enemy if someone holds it.",
	},
	# 12-22 (province defense): DefenseRules, numbers from DefenseData
	"province_defense": {
		"title": "Province defense",
		"text": "Every province you own keeps a levy of up to %d weak defenders who never leave it:" % DefenseData.CAP
			+ " it grows to %d by itself," % DefenseData.NATURAL + " %d gold raises it by 1, and whoever takes the province starts from 0." % DefenseData.COST
			+ " The number on a province's shield is its defense: that many levy fighters (%d hit points," % DefenseData.STATS.hp
			+ " attack %d," % DefenseData.STATS.attack + " defense %d," % DefenseData.STATS.defense + " morale %d each)." % DefenseData.STATS.morale
			+ " When an enemy army marches in they fight on your side and hold the ground, beside any army of yours there or alone, so they get the terrain's bonus. Every levy fighter that falls is a level lost, the survivors are whole again next turn, and if you lose the battle the level is 0."
			+ " A province gains a level for every %d turns in a row with no battle and no enemy army there," % DefenseData.GROW_TURNS
			+ " up to %d;" % DefenseData.NATURAL + " land you hold when the game starts begins at %d." % DefenseData.START
			+ " Raise defense on a province's card adds a level for %d gold," % DefenseData.COST
			+ " one level a turn in each province, up to %d. It is paid with your recruits, from the same gold, and stands from the next turn." % DefenseData.CAP
			+ " At a fort, in a game with forts and sieges, it is walls or levy, never both: the levy fights only when no army of yours is there, in the open before the fort, and the walls do nothing for it."
			+ " Each faction's levy has its own name, which a province's card gives, and fights the same. Mandates and paths leave a levy alone."
			+ " Under fog of war you see a rival province's defense where you see the province; elsewhere its shield shows a question mark, and forecasts assume %d." % DefenseData.NATURAL,
	},
	"trait_siege_engine": {
		"title": "Siege Engine",
		"text": FortData.ENGINE_RULE
			+ " Engines are carried by an army, not units in it: they never fight, add no hit points and are never hit. Recruit them at a keep or a citadel, into an army of yours there that has a fighter;"
			+ " at most %d ride with one army. They move with their army and are lost with it." % FortData.ARMY_ENGINES_MAX,
	},
	"unit_siege_ram": {
		"title": "Siege Ram",
		"text": "The Aurel Crown's siege engine, %d gold. " % FortData.ENGINES.kingdom.cost + FortData.ENGINES.kingdom.text,
	},
	"unit_wallbreakers": {
		"title": "Wallbreakers",
		"text": "The Thornmane Clans' siege engine, %d gold. " % FortData.ENGINES.beasts.cost + FortData.ENGINES.beasts.text,
	},
	"unit_guttering_ram": {
		"faction": "candlewake",
		"title": "Guttering Ram",
		"text": "The Candlewake's siege engine, %d gold. " % FortData.ENGINES.candlewake.cost + FortData.ENGINES.candlewake.text,
	},
	"terrain_plains": {
		"title": "Plains",
		"text": "Open flat land. Plains give no bonus in battle to either side, and Knights charge at full strength here. Like all terrain, plains do not change movement or income.",
	},
	"terrain_forest": {
		"title": "Forest",
		"text": "Dense woodland. An army holding a forest province gets +2 defense in battles there; armies that just arrived get nothing. Knights' charge is weaker in a forest. Terrain does not change movement or income. In a game with paths, the Thorn Wild's Wild Spreads can turn other provinces to forest for good.",
	},
	"terrain_hills": {
		"title": "Hills",
		"text": "Rugged high ground. An army holding a hills province gets +1 defense and +1 attack in battles there; armies that just arrived get nothing. Terrain does not change movement or income.",
	},
	"gold": {
		"title": "Gold",
		"text": "Your treasury, shown on your realm's plaque (top left) with your income per turn. You spend gold to recruit units at your capital, and you earn more at the end of every turn from the provinces you own. Recruits are paid when the turn resolves, from the gold you had before that turn's income. Gold never goes below zero: a recruit you can't afford is cancelled, and the turn report says why.",
	},
	"army": {
		"title": "Army",
		"text": "A group of units in one province, usually led by a commander. Orders go to whole armies: each can move once per turn to a neighboring province, or hold where it is. Its badge on the map counts its units, not its commander. All your armies in a province fight a battle there together, on one side. New recruits join an army at your capital, or form a new one. An army is destroyed when its side loses a battle (there are no retreats yet), or when every fighter in it has fallen. Every army has a name it keeps until it is gone (see Army names).",
	},
	# #55: the turn report names armies (TurnReportText.army_name); this says how.
	"army_names": {
		"title": "Army names",
		"text": "The turn report, the map's side panel, your orders and the battle reports call every army by a name it keeps until it is gone, so you can follow it from line to line, from turn to turn and from the report to the map. A ruler's army is named after its ruler, like King Corvane I. Every other army is named by its number, like the Crown's 3rd or the Clans' 12th. Each faction numbers its own armies in the order it raises them, 1st, 2nd, 3rd, with no numbers skipped, and never gives a number twice. An army keeps its name wherever it goes, whoever joins it and whoever else falls. The name comes with who is in the army, like the Crown's 1st (Spearmen and Knight Captain), and on the map with where it stands.",
	},
	"commander": {
		"title": "Commander",
		"text": "The leader of an army: the Knight Captain for the Aurel Crown, the Warchief for the Thornmane Clans. An army has at most one, and it is not counted among the army's units. In battle it fights from the back line, so enemies reach it only after every unit in front of it has fallen. While it stands, its side gets extra morale and the commander's own trait: Inspire or Pack Leader.",
	},
	# --- 12-22 (docs/cloud-run-1222-commanders.md): hired commanders (OfficerRules). The numbers are OfficerData's.
	"hired_commanders": {
		"title": "Hiring commanders",
		"text": "In a game with Hired commanders (a box on the new game screen) a commander is a named person you hire for gold where you recruit: at your capital, and with forts at any keep or citadel you own. The recruit list has a row for them above the units.\n"
			+ "One leads each army. An army has one commander or none, and a ruler's army is the ruler alone: no units and no commander join it. An army without a commander moves and fights like any other; it only lacks what a leader gives.\n"
			+ "What a leader gives: +%d morale to its side while it stands, its own trait, and under fog its army sees as far as a scout. It fights from the back line, so it is reached only when every unit in front has fallen.\n" % AutoBattleResolver.COMMANDER_MORALE
			+ "Each people has three kinds. Aurel Crown: the Banneret (%d gold, Shield Wall)," % _CROWN_KINDS[0].cost + " the Knight Captain (%d, Inspire)" % OfficerData.OLD_COSTS.knight_captain + " and the Lord Marshal (%d, Baggage Train)." % _CROWN_KINDS[1].cost
			+ " Thornmane Clans: the Fang-Sworn (%d, Berserk)," % _CLANS_KINDS[0].cost + " the Warchief (%d, Pack Leader)" % FactionData.FACTIONS[1].commander.cost + " and the Packmother (%d, Lick Wounds)." % _CLANS_KINDS[1].cost
			+ " A third people, where it plays, has its own page.\n"
			+ "Rulers. Your ruler leads the first army without a commander that it stands with: march that army and the ruler rides with it; march the ruler alone and they part. An army the ruler leads takes no commander. A ruler still fights in its own rank, and its death costs what it always did.\n"
			+ "Command. " + _COMMAND_RULE + " An army's card says it: \"Leads 4/6\". The numbers count units, not hit points; commanders, rulers and summoned creatures are not units.\n"
			+ "The price rises. Your first %d living commanders cost their list price;" % OfficerData.FREE + " every living commander beyond that makes the next one %d gold dearer, and the price's hover shows it." % OfficerData.STEP + " You hire at most %d a turn.\n" % OfficerData.HIRES_A_TURN
			+ "Moving them: on an army's card, under Armies here, drag the commander to an army of yours in the same province, or press Swap commanders. An army that has a leader refuses a second: swap them instead. When two led armies merge, the army being joined keeps its leader, and the other stays behind in the province as an army of its own; the card says so before you order it.\n"
			+ "When one falls in battle it is gone, the turn report names it, and your next hire is cheaper again. Commanders gain nothing with experience.",
	},
	"led_march": {
		"title": "Units march only when led",
		"text": "In a game with Hired commanders, units march only when somebody leads them: a commander, or your ruler, who then marches with them. A commander alone, a ruler alone and summoned creatures on their own march freely.\n"
			+ "Units nobody leads hold where they stand. They fight there, defend, join and leave armies in their province, and new recruits wait at your capital until a leader comes. The army's card says so, and March stays closed until somebody can lead them.\n"
			+ "Finding a leader: hire a commander where they stand, if you recruit there; or march a commander or your ruler to them, and give them the commander on the card under Armies here. Orders inside a province come before marches, so an army given a commander this turn marches this turn. If a leader falls away from home, the units hold there until another comes: a commander alone marches one province a turn, and a keep or citadel you own hires one on the spot.\n"
			+ "Your ruler leads troops: one march order takes the ruler and the army they lead, from either card. When several armies stand with your ruler, the ruler's card asks which one marches along, or none. The ruler leads one army without a commander a turn; armies with a commander of their own can go to the same place as well. A ruler commands %d units.\n" % OfficerData.COMMAND_RULER
			+ "The other peoples play by the same rule, so a rival army with no leader can't march at you this turn, and the forecasts don't count it as coming. Under fog, an army you don't see clearly counts as led.",
	},
	"caster_commanders": {
		"title": "Caster commanders",
		"text": "In a game with Casters ticked (it needs Hired commanders and Magic) each people can hire one more kind of commander: a caster. The Aurel Crown's is the Sunstone Magister, the Thornmane Clans' the Briar-Seer; a third people's is on its own page. A caster commander costs %d gold" % OfficerData.CASTERS.kingdom.cost + " and commands only %d units." % OfficerData.COMMAND.sunstone_magister + " " + OfficerData.CASTER_TEXT
			+ " Mastery is how good a caster is, from +0 to +3, and it makes the same spells stronger: a bolt deals 1 more damage a point, Dawn Blessing heals 4 more, Call the Pack calls 1 more wolf. A mage casts at +0, a caster commander at +%d," % OfficerData.CASTER_MASTERY + " a ruler at its ability rank minus 1 in its own schools; a school's mastery node and your people's transformation each add 1 for every caster. Nobody gains mastery by experience: research raises it. An army's card says what its caster does: \"Casts Sunlance · Mastery 1\". A caster commander and mages in one army each cast at their own mastery.",
	},
	"hired_commanders_wake": {
		"faction": "candlewake",
		"title": "The Candlewake's commanders",
		"text": "In a game with Hired commanders (see Hiring commanders) the Candlewake hire three kinds: the Pallbearer (%d gold, Pall)," % _WAKE_KINDS[0].cost + " the Lamplighter (%d, Toll)" % FactionData.PREVIEW_FACTIONS[0].commander.cost + " and the Wick-Trimmer (%d, Trimmed Wick)." % _WAKE_KINDS[1].cost
			+ " With Casters ticked they also hire the Vigil-Keeper (%d gold): a caster commander (see Caster commanders) who keeps the Vigil in the field." % OfficerData.CASTERS.candlewake.cost + " Its army's flame does not fall on a quiet turn. The ruler's Vigil is another thing: Mother Tallow's lifts the flame of every army in her province."
			+ " A commander never cools the army it joins, and its own blows don't follow the flame: only the regulars fight at flame minus 1.",
	},
	"trait_baggage_train": {
		"faction": "kingdom",
		"title": "Baggage Train (the Lord Marshal)",
		"text": OfficerData.MARCH_TRAITS["Baggage Train"].text + " It works anywhere on the map, in the last steps of the turn. It heals units only: not the Lord Marshal, not a ruler, not summoned creatures, and nobody under a curse that stops healing. A trait of the march: it changes no battle.",
	},
	"trait_lick_wounds": {
		"faction": "beasts",
		"title": "Lick Wounds (the Packmother)",
		"text": OfficerData.MARCH_TRAITS["Lick Wounds"].text + " A battle on a border counts. It heals units only: not the Packmother, not a ruler, not summoned creatures, and nobody under a curse that stops healing. A trait of the march: it changes no battle.",
	},
	"trait_trimmed_wick": {
		"faction": "candlewake",
		"title": "Trimmed Wick (the Wick-Trimmer)",
		"text": OfficerData.MARCH_TRAITS["Trimmed Wick"].text + " In the Wick step a quiet turn outside a harbour would drop the flame by 1; under a Wick-Trimmer it stops at %d." % OfficerData.TRIM_FLOOR + " It lifts nothing above that, and it ends when the Wick-Trimmer falls or leaves the army. A trait of the march: it changes no battle.",
	},
	"units": {
		"title": "Units",
		"text": "The fighters in an army. The Aurel Crown has Spearmen, Crossbowmen and Knights; the Thornmane Clans have Tuskers, Fangthrowers and War Bears. Every kind of unit has hit points, attack, defense, morale and a recruit cost, plus one trait. Hover a unit's line in the side panel, or a recruit button, to see its numbers. Wounds carry over between battles, and a unit that falls is gone for good.",
	},
	"stat_hit_points": {
		"title": "Hit points",
		"text": "How much damage a unit can take. Every hit in battle takes some away, and a unit at 0 falls and is gone for good. A wounded unit stays wounded until it mends, and it mends slowly, when its army rests (see Rest). A side breaks once it has lost a large enough share of the hit points it started the battle with (see Morale and routs).",
	},
	"stat_attack": {
		"title": "Attack",
		"text": "How dangerous a unit's strikes are. Each round of a battle every unit attacks once. The further its attack is above the target's defense, the more likely it is to hit, and a higher attack deals more damage with every hit. A defender on hills, Berserk and Pack Leader add attack in battle. Hit chance and damage has the exact numbers.",
	},
	"stat_defense": {
		"title": "Defense",
		"text": "How hard a unit is to hurt. The further its defense is above the attacker's attack, the less likely an attack is to hit it, and every hit that lands deals less damage. A defender's terrain and fort, and Shield Wall, add defense in battle. Hit chance and damage has the exact numbers.",
	},
	"stat_morale": {
		"title": "Morale",
		"text": "Courage: how much a side can lose before it breaks and flees. In battle a side's morale is the average morale of its units, raised while its commander or ruler stands (more with Inspire) and lowered by enemy War Bears' Fury (and the Great Thornmane's Dread). The higher it is, the larger the share of its starting hit points a side can lose before it routs, and a side that routs loses the battle. Morale and routs has the exact numbers.",
	},
	"stat_cost": {
		"title": "Cost",
		"text": "The gold it takes to recruit one unit at your capital; each recruit button shows it. Recruits are paid when the turn resolves, in the order you gave them, from the gold you had before that turn's income. One you can no longer afford by then is cancelled and costs nothing. Cost plays no part in battle.",
	},
	"unit_traits": {
		"title": "Unit traits",
		"text": "Every kind of unit and every commander has one trait: a special rule for how it fights, such as Shield Wall or Charge. Traits only work in battle. Each trait has its own codex entry, and the battle report points out when one made a difference.",
	},
	# --- computer seats (#35): GameSession computer seats, played by AISeat with the AIPlayer brain.
	"computer_opponent": {
		"title": "Playing against the computer",
		"text": "Any seat can be played by the computer instead of a person. The computer plays by exactly the same rules as you: it sees the same map, it gets the same gold and units, and its orders are checked the same way. It gives its orders at the same time as you, from the map as it stood at the start of the turn, so it never sees the orders you give. After the turn resolves, the turn report shows what it was thinking. Easy makes more mistakes than Normal: it passes up about one in three of its good attacks and captures, recruits at random instead of picking the best mix, works out the odds of fewer battles before it fights, and settles for a thinner guard on its capital. Neither level cheats."
			# Newcomer round 4: a storm on its capital judged by the storm's own odds.
			+ " In a game with forts, Normal judges a storm on its capital by the same storm odds you see before you storm, counting the armies it calls back as the relief they are, meeting the attackers outside the walls first."
			# M5-4 (#115, design/M5_MAGIC_FOG.md §10.1): with fog of war the map it sees is its own view, and only that.
			+ " In a game with fog of war it plays from its own view of the map, the one you would have in its place: it never sees an army you could not see, it plans its attacks against the numbers it has glimpsed, it counts the top of each estimate when it guards its capital, it forgets an army it saw more than %d turns ago, and it sends a scout to look at a target it cannot see. Its notes in the turn report say so, once the game is over." % AIFog.MEMORY_TRUST
			# M5-10 (#121, design/M5_MAGIC_FOG.md §10.2): what the computer does with magic.
			+ " In a game with magic it researches its faction's spells along a plan of its own, starting with the first spell of the school its Oath will open, recruits mages for the fight their army is heading to, not the fort they are recruited in (never more than one for every %d regular units, so their second rank is not exposed) and casts rituals from armies that were going to hold anyway, never from an army it has sent to attack." % AIMagic.MAGE_PER
			+ " Its rituals take at most %d%% of the gold left after the troops it cannot do without; it wards its capital ahead of a rival that can curse it, and the Thornmane Clans' computer pays a ritual in blood when its Shamans' army can spare the hit points. Its notes in the turn report say what it cast and why." % AIMagic.RITUAL_SHARE_PCT
			# #184: each computer seat's style (AIPlayer.TEMPERAMENTS), rolled from the seed by the new game screen and Quick start.
			+ " Each computer also has a style, rolled from the seed with its seat and shown on the new game screen beside its level, so a new seed can give another. Steady: "
			+ AIPlayer.STEADY_HELP + " Aggressive: " + AIPlayer.AGGRESSIVE_HELP + " An aggressive computer says so in its first notes. Neither style cheats.",
	},
	# --- the pre-game build screen (M2-5, #33): BuildScreen. The rules it shows are in the ruler block below. ---
	"build_screen": {
		"title": "Choosing builds",
		"text": "In a game with rulers, each player picks a build before the first turn: one of their faction's two rulers, and the mandates it buys with its power. Tick mandates to spend power, or press a preset for a ready-made build; the balanced preset is picked to start with. The power bar shows how much you spend and how much your ruler keeps, and the previews show what your ruler and your nation get with this build. Hover any number to see where it comes from. With two players on one computer, the screen is covered between builders, so neither sees the other's build until the game starts. A computer player picks one of its faction's presets in secret, decided by the seed. Builds are public from the first turn, except in the fog of war: there a rival's mandates show as you meet them.",
	},
	"phase_order": {
		"title": "How a turn resolves",
		"text": "Everyone gives orders first. Then the whole turn resolves at once, always in this order: 1. sacrifice: each ruler's Sacrifice order is checked and applied, faction by faction, so its new mandate already counts this turn; 2. orders: every other order is checked against the state after the sacrifices; 3. movement; 4. battles; 5. capture, then Sworn Vassals; 6. recruitment; 7. income, and then armies that rested mend; 8. rulers: Mending Light heals, rulers heal, then successors who are due arrive. Without rulers, steps 1 and 8 have nothing to do. Inside step 2, a faction's muster orders (splitting its armies, merging them, swapping commanders) apply first, before any other order is checked, so an army you split off can be given a move the same turn: see Splitting and merging armies. In a game with paths, research resolves between income and rulers: see the research phase. The same orders and seed always give the same result. In a game with forts and sieges, sieges resolve between battles and capture: a siege starts or goes on and the walls drop, a siege is lifted or a fort falls, walls repair where no enemy stands and construction works; Fortify orders are paid with the recruits. In a game with magic the order is: 1. sacrifice; 2. orders (spellbook orders apply, cast orders are checked first and pin their armies, then every other order); 3. rituals: each cast is turned aside, fails, or is paid and takes effect, wards first, then curses, blessings, summons, raisings, the global ritual and sight; 4. movement (pinned armies and new summons hold); 5. battles; 6. capture; 7. recruitment (priced from the gold left after rituals); 8. income; 9. research (healing skips cursed fighters); 10. rulers (healing skips cursed fighters); 11. enchantments: blessings heal, curses bite, then what lasted through this turn ends and summoned creatures whose time is up fade. In a game of three, one more step comes last of all, after every other: a faction whose capital another faction holds then is out of the game (see Out of the game).",
	},
	"turn_review": {
		"title": "Review before sealing",
		"text": "The Chronicle's Plan tab lists your orders this turn as sentences, each with its forecast: a march into a fight with its battle odds, a recruit with its price and the gold it leaves, research with the turn it finishes. Placed orders carry the numbers they have on the board and in the tray; realm orders (research, the spellbook, a mandate) come after them. Click a line to see it on the board, or press its cross to cancel it. Under them, Needs you lists what still waits on a choice of yours (research to choose, a siege to answer); an order that answers one takes it off. At the foot are the gold left after your orders and the seal: Seal the orders, End turn. With Review before sealing on, the End turn seal opens this page first instead of ending the turn, so you see the whole turn before it is locked in. It is on during your first game and off after; Settings, or the Plan's foot, sets it to always or never. Under fog of war the forecasts say only what you can see. The Plan's words are the ones the tray and the board show: it forecasts nothing of its own.",
	},
	"orders": {
		"title": "Orders",
		"text": "Each turn you can move each army once, to a province next to it, and recruit units at your capital. An army with no move order holds where it is. An order that breaks a rule is rejected, and the turn report says why. In a game with rulers there is more. With King's Roads an army can instead make a road move, two provinces through your own land. With Warband Muster you can also recruit with the Ninth Fang where it stands. And a living ruler can give one Sacrifice order per turn, giving up power for a new mandate: it resolves before every other order, so your other orders are checked as if it had already happened. In a game with paths, a research order chooses what your faction researches. In a game with forts and sieges, you can also recruit at any fort you own, give a Fortify order to build or improve a fort, order your armies at an enemy fort to storm it, and order the armies of your besieged garrison to sally. In a game with magic, a cast order has an army with a caster cast a ritual (that army then holds for the turn), and a spellbook order sets the order your casters try their battle spells in.",
	},
	# --- ARM-1 (design/ARM1_SPLIT_MERGE.md): splitting, merging and swapping commanders. The engine cap is FortData's.
	"muster": {
		"title": "Splitting and merging armies",
		"text": "Your armies in a province are clay. A muster order splits units off into a new army, moves units, the commander or siege engines from one army to another, merges one army into another, or swaps the commanders of two armies. Drag them on the army card, or press Split, Merge all or Swap commanders: the card shows each army as it will stand, with its strength, sight and commander, before you order anything. Army setup (T) shows every fighter you have in the province on one page, a row for each leader and one for the garrison nobody leads: pick fighters, then press Move here on the row they should join.\n"
			+ "When: all of a turn's musters resolve first, before any move, in the order you gave them, so an army you split off can be given a move, a cast or a sally the same turn. Every other order is checked against the armies as the musters leave them, and an order that no longer holds is dropped with its reason. A rival sees nothing of the order, only your armies where it can see them at the end of the turn.\n"
			+ "What may muster: two armies of yours that start the turn in the same province. A ruler travels alone, so a ruler's army never musters. An army keeps at most one commander: a merge of two armies that both have one leaves the source's commander behind as an army of its own, and a swap exchanges the two at once, so neither army is ever without one. Siege engines move only when you say so, to an army with a fighter, and an army carries at most %d. They can go with units or the commander, or alone, from one of your armies to another one there (never to a new army: it has no one to carry them). An army left with no units and no commander is disbanded, and its engines must go with its last fighters.\n" % FortData.ARMY_ENGINES_MAX
			+ "Blessings: in a game with magic, a blessing stays with its army. Fighters that leave a blessed army lose its blessing, and fighters that join one, by a muster, as a commander, or as a recruit, are outside it: it neither heals them nor counts them for its morale. Recasting the blessing covers everyone in the army again.\n"
			+ "A tactic: the part that stays defends the province, and the part that marches fights where it goes, each as an army of its own. Armies you split keep to their own roads and their own battles.",
	},
	"move": {
		"title": "Moving",
		"text": "An army moves one province per turn, to a neighbor of the province it is in. It arrives during this turn's resolution and is ready to act next turn. All armies move at the same time, so an army that leaves a province is gone before anyone arrives there. Armies that arrive in a province together fight as one side: give one its march, and Bring the others on its card sends every other army standing with it (not your ruler). In a game with rulers, King's Roads let an army move two provinces instead, through a neighbor to a province next to that, when you owned both at the start of the turn. Such a road move never fights a border battle and never stops halfway. In a game with forts and sieges, an army that moves into an enemy fort with standing walls and a garrison inside besieges it instead of fighting, unless you order a storm.",
	},
	"same_province": {
		"title": "Armies meeting in a province",
		"text": "If armies of two factions end their moves in the same province, they fight a battle there. If both arrived this turn, nobody is defending.",
	},
	"swap": {
		"title": "Armies swapping places",
		"text": "If your army moves from A to B while an enemy army moves from B to A, they meet on the border between A and B and fight there. Nobody is defending. The winner finishes its move, and the loser never arrives: its armies are destroyed.",
	},
	"hold": {
		"title": "Holding a province",
		"text": "An army with no move order holds its province. If enemies move in, the holding army is the defender: it gets the province's terrain and fort bonuses in the battle, and if the attackers have not won after 8 rounds, the defender holds and wins.",
	},
	"defended": {
		"title": "Moving into a defended province",
		"text": "Moving into a province where an enemy army is holding starts a battle there. The holding army defends and gets the province's terrain and fort bonuses. In a game with forts and sieges, moving into an enemy fort with standing walls and a garrison inside starts a siege instead; the garrison defends only if you storm.",
	},
	"undefended": {
		"title": "Moving into an undefended province",
		"text": "Moving into an enemy or neutral province with no enemy army in it captures it, as long as no enemy army arrives there too."
			+ " Empty now is not safe: any rival army in a province next to it can march in the same turn, and then you fight it there with nobody defending. The march forecast names the rival armies next door that you can see or remember, with their rough size (~30), and gives your odds if they all came, in the same test battles as any other forecast. It can't count armies you can't see.",
	},
	# IND-1 (#142): the numbers are IndependentData's; tests/test_independents.gd checks they match. A constant here can't
	# read that class: it needs AutoBattleResolver, which needs this one.
	"independents": {
		"title": "Independents: the Free Holds",
		"text": "In a game with independents, every neutral province starts with a garrison of the Free Holds, local fighters who answer to no ruler. To take the province you must beat its garrison: moving in starts a battle in which the garrison holds the ground, so it gets the province's terrain bonus, and in a game without forts and sieges its fort's too. In a game with forts and sieges a neutral fort's garrison fights you in the open before the fort, so its walls and cover do nothing for it. If you win, the garrison is gone and the province is yours. If you lose, your armies are destroyed like any loser's, the province stays neutral, and the garrison keeps its wounds. A garrison never moves, recruits, heals or takes a province, and it is never a threat to your land."
			+ " It follows the land: the plains raise a Free Company of Free Spears and Hill Slingers, the hills a Hillguard of slingers behind a few spears, and the forests the Wildkin, unaligned beastfolk of the deep woods. A province earning up to 6 gold holds 3 units, 7 to 8 gold holds 4, and 9 or more holds 5; from 8 gold a Hold Captain leads it."
			+ " Every garrison is public knowledge, even under fog of war, and the move preview gives your odds against it. With Sworn Vassals, a province that swears fealty brings no fight: its garrison lays down its arms and goes home.",
	},
	# 12-22 (docs/cloud-run-1222-neutrals.md): the numbers are NeutralData's; tests/test_neutrals.gd checks they match (a constant
	# here can't read that class, as with the entry above).
	"neutrals": {
		"title": "Kinds of neutral holder",
		"text": "In a game made with Neutrals set to Varied or Shuffled, the Free Holds come in five kinds. Each has its own fighters and one trait: what its garrison does between your attacks. None of them ever moves, recruits or takes land, and a beaten garrison is gone for good, whatever its kind."
			+ " A Free Hold keeps its wounds, as always, so it can be worn down over several attacks. A Toll Company hits hard and breaks easily; while it stands, each province next to it pays its owner 2 gold less (Toll). A Wildkin Den licks its wounds: its living fighters are whole again at each turn's end, but its fallen stay fallen. A Hearth Town, which sits on a neutral fort, is helped by its neighbours: one fallen fighter returns at each turn's end (Hearth League), never its captain. A Noonwatch guards a Noonmark and stands again: at each turn's end its wounded are whole and its fallen are back, the captain too, so only one battle that beats it outright takes it. It never swears fealty, so Sworn Vassals passes it by."
			+ " Strength is shown as 1 to 4 on the province's plate and card before you commit: 1 a small force can take, 2 takes a real army, 3 a strong army, 4 a built-up host. The move preview gives your real odds, as against any garrison. Varied places the kinds by the map's shape, the same on every player's side: the Noonmark where rivals are equally far, a Hearth Town on every other neutral fort, a Toll Company on the poorest province beside a capital, a Wildkin Den in the richest forest away from the capitals. Shuffled deals them from the game's seed instead, still the same on every side.",
	},
	"noonmarks": {
		"title": "Noonmarks: the prize provinces",
		"text": "A Noonmark is a province worth far more than its neighbours. Whoever owns it earns 4 more gold each turn and, in a game with paths, 2 more research; a High Noonmark pays 8 gold and 4 research. The bonus goes to the owner at the turn's end like any income, and moves with the province if a rival takes it. A Noonmark starts under a Noonwatch, the strongest neutral garrison there is (13 fighters and a Hold Captain, 2 more for each move it stands nearer than 4 to a capital; 18 at a High Noonmark), which stands again whole at every turn's end, so a starting army cannot take one and wearing it down does not work: it takes one built-up army. When a Noonmark changes hands, everyone is told in the turn report and the Chronicle. See Kinds of neutral holder.",
	},
	# 12-23 (docs/cloud-run-1222-neutrals.md): LandmarkData's and HostData's numbers; tests/test_landmarks.gd checks they match.
	"landmarks": {
		"title": "Landmarks and guardian hosts",
		"text": "In a game made with Neutrals set to Landmarks, some provinces hold a landmark: a named place that pays whoever owns the province, each turn, for as long as they own it. A Noonmark pays 4 gold and 3 research; the Halfway Mountain 8 gold and 3 research; the Counting Stones 3 research. The Old Moot Ground and the Barrowfield pay 2 gold to anyone, and each speaks to one people, whose armies gain more when they end a turn on it as its owner: its card says who and what. The Reliquary, in the rich hold beside a capital, pays 2 gold to anyone too, and speaks to the Aurel Crown: in a game with prosperity, Crown land there gains a point every 3 turns, not 5. In a game with Research set to Two tracks, the Old Moot Ground and the Barrowfield pay their owner 1 of its deed currency a turn in place of the gold. A gilt sun on a province's plate marks a landmark, and its card says what it gives in one line."
			+ " Some landmarks are hidden. A hold's ledger (10 research, once) and the Elk-run (3 gold a turn) are found by whoever wins a battle for their province; a buried noonstone (1 research a turn) by owning its province for 4 turn ends in a row. Finding one is told to everyone."
			+ " Most landmarks on the map start under a guardian host: a named set piece with a fixed core and the rest of its fighters dealt a little differently each game. Its strength shows as 1 to 4 on the plate and the move preview gives your real odds. A small host (a Free Hold, a Toll Company, a Wildkin Den) leaves nothing to harvest: beating it relights no flame and raises no dead. A Toll Company's strongbox pays its breaker 12 gold, the Last Marshal's 20."
			+ " The strong hosts (the Stonewardens, the Barrow Watch, the Noonwatch, the Last Marshal's host) mend by halves: at each turn's end every wounded fighter gets back half of what it lacks and half of the fallen return. So a host is worn down by two attacks close together, and is whole again if left alone. They are also restless: from turn 12, a strong host nobody has broken gains a fighter every 4 turns, up to 3. No host ever moves or takes land.",
	},
	# The battle_* entries state AutoBattleResolver's rules, with its numbers taken from its constants.
	"battle_rounds": {
		"title": "Battles",
		"text": "A battle is fought in rounds, at most %d." % AutoBattleResolver.ROUND_CAP
			+ " Each round every unit, commander and ruler attacks one enemy at the same time, so a fighter that falls still strikes that round. Attacks go at the enemy's front rank. Crossbowmen stand in the second rank, behind their other units, which shield them while at least as many of those stand as crossbowmen (Fangthrowers reach them anyway); commanders stand behind everyone and are only attacked once no unit is left in front of them. In a game with rulers, a ruler fights in its own rank: King Corvane, the Great Thornmane and the Ninth Fang in the front rank, the Ever-Regent in the second rank, where the same shield rule covers him. The battle ends when one side is wiped out or breaks and flees (a rout). If every side left breaks in the same round, the one with more of its strength left keeps the field. The winner keeps its wounded units; units that fell are gone, and a ruler that fell dies. The losing side loses every army it had in the battle, even units still standing: a side that routs is destroyed as it flees, and attackers who have not won after %d rounds are destroyed too. There are no retreats yet." % AutoBattleResolver.ROUND_CAP
			+ " In a game with magic, each round starts with the cast step: before anyone attacks, every mage and the Ever-Regent casts a spell from its side's spellbook instead of attacking, the highest mastery first. Spells never roll: a bolt's damage lands with the round's wounds, and a hex or shield lasts the round."
			+ " Watch any battle from the turn report: its Watch button plays the battle back, round by round, exactly as it was fought (see Watching a battle). Siege engines never fight: they are carried by their army, are never hit, and are lost with it.",
	},
	"battle_round_cap": {
		"title": "When a battle runs out of time",
		"text": "If nobody has won after %d rounds, the defender holds its ground and wins, and the attacking armies are destroyed (there are no retreats yet). With no defender (a border battle, or armies that all arrived together), the side with the larger share of its starting hit points left wins and the other side's armies are destroyed; an exact tie is settled by a 50/50 roll (an even roll among more sides)." % AutoBattleResolver.ROUND_CAP,
	},
	"battle_hit_chance": {
		"title": "Hit chance and damage",
		"text": "Every attack rolls to hit. The chance is %d%%" % AutoBattleResolver.BASE_HIT
			+ " (70% for a side with the Drilled Ranks mandate),"
			+ " plus %d%% for every point the attacker's attack is above the target's defense" % AutoBattleResolver.HIT_PER_POINT
			+ " (or minus %d%% for every point below)," % AutoBattleResolver.HIT_PER_POINT
			+ " never lower than %d%%" % AutoBattleResolver.MIN_HIT + " or higher than %d%%." % AutoBattleResolver.MAX_HIT
			+ " A hit deals half the attacker's attack (rounded up) minus a quarter of the target's defense (rounded down), at least %d." % AutoBattleResolver.MIN_DAMAGE
			+ " The battle report shows how often each side actually hit next to the chances it had. It measures luck in damage: how much more or less damage a side's hits did than average rolls would have. One big hit landing can outweigh several small misses, so a side can be lucky in damage while hitting less often than expected.",
	},
	"battle_terrain": {
		"title": "Terrain in battle",
		"text": "Only the defender, the side that was already holding the province, gets the ground: forest +%d defense," % AutoBattleResolver.TERRAIN.forest.defense
			+ " hills +%d defense" % AutoBattleResolver.TERRAIN.hills.defense + " and +%d attack, plains nothing." % AutoBattleResolver.TERRAIN.hills.attack
			+ " A fort adds +%d defense on top." % AutoBattleResolver.FORT_DEFENSE
			+ " Border battles and armies that all arrived at once have no defender, so nobody gets terrain. Knights' charge is weaker in a forest. In a game with forts and sieges the fort's flat bonus is gone: a stormed garrison gets its walls instead (Storming the walls), and every other battle at a fort is fought outside the walls, where nobody gets the ground, except at a neutral fort, where the Free Holds garrison holds it and gets the terrain's bonus.",
	},
	"battle_morale": {
		"title": "Morale and routs",
		"text": "A side's morale is the average morale of its units, +%d while its commander stands, plus trait effects (Inspire, Fury)." % AutoBattleResolver.COMMANDER_MORALE
			+ " In a game with rulers, a side's ruler adds +%d while it stands, on top of the commander's," % RulerData.RULER_MORALE
			+ " and the Great Thornmane's Dread takes 1 or 2 from every enemy side in a province battle while the avatar stands. A side with no units uses the highest morale among its commanders and ruler."
			+ " Morale decides how much a side can lose before it breaks: %d%%" % AutoBattleResolver.BREAK_BASE_PCT
			+ " plus %d%% per point of morale, of its starting hit points" % AutoBattleResolver.MORALE_PCT_PER_POINT
			+ " (at least %d%%," % AutoBattleResolver.MIN_BREAK_PCT + " at most %d%%)." % AutoBattleResolver.MAX_BREAK_PCT
			+ " Morale 10 breaks after losing %d%% of its hit points;" % (AutoBattleResolver.BREAK_BASE_PCT + 10 * AutoBattleResolver.MORALE_PCT_PER_POINT)
			+ " morale 6 after %d%%." % (AutoBattleResolver.BREAK_BASE_PCT + 6 * AutoBattleResolver.MORALE_PCT_PER_POINT)
			+ " A side that breaks flees and loses the battle, even with units still standing, and its armies are destroyed as they flee (there are no retreats yet)."
			+ " When you watch a battle, the white notch on each side's strength bar marks where it breaks, and it moves when the side's morale changes (see Strength bars)."
			+ " With the Iron Discipline mandate, a side does not break while one of its commanders stands, except at the end of the last round (round %d)." % AutoBattleResolver.ROUND_CAP
			+ " In a game with magic, hit points a side's own casters bleed for Bloodbolt don't count as lost, and Dawn Blessing gives +1 morale for the whole battle to a side with at least half its fighters blessed."
			+ " In a game with paths, a path's morale counts in each unit's morale, so the Celestial Host's Sunspears raise their side's average; and on the Blood Pact's own land (Dread Lands) every enemy side has less morale for the whole battle, in a province battle in a province the Blood Pact owned at the start of the turn. Dread Lands adds to Dread and Fury.",
	},
	"battle_commanders": {
		"title": "Commanders in battle",
		"text": "A commander fights from the back line, so enemies reach it only after its units have fallen. When you watch a battle, the commanders stand in that back line, behind their units. While it stands its side gets +%d morale," % AutoBattleResolver.COMMANDER_MORALE
			+ " and its own trait: the Knight Captain inspires (+%d more morale)," % AutoBattleResolver.INSPIRE_MORALE
			+ " the Warchief leads the pack (+%d attack to every unit)." % AutoBattleResolver.PACK_LEADER_ATTACK
			+ " When the battle report explains a result, a commander's damage counts only as far as it beat what the same gold in its side's ordinary units would have dealt; its morale and its trait are counted on their own."
			+ " A ruler is not a commander: it fights in its own rank, its +%d morale adds to the commander's," % RulerData.RULER_MORALE
			+ " and Iron Discipline holds a line only while a commander stands. The report counts all the damage a ruler deals, since it costs no gold.",
	},
	"army_strength": {
		"title": "Army strength",
		"text": "The strength shown for an army is what it is worth in a fight, measured from thousands of test battles: a Spearman is 10, a Knight about 28, and research and mandates that better a unit raise it. A wounded fighter counts for less, though not by much: at half its hit points it still counts for about three quarters. A leader multiplies the whole army instead of adding to it, a Knight Captain by about 1.6, and a ruler who marches with it multiplies it again. It does not decide battles, but in the open the side with the larger number wins about nine in ten. Terrain, walls, spells and who meets whom are left out of it, and the forecast fights those out.",
	},
	"battle_odds": {
		"title": "Battle odds",
		"text": "Before you attack, the forecast fights the same battle with the real rules 24 times on fixed test seeds and tells you how often you won, the same way everywhere a battle is forecast: \"likely win · won 20 of 24 test battles\". A likely win is 16 or more of 24, a likely loss 8 or fewer, and close is in between; the main reasons are one hover away. The real battle uses this turn's own rolls, so a likely win can still go wrong. Unless it is a likely loss, the forecast also says what winning costs, averaged over the test battles you won: \"if you win, about 9 of your 37 fighters fall (you lose about 45% of your hit points)\", or on a short line \"~9 of 37 fighters fall\", with the hit points in the hover. Fighters are everyone who fights: every unit, the commander and the ruler, counted the same way on the army card and in the battle report. The fallen are gone and the wounded stay wounded after the battle, so that is what marches on.",
	},
	# --- battle playback (M3-2, #57; design/M3_BATTLES.md §7.2): the terms the battle player's captions,
	# key moments and hover explanations use (BattleCaptions, BattleMoments and BattleExplain link here).
	# Numbers from AutoBattleResolver's constants.
	"battle_playback": {
		"title": "Watching a battle",
		"text": "A battle is fought by the rules first, all at once, and only then played back. The playback shows exactly what happened: the same rolls, hits, wounds and morale checks as the battle report, round by round, so watching it can never change the result. A caption after every round says what mattered most, and hovering anyone shows what it is doing and the numbers behind it. Speed it up, pause it, skip to the end or jump to its key moments whenever you like. On the battle screen each side has its plate in a top corner: its name, its role, its strength bar with the notch where it breaks, and its morale. The round and the conditions sit between them, the round's caption in the lower third, and the controls along the bottom: Restart, Play, the speed, the scrubber with a mark for each key moment (click one to jump there), Skip to end, Legend (L) and Settings. Why (W) on the right edge says what is happening now and why.",
	},
	"battle_formation": {
		"title": "Ranks on the battlefield",
		"text": "Fighters stand in the ranks the battle rules give them. The front rank holds every unit without Volley, and the rulers who fight in front. The second rank holds the Crossbowmen and the Ever-Regent, shielded while at least as many front-rank fighters stand as second-rank ones. Commanders stand in the back line, out of reach while any unit stands. The defender holds its own ground. Where a fighter stands within its rank is only for show: who attacks whom is decided by the rules, among the enemies it can reach. When a battle is played back, the armies march into contact in the first round and fight it out with their lines touching; a side that breaks turns and runs, and when the battle is over the losers still standing run from the field. The marching is only for show too: the playback stages the result the rules already decided, never another.",
	},
	"battle_strength": {
		"title": "Strength bars",
		"text": "Each side has a strength bar: the hit points it has left, out of what it started the battle with. A white notch marks where the side breaks, with the exact number beneath it (\"breaks at 26 hp or less\"): a side breaks at the end of a round once it has lost %d%%" % AutoBattleResolver.BREAK_BASE_PCT
			+ " plus %d%% per point of morale of its starting hit points" % AutoBattleResolver.MORALE_PCT_PER_POINT
			+ " (at least %d%%," % AutoBattleResolver.MIN_BREAK_PCT + " at most %d%%)." % AutoBattleResolver.MAX_BREAK_PCT
			+ " When its morale changes, because a commander, a ruler or an enemy War Bear fell, the notch moves. Whoever is further above its notch is closer to winning.",
	},
	"battle_pending_damage": {
		"title": "Damage lands at the end of the round",
		"text": "Every fighter attacks once a round, all at the same time. The damage of a round's hits shows as a hatched chunk on the hit points bar and lands only at the end of the round, so a fighter that falls still makes its own attack that round. Then the fallen fall, and each side's morale is checked.",
	},
	"battle_key_moments": {
		"title": "Key moments",
		"text": "The battle player can jump to five key moments. First to fall: the first fighter whose hit points reach 0 (not the first hit). Charge: the first attack of a Knights' charge in round 1. Ruler falls: each ruler that falls. Turning point: the round after which the winner stayed further from breaking than every other side to the end (how far a side is from breaking is its break percentage minus the share of its hit points it has lost); there is none when the winner was ahead from the start, when the battle lasted one round, or when it ended in a mutual rout or at the round cap. Rout: each side that breaks, or has no one left standing. In a game with magic there is a sixth, First spell: the first spell cast, then each greater working. Each one is a mark on the scrubber at the foot of the screen: hover it to see what happened, click it to jump there, or press M for the next. A moment the battle doesn't have has no mark, and hovering the scrubber says why.",
	},
	"battle_auras": {
		"title": "Morale auras",
		"text": "Some fighters change morale while they stand, shown as a ring at their feet. Rings marked ▲ raise their own side's morale: a commander +%d," % AutoBattleResolver.COMMANDER_MORALE
			+ " the Knight Captain's Inspire +%d more," % AutoBattleResolver.INSPIRE_MORALE + " a ruler +%d." % RulerData.RULER_MORALE
			+ " Rings marked ▼ lower every enemy side's morale: each War Bear's Fury -%d" % AutoBattleResolver.FURY_MORALE
			+ " (at most -%d in all), and the Great Thornmane's Dread -1 or -2." % AutoBattleResolver.FURY_MAX
			+ " When the fighter falls, its ring fades, and the next morale check counts without it.",
	},
	# Trait entries start with AutoBattleResolver.TRAIT_TEXT, built from the constants the rules use.
	"trait_shield_wall": {
		"title": "Shield Wall (Spearmen)",
		"text": AutoBattleResolver.TRAIT_TEXT["Shield Wall"] + " Spearmen standing alone lose it.",
	},
	"trait_volley": {
		"title": "Volley (Crossbowmen)",
		"text": AutoBattleResolver.TRAIT_TEXT["Volley"] + " Behind a line of Spearmen or Knights at least as big as theirs, Crossbowmen keep shooting, out of reach of everything but Fangthrowers.",
	},
	"trait_charge": {
		"title": "Charge (Knights)",
		"text": AutoBattleResolver.TRAIT_TEXT["Charge"] + " Heavy horses are slowed in a forest.",
	},
	"trait_inspire": {
		"title": "Inspire (Knight Captain)",
		"text": AutoBattleResolver.TRAIT_TEXT["Inspire"] + " With it, the Knight Captain's side can take more losses before it breaks.",
	},
	"trait_berserk": {
		"title": "Berserk (Tuskers)",
		"text": AutoBattleResolver.TRAIT_TEXT["Berserk"] + " Wounds carry over between battles, so a wounded Tusker starts the next battle already berserk. A bolt that wounds a Tusker turns it on too.",
	},
	"trait_skirmish": {
		"title": "Skirmish (Fangthrowers)",
		"text": AutoBattleResolver.TRAIT_TEXT["Skirmish"] + " Fangthrowers are the Thornmane answer to Crossbowmen shooting from behind a shield wall.",
	},
	"trait_fury": {
		"title": "Fury (War Bear)",
		"text": AutoBattleResolver.TRAIT_TEXT["Fury"] + " Each War Bear still standing roars; kill the bears and the roar stops.",
	},
	"trait_pack_leader": {
		"title": "Pack Leader (Warchief)",
		"text": AutoBattleResolver.TRAIT_TEXT["Pack Leader"] + " Commanders don't get it, only units.",
	},
	# M4-3 (#68): the traits of the transformations' new units (design/M4_ASCENSION.md §4.9).
	"trait_wings": {
		"title": "Wings (Seraphs)",
		"text": AutoBattleResolver.TRAIT_TEXT["Wings"] + " If several stand, which one it attacks is a seeded pick, like any target. Rulers aren't commanders, so the Seraphs don't seek them out, but they can reach a ruler in any rank. Wings is the Celestial Host's answer to armies that lean on their commander, such as Iron Discipline or a Warchief's Pack Leader.",
	},
	"trait_iron_hide": {
		"title": "Iron Hide (Iron Colossus)",
		"text": AutoBattleResolver.TRAIT_TEXT["Iron Hide"] + " It counts after Charge, so a charging Knight still hits it hard, and it is worth most against many small hits, such as Fangthrowers' and Tuskers'.",
	},
	"trait_rooted": {
		"title": "Rooted (Briarwardens)",
		"text": AutoBattleResolver.TRAIT_TEXT["Rooted"] + " It adds to the forest's own defense when the Briarwardens are the defenders, and the Thorn Wild turns more of the map to forest every turn.",
	},
	"trait_lifedrinker": {
		"title": "Lifedrinker (Bloodsworn)",
		"text": AutoBattleResolver.TRAIT_TEXT["Lifedrinker"] + " It heals after the round's damage lands and before morale is checked, so a Bloodsworn that falls that round heals nothing. Like any wound, what it doesn't heal carries over after the battle.",
	},
	# --- the Candlewake (CW-2, #253; design/CANDLEWAKE.md §2, §4): their traits' words are AutoBattleResolver's
	"trait_pall": {
		"faction": "candlewake",
		"title": "Pall (Wickwardens)",
		"text": AutoBattleResolver.TRAIT_TEXT["Pall"] + " A wall of wax shields and hoods: every point of attack still counts, but every swing finds less to hit.",
	},
	"trait_siphon": {
		"faction": "candlewake",
		"title": "Siphon (Gleaners)",
		"text": AutoBattleResolver.TRAIT_TEXT["Siphon"] + " It heals after the round's damage lands, after any Flare, and before morale is checked, so a Gleaner that falls that round heals nothing.",
	},
	"trait_flare": {
		"faction": "candlewake",
		"title": "Flare (the Hundred-Wick)",
		"text": AutoBattleResolver.TRAIT_TEXT["Flare"] + " The Flares of one round go one after another, after the round's deaths: a fighter one Flare fells is gone before the next picks. Commanders behind the line and the second rank are out of its reach.",
	},
	"trait_toll": {
		"faction": "candlewake",
		"title": "Toll (the Lamplighter)",
		"text": AutoBattleResolver.TRAIT_TEXT["Toll"] + " The count goes on all battle, counted before each round's morale check; it lifts the line only while the Lamplighter stands. A fallen ruler or commander counts like any fighter.",
	},
	# --- battles at forts (M3c S-2, #100; design/M3C_SIEGES.md §4, §9.6): the numbers come from AutoBattleResolver's
	# constants (FortData's), so a retuned wall step shows up here by itself.
	"battle_walls": {
		"title": "Storming the walls",
		"text": "In a storm the garrison defends its walls: every fighter of the armies inside gets +%d defense" % AutoBattleResolver.WALLS_DEFENSE_PER_STEP
			+ " for every %d wall strength still standing, rounded up," % AutoBattleResolver.WALL_STEP
			+ " on top of its terrain and its own traits, and the stormers get nothing. The walls never change during a battle. In a game with forts and sieges this replaces the flat bonus a fort gives its defender in a game without them."
			+ " Only a storm meets the walls: every other battle at a fort is fought outside the walls, and at the breach there are no walls left to stand on.",
	},
	"battle_open": {
		"title": "Outside the walls",
		"text": "Every battle at a fort except a storm is fought outside the walls: a sally, a relief army meeting the siege lines, armies arriving together, rival besiegers. Nobody defends, so nobody gets walls or terrain, and if nothing is decided by the round cap the side with more of its strength left wins."
			+ " The garrison's fighters who come out keep +%d cover from their fort; a relief army gets none." % AutoBattleResolver.COVER_DEFENSE
			+ " When a storm is ordered too, the battle outside comes first, and the storm follows only if the stormers won it."
			+ " The exception is a neutral fort in a game with independents: its Free Holds garrison holds the ground, so it is the defender and gets the terrain's bonus, but no walls and no cover, because nobody owns the fort to man its walls.",
	},
	"battle_breach": {
		"title": "Through the breach",
		"text": "Once a fort's walls are at 0, the garrison and the enemy fight on their own, with no order, at the next battles: in the open, so nobody defends and nobody gets terrain, but the garrison's fighters keep +%d cover among the ruins." % AutoBattleResolver.COVER_DEFENSE
			+ " A relief army arriving that turn fights beside the garrison, without cover. On hills the garrison trades its ground for the cover.",
	},
	"capture": {
		"title": "Capturing provinces",
		"text": "After battles, a province with armies of only one faction in it becomes that faction's. This happens whether it was neutral or an enemy's. Taking the enemy capital stops them from recruiting. In a game with paths, the Thornmane Clans' Raiding Parties also take gold when their armies capture a province: twice its income, once, right away, so they can spend it on this turn's recruits. In a game with forts and sieges, an empty fort is captured with its level and walls, any construction there is razed, and a captured fort takes recruits from " + FortData.CAPTURE_WAIT_WORDS[FortData.CAPTURE_WAIT] + ". A fort with a garrison behind standing walls is besieged, not captured.",
	},
	"recruit": {
		"title": "Recruiting",
		"text": "Recruit units from your own roster at your capital. Each unit costs gold, paid in the order you gave the orders, from your gold before this turn's income. Recruiting happens after capture, so if your capital falls this turn your recruits are cancelled and you keep the gold. New units join your army at the capital, or form a new army if none is there. In a game with rulers, recruits never join the ruler's army: they join another army of yours there, or form a new one. With Muster Grounds every recruit costs less, and every price on screen already includes it. With Warband Muster the Ninth Fang can also recruit regular units where it starts the turn, a few each turn (more at a higher ability rank), paid from the same gold; they appear there at the end of the turn, and are cancelled and cost nothing if the Fang has fallen or that province isn't yours after the battles. In a game with paths, the Thornmane Clans' Blood Levy makes every regular recruit cost a fifth less and arrive missing a fifth of its hit points, rounded down, never below one, and recruits made with the Ninth Fang arrive wounded too. A transformation adds its new unit to your roster from the next turn, at your capital and with the Ninth Fang. In a game with forts and sieges, you recruit at any fort you own: each fort takes only so many recruits a turn, a captured fort takes recruits from " + FortData.CAPTURE_WAIT_WORDS[FortData.CAPTURE_WAIT] + ", and a fort cut off by a siege takes none.",
	},
	"income": {
		"title": "Income",
		"text": "At the end of the turn, each faction earns the income of every province it owns, after this turn's captures and recruits. In a game with rulers, two things can add to it. With Heavy Tithes every province you own earns more gold, the capital included. And King Corvane's Royal Court adds gold to the province he is in at the end of the turn, if you own it, as long as he lives. The income shown for each province and on your realm's plaque already includes both; hover it to see each part. In a game with forts and sieges, a fort cut off by a siege pays its owner nothing, and its base income goes to the besiegers instead.",
	},
	# --- game flow and winning (#7, #8): GameSession and VictoryCheck ---
	"hotseat": {
		"title": "Taking turns on one computer",
		"text": "Players share one computer and give orders in seat order: player 1 first, then player 2. Your orders stay hidden from the other player. Nothing happens until the last player ends their turn. Then all orders resolve together, and the turn report shows everyone what happened.",
	},
	"handoff": {
		"title": "Passing the computer",
		"text": "When you end your turn, the screen hides the map and your orders and asks you to pass the computer to the next player. The game continues only when they say they are ready, so nobody sees the other side's orders.",
	},
	"victory": {
		"title": "Winning the game",
		"text": "Capture the enemy capital to win. A capital is captured like any other province: after battles, if only your armies are in it, it becomes yours. The game ends when that turn finishes resolving, and the victory screen shows the turns played, the battles fought and how many provinces each side holds. In a game with rulers, a ruler's death never ends the game, however often it happens: a successor takes over at the capital, and only the capital decides who wins. The victory screen also shows each player's build. In a game with forts and sieges, a besieged capital is not captured: only taking it ends the game. In a game of three, a fallen capital puts that faction out and the others play on: see Winning a game of three.",
	},
	"simultaneous_capture": {
		"title": "Both capitals fall in the same turn",
		"text": "Turns resolve at the same time for everyone, so both sides can capture each other's capital in the same turn. If that happens, nobody wins: the game ends in a draw.",
	},
	# --- three seats (the owner's 12-09 ask, card ASC-3WAY-1209): EliminationRules, VictoryCheck ---
	"last_standing": {
		"title": "Winning a game of three",
		"text": "On a map made for three, such as Noonfork, three factions can play. Losing your capital does not end the game for everyone: it puts you out of the game (see Out of the game), and the others play on. The last faction standing wins. If the last two fall in the same turn, nobody wins: the game is a draw. The victory screen names the order the factions fell in. A game made with Win by land ticked can also be won by holding two thirds of the provinces (see Winning by land). There is no diplomacy: every other faction is your rival, and they are each other's rivals too. The Standings button on the opponent plaque shows who holds the most land and whether your rivals have been fighting each other (see Standings in a game of three).",
	},
	# M6: data/map_gen.gd
	"new_lands": {
		"title": "New lands",
		"text": "On the new game screen, Map offers a New land for two and a New land for three: a map made from the game's seed. Every player gets the same share of it: the land is one part repeated, mirrored for two players or turned round the middle for three, so each capital has the same terrain, forts, gold and roads around it. Rival capitals are always 5 or 6 moves apart. A small picture shows the land before you start, and New seed makes another. The same seed always makes the same land, so to give a friend yours, give them the seed. A game made on a new land saves and loads like any other."
	},
	# 12-23: rules/mend_rules.gd, data/mending.gd
	"rest": {
		"title": "Rest",
		"text": "In a turn an army neither marches nor fights, it rests, and each of its wounded units and its commander mend: %d%% of their full health in a fort of yours," % MendData.FORT_PCT
			+ " and the same on your own open land but only every second turn. It is rounded up."
			+ " So a badly hurt unit needs about six turns in a fort, and twice that outside one. There is no rest in a siege camp, in a fort under siege, or under a rival's curse."
			+ " Everything else that heals adds to this and needs no rest: a ruler's own healing, Mending Light, blessings, Feast of Victory, and the paths' Hallowed Land and Forges."
			+ " The Free Holds' garrisons never mend. An army's card says how much it will mend this turn with your orders as they stand, or why it won't.",
	},
	"rest_surgeons": {
		"faction": "kingdom",
		"title": _LEVERS.surgeons.name,
		"text": "One rule of resting that is theirs alone: " + _LEVERS.surgeons.text + " The share is %d%% of each wounded fighter's full health, rounded up. See Rest." % _LEVERS.surgeons.pct,
	},
	"rest_hunt": {
		"faction": "beasts",
		"title": _LEVERS.hunt.name,
		"text": "The Clans' own way to mend: " + _LEVERS.hunt.text + " Each wounded fighter gets back %d%% of its full health, rounded up. It adds to whatever else heals them, and the battle report says how much it was. See Rest." % _LEVERS.hunt.pct,
	},
	"rest_warm_wax": {
		"faction": "candlewake",
		"title": _LEVERS.warm_wax.name,
		"text": "One rule of resting that is theirs alone: " + _LEVERS.warm_wax.text + " The share is %d%% of each wounded fighter's full health, rounded up. See Rest." % _LEVERS.warm_wax.pct,
	},
	# 12-23: rules/upkeep_rules.gd
	"livelihoods": {
		"title": "Raiders and settlers",
		"text": "Two peoples earn their gold in their own way, unless \"Economy: same for all\" was picked for the game.\n{livelihood_rule}\n"
			+ "What a capture takes is paid the moment a province falls and spoils the moment a battle is won, on top of anything Raiding Parties or Red Harvest pay. A march's forecast says what a capture would take, and the turn report says what each battle and capture paid. Land that swears fealty is not plundered.\n"
			+ "A province's card and its income hover say how it stands and when the next step comes; the Income lens (key 2) shows every province at once. A province never earns less than nothing.\n"
			+ "The computer plays to it: its Clans always fight aggressively in such a game. A third people earns as it always does.",
	},
	# 12-31: rules/leader_rules.gd
	"leaders": {
		"title": "Named leaders",
		"text": "In a game started with Leaders: Named, each of the six leaders plays differently. Every leader has a signature, a rule that works only while that leader lives, and two mandates nobody else can take.\n"
			+ "{leaders_rule}",
	},
	"mandate_kings_levy": {
		"title": "King's Levy",
		"text": "Aurel Crown mandate, 3 power. Only in a game with named leaders, and only for King Corvane. " + LeaderData.MANDATES[0].effect + " The price on screen already counts it, and Muster Grounds never adds to it, for that is the Ninth Fang's. See Named leaders.",
	},
	"mandate_open_court": {
		"title": "Open Court",
		"text": "Aurel Crown mandate, 2 power. Only in a game with named leaders, and only for the Ever-Regent. " + LeaderData.MANDATES[1].effect + " With Research: Deep or Two tracks this is the court research your capital always gave, in any fort you own; it is never paid twice. On the short research trees, which have no court, it adds 2 research. See Named leaders.",
	},
	"mandate_fealty_by_law": {
		"title": "Fealty by Law",
		"text": "Aurel Crown mandate, 3 power. Only in a game with named leaders, and only for the Ever-Regent. " + LeaderData.MANDATES[2].effect + " It works as Sworn Vassals does in other games, at half the pace: on turns 2, 4, 6 and so on, after armies have captured provinces, the richest neutral province next to your land joins you if no army stands in it. The map marks it with a pennant. See Named leaders.",
	},
	"mandate_old_fear": {
		"title": "Old Fear",
		"text": "Thornmane Clans mandate, 2 power. Only in a game with named leaders, and only for the Great Thornmane. " + LeaderData.MANDATES[3].effect + " Dread works in battles in a province, not in a clash on a border, and ends when the Great Thornmane falls. See Named leaders.",
	},
	"mandate_red_raid": {
		"title": "Red Raid",
		"text": "Thornmane Clans mandate, 3 power. Only in a game with named leaders, and only for the Ninth Fang. " + LeaderData.MANDATES[4].effect + " Every enemy lost counts, soldiers, commanders and rulers alike, and it adds to the Clans' spoils. A battle the Ninth Fang won but fell in pays nothing. See Named leaders.",
	},
	"mandate_the_dead_walk": {
		"faction": "candlewake",
		"title": "The Dead Walk",
		"text": "Candlewake mandate, 3 power. Only in a game with named leaders, and only for Half-Death. " + LeaderData.MANDATES[5].effect + " In a game where armies march only when led, yours need nobody. The +2 morale counts in a battle where your side has no commander and no ruler, and again from the moment the last one falls. In a game where wax pays for everything there is no morale in it: kill what leads that horde and it breaks. See Named leaders.",
	},
	"mandate_stopped_clocks": {
		"faction": "candlewake",
		"title": "Stopped Clocks",
		"text": "Candlewake mandate, 3 power. Only in a game with named leaders, and only for Half-Death. " + LeaderData.MANDATES[6].effect + " He need not fight: standing next door is enough, and it is counted where he ends the turn. A province never earns less than nothing. It ends when Half-Death falls and starts again with his successor. See Named leaders.",
	},
	"mandate_lamps_behind": {
		"faction": "candlewake",
		"title": "Lamps Behind",
		"text": "Candlewake mandate, 2 power. Only in a game with named leaders, and only for Mother Tallow. " + LeaderData.MANDATES[7].effect + " A harbour is a place an army can wait without its flame falling. Land taken on turn 4 shelters your armies on turns 4, 5 and 6. By then it is on the Wake-Line and shelters them anyway, unless you have lost it. See Named leaders.",
	},
	# 12-30: rules/den_rules.gd
	"dens": {
		"title": "Dens and raids",
		"text": "The Thornmane Clans live where they have eaten the land bare.{den_rule}\n"
			+ "The den's own number stands on the map beside the province's name, for anyone who can see it: a rival counts a den as it counts an army, exactly in clear sight, roughly at a glimpse and not at all out of sight. Its card lists every province it could raid and what is there to eat. The Hearthkin of a den never join an army, and they are not counted as one.\n"
			+ "A raid leaves with the marches. If an army of the Clans arrives at the same province, the raiders fight beside it, and the capture takes the land's prosperity in the raid's place. Several dens can strike one province together: it is eaten once a turn.\n"
			+ "Against them: walls (a fort of any size keeps raiders out), an army standing where they mean to strike, or an army that walks into the den while they are away.",
	},
	"upkeep": {
		"title": "Upkeep",
		"text": "Big armies cost gold every turn. {upkeep_rule} A soldier's worth is what its type costs to recruit, so a few knights weigh as much as many spearmen."
			+ " It comes off the turn's income before you are paid, and it never takes more than that income: your treasury is safe and nobody deserts, but a faction whose armies cost all it earns gets nothing that turn."
			+ " Commanders count at their price. Rulers, summoned creatures, siege engines, and the levies that defend a province do not count, and the Free Holds pay nothing."
			+ " Your gold's tooltip and the Plan show what your armies cost this turn, with the recruits you have ordered.",
	},
	# Ticket 11 (docs/cloud-run-1221.md): rules/land_win.gd
	"land_win": {
		"title": "Winning by land",
		"text": "In a game of three made with Win by land ticked, there is a second way to win: hold two thirds of the map's provinces (12 of the 18 on Noonfork) at the end of two turns in a row. Everyone is told when a faction comes within two provinces of it. The first turn end you hold them starts the count and everyone is told: a notice, the turn report, the Chronicle, and a line under the rivals at the top right saying who wins and when. The others have that one turn to answer: take enough provinces from the leader that they hold fewer than 12 when it ends, and the count starts again from nothing. Any province counts the same, so an empty one behind the front is as good as a capital. Taking capitals still wins too: if the last rival's capital falls in the same turn, that decides it. The Standings button shows how much land each faction holds. The computers know this rule: they reach for the land when they are near it, and turn on whoever else is.",
	},
	# 12-23 (docs/cloud-run-1223-ending.md): rules/rite_rules.gd, data/rites.gd; tests/test_ascension_ending.gd checks the numbers
	"ascension_rite": {
		"title": "The Ascension",
		"text": "In a game whose ending is the Ascension, land alone does not win. The sun has hung at golden hour for as long as anyone remembers, and at a Noonmark the day can be settled. The Noonmarks are marked on the map from the first turn; no fort can be built on one. They sleep at first: nobody can begin before turn 14, or turn 20 on a map of more than 20 provinces. Everyone is told five turns ahead."
			+ " To begin: your faction holds half the provinces, or has finished its path (every step of it, the side steps too, not only the transformation); your ruler stands at a Noonmark you own; and you give the order on that province's card. It begins when the turn ends and takes 6 turns, 8 on a map of more than 20 provinces. If it stands to the end, you win."
			+ " While it runs, your ruler has to stay there and half your land's gold goes into the ground. Every second turn the Free Holds march on the place, before any rival's battle there; your guard meets them, and they reach your ruler only if it falls: 10 of theirs for every 100 fighters you have, then 15, 20 and 25. The number is told a turn ahead."
			+ " Everyone is told, sees the count, and sees the place through any fog. To break it: take the place, or kill the ruler there. Or begin your own: while two run, each counts at half speed. A broken rite is not the end: that faction may begin again after 6 turns, and every rite broken, anyone's, makes the next one a turn shorter, down to 4."
			+ " Each people has its own name for it and its own strength in it, on a page of its own. Taking the last rival capital still wins.",
	},
	"rite_kingdom": {
		"title": "The Oath of Noon",
		"faction": "kingdom",
		"text": "The Crown's Ascension: they want noon forever. While it runs, 2 Spearmen come to the Noonmark at the end of each turn to swear the oath, and stay in the army there.",
	},
	"rite_beasts": {
		"title": "The Long Hunt",
		"faction": "beasts",
		"text": "The Clans' Ascension: they want a night without end. A turn in which the Clans beat a rival's host of 6 fighters or more in battle, anywhere on the map, counts twice. It can end the Hunt a turn sooner than the count says; the line under the rivals warns of it. More battles in one turn add nothing, and beating the Free Holds does not count.",
	},
	"rite_candlewake": {
		"title": "The Last Vigil",
		"faction": "candlewake",
		"text": "The Candlewake's Ascension: they want death finished. While it runs, the flames of their armies at the Noonmark stay full and do not burn down.",
	},
	# 12-22 (docs/cloud-run-1222-pace.md): data/pace.gd. text_for writes the three lines from the table (pace_text).
	"pace": {
		"title": "Pace of play",
		"text": "The pace is picked on the new game screen and holds for the whole game. It sets two things: what research costs, and how many recruits a fort takes a turn.",
	},
	# Newcomer round 6: ui/standings.gd, GameSession.rival_battles
	"standings": {
		"title": "Standings in a game of three",
		"text": "In a game of three the opponent plaque at the top right has a Standings button. Hover or click it to see each faction as far as you know it: how many provinces it holds, the gold its land pays each turn, the fighters of it you can see (and, under fog of war, the ones you remember as last seen), and whether it is out. Who owns a province is never hidden, so the land is exact; the land's gold is before mandates and upkeep. It names who holds the most land, and the battles you saw or heard of between your two rivals (\"The Crown and the Clans last fought on turn 18 at Hollowcross\"), so you can tell whether they are fighting each other or only you. Each rival's name on the plaque shows its own line in its hover. The last faction standing wins: see Winning a game of three.",
	},
	"faction_out": {
		"title": "Out of the game",
		"text": "In a game of three, a faction whose capital another faction holds at the end of a turn is out. Its armies and its ruler leave the board, its provinces become neutral and empty, so anyone may take them by marching in, and it gives no more orders. Everyone is told at once: a notice, a line in the turn report and the Chronicle, and its name on the rivals' plaque is struck out. The warnings say it before it happens: when a rival could take your capital this turn, the danger line says \"If Crownkeep falls, you are out of the game.\" If you are out and nobody else at the computer is still playing, the computers play on and you can watch the rest with Next turn. See Winning a game of three.",
	},
	# --- the ruler (M2, #29): rulers, succession, mandates, builds. Rules: RulerRules; numbers: data/rulers.gd,
	# data/mandates.gd, data/build_presets.gd. The M2 ticket that ships a mechanic finishes its entry. ---
	"ruler": {
		"title": "Ruler",
		"text": "Every faction is led by a ruler, chosen before the game: the Aurel Crown picks King Corvane or the Ever-Regent, the Thornmane Clans pick the Great Thornmane or the Ninth Fang. Each ruler has a power pool of 10. Power the ruler keeps makes it strong in person: its hit points, attack, defense and the rank of its province ability. Power it spends buys mandates, faction-wide traits that last the whole game. The ruler travels as its own army and fights in battles. Its death never ends the game: capturing the enemy capital does.",
	},
	"ruler_power": {
		"title": "Ruler power",
		"text": "Every ruler has a pool of 10 power. Before the game you split it: power spent buys mandates for your whole faction, and power kept makes the ruler strong in person. Mandates cost 2 to 4 power each, and taking all of them would cost far more than 10, so every build is a choice. Later in the game a living ruler can give up more power for a new mandate by sacrifice.",
	},
	"kept_power": {
		"title": "Kept power",
		"text": "Kept power is the ruler power you did not spend: 10, minus the mandates chosen before the game, minus sacrifices, minus what a succession costs. It is a whole number from 0 to 10 and never goes up. It sets the ruler's hit points, attack and defense, and its ability rank. A ruler with little kept power is easier to kill.",
	},
	"ability_rank": {
		"title": "Ability rank",
		"text": "Each ruler has one province ability, which works in the province the ruler is in. Its strength is the ability rank: 1, plus 1 for every 3 kept power, rounded down. That is rank 1 with 0 to 2 kept power, rank 2 with 3 to 5, rank 3 with 6 to 8 and rank 4 with 9 or 10.",
	},
	"ruler_rank": {
		"title": "Where a ruler fights",
		"text": "King Corvane, the Great Thornmane and the Ninth Fang fight in the front rank, with the other units, so enemies can attack them from the first round, and they count as part of the line that shields the crossbowmen. The Ever-Regent fights in the second rank, with the crossbowmen, under the same rule: the front rank shields him while at least as many front-rank fighters stand as second-rank ones (the Regent counts among those), and Fangthrowers, with Skirmish, reach him anyway. Once his side's front rank is too thin, or gone, any enemy can attack him. Commanders still stand behind everyone.",
	},
	"ruler_in_battle": {
		"title": "Rulers in battle",
		"text": "A ruler fights beside every army of yours in the same battle, with the hit points, attack and defense its kept power gives it. While it stands, its side gets +2 morale, on top of a commander's +2. If no regular units fight on its side, the side's morale is the highest morale among its commanders and its ruler. Rulers are not units: mandates and traits that name units, such as Royal Armories, Veteran Levies or Pack Leader, skip them; those that name fighters, such as Drilled Ranks, Blood Frenzy and Feast of Victory, count it. A ruler whose hit points reach 0 falls and dies even if its side wins, and a ruler on a losing side is lost with its army. The battle report lists the ruler under Who fought, counts it among the losses, and names it in the why when its damage or its morale decided the battle: all of its damage counts, since a ruler costs no gold.",
	},
	"ruler_healing": {
		"title": "Ruler healing",
		"text": "At the end of every turn a living ruler heals a quarter of its maximum hit points, rounded up, wherever it is, even after a battle that turn: a King with 46 maximum hit points heals 12. This happens in the rulers phase, the last step of the turn after income: first Mending Light heals, then rulers heal, then successors who are due arrive. Regular units and commanders mend more slowly, and only when their army rests (see Rest); Mending Light and Feast of Victory heal them faster. In a game with magic, a fighter standing in a rival's curse (Bloodrot) heals from nothing: no rest, ruler healing, Mending Light, Hallowed Land, the Forges or Dawn Blessing.",
	},
	"ruler_army": {
		"title": "The ruler's army",
		"text": "A ruler travels alone, as its own army: no units and no commander. It moves like any army, one province per turn, or two by a road move with King's Roads. It captures provinces like any army, and it fights together with every other army of yours in the same province or on the same border. Recruits never join the ruler's army, so it can always move on its own: with Warband Muster, the Ninth Fang's recruits join another army of yours where it started the turn, or form a new one. At the start of the game each capital holds the starting army and the ruler's army. A living ruler is always on the map in its army: when the ruler dies the army goes with it, and a successor arrives later in a new ruler's army at the capital.",
	},
	"ruler_death": {
		"title": "When a ruler dies",
		"text": "A ruler dies when its hit points reach 0, even if its side wins the battle, or when it is on the losing side of a battle: a ruler on a losing side is lost with its army; there are no retreats yet. The death is recorded right after that battle, and the turn report says who succeeds, where, when and with how much kept power. While a faction has no ruler it has no province ability, no ruler in battle and cannot sacrifice, but its mandates stay. What comes next depends on the kind of ruler: see Succession. A ruler's death never ends the game; only the capital decides that.",
	},
	"succession": {
		"title": "Succession",
		"text": "When a ruler dies during a turn, a successor arrives at your capital at the end of a later turn, in the rulers phase, at full hit points, in a new ruler's army of its own, and can take orders from the next turn. How long that takes and how much kept power the successor has depend on the kind of ruler, and the kept power at the moment of death decides it. A mortal line crowns an heir 2 turns later with half the kept power, rounded down. The undying Ever-Regent re-forms 4 turns later with all of it. The Great Thornmane takes a new body 1 turn later with 3 less kept power, for good, never below 0. Each successor is the next generation of the line, and mandates always stay. If you don't hold your capital when the successor is due, it waits and arrives at the end of the first turn you hold it again.",
	},
	"succession_mortal": {
		"title": "Succession: mortal line",
		"text": "King Corvane and the Ninth Fang are mortal lines. When one dies during turn 4, the heir is crowned at your capital at the end of turn 6, 2 turns later, and can take orders from turn 7. The heir has half the dead ruler's kept power, rounded down: 10 kept power becomes 5, and 7 becomes 3. The heir is the next of the line: Corvane II after King Corvane I (crowned as King Corvane II), the Tenth Fang after the Ninth.",
	},
	"succession_undying": {
		"title": "Succession: undying",
		"text": "The Ever-Regent is bound to the sunstone in Crownkeep and cannot truly die. When he is destroyed during turn 4, he re-forms at your capital at the end of turn 8, 4 turns later, with the same kept power he had, and can take orders from turn 9.",
	},
	"succession_god": {
		"title": "Succession: god",
		"text": "The Great Thornmane is a god walking in a body of briar and fur. When the body is slain during turn 4, the god takes a new one at your capital at the end of turn 5, 1 turn later, and can take orders from turn 6. The new body has 3 less kept power for good, never below 0: 10 becomes 7, and 2 becomes 0.",
	},
	"mandates": {
		"title": "Mandates",
		"text": "Mandates are faction-wide traits bought with ruler power. Each faction can take the six shared mandates (Iron Discipline, Drilled Ranks, Veteran Levies, Heavy Tithes, Muster Grounds and Sworn Vassals) and two of its own: Royal Armories and King's Roads for the Aurel Crown, Blood Frenzy and Feast of Victory for the Thornmane Clans. They cost 2 to 4 power, each can be taken once, and together they must fit in the pool of 10. Mandates work from turn 1, or from the turn a sacrifice buys them, and never go away, even when the ruler dies. Regular units means a faction's roster units, not commanders or rulers; fighters means units, commanders and the ruler.",
	},
	"sacrifice": {
		"title": "Sacrifice",
		"text": "During the game a living ruler can give up kept power for a new mandate with a Sacrifice order: open the ruler panel (Ruler in the top bar) and press Sacrifice for a mandate. It costs the mandate's price plus 1, so Royal Armories costs 4. The mandate must be on your faction's list and not yours yet, the ruler must be alive and keep at least that much power, and you can give one Sacrifice order per turn. It resolves first in the turn, before any other order is checked, so the new mandate already counts in that turn's moves, battles, recruits and income: King's Roads bought this way allows a road move the same turn. Kept power drops for good, and with it the ruler's hit points, attack, defense and ability rank; its current hit points drop by as much as its maximum, never below 1. Your other orders are checked as if the sacrifice had already happened. If you cancel it, any order that relied on it is removed, and your orders list says why. Before you confirm, the dialog shows every number of yours it changes, before and after, and your queued attacks fought again. The other player learns of it from the turn report. In a game with paths, a transformation opens one new mandate that only a sacrifice can buy, and forswears one mandate, which can no longer be bought; mandates you already have stay.",
	},
	"build": {
		"title": "Builds",
		"text": "Before the game each player picks a build: one of their faction's two rulers and the mandates it buys. Whatever the mandates don't cost is the ruler's kept power, so a build with no mandates keeps all 10. A build is illegal if it costs more than 10, takes a mandate twice, or takes a mandate only another faction can have. Builds are picked in secret but are public from turn 1, so battle odds can count the enemy's mandates.",
	},
	"build_presets": {
		"title": "Build presets",
		"text": "Each faction has three ready-made builds: one keeps all its power, one spends it all, and one is balanced. Aurel Crown: Warrior King (King Corvane, no mandates), Iron Crown (King Corvane with Royal Armories, Heavy Tithes and Veteran Levies) and Regent's Court (the Ever-Regent with Heavy Tithes and King's Roads, keeping 4). Thornmane Clans: Beast-God Unbound (the Great Thornmane, no mandates), Clan Moot (the Ninth Fang with Iron Discipline, Blood Frenzy and Sworn Vassals) and Blood of the Fang (the Ninth Fang with Iron Discipline and Drilled Ranks, keeping 5). A game with rulers gives a faction its balanced build unless another is chosen. AI seats pick one of the three.",
	},
	"ai_seat": {
		"title": "AI seats",
		"text": "A seat can be played by the computer (see Playing against the computer). In a game with rulers, an AI seat picks one of its faction's three build presets by a roll, one chance in three each, made with the first roll of its own sequence, so the same seed always gives the same build; nobody sees it before the game starts, and it is public from the first turn. The preset says how it plays its ruler: every preset's ruler marches to war, even one that kept no power, since a faction's mandates outlive its ruler. A ruler on a build of its own that keeps 2 or less power stays at or walks back to the capital. A marching ruler goes with the computer's strongest army, joins its attacks only when the odds with the ruler fighting are a likely win, and never ends a turn alone next to an enemy army or anywhere it would more likely lose than win if attacked; otherwise it holds or falls back toward the capital. Once per turn at most, it gives up power for its preset's next mandate when an enemy army next to its capital could win there, or from turn 8 when its income has fallen to four fifths of the strongest enemy's or less. It uses what it owns: road moves with King's Roads when they shorten a march or bring an army home in time, and recruits with the Ninth Fang wherever the Fang stands in its own land, unless the capital needs the defenders. It recruits with traits in mind, never fielding more crossbowmen than front-rank units to shield them, and buying skirmishers against enemy crossbowmen. Its orders go through the same checks as yours and are recorded like anyone's, so the game can be replayed, and after each turn the report says what it was thinking.",
	},
	"ruler_aurel_king": {
		"title": "King Corvane",
		"text": "Ruler of the Aurel Crown, a mortal line. An ordinary man of the Aurel line: spend his power and he governs the best-equipped kingdom in the land; keep it and he rides to war as a paladin. He fights in the front rank. Hit points 18, plus 2 for every kept power; attack 9 and defense 8, each plus 1 for every 2 kept power, rounded down; morale 10. With all 10 kept: 38 hit points, attack 14, defense 13. Province ability: Royal Court. When he dies, his heir is crowned 2 turns later with half his kept power.",
	},
	"ruler_ever_regent": {
		"title": "The Ever-Regent",
		"text": "Ruler of the Aurel Crown, undying. An archmage who bound his life to the sunstone in Crownkeep: he cannot die, only be broken, and he re-forms slowly. His spells count as attacks until magic comes to the game. He fights in the second rank. Hit points 14, plus 1 for every kept power; attack 8, plus 1 for every kept power; defense 6, plus 1 for every 2 kept power, rounded down; morale 10. With all 10 kept: 24 hit points, attack 18, defense 11. Province ability: Mending Light. When he is destroyed, he re-forms 4 turns later with all his kept power. In a game with magic he casts in battle: Sunlance from turn 1, and every Crown battle spell you research. He also casts every Crown ritual you research, and Far Sight. His mastery in the Sun and Law is his ability rank - 1.",
	},
	"ruler_thornmane_avatar": {
		"title": "The Great Thornmane",
		"text": "Ruler of the Thornmane Clans, a god. The clans' beast-god, walking among them in a body of briar and fur: when the body is slain, the god takes a new one, a little less of itself each time. It fights in the front rank. Hit points 24, plus 3 for every kept power; attack 8, plus 1 for every kept power; defense 7, plus 1 for every 2 kept power, rounded down; morale 14. With all 10 kept: 54 hit points, attack 18, defense 12. Province ability: Dread. When its body is slain, the god returns 1 turn later with 3 less kept power, for good. In a game with magic it casts the Wild's rituals once you research them (Call the Pack, Wake the Greenwrath) and Far Sight, but no battle spells. Its mastery in the Wild is its ability rank - 1.",
	},
	"ruler_fang_chieftain": {
		"title": "The Ninth Fang",
		"text": "Ruler of the Thornmane Clans, a mortal line. The high chieftain of the old fang bloodline: when one Fang falls, the next of the blood takes the mantle. The Fang fights in the front rank. Hit points 20, plus 2 for every kept power; attack 9, plus 1 for every kept power; defense 7, plus 1 for every 2 kept power, rounded down; morale 12. With all 10 kept: 40 hit points, attack 19, defense 12. Province ability: Warband Muster. When the Fang dies, the next Fang is crowned 2 turns later with half the kept power. In a game with magic the Fang casts Blood's rituals once you research them (Bloodrot, Blood Moon) and Far Sight, but no battle spells. Its mastery in Blood is its ability rank - 1.",
	},
	"ability_royal_court": {
		"title": "Royal Court",
		"text": "King Corvane's province ability. In the income phase, the province the King is in earns more gold, if you own it: 2 more at ability rank 1, 3 at rank 2, 4 at rank 3 and 5 at rank 4. It follows him: it counts where he ends the turn, after movement and battles. While he is dead there is no Royal Court. It shows in that province's income and in your gold.",
	},
	"ability_mending_light": {
		"title": "Mending Light",
		"text": "The Ever-Regent's province ability. At the end of each turn, each of your wounded units and commanders in the Regent's province heals 3 hit points at ability rank 1, 6 at rank 2, 9 at rank 3 or 12 at rank 4, up to its maximum. It doesn't heal rulers; they heal on their own. Under a rival's curse on the Regent's province it heals nobody.",
	},
	"ability_dread": {
		"title": "Dread",
		"text": "The Great Thornmane's province ability. Every enemy side in a province battle the avatar fights in has 1 less morale at every ability rank, while the avatar stands, so it breaks sooner. It doesn't work in border battles. It adds to a War Bear's Fury.",
	},
	"ability_warband_muster": {
		"title": "Warband Muster",
		"text": "The Ninth Fang's province ability. Each turn you may recruit regular units with the Fang: 1 at ability rank 1, 2 at rank 2, 3 at rank 3 and 4 at rank 4, at the usual prices (Muster Grounds included). Select the Fang's province to find the Recruit with the Ninth Fang buttons. The recruits gather where the Fang starts the turn and join your armies there at the end of the turn, even if the Fang marches on, so they can't reinforce an army the moment it moves up; if the Fang has fallen or that province isn't yours by then, they are cancelled and cost nothing. They are paid from the same gold as capital recruits, in the order you gave them. Commanders still come only from the capital.",
	},
	"mandate_iron_discipline": {
		"title": "Iron Discipline",
		"text": "Shared mandate, 3 power. Your side never breaks (routs) while one of your commanders in that battle stands, except at the end of the last round (round %d): there the usual morale check applies, so a line it holds past its breaking point can't win by lasting out the round cap. Rulers don't count: it needs a commander. Once the last commander falls, the usual morale check applies from the end of that round. It is worth more to the Thornmane Clans, whose morale is lower." % AutoBattleResolver.ROUND_CAP,
	},
	"mandate_drilled_ranks": {
		"title": "Drilled Ranks",
		"text": "Shared mandate, 2 power. Your fighters' base hit chance is 70% instead of 60%: every attack your units, commanders and ruler make hits 70% of the time, plus 4% for every point of attack above the target's defense (or minus 4% for every point below), never lower than 30% or higher than 90%.",
	},
	"mandate_veteran_levies": {
		"title": "Veteran Levies",
		"text": "Shared mandate, 3 power. Each of your regular units has 2 more maximum hit points than its type, and new recruits, the starting army included, arrive at the new maximum. Bought by sacrifice, your regular units already on the map gain 2 maximum and 2 current hit points at once.",
	},
	"mandate_heavy_tithes": {
		"title": "Heavy Tithes",
		"text": "Shared mandate, 4 power. In the income phase, every province you own earns 2 more gold, the capital included. It shows in each province's income and in your gold.",
	},
	"mandate_muster_grounds": {
		"title": "Muster Grounds",
		"text": "Shared mandate, 4 power. Every recruit, commanders included, costs a fifth less: a fifth of its price, rounded down, comes off. Aurel Crown: Spearmen 7, Crossbowmen 8, Knights 16, Knight Captain 28. Thornmane Clans: Tuskers 9, Fangthrowers 7, War Bear 18, Warchief 28. It counts at the capital and for recruits made with Warband Muster, and every price on screen already includes it.",
	},
	"mandate_sworn_vassals": {
		"title": "Sworn Vassals",
		"text": "Shared mandate, 4 power. Each turn, in the capture phase after armies have captured provinces, one neutral province next to your land swears fealty and joins you: of the provinces with no owner and no army in them that border one you own, the one with the highest income (a tie goes to the one first in alphabetical order). If another faction's Sworn Vassals picks the same province that turn, neither gets it, and neither picks another. At most one province joins you per turn, and no gold changes hands. The map marks the province that will join with a pennant in its new owner's colour (slate when two factions want it); its forecast counts your queued moves and assumes every other army stays put.",
	},
	"mandate_royal_armories": {
		"title": "Royal Armories",
		"text": "Aurel Crown mandate, 3 power. Your regular units have +1 attack: the starting army, every recruit, and the units you already have when it is bought by sacrifice.",
	},
	"mandate_kings_roads": {
		"title": "King's Roads",
		"text": "Aurel Crown mandate, 2 power. Armies can move two provinces in one turn inside your own territory, through a province next to them to one next to that, when you owned both at the start of the turn. Select an army: the provinces it can reach by road get a dashed gilt ring, and clicking one orders the road move, with an arrow that bends through the province it goes through. A road move never fights on a border and never stops halfway. If an enemy army moves into the same province, you fight there, and nobody defends unless one of your armies held it.",
	},
	"mandate_blood_frenzy": {
		"title": "Blood Frenzy",
		"text": "Thornmane Clans mandate, 3 power. Each of your fighters below its full hit points has +%d attack: units, commanders and the ruler." % MandateData.BLOOD_FRENZY_ATTACK
			+ " A Tusker's Berserk adds to it, for +%d." % (MandateData.BLOOD_FRENZY_ATTACK + AutoBattleResolver.BERSERK_ATTACK)
			+ " Wounds carry over between battles, so a wounded army starts its next battle in a frenzy.",
	},
	"mandate_feast_of_victory": {
		"title": "Feast of Victory",
		"text": "Thornmane Clans mandate, 3 power. After each battle you win, every fighter of yours still standing in it heals to its full hit points: units, commanders and the ruler. It works against Blood Frenzy, which wants wounds. In a game with magic it can't be held with Tithe of Blood: blood given is not taken back.",
	},
	"road_move": {
		"title": "Road moves",
		"text": "With King's Roads, a move order can name a province to go through: from A through B to C, where B is next to A, C is next to B, C is not A, and you owned both B and C at the start of the turn. The army moves straight from A to C during movement. It never fights a border battle and never stops in B. If enemies are in C after movement, there is a battle there as usual: an enemy army that arrived too fights you with nobody defending. When two ways through are open, the order line has a button to take the other one; it arrives at the same time either way. The forecast says which way it goes and when it arrives. In a game with paths, the Thornmane Clans' Forest Stride allows the same road move through a forest you owned at the start of the turn into another forest next to it, whoever owns that one: it never fights on a border either, and into an occupied forest it fights there. With both rules, either one is enough.",
	},
	"field_recruit": {
		"title": "Recruiting in the field",
		"text": "With Warband Muster, the Ninth Fang can recruit regular units where it stands, not only at the capital: up to its ability rank each turn, at the usual prices. Select the Fang's province to recruit with it. They gather where the Fang starts the turn and appear there at the end of the turn, joining your first army there that isn't the Fang's own, or forming a new one, even if the Fang has marched on; if you no longer own that province then, or if the Fang has fallen, they are cancelled and you keep the gold. Commanders still come only from the capital.",
	},
	# --- the Candlewake (CW-2, #253; design/CANDLEWAKE.md §2, §4): Wick, its harbours, the rulers and their mandates
	"wick": {
		"faction": "candlewake",
		"title": "Wick",
		"text": "The Candlewake's own rule. Every army of theirs except a ruler's burns at a flame, from 0 to %d, shown on its banner. Its regular units fight at the flame minus 1 attack: -1 at flame 0, +1 at flame 2, +2 at flame 3. Commanders, rulers, mages and summoned creatures never do." % FactionData.PREVIEW_FACTIONS[0].wick.cap
			+ " A battle is fought at the flame the army had when the battles began. In the Wick step at the end of the turn, after the wake and before income, an army that won a battle this turn gains 1 flame; one that fought no battle loses 1, unless it ends the turn in a harbour; an army raised this turn keeps its flame."
			+ " A new army starts at flame %d (2 with Kindling); recruits that join an army bring it down to their flame, and a split keeps its flame on both parts while a merge takes the lower. At flame 0 an army gutters. See Harbour and Guttering." % FactionData.PREVIEW_FACTIONS[0].wick.start,
	},
	"harbour": {
		"faction": "candlewake",
		"title": "Harbour",
		"text": "Where a Candlewake army can wait without its flame falling: a fort you own, and (with the Wake) a province of yours on the Wake-Line or in Deep Wake, or a cold wake of your own. A siege camp is not a harbour: it wants the storm, not the wait. An army in a harbour that fights no battle keeps its flame in the Wick step.",
	},
	# Newcomer round 7 (the Crown against them: "it felt like fighting any other faction with odd unit names"): the page for a player
	# FACING them, linked from the first-contact card (FoePrimer). The numbers are the faction row's and MarkData's.
	"fighting_the_candlewake": {
		"faction": "candlewake",
		"title": "Fighting the Candlewake",
		"text": "The Candlewake are a tide that has to keep fighting. Every army of theirs except their ruler's burns at a flame from 0 to %d." % FactionData.PREVIEW_FACTIONS[0].wick.cap
			+ " A hot army hits harder: its regulars fight at the flame minus 1 attack, -1 at flame 0 up to +%d at the top." % (FactionData.PREVIEW_FACTIONS[0].wick.cap - 1)
			+ " A win raises its flame by 1; a turn without a battle lowers it by 1, unless it ends the turn in a harbour. At flame 0 it gutters: its regulars lose 2 hit points a turn, never below 1, until it wins."
			+ " How to beat them: attack their cold armies (flame 0 or 1), and refuse battle to the hot ones while they stand outside their harbours, so each turn of waiting cools them. Don't feed them easy wins: every win makes the winner hotter" + FIGHT_HARVEST
			+ " Their harbours are their forts, their land on the Wake-Line or in Deep Wake, and a cold wake they lost for a while after; a siege camp is none. An army waiting in a harbour keeps its flame, so besiege them or draw them out instead of waiting beside one."
			+ " The Wake: land they hold turns to wax. It reaches the Wake-Line after %d turns held" % _WAKE_ROW.stages[1].held
			+ " (a harbour for them, and it pays them %d gold less)" % -_WAKE_ROW.stages[1].gold
			+ " and Deep Wake after %d," % _WAKE_ROW.stages[2].held
			+ " where the dead rise as a Wickwarden every %d turns. Take a marked province back and its mark fades as a cold wake; retaken soon, it relights at once." % _WAKE_ROW.risen.every
			+ " Their rituals, once researched: Kindle warms one army by 1 flame at once; Bonfire Night makes every regular of theirs fight 1 flame hotter for three turns; Raise the Snuffed raises wax dead that fight for them a few turns; Candlemass heals an army every turn."
			+ " What you see: an army in clear sight shows its flame on its card and on its plate's hover (a glimpsed one, only 'flame unknown'); a province's hover names its Wake; and a ritual they cast, or the dead rising, where you can see it, is in your turn report and the Chronicle. See Wick, Harbour, Guttering and The Wake.",
	},
	# CW-6 (#257, design/CANDLEWAKE.md §8): how the computer plays Wick, and against it (see Playing against the computer).
	"computer_wick": {
		"faction": "candlewake",
		"title": "The computer and Wick",
		"text": (("Playing the Candlewake, the computer feeds a cold army's flame on a fight it wins, next door or up to %d moves away, takes land next to a harbour with a cold army (the Wake grows from held land), brings an army with no fight in reach home to a harbour before its flame burns out, lets its recruits form a new army beside a hot one rather than cool it, and storms a fort sooner, since a siege camp is no harbour and every turn of waiting burns the flame down. With magic it casts Bonfire Night before its main army's battle, Kindle on the army about to attack (or one that would drop a flame or gutter), Candlemass on the main army about to attack or a wounded one, and Raise the Snuffed with an enemy in reach; Draw the Warmth and Wax Skin its casters use in battle. With paths each build leans to a side of the fork for a reason it gives when it swears: the Golden Wake for economy and a sooner Wake, the Red Wake for momentum and flame 4, and its research and sacrifices follow that plan. Playing against them, it pulls back from an army at flame %%d or more that it would likely lose to, so that flame burns down waiting; it would rather fight a guttering or cold army; and it waits out a hot army that stands outside its harbours (it cools with no battle) unless the odds are %%%%d%%%%%%%% or better, but never one in a harbour, a cold wake included, where waiting cools nothing. Its notes in the turn report say when it does any of these." % AIWick.MARCH_REACH) % AIWick.HOT) % AIWick.WAIT_SURE_PCT
			+ HOST_WORDS,
	},
	"guttering": {
		"faction": "candlewake",
		"title": "Guttering",
		"text": "A Candlewake army at flame 0 gutters: in each Wick step its regular units lose 2 hit points, never below 1, until it wins a battle. It is never destroyed this way, and its rulers and commanders never gutter.",
	},
	"ruler_half_death": {
		"faction": "candlewake",
		"title": "Half-Death",
		"text": "Ruler of the Candlewake, a god. What is left of the Wright, who died at noon, mid-stroke. It fights in the front rank. When its body falls it comes back at the Candlewake's capital after 1 turn, 3 kept power smaller. Its province ability is Harvest. In a game with magic it casts Draw the Warmth in battle from turn 1, and the Wick's rituals once researched (Kindle, Bonfire Night), never Wax's.",
	},
	"ruler_mother_tallow": {
		"faction": "candlewake",
		"title": "Mother Tallow",
		"text": "Ruler of the Candlewake, a mortal line: the Ninth Chandler, the one living woman among the dead, her taper burning gold. She fights in the second rank. When she dies, the Tenth Chandler takes up the taper at the capital 2 turns later, with half her kept power. Her province ability is Vigil. In a game with magic she casts Wax's rituals once researched (Raise the Snuffed, Candlemass), never in battle.",
	},
	"ability_harvest": {
		"faction": "candlewake",
		"title": "Harvest",
		"text": "Half-Death's province ability. Once a turn, when Half-Death wins a battle in a province against an army of another player, Wickwardens rise from the dead there: 1 at ability ranks 1 and 2, 2 at ranks 3 and 4. A win over only a Free Hold raises 1 at any rank. They join the lowest-numbered Candlewake army that fought there, at its flame (they rose in the fire, so they don't cool it), or form a new army. A fort's chain of battles counts once, and it never raises the enemy's dead.",
	},
	# 12-22 (docs/cloud-run-1222-harvest.md): the dead on the land, only in a game that plays a harvest design ("harvest": shown_for);
	# its words are DeadRules.codex_text's, from the design's row.
	"the_dead": {
		"faction": "candlewake",
		"harvest": true,
		"title": "The unburied",
		"text": "In a game that plays one of the harvest designs, the fallen are the Candlewake's to raise. The new game screen says which design is on.",
	},
	# 12-31 (WaxRules.codex_text): only in a game whose harvest design plays the wax economy
	"wax": {
		"faction": "candlewake",
		"harvest": true,
		"title": "Wax",
		"text": "In a game with the wax economy, the Candlewake pay for everything in wax: the dead they carry home. The new game screen says whether it is on.",
	},
	"ability_vigil": {
		"faction": "candlewake",
		"title": "Vigil",
		"text": "Mother Tallow's province ability. In the Wick step, after an idle army's loss and before guttering, your armies in her province burn at least at flame 1 at ability ranks 1 and 2, flame 2 at ranks 3 and 4. Vigil never lifts a flame above 3.",
	},
	"mandate_kindling": {
		"faction": "candlewake",
		"title": "Kindling",
		"text": "Candlewake mandate, 3 power. Armies you raise from now on, and your recruits, start at flame 2 instead of 1. The army you begin the game with is lit at 1 before the mandates count, and a flame already burning moves only by its own wins and idle turns, so it starts at 1 and climbs by winning.",
	},
	"mandate_tallow_levy": {
		"faction": "candlewake",
		"title": "Tallow Levy",
		"text": "Candlewake mandate, 3 power. Wickwardens cost %d gold" % MandateData.PREVIEW_MANDATES[1].unit_cost.wickwardens
			+ " instead of %d." % FactionData.PREVIEW_FACTIONS[0].unit_types[0].cost,
	},
	# CW-3 (#254, design/CANDLEWAKE.md §3): the Wake, the Candlewake's mark on the land, and marks in general. The numbers are
	# MarkData's row.
	"the_wake": {
		"faction": "candlewake",
		"title": "The Wake",
		"text": "The Candlewake's mark on the land they hold: every household keeps a candle in its window all night, as you do for the dead. Nobody is hurt; the wax is the receipt."
			+ " A province they take sits up at once (Sitting Up), reaches the Wake-Line after %d turns held" % _WAKE_ROW.stages[1].held
			+ " and Deep Wake after %d. Their capital, the Long Vigil, stands in Deep Wake from the start." % _WAKE_ROW.stages[2].held
			+ " On the Wake-Line and in Deep Wake their armies keep their flame there (a harbour), and the province pays them %d gold less: the living sit up all night." % -_WAKE_ROW.stages[1].gold
			+ " Lose a marked province and the mark becomes a cold wake for %d turns for each stage it had reached." % _WAKE_ROW.scar_turns
			+ " A cold wake still shelters Candlewake armies, and if they retake the province before it fades, it relights at once at the stage it had."
			+ " In Deep Wake the dead rise: one Wickwarden every %d turns, joining the lowest-numbered Candlewake army there at its flame, or forming a new army at the start flame. It is a trickle, never their recruitment." % _WAKE_ROW.risen.every
			+ " You can read it from the land: the ground goes pale with wax, spreading from the roads and buildings as it deepens; a lilac flame burns in every window;"
			+ " candle-posts line the roads from %s on; and the buildings slump as they melt. A cold wake is greyer and unlit, its wax fading back toward the roads." % _WAKE_ROW.stages[1].name
			+ " Marks are public, like owners and terrain. See Harbour and Marks on the land.",
	},
	"marks_on_the_land": {
		"faction": "candlewake",
		"title": "Marks on the land",
		"text": "Some peoples change the land they hold, and the change outlasts their hold on it. The longer they keep a province, the deeper their mark; when they lose it, the mark lingers a while before it fades. Everyone sees the marks, as they see owners and terrain, so the map tells who held what, for how long, and who took it from them. The Candlewake's mark is the Wake; other peoples' marks are coming.",
	},
	# CW-8 (#259, design/CANDLEWAKE.md §3.1, §5): the Candlewake's capital, a page of its own (lane Art's codex plate goes here). The
	# numbers are MarkData's row.
	"long_vigil": {
		"faction": "candlewake",
		"title": "The Long Vigil",
		"text": "The Candlewake's capital, a city of the dead round one candle as tall as a keep. It stands in %s from the start, so it is the harbour that never cools: an army of theirs that waits there keeps its flame." % _WAKE_ROW.stages[2].name
			+ " The dead rise there every %d turns from the first, and the candlebeasts can be poured there from turn 1." % _WAKE_ROW.risen.every
			+ " If it falls, its mark becomes a cold wake that lasts %d turns for every stage it had reached; retake it before that fades and it relights at once." % _WAKE_ROW.scar_turns
			+ " On the board it stands pale with wax, a flame in every window. See The Wake, Harbour and Candlebeasts.",
	},
	# CW-12 (#263, design/CANDLEWAKE.md §4.5): the candlebeasts, the roster's last three rows (FactionData); the gate is MarkData's.
	"candlebeasts": {
		"faction": "candlewake",
		"title": "Candlebeasts",
		"text": "Beasts the Wake has poured over: the wax remembers a shape and fills it. The Candlewake pour them only in a province of theirs that stands in %s, their capital from the start;" % _WAKE_ROW.stages[2].name
			+ " anywhere else the recruit list shows them greyed, with how long until %s. A province must already stand there when the turn is ordered: one taken or retaken this turn pours from the next." % _WAKE_ROW.stages[2].name
			+ " They are regulars: they fight at flame - 1 and gutter like the rest, and neither the Risen nor Harvest raises them."
			+ " %s" % _WAKE_UNITS[3].name + " (%d hit points," % _WAKE_UNITS[3].hp + " attack %d," % _WAKE_UNITS[3].attack + " defense %d," % _WAKE_UNITS[3].defense
				+ " morale %d," % _WAKE_UNITS[3].morale + " %d gold," % _WAKE_UNITS[3].cost + " %s): they hunt past the line to the archers." % _WAKE_UNITS[3].trait
			+ " The %s" % _WAKE_UNITS[4].name + " (%d hit points," % _WAKE_UNITS[4].hp + " attack %d," % _WAKE_UNITS[4].attack + " defense %d," % _WAKE_UNITS[4].defense
				+ " morale %d," % _WAKE_UNITS[4].morale + " %d gold," % _WAKE_UNITS[4].cost + " %s): it hits hardest in the first round, harder still in a forest." % _WAKE_UNITS[4].trait
			+ " The %s" % _WAKE_UNITS[5].name + " (%d hit points," % _WAKE_UNITS[5].hp + " attack %d," % _WAKE_UNITS[5].attack + " defense %d," % _WAKE_UNITS[5].defense
				+ " morale %d," % _WAKE_UNITS[5].morale + " %d gold," % _WAKE_UNITS[5].cost + " %s): mid-melt, and wounded wax burns hotter." % _WAKE_UNITS[5].trait
			+ " More forms will come as the Wake pours over more of the land. See The Wake.",
	},
	# CW-4 (#255, design/CANDLEWAKE.md §6): the Candlewake's path, the Pouring (the director's provisional name, for Alex to
	# rename), its nodes and their rules. The numbers are the host's and the path's data.
	"path_candlewake": {
		"faction": "candlewake",
		"title": "The Pouring",
		"text": "The Candlewake's path is the Pouring: wax poured into a new mould, where they become something else. Tier I: Thicker Tallow (Wickwardens +3 maximum hit points) and Sitting Up Early (the Wake-Line a turn sooner). Tier II: Brighter Flare (a Hundred-Wick's Flare deals 1 more; needs Thicker Tallow) and Hungry Gleaners (Gleaners +2 attack; needs Sitting Up Early). The fork, each Oath needing any two ordinary nodes: the Oath of the Kept leads to the Golden Wake, who cool down into land and money, and the Oath of the Snuffed to the Red Wake, who burn hot and swell through battle. Swearing one closes the other for the rest of the game. Each Oath brings its economy rule at once (Meadow Wake, Pyre Roads); the transformation after it brings the rest.",
	},
	"node_wake_thicker_tallow": {
		"faction": "candlewake",
		"title": "Thicker Tallow",
		"text": "Candlewake path, tier I, %d research, no prerequisite." % _POURING[0].cost
			+ " Wickwardens have 3 more maximum hit points (%d" % _WAKE_UNITS[0].hp + " to %d). The Wickwardens already on the map gain 3 hit points at once, and recruits arrive at the new maximum." % (_WAKE_UNITS[0].hp + 3),
	},
	"node_wake_sitting_up_early": {
		"faction": "candlewake",
		"title": "Sitting Up Early",
		"text": "Candlewake path, tier I, %d research, no prerequisite." % _POURING[1].cost
			+ " Your provinces reach the Wake-Line a turn sooner: after %d" % maxi(1, _WAKE_ROW.stages[1].held - 1) + (" turn" if maxi(1, _WAKE_ROW.stages[1].held - 1) == 1 else " turns")
			+ " held instead of %d. Deep Wake stays where it is. See The Wake." % _WAKE_ROW.stages[1].held,
	},
	"node_wake_brighter_flare": {
		"faction": "candlewake",
		"title": "Brighter Flare",
		"text": "Candlewake path, tier II, %d research, needs Thicker Tallow." % _POURING[2].cost
			+ " A Hundred-Wick's Flare deals 1 more damage to each enemy it burns: %d" % (AutoBattleResolver.FLARE_DAMAGE + 1) + " instead of %d." % AutoBattleResolver.FLARE_DAMAGE,
	},
	"node_wake_hungry_gleaners": {
		"faction": "candlewake",
		"title": "Hungry Gleaners",
		"text": "Candlewake path, tier II, %d research, needs Sitting Up Early." % _POURING[3].cost
			+ " Gleaners have 2 more attack (%d" % _WAKE_UNITS[1].attack + " to %d)." % (_WAKE_UNITS[1].attack + 2),
	},
	"node_wake_oath_kept": {
		"faction": "candlewake",
		"title": "Oath of the Kept",
		"text": "Candlewake path, Oath, %d research, needs any two ordinary nodes." % _POURING[4].cost
			+ " Swearing it leads to the Golden Wake and closes the Oath of the Snuffed and the Red Wake for the rest of the game. Its economy rule, Meadow Wake, starts at once: your Wake pays gold instead of costing it, and the Wake-Line comes a turn sooner. See Meadow Wake.",
	},
	"node_wake_golden_wake": {
		"faction": "candlewake",
		"title": "Golden Wake",
		"text": "Candlewake transformation, %d research, needs the Oath of the Kept." % _POURING[5].cost
			+ " The Kept win: they feed on hives and meadows instead of people, and the wax turns honey-gold. Wickwardens become Combwardens: 2 more maximum hit points and 1 more morale. Amber Saints join the roster: %d hit points" % PathData.PREVIEW_NEW_UNITS.amber_saints.hp
			+ ", attack %d" % PathData.PREVIEW_NEW_UNITS.amber_saints.attack + ", defense %d" % PathData.PREVIEW_NEW_UNITS.amber_saints.defense
			+ ", morale %d" % PathData.PREVIEW_NEW_UNITS.amber_saints.morale + ", %d gold, trait Iron Hide." % PathData.PREVIEW_NEW_UNITS.amber_saints.cost
			+ " The Long Sleep: the dead rise from the Wake-Line too, and every 3 turns instead of %d. Forswears Muster Grounds." % _WAKE_ROW.risen.every,
	},
	"node_wake_oath_snuffed": {
		"faction": "candlewake",
		"title": "Oath of the Snuffed",
		"text": "Candlewake path, Oath, %d research, needs any two ordinary nodes." % _POURING[6].cost
			+ " Swearing it leads to the Red Wake and closes the Oath of the Kept and the Golden Wake for the rest of the game. Its economy rule, Pyre Roads, starts at once: a win in your own Wake gives 2 flame instead of 1, never above the flame's cap. See Pyre Roads.",
	},
	"node_wake_red_wake": {
		"faction": "candlewake",
		"title": "Red Wake",
		"text": "Candlewake transformation, %d research, needs the Oath of the Snuffed." % _POURING[7].cost
			+ " They stop apologising, and the wax runs cherry-red. Gleaners become Red Gleaners: 2 more attack, 2 fewer maximum hit points, and Siphon heals 2. Pyre-Walkers join the roster: %d hit points" % PathData.PREVIEW_NEW_UNITS.pyre_walkers.hp
			+ ", attack %d" % PathData.PREVIEW_NEW_UNITS.pyre_walkers.attack + ", defense %d" % PathData.PREVIEW_NEW_UNITS.pyre_walkers.defense
			+ ", morale %d" % PathData.PREVIEW_NEW_UNITS.pyre_walkers.morale + ", %d gold, trait Berserk." % PathData.PREVIEW_NEW_UNITS.pyre_walkers.cost
			+ " The flame burns to 4: an army above 3 that doesn't win drops to 3 the same turn, even in a harbour, and an army idle outside a harbour loses 2. Kindling and Vigil still never lift a flame above 3. The Swelling: every Harvest raises one more Wickwarden, against players and Free Holds alike; the Risen keep their rate. Forswears Iron Discipline.",
	},
	"meadow_wake": {
		"faction": "candlewake",
		"title": "Meadow Wake",
		"text": "The economy rule of the Oath of the Kept. A province of yours on the Wake-Line or in Deep Wake pays you 1 gold instead of costing you 1, and your provinces reach the Wake-Line a turn sooner, never before 1 turn held (with Sitting Up Early, after 1). It shows in each province's income and on its card. See The Wake.",
	},
	"pyre_roads": {
		"faction": "candlewake",
		"title": "Pyre Roads",
		"text": "The economy rule of the Oath of the Snuffed. A Candlewake army that wins a battle in a province of yours that stood at the Wake-Line or deeper when the battles began gains 2 flame in the Wick step instead of 1, once a turn, never above the flame's cap (4 once you are the Red Wake). A cold wake you retake that turn doesn't count: it wasn't yours when the battles began. The orders forecast says when a move is on Pyre Roads. See Wick.",
	},
	"the_long_sleep": {
		"faction": "candlewake",
		"title": "The Long Sleep",
		"text": "The province rule of the Golden Wake. The dead rise from your provinces on the Wake-Line too, not only Deep Wake, and every 3 turns instead of %d: a Wickwarden at the end of the third turn past the Wake-Line, then every 3 turns. They join your lowest-numbered army there, or form a new one. See The Wake." % _WAKE_ROW.risen.every,
	},
	# --- CW-5 (#256, design/CANDLEWAKE.md §7): the Candlewake's magic, the Wick and Wax schools, behind their preview. The numbers
	# match MagicData's PREVIEW_ tables; tests/test_cw5_magic.gd checks them.
	"school_wick": {
		"faction": "candlewake",
		"title": "School of the Wick",
		"text": "A Candlewake school: warmth drawn from the living, and the flame fed. Its battle spell is Draw the Warmth, its ritual Kindle, its greater working Bonfire Night, which only the Oath of the Snuffed opens. The Red Wake adds +1 mastery in the Wick. Each point of mastery adds 1 damage to Draw the Warmth. Half-Death casts the Wick's spells, never Wax's.",
	},
	"school_wax": {
		"faction": "candlewake",
		"title": "School of Wax",
		"text": "A Candlewake school: wax that hardens, raises and keeps. Its battle spell is Wax Skin, its ritual Raise the Snuffed, its greater working Candlemass, which only the Oath of the Kept opens. The Golden Wake adds +1 mastery in Wax. Each point of mastery has Wax Skin cover 1 more unit and lets Raise the Snuffed raise 1 more. Mother Tallow casts Wax's rituals.",
	},
	"spell_draw_the_warmth": {
		"faction": "candlewake",
		"title": "Draw the Warmth",
		"text": "Wick battle spell, tier I, 10 research. A bolt: 3 sure damage to the enemy unit or creature it can reach with the fewest hit points left that isn't already going to die this round. Rulers and commanders only when nothing else is in reach. The caster bleeds nothing. +1 damage per point of Wick mastery. Half-Death casts it in battle from turn 1.",
	},
	"spell_kindle": {
		"faction": "candlewake",
		"title": "Kindle",
		"text": "Wick ritual, tier II, 15 research, 10 gold. Cast on a province within 2 where an army of yours stands, whoever owns it: one army of yours there gains 1 flame at once, in the rituals phase, so it fights this turn's battles at its new flame. Never above 3, even with the Red Wake's flame 4, and it never lowers a flame. The order can name the army; without one it warms the lowest-numbered of yours there that it can. It warms regulars only, so an army of summoned creatures or mages alone can't take it. A rival's Sanctum Ward on the province turns it aside, as it does any ritual aimed there.",
	},
	"spell_bonfire_night": {
		"faction": "candlewake",
		"title": "Bonfire Night",
		"text": "The Wick's greater working, tier III, 25 research, 30 gold, opened only by the Oath of the Snuffed. Through turn T + 2, your regulars fight every battle as if 1 flame hotter, never above your cap (3, or 4 with the Red Wake): an army at flame 1 fights at +1 attack instead of +0. Battles only: the flames themselves don't move, so the Wick step, guttering and Pyre Roads read them as they are. Only one global ritual can be up at a time, so it can't be cast while the Blood Moon is up, nor the moon while it is.",
	},
	"spell_wax_skin": {
		"faction": "candlewake",
		"title": "Wax Skin",
		"text": "Wax battle spell, tier I, 10 research. A shield: +4 defense this round for up to 6 of your front-rank units of one type, the most numerous with units not yet shielded, that have no terrain or fort bonus. A field spell, like Shield of Law: it does nothing for defenders in a fort, forest or hills. +1 unit per point of Wax mastery.",
	},
	"spell_raise_the_snuffed": {
		"faction": "candlewake",
		"title": "Raise the Snuffed",
		"text": "Wax ritual, tier II, 15 research, 4 gold a body. Raises 3 Snuffed, up to 3 plus your Wax mastery, as a new army of their own at the caster's province, which holds that turn. They fade at the end of turn T + 4. A new band can be raised only once the last has faded or fallen.",
	},
	"spell_candlemass": {
		"faction": "candlewake",
		"title": "Candlemass",
		"text": "Wax's greater working, tier III, 25 research, 25 gold, opened only by the Oath of the Kept. Cast on a province you own within 2 where an army of yours stands, through turn T + 4: one army of yours there is blessed, wherever it then goes (the army the order names, or the lowest-numbered of yours there, your ruler's own army last). It heals 12 hit points in each enchantments phase, one at a time to its most wounded fighter, and a side gets +1 morale in a battle when at least half its fighters are blessed. Mastery never changes a greater working.",
	},
	"node_wick_mastery": {
		"faction": "candlewake",
		"title": "Wick Mastery",
		"text": "Wick mastery node, 20 research, after Kindle. +1 mastery in the Wick for every caster of yours: Draw the Warmth deals 1 more damage. Kindle stays at 1 flame. Mastery is at most +3.",
	},
	"node_wax_mastery": {
		"faction": "candlewake",
		"title": "Wax Mastery",
		"text": "Wax mastery node, 20 research, after Raise the Snuffed. +1 mastery in Wax for every caster of yours: Wax Skin covers 1 more unit and the band can be 1 Snuffed bigger. Mastery is at most +3.",
	},
	"unit_snuffed": {
		"faction": "candlewake",
		"title": "Snuffed",
		"text": "Raised by Raise the Snuffed: 7 hit points, attack 9, defense 8, morale 8, Pall. Never recruited; mandates, path parts and flame leave them alone. They fade at the end of the turn their card names, and a band that falls can be raised again the next turn, at 4 gold each.",
	},
	"mage_candlewake": {
		"faction": "candlewake",
		"title": "Chandler's Apprentices",
		"text": "The Candlewake's mage: 8 hit points, attack 7, defense 5, morale 9, 17 gold, the trait Mage. In a game with magic they are on the roster from turn 1, but can be recruited only once the Candlewake knows a spell; Half-Death's own Draw the Warmth doesn't count. They cast the Wick's and Wax's battle spells and rituals, and Far Sight. Flame never touches them: they fight at no flame and never gutter.",
	},
	# --- M4-1 (#66): research and the paths of ascension (design/M4_ASCENSION.md §2, §3, §9.3). One contiguous
	# block. The numbers match data/paths.gd; tests/test_research.gd checks them. M4-2 adds the rules of the
	# transformations (blood_levy, raiding_parties, forest_stride, hallowed_land, the_forges, wild_spreads,
	# dread_lands) and M4-3 the new traits.
	# 12-22 (docs/design-notes/tech-trees-1222.md): Research: Deep, a proposal behind a new-game switch. The numbers are DeepPathData's.
	"deep_research": {
		"title": "Research: Deep",
		"text": "A new-game setting (Research: Deep). A faction that has a deep tree researches it in place of the short path and its Magic tab: 28 nodes, 4 of Common Lore and four roads of 6. A road is an Opening, two Works, an Oath, a Becoming and a Height. An Opening needs nothing; a Work needs its road's Opening; an Oath needs its Opening and one of its Works; a Becoming needs its Oath; a Height needs its Becoming and both Works. You swear one Oath: it closes the Oath, Becoming and Height of your other three roads for the rest of the game, and their Openings and Works stay open. The road you swore says who you are, and everyone is told when you swear it."
			+ " Prices rise with depth: at Standard pace Common Lore and an Opening cost 20, a Work 35, an Oath 30, a Becoming 60 and a Height 90."
			+ " Breadth: every road you open beyond your first adds 10 to the price of everything you research after it. These prices are for a land of 18 provinces: on a bigger land there is more to hold, so every price, the Oath track's too, is multiplied by its provinces over 18 (half again on 27)."
			+ " Spells come with the roads: a step that teaches a spell gives it to you at once, with the mages. Research a turn is counted differently too: 5 for your capital, 1 for every 2 other provinces, 2 while your ruler ends the turn in your capital, and your faction's own source."
			+ " Each faction's own source has its own page (Deeds and sources).",
	},
	"road_crown_dawn": {
		"faction": "kingdom",
		"title": "The Dawn Road",
		"text": "One of the Aurel Crown's four roads in a game that plays Research: Deep. Swear its Oath and you are the Dawn Crown. It ends in a transformation: your people change. Its six steps, in order: Opening, Dawn Chapels: Teaches Sunlance. Sunstone Adepts can be recruited. Work, The Dawn Office: Teaches the ritual Dawn Blessing: one army heals every turn while it lasts. Work, Hospitallers: An army of yours that fought no battle this turn heals a tenth of its regular units' maximum hit points wherever it stands, on enemy land too. Oath, Oath of the Dawn: Swears the Dawn Road. Tithe of Light: your capital earns 1 gold for every province you own. Becoming, Celestial Host: Your people change: Spearmen become Sunspears, Seraphs join the roster, and your wounded heal 3 hit points a turn on your land (Hallowed Land). Height, The Noon Choir: Teaches the greater working Sunburst, and every caster of yours gains Sun Mastery.",
	},
	"road_crown_forge": {
		"faction": "kingdom",
		"title": "The Forge Road",
		"text": "One of the Aurel Crown's four roads in a game that plays Research: Deep. Swear its Oath and you are the Iron Crown. It ends in a transformation: your people change. Its six steps, in order: Opening, Remount Stables: Knights cost 4 gold less. Work, Wardens of Law: Teaches Shield of Law. Sunstone Adepts can be recruited. Work, Siege Foundry: Siege Rams cost 8 gold (18 without this). Oath, Oath of the Forge: Swears the Forge Road. Deep Mines: every hills province you own earns 4 more gold. Becoming, Living Iron: Your people change: Knights become Iron Knights, the Iron Colossus joins the roster, and your wounded in your forts heal to full each turn (the Forges). Height, The Iron Law: Teaches the ritual Sanctum Ward and the greater working Bastion, and every caster of yours gains Law Mastery.",
	},
	"road_crown_writ": {
		"faction": "kingdom",
		"title": "The Road of Writs",
		"text": "One of the Aurel Crown's four roads in a game that plays Research: Deep. Swear its Oath and you are the Chartered Crown. It keeps your people as they are. Its six steps, in order: Opening, Market Charters: Every plains province you own earns 2 more gold. Work, King's Highways: Your armies can move two provinces in a turn inside your own land, as with the mandate King's Roads. It costs nothing if your ruler already holds King's Roads. Work, Watch Rolls: Every fort of yours earns 3 more gold (tolls), and in a game with province defense the Watch in your provinces grows to 3 by itself (2 without this). Oath, Oath of the Writ: Swears the Road of Writs. The King's Peace: every province you own with no enemy army next to it earns 2 more gold. Becoming, The Great Charter: Your people stay as they are, and your ruler gains 3 kept power (never above 10): strength for the ruler in person, or a mandate by sacrifice. Height, Lords Lieutenant: Commanders cost half, and every keep and citadel of yours takes 2 more recruits a turn.",
	},
	"road_crown_march": {
		"faction": "kingdom",
		"title": "The Road of Marches",
		"text": "One of the Aurel Crown's four roads in a game that plays Research: Deep. Swear its Oath and you are the Marcher Crown. It keeps your people as they are. Its six steps, in order: Opening, March Wardens: A palisade costs 10 gold (30 without this). Work, Drillyard: Spearmen +3 maximum hit points. Work, Arbalests: Crossbowmen +2 attack. Oath, Oath of the March: Swears the Road of Marches. March Law: a fort you capture takes recruits the turn after, and in a game with province defense land you capture starts with a Watch of 2. Becoming, The Ring of Keeps: Your people stay as they are. A palisade of yours takes recruits as a keep does, and a keep as a citadel does. Height, The King's Own: Your fighters hit 70% of the time at base instead of 60%, as with the mandate Drilled Ranks. It costs nothing if your ruler already holds Drilled Ranks.",
	},
	"road_beasts_grove": {
		"faction": "beasts",
		"title": "The Grove Road",
		"text": "One of the Thornmane Clans' four roads in a game that plays Research: Deep. Swear its Oath and you are the Thorn Clans. It ends in a transformation: your people change. Its six steps, in order: Opening, Forest Stride: Your armies can move two provinces in a turn through a forest you own into another forest. Work, Snare-Singers: Teaches Briar Snare. Thornmane Shamans can be recruited. Work, The Pack Calls: Teaches the ritual Call the Pack: Thornwolves join an army of yours. Oath, Oath of the Grove: Swears the Grove Road. Bounty of the Wild: every forest province you own earns 2 more gold. Becoming, Thorn Wild: Your people change: Fangthrowers become Thornthrowers, Briarwardens join the roster, and one province you own turns to forest each turn (the Wild Spreads). Height, The Greenwrath Wakes: Teaches the greater working Wake the Greenwrath, and every caster of yours gains Wild Mastery.",
	},
	"road_beasts_blood": {
		"faction": "beasts",
		"title": "The Blood Road",
		"text": "One of the Thornmane Clans' four roads in a game that plays Research: Deep. Swear its Oath and you are the Blood Clans. It ends in a transformation: your people change. Its six steps, in order: Opening, Blood Levy: Your regular recruits cost a fifth less and arrive missing a fifth of their hit points. Work, Blood-Letters: Teaches Bloodbolt. Thornmane Shamans can be recruited. Work, The Rot-Gift: Teaches the ritual Bloodrot: a curse that bites an enemy army every turn. Oath, Oath of Blood: Swears the Blood Road. Red Tithe: after every battle you win you take 1 gold for every enemy fighter lost in it, as with the mandate Red Harvest. Becoming, Blood Pact: Your people change: Tuskers become Bloodtuskers, Bloodsworn join the roster, and invaders of your land have 1 less morale (Dread Lands). Height, The Moon Turns Red: Teaches the greater working Blood Moon, and every caster of yours gains Blood Mastery.",
	},
	"road_beasts_raid": {
		"faction": "beasts",
		"title": "The Raid Road",
		"text": "One of the Thornmane Clans' four roads in a game that plays Research: Deep. Swear its Oath and you are the Raiding Clans. It keeps your people as they are. Its six steps, in order: Opening, Raiding Parties: When your armies capture a province, you take gold equal to twice its income, once. Work, Bone Fangs: Fangthrowers +2 attack. Work, Trophy Poles: Trophies count double: 2 research for every enemy fighter lost in a battle you win against a rival, at most 10 a battle. Oath, Oath of the Raid: Swears the Raid Road. Plunder Rights: when your armies capture a province you take gold equal to three times its income (twice without this). Becoming, The Great Raid: Your people stay as they are. After each battle you win, every fighter of yours still standing heals to full, as with the mandate Feast of Victory: the raid never stops to rest. It costs nothing if your ruler already holds Feast of Victory. Height, Horn of the Hundred Clans: Every recruit costs a fifth less, as with the mandate Muster Grounds. It costs nothing if your ruler already holds Muster Grounds.",
	},
	"road_beasts_moot": {
		"faction": "beasts",
		"title": "The Moot Road",
		"text": "One of the Thornmane Clans' four roads in a game that plays Research: Deep. Swear its Oath and you are the Moot Clans. It keeps your people as they are. Its six steps, in order: Opening, War Lodges: A palisade costs 10 gold (30 without this) and takes 1 more recruit a turn. Work, Boar Hide: Tuskers +3 maximum hit points. Work, The Gathering: War Bears cost 6 gold less. Oath, Oath of the Moot: Swears the Moot Road. Hearth-Right: your capital earns 1 gold for every province you own. Becoming, The High Moot: Your people stay as they are. Your side never breaks while one of your commanders in the battle stands, as with the mandate Iron Discipline. It costs nothing if your ruler already holds Iron Discipline. Height, The Hundred Banners: Commanders cost half, and every keep and citadel of yours takes 2 more recruits a turn.",
	},
	"road_wake_kept": {
		"faction": "candlewake",
		"title": "The Kept Road",
		"text": "One of the Candlewake's four roads in a game that plays Research: Deep. Swear its Oath and you are the Golden Wake. It ends in a transformation: your people change. Its six steps, in order: Opening, Sitting Up Early: The Wake-Line comes 1 turn sooner. Work, The Sealing: Teaches Wax Skin. Chandler's Apprentices can be recruited. Work, The Calling-Up: Teaches the ritual Raise the Snuffed: wax dead fight for you a few turns. Oath, Oath of the Kept: Swears the Kept Road. Meadow Wake: your Wake pays 1 gold where it cost 1, and the Wake-Line comes 1 turn sooner. Becoming, Golden Wake: Your people change: Wickwardens become Combwardens, Amber Saints join the roster, and the dead rise from the Wake-Line too (the Long Sleep). Height, Candlemass: Teaches the greater working Candlemass, and every caster of yours gains Wax Mastery.",
	},
	"road_wake_snuffed": {
		"faction": "candlewake",
		"title": "The Snuffed Road",
		"text": "One of the Candlewake's four roads in a game that plays Research: Deep. Swear its Oath and you are the Red Wake. It ends in a transformation: your people change. Its six steps, in order: Opening, The Drawing: Teaches Draw the Warmth. Chandler's Apprentices can be recruited. Work, Hungry Gleaners: Gleaners +2 attack. Work, The Kindling Rite: Teaches the ritual Kindle: one army gains 1 flame at once. Oath, Oath of the Snuffed: Swears the Snuffed Road. Pyre Roads: a win in your own Wake gives +2 flame instead of +1. Becoming, Red Wake: Your people change: Gleaners become Red Gleaners, Pyre-Walkers join the roster, your flame burns to 4, and every Harvest raises one more (the Swelling). Height, Bonfire Night: Teaches the greater working Bonfire Night, and every caster of yours gains Wick Mastery.",
	},
	"road_wake_procession": {
		"faction": "candlewake",
		"title": "The Procession Road",
		"text": "One of the Candlewake's four roads in a game that plays Research: Deep. Swear its Oath and you are the Long Procession. It keeps your people as they are. Its six steps, in order: Opening, Lych-Ways: In Deep Wake the dead rise every 3 turns (every 5 without this). Work, Thicker Tallow: Wickwardens +3 maximum hit points. Work, Grave-Gleaning: Every Harvest raises one more. Oath, Oath of the Procession: Swears the Procession Road. Death-Duty: Wickwardens cost 5 gold, as with the mandate Tallow Levy. It costs nothing if your ruler already holds Tallow Levy. Becoming, The Long Procession: Your people stay as they are. Candlebeasts can be poured on the Wake-Line too, not only in Deep Wake. Height, Nothing Wasted: Armies you raise from now on, and your recruits, start at flame 2, as with the mandate Kindling. It costs nothing if your ruler already holds Kindling.",
	},
	"road_wake_lamp": {
		"faction": "candlewake",
		"title": "The Lamp Road",
		"text": "One of the Candlewake's four roads in a game that plays Research: Deep. Swear its Oath and you are the Lamplit. It keeps your people as they are. Its six steps, in order: Opening, Lamp-Posts: In a game with forts, a province you capture is a harbour for your armies for the 2 turns after you take it. Work, Brighter Flare: A Hundred-Wick's Flare deals 1 more damage to each enemy it burns. Work, Wick-Trimmers: An army led by a commander of yours keeps its flame on a turn without a battle, wherever it stands. Oath, Oath of the Lamp: Swears the Lamp Road. The Lit Way: your armies can move two provinces in a turn inside your own land. Becoming, The Beacon Chain: Your people stay as they are. Every province next to a fort of yours is a harbour. Height, The Noon That Never Ended: On your own land your flames never fall: every province you own is a harbour.",
	},
	"deeds_kingdom": {
		"faction": "kingdom",
		"title": "Deeds and sources: the Aurel Crown",
		"text": "In a game that plays Research: Deep, the Aurel Crown's own source of research is Scriptoria: 1 for every keep and citadel it holds. On a deep tree the Crown's gold for land tapers: Market Charters, Deep Mines and the King's Peace pay in full in the first four provinces they count and half in each one after, and Tithe of Light counts the first six provinces in full and the rest as half. In a game that plays Research: Two tracks, Scriptoria pay nothing and its deeds earn Fealty, which is banked: 2 for a province it took, once it has held it 3 turns; 3 for a palisade it finishes and 4 for a keep; 2 for a battle it wins defending; 1 every second turn while it holds its capital. While a rival holds more land, its deeds count double. Its Oath, Becoming and Height cost 10, 14 and 30 Fealty at Standard pace.",
	},
	"deeds_beasts": {
		"faction": "beasts",
		"title": "Deeds and sources: the Thornmane Clans",
		"text": "In a game that plays Research: Deep, the Thornmane Clans' own source of research is Trophies: 1 research for every enemy fighter lost in a battle they win against a rival, at most 5 a battle, and 10 for a rival's fort they take. In a game that plays Research: Two tracks, Trophies pay nothing and their deeds earn Glory: 3 for a battle won against a rival; 1 for a Free Hold beaten, until turn 10; 1 for a province their armies take; 5 for a rival's fort; 1 every second turn while they hold their capital. While a rival holds more land, their deeds count double. Glory cannot be hoarded: what is earned above the price of the next step is lost. Their Oath, Becoming and Height cost 6, 10 and 30 Glory at Standard pace.",
	},
	"deeds_candlewake": {
		"faction": "candlewake",
		"title": "Deeds and sources: the Candlewake",
		"text": "In a game that plays Research: Deep, the Candlewake's own source of research is the Dead Remember: 1 for every province of theirs in Deep Wake. In a game that plays Research: Two tracks, it pays nothing and their number is Remembrance, a tide that is never spent: 1 for every province of theirs on the Wake-Line and 3 for every one in Deep Wake, the capital aside, as they stand, added to what their deeds have left: 2 for a battle won by an army at its flame's cap, 1 on a turn their dead rise, and 1 every second turn while they hold their capital. While a rival holds more land, their deeds count double. A step is taken while Remembrance stands at its mark: 10, 24 and 54 at Standard pace.",
	},
	"oath_track": {
		"title": "Research: Two tracks",
		"text": "How a new game researches unless you pick another (the Research picker on the New game screen). It plays the deep research trees with one change: the Oath, the Becoming and the Height of a road are not bought with research. They are paid in a second number your faction earns by deeds, by playing as that faction plays. Research buys everything else. An Oath needs only its road's Opening there, and one Oath still closes the far half of your other three roads. You choose an Oath-track step as you choose research, one of each in the same turn if you like, and both go on side by side; when the number covers the step's price it is taken, and the next step of your road becomes the one you save toward."
			+ " Each faction's number, its deeds and its prices have their own page (Deeds and sources). A faction without such a number yet buys its whole deep tree with research in the same game.",
	},
	"research": {
		"title": "Research",
		"text": "In a game with paths, every faction researches one node of its path at a time. Research points come from land: 5 a turn for your capital and 1 for every other province you own. They go into one pool, and when the pool holds the cost of your research target, the node is done and its effects start. You choose the target with a research order, and it stays until the node is done or you change it. Switching costs nothing and spare points are never lost. Every node shows how many turns it would take before you pick it. In a game with magic the same pool also pays for the arcana, your faction's spells and mastery (the Magic tab), and once nothing at all is left to research, research is sold for gold.",
	},
	"research_points": {
		"title": "Research points",
		"text": "Research points come from the provinces you own, counted in the research phase after the turn's captures and Sworn Vassals: your capital yields 5 while you hold it, and every other province 1. A faction holding 4 provinces makes 8 a turn; one holding 9 makes 13. They are saved in one pool that never loses points: what is left over after a node is done stays, and so do points gained with no target. Capturing or losing a province changes your research by 1 a turn.",
	},
	"research_order": {
		"title": "Research orders",
		"text": "A research order makes one node of your path your research target. It is checked in the orders phase, after sacrifices, and is legal when the node is on your path, not researched yet, not closed by an Oath you swore, and all its prerequisites were researched by the start of the turn. The target stays from turn to turn until the node is done or you change it, so most turns need no research order. Only one counts per turn: choosing another replaces it (with Research: Two tracks, one for research and one for the Oath, each replacing its own kind). Changing the target moves nothing: the pool simply saves toward the new node. Your target is yours alone; the other player never sees it. You can also line nodes up behind the target (Queue, in the research panel): a node may wait behind its own prerequisite, and you can move it sooner or later or take it out. The queue is yours alone too.",
	},
	"research_phase": {
		"title": "The research phase",
		"text": "In a game with paths, research resolves after income and before rulers. For each faction in turn, the pool gains this turn's research; then, if the pool holds the cost of the target, the cost is paid and the node is done. Its effects start at once, so they count from the next turn's orders, moves, battles, recruits and income. At most one node is done per faction per turn. Units already on the map change at once: a node that raises maximum hit points raises current hit points by as much, and one that lowers it lowers them by as much, never below 1. When a node is done the target becomes empty, except after an Oath: then its transformation becomes the target at once. If you queued nodes behind the target, the next of them becomes the target in the same phase, so the research left over is already saving toward it.",
	},
	"path": {
		"title": "Paths of ascension",
		"text": "Paths are on in a new game unless you untick the Paths box on the new game screen, and they need rulers. Each faction has one path of 8 nodes: two tier I nodes (10 research each), two tier II nodes (15 each, each needing one tier I node), then a fork. Each side of the fork is an Oath (20), which needs any two of the four ordinary nodes, followed by a transformation (30), which needs its Oath. Swearing one Oath closes the other side for the rest of the game, so a faction completes at most 6 of its 8 nodes, 100 research in all. Completed nodes, Oaths and transformations are public; your research target is not.",
	},
	"path_node": {
		"title": "Path nodes",
		"text": "A node is one step of your path. Ordinary nodes (tier I and tier II) give a unit type a bonus or your provinces more gold, and they are never closed: the ones you skip stay open after the fork. Each bonus is a named part, shown in every tooltip, on regular units only, never commanders or rulers, and it adds to your mandates. Attack bonuses are always +2, a whole damage step, and defense bonuses land on the usual safe values, so terrain, forts and Shield Wall still change only the hit chance.",
	},
	"fork": {
		"title": "The fork",
		"text": "After the ordinary nodes, every path forks in two. Each side is an Oath and then a transformation. Targeting an Oath is not a commitment: until it is done you can change your research freely, and nothing is closed. The moment an Oath is done it is sworn, and the other Oath and its transformation are closed for good. Closed nodes stay visible, with the reason. Rushing two tier I nodes before the Oath transforms about three turns sooner than researching all four ordinary nodes first, and the skipped ones stay open afterwards.",
	},
	"oath": {
		"title": "Oaths",
		"text": "An Oath costs 20 research and needs any two of the four ordinary nodes. It is the lock-in: when it is done you have sworn to that side of the fork, the other side closes for the rest of the game, its economy rule starts at once, and its transformation becomes your research target. The Aurel Crown has the Oath of the Dawn (Tithe of Light) and the Oath of the Forge (Deep Mines); the Thornmane Clans the Oath of the Grove (Bounty of the Wild) and the Oath of Blood (Blood Levy).",
	},
	"lock_in": {
		"title": "Lock-in",
		"text": "Swearing an Oath is the one choice on a path you can't take back. Before you make an Oath your target, the lock-in preview shows what you gain, what you lose access to, and every unit number before and after. Nothing is queued until you swear, and nothing is closed until the Oath is done: until then you can change your research freely.",
	},
	"transformation": {
		"title": "Transformations",
		"text": "A transformation costs 30 research and needs its own Oath. It changes your people: one unit type you already have is renamed and changed in place, so every unit of that type on the map changes at once; one new unit joins your roster; a province rule starts; and your ruler can buy one new mandate by sacrifice while another is forsworn. The Aurel Crown becomes the Celestial Host or Living Iron; the Thornmane Clans become the Thorn Wild or the Blood Pact. Rulers and commanders don't change.",
	},
	"forsworn": {
		"title": "Forsworn mandates",
		"text": "Each transformation forswears one mandate: the Celestial Host forswears Heavy Tithes, Living Iron forswears King's Roads, the Thorn Wild forswears Blood Frenzy and the Blood Pact forswears Feast of Victory. A forsworn mandate can no longer be bought by sacrifice. Mandates you already have are never removed.",
	},
	"path_kingdom": {
		"title": "The Sunstone Path",
		"text": "The path of the Aurel Crown. Tier I: Drillyard (Spearmen +3 maximum hit points) and Market Charters (every plains province you own earns 2 more gold). Tier II: Arbalests (Crossbowmen +2 attack; needs Drillyard) and Remount Stables (Knights cost 4 gold less; needs Market Charters). The fork: the Oath of the Dawn leads to the Celestial Host, a field army that heals on its own land, and the Oath of the Forge leads to Living Iron, armies that are slow to kill, a hills economy and forts that repair them.",
	},
	"path_beasts": {
		"title": "The Old Ways",
		"text": "The path of the Thornmane Clans. Tier I: Boar Hide (Tuskers +3 maximum hit points) and Raiding Parties (gold when your armies capture a province). Tier II: Bone Fangs (Fangthrowers +2 attack; needs Boar Hide) and Forest Stride (two-province moves through your forests; needs Raiding Parties). The fork: the Oath of the Grove leads to the Thorn Wild, which turns your land to forest, and the Oath of Blood leads to the Blood Pact, cheap recruits paid for in blood and a home that is costly to invade.",
	},
	"node_crown_drillyard": {
		"title": "Drillyard",
		"text": "Aurel Crown path, tier I, 10 research, no prerequisite. Spearmen have 3 more maximum hit points (8 to 11). The Spearmen already on the map gain 3 hit points at once, and recruits arrive at the new maximum.",
	},
	"node_crown_charters": {
		"title": "Market Charters",
		"text": "Aurel Crown path, tier I, 10 research, no prerequisite. In the income phase every plains province you own earns 2 more gold. It shows in each province's income and in your gold.",
	},
	"node_crown_arbalests": {
		"title": "Arbalests",
		"text": "Aurel Crown path, tier II, 15 research, needs Drillyard. Crossbowmen have 2 more attack (11 to 13), one whole damage step.",
	},
	"node_crown_stables": {
		"title": "Remount Stables",
		"text": "Aurel Crown path, tier II, 15 research, needs Market Charters. Knights cost 4 gold less (20 to 16). With Living Iron, Iron Knights cost 17 instead of 21.",
	},
	"node_crown_oath_dawn": {
		"title": "Oath of the Dawn",
		"text": "Aurel Crown path, Oath, 20 research, needs any two ordinary nodes. Swearing it leads to the Celestial Host and closes the Oath of the Forge and Living Iron for the rest of the game. Its economy rule, Tithe of Light, starts at once: your capital earns 1 more gold for every province you own, the capital included.",
	},
	"node_crown_celestial_host": {
		"title": "Celestial Host",
		"text": "Aurel Crown transformation, 30 research, needs the Oath of the Dawn. Spearmen become Sunspears: 2 more maximum hit points (8 to 10) and 2 more morale (6 to 8); Shield Wall stays. Seraphs join the roster: 16 hit points, attack 13, defense 9, morale 12, 22 gold, trait Wings. Hallowed Land: at the end of every turn each of your wounded units and commanders in a province you own heals 3 hit points, up to its maximum. Opens Hymn of Dawn for sacrifice and forswears Heavy Tithes.",
	},
	"node_crown_oath_forge": {
		"title": "Oath of the Forge",
		"text": "Aurel Crown path, Oath, 20 research, needs any two ordinary nodes. Swearing it leads to Living Iron and closes the Oath of the Dawn and the Celestial Host for the rest of the game. Its economy rule, Deep Mines, starts at once: every hills province you own earns 4 more gold.",
	},
	"node_crown_living_iron": {
		"title": "Living Iron",
		"text": "Aurel Crown transformation, 30 research, needs the Oath of the Forge. Knights become Iron Knights: 4 more defense (9 to 13) and a price 1 gold higher (20 to 21); Charge stays. The Iron Colossus joins the roster: 28 hit points, attack 15, defense 9, morale 12, 29 gold, trait Iron Hide. The Forges: at the end of every turn each of your wounded units and commanders in a province with a fort that you own heals to full. Opens Forge Tithe for sacrifice and forswears King's Roads.",
	},
	"node_beasts_boar_hide": {
		"title": "Boar Hide",
		"text": "Thornmane Clans path, tier I, 10 research, no prerequisite. Tuskers have 3 more maximum hit points (14 to 17). The Tuskers already on the map gain 3 hit points at once, and recruits arrive at the new maximum.",
	},
	"node_beasts_raiding": {
		"title": "Raiding Parties",
		"text": "Thornmane Clans path, tier I, 10 research, no prerequisite. When your armies capture a province (not by Sworn Vassals), you take gold equal to twice its base income, once.",
	},
	"node_beasts_bone_fangs": {
		"title": "Bone Fangs",
		"text": "Thornmane Clans path, tier II, 15 research, needs Boar Hide. Fangthrowers have 2 more attack (11 to 13), one whole damage step.",
	},
	"node_beasts_forest_stride": {
		"title": "Forest Stride",
		"text": "Thornmane Clans path, tier II, 15 research, needs Raiding Parties. Your armies can make a road move from a province through a forest you owned at the start of the turn into another forest next to it, two provinces in one turn. Like a King's Roads move, it never fights on a border and never stops halfway.",
	},
	"node_beasts_oath_grove": {
		"title": "Oath of the Grove",
		"text": "Thornmane Clans path, Oath, 20 research, needs any two ordinary nodes. Swearing it leads to the Thorn Wild and closes the Oath of Blood and the Blood Pact for the rest of the game. Its economy rule, Bounty of the Wild, starts at once: every forest province you own earns 2 more gold.",
	},
	"node_beasts_thorn_wild": {
		"title": "Thorn Wild",
		"text": "Thornmane Clans transformation, 30 research, needs the Oath of the Grove. Fangthrowers become Thornthrowers: 3 more defense (5 to 8); Skirmish stays. Briarwardens join the roster: 26 hit points, attack 11, defense 9, morale 10, 21 gold, trait Rooted. The Wild Spreads: at the end of every turn one province you own, next to one of your forests, turns to forest for good. Opens Deep Roots for sacrifice and forswears Blood Frenzy.",
	},
	"node_beasts_oath_blood": {
		"title": "Oath of Blood",
		"text": "Thornmane Clans path, Oath, 20 research, needs any two ordinary nodes. Swearing it leads to the Blood Pact and closes the Oath of the Grove and the Thorn Wild for the rest of the game. Its economy rule, Blood Levy, starts at once: your regular recruits cost a fifth less and arrive missing a fifth of their hit points, never below 1.",
	},
	"node_beasts_blood_pact": {
		"title": "Blood Pact",
		"text": "Thornmane Clans transformation, 30 research, needs the Oath of Blood. Tuskers become Bloodtuskers: 2 more attack (11 to 13) and 4 fewer maximum hit points (14 to 10); Berserk stays. Bloodsworn join the roster: 16 hit points, attack 13, defense 5, morale 9, 16 gold, trait Lifedrinker. Dread Lands: in a province battle in a province you owned at the start of the turn, every enemy side has 1 less morale, not on top of the Great Thornmane's Dread. Opens Red Harvest for sacrifice and forswears Feast of Victory.",
	},
	"tithe_of_light": {
		"title": "Tithe of Light",
		"text": "The economy rule of the Oath of the Dawn. In the income phase your capital earns 1 more gold for every province you own, the capital included: 7 more with 7 provinces. It counts the provinces you own after the turn's captures, and it shows in your capital's income and in your gold.",
	},
	"deep_mines": {
		"title": "Deep Mines",
		"text": "The economy rule of the Oath of the Forge. In the income phase every hills province you own earns 4 more gold. It shows in each province's income and in your gold.",
	},
	"bounty_of_the_wild": {
		"title": "Bounty of the Wild",
		"text": "The economy rule of the Oath of the Grove. In the income phase every forest province you own earns 2 more gold. It shows in each province's income and in your gold.",
	},
	# --- M4-2 (#67): transformations on the map. The rules PathData names, and the mandates a transformation
	# opens (data/mandates.gd PATH_MANDATES). Numbers match PathData and MandateData; tests/test_transformations.gd
	# checks them.
	"blood_levy": {
		"title": "Blood Levy",
		"text": "The economy rule of the Oath of Blood. Every regular recruit of yours costs a fifth less: a fifth of its base price, rounded down, comes off, as its own part next to Muster Grounds (Tuskers 9 gold instead of 11, 7 with Muster Grounds too). It arrives missing a fifth of its maximum hit points, rounded down, never below 1 (Tuskers 12 of 14), so Berserk and Blood Frenzy are on from its first battle. Recruits made with the Ninth Fang arrive wounded too. Commanders cost and arrive as usual. Every price and the recruit forecast show it.",
	},
	"raiding_parties": {
		"title": "Raiding Parties",
		"text": "A Thornmane Clans path node. In the capture phase, when your armies capture a province, neutral or enemy, you take gold equal to twice its base income, once, at once: 18 gold for a province earning 9. Provinces that join you by Sworn Vassals give nothing. The gold comes before recruitment, so you can spend it that same turn. The move forecast says how much a capture would bring, and the turn report names each raid.",
	},
	"forest_stride": {
		"title": "Forest Stride",
		"text": "A Thornmane Clans path node. A move order can go two provinces in one turn, from A through B to C, when B and C are both forest, B is next to A, C is next to B and you owned B at the start of the turn. C can belong to anyone. From then on it is a road move like King's Roads: it never stops in B, never fights a border battle, and in C it arrives like any other army, so an enemy army there fights you there. Select an army to see the forests it can reach this way; the forecast names the forest it goes through. The Thorn Wild grows new forests, and with them new lanes.",
	},
	"hallowed_land": {
		"title": "Hallowed Land",
		"text": "The province rule of the Celestial Host. At the end of every turn, in the research phase, each of your wounded units and commanders in a province you own heals 3 hit points, up to its maximum (6 with Hymn of Dawn), whether its army marched, fought or rested, and on top of what rest mends. Rulers heal on their own and are skipped. An army that will heal shows it in its tooltip, if it ends the turn there and you still hold the province; the turn report says who healed where. Not where a rival's curse lies.",
	},
	"the_forges": {
		"title": "The Forges",
		"text": "The province rule of Living Iron. At the end of every turn, in the research phase, each of your wounded units and commanders in a province with a fort that you own heals to full in one turn, even after a march or a battle, where rest alone takes several. The forts are Crownkeep, Stonegate, Blackwood and Fangridge. Rulers heal on their own and are skipped. An army that will heal shows it in its tooltip, if it ends the turn there and you still hold the fort. Not where a rival's curse lies; a fort Bastion raised counts like any other.",
	},
	"wild_spreads": {
		"title": "The Wild Spreads",
		"text": "The province rule of the Thorn Wild. At the end of every turn, in the research phase, one province you own turns to forest for good, even if you lose it later: among your provinces that are not forest, not a capital and next to a forest you own, the one with the highest base income, ties going to the one first in alphabetical order. With Deep Roots two grow, one after the other, so the second may grow from the first. If none qualifies, nothing grows. Its income stays the same, but whoever holds it now defends with the forest's +2 defense, Knights charge there for +3 instead of +4, Bounty of the Wild pays for it and Forest Stride can use it. The map marks the province that will grow this turn.",
	},
	"dread_lands": {
		"title": "Dread Lands",
		"text": "The province rule of the Blood Pact. In a province battle in a province you owned at the start of the turn, every enemy side has 1 less morale for the whole battle. It doesn't add to the Great Thornmane's Dread: while he stands in the battle, his Dread takes the morale and Dread Lands takes no more; if he falls, Dread Lands takes its 1 again. Not in border battles.",
	},
	"mandate_hymn_of_dawn": {
		"title": "Hymn of Dawn",
		"text": "Aurel Crown mandate, 3 power, opened by the Celestial Host: it can be bought only by a sacrifice (4 power) once the Crown has become the Celestial Host, never before the game. Hallowed Land heals 6 hit points a turn instead of 3.",
	},
	"mandate_forge_tithe": {
		"title": "Forge Tithe",
		"text": "Aurel Crown mandate, 3 power, opened by Living Iron: it can be bought only by a sacrifice (4 power) once the Crown has become Living Iron, never before the game. Every province with a fort you own earns +4 gold per turn: Crownkeep, Stonegate, Blackwood and Fangridge have forts. In a game with forts and sieges, only keeps and citadels pay, and not while a siege cuts them off.",
	},
	"mandate_deep_roots": {
		"title": "Deep Roots",
		"text": "Thornmane Clans mandate, 3 power, opened by the Thorn Wild: it can be bought only by a sacrifice (4 power) once the Clans have become the Thorn Wild, never before the game. The Wild Spreads grows two provinces each turn instead of one, the second picked after the first has grown.",
	},
	"mandate_red_harvest": {
		"title": "Red Harvest",
		"text": "Thornmane Clans mandate, 3 power, opened by the Blood Pact: it can be bought only by a sacrifice (4 power) once the Clans have become the Blood Pact, never before the game. After each battle you win, you gain 1 gold for every enemy fighter lost in it, fallen or destroyed with its army.",
	},
	# --- M5-5 (#116): magic (design/M5_MAGIC_FOG.md §3-§8, §11.4). Only a game with magic uses these rules. The numbers
	# match data/magic.gd (MagicData) and the Tithe of Blood row of data/mandates.gd; tests/test_magic_rules.gd checks
	# them. Plain text: tooltips quote them.
	"magic": {
		"title": "Magic",
		"text": "In a game with magic (which needs paths and rulers), each faction learns two schools of magic by research: the Aurel Crown the Sun and Law, the Thornmane Clans the Wild and Blood. Each school has a battle spell, a ritual, a mastery node and a greater working. Mages cast battle spells by themselves in every round of a battle, from your spellbook, and never roll dice. Rituals are orders: a caster, a ritual and a target, paid in gold. Your Oath opens one greater working, and your transformation makes your casters better in its school.",
	},
	"school_sun": {
		"title": "School of the Sun",
		"text": "An Aurel Crown school: light that smites and heals. Its battle spell is Sunlance, its ritual Dawn Blessing, its greater working Sunburst, which only the Oath of the Dawn opens. The Celestial Host adds +1 mastery in the Sun. Each point of mastery adds 1 damage to Sunlance and 4 hit points a turn to Dawn Blessing.",
	},
	"school_law": {
		"title": "School of Law",
		"text": "An Aurel Crown school: shields for armies on the march, wards against magic, and stone. Its battle spell is Shield of Law, its ritual Sanctum Ward, its greater working Bastion, which only the Oath of the Forge opens. Living Iron adds +1 mastery in Law. Each point of mastery has Shield of Law cover 1 more unit and Sanctum Ward last 1 more turn.",
	},
	"school_wild": {
		"title": "School of the Wild",
		"text": "A Thornmane Clans school: thorn, beast and forest. Its battle spell is Briar Snare, its ritual Call the Pack, its greater working Wake the Greenwrath, which only the Oath of the Grove opens. The Thorn Wild adds +1 mastery in the Wild. Each point of mastery has Briar Snare cover 1 more unit and lets Call the Pack call 1 more wolf.",
	},
	"school_blood": {
		"title": "School of Blood",
		"text": "A Thornmane Clans school: the price paid in life. Its battle spell is Bloodbolt, its ritual Bloodrot, its greater working Blood Moon, which only the Oath of Blood opens. The Blood Pact adds +1 mastery in Blood. Each point of mastery adds 1 damage to Bloodbolt and 4 hit points a turn to Bloodrot.",
	},
	"arcana": {
		"title": "Arcana",
		"text": "Your faction's magic research, the Magic tab of the research panel: two schools of four nodes each, paid from the same research pool as your path, one target at a time. In each school the battle spell (tier I, 10 research) comes first, then the ritual (tier II, 15), then the mastery node (20) and the greater working (tier III, 25), which also needs the school's own Oath, so swearing the other Oath closes it. A whole school is 70 research; everything a faction can learn is 115. Nothing in the arcana closes anything else. Researching a spell before your Oath and transformation delays them: each card says by about how many turns (its ETA now and with the spell first), from the same research forecast the path uses.",
	},
	"caster": {
		"title": "Caster",
		"text": "A caster is any mage, or any ruler that can cast rituals, which is every ruler but King Corvane. In battle only mages and the Ever-Regent cast. A mage casts rituals of both your schools and Far Sight; a ruler casts its own schools' rituals and Far Sight. Each caster has a mastery in each school it casts.",
	},
	"mage": {
		"title": "Mages",
		"text": "Each faction has one mage: the Crown's Sunstone Adepts (10 hit points, attack 7, defense 5, morale 9, 15 gold) and the Clans' Thornmane Shamans (10 hit points, attack 7, defense 4, morale 8, 14 gold). In a game with magic they are on your roster from turn 1, but you can recruit them only once your faction knows a spell; the Ever-Regent's own Sunlance doesn't count. They are regular units, so mandates apply to them, and they have the trait Mage.",
	},
	"trait_mage": {
		"title": "Mage (trait)",
		"text": "Casts a spell from your spellbook every round instead of attacking, and attacks only when no spell is useful. Fights from the second rank: safe while your front rank is at least as big. Fangthrowers and Seraphs can always reach it. Mages count as second-rank fighters, so an army with more mages and crossbowmen than front-rank fighters has its second rank exposed.",
	},
	"mastery": {
		"title": "Mastery",
		"text": "A caster's skill in one school, shown as a bonus. A mage starts at +0; a ruler at its ability rank - 1 in its own schools. Your transformation adds +1 in its aligned school, and the school's mastery node +1 for every caster. Mastery is at most +3. Each point adds to exactly two things, one in battle and one on the map: Sunlance and Bloodbolt deal 1 more damage, Shield of Law and Briar Snare cover 1 more unit, Dawn Blessing and Bloodrot move 4 more hit points a turn, Sanctum Ward lasts 1 more turn, and Call the Pack can call 1 more wolf. Nothing else scales.",
	},
	"spellbook": {
		"title": "Battle spellbook",
		"text": "Your battle doctrine: every battle spell of your schools, in the order your casters try them, each on or off. Each round every caster casts the first useful spell in the spellbook that nobody on its side has cast yet that round; when every useful spell has been cast once, the next caster starts again from the top, and a caster with nothing useful attacks. You set it with a spellbook order, at most one a turn; it applies in the orders phase, so this turn's battles use it, and it stays until you change it. The defaults: Sunburst, Sunlance, Shield of Law for the Crown; Briar Snare, Bloodbolt for the Clans.",
	},
	"greater_working": {
		"title": "Greater workings",
		"text": "The tier III node of each school: Sunburst, Bastion, Wake the Greenwrath and Blood Moon. Each costs 25 research and needs its school's ritual and its school's own Oath, so a faction can learn only one of its two, and swearing the other Oath closes it for the rest of the game. Mastery never scales a greater working.",
	},
	"spell_kind_bolt": {
		"title": "Bolts",
		"text": "A bolt is a battle spell that deals sure damage to one enemy it can reach, picked by the spell's rule, at the end of the round. It never rolls, and it ignores defense, Iron Hide and Rooted. A ruler's spell resistance lowers it. Bolts never overkill: a target already going to die from damage aimed at it this round is skipped. Sunlance and Bloodbolt are bolts.",
	},
	"spell_kind_hex": {
		"title": "Hexes",
		"text": "A hex is a battle spell that gives enemy units a part for the round it is cast in: up to a number of units of one type, or every fighter in a rank. A unit takes a given hex at most once a round. Briar Snare and Sunburst are hexes.",
	},
	"spell_kind_shield": {
		"title": "Spell shields",
		"text": "A shield is a battle spell that gives your own units a part for the round it is cast in, up to a number of units of one type. A unit takes a given shield at most once a round. Shield of Law is a shield.",
	},
	"spell_kind_heals_back": {
		"title": "Healing back",
		"text": "Standing fighters heal back a share of the damage their attacks dealt, at the end of the round. Lifedrinker and the Blood Moon heal back; a fighter with both heals the larger share, not both.",
	},
	"ritual": {
		"title": "Rituals",
		"text": "A ritual is magic cast on the map with a cast order: a caster, a ritual and a target. Rituals cost gold, are cast from where the caster's army starts the turn, and resolve in the rituals phase, before movement, wards first. Each lasts through a turn its card names, written through turn N. The Crown's are Dawn Blessing, Sanctum Ward and Bastion; the Clans' Call the Pack, Wake the Greenwrath, Bloodrot and Blood Moon; every faction with a caster knows Far Sight.",
	},
	"cast_order": {
		"title": "Cast orders",
		"text": "A cast order names a ritual, the army whose caster casts it and a target. It is legal when the game has magic, your faction knows the ritual, the army is yours and holds a caster for it, the target is in range and fits the ritual, and you can pay: within the gold your queued recruits and other rituals leave, or in blood under Tithe of Blood. One cast order per army and each ritual once per turn. Casting holds the army: a move for it is removed, whenever it was given.",
	},
	"pinned": {
		"title": "Casting holds an army",
		"text": "An army whose caster casts a ritual holds that turn, in the province it starts in. Queuing the cast removes any move you gave that army, and a move can't be given to it while the cast stands: the order list says which move was removed and why. A field ruler chooses between marching and casting.",
	},
	"turned_aside": {
		"title": "Turned aside",
		"text": "A ritual aimed at a province a rival has warded, counting wards cast earlier in the same rituals phase, is turned aside: nothing happens, and you pay half its price, rounded down, because the power is spent. A ritual that fails for any other reason costs nothing.",
	},
	"enchantment": {
		"title": "Enchantments",
		"text": "A ritual that lasts leaves an enchantment: a blessing on armies, a ward or a curse on a province, the Blood Moon over every battle, or Far Sight on a province. Each lasts through the turn its card names and ends in that turn's enchantments phase. The same ritual on the same target restarts it, paid again; it never stacks. On the map a badge on the province, like \"Bloodrot · through turn 9\", shows each ward, curse and Far Sight with the last turn it lasts; hover it for the effect, whose it is and when it ends. A blessing is shown on its armies' panel, and the Blood Moon on the Magic chip in the top bar.",
	},
	"blessing": {
		"title": "Blessings",
		"text": "Dawn Blessing blesses the armies of yours standing in its province as it resolves, and the blessing goes with them wherever they march. A side gets +1 morale for a whole battle when at least half its fighters are blessed at the start, and each blessed army heals its budget of hit points in the enchantments phase. A destroyed army loses it. The blessing stays with its army, fighter by fighter: fighters that leave a blessed army (a split) lose it, and fighters that join one later, by a muster, as a commander or as a recruit, are outside it, so it neither heals them nor counts them for morale. The army card says how many it covers, like \"6 of 8 fighters; 2 joined after it was cast\". Casting Dawn Blessing again over the same armies restarts it and covers everyone in them.",
	},
	"ward": {
		"title": "Wards",
		"text": "Sanctum Ward protects a province of yours: rival rituals aimed at it are turned aside, a rival curse already there ends after biting once more, and battles there are outside the Blood Moon. A ward protects only its caster's faction, so it stops protecting a province that changes hands. It gives no battle bonus.",
	},
	"curse": {
		"title": "Curses",
		"text": "Bloodrot curses a province: fighters there not of the caster's faction can't heal (no Mending Light, ruler healing, Hallowed Land, the Forges, Dawn Blessing, Feast of Victory, Lifedrinker or the Blood Moon), and in the enchantments phase it takes its budget of hit points from them, one at a time from the fighter with the most left, never below 1. Only fighters still there at the end of a turn are hit. A ward ends it after one more bite.",
	},
	"summoned": {
		"title": "Summoned creatures",
		"text": "Creatures a ritual summons: Thornwolves (Call the Pack) and the Greenwrath (Wake the Greenwrath). They form a new army of their own in the caster's province, which holds the turn it arrives. They are never recruited and never on a roster, and mandates, path parts and Blood Levy leave them alone. Thornwolves fade at the end of the turn their card names; the Greenwrath stays until it falls. One pack and one Greenwrath at a time.",
	},
	"spell_resistance": {
		"title": "Spell resistance",
		"text": "A ruler shrugs off part of every bolt: each bolt on a ruler deals its ability rank divided by 2, rounded down, less damage, never below 1. Rank 1 resists nothing, ranks 2 and 3 resist 1, rank 4 resists 2. Bolts reach rulers and commanders only when nothing else is in reach. Hexes are not bolts.",
	},
	"bleed": {
		"title": "Bleeding",
		"text": "Bloodbolt costs its caster 2 hit points, landing with the round's wounds: never below 1, and it turns on the caster's Blood Frenzy. It doesn't count as lost for the morale check, which counts only hit points lost to the enemy, and if the caster still stands when the battle ends, the bled hit points come back.",
	},
	"phase_rituals": {
		"title": "Rituals phase",
		"text": "In a game with magic, cast orders resolve after the orders phase and before movement, in a fixed order of kinds: wards, curses, blessings, summons, raisings, the global ritual, sight; within a kind by faction, then in the order each player gave them. Each ritual is turned aside, fails (and costs nothing), or is paid and takes effect.",
	},
	"phase_enchantments": {
		"title": "Enchantments phase",
		"text": "In a game with magic, the last phase of the turn: province by province, blessings heal their armies, curses bite, then every enchantment that lasted through this turn ends, and summoned creatures whose time is up fade.",
	},
	"research_sold": {
		"title": "Research sold",
		"text": "In a game with magic, once nothing is left to research (every node of your path and your arcana is researched or closed), your research becomes gold in the research phase: 2 research for 1 gold, rounded down, with the spare point carried to the next turn. The turn report says how much you sold.",
	},
	"spell_sunlance": {
		"title": "Sunlance",
		"text": "Sun battle spell, tier I, 10 research. A bolt: 4 sure damage to the enemy unit or creature it can reach with the highest maximum hit points, the most hurt of those first, focused until it falls. Rulers and commanders only when nothing else is in reach. +1 damage per point of Sun mastery. The Ever-Regent knows it from turn 1.",
	},
	"spell_shield_of_law": {
		"title": "Shield of Law",
		"text": "Law battle spell, tier I, 10 research. A shield: +4 defense this round for up to 6 of your front-rank units of one type, the most numerous with units not yet shielded, that have no terrain or fort bonus. A field spell: it does nothing for defenders in a fort, forest or hills, and helps when you attack and on open plains. +1 unit per point of Law mastery.",
	},
	"spell_sunburst": {
		"title": "Sunburst",
		"text": "The Sun's greater working, tier III, 25 research, opened only by the Oath of the Dawn. A hex on a whole rank: in round 1 only, once per side per battle, every enemy fighter in the front rank, rulers included, has -2 attack that round.",
	},
	"spell_briar_snare": {
		"title": "Briar Snare",
		"text": "Wild battle spell, tier I, 10 research. A hex: -2 attack this round for up to 6 enemy front-rank units of one type, 8 in a forest province battle: the most numerous type with units not yet snared, first standing in line. +1 unit per point of Wild mastery.",
	},
	"spell_bloodbolt": {
		"title": "Bloodbolt",
		"text": "Blood battle spell, tier I, 10 research. A bolt: 5 sure damage to the enemy unit or creature it can reach with the fewest hit points left that isn't already going to die this round. Rulers and commanders only when nothing else is in reach. The caster bleeds 2 hit points and needs 3 or more to cast it. +1 damage per point of Blood mastery.",
	},
	"spell_dawn_blessing": {
		"title": "Dawn Blessing",
		"text": "Sun ritual, tier II, 15 research, 12 gold. Cast on a province you own within 2 where an army of yours stands, through turn T + 2: every army of yours standing there is blessed, wherever it then goes. A side gets +1 morale in a battle when at least half its fighters are blessed, and each blessed army heals 12 hit points in each enchantments phase, one at a time to its most wounded fighter. +4 hit points per point of Sun mastery.",
	},
	"spell_sanctum_ward": {
		"title": "Sanctum Ward",
		"text": "Law ritual, tier II, 15 research, 8 gold. Cast on a province you own within 2, through turn T + 1, one more turn per point of Law mastery: rival rituals aimed at it are turned aside, a rival curse there ends after biting once more, and battles there are outside the Blood Moon.",
	},
	"spell_bastion": {
		"title": "Bastion",
		"text": "Law's greater working, tier III, 25 research, 30 gold, opened only by the Oath of the Forge. Raises a fort for good in a province you own within 1 that has none. At most 2 Bastion forts per faction, ever, whether or not they are later lost; a captured Bastion fort serves its new owner.",
	},
	"spell_call_the_pack": {
		"title": "Call the Pack",
		"text": "Wild ritual, tier II, 15 research, 5 gold a wolf. Calls 3 Thornwolves, up to 3 plus your Wild mastery, as a new army of their own at the caster's province, which holds that turn. They fade at the end of turn T + 4. A new pack can be called only once the last has faded or fallen.",
	},
	"spell_wake_the_greenwrath": {
		"title": "Wake the Greenwrath",
		"text": "The Wild's greater working, tier III, 25 research, 30 gold, opened only by the Oath of the Grove. Wakes the Greenwrath as a new army of its own at the caster's province, which must be forest. It stays until it falls. One at a time.",
	},
	"spell_bloodrot": {
		"title": "Bloodrot",
		"text": "Blood ritual, tier II, 15 research, 15 gold. Curses a province not yours within 2 through turn T + 2: fighters there not of your faction can't heal, and in each enchantments phase it takes 12 hit points from them, one at a time from the fighter with the most left, never below 1. It first bites after this turn's battles. +4 hit points per point of Blood mastery.",
	},
	"spell_blood_moon": {
		"title": "Blood Moon",
		"text": "Blood's greater working, tier III, 25 research, 26 gold, opened only by the Oath of Blood. Through turn T + 2, in every battle, each of your standing fighters heals back a fifth of the damage its attacks dealt that round, rounded down, never above its maximum - 1. Spell damage isn't healed back, and battles in a rival's warded province are outside the moon. Only one global ritual can be up at a time.",
	},
	"spell_far_sight": {
		"title": "Far Sight",
		"text": "Common ritual, 6 gold, known by every faction with a caster without research. Cast on any province within 3: you see it in clear sight at the start of your next 2 turns. On a rival's capital you also get a reading: that rival's gold, mandates, kept power, research pool, nodes, spells and spellbook, but not its research target. A rival caster there blocks the reading, not the sight. Without fog of war it has nothing to show.",
	},
	"node_sun_mastery": {
		"title": "Sun Mastery",
		"text": "Sun mastery node, 20 research, after Dawn Blessing. +1 mastery in the Sun for every caster of yours: Sunlance deals 1 more damage and Dawn Blessing heals 4 more hit points a turn. Mastery is at most +3.",
	},
	"node_law_mastery": {
		"title": "Law Mastery",
		"text": "Law mastery node, 20 research, after Sanctum Ward. +1 mastery in Law for every caster of yours: Shield of Law covers 1 more unit and Sanctum Ward lasts 1 more turn. Mastery is at most +3.",
	},
	"node_wild_mastery": {
		"title": "Wild Mastery",
		"text": "Wild mastery node, 20 research, after Call the Pack. +1 mastery in the Wild for every caster of yours: Briar Snare covers 1 more unit and the pack can be 1 wolf bigger. Mastery is at most +3.",
	},
	"node_blood_mastery": {
		"title": "Blood Mastery",
		"text": "Blood mastery node, 20 research, after Bloodrot. +1 mastery in Blood for every caster of yours: Bloodbolt deals 1 more damage and Bloodrot takes 4 more hit points a turn. Mastery is at most +3.",
	},
	"unit_thornwolves": {
		"title": "Thornwolves",
		"text": "Summoned by Call the Pack: 9 hit points, attack 11, defense 4, morale 8, Skirmish, and scouts. Never recruited; mandates, path parts and Blood Levy leave them alone. They fade at the end of the turn their card names, and a wiped pack can be called again the next turn, so they are disposable forward fighters at 5 gold each.",
	},
	"unit_greenwrath": {
		"title": "Greenwrath",
		"text": "Woken by Wake the Greenwrath in a forest: 40 hit points, attack 15, defense 9, morale 14, Rooted. One fighter for every rule, drawn twice as big. Never recruited; mandates and path parts leave it alone. It stays until it falls, and only one can be awake at a time.",
	},
	"mandate_tithe_of_blood": {
		"title": "Tithe of Blood",
		"text": "Thornmane Clans mandate of magic, 3 power (4 by sacrifice), only in a game with magic. Rituals your Shamans cast can be paid in hit points instead of gold: 1 hit point a gold, from the regular units in the Shamans' own army, one soldier at a time: the one with the most hit points gives until it is at 1, then the next. Rituals your ruler casts always cost gold, because a ruler stands alone. If the army can't give it all, the ritual can't be paid in blood. Can't be held with Feast of Victory: blood given is not taken back.",
	},
	# --- M5-8 (#119): magic on screen. The terms the Magic tab, the cast dialog, the army panel and the chip use.
	"field_spell": {
		"title": "Field spells",
		"text": "Shield of Law is a field spell: it never covers a unit that already has a terrain or fort bonus, so it can't stack with walls, woods or hills. It does nothing for defenders in a fort, forest or hills, and never helps a stack hold its capital; it helps the army that attacks, and armies on open plains. Its +4 defense makes every hit on a covered unit both less likely and a step weaker for that round; the card says what that is worth against the rival's hardest hitter.",
	},
	"spellbook_preview": {
		"title": "What your casters will cast",
		"text": "Under the battle spellbook the Magic tab lists each of your armies that holds a caster and what its casters will cast in round 1, read from the real cast step: the same spreading rule, spellbook and mastery the battle uses, against a typical force (8 each of the first three unit types of your rival) so every spell has something to target. It shows the army fighting in the open and, where the ground gives a defender a bonus (a fort, a forest or hills), defending. A spell the cast step skips says why: Shield of Law skips units that already have the ground's bonus. Spells never roll, so the real battle casts the same spells at the enemy it meets; the move forecast does this against the armies you can see.",
	},
	# --- fog of war (M5-1, #112; design/M5_MAGIC_FOG.md §2, §11.4): only a game with fog of war uses these rules. The
	# ranges and the rounding come from FogData, so a retuned number shows up here by itself. Plain text: tooltips quote them.
	"fog_of_war": {
		"title": "Fog of war",
		"text": "In a game with fog of war, the world is dark beyond your borders. Every province is in clear sight, glimpsed or out of sight for you. In clear sight you see exactly what is there; glimpsed, you see rival armies roughly (\"about 20 fighters\"); out of sight, you see only what you saw there last. Fog changes only what each player is shown, never the rules: battles, moves and captures resolve exactly as they would without it. Province owners, terrain, forts and capitals stay public, and so do each rival's ruler, its death and its successor, Oaths and transformations. Armies, gold, recruits, research, mandates and kept power are hidden until you see them, fight them or learn of them. In hotseat, each player sees only their own view.",
	},
	"sight": {
		"title": "Sight",
		"text": "How far you see. A province you own sees %d province around it," % FogData.SIGHT.owned
			+ " and an army of yours %d." % FogData.SIGHT.army
			+ " A fort you own sees %d provinces around it," % FogData.SIGHT.fort
			+ " and so does an army holding a commander, your ruler or a scout (%d)." % FogData.SIGHT.scout
			+ " Distances count steps along the roads. Where you own the province or have an army, it is in clear sight; within range of one of your sources, it is glimpsed; anywhere else, it is out of sight. Sight is worked out at the start of each turn, and the hover on a province says what sees it. Sight never turns a glimpse into clear sight: exact numbers of a rival's armies come only from fighting them.",
	},
	"vision_clear": {
		"title": "In clear sight",
		"text": "A province you own or have an army in. You see exactly what stands there: every rival fighter with its hit points, its commanders and its ruler. Rival armies are shown pooled per faction, so you see what they have there, not how it is split into armies. On the board the ground is untouched.",
	},
	"vision_glimpsed": {
		"title": "Glimpsed",
		"text": "A province within range of your land, forts or armies, but not one you own or stand in. You see rival armies there roughly: the number of fighters rounded (see Estimates), shared out over their unit types, their commanders and ruler exactly, but not their wounds or how many armies they are. Forecasts assume the shown numbers, and also the top of the range. On the board the land is a step darker, with a thin mist drifting over it.",
	},
	"vision_out_of_sight": {
		"title": "Out of sight",
		"text": "A province none of your land, forts or armies can see. You see the province's owner, terrain and fort, which are public, but not the armies in it: the map shows what you saw there last, if anything (see Last seen). A forecast against a province out of sight gives no odds: any army there will be a surprise. On the board the land is two steps darker, washed toward sepia and ruled with fine hatch lines, like an old map.",
	},
	"estimates": {
		"title": "Estimates",
		"text": "How a glimpse counts fighters. The total of a rival's units in a province is rounded: 1 or 2 shows as %s (2-3 on its plate when a commander leads them);" % FogData.FEW_TEXT
			+ " from 3 to 49 to the nearest %d" % FogData.STEP_SMALL + " (at least %d);" % FogData.STEP_SMALL
			+ " from 50 to the nearest %d." % FogData.STEP_LARGE
			+ " So about 5 means 3 to 7, about 15 means 13 to 17, about 50 means 48 to 54 and about 60 means 55 to 64. The rounded total is then shared out over the unit types present by their true numbers, each getting at least 1, so many small groups can't hide fighters. Commanders and the ruler are shown exactly. The hover shows the range and what the last turn showed, so a number crossing a band doesn't read as new recruits.",
	},
	"last_seen": {
		"title": "Last seen",
		"text": "What you remember of a province out of sight: the last rival armies you saw there and the turn you saw them, drawn as grey ghosts that fade as they age. An army seen marching away is remembered where it was heading. After a battle, the enemy's survivors are remembered exactly. A rival ruler is remembered once, where you saw it last, until its death is heralded. A province you have never seen says so, and the board shows it as flat dark parchment with no terrain drawn on it. Forecasts against a remembered army say \"if it is still there\". Memory is never saved: it is rebuilt from the game itself when a save loads.",
	},
	"scouts": {
		"title": "Scouts",
		"text": "Unit types that see %d provinces instead of 1:" % FogData.SIGHT.scout
			+ " Knights, Fangthrowers and Seraphs (Iron Knights and Thornthrowers too). An army with a scout, a commander or a ruler sees that far.",
	},
	"intel": {
		"title": "What you know",
		"text": "Under fog of war, a rival's mandates, path and kept power are private. You learn a mandate or a path node when something you are shown names it: a battle you fought lists the mandates and path parts that worked in it, and a turn report line can name one (a province joining by Sworn Vassals). Oaths and transformations are heralded to everyone. A rival's kept power is learned whenever you see or fight its ruler, and at its death and succession; until then it is assumed to be 10 minus the cost of the mandates you know, the most it could be. What you learn stays learned, and panels say they may have more.",
	},
	"public_facts": {
		"title": "Public facts",
		"text": "What everyone sees, fog or not: province owners, terrain, forts (with their levels and walls), capitals, every faction's roster, each ruler with its death, successor and the successor's kept power, Oaths and transformations. The map's colours always tell the truth. Everything a player can order depends only on public facts and their own state, so a legal order is never refused because of something hidden.",
	},
	"view_odds": {
		"title": "Odds against what you can see",
		"text": "Under fog of war, a battle forecast is worked out against what you can see: the shown numbers of a glimpsed army at full health, the mandates and spells you know, and the kept power you know or assume. Its odds are at the shown numbers. When the most they could have (the top of the range you glimpsed) would change the verdict, it says so in plain words: \"if they have as many as 20: likely loss · won 3 of 24 test battles\". Its guesses are listed on hover. They may have more you haven't seen. A rival's mages with no spell you know of are assumed to cast the first spell of their first school (Sunlance for the Crown, Briar Snare for the Clans), and the forecast says so. Against a province out of sight it gives no odds. After a battle, the report says what you didn't see.",
	},
	# --- UX-7 (#217; design/UX_WAR_TABLE.md §4): the map lenses, the codex page "Map lenses" and one entry per lens. They show what the
	# game already has (ui/map_lens.gd) and change no rule. Making's count is its first version (Alex 10-10). Plain text: tooltips quote them.
	"map_lenses": {
		"title": "Map lenses",
		"text": "Six optional map views, each with its own colours and feel, for when you want every number on the board at once: Owner lens, Income lens, Threat lens, Magic lens, Making lens and Sight lens. Press 1 to 6 to turn one on, and the same key again, Esc or ` to turn it off, or pick one from the Lenses button in the row under your realm's name. One lens is on at a time, and every game starts with none. With a lens on, every province's plate shows the lens's value (hover it for where it comes from), and a legend card at the bottom left says what the lens asks, its scale and its totals. Every scale runs from dark to light, never by colour alone. Fog of war still shows under every lens, and a lens shows only what you can see. The lenses change nothing in the rules. On the 2D map each lens is a flat colour and the plate values; the glows, the hatching and the rings are the 3D board's.",
	},
	"lens_owner": {
		"title": "Owner lens",
		"text": "Key 1. Who holds what? Every province washed in its owner's seat colour at full strength over muted land, with a thick border, and neutral land in slate. Each plate names the owner beside its emblem, so it reads without colour. The legend counts each side's provinces and the base income they pay. Owners are public: fog of war never hides them.",
	},
	"lens_income": {
		"title": "Income lens",
		"text": "Key 2. What is it worth? A warm glow from dark umber on poor land to bright gilt on rich land, and each plate shows the province's base income: what it pays its owner before mandates, paths and a siege's cut-off. The legend's totals are base income only, and say so. A rival's real income is never worked out here; your own is on each of your plates' gold.",
	},
	"lens_threat": {
		"title": "Threat lens",
		"text": "Key 3. What could hit me next turn? Red pencil hatching, denser where more rival strength stands in or next to a province: the attack and defense of every rival army you can see or remember there, the same size guide as an army's strength. It is an estimate from your sightings only. It looks one step out and roads may reach further; armies you can't see aren't counted; a remembered army counts as it was last seen, and the plate gives that turn. Where your own armies can also get to next turn, the edge pulses amber. The Free Holds never march, so their garrisons aren't counted.",
	},
	"lens_magic": {
		"title": "Magic lens",
		"text": "Key 4. Where is magic at work? An ink-violet glow and sigils on every province with an enchantment in play that you can see: wards, curses, blessings on the armies standing there, Far Sight and your own Bastion forts. The plates show them, and the legend names a ritual laid over the whole map, like the Blood Moon. It shows what is in play, not what could be cast: a ritual's reach is the cast dialog's.",
	},
	"lens_making": {
		"title": "Making lens",
		"text": "Key 5. How far has each faction made the land its own? Up to four marks on each province, filled in its owner's colour, over an owner glow that deepens with them. A province someone owns has 1 mark, one more after 3 turns held and another after 6 (turns held are kept in games with forts and sieges), and one more where the owner's path shapes the land: Hallowed Land and Dread Lands everywhere it holds, the Forges at a fort, the Wild Spreads in a forest. A faction's own capital has all four. Under fog of war a rival's path counts only once you know it. Making has no rules effect yet: what it will do comes later.",
	},
	"lens_sight": {
		"title": "Sight lens",
		"text": "Key 6. Why do I see what I see? Warm lantern rings on the land your sources see, brightest at the source: your provinces, your forts and your armies (a ruler, a commander or a scout sees further), each plate saying what it sees, and a target where your Far Sight looks. A dashed ring shows land your queued marches will bring into sight next turn. The legend lists the four looks of sight. Only in a game with fog of war. This lens is provisional: the veil on the land already shows sight, and the lens is here to explain it.",
	},
	# The battle of the turn (owner-approved polish, 2026-12-10): BattleOfTheTurn picks it, the report and the Chronicle open on it,
	# and every battle of the turn has a Watch marker on the map (WatchMarkers).
	"battle_of_the_turn": {
		"title": "Battle of the turn",
		"text": "Each turn's report opens on its most important battle, with a big Watch button that plays it back. Which one: a battle at your capital first, then one your ruler fought in, then your biggest battle by fighters. A battle you didn't fight counts only if you saw it, and then only when you fought none. With two alike, the one with more fighters, then the one the report lists first. Every other result stays listed below it. Every battle of the turn also has a Watch marker on the map where it was fought; click it to watch that battle. The markers stay until the next turn starts. On the last turn of a game, the ending is never given away before the turn has played out.",
	},
	"threat_watch": {
		"title": "Enemies on the way",
		"text": "At the start of your turn, a notice says when an enemy could be at your capital in two or three turns with enough to take it: \"The Clans can reach Crownkeep in 2 turns\", with about how many they are and your odds. It counts every army of that rival you can see on the way, one province a turn (a road can bring them sooner), five fighters or more, and fights them all against what holds your capital now, with its walls, in the same test battles as Battle odds. It comes once per rival, and again when they get nearer or grow by half; the Chronicle's Needs you keeps it until it is no longer true. They may march elsewhere: it says what they can do, not what they will. Armies hidden by fog are never counted, so scouts and forts on the way give you more warning. An army next to your capital is a danger this turn, and the war horn says so.",
	},
	"war_horn": {
		"title": "The war horn",
		"text": "A horn call at the start of your turn, with one line at the head of the danger notice: \"War horn: the Clans' army ≈38 can reach Crownkeep; yours there 20\". It sounds when an enemy army you can see is stronger than what you have at your capital or with your ruler's army and can reach it this turn (the same test battles as Battle odds say it is not a likely win for you), and when your capital is besieged, its walls come down, or it falls. It sounds once per threat, and again only if that threat grows or a new one comes. It knows only what you see: ≈ is a glimpse, so there may be more, and armies hidden by fog never sound it. Its volume is the Effects volume in Settings.",
	},
}


## The faction an entry belongs to (#285: "candlewake" for the preview faction's own rules), or "" for the game's shared rules.
static func entry_faction(id: String) -> String:
	return String(ENTRIES.get(id, {}).get("faction", ""))


## Whether entry `id` belongs in the codex of a game that seats `factions` (#285): a faction's own entries only where that
## faction plays, every shared entry always. A codex outside a game passes the factions a new game can seat.
static func shown_for(id: String, factions: Array) -> bool:
	if bool(ENTRIES.get(id, {}).get("harvest", false)) and shown_harvest.is_empty():
		return false  # 12-22: a harvest design's page, only where one is played
	if id == WaxRules.CODEX and WaxRules.codex_text(shown_harvest).is_empty():
		return false  # 12-31
	var fid := entry_faction(id)
	return fid.is_empty() or factions.has(fid)


static func entry(id: String) -> Dictionary:
	return ENTRIES.get(id, {})


## The factions of the game the screens show (seat order), for the entries that name places (the forts list): GameScreen sets it
## as it shows a game. Display only, never read by a rule; empty (the default, outside a game) reads as the Crown and the Clans,
## so every Crown–Clans text is what it always was.
static var shown_factions: Array = []
## The map of the game the screens show (MapRegistry id; "" the default, the Twin Isle): the forts list names that map's forts.
## GameScreen sets it with shown_factions. Display only.
static var shown_map: String = ""
## 12-22: the harvest design (DeadData id) of the game the screens show, "" for the game as it ships: its codex pages and Harvest's
## words follow it. GameScreen sets it with shown_factions. Display only.
static var shown_harvest: String = ""
## The upkeep rule of the game the screens show (UpkeepRules), a new game's outside one. Display only.
static var shown_upkeep: String = UpkeepRules.DEFAULT
## 12-30: how each people earns its living in the game on screen (GameState.livelihoods, "" the same for all). Display only.
static var shown_livelihoods: String = ""

## The entries' fixed list of the map's forts, as the Crown and the Clans name them. text_for names each capital as the game seated
## by `factions` calls it (the Long Vigil for the Candlewake's); tests/test_cw_gaps.gd checks it against MapData's forts.
const FORTS_PHRASE := "Crownkeep, Stonegate, Blackwood and Fangridge"


## The text of entry `id` as the shown game reads it: text_for with shown_factions.
## 12-22: whether the game the screens show plays with hired commanders (GameScreen sets it with shown_factions). Display only.
static var shown_officers: bool = false
## 12-30: whether that game plays the led march too (GameState.led_march). Display only.
static var shown_led_march: bool = false
## What a few entries say otherwise in such a game: [id, the sentence, what it reads instead].
const LED_MARCH_TEXT := [
	["move", "An army moves one province per turn, to a neighbor of the province it is in.", "An army moves one province per turn, to a neighbor of the province it is in, when a commander or your ruler leads it: units nobody leads hold where they stand (see Units march only when led)."],
	["move", "sends every other army standing with it (not your ruler).", "sends every other army standing with it that somebody leads."],
	["army", "each can move once per turn to a neighboring province, or hold where it is.", "each can move once per turn to a neighboring province when a commander or your ruler leads it, or hold where it is."],
	["hired_commanders", "An army without a commander moves and fights like any other; it only lacks what a leader gives.", "An army without a commander fights where it stands but can't march, unless your ruler stands with it and leads it (see Units march only when led)."],
	["ruler_army", "A ruler travels alone, as its own army: no units and no commander.", "A ruler is its own army, with no units and no commander in it, and leads one army standing with it: one march order takes both, unless you pick March alone on the ruler's card (see Units march only when led)."],
]


static func text(id: String) -> String:
	return text_for(id, shown_factions, shown_map)


const TITHED_CLANS_TEXT := [
	["one keeps all its power", "one keeps all or most of its power"],
	["the Great Thornmane, no mandates", "the Great Thornmane with Heavy Tithes, keeping 6"],
	["Iron Discipline and Drilled Ranks, keeping 5", "Iron Discipline, Drilled Ranks and Heavy Tithes, keeping 1"],
]


## 12-22 (docs/cloud-run-1222-pace.md): every phrase of the entries that quotes a number the pace sets (PaceData), as a format
## string and the numbers it takes: a research key, a fort level's recruits ("r1"-"r3"), or a sum (pace_numbers). The entries are
## written with Quick's numbers; paced() rewrites each phrase with the shown pace's. tests/test_pace.gd checks that no entry quotes
## a number these phrases miss.
const PACE_PHRASES := [
	["path, tier I, %d research", ["tier1"]], ["path, tier II, %d research", ["tier2"]], ["path, Oath, %d research", ["oath"]],
	["transformation, %d research", ["transformation"]], ["spell, tier I, %d research", ["spell_I"]],
	["ritual, tier II, %d research", ["spell_II"]], ["mastery node, %d research", ["mastery"]], ["tier III, %d research", ["spell_III"]],
	["two tier I nodes (%d research each), two tier II nodes (%d each", ["tier1", "tier2"]], ["is an Oath (%d)", ["oath"]],
	["a transformation (%d)", ["transformation"]], ["%d research in all", ["path_total"]], ["An Oath costs %d research", ["oath"]],
	["A transformation costs %d research", ["transformation"]], ["(tier I, %d research)", ["spell_I"]], ["(tier II, %d)", ["spell_II"]],
	["the mastery node (%d)", ["mastery"]], ["(tier III, %d)", ["spell_III"]],
	["A whole school is %d research; everything a faction can learn is %d.", ["school", "arcana_total"]],
	["Each costs %d research and needs its school's ritual", ["spell_III"]],
	["%d recruits a turn, troops only", ["r1"]], ["and takes %d, commanders and siege engines too;", ["r2"]], ["walls and takes %d.", ["r3"]],
	["%d recruits a turn, commanders and siege engines included,", ["r2"]], ["%d recruits a turn, and", ["r3"]],
	["all counting: a palisade %d, a keep %d, a citadel %d.", ["r1", "r2", "r3"]],
]


## The numbers PACE_PHRASES takes at `pace`: PaceData's research costs by key, "r1"-"r3" (a palisade's, a keep's and a citadel's
## recruits a turn), and the sums the entries quote: "path_total" (the 6 nodes a faction can finish), "school" (one school's four
## nodes) and "arcana_total" (both schools, with the one greater working a faction can learn).
static func pace_numbers(pace: String) -> Dictionary:
	var out: Dictionary = Dictionary(PaceData.row(pace).research).duplicate()
	for level in [1, 2, 3]:
		out["r%d" % level] = PaceData.recruits(pace, level)
	out["path_total"] = 2 * int(out.tier1) + 2 * int(out.tier2) + int(out.oath) + int(out.transformation)
	out["school"] = int(out.spell_I) + int(out.spell_II) + int(out.mastery) + int(out.spell_III)
	out["arcana_total"] = 2 * int(out.school) - int(out.spell_III)
	return out


## The "pace" entry: its opening, the pace this game plays, and each pace's one line from the table (PaceData.line).
static func pace_text(opening: String, pace: String) -> String:
	var lines := PackedStringArray([opening, "This game plays at %s. The first picks (tier I nodes and tier I spells) cost the same at every pace, and so does a palisade's %d recruits a turn; what changes is the price of the deep nodes and, at Long, how many recruits the bigger forts take." % [
		PaceData.pace_name(pace), PaceData.recruits(pace, 1)]])
	for id in PaceData.ORDER:
		lines.append(PaceData.line(id))
	return "\n".join(lines)


## Entry text `t` with every number the pace sets as `pace` has it (PACE_PHRASES); `t` itself at Quick, the numbers it is written in.
static func paced(t: String, pace: String) -> String:
	if PaceData.resolve(pace) == PaceData.QUICK or t.is_empty():
		return t
	var quick := pace_numbers(PaceData.QUICK)
	var now := pace_numbers(pace)
	for row in PACE_PHRASES:
		var was: String = String(row[0]) % Array(row[1]).map(func(k): return quick[k])
		if t.contains(was):
			t = t.replace(was, String(row[0]) % Array(row[1]).map(func(k): return now[k]))
	return t


## The text of entry `id` in a game that seats `factions` (any order; empty for the Crown and the Clans): the forts list names a
## seated faction's capital by the faction's `capital_name` where it has one (FactionData.capital_shown: "Crownkeep, Stonegate,
## Blackwood and the Long Vigil" in a Crown–Candlewake game). Any other text is the entry's own.
## Maps: on any map but the default (`map_id`), the forts list is that map's own forts and capitals (MapRegistry.forts).
static func text_for(id: String, factions: Array, map_id: String = "") -> String:
	var t := DeadRules.codex_text(shown_harvest, id) if id != WaxRules.CODEX else WaxRules.codex_text(shown_harvest)  # 12-31
	if t.is_empty():
		t = String(entry(id).get("text", ""))
	t = paced(t, PaceData.shown)  # 12-22: research costs and recruit limits as the shown game's pace has them
	if id == "pace":
		t = pace_text(t, PaceData.shown)
	if id == "upkeep":  # 12-23: this game's own numbers
		if shown_upkeep.is_empty():
			return "Armies cost nothing to keep in this game. Upkeep is a rule on trial: with \"Upkeep: on\" picked on the New game screen, big armies cost gold every turn."
		t = t.replace("{upkeep_rule}", UpkeepRules.rule_text(shown_upkeep))
	if id == "dens":
		var dens: Dictionary = ProsperityRules.read(shown_livelihoods).get("dens", {})
		if dens.is_empty() and not shown_livelihoods.is_empty():
			return "Nobody lives in dens in this game: it was begun before they were a rule."
		var r := ProsperityRules.read(ProsperityRules.RULES if dens.is_empty() else shown_livelihoods)
		t = t.replace("{den_rule}", DenRules.rule_text(r.dens, int(r.meal)))
	if id == LeaderData.CODEX:  # 12-31: the leaders this game can seat
		t = t.replace("{leaders_rule}", LeaderRules.codex_rule(factions if not factions.is_empty() else FactionData.LEGACY_PAIR))
	if id == "livelihoods":  # 12-30: this game's numbers, or the trial's where the game has none
		t = t.replace("{livelihood_rule}", LivelihoodRules.rule_text(LivelihoodRules.TRIAL if shown_livelihoods.is_empty() else shown_livelihoods))
	if id == "build_presets" and RulerRules.tithed_clans:  # the 12-22 proposal, off: the entry says what the presets then are
		for change in TITHED_CLANS_TEXT:
			t = t.replace(change[0], change[1])
	if shown_led_march:
		for change in LED_MARCH_TEXT:
			if change[0] == id:
				t = t.replace(change[1], change[2])
	if shown_officers:  # 12-22: in a game with hired commanders the old commanders' prices are the tuned ones
		for kind in OfficerData.OLD_COSTS:
			for row in FactionData.rows():
				if String(row.commander.id) == kind:
					var was := int(row.commander.cost)
					var now := int(OfficerData.OLD_COSTS[kind])
					t = t.replace("%s %d" % [row.commander.name, was - was / 5], "%s %d" % [row.commander.name, now - now / 5])
	var default_map := MapRegistry.resolve(map_id) == MapRegistry.DEFAULT
	if (factions.is_empty() and default_map) or not t.contains(FORTS_PHRASE):
		return t
	return t.replace(FORTS_PHRASE, forts_named(factions if not factions.is_empty() else FactionData.LEGACY_PAIR, map_id))


## The map's forts as a game of `factions` names them, in FORTS_PHRASE's order (FORTS_PHRASE itself for the Crown and the Clans).
## Maps: on another map than the default (`map_id`), that map's forts and capitals in map order (MapRegistry.forts).
static func forts_named(factions: Array, map_id: String = "") -> String:
	var names := PackedStringArray()
	var places: Array = Array(FORTS_PHRASE.replace(" and ", ", ").split(", "))
	if MapRegistry.resolve(map_id) != MapRegistry.DEFAULT:
		places = MapRegistry.forts(map_id)
	for place in places:
		var shown := String(place)
		for fid in FactionData.capitals_for(factions, map_id):
			if FactionData.capital_ground(String(fid), factions, map_id) == String(place):
				shown = FactionData.capital_shown(String(fid), factions, map_id)
		names.append(shown)
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]
