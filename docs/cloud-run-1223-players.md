# Cloud run 2026-12-23: fresh players on the play branch

Branch `claude/ascendant-players-1223`, started from `claude/ascendant-play-1222` at 558776e. A round is three agents, one per faction,
who have never seen the game, its code or an earlier round. Each plays one whole game through the real window (Xvfb, real mouse and keys,
screenshots) and reports. Then the findings are sorted: faults are fixed here, design questions go to Alex, the rest is noise.

## For Alex

Questions only you can answer. Each has the player's words and a picture (all in `docs/cloud-run-1223-players-shots/`).

1. **One bad battle on turn 1 can end the Candlewake's game.** The hover said "likely win 23/24" for the starting army and the ruler
   together; the one time in 24 came up, and everything was gone on turn 1. "Felt like a slap." They lost on turn 7. Picture:
   `r1_candle_t2_all_lost.jpg`. Choices: leave it (it was a real 1 in 24), make the first neutral garrisons softer, or let a beaten army
   of the opening turns come home with a few fighters. No rule was touched.
2. **The computer's Clans had 8 provinces to the player's 2 on turn 4, and 10 of 14 on turn 5**, on Normal, partly from Sworn Vassals
   (a free province a turn). "Already feels lost." Picture: `r1_candle_t4_eight_to_two.jpg`. Is that pace what Normal should be for a first game?
3. **The top bar tells the result before the replay shows it**: income jumps, "0 mages" when your ruler falls. All three players noticed.
   Picture: `r1_top_bar_gives_away.jpg`. Should the plaque keep last turn's numbers until the playback ends?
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
