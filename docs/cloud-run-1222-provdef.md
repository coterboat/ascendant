# Cloud run 2026-12-22: province defense (lane PROVDEF)

Branch `claude/ascendant-provdef-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

Alex, while playing: "Province defense. There should be a way to spend a little bit of gold to get static defense in a region. It should
also slowly build up over time to a certain level."

## HANDOFF (kept current)

- **State:** built, playable, pushed, suite green. Three modes behind a new-game picker (levies, strong levies, contested).
  **None passes in games of three on two maps:** each costs the Clans (Noonfork 17.5-24%, Highnoon 13-15% against 37% off).
  **In duels on the Twin Isle none moves a pair beyond luck.** See "Measured on a second map and in duels". My earlier pick
  of the delay is withdrawn for games of three.
- **What is on:** the new game screen has a picker on the Seed line: Province defence off / levies /
  strong levies / contested (the delay). It starts on "levies" here because `DefenseRules.DEFAULT = true`; set that constant to
  `false` and it starts on "off" (what the director wants on the play branch). Quick start follows the constant too.
- **Suite:** full run on 12-23, started on ced74be: 2,686 passed, 0 failed, 244 of 244 files; compile check 685 scripts, 0 failed.
  I edited the new game screen, the Chronicle model, the battle banner and the raise check while it ran, so the 13 files
  those touch were rerun on dfa2dc5 afterwards: 211 passed, 0 failed.
- **To see it:** New game or Quick start. Every province you own wears a small shield with its level. Click a province of yours:
  the card has one line, "Defense 2 of 4 (Watch) · 3 next turn", with "Raise (5 gold)" at its end. March an army at a rival
  province nobody holds: the forecast names the levy and gives odds.
- **The switches:** `DefenseRules.DEFAULT` (`rules/defense_rules.gd`) turns the rule on for new games and Quick start. A game
  carries its own flags (`GameState.defense`, `defense_strong`, `defense_delay`, saved only when true), so a game started
  without them, every older save and every recorded game replays exactly as before. To play a variant:
  `godot --path . -- --defense --defense_strong` or `-- --defense --defense_delay`; in a bench `ASCENDANT_DEFENSE=1` with
  `ASCENDANT_DEFENSE_STRONG=1` or `ASCENDANT_DEFENSE_DELAY=1`. `ASCENDANT_DEFENSE_NOSPOILS=1` is a diagnosis only.
- **Where things are:** numbers `data/defense.gd`; rules `rules/defense_rules.gd`; the order `rules/defend_order.gd`; the battle hook
  `TurnResolver._levy_battle`, the delay in `TurnResolver._capture`; the computer `AIPlayer._plan_defense`, `_hold_claims` and
  four lines in `_collect_armies`; the forecast `Forecast.battle_odds` / `move` / `_fort_move`; fog `FogRules.build_view`;
  screens `ui/defense_chip.gd`, `ProvinceCard._add_defense_row`; tests `tests/test_province_defense.gd`; pictures
  `tools/shots/defense_shots.gd`; the tracer `tools/autoplay/defense_trace.gd`.
- **Not mine, seen in every bench arm including the rule off:** `FogRules.view_state: the view of X does not load ... no siege is
  recorded there` (20-38 times in 120 games) and `find_faction in base Nil at Forecast.research` (10-26 times). Base branch.
- **The tracer records the decided turn now** (the turn from which the winner led in provinces to the end); the rows already
  saved do not have it. Next: one 30-game row of the delay against off on Highnoon with the pace lane's shared check, no more.
- **Not done:** duels were never finished (stopped three times for higher-priority runs, then benches were stopped); "decided
  turn" is not a column my tracer records; a wall counting for a strong levy at an empty fort was not built.

## For Alex

Each is a choice, my pick, and how to undo it.

1. **Which levy?** Leave the picker on Off for games of three; try any of the three modes freely in a two-player game.
   My first pick was the delay, from Noonfork alone (Clans 24.2%, games 3 turns longer). The second map overturned it: on
   Highnoon the delay and strong levies both drop the Clans from 37% to 13-15%, and the delay's extra length is a longer
   ending after an earlier decision, not more back-and-forth. In duels on the Twin Isle none of the modes moves a pair beyond
   luck. Tables: "Measured on a second map and in duels". The picker is on the new game screen; `DefenseRules.DEFAULT` is
   where it starts.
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

**Duels:** not run. Stopped three times for runs the director ranked higher, then benches were stopped for the night.

## Measured on a second map and in duels (12-23, the shared check)

Run with the pace lane's `tools/balance/check.py`. Raw lines: `docs/bench-1222/provdef/check/`.

**Highnoon (28 provinces), games of three, on the integration branch `claude/ascendant-play-1222` at ab5dbedd** (my d65b91c,
the neutrals lane, the pace lane, the Clans' new heal), Standard pace, land win and hired commanders on:

| | games | Crown / Clans / Candlewake | median turns | decided turn | at the cap | rival battles a game | quiet last-third turns |
|---|---|---|---|---|---|---|---|
| off | 30 | 40 / 37 / 23 | 32 | 23 | 0 | 13 | 36% |
| the delay | 30 | 40 / **13** / 33 | 38.5 | 20.5 | 4 | 48.5 | 10% |
| strong levies | 20 (the tool counted 20; it ran beside another job by my mistake) | 50 / **15** / 35 | 32.5 | 25 | 0 | 35.5 | 10% |

**This changes my recommendation.** On Highnoon both variants take the Clans from 37% to 13-15%, far outside luck at 30 games
(about 9 points). And the delay's longer game is not the back-and-forth it looked like on Noonfork: the game is decided
*earlier* (turn 20.5 against 23) and then takes 18 turns to finish instead of 9, with 4 of 30 at the cap. That is a longer
mop-up, which is the opposite of what Alex asked for. The battle counts again include the levy fights.

**Duels, the Twin Isle, 30 a pair** (my d65b91c merged with the pace branch in a scratch tree, Standard pace; share of decisive
games won by the first-named, median turns, unfinished):

| | Crown v Clans | Crown v Candlewake | Clans v Candlewake |
|---|---|---|---|
| off | 47%, 20, 0 | 42%, 25, 4 | 38%, 22, 1 |
| levies | 47%, 20, 0 | 39%, 23, 2 | 38%, 23, 4 |
| strong | 50%, 20, 0 | 35%, 23, 4 | 41%, 20, 3 |
| the delay | 45%, 20, 1 | 54%, 28, 2 | 36%, 21, 2 |

Luck is about 9 points a cell. Nothing moves beyond it; the one cell to watch is Crown v Candlewake under the delay (42 to
54%, 3 turns longer). No problems flagged in 360 duels. In duels none of the three modes breaks anything.

**Where that leaves it:** safe to try in a two-player game (the default new game); in games of three every levy mode costs
the Clans, a little on Noonfork and a lot on Highnoon. Default stays Off on the play branch. I no longer recommend the delay
as the mode to turn on for games of three; if one has to be on there, it should wait for a Clans answer (their kit, or a levy
that does not fight a Clans host).

## Measured: the variants

One map: **Noonfork**. Games of three, seeds 1-120, land win on, the computer at Normal, each row played through the tracer
(`tools/autoplay/defense_trace.gd`), which writes the switches as the game itself read them; every row below shows its own
switches set, three seats, 120 games. Rows: `docs/bench-1222/provdef/trace/`. Luck is about 4 points at 120 games.

| | Crown / Clans / Candlewake | median (mean) turns | games of 35+ turns | unfinished | fights with a levy, a game | ...the levy won | provinces contested (owner kept) | taken with nobody there, a game |
|---|---|---|---|---|---|---|---|---|
| no levies | 35.8 / 25.8 / 37.5 | 25 (28.1) | 27 | 1 | 0 | | | 20.1 |
| plain levies (on here) | 35.8 / **17.5** / **45.0** | 23 (26.5) | 21 | 2 | 18.6 | 0.3 | | 4.9 |
| stronger levies | 35.0 / **23.3** / 40.8 | 25.5 (27.1) | 24 | 1 | 19.6 | 0.3 | | 5.2 |
| the delay | 40.8 / **24.2** / 33.3 | 28 (30.4) | 37 | 2 | 22.1 | 0.3 | 10.0 (1.6) | 4.7 |
| both | 40.0 / **17.5** / 37.5 | 27.5 (30.6) | 38 | 6 | 21.2 | 0.2 | 9.6 (1.4) | 5.0 |
| diagnosis: plain, a lone levy feeds nothing | 41.7 / **18.3** / 38.3 | 25 (26.7) | 21 | 2 | 17.5 | 0.2 | | 4.8 |

"Decided turn" was asked for and is not here: the tracer does not record when a game was decided.

**Is the computer turtling?** No, in any row.

| | battles a game | attacks lost | attacks made with the smaller force | turns with no battle, last third of the game |
|---|---|---|---|---|
| no levies | 15.7 | 2.5% | 20% | 50% |
| plain | 32.6 | 1.9% | 12% | 20% |
| stronger | 34.0 | 1.8% | 11% | 17.5% |
| the delay | 38.9 | 1.7% | 10% | 19.7% |
| both | 37.5 | 1.4% | 10% | 20.3% |

Read with care: about 19 of the battles in each levy row are the levy fights themselves, nearly all lopsided, so "more battles"
and "fewer quiet turns" partly just count captures that used to be walk-ins. Without them the rows have 13-17 battles a game,
the same as with no levies. The share of attacks made with the smaller force halves for the same reason. No hard "never march
into a loss" rule was added.

**Reading it.**
- **A levy alone still never stops the computer**, strong or not: it won 0.2-0.3 of about 20 fights a game. The computer moves
  in large stacks and marches where it wins. Stronger levies cost the attacker more (forecast, two Iron Knights into a full
  levy: plain, won 24 of 24 losing 12% of their hit points; strong, won 18 of 24 losing 56%, broke in 5) and do stop a small
  raid, but the bench has few small raids. The computer bought 0.7-1.9 strong levels a game.
- **The delay is what buys the owner something.** Ten provinces a game were contested and the owner kept 1.6 of them. That is
  the only "the defender answered" number in the table above zero.
- **The diagnosis:** taking away what a lone levy feeds (flame, Harvest, the dead) puts the Candlewake back at 38.3 but leaves
  the Clans at 18.3; the wins go to the Crown. So the Candlewake's gain was the spoils, and the Clans' loss is the fights
  themselves. My earlier guess that the spoils explained both was half wrong.
- **Both together** stack two taxes on the faction that captures most, and 6 games ran to the turn cap.
- The delay rows' error counts in the saved reports (1,186 and 740) are the bench's own "an army alone in rival land must have
  captured it" check, which the delay breaks by design; the check now knows contested land (seed 1 replayed: 0). The first run
  of these two rows was void: under the delay the Candlewake's dead rose inside a province the attacker stood in. Fixed in
  bcf24fe (nobody rises under contested land; a fort's levy falling takes the fort at once).

**After the director's second pass** (pictures 6, 7, 10, 11, 12, 13, all looked at on screen): the winner's battle card now reads
"Won at Grimtor · not yours yet" with "Grimtor is contested: it is yours at the end of turn N if your army still holds it
alone"; the owner's card is headed "Hollowcross is contested", says "drive their army out this turn or lose it at the end of
turn N" and sorts to the top of the Chronicle; the plate's shield reads "! 1 turn" in gilt for both sides. Third pass, also seen on screen:
the card's text now starts with the clause that matters ("Yours at the end of turn 9 if your army still holds Grimtor alone",
"Drive the Candlewake out this turn or lose Hollowcross at the end of turn 15"), so the two-line cut no longer hides it; the
"Battle of the turn" banner says "You won, but Grimtor is contested: yours at the end of turn 9 if you hold it alone" and, for
the owner, "Candlewake won: Hollowcross is contested. Drive them out this turn or lose it."; contested land has no Raise button
and the order is refused (a raise stands from next turn, after the land has fallen). A rule worth Alex's thought, not built:
let a raise on contested land put a levy back and end the contest, a paid answer for a defender with no army near. The paragraph below describes the
first version.

**How the delay plays for the attacker** (pictures 6 and 7). You march in and beat the levy as before. The province does not
change colour: its plate shows the shield as "0 !", its card says "Defense 0 of 2 (Hearthkin) · contested by the Crown", the
Chronicle should carry a card "Grimtor is contested" saying it falls to you at the end of next turn if your army still stands
there alone (it is in the event tests; picture 7 shows only the top of the Chronicle and I have not seen the card on screen),
and the march forecast said so before you went. The owner keeps its gold for that turn. Leave, or be driven out, and
the claim lapses. What is still wrong: the "Won at Grimtor" card at the top of the Chronicle does not say the province is not
yours yet, so the first time it will look like a bug; and nothing on the board but "!" tells you to stay.

**Pictures** (`docs/cloud-run-1222-provdef-shots/`, all looked at):

| | shows | still wrong |
|---|---|---|
| 1 | the board, a shield and level on every owned province, "?" out of sight | shields are small at this zoom |
| 2, 3 | the card's one Defense line with "Raise (5 gold)", then "· 1 next turn" and "Ordered" | a freshly taken province shows no "next turn" until it starts growing |
| 4 | marching into a levy: the forecast names it and gives odds | the forecast is one long paragraph |
| 5 | the Codex entry | |
| 6, 7 | the delay: a contested province and the turn's Chronicle | see above |
| 10, 11 | the delay from the owner's side: the plate counts down, the Chronicle's first card says to drive them out | the countdown "! 1 turn" is small on the plate |
| 12, 13 | the new game screen's picker, closed and open | it sits between "New seed" and "Map", which is not where one looks for a rule |
| 8, 9 | the same march into a full levy, plain then strong (12% against 56% of hit points lost) | the level-4 levy was set by the picture tool, not bought in play |

## Design note: what would make a levy change a decision (written before B was built; B is now built as "the delay")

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
