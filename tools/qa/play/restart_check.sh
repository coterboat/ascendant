#!/usr/bin/env bash
# tools/qa/play/restart_check.sh: shows that a play.sh round survives a machine restart (ticket 17; newcomer round 14 lost its
# 30-turn game when `start`, after a restart, made a fresh user folder). Through play.sh only, in the real window:
#   1. start a new session (--fresh) and shoot the title (a new player: no Continue);
#   2. Quick start, wait for the map, End turn, Seal the orders (the Plan opens first in a first game), and wait for turn 2;
#   3. list the session's saves (the game saves itself at the start of every turn: an autosave for turn 2 must be there);
#   4. kill Godot and its display with SIGKILL, leaving their pid files behind, as a restart does;
#   5. `start` again, with no flag, and shoot the title (Continue, after the fix);
#   6. Continue, and shoot the game it loads (turn 2).
# Prints each step and the shots' paths, and ends with RESTART_CHECK OK or RESTART_CHECK FAILED <why>.
#
#   tools/qa/play/restart_check.sh [SESSION]        (default session "restartcheck"; ASCENDANT_PLAY_DIR as play.sh)
#   PLAY=/path/to/another/play.sh tools/qa/play/restart_check.sh    to run an older play.sh the same way
# Coordinates are the 1600x900 window's. Two Godot processes at most on a 4-core box: this is one.
set -u

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
PLAY="${PLAY:-$ROOT/tools/qa/play/play.sh}"
S="${1:-restartcheck}"
DIR="${ASCENDANT_PLAY_DIR:-/tmp/ascendant-play}/$S"
SAVES="$DIR/userdata/godot/app_userdata/Ascendant/saves"
p() { "$PLAY" "$@" --session="$S"; }
say() { echo "== $*"; }
fail() { echo "RESTART_CHECK FAILED $*"; p stop >/dev/null 2>&1; exit 1; }

say "1. a new session"
p stop >/dev/null 2>&1
p start --fresh | tail -1
p wait 4
p shot before_restart_title
say "2. Quick start, one turn: End turn, then Seal"
p click 800 525   # Quick start, the third button on a title with no Continue
p wait 45         # the map is raised in software: give it time
p shot t01
p click 1488 856  # End turn
p wait 4
p shot t01_plan
p click 1388 866  # Seal the orders · End turn (the Plan opens first in a first game)
p wait 40
p key space       # skip the turn's playback
p wait 8
p shot t02
say "3. the saves after one turn"
ls -l "$SAVES" 2>/dev/null || fail "no save folder at $SAVES"
ls "$SAVES" | grep -q '^auto_' || fail "no autosave after a turn"
say "4. kill the game and its display, as a restart does (their pid files stay)"
kill -9 "$(cat "$DIR/godot.pid")" "$(cat "$DIR/xvfb.pid")" 2>/dev/null
sleep 2
ls "$DIR"
say "5. start again"
p start | tail -1
p wait 4
title="$(p shot after_restart_title)"
echo "$title"
ls "$SAVES" | grep -q '^auto_' || fail "the saves are gone after start"
say "6. Continue"
p click 800 379   # Continue, the first button when there is a save
p wait 45
p shot after_restart_continue
p stop
echo "RESTART_CHECK OK (saves kept: $(ls "$SAVES" | tr '\n' ' '))"
