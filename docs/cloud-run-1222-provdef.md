# Cloud run 2026-12-22: province defense (lane PROVDEF)

Branch `claude/ascendant-provdef-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

Alex, while playing: "Province defense. There should be a way to spend a little bit of gold to get static defense in a region. It should
also slowly build up over time to a certain level."

## HANDOFF (kept current)

- **State:** built, playable, pushed. **It works as a rule and fails its balance band as measured:** in computer games of three the Clans
  win 17.5% with it (25.8% without; the band is 25-42%) and the Candlewake 45.0% (37.5%). Two tunes did not fix that. It is left ON
  on this branch so Alex can play it; see "Measured" and For Alex 1.
- **Suite:** the last full run was 2,676 passed, 3 failed, on the commit before a65e7db; those 3 were fixed and their files rerun
  green. Every commit since had the files it touches rerun (the computer-player, autoplay, Codex and audit files and this lane's own),
  not the whole suite. A full run takes about an hour on this box.
- **To see it:** New game: the box "Province defense" is ticked. Every province you own wears a small shield with its level. Click a
  province of yours: the card has one line, "Defense: Watch 2 of 4", with "Raise (5 gold)" at its end. March an army at a rival
  province nobody holds: the forecast names the levy and gives odds.
- **The one switch:** `DefenseRules.DEFAULT` (`rules/defense_rules.gd`). `true` ticks the new game screen's box and Quick start plays it;
  `false` unticks both. A game carries its own flag (`GameState.defense`, set when it is created), so a game started without it,
  every older save and every recorded game replays exactly as before.
- **Where things are:** numbers `data/defense.gd`; rules `rules/defense_rules.gd`; the order `rules/defend_order.gd`; the battle hook
  `TurnResolver._levy_battle`; the computer `AIPlayer._plan_defense` and four lines in `_collect_armies`; the forecast
  `Forecast.battle_odds` / `move` / `_fort_move`; fog `FogRules.build_view`; screens `ui/defense_chip.gd`,
  `ProvinceCard._add_defense_row`; tests `tests/test_province_defense.gd`; pictures `tools/shots/defense_shots.gd`.
- **Bench it:** `ASCENDANT_DEFENSE=1` beside the lanes' usual switches, e.g.
  `ASCENDANT_LAND=1 ASCENDANT_DEFENSE=1 GAMES3=120 tools/autoplay/bench.sh OUT 3w pairs`. Without it the bench plays the game without
  the rule, whatever `DEFAULT` says, so every recorded fixture stays as it was.
- **Not done:** see "What is still wrong".

## For Alex

Each is a choice, my pick, and how to undo it.

1. **Keep it on while it fails the band?** With the rule the Clans win 17.5% of computer games of three and the Candlewake 45%.
   I left it on because you asked for it and wanted to feel it, and the miss is between computers. **My pick: play it, and don't
   merge it to the others' branches as "on" until the Clans are back over 25%.** Off: `DefenseRules.DEFAULT = false`. The next thing
   I would try (attack 5, then natural level 1) was tried and did nothing. The one after that: a won battle against a levy alone
   feeds no flame and raises no dead (see "Reading it").
2. **A level is a fighter, not a bonus.** "Defense 2" means two levy fighters stand there (6 hit points, attack 7, defense 4; a Crown
   Spearman is 8 / 9 / 7). I picked this over "+N defense to armies there" because it also answers the empty province, and you can
   watch it in the battle. Undo: there is no half-way; turn the rule off (`DefenseRules.DEFAULT = false`).
3. **The numbers.** Grows to 2 by itself, 1 level every 3 quiet turns. 5 gold a level, one level a turn in each province, cap 4.
   All in `data/defense.gd` (`NATURAL`, `GROW_TURNS`, `COST`, `RAISES_A_TURN`, `CAP`, `STATS`).
4. **Raised levels stay.** A province you paid up to 4 stays at 4 until someone kills them; only the natural growth stops at 2. I
   left decay out: one more thing to explain, and the cap already stops turtling. If the bench says the leader sits behind 4s, the
   lever is a decay back to 2.
5. **It stands from next turn, like a recruit.** You can't raise a levy in the turn the raid arrives. I picked this because every
   other thing gold buys arrives after the battles. The other way (it stands at once) makes 5 gold a sure block on any scout.
6. **Captured land starts from 0** and waits the full 3 turns. This is the anti-snowball half: what the leader just took is soft.
7. **Forts: walls or levy, never both.** With an army inside, the levy stays out of it. With nobody inside it fights in the open, no
   walls. So an empty keep is no longer free, and a held keep is exactly as strong as it was.
8. **Faction twist: names only, for now.** Watch, Hearthkin, Tapers. I first gave each its basic troop's trait (Shield Wall, Berserk,
   Pall) and took them off when the bench broke; the bench then showed they were not the cause (Clans 16.7% with, 17.5% without).
   They are a one-word change each: `"trait"` in `DefenseData.LEVIES`. **My pick: leave them off until the band is fixed**, so
   there is one thing less to untangle.
9. **Under fog** you see a rival's level where you see the province; out of sight the shield says "?" and forecasts assume 2.
10. **The switch is a constant, not a box.** The new game screen is full at 1600x900 (a test holds it to that), so there is no
    "Province defense" box: `DefenseRules.DEFAULT` decides for every new game and Quick start. A config that doesn't ask for it (an
    older save, a hand-built game) plays without.
11. **The computer buys few levies.** Only where the levy, one stronger, could hold against the rival armies within two moves. The
    first computer bought 15-21 a game and none ever held. Undo: `AIPlayer.DEFENSE_HOLD = 0.0`.
12. **A warning only at your capital.** "Could attack Crownkeep, held only by its Watch" replaces "could walk into" there. Other
    provinces with no army get no warning line today, with or without a levy; I did not add one (more text).
13. **Natural growth makes no line in the turn report.** The shield changes and the card says "3 next turn"; a paid raise does get
    a line. You asked for less text. Undo: emit an event in `DefenseRules.grow_step`.

## How land is defended today (read before designing)

| what | where | what it does |
|---|---|---|
| a province with **no army** in it | `TurnResolver._capture` | **walked into for free.** Any army that ends the turn alone there owns it ("captured unopposed"). One scout takes it. This is the gap. |
| an army standing there | `_province_battles` | it defends: the ground's bonus is its own (hills +1 defense +1 attack, forest +2 defense) |
| a fort (palisade 3 walls, keep 6, citadel 9) | `data/forts.gd`, `SiegeRules` | walls protect **an army inside**. Walls regain 1-3 a turn when no enemy is there. **An empty fort is also walked into for free** ("Nobody is inside the walls: an army that walks in takes it") |
| the Free Holds' garrisons | `data/independents.gd` | neutral land only: 3-5 units that never move, recruit or heal. Once the province is yours they are gone |
| the computer's capital guard | `AIPlayer.guard` | a habit of the computer, not a rule: it keeps an army within reach of its capital |
| "militia", "levy", "watch", "garrison" in the Codex | `rules/rules_codex.gd` | only the Free Holds' garrison and the army inside a fort. Tallow Levy and Blood Levy are recruit prices. Nothing defends an empty province |
| the "shield 5 ×" marker on a fort | `ui/fort_chip.gd` | the fort's walls: wall strength now, struck through when breached |

## The design, one page

**Every province you own has a levy: 0 to 4 weak defenders who never leave it.** The number is the province's defense level.

1. **It grows by itself.** A province you hold gains 1 level every 3 turns in which nothing happens there (no battle, no enemy army), up
   to **2**. Land you owned at the start of the game starts at 2.
2. **You can pay.** "Raise defense" in the province panel: **5 gold for 1 level, once a turn per province, up to 4.** It is paid with your
   recruits and stands from the next turn, like a recruit. A spearman costs 8 and can march; a levy can't, so it is never the best buy
   except where you expect a raid.
3. **In battle a level is one fighter** (6 hit points, attack 7, defense 4, morale 7; a Crown spearman is 8 / 9 / 7). They fight beside
   any army of yours standing there, or alone if none is. They hold the ground, so they get the terrain's bonus like any defender.
   Each one that falls is a level lost; the survivors are whole again next turn.
4. **Taken land starts from 0.** Whoever captures a province gets no levy, and it starts growing only after 3 quiet turns. So the
   front line is always soft and the levy slows raids behind it, not the war in front of it.
5. **Forts: the walls or the levy, never both.** At a fort the levy fights only when no army of yours is inside, and then in the open,
   without the walls. It stops a scout walking into an empty keep. With an army inside, the walls do the work and the levy stays out of it.
6. **Fog:** you see a rival province's level where you see the province (in sight or glimpsed); elsewhere the shield shows "?".
7. **Each faction's own:** the Crown's **Watch**, the Clans' **Hearthkin**, the Candlewake's **Tapers**. (As designed each had its
   basic troop's trait; they are off since the bench, see For Alex 8.)
8. **The computer** raises defense only in a province a rival army could reach this turn or next and that none of its armies holds, and
   keeps gold for troops first. When it picks what to attack it counts the levy as it counts a Free Holds garrison.

**What it is for:** a lone scout no longer takes land for free (2 levies beat or badly hurt one unit); a real army still takes it and
loses a little. It is an anti-snowball lever: the leader's raiders stop being free, and what the leader has just taken has no levy.

**Why turtling isn't the answer:** the cap is 4 weak fighters (20 gold over two turns on top of the natural 2), a starting army beats
that; levies never move, so gold spent on them never attacks; and they don't add to walls.

**Codex, one line:** "Province defense: every province you own keeps a levy of up to 4 weak defenders who never leave it. It grows to 2
by itself, 5 gold raises it by 1, and whoever takes the province starts from 0."

**Screens (small):** a shield with the number on the province ("2", "2 > 3" when it will be higher next turn, "?" out of sight); in
the province card one line ("Defense: Watch 2 of 4 · 3 next turn") with "Raise (5 gold)" at its end; one sentence in the march forecast
("No army holds Westwatch, but the Westwatch Watch (2 levies) defends it."), and the usual odds line under it.

**Old saves** load as they were saved: without the rule (their record must replay to the same game). New games have it.

## Measured

Games of three: `three_way.gd`, Noonfork, every system on, land win on, the computer at Normal, capital guard on, seeds 1-120. The
"without" row is the harvest lane's (`docs/bench-1222/harvest/today`); this tree with the rule off replays it (seeds 1-5 checked:
same winners, lengths and falls). Rows: `docs/bench-1222/provdef/`. Luck moves a win rate about 4 points at 120 games.

| games of three | Crown / Clans / Candlewake (25-42%) | seat 1 / 2 / 3 | median length | mean | won by land | ...with nobody out | factions put out | unfinished |
|---|---|---|---|---|---|---|---|---|
| without the rule | 35.8 / 25.8 / 37.5 | 30.8 / 38.3 / 30.0 | 25 | 28.1 | 110 | 61 | 67 | 1 |
| with it, first computer (`on-first-ai`) | 47.5 / **15.0** / 37.5 | 29.2 / 42.5 / 28.3 | 23 | 25.2 | 113 | 58 | 69 | 0 |
| ...computer buys only where a levy could hold (`on-ai-tuned`) | 35.8 / **16.7** / **45.8** | 32.5 / 34.2 / 31.7 | 23.5 | 26.1 | 104 | 51 | 83 | 2 |
| ...and identical levies, **as it stands** (`on`) | 35.8 / **17.5** / **45.0** | 30.0 / 35.0 / 33.3 | 23 | 26.5 | 105 | 55 | 77 | 2 |
| round 1 the director allowed: levy attack 5, not 7 (`on-attack5`) | 35.8 / **18.3** / **42.5** | 28.3 / 38.3 / 30.0 | 24.5 | 27.2 | 104 | 46 | 86 | 3 |
| round 2: and natural level 1, not 2 (`on-attack5-natural1`) | 37.5 / **17.5** / **43.3** | 26.7 / 40.0 / 31.7 | 25 | 27.3 | 104 | 48 | 85 | 2 |

Four tunes in all: two of mine (one more than the brief gave), then the two the director allowed. None brought the Clans back, so
the numbers are back as designed (attack 7, natural 2: the "as it stands" row).

**What the levies did, first computer** (`defense_trace.gd`, 24 games, a game, per faction; `trace-first-ai`):

| | raises bought | gold on them | share of income | battles a levy fought alone (held) | levy fighters lost | provinces a rival took through a levy | ...took with nobody there |
|---|---|---|---|---|---|---|---|
| Crown | 21.6 | 108 | 6.5% | 6.0 (0) | 17.8 | 6.6 | 1.5 |
| Clans | 15.7 | 79 | 7.8% | 5.8 (0) | 14.1 | 5.3 | 0.8 |
| Candlewake | 15.0 | 75 | 7.4% | 5.5 (0) | 14.5 | 5.4 | 1.2 |

**Reading it.**
- **It did what he felt was missing.** Land taken with nobody there fell to about 1 a game for each faction; about 6 times a game
  an army had to fight its way in. No invariant broke and no game errored in 360 games.
- **It is not an anti-snowball lever as built, and it does not lengthen the game.** Games are 1.5-2 turns shorter, not longer, and
  more factions are put out (77 against 67). A levy alone never held (the computer only marches on one it beats), so it taxes
  every capture a few hit points instead of stopping any.
- **That tax is not even.** The Clans pay it most and the Candlewake least. What I checked: it is not the computer's spending
  (fixed: the Crown came back to 35.8, the Clans did not) and not the traits. What I have not checked, and think it is: the Clans'
  troops have defense 4-5 against a levy's attack 7, they heal least, and they expand by many small captures.
- **A weaker or smaller levy changes nothing** (rounds 1 and 2), so the cause is not how hard a levy hits. **The likeliest cause
  now, read in the code and not measured:** every levy is a battle the attacker is sure to win, and the Candlewake are the
  faction that is paid for winning battles. A won battle relights an army's flame, their computer already hunts garrisons as
  "fuel" for it (`AIWick._fuel_for`, `capture_bonus`: it reads the same list a levy now sits in), and Half-Death's Harvest raises
  the dead after a won battle. A levy on every rival province is a field of cheap fuel. The Clans are who they take it from.
  The test: one bench with levy battles giving no flame and no Harvest. Not run; I was out of rounds.
- **What I traded with the tunes:** the computer now rarely buys levies, so a person will mostly meet the natural 2 on a
  computer's land; and the factions' levies differ in name only.

**Duels:** (filled in when they finish)

## Design note: what would make a levy change a decision (not built)

The director's ask after the bench, for Alex: today a lone levy never holds, so it is a tax and not a defense, and it shortens
games; he wants garrisons as one way to a longer back-and-forth game of about 40 turns. Three ways, each on its own.

**A. The levy only fights beside an army.** No army there, no levy: an empty province is walked into again. With an army
there, the levy is 2-4 extra fighters on the defender's side. The decision it makes: *where do I leave a small army?* A two-unit
picket in a level-4 province becomes a six-fighter defence holding the ground, which a raiding party can't take and a main army
must come for. Expect: the trace's "beside an army" column goes from 0.1 battles a game to several, and some of them held;
captures of garrisoned land cost real losses; games longer by a few turns, because pickets that today die for nothing hold. The
gap Alex first felt (a scout takes an empty province for free) comes back, though, so it wants B with it. Risk: it rewards the
side with spare armies, which is the leader.

**B. A levy delays the capture by a turn.** The attacker fights the levy as today; if it wins, the province is *contested*, not
taken: it changes hands at the end of the next turn if the attacker still stands there. The owner sees it in the turn report and
has one turn to answer: march back, or let it go. The decision it makes is on both sides: the raider must stay a turn deep in
enemy land instead of taking three provinces in three turns, and the owner has a real "do I come back for this" each time.
Expect: this is the one that should lengthen games. Captures of rival land per turn roughly halve, the land win's two-turn hold
gets harder to reach by a sweep, and a lone levy "holding" (the province not lost) becomes common where an army is within one
move. I would look for a median near 30 and fewer wins by land with nobody put out. Risks: the Clans, who win by tempo, pay it
most (see below), so it should come with their fix; and stalemates, so bench the unfinished count. Cost to build: one field on
the province (who contests it, since when), one more line in the forecast, one marker on the plate.

**C. Levels 3 and 4 only at forts and prize provinces.** Open land stops at the natural 2 and can't be paid higher; a fort, a
capital or one of the neutrals lane's prize provinces can be raised to 4, and there the levy *does* man the walls (with an army
inside or alone), ending "walls or levy, never both". The decision it makes: *which few places do I harden?* Five gold in a
keep becomes a real purchase, because a wall multiplies a weak fighter. Expect: little change to open-field captures, sieges
of raised forts a turn or two longer, the capital guard needed less. It is the smallest change and the most likely to pass the
bands as they are, but it does the least for a 40-turn game by itself. Risk: the impregnable stack the first brief warned
about, so cap what a levy adds to a storm.

**My pick to take to Alex: B, with C's "open land stops at 2".** B is the only one where the levy buys the defender time, and
time to answer is what a back-and-forth game is made of.

**Why the Clans are the faction every slowing rule hurts** (this lane: 25.8 to 17.5%; the harvest lane's healing and one-turn
fort wait: to 16.7%). What I can show: their troops have the lowest defense in the game (Tuskers 4, Fangthrowers 5, against the
Crown's 7-9), so anything that makes them fight one more small battle per capture costs them the most hit points; a levy's
attack hits a Tusker about as often as a War Bear hits a Spearman. What I believe and have not measured: they win by tempo.
Their two weak builds keep power on the ruler and field a small fast host that must take land early and often (Raiding Parties
pays per capture, Warband Muster recruits where the ruler stands), while the Crown and the Candlewake win by out-building.
A rule that adds a fixed cost per capture, or gives everyone free healing or faster reinforcement, taxes the side that makes the
most captures and helps the sides that sit and grow. If that is right the fix belongs in the Clans' kit, not in each rule: the
land lane's Heavy Tithes proposal (`RulerRules.tithed_clans`, 25.8 to 34.2% before any of tonight's rules) is the one already
built; a kit answer in their own character would be captures that pay back hit points (a feast after a won battle) or levies
that break rather than fight a Clans host. Not tried here.
