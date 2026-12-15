# tools/qa/play: a newcomer plays the real game

The monkey (`tools/qa/monkey.gd`) finds crashes; it can't tell you that a first-time player is lost. This folder is for the other
half: someone who has **never read the source or a manual** plays a whole game in the real window and writes down what confused
them, what broke and what was dull, with screenshots. That report is the bug list, ahead of new features.

The player can be a person or an agent. An agent gets only `play.sh` (a mouse, a keyboard and a camera on a virtual display) and the
persona brief in `NEWCOMER.md`; it must not open anything else in the repo.

## Run a session by hand (Linux, no GPU needed)

Needs `Xvfb`, `xdotool` and ImageMagick's `import` (or `scrot`); Godot 4.5.1 as `$GODOT`, `godot451` or `godot`. Import once
(`godot --headless --path . --import`).

```sh
tools/qa/play/play.sh start --session=alice             # the title screen; the session's user folder (new: first-game guide on)
tools/qa/play/play.sh shot title --session=alice        # prints the PNG's path: look at it
tools/qa/play/play.sh click 800 409 --session=alice     # window pixels, 1600x900 by default (--size=1280x720 at start)
tools/qa/play/play.sh move 640 300 --session=alice      # hover; wait a second, then shot, to read a tooltip
tools/qa/play/play.sh key Escape --session=alice
tools/qa/play/play.sh errors --session=alice            # ERROR / SCRIPT ERROR lines Godot printed so far
tools/qa/play/play.sh stop --session=alice
```

Everything lands in `/tmp/ascendant-play/<session>/` (`ASCENDANT_PLAY_DIR` to move it): `shots/`, `actions.log` (every action, timed),
`godot.log` (the last run's is kept as `godot.log.1`), and `userdata/` (the session's own saves and settings; the player's real ones
are never touched).

**A round survives a crash or a machine restart.** `start` keeps the session's `userdata/`, so its saves and settings are still there:
run `start` again with the same `--session` and the title offers **Continue** (the game saves itself at the start of every turn; Load
game lists the last three autosaves and any saves made from the Menu). Only `start --fresh` empties the folder, for a new player.
(Until ticket 17 every `start` made a fresh folder unless given `--resume`, which is how round 14 lost its 30-turn game after a
restart; `--resume` is still accepted and changes nothing.) On this build box `/tmp` is on the disk and outlived the restart; if
yours clears `/tmp` at boot, point `ASCENDANT_PLAY_DIR` at a folder that stays. `tools/qa/play/restart_check.sh` shows it end to
end: a turn played and sealed, the game and its display killed as a restart does, `start` again, Continue, the save loaded.

The renderer is software when there's no GPU: a few frames a second, and an end of turn with a battle takes tens of seconds. Wait
and shoot again rather than clicking twice.

## Run a newcomer agent

Give a fresh agent (one that has seen nothing of the code) the brief in `NEWCOMER.md` with `SESSION` and `OUT` filled in. It plays
start to finish and writes `OUT/report.md` with its shots. Use a fresh agent for every round: one that has learned the game is no
longer a newcomer. Give every round its own `SESSION` too (a new name is a new user folder, so a new player; reusing a name keeps
that round's saves and settings), or `start --fresh` it once yourself before the agent begins. Then:

1. Read the report and **look at its shots** yourself.
2. Turn each finding into a fix (or an issue), worst first: crashes and errors, then anything that stopped or misled the player,
   then what was dull or ugly.
3. After the fixes, run a new agent with the same brief and compare.

Keep at most two Godot processes at once on a 4-core box (a session is one).
