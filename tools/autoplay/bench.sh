#!/usr/bin/env bash
# The balance bench: the fixed-seed computer-against-computer batch every AI or balance change is judged on, before and after.
#   tools/autoplay/bench.sh OUTDIR [3w] [pairs] [diag]      (default: 3w pairs)
#   3w     60 games of three on Noonfork, seeds 1-60 (three_way.gd), in slices of 5 games
#   pairs  the six two-seat cells, seeds 1-30 each (pairs.gd), in slices of 10 seeds
#   diag   length_diag.gd's phase split of the same games of three (stand-off share)
# Env: GODOT (the binary), JOBS (processes at once, default 4), GAMES3 (60), SEEDS2 (30), SEED (1), SEED2 (1).
# Each slice is its own process writing its own file, so a run can be stopped and resumed (finished slices are skipped) and the
# reports (OUTDIR/three_way.md, OUTDIR/pairs.md, OUTDIR/diag.md) do not depend on how the slices were scheduled.
set -u
cd "$(dirname "$0")/../.."
OUT="${1:?usage: bench.sh OUTDIR [3w] [pairs] [diag]}"; shift
WHAT="${*:-3w pairs}"
GODOT="${GODOT:-/opt/godot/Godot_v4.5.1-stable_linux.x86_64}"
JOBS="${JOBS:-4}"; GAMES3="${GAMES3:-60}"; SEEDS2="${SEEDS2:-30}"; SEED="${SEED:-1}"; SEED2="${SEED2:-1}"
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
      for cell in "kingdom>beasts" "beasts>kingdom" "kingdom>candlewake" "candlewake>kingdom" "beasts>candlewake" "candlewake>beasts"; do
        for ((s = SEED2; s < SEED2 + SEEDS2; s += 10)); do
          n=$((SEED2 + SEEDS2 - s)); [ $n -gt 10 ] && n=10
          f="$OUT/pairs_${cell/>/-}_$(printf %03d $s).json"
          echo "[ -f $f.done ] || { $G tools/autoplay/pairs.gd -- --seed $s --games $n --only '$cell' --save $f > $f.log 2>&1; touch $f.done; }" >> "$CMDS"
        done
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
    diag) $G tools/autoplay/length_diag.gd -- --report $(ls "$OUT"/diag_*.jsonl) --out "$OUT/diag.md" > /dev/null 2>&1 ;;
    pairs) $G tools/autoplay/pairs.gd -- --merge "$(ls "$OUT"/pairs_*.json | paste -sd,)" --out "$OUT/pairs.md" > "$OUT/pairs_merge.log" 2>&1 ;;
  esac
done
echo "bench done: $OUT"
