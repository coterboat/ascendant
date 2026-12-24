# Cloud run 2026-12-23: a climax for the last third (lane ENDING)

Branch `claude/ascendant-ending-1223`, from `claude/ascendant-play-1222` 558776e.

## For Alex

**What is new:** a second way for a game to end, off until you pick it. New game, bottom row, **"Ending: Ascension"**. Try it with three seats on
Highnoon. A ruler who holds half the land, or has finished their path, stands at a Noonmark and begins to settle the day. Nobody can begin before turn 20. It takes
8 turns there (on a small map: turn 14, 6 turns). Everyone is told, everyone sees the count and the place, and everyone can come and break it.

**Does it work?** 60 computer games against 60 of the land ending, on the same large lands (the table is under "The claim"):

- The game is decided six turns later (turn 24, was 18), and only 9 games end before turn 25, where 17 did.
- 27 of 60 games are won by an Ascension: Crown 10, Clans 9, Candlewake 8. **In 11 of those the winner did not hold the most land.**
- 106 were begun and 67 broken, 43 of them by rivals.
- **It did not do two things you wanted.** Whoever leads at turn 12 still wins about as often (44%, was 48%: no real difference). And late
  turns are no livelier between rivals (55% have no such battle, was 52%). Most of that quiet comes once one faction is out and two face
  each other, under either ending.

Decisions that are yours:

1. **Should this be how a new game ends?** My pick: **not yet the default**. Three fresh players each played one to the end. They all
   understood it from the New game screen and two named the last battle at the Noonmark as the best moment. But two of them won with it on turns 16 and 18, so I added the
   waking turn, and **no person has played it with that rule yet**. Play one first. To turn it on for
   good: `RiteData.DEFAULT = ASCENSION` in `data/rites.gd`. Picture: `1_a_rival_begins_panel.jpg`.
2. **The names.** The Ascension; the Oath of Noon (Crown), the Long Hunt (Clans), the Last Vigil (Candlewake); Noonmark. They come from the
   lore room's proposal, which you have not signed off. My pick: keep them. All in `data/rites.gd`.
3. **What becomes of the world** when each wins: noon nailed in place, a night without end, death finished. My pick: keep. Pictures:
   `5_results_crown.jpg`, `5b_results_candlewake_in_the_look.jpg`.
4. **The pictures.** Nine candidates wait in the Review Table, batch `ending`; nothing is approved, and the game draws its own sky until you accept
   one. My pick: the three wide ones yes, the round ones redone (each painted itself a ring). `7_candidate_pictures.jpg`.
5. **The two-faction stand-off** late in a game is the bigger cause of quiet turns, and this ending does not touch it. My pick: its own piece of work.

6. **When it may first begin:** turn 20 on a large map, 14 on a small one. My pick: keep. Later makes a longer opening; no limit let a person win on turn 16.
   `WAKE_SMALL` and `WAKE_LARGE` in `data/rites.gd`.

## The study

**How a game ends now.** Three ways, all quiet: the last faction standing, a rival capital taken (games of two), or two thirds of the
land at the end of two turns in a row ("Win by land"). The land win ends about nine games in ten. Its warning comes two turns before
the end, by when nobody can do much. In the rows already in `balance-cache/`:

| rows on file | median end | decided | leader at turn 12 wins | lead changes after turn 20 | late turns with no battle between rivals |
|---|---|---|---|---|---|
| Noonfork, 30 (`70b5032a`) | 24.5 | 16 | 40% | 27% | 62% |
| Highnoon, Varied neutrals, hired commanders, 60 (`e038e75d`) | 31 | 21 | 43% | 45% | 52% |

In the Highnoon row somebody holds half the land at turn 22 (median), and that faction wins 44 of 56. The nine turns after that are the mop-up.

**What "ascension" already means here.**

- *Paths of ascension* (M4) are a development tree. Its last tier, the transformation (the lore room's "Becoming"), changes what a people
  are. It ends nothing.
- *The brief* says "You win by holding enough ascension sites". That was never built.
- *The lore* (`design/lore/writers-room/R3-synthesis.md`, proposed, not signed off) says what the moment is: the sun has hung at
  golden hour for as long as anyone remembers, because every people pulls the day toward a different ending; at a **Noonmark** "the day
  can be settled"; "hold enough Noonmarks and your ruler settles the day... and the sun moves at last". The Crown wants noon forever,
  the Clans want night, the Candlewake want death finished, and the Free Holds are "the local peoples who want no ending at all".
- *The Noonmarks exist* in the neutrals lane's Varied, Shuffled and Landmarks sets as rich provinces under a guard.

**What the three references do** (from memory of the games, not looked up tonight).

| | the end | what to take | what to avoid |
|---|---|---|---|
| Age of Wonders | hold the seals, or build and light a beacon; everyone is told and has a set number of turns to break it | one named place, a public clock, everyone against one | seals spread over the map reward whoever already has the most land |
| Total War: Warhammer | a ritual or an endgame crisis: armies appear and march while you hold | the world turning on the leader; a loud announcement | armies that appear behind you, at a strength and place nobody told you |
| Civilization | visible races: everyone sees how far each rival is | a progress line everyone can read, and more than one way to qualify | a race nobody can touch: you watch a bar fill |

## Design A: the Ascension (the one built)

*A ruler who has earned it stands at a Noonmark and begins to settle the day. It takes a fixed number of turns, everyone knows, and the
world comes to stop it.*

*(As built. What changed from the first draft, and why, is under "What the rows changed".)*

1. **Earn it, one of two ways:** hold half the provinces, or finish your path (every node of your tree you can still reach). The first
   is the leader's road, the second is open to somebody who is behind on land.
2. **Begin it:** from turn 20 (14 on a map of up to 20 provinces), your ruler stands at a Noonmark you own. Give the order; it begins when the turn ends. Every map has Noonmarks in this
   mode: the prize provinces where the neutrals set places them, else the most contested open provinces, marked on the map from turn 1.
3. **The clock:** 6 turns on a map of up to 20 provinces, 8 on a larger one, and one fewer for every rite broken so far (anyone's), down
   to 4: the day gets looser each time. Everyone gets a panel, a line on the HUD that counts
   down, and the place lit on the map, through fog.
4. **What the leader commits:** the ruler has to stay at the place, and **your land pays half its gold** while it runs (your people's
   power goes into the ground). Leave, and it ends.
5. **The world marches:** every second turn a host of the Free Holds marches on the place. Its size is a share of the ascender's own
   fighters (10%, 15%, 20%, 25%), so it is a real cost to a giant and not a wall to a small ruler. The guard meets it first; it reaches
   the ruler only if the guard falls. When, where and how many is stated before it comes. No fort can be built on a Noonmark.
6. **How a rival breaks it, stated in the panel:** take the place, or kill the ruler who stands there. Or begin a rite of your own: two
   rites pull the day two ways, and each then counts only every other turn.
7. **Broken:** the ascender loses the ruler and army that stood there (an heir comes, as always), the gold it gave up, and may not begin
   again for 6 turns. It is not out of the game.
8. **One rule, three faces:** 2 Spearmen come to swear at the Crown's place each turn, and stay; a turn in which the Clans beat a rival host of
   6 fighters or more counts twice; the Candlewake's flames at the place burn full and never burn down.

The land win is off in this mode: land earns the rite, it does not end the game. Taking the last rival capital still does.

*For:* it is the lore's own climax; one place and one date make both a siege and a deadline; the leader takes a risk to close the
game; breaking it hands the trailing players the leader's ruler and best army. *Against:* a strong leader may simply win the fight at
the place (then at least it was a fight), and the computer has to learn four new things.

## Design B: the Held Sun falls (not built)

*On a set turn the sun starts to move, for everyone.*

1. From turn 25 the Noonmarks wake, a different one every five turns. Every player is told which and when, five turns ahead.
2. Whoever holds the waking Noonmark at each turn's end earns a point of the day. The first to 12 points wins. The sky tints toward the leader.
3. Each waking brings a host of the Free Holds to that place, the same for everyone.
4. Behind on points, your armies next to a waking Noonmark march two provinces a turn.

*For:* it starts in every game at the same time, it moves the fighting around, and nobody has to choose to begin. *Against:* it is a
points race, so the faction with the most armies wins it slowly: that is the land win again with fewer provinces. There is no single
moment, no commitment by the leader, and the date is the designer's, not the player's. The factions have nothing of their own in it.

**Choice: A.** It has a moment, a place, a bet by the leader and a fight for everyone else. It takes one thing from B: the Noonmarks
are on the map from the first turn, so the place is known long before it matters.


## Three fresh players

Three players who had never seen the game each played one game to its end on Highnoon, one per faction, computers at Normal, Ending:
Ascension. They were told nothing about it. They played build `9ffb0d0`, before every fix below. `10_fresh_players.jpg`.

| player | what happened |
|---|---|
| Clans | path finished on turn 8, began on turn 10, **won on turn 16** with 8 provinces to the Candlewake's 12 |
| Crown | path finished about turn 9, began on turn 10, **won on turn 18** with 6 provinces to the Clans' 14 |
| Candlewake | path finished on turn 10, began at once; the Clans broke it two turns short (51 fighters lost to 45). Undid the Crown's claim to half the land with a raid; the Crown began again on turn 22 and took their capital on turn 23. The Crown **ascended on turn 28**, beating 46 Clans who came for it on the last turn |

**What they liked:** how to win was clear from the New game screen on; the button's tooltip; the war horn's odds; "counts twice" as a reason to go out and
fight; the last battle inside the ring ("best moment of the game").

**What they hit, and what was done:**

| they hit | now |
|---|---|
| all three could begin by turn 10. The computers begin at turn 24 (median), so no row had shown it | the Noonmarks sleep until turn 20, or 14 on a small map. Told from the start; everyone gets "The Noonmarks wake on turn 20" five turns ahead |
| the end came a turn before the count said, with no reason ("oh, it's over?") | a turn that counts twice says so and why; the count warns when a win could end the game; the end gives the reason |
| the map's count still read 1, then a cut to the results | the camera goes to the Noonmark, the mark reads 0, a panel closes the Ascension, then the results. `8b_the_count_reaches_zero.jpg`, `8c_then_the_panel.jpg` |
| "or finish your path" never said what was missing; two players had their transformation and thought they were done | the button names the steps still to research |
| "a Noonmark you hold: (all four)" to a player who held one, with their ruler on it | only the ones you hold; or "Your ruler stands at Stairfoot: the order is on its card" |
| a rival "may ascend", but not how long it would take | "It takes 8 turns." |
| a rival who earned it by a finished path was in one popup and nowhere after | the line under the rivals and the Noonmark's news say it from then on |
| a rival takes a Noonmark: gold and research, not that they could ascend there | "They could ascend here: they hold 11 of the 14 provinces it takes." |
| nothing shows how far you are from earning it | the Standings: "You hold 9 of the 14 provinces it takes; or Remount Stables, the last of your path." |
| knocked out: a box in the corner, and "the last one standing wins", which is wrong here | the fall plays out, then a panel in the middle, with a button to its battle and the right way to win. `11_knocked_out.jpg` |
| the 2D map does not mark the Noonmarks | it does, with the count. `9_the_2d_map.jpg` |
| 2D map: a badge under the pointer cancels the march being given | while you pick where to march, a badge is its province |
| "Candlewake came three times and left" | in the saved game, its army found no safe step nearer and other routines sent it home. An army within two moves now stands there |

**Theirs, not mended here** (sent to the players lane through the director): F1 does nothing on the New game screen, though its tooltip offers it; a rival force reads
about 33 on the map and about 30 + 30 on its card; the Codex search keeps the old word when it is opened again; badges and the camera move under
the pointer; "your capital can fall this turn" stands in the middle of a paragraph under another headline and runs off the screen; calling men home can pull a
garrison out of its walls to fight in the open, and the player saw no warning; a tooltip covered a recruit button and swallowed the click.

## What the rows changed

30 computer games of three on large generated lands (30 provinces, another land each game, seeds 1001-1030), Neutrals: Varied, hired
commanders, Standard pace, Normal in every seat. Same seeds in every column. `tools/balance/check.py check --maps wilds3l`.

| | land ending (`fa57d6db`) | A `1dc4cc9b` | B `eb3044fe` | C `0da3a6c6` | **D, as it stands** `59d51046` |
|---|---|---|---|---|---|
| median turns; at the 60-turn cap | 34; 0 | 37; 2 | 41.5; 4 | 37; 2 | **37.5; 1** |
| turn-12 leader wins | 45% | 30% | 33% | 38% | **41%** |
| games where the lead changes after turn 20 | 9 | 11 | 13 | 12 | **13** |
| late turns with no battle at all | 36% | 32% | 32% | 29% | **29%** |
| late turns with no battle between rivals | 52% | 60% | 55% | 52% | **53%** |
| battles between rivals a game | 11.5 | 9.5 | 14 | 10.5 | **10.5** |
| Crown / Clans / Candlewake wins | 50 / 17 / 33 | 57 / 17 / 20 | 47 / 20 / 20 | 53 / 23 / 17 | **53 / 20 / 23** |
| rites begun / broken / finished | | 52 / 34 / 12 | 58 / 42 / 9 | 62 / 42 / 11 | **52 / 35 / 11** |
| broken by rivals / by the Free Holds | | 12 / 21 | 20 / 22 | 18 / 24 | **23 / 11** |

- **Before A** (rows stopped part way, not in the table): the computer began a rite with its ruler nearly alone, and a palisade built on
  a Noonmark made a rite impossible to stop on its last turn. Now: no walls on a Noonmark, and no beginning without a guard.
- **A to B:** rulers died in front of guards that won, and rivals with 242 fighters stood two moves away and never attacked, because an army
  barred the road. Now the guard fights first, and the computer fights its way through.
- **B to C:** seven rites in ten were broken and four games never ended. Now each broken rite makes the next a turn shorter, and the
  hosts are smaller.
- **C to D:** the computer called its guard home to cover the capital on the very turn the Free Holds arrived. Now the guard stays.

**Does the rite open while the others can still act?** (the director's question) On the 30 land-ending games somebody first holds half the
land at turn 22 (median); the game then ran 9.5 turns more, and that faction won 18 of 30. On 60 recorded Highnoon games: turn 22, 8 turns, 44 of 60.

**After the fresh players** (the waking turn, and armies that stand instead of going home; the same 30 lands, code `15231bcf`): median 36.5 turns, 1 at the cap;
turn-12 leader wins 43%; lead changes after turn 20 in 12 games; late turns with no battle at all 33%, none between rivals 55%; Crown / Clans / Candlewake
47 / 23 / 27; 48 rites begun (first at turn 24, median), 34 broken (25 by rivals, 8 by the Free Holds), 8 finished; problems 0. Nothing here is
a visible difference from D. The computers rarely began before turn 20 anyway: the rule is for people. The armies' new patience
did not make the late turns livelier either.

## The claim: 60 games against 60

(Played before the fresh players' fixes; not repeated since.)

The same 60 large generated lands and the same code (`d5ed5845`), Varied, hired commanders, Standard, Normal in every seat.

| | Ascension | land |
|---|---|---|
| median turns | 36 | 33.5 |
| games of 35 to 45 turns; under 25; at the 60-turn cap | 24; 9; 1 | 19; 17; 2 |
| decided (median turn) | 24 | 18 |
| games where the lead changes after turn 20 | 32 | 25 |
| turn-12 leader wins | 44% | 48% |
| late turns with no battle at all | 30% | 37% |
| late turns with no battle between rivals | 55.5% | 52.4% |
| Crown / Clans / Candlewake | 45 / 27 / 27 | 45 / 28 / 23 |
| problems | 0 | 0 |

**What 60 games can show:** a share is good to about 13 points, so the turn-12 figure and the faction shares are "no visible difference". The
30-game rows above read the turn-12 leader's share anywhere from 30% to 41%; that drop was mostly luck.

**Where the quiet is** (share of late turns with no battle between rivals): two factions left 63% (land 57%), three left 50% (land 44%); no rite running
56%, the early turns of a rite 64%, its last four turns 49%.

**Tried and taken out:** rivals chasing the ascender's undefended land while they wait. On 30 lands the quiet went from 53% to 54% and the Crown
from 53% to 60%.

## Pictures (`docs/cloud-run-1223-ending-shots/`)

| file | shows | what is still wrong |
|---|---|---|
| `1_a_rival_begins_panel` | a rival begins: the panel, the red count under the rivals | taken before the panel said how far your nearest army is |
| `2_the_button_on_your_noonmark` | your own Noonmark, "Begin the Last Vigil", "You have earned the Ascension" | a Fortify button showed there though no fort can be built; it is gone since |
| `3_last_turn_on_the_map` | the last turn: the circle, the light, the plate's "1" | the light column is faint against pale ground |
| `4_you_broke_it` | a rite broken in a three-way battle | the words were wrong: the Candlewake won that battle. Fixed since: "Their ruler fell at Stairfoot, in a battle they won" |
| `5_results_crown`, `5b_results_candlewake_in_the_look` | the results of an Ascension | the list of every Ascension of the game is below the fold |
| `6_results_you_lost` | an ordinary defeat: "You lost", "Watch the last battle" | nothing new |
| `5c_results_clans`, `8_the_hunt_is_done` | a Clans win: the closing panel with its reason, then the results | the panel wears the general oath picture until you accept one |
| `8b_the_count_reaches_zero`, `8c_then_the_panel` | the end of another Clans game on the map, then the panel | the province card opens over the left of the map |
| `9_the_2d_map` | the 2D map with two rites running | nothing new |
| `10_fresh_players` | the Crown's last battle and its map end; the Candlewake warned, then broken | taken before the fixes above |
| `11_knocked_out` | the third player's own turn 23, played again: the capital's fall, then the panel | "Relief of the Long Vigil, the garrison sallying" is still a hard line to understand |
| `7_candidate_pictures` | six of the nine Ludo candidates | not in the game |

## Handoff

Whole suite on `c1d4110f`: **3016 passed, 0 failed**, 277 files; compile check 786 scripts, 0 failed. Commits after it change only this log. Default: off.

**Still wrong, or not known:**

- No person has played it with the waking turn. The computers rarely began before turn 20 anyway, so their games say little about it.
- Late turns are no livelier between rivals than under the land ending (55%), and the armies that now stand near a rite did not change that.
- The 60-game claim is from before the fresh players' fixes; since then only one 30-game row.
- The Free Holds' hosts are easy for a strong guard: one player beat hosts of 7, 12 and 18 without losing a fighter. A player of the
  players lane (medium land, an earlier build, won on turn 15) said the same of 8 and 13: "clear and earned, but safe", "flat in the middle". In the rows they broke 8 of 48.
- The closing panel and the "begun" panels have no paintings of their own until you accept some.
