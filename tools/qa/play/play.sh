#!/usr/bin/env bash
# tools/qa/play/play.sh: drive the real game window by hand, for a play-tester who never reads the source (a person, or an
# agent given only this script). It runs Godot windowed on its own virtual X display (Xvfb) with the session's own user folder
# (the first start: no settings, no saves, so the first-game guide shows, as for a new player), and gives you a mouse, a keyboard
# and a camera.
#
#   tools/qa/play/play.sh start [--session=NAME] [--size=1600x900] [--fresh] [-- extra godot args]   start the game (waits for
#                                              the window). It keeps the session's user folder (its saves and settings), so after
#                                              a crash or a machine restart `start` again and the title offers Continue. --fresh
#                                              empties it first (a new player again). (--resume, from before, is the default now.)
#   tools/qa/play/play.sh shot [NAME]          save a screenshot, prints its path (PNG, the window's size)
#   tools/qa/play/play.sh click X Y [right|double]   move to X,Y (window pixels) and click (left by default)
#   tools/qa/play/play.sh move X Y             move the mouse (hover: wait ~1 s then shot to see a tooltip)
#   tools/qa/play/play.sh drag X1 Y1 X2 Y2     press at X1,Y1, move to X2,Y2 in steps, release
#   tools/qa/play/play.sh scroll X Y up|down [N]   turn the wheel N notches (default 3) over X,Y
#   tools/qa/play/play.sh key KEY [KEY...]     press keys (xdotool names: Escape, Return, space, F1, Tab, a, ctrl+s ...)
#   tools/qa/play/play.sh hold KEY SECONDS     hold a key down (camera pan with w/a/s/d or arrows)
#   tools/qa/play/play.sh type "TEXT"          type text into the focused box
#   tools/qa/play/play.sh wait SECONDS         let the game run (the renderer is software: give turns and battles time)
#   tools/qa/play/play.sh alive                prints "alive" or "dead" (and the last log lines when dead)
#   tools/qa/play/play.sh errors               every ERROR / SCRIPT ERROR line Godot printed so far, with counts
#   tools/qa/play/play.sh stop                 close the game and the display
#
# Every action is appended to $DIR/actions.log with a timestamp; shots land in $DIR/shots/. $DIR is
# ${ASCENDANT_PLAY_DIR:-/tmp/ascendant-play}/NAME (NAME defaults to "default"); pass --session=NAME to every command when several
# sessions run at once (each gets its own display). Godot: $GODOT, else godot451, else godot on the PATH.
# A machine restart kills the game and the display but leaves $DIR (here /tmp is on the disk, not in memory: round 14's folder
# outlived the restart): the session's pid files are then stale, and `start` and `stop` only trust a pid that is still the
# session's own Godot or Xvfb. The last run's godot.log is kept as godot.log.1.
# Rendering is software (llvmpipe) when there's no GPU: expect 2 to 10 frames a second; wait after every click.
set -u

ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GODOT="${GODOT:-$(command -v godot451 || command -v godot)}"
BASE="${ASCENDANT_PLAY_DIR:-/tmp/ascendant-play}"
SESSION="default"
SIZE="1600x900"
FRESH=0
ARGS=()
CMD="${1:-}"; shift || true
REST=()
while [ $# -gt 0 ]; do
	case "$1" in
		--session=*) SESSION="${1#*=}" ;;
		--size=*) SIZE="${1#*=}" ;;
		--fresh) FRESH=1 ;;
		--resume) ;;  # the default since ticket 17: start keeps the session's user folder
		--) shift; ARGS=("$@"); break ;;
		*) REST+=("$1") ;;
	esac
	shift
done
DIR="$BASE/$SESSION"
mkdir -p "$DIR/shots"
log() { printf '%s %s\n' "$(date +%H:%M:%S)" "$*" >> "$DIR/actions.log"; }
disp() { cat "$DIR/display" 2>/dev/null; }
need_display() {
	if [ ! -f "$DIR/display" ]; then echo "play: no session '$SESSION' (run start first)" >&2; exit 64; fi
	export DISPLAY="$(disp)"
	# No window manager on Xvfb: give the game the keyboard and pointer focus, or its first click is lost.
	local w; w="$(win)"; [ -n "$w" ] && xdotool windowfocus "$w" 2>/dev/null
}
win() { DISPLAY="$(disp)" xdotool search --pid "$(cat "$DIR/godot.pid")" 2>/dev/null | tail -1; }
# True when pid file $1 names a live process whose command line contains $2. After a machine restart the file is stale and its pid
# may belong to something else by now: never trust (or kill) it then.
ours() { [ -f "$1" ] && grep -qa -- "$2" "/proc/$(cat "$1")/cmdline" 2>/dev/null; }
pid_alive() { ours "$DIR/godot.pid" "$(basename "$GODOT")" && kill -0 "$(cat "$DIR/godot.pid")" 2>/dev/null; }
# xdotool works in screen pixels; the window sits at the screen's top left (Xvfb has no window manager), so window = screen.
settle() { sleep "${1:-0.4}"; }

case "$CMD" in
start)
	if pid_alive; then echo "play: session '$SESSION' already running (stop it first)"; exit 0; fi
	W="${SIZE%x*}"; H="${SIZE#*x}"
	# The session's user folder is kept (its saves and settings: after a crash or a machine restart the title offers Continue);
	# --fresh empties it (no settings, no saves: a new player). Ticket 17: round 14's 30-turn game was lost when `start`, after a
	# restart, made a fresh folder. A display or game left over from before a restart is not running: forget its files.
	if [ "$FRESH" = 1 ]; then rm -rf "$DIR/userdata"; fi
	mkdir -p "$DIR/userdata"
	if [ -d "$DIR/userdata/godot/app_userdata" ]; then kept="kept"; else kept="new"; fi
	ours "$DIR/xvfb.pid" Xvfb && kill "$(cat "$DIR/xvfb.pid")" 2>/dev/null
	rm -f "$DIR/godot.pid" "$DIR/xvfb.pid" "$DIR/display"
	[ -f "$DIR/godot.log" ] && mv -f "$DIR/godot.log" "$DIR/godot.log.1"
	# A free display number: 90 + a hash of the session name, stepping on while one's taken.
	n=$((90 + $(printf '%s' "$SESSION" | cksum | cut -d' ' -f1) % 50))
	while [ -e "/tmp/.X11-unix/X$n" ] || [ -e "/tmp/.X$n-lock" ]; do n=$((n + 1)); done
	Xvfb ":$n" -screen 0 "${W}x${H}x24" -nolisten tcp >"$DIR/xvfb.log" 2>&1 &
	echo $! > "$DIR/xvfb.pid"
	echo ":$n" > "$DIR/display"
	sleep 1
	export DISPLAY=":$n"
	(cd "$ROOT" && XDG_DATA_HOME="$DIR/userdata" XDG_CONFIG_HOME="$DIR/userdata" exec "$GODOT" --path . \
		--resolution "${W}x${H}" --position 0,0 --audio-driver Dummy "${ARGS[@]}") >"$DIR/godot.log" 2>&1 &
	echo $! > "$DIR/godot.pid"
	log "start display=:$n size=$SIZE godot=$GODOT user folder=$kept args=${ARGS[*]:-}"
	for _ in $(seq 1 120); do
		if ! pid_alive; then echo "play: Godot exited at start"; tail -20 "$DIR/godot.log"; exit 1; fi
		if [ -n "$(win)" ]; then break; fi
		sleep 1
	done
	sleep 8
	echo "started session '$SESSION' on :$n (${SIZE}); dir $DIR; user folder $kept$([ "$kept" = kept ] && echo ' (saves and settings from before)')"
	;;
shot)
	need_display
	name="${REST[0]:-shot}"
	f="$DIR/shots/$(date +%H%M%S)_${name//[^A-Za-z0-9_-]/_}.png"
	import -window root "$f" 2>/dev/null || scrot -o "$f"
	log "shot $f"
	echo "$f"
	;;
click)
	need_display
	x="${REST[0]}"; y="${REST[1]}"; how="${REST[2]:-left}"
	xdotool mousemove "$x" "$y"; settle 0.25
	case "$how" in
		right) xdotool click 3 ;;
		double) xdotool click --repeat 2 --delay 80 1 ;;
		*) xdotool mousedown 1; sleep 0.08; xdotool mouseup 1 ;;
	esac
	log "click $x $y $how"; settle
	;;
move)
	need_display
	xdotool mousemove "${REST[0]}" "${REST[1]}"; log "move ${REST[0]} ${REST[1]}"; settle
	;;
drag)
	need_display
	x1="${REST[0]}"; y1="${REST[1]}"; x2="${REST[2]}"; y2="${REST[3]}"
	xdotool mousemove "$x1" "$y1"; settle 0.25; xdotool mousedown 1; settle 0.25
	for i in 1 2 3 4 5 6 7 8; do
		xdotool mousemove $((x1 + (x2 - x1) * i / 8)) $((y1 + (y2 - y1) * i / 8)); sleep 0.12
	done
	settle 0.3; xdotool mouseup 1
	log "drag $x1 $y1 -> $x2 $y2"; settle
	;;
scroll)
	need_display
	x="${REST[0]}"; y="${REST[1]}"; dir="${REST[2]:-down}"; nn="${REST[3]:-3}"
	b=5; [ "$dir" = up ] && b=4
	xdotool mousemove "$x" "$y"; settle 0.2
	for _ in $(seq 1 "$nn"); do xdotool click "$b"; sleep 0.1; done
	log "scroll $x $y $dir $nn"; settle
	;;
key)
	need_display
	for k in "${REST[@]}"; do xdotool key "$k"; sleep 0.2; done
	log "key ${REST[*]}"; settle
	;;
hold)
	need_display
	xdotool keydown "${REST[0]}"; sleep "${REST[1]:-1}"; xdotool keyup "${REST[0]}"
	log "hold ${REST[0]} ${REST[1]:-1}"; settle
	;;
type)
	need_display
	xdotool type --delay 60 "${REST[*]}"; log "type ${REST[*]}"; settle
	;;
wait)
	sleep "${REST[0]:-2}"; log "wait ${REST[0]:-2}"
	;;
alive)
	if pid_alive; then echo alive; else echo dead; tail -30 "$DIR/godot.log"; fi
	;;
errors)
	grep -E 'ERROR|SCRIPT ERROR|signal [0-9]+|handle_crash' "$DIR/godot.log" | sed 's/\x1b\[[0-9;]*m//g' | sort | uniq -c | sort -rn | head -40
	;;
stop)
	pid_alive && kill "$(cat "$DIR/godot.pid")" 2>/dev/null
	sleep 2
	pid_alive && kill -9 "$(cat "$DIR/godot.pid")" 2>/dev/null
	ours "$DIR/xvfb.pid" Xvfb && kill "$(cat "$DIR/xvfb.pid")" 2>/dev/null
	rm -f "$DIR/godot.pid" "$DIR/xvfb.pid" "$DIR/display"
	log "stop"; echo "stopped '$SESSION'"
	;;
*)
	sed -n '2,29p' "$0"; exit 64
	;;
esac
