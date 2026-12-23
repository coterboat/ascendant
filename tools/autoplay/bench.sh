#!/usr/bin/env bash
# The balance bench: the fixed-seed computer-against-computer batch every AI or balance change is judged on, before and after.
#   tools/autoplay/bench.sh OUTDIR [3w] [pairs] [habits] [diag]      (default: 3w pairs)
#   3w     60 games of three on Noonfork, seeds 1-60 (three_way.gd), in slices of 5 games
#   pairs  the six two-seat cells, seeds 1-30 each (pairs.gd), in slices of 10 seeds
#   habits habit_count.gd over the same games of three: gates opened, sieges left, seat-turns sat at home
#   diag   length_diag.gd's phase split of the same games of three (stand-off share)
# Env: GODOT (the binary), JOBS (processes at once, default 4), GAMES3 (60), SEEDS2 (30), SEED (1), SEED2 (1), CELLS (the
# two-seat cells to play, e.g. "kingdom>candlewake candlewake>kingdom"; default all six), ASCENDANT_AI (the capital guard:
# "off", "guard", "guard_even"; unset, as the game ships) and ASCENDANT_LANDPLAY (the race for land: "off" is 12-21's play, "hold").
# ASCENDANT_BUILDS=tithes: the Clans' two weak presets also take Heavy Tithes; moot: AIPlayer.CLANS_PLAY_MOOT (both off as shipped).
# ASCENDANT_MAP=new plays every game on a new land made from its seed; ASCENDANT_LAND=1 plays games of three with the win by land.
# ASCENDANT_PACE: the pace the games play (data/pace.gd: quick, standard, long). Unset, the bench plays the new game screen's default
# (standard); ASCENDANT_PACE=quick replays every bench row from before paces (12-22 and earlier).
# 12-22: ASCENDANT_NEUTRALS=varied|shuffled plays every game with that set of neutral holders (NeutralData); ASCENDANT_MAP3=highnoon
# plays the games of three on that map instead of Noonfork. tools/autoplay/prize_stats.py reads when the prize provinces fell.
# Each slice is its own process writing its own file, so a run can be stopped and resumed (finished slices are skipped) and the
# reports (OUTDIR/three_way.md, OUTDIR/pairs.md, OUTDIR/diag.md) do not depend on how the slices were scheduled.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "${TREE:-$HERE/../..}"   # TREE: another checkout to play (a worktree of an older commit), with this script's own tools
OUT="${1:?usage: bench.sh OUTDIR [3w] [pairs] [habits] [diag]}"; shift
WHAT="${*:-3w pairs}"
GODOT="${GODOT:-/opt/godot/Godot_v4.5.1-stable_linux.x86_64}"
CELLS="${CELLS:-kingdom>beasts beasts>kingdom kingdom>candlewake candlewake>kingdom beasts>candlewake candlewake>beasts}"
JOBS="${JOBS:-4}"; GAMES3="${GAMES3:-60}"; SEEDS2="${SEEDS2:-30}"; SEED="${SEED:-1}"; SEED2="${SEED2:-1}"
export ASCENDANT_PACE="${ASCENDANT_PACE-standard}"   # PaceData.DEFAULT
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
CMDS="$OUT/cmds.txt"; : > "$CMDS"
G="$GODOT --headless --path . -s"
for w in $WHAT; do
  case "$w" in
    3w)
      for ((k = 0; k < GAMES3; k += 5)); do
        f="$OUT/3w_$(printf %02d $k).jsonl"
        echo "[ -f $f.done ] || { rm -f $f; $G tools/autoplay/three_way.gd -- --games $GAMES3 --seed $SEED --from $k --to $((k + 5)) --jsonl $f > $f.log 2>&1 && touch $f.done; }" >> "$CMDS"
      done ;;
    pairs)
      for cell in $CELLS; do
        for ((s = SEED2; s < SEED2 + SEEDS2; s += 10)); do
          n=$((SEED2 + SEEDS2 - s)); [ $n -gt 10 ] && n=10
          f="$OUT/pairs_${cell/>/-}_$(printf %03d $s).json"
          echo "[ -f $f.done ] || { $G tools/autoplay/pairs.gd -- --seed $s --games $n --only '$cell' --save $f > $f.log 2>&1; touch $f.done; }" >> "$CMDS"
        done
      done ;;
    habits)
      for ((k = 0; k < GAMES3; k += 5)); do
        f="$OUT/habits_$(printf %02d $k).jsonl"
        echo "[ -f $f.done ] || { $G $HERE/habit_count.gd -- --three-way --seed $SEED --games $GAMES3 --from $k --to $((k + 5)) --jsonl $f > $f.log 2>&1 && touch $f.done; }" >> "$CMDS"
      done ;;
    diag)
      for ((k = 0; k < GAMES3; k += 10)); do
        f="$OUT/diag_$(printf %02d $k).jsonl"
        echo "[ -f $f.done ] || { rm -f $f; $G tools/autoplay/length_diag.gd -- --three-way --seed $SEED --games $GAMES3 --from $k --to $((k + 10)) --jsonl $f > $f.log 2>&1 && touch $f.done; }" >> "$CMDS"
      done ;;
  esac
done
# the longest jobs first would need a guess; shuffle so pairs and three-way slices interleave evenly
sort -R --random-source=<(yes) "$CMDS" | xargs -d '\n' -P "$JOBS" -n 1 bash -c 'eval "$0"'
for w in $WHAT; do
  case "$w" in
    3w) $G tools/autoplay/three_way.gd -- --report $(ls "$OUT"/3w_*.jsonl) --out "$OUT/three_way.md" > /dev/null 2>&1 ;;
    habits) $G $HERE/habit_count.gd -- --report $(ls "$OUT"/habits_*.jsonl) 2>/dev/null | grep -v "^Godot\|^$" > "$OUT/habits.md" ;;
    diag) $G tools/autoplay/length_diag.gd -- --report $(ls "$OUT"/diag_*.jsonl) --out "$OUT/diag.md" > /dev/null 2>&1 ;;
    pairs) $G tools/autoplay/pairs.gd -- --merge "$(ls "$OUT"/pairs_*.json | paste -sd,)" --out "$OUT/pairs.md" > "$OUT/pairs_merge.log" 2>&1 ;;
  esac
done
echo "bench done: $OUT"
