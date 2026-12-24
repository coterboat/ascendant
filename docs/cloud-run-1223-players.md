# Cloud run 2026-12-23: fresh players on the play branch

Branch `claude/ascendant-players-1223`, started from `claude/ascendant-play-1222` at 558776e. A round is three agents, one per faction,
who have never seen the game, its code or an earlier round. Each plays one whole game through the real window (Xvfb, real mouse and keys,
screenshots) and reports. Then the findings are sorted: faults are fixed here, design questions go to Alex, the rest is noise.

## For Alex

Questions only you can answer. Each has the player's words and a picture (all in `docs/cloud-run-1223-players-shots/`).

1. **One bad battle on turn 1 can end the Candlewake's game.** The hover said "likely win 23/24" for the starting army and the ruler
   together; the one time in 24 came up, and everything was gone on turn 1. "Felt like a slap." They lost on turn 7. Picture:
   `r1_candle_t2_all_lost.jpg`. Choices: leave it (it was a real 1 in 24), make the first neutral garrisons softer, or let a beaten army
   of the opening turns come home with a few fighters. No rule was touched. The same thing
   happened to me while checking a fix: the Clans' starting army alone, "likely win" at Bloodfen, all four lost on turn 1.
2. **The computer's Clans had 8 provinces to the player's 2 on turn 4, and 10 of 14 on turn 5**, on Normal, partly from Sworn Vassals
   (a free province a turn). "Already feels lost." Picture: `r1_candle_t4_eight_to_two.jpg`. Is that pace what Normal should be for a first game?
3. **The computer sat in its capital from the middle of the game.** The Clans' player won on turn 13 and called it "half earned, because the
   enemy never attacked me". (The computer-player lane is on this tonight.) Picture: `r1_clans_end.jpg`.
4. **Moving fighters between two armies is work.** "Source and target rarely fit on screen together, and the Armies list ignores drops. I gave
   up." Picture: `r1_moving_fighters.jpg`. My suggestion: let the Armies panel take a drop. It is a new way in, so I have not built it.
5. **A second destination for an army that has its march.** The Armies panel now replaces the old march (round 2). On the map the click is
   still refused, "Refused instead of replacing it." Should the map replace it too?
6. **Pictures that are missing**: the Tallow Stag shows "Ta" in a box (`r1_tallow_stag_placeholder.jpg`), and the three hired commanders of a
   faction share one face (`r1_three_commanders_one_picture.jpg`).

7. **In a game of three the rivals run away early**: 7 to 9 provinces by turns 4 to 6 against the player's 3 or 4 (Crown and Candlewake). And the
   Clans' player thinks Sworn Vassals (a free province a turn) is "overpowered with the 2/3 land win".
8. **A land win while far weaker**: 52 fighters against 111, no capital fallen. "Slightly odd." Picture: `r2_clans_end.jpg`. Is that the game you want?
9. *(Withdrawn: nothing to decide.)* I had asked whether siege engines should march by default, because the Crown's players in rounds 2, 3 and 4
   said they stay behind. They never did: an army always takes its engines, and a test now shows it. "Engines going with them: 0 of 3"
   (`r4_crown_engines_0_of_3.jpg`) counted only what a split takes. It now says "3 engines march with this army".
10. **The count on a plate says nothing of strength**: "≈5 Clans beat my 9." "The 7 must be giants." Both the Crown and the Candlewake said so. A
   strength figure on the plate, or bigger figures for bigger units?

11. **Under fog a forecast counts no mandates until you have seen them**, so it leans your way in every first fight. In round 3 it said 2 of 31
   would fall; with the Clans' two hidden mandates it says 6, and 12 fell. The words now own up ("mandates unseen · 2+ fall"). Should the test battles
   assume a usual build instead, or should builds be public, as the setup screens used to say? Picture: `r3_crown_2_of_31_fall.jpg`.
12. **The start of a turn stacks panels over the map** (news, notice, province, Chronicle): "the same four closes each turn". Round 2's fix cut the
   announcements to two. Should the Chronicle open by itself every turn at all?

13. **Sworn Vassals: a free province every turn.** Every player who took it says it is too strong (round 4, all three; the Clans' player in round
   2): "six free provinces in six turns, two of them guarded keeps"; "8 provinces vs 3 on turn 6 without fighting". Picture:
   `r4_clans_t7_ten_to_two.jpg`. The twelve finished games, replayed from their saves, every side counted (people and computers):

   | | sides | provinces at the start of turn 5 | of turn 7 | won, of the sides whose game was decided |
   |---|---|---|---|---|
   | with Sworn Vassals | 9 | 7.8 (6 to 10) | 9.3 (6 to 12) | 6 of 8 |
   | without | 18 | 4.3 | 4.9 (2 to 8) | 5 of 16 |

   It is the same on the small map (14 provinces: 9.5 against 4.9 on turn 7) and the medium ones (24: 9.2 against 4.9). Twelve games are few, and a
   side with it also takes land its rival would have had, so read the gap as "about twice the land", not to the decimal. Two that had it lost all
   the same. No number was changed. Choices: leave it, let it work every other turn, or stop it taking forts and landmarks.
14. **Recruits join the army that is already too big for its commander** while a hired leader stands empty beside it (Clans, turns 4 to 7). Should
   they join the leader with room?

15. **On a large map every army is ordered one province at a time.** "New knights from the capital need 5 separate orders to reach the front";
   "a turn cost 20 to 35 clicks, over half spent walking reinforcements" (Crown, round 5, 30 provinces). A march of several turns, or a rally
   point for recruits? It is a new order, so I have not built it.
16. **Should a ruler stay with the army it leads?** The rule is "the first army here without a commander", so an older army marching in still takes
   the ruler from the one it led. Round 5's case was worse, a fault, and is fixed (`r5_crown_ruler_left_the_3rd.jpg`).

17. **Walls stop mattering once you outnumber them.** Crownkeep, a citadel at full walls (9 of 9) with about 11 inside, was already "likely win
   24/24, 0-1 fall" for the Clans' 34 fighters, so "besieging gave me nothing over storming" (round 5; it besieged only because it was asked to).
   Picture: `r5_clans_full_citadel_24_of_24.jpg`. Is a siege meant to be worth it against a garrison a third your size?
18. **No step above Normal, and gold to spare.** The round 5 Clans' player was asked to play one step harder and found only Easy and Normal
   (Normal "plays as well as it can"); "from turn 12 on I had more gold than I could use (525 left)". Do you want a harder step, or something late
   to spend gold on?

19. **A forecast says "likely loss" and never what would mend it.** The Candlewake's player sat still for eight turns; the cause was over-full
   armies (18 units under a leader of 6, -4 morale), and they only linked the two on turn 24. "Fewer in each army, or a second commander" could stand
   under a losing forecast when morale is the reason. It is advice, a new thing, so I have not built it. Do you want the game to advise?
20. **"Mandates unseen" is honest and not understood**: "I had no idea what a mandate is, nor where to look; ignored it." It goes with question 11:
   if builds were public, the words would not be needed.

21. **A "Long" game on the largest land can end on turn 15.** Round 6's Candlewake won by land there, 20 provinces of 30, with both rivals' capitals
   standing; "half earned". The land win is ticked by default, Sworn Vassals (question 13) gave a province nearly every turn to turn 8, and the research
   path was complete by turn 12. Two rounds set out to see turn 30 and neither got there. Should a Long game leave the land win off, or ask for more than two thirds?
22. **Recruiting is the most clicks from turn 7 on**: every fort by itself, three or four a turn, and "Repeat last turn" is one a fort. A "repeat
   everywhere"? And 24 armies on turn 15, half of them lone risen fighters in the rear: should they gather by themselves? New orders, so not built.

## Does a lost battle in the first three turns decide the game? (counted for the director)

| round | game | a battle lost on turns 1 to 3 | the game |
|---|---|---|---|
| 1 | Candlewake | turn 1, whole army and ruler, at "likely win 23/24" | lost on turn 7 |
| 1 | Clans | none | won on turn 13 |
| 1 | Crown | none in the player's notes | won on turn 18 |
| 3 | Candlewake | none | won on turn 8 |
| 3 | Crown and Clans at one computer | none | the Crown won on turn 10 |
| 3 | Clans and Candlewake at one computer | none | Candlewake won on turn 10 |
| 5 | Crown | none in the player's notes | won on turn 19, by land |
| 5 | Clans | none in the player's notes | won on turn 18 |
| 5 | Candlewake | none in the player's notes | lost on turn 25 |
| 6 | Candlewake | none in the player's notes | won on turn 15, by land |
| 4 | Crown | none | won on turn 14 |
| 4 | Clans | none | won on turn 8 |
| 4 | Candlewake | none | won on turn 15, by Ascension |
| 2 | Crown | none | won on turn 29 |
| 2 | Clans | none | won on turn 19 |
| 2 | Candlewake | none (the battle that decided it was on turn 9) | out on turn 18 |

So far one early lost battle in sixteen finished games, and that game was lost. A likely win now says how often it is lost and what is staked ("lose (1 in 5): the
whole army"), on the card and in the Plan.

## How it is run

`tools/qa/play/play.sh` (there since ticket 17) drives the window; `tools/qa/play/player.sh` is new: several steps a call, for one session,
so a player is given a command and never the repository. The build being played is a separate git worktree, so fixes cannot change a game in progress.

**For the record:** 21 newcomer rounds were played on earlier builds (`docs/newcomer/`, the last on 12-22 before the play branch was
merged). What nobody had played is this merged build.

**What this method cannot see:** the renderer is software here (a few frames a second, trees as white dots), there is no sound, and the
players are agents reading still pictures: they judge words, layout, rules and rhythm, not motion or feel.

## Rounds

### Round 1: the default new game (the Twin Isle, one computer rival, Normal), on 558776e

| player | ended | in their own words |
|---|---|---|
| the Candlewake | lost on turn 7, its capital stormed | "Mechanically yes. Strategically: I'm 3 provinces to 10, no idea how to come back." Best moment: taking Westwatch without a loss and a Wickwarden rising from the dead. |
| the Clans | won on turn 13, stormed Crownkeep | "Half earned: the enemy never attacked me." Best moment: adding armies and seeing the storm go from 1 of 24 to 24 of 24. |
| the Crown | won on turn 18, stormed Fangridge | "Clear and earned." Best moment: besieged on turn 15, told the odds of holding and of sallying, it sallied and destroyed all 40 for 12 of its own; "Iron Discipline held the line past its breaking point: my sacrifice won the battle. Superb." |

**What they praised, all of them:** the hover forecast, "Why did that happen", the Plan, the Oath comparison, the war horn's warning.

**Faults fixed after round 1** (tests in `tests/test_players_round1.gd`; on the build they played, 13 of the first 14 failed. The one that
passed there, the Codex list's ink, was rewritten.)

| what they met | who | now |
|---|---|---|
| a red cross on a garrison whose card said "likely win" | Clans, Candlewake | the mark counts the armies already ordered there, as the card does |
| "3 armies lost" by a player who had two; "Clans +1 province" when it was two | Candlewake | both counted right |
| two sets of gold numbers on the map in the Plan | Crown, Clans | only the orders' numbers while the Plan is open |
| the whole province card drawn twice | Clans | once; and a ruler who musters in the field can do it at a keep just taken |
| a coin under the pointer swallowed the march click, three times | Clans | the click goes to the province; a coin no longer moves the camera |
| a click on the storm banner cancelled the winning attack "with no message"; the banner hid behind the card | Clans | the place's card opens and says it; the banner stays off the card; the Plan shows the storm's odds |
| "march it and everyone goes", and the Warchief stayed behind; then no forecast on hover | Clans | it says who stays; the forecast shows |
| two ticked fighters dragged, one moved | Crown | both move |
| hovers as tall as the window (28 lines) | all three | 14 lines at most, the rest in the Codex; the province's hover is shorter, and shorter still while choosing a march |
| the war-horn notice, about 120 words, over the card | Candlewake, Crown | a line a danger |
| the Candlewake's first card, about 200 words | Candlewake | five short lines; the numbers are each word's hover |
| brown on grey in the Codex list, white on cream in the faction list, brown on brown on "Why" | all three | readable (the first two seen on screen; "Why" not looked at yet) |
| flames, crests and wax over words | Candlewake, Crown | none on the top row, the guide, the notice or the card under them |
| "Nothing is queued" beside "auto"; "+25 a turn" beside "+24"; "a fifth" beside "a quarter"; "Crownkeep" for the Long Vigil | all three | one story each |
| "no fighter falls", and one did | Clans | "0 to 1 falls" when a test battle lost one |
| the top bar told the result before the replay | all three | it keeps last turn's numbers until the replay ends |
| picking the computer's faction gave an error | Clans | the two seats trade |
| commanders' buttons lit without the gold; nothing said how many units each leads | all three | greyed with the sum; "leads 4" on the button; a warning when recruits overload a leader |
| plates over the wrong province | Crown, Clans | a line ties a plate that had to move to its army |
| eleven lines of "You hadn't seen this army of the Free Holds" at the end | Candlewake, Clans | neutral garrisons are left out |
| "Storm now" stood exactly where "Bring the other army" had been on every other turn; the usual click ordered a storm at 0 of 24 | Crown, Clans | that spot is kept empty when there is no storm to order |
| the battle's "Why" panel ran off the screen, its numbers cut | Crown | it keeps its width (the cause was found by replaying that player's battle from the save) |
| the battle's title plate covered the enemy's bar | Crown | shorter words where the long ones don't fit (not looked at on screen yet) |
| the Plan had no forecast for a storm or a sally | Clans, Crown | both have their odds, and a sally names its army |
| the end screen said "You hadn't seen" to the computer | Crown | the player's own battles only |
| the siege warning was one block of 90 words | Crown | five lines |

**Left as they are, with why:** the final storm is not shown before the result screen (the ending lane has that screen tonight); "lost 17" beside "dealt
25" in a battle (hit points lost against damage dealt, both true); the tray's eight crosses to take back "Max 8" (one order each, by design).

### Round 2: a game of three, medium generated land, Neutrals: Varied, on 40fece0

| player | ended | in their own words |
|---|---|---|
| the Crown | won by land on turn 29 | "Clear and earned: I split an army, lost two provinces, took two and held exactly 16." Best moment, turns 20 to 23: "45 Clans fighters marched into my land while I slipped round and took their capital." Would not release it with: the storm forecast (all 21 fighters and the ruler lost at "likely win 24/24"); the Standings' colours; plates and numbers over names. |
| the Clans | won by land on turn 19 | "Felt earned but slightly odd: exactly 16 provinces with 52 fighters to Candlewake's 111, and no capital had fallen." Best moment: turns 18 and 19, three attacks at once and then one turn to hold on. It dragged on turns 14 to 17, moving reinforcements one province at a time. Would not release it with: End turn going through with no orders; the unreadable Standings; the siege order that says fight and no fight. |
| the Candlewake | capital stormed on turn 18, the Clans won by land on turn 19 | "The loss was earned: I threw away 16 fighters on turn 9." Best moment: "a sally shown as 2/24 became 23/24 once I ticked my ruler." "It dragged through too many panels and clicks per turn." Would not release it with: forecasts that mislead; wax over words; the abrupt ending. |


**Faults fixed** (tests in `tests/test_players_round2.gd`)

| what they met | who | now |
|---|---|---|
| "Storming: likely win 24/24" beside "Danger ... won 0 of 6"; the Clans next door relieved the fort and all 16 fighters were lost | Candlewake, Crown | (the Crown lost 21 fighters and the ruler the same way on turn 17) the storm banner, the army's card and the Plan add "likely loss if the Clans' army (~10) comes" |
| the storm banner read "Storm at end of turn", an offer that looked like an order given | Candlewake | "Storm this turn instead?" (the first-game lane's words) |
| "First contact: the Candlewake" ran off the bottom of the screen | Crown, Clans | a short line a word; the numbers are each word's hover |
| a red "Danger ... likely win, won 6 of 6" | Candlewake | "likely loss if they have as many as N", which is why it was a danger |
| the Plan said "likely win", and 4 of 6 fell | Crown | "likely win, ~4 of 6 fall" when half or more would, after the chance of losing it all |
| "won 0 of 6": whose? | Candlewake | "The 7 you have there now: likely loss, you won 0 of 6" |
| how a game of three is won, found on turn 7 in a hover | Candlewake | the first-turn guide says it |
| the announcement and the war horn's notice on top of each other | Candlewake | the notice waits for the announcement to close |
| "Merge into the Candlewake's 4th · 10 toge", "Join ... at the Long Vigi" | Candlewake | "Merge into the 4th · 10 together" |
| a long merge button made the army's card wider, over the capital | Candlewake | the button takes two lines |
| "A hire will lead the Crown's 6th", which was marching away | Crown | only armies that stay count |
| a second destination in the Armies panel was refused | Candlewake | it replaces the first |
| the build screen said 14 gold a turn and the game paid 12 | all three | the neighbours' tolls are counted |
| "1 fang_sworn" in the repeat button; price rises unexplained | Clans, Crown | names, and the heading says why |
| "BIG": the siege notice said "If you sally out: likely loss, 2 of 24" and left the ruler out without a word; with him it was 23 of 24. "I'd nearly sat there until dead." | Candlewake | both lines: without your ruler, and with |
| "close 15/24" on hover, "likely win" once clicked: the hover left out the ruler who rides with the army he leads | a first-game lane player | every forecast before the click counts him |
| a glimpsed army's hover "560 px high over the Armies panel and End turn" | Crown | who, about how many, and that a click tells the rest |
| "Vassals has given me nothing since T6", and the pennant gone without a word | Clans | the Plan says who joins, or why nobody can |
| "Clans wins" | Clans | "Clans win" |
| "Gold 322" in the bar beside "159 → 311" in the Chronicle | Crown | the Chronicle adds what sold research paid: "+11 for research" |
| "It earns them 8 gold a turn", of a side that fell the same turn | Crown | left out |
| "→ Umberweald" red in the Plan and no reason | Crown | "likely loss if rivals come" |
| "OK · Esc" closed the Chronicle and Menu slid under the next click, three times | Crown | Menu ignores a press until the pointer has moved |
| the ruler's strength reads 0 | Crown | no number for a ruler alone |
| the Standings panel: cream words on parchment, black on navy | Clans, Crown | dark again |
| "Bring the other 2" pressed twice: "Cancel order" had taken its place, and the second press took the ruler's march back | Candlewake | Cancel order stands above it always; the spot it leaves is empty |
| a hover about walls as tall as the map | Crown | the walls, the bonus and the repair; the rule is its Codex page |
| the ruler's plate over the next province, with nothing to tie it | Crown | a plate beside its army gets its line sooner |
| the end named a winner by land and not that the player's own capital had fallen | Candlewake | "You were out on turn 18." under the headline |
| the storm banner's last letters under its own frame | Crown | wide enough |
| "Siege ordered: no battle", "It fights this turn" and "Storm at end of turn" on one screen, and the sentence cut at "tick..." | Clans | "Siege ordered at X: no battle. Tick Storm now to fight." and "It marches this turn" |
| "likely win · likely l": the bad half cut off in the Armies panel | Crown | the bad half first: "likely loss if rivals come, else likely win" |
| "Player 2's province: Cobalt wash and inner border ..." on a province's plate | Clans | left out of the hover |
| the storm banner lay over names and armies | Candlewake | it takes the nearby spot that covers least |
| the news's numbers alone on a blank sea while a loaded map is still being made | seen by me | they wait for the map |
| a click on the news's list where "End turn" had moved ended a turn with no orders ("LOST A WHOLE TURN") | Clans | "End turn" never moves: it keeps its corner and the open Chronicle ends above it |
| provinces that touch on the generated land but don't border | Clans | peaks are drawn along every such border, and the refusal says "a ridge lies between, no way across" |

### Round 3: hotseat for two, and the Large interface (125%), on 516476c6

Three games: the Crown and the Clans at one computer; the Clans and the Candlewake at one computer, at 125%; the Candlewake against the computer,
at 125%. (The two shared games are still being played.)

| player | ended | in their own words |
|---|---|---|
| the Candlewake, 125% | won on turn 8, took an empty Crownkeep | "Clear, but half earned": the Crown's ruler had died fighting neutrals on turn 5, and its last army marched out and lost on the border. Best moment: "The Ever-Regent is slain", then the rush. Would not release it with: panels and hovers over what you are using at 125%; the recruit list; "a Normal computer that loses its ruler to neutrals, then leaves its walls and loses its capital by turn 8". |
| the Crown and Clans, one computer | the Crown won on turn 10, stormed Fangridge | "Clear and earned"; for the Clans "decided around T5". Best moment: "the Clans attacked with everything and found the Crown had already retreated". Dragged: "closing the same panels each turn, ordering armies one by one". |
| the Clans and Candlewake, one computer, 125% | Candlewake won on turn 10, stormed Fangridge | "Clear and neutral." "For the Clans, one battle against the shown odds decided it": all 23 and the ruler lost on turn 8 at "likely win 22/24" (`r3_clans_22_of_24.jpg`). Best moment: that storm. Turns 4 to 7 "dragged (swapping empty provinces)". |

**Faults fixed so far** (tests in `tests/test_players_round2.gd` and `tests/test_screens_fit.gd`)

| what they met | who | now |
|---|---|---|
| **with every power spent, "Lock in build" stood off the window: "Would have been stuck"** (`r3_clans_no_lock_in.jpg`) | Clans, 125% | the long lines wrap; a live check at 1280 x 720 for all three factions, which fails for all three on the older build |
| the first-game guide lay over the capital's card | Candlewake, Clans, 125% | the guide steps aside until the notice above is closed |
| the map stayed tiny after the Chronicle or a battle closed | Candlewake | it glides back to the room it has, once no button was pressed for a moment |
| the storm banner lay over the card's "Cancel order" (`r3_candle_storm_banner_over_card.jpg`) | Candlewake | a fort under the card has no banner; the card has the tick |
| a click to march opened a battle: "Watch" stood on the province | Candlewake | while a march waits for its province the marker is part of the ground |
| "This army can't reach it this turn", of an army with its march ordered | Candlewake | "This army has its march already" |
| "Playing out Turn 7" over "Turn 8 plays out"; "5uler" | Candlewake | one number; the labels stand under each other |
| "the hills was worth" | Candlewake | "were" |
| a red flag for the Crown's coming vassal on the Clans' screen, and on the wrong province | Crown and Clans at one computer | in fog a rival's vassal is not forecast |
| greyed words unreadable on brown | Clans | lighter |
| "Ending: land", and a hover that explains only the Ascension | Crown, Candlewake | both are explained |
| **the Codex opened on the last player's search: the Clans read "Storm" and garrisoned** (`r3_crown_codex_leak.jpg`) | Crown and Clans at one computer | it forgets at every handover |
| **"~2 of 31 fall", and 12 fell** (`r3_crown_2_of_31_fall.jpg`, `r3_crown_12_of_31_lost.jpg`) | Crown | replayed from the save: with the two mandates fog had hidden, the same test battles cost about 6. It now reads "mandates unseen · 2+ fall", with why on hover |
| one army, "≈1-2" on its plate and "≈3" under the province (`r3_crown_plate_1_2_badge_3.jpg`) | Crown | the plate counts the leader: "≈2-3" |
| "18 fighters" in the report, "16 fought you" on the end screen | Crown | "16 and 2 leaders fought you" |
| "The same forces met", when the enemy had fought with a mandate the Clans never saw (`r3_clans_same_forces_met.jpg`) | Clans | the report names the mandate and says it wasn't counted |
| builds "are public", and the Rulers panel: "none you know of" | both shared games | the setup screens say what fog hides |
| "Skip them" took the other player's playback away too | Crown and Clans | not offered when people share a computer |
| the storm banner lay over the Armies panel, and a click on it chose an army (`r3_crown_storm_chip_over_armies.jpg`) | Crown | no banner over that panel |
| how to win stood only in the Codex | both shared games | the first-turn guide says "Win: take Fangridge. Lose: Crownkeep falls.", and the rival's name on hover; the option is called "Ending: conquest" |
| the Plan said nothing when orders emptied the capital | Clans | "Your orders leave no army in Fangridge, with ... next to it" |
| "1 siege_ram"; "Seal in the Plan" with no orders | both shared games | the engine's name; the button follows the open page |
| "the Long Vigil (at Crownkeep)" | Candlewake | the capital's own name |

**The director's four, from round 2:** a storm with a relief army in reach leads with the risk ("risky: 24/24 alone, likely loss if the Clans'
army (~14) comes") and the danger line gives the same verdict; End turn asks once before a turn with no orders ("Don't ask again"); at most two
announcements at a turn's start, the rest in the Chronicle; the notice waits for them.

**One rule for what a forecast does not know** (the director's ask): every headline starts with `Forecast.verdict`, which adds "mandates unseen" while fog
hides a rival's whole build ("likely win 24/24, mandates unseen · 2+ fall"), on the card, the banner, the Plan and the fort panel. A relief army
already leads with "risky". The mark is set in one place (`Forecast.mark_hidden_build`); no odds changed.

**"Wrong units because the recruit list moves" (three players in two rounds): explained.** Nothing in the list moves: a live window was watched
frame by frame through purchases. Two of a player's pictures, six seconds apart with no input between them, show the wheel's scroll arriving late
on this slow machine. What was real: at 125% the opened list showed the banner and a help line and hardly a unit. While recruiting, the card
leaves its banner out. (My first fix scrolled to the list two frames late, and slid the rows from under two of round 5's players; it is gone.)

**Seen on screen after the fixes:** `r3_after_mandates_unseen_hover.jpg` (the Crown's turn 10, from the player's save), `r3_after_codex_forgets.jpg`,
`r3_after_recruit_opens_at_list.jpg`, `r3_after_lock_in_125.jpg`, `r3_after_storm_banner_125.jpg`, `r3_after_banner_beside_armies_125.jpg` (which showed one more: the storming army listed as
"No orders"; it now says "Storm" and is not counted as idle).

### Round 4: the pickers that are off by default, on 2e7b9a70

The Crown: Casters, Landmarks, Two tracks, a medium generated land. The Clans: Casters, Landmarks, Upkeep, the Twin Isle. The Candlewake: the
Reaping harvest, the Ascension ending, a medium generated land. (This build has the Ascension of before the ending lane's "sleep until turn 20".)

| player | ended | in their own words |
|---|---|---|
| the Clans | won on turn 8, stormed Crownkeep | "Very clear. The last battle felt earned. The war less so, because free provinces had decided it by about turn 4." Best moment: "won 0 of 24" becoming "24/24" after "Bring the other army". Casters: "She never fought." Upkeep: "almost invisible". |
| the Crown | won on turn 14, stormed Fangridge | "The deciding battle felt earned, but my land didn't" (16 provinces to 1). Best moment: the forecast gave 6 in 24, so it gathered 33 instead, "the enemy attacked with 29 and lost them all". A siege waited out at Otterwatch: "clear, but an anticlimax", the garrison slipped away. "Ordering armies one by one dragged." |
| the Candlewake | won on turn 15 by Ascension | "Clear and earned, but safe": the countdown was "always visible", "flat in the middle", tense on the last turn. "I could start on turn 7": that build is from before the Noonmarks sleep until turn 20. Worst: turn 9, all 13 lost at "likely win 24/24" (`r4_candle_24_of_24.jpg`, `r4_candle_all_13_lost.jpg`). |

**Faults fixed so far** (tests in `tests/test_players_round4.gd`)

| what they met | who | now |
|---|---|---|
| "Ascension: I Needs Rulers.and alone does not win." (`r4_clans_ending_garbled.jpg`) | all three | whole sentences |
| "Oath of the Writ: 0 of 40, done turn 8" over "Fealty: 3 of 13" (`r4_crown_oath_both_currencies.jpg`) | Crown | an Oath paid in deeds is counted in them, never in research turns |
| every landmark's news said "the Noonmark" | Crown, Clans | its own name |
| a spell card said "Closed for the rest of the game" and "research that" | Crown | "Not researched here" |
| "+1 morale, not a commander's +2", then "+2 morale" | Crown, Clans | +1 in both |
| "Needs any 0 ordinary nodes"; "+1 of your deed currency"; "Packmoth er"; cut research lines; a white heading on cream | Crown, Clans | corrected; two lines where the page has the room |
| the gold hover ran off the bottom of the screen (`r4_clans_gold_hover_too_tall.jpg`) | Clans | cut to the sum; the rules are in the Codex |
| "about 10" on the card, "≈13" on the map | Clans | "8-12 and 3 leaders" |
| "Rough strength: 76" unchanged over half-empty bars | Clans | "76 when healed" |
| "next turn 135" where the numbers give 136 | Clans | "(1 more for upkeep)" |
| the battle's Why tab dark on dark; an empty strip on the card of an army with its march | Clans | the tab's own ink; no strip |
| **one army: "Likely loss 1/24 if the Clans' ~3 come too"; a second joined it, and it read "likely win 24/24"; all 13 fell** | Candlewake | replayed from the save: with the neighbours the rounded count still won (20 of 24), so nothing was said; against what was there, 0 of 24. The neighbours are now tested at the most that was glimpsed too, and the card and the Plan lead with it. Seen on that same turn: `r4_after_neighbours_card.jpg`, `r4_after_neighbours_plan.jpg` |
| "the enemy broke and fled", read by the one who broke (`r4_candle_enemy_broke.jpg`) | Candlewake | the loser by name |
| "a Noonmark you hold" of one not held | Candlewake | the ending lane had already changed it |
| **"Engines going with them: 0 of 3" read as "the army marches without its rams"** (`r4_crown_engines_0_of_3.jpg`) | Crown, rounds 2, 3 and 4 | "3 engines march with this army. To split off or send: 0" |
| "Swore no Oath" over a list with the Oath of the Writ; two researches listed twice (`r4_crown_swore_no_oath.jpg`) | Crown | the road it became; each step once |
| the storm banner over the top row and the rivals' plaque (`r4_crown_storm_chip_over_topbar.jpg`) | Crown | it stays under them |
| "research Sunlance in the Magic tab", where nothing can be researched in this mode | Crown | names the road steps that teach a spell |
| "line up two or three", with no Queue button until one is chosen | Crown | says to press Research first, then Queue |

**Fixed after round 4, at the director's word:** in Two tracks a research chosen the same turn threw the Oath out ("the two tracks behave like
one"). There is now one order for each, and each replaces only its own kind, through the order book, the turn and a replay.

**Still open from round 4:** the build screen's income leaves out a neighbour's toll (14 there, 12 in play; the gold hover names the toll); King's Roads and King's
Highways are two names for one thing; the help of Two tracks opens the page of Deep.

### Round 5: a long game of three, a siege game, a default game, on 17818046

The Crown: the large land for three, Long pace, no Sworn Vassals. The Clans: a medium land, strong levies, no Sworn Vassals. The Candlewake: the
default game.

| player | ended | in their own words |
|---|---|---|
| the Crown | won by land on turn 19 | "Very clear. Earned against the Clans, but early: Candlewake still had 78 fighters to my 81 and I had barely fought them." Best: turns 8 to 14, warned by the war horn, holding out for Living Iron, then retaking Mosswood without loss. "From turn 14 nearly every attack read 24/24, so odds stopped being a decision." It meant to run past turn 30 and did not. |
| the Clans | won on turn 18, took Crownkeep through the breach | "Clear, and earned in part: I out-built him, but his King marched 25 fighters away while I besieged his capital." Best: "the walls of Crownkeep dropping on the promised date while his King ran for my land." Dragged: "ordering 6-7 armies one by one, and recruiting from a list that jumps." It was never besieged, so nobody has yet played the defender of a siege. |
| the Candlewake | lost on turn 25, the Long Vigil stormed | "Clear. Half earned: I marched my main army away and they stormed the capital. My mistake, but the Plan warned only about the province I was leaving." Fun on turns 1 to 9 and 19 to 25; best: "bands of 1-4 men lifting income from 37 to 69 while a 50-strong army chased them." Turns 10 to 18 dragged: "likely loss" every turn "with no hint of what would fix it". |

**Faults fixed so far** (tests in `tests/test_players_round5.gd`)

| what they met | who | now |
|---|---|---|
| **the ruler left the nine it led for three new knights, in front of the enemy** | Crown | armies were ordered by the letters of their names, so the 10th came before the 3rd; by number now, as the rule says |
| three Plan lines that all read "→ Thistlemead · turn 4 · likely win" (`r5_crown_plan_no_army_names.jpg`) | Crown, Candlewake | "3rd → Thistlemead ..." |
| the Recruit list jumps after it opens: "I got 4 Tuskers" aiming at a commander, twice | Clans | my own round 4 fix did it; gone since 3776adfa (their build, 17818046, still had it) |
| **no screen said how long a siege takes for all the armies sent**: the hover said 6 turns for one, all seven took 1 | Clans | "besiege, 6 turns" on every Plan line (`after_r5_siege_plan.jpg`), "walls 6, down in 6 turns" on the march card, counted for all of them together |
| the Plan said "besiege"; "Close 12/24" if the rivals come was in its hover (`r5_clans_plan_only_besiege.jpg`) | Clans | the risk is in the line, first |
| a neutral keep: "Walls 6 of 6, +4 defense if stormed", and a siege engine bought for it; its walls give the Free Holds nothing (`r5_clans_neutral_keep_walls.jpg`) | Clans | "no use to the Free Holds; +4 once owned" (`after_r5_neutral_keep.jpg`), and the hover says no engines are needed |
| at walls 0: "Not storming: the walls drop while you wait" (`r5_clans_walls_zero_drop.jpg`) | Clans | "Walls down: the battle comes this turn" |
| "Your ruler never goes along", and he did, leading one of the armies sent | Clans | says when he goes, and who he leads |
| a hover cut in mid-sentence, "the rest is in the Codex", where it is not (`r5_clans_siege_hover_cut.jpg`) | Clans | ends on a whole sentence and says it is cut short |
| **"Crownkeep falls", the winning moment, shown over Tansyhold** (`r5_clans_crownkeep_falls_elsewhere.jpg`) | Clans | the camera cuts to a fort that is breached or falls off screen (`after_r5_crownkeep_falls.jpg`) |
| **52 of the Crown stood two turns from the capital and nothing said so; it fell on the next turn but one** (`r5_candle_no_capital_warning.jpg`) | Candlewake | a fault in the warning itself: with an army of the player's in the province next to the capital its test battle could not be set up, and it said nothing. Replayed from the save, it now says "The Crown can reach the Long Vigil, your capital, in 2 turns with about 51 fighters ... likely loss", and a danger stands above the orders in the Plan (`after_r5_capital_warned.jpg`) |
| one danger, two answers side by side: "likely loss if they have as many as 13" and "likely win, won 5 of 6" (`r5_candle_one_danger_two_answers.jpg`) | Candlewake | the card leads as the notice does |
| "Danger at Wildmoor" stayed in the Plan with everyone ordered out of Wildmoor | Candlewake | it goes when the last army there has its march; the capital's never does |
| the Menu said "The game is over" while the last turn still played; a ruler alone: "rough strength 0" | Candlewake | "The turn is still playing out"; no strength where there are no troops |
| "Deep Wake (held 11 turns)" on turn 6 | Candlewake | "held from the start" |
| "10 gold more: you pay 2 already"; "Needs 1 more nodes" | Clans | "10 gold dearer, as you have 2"; "Needs 1 more node" |

Not looked at on screen, checked by tests or by reading only: the Menu's words during the last turn, the ruler's row in the Armies panel, the one
danger with one answer, the banner "Walls down: battle this turn".

**Still open, texts:** hovers of 12 to 35 lines (the research order, the fort panel, a plate, the Recruit row, which names the rival's ruler), and an Armies
row's hover lies over its own "March to" buttons; wax drips over words; hovering a province during
a battle's playback gives its result away.

**Still open:** after a battle's viewer closes, the map comes back small with its labels piled up; the gold Watch buttons drift from their battles when zoomed
out; a click on the map meant for land can land on the storm banner (it says what it switched, and one click takes it back); the Wallbreakers have no
portrait; "Defence: ..." is cut off on its button in the setup.

**Still open, on the 2D map** (the player changed to it for speed): Watch covers names and counts, a fort's "Storm" label stands on its neighbour,
the capital's name is under the top buttons, the Armies panel hides the east of the land.

### Round 6: a siege to defend, and a long game, on f6442f52

Two players, for the two things nobody had met. The build is from before the computer-player lane's changes (0ae4e433), so what they say of the
computer is of the older one.

**The siege** was staged: a round 5 game cut back to turn 6, the Crown's king and main army put at the walls of the Clans' capital, 15 inside, the
ruler and 10 more two moves away. In a dry run a player who does nothing loses on turn 8. It is not counted in the tables above: it began on turn 6.

| player | ended | in their own words |
|---|---|---|
| the Clans, besieged | saved the capital on turn 7, won on turn 15, stormed Crownkeep | On turn 6 it knew "at once" what was at stake and its three choices. "Tense in a good way, and fair. The confusing part was numbers disagreeing between screens, not the rules." Best: "4/24 becoming 24/24 with one button", and trapping the king in its own keep. |
| the Candlewake, long game | won by land on turn 15 | "Very clear", "half earned": no capital had fallen. "Turns 9-14 dragged in the clicking, not the thinking." Past turn 30 is still unseen. |

| what they met | who | now |
|---|---|---|
| **one relief battle, three forecasts**: the march "likely win", the garrison's sallies "likely loss, won 0 of 24" under it, the fort panel "won 14 of 24" (`r6_clans_plan_contradicts.jpg`) | Clans | one battle, one forecast: all the armies marching in, with the garrison (`after_r6_one_battle.jpg`) |
| 3 power into Drilled Ranks, which counts this turn, and the fort panel's odds did not move | Clans | the panel, the storm banner and the besieger's card fight with it |
| "If they storm this turn: likely win 17/24", read as the enemy's odds | Clans | "You, if they storm this turn: likely win 17/24" |
| "your armies at Nettlefield, Nettlefield and Nettlefield" | Clans | "your 3 armies at Nettlefield" |
| "Pick what to research" every turn with a finished path | Clans | says the path is complete and that spells are in Magic; it still rings while spells are left |
| "Room for 3 more now: Mosswatch has taken 3 of its 3 recruits" | Candlewake | "Room for 3 more now. After that: ..." |

**Still open from round 6:** the besieged Clans' clicks on "Storm this turn instead?" did not show until the
mouse moved, three times, and a second click took the storm back; replayed from its save with a still mouse, the banner changed within a second, so I could
not reproduce it and nothing was changed;
the order tray's names shrink to bare arrows at 16 orders; the Plan's "next turn" gold leaves out land that is
about to join (said 45, got 64); after "Bring the others" the camera moves under the pointer; no forecast says the ruler may fall in a won battle; a rival who
walks away from a forecast battle is never mentioned; a plate's flag stands far from its army on the small map; a map hover stayed over the end screen, once.
