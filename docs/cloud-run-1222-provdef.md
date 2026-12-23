# Cloud run 2026-12-22: province defense (lane PROVDEF)

Branch `claude/ascendant-provdef-1222`, from `claude/ascendant-harvest-1222` a52f85e (suite 2,650 green).

Alex, while playing: "Province defense. There should be a way to spend a little bit of gold to get static defense in a region. It should
also slowly build up over time to a certain level."

## HANDOFF (kept current)

- **State:** built and playable. Suite and bench: see "Measured" below (filled in as they finish).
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

1. **A level is a fighter, not a bonus.** "Defense 2" means two levy fighters stand there (6 hit points, attack 7, defense 4; a Crown
   Spearman is 8 / 9 / 7). I picked this over "+N defense to armies there" because it also answers the empty province, and you can
   watch it in the battle. Undo: there is no half-way; turn the rule off (`DefenseRules.DEFAULT = false`).
2. **The numbers.** Grows to 2 by itself, 1 level every 3 quiet turns. 5 gold a level, one level a turn in each province, cap 4.
   All in `data/defense.gd` (`NATURAL`, `GROW_TURNS`, `COST`, `RAISES_A_TURN`, `CAP`, `STATS`).
3. **Raised levels stay.** A province you paid up to 4 stays at 4 until someone kills them; only the natural growth stops at 2. I
   left decay out: one more thing to explain, and the cap already stops turtling. If the bench says the leader sits behind 4s, the
   lever is a decay back to 2.
4. **It stands from next turn, like a recruit.** You can't raise a levy in the turn the raid arrives. I picked this because every
   other thing gold buys arrives after the battles. The other way (it stands at once) makes 5 gold a sure block on any scout.
5. **Captured land starts from 0** and waits the full 3 turns. This is the anti-snowball half: what the leader just took is soft.
6. **Forts: walls or levy, never both.** With an army inside, the levy stays out of it. With nobody inside it fights in the open, no
   walls. So an empty keep is no longer free, and a held keep is exactly as strong as it was.
7. **Faction twist: each levy has its basic troop's trait** (Watch: Shield Wall; Hearthkin: Berserk; Tapers: Pall), same numbers.
   Undo: set `"trait": ""` in `DefenseData.LEVIES`.
8. **Under fog** you see a rival's level where you see the province; out of sight the shield says "?" and forecasts assume 2.
9. **The switch is a box on the new game screen**, ticked. I first made every new game play it with no box; that changed the
   start of every hand-built test game, so I moved it to where "Win by land" lives. Cost: one more line on that screen.
10. **Natural growth makes no line in the turn report.** The shield changes and the card says "3 next turn"; a paid raise does get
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
7. **Each faction's own:** the Crown's **Watch** (Shield Wall, as its Spearmen), the Clans' **Hearthkin** (Berserk, as their Tuskers),
   the Candlewake's **Tapers** (Pall, as their Wickwardens). Same numbers otherwise.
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
