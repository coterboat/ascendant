# Cloud run 2026-12-23: fresh players on the play branch

Branch `claude/ascendant-players-1223`, started from `claude/ascendant-play-1222` at 558776e. A round is three agents, one per faction,
who have never seen the game, its code or an earlier round. Each plays one whole game through the real window (Xvfb, real mouse and keys,
screenshots) and reports. Then the findings are sorted: faults are fixed here, design questions go to Alex, the rest is noise.

## For Alex

(filled in as the rounds come in)

## How it is run

`tools/qa/play/play.sh` (there since ticket 17) drives the window; `tools/qa/play/player.sh` is new: several steps a call, for one session,
so a player is given a command and never the repository. The build being played is a separate git worktree, so fixes cannot change a game in progress.

**For the record:** 21 newcomer rounds were played on earlier builds (`docs/newcomer/`, the last on 12-22 before the play branch was
merged). What nobody had played is this merged build.

**What this method cannot see:** the renderer is software here (a few frames a second, trees as white dots), there is no sound, and the
players are agents reading still pictures: they judge words, layout, rules and rhythm, not motion or feel.

## Rounds
