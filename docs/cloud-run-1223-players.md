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
4. **Pictures that are missing**: the Tallow Stag shows "Ta" in a box (`r1_tallow_stag_placeholder.jpg`), and the three hired commanders of a
   faction share one face (`r1_three_commanders_one_picture.jpg`).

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
| the Crown | (still playing when this was written) | |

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

**Left as they are, with why:** the final storm is not shown before the result screen (the ending lane has that screen tonight); "lost 17" beside "dealt
25" in a battle (hit points lost against damage dealt, both true); the tray's eight crosses to take back "Max 8" (one order each, by design).
