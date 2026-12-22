#!/usr/bin/env bash
# The whole test suite in independent parts: one Godot process per test file, JOBS at a time (default: the number of cores).
#   tools/test_parallel.sh [OUTDIR] [name,name...]     (names: only test files whose name contains one of them)
# Slowest files first, by the times of the last run (OUTDIR/times.txt), so the parts finish together. Prints every failed test, every
# file that crashed or ran out of time, and the totals; exits 1 on any failure. GODOT= picks the binary.
# Run it on a tree nobody is editing (a git worktree with its own .godot): a file is loaded when its turn comes.
set -u
cd "$(dirname "$0")/.."
OUT=${1:-/tmp/ascendant_tests}
ONLY=${2:-}
JOBS=${JOBS:-$(nproc)}
export GODOT=${GODOT:-godot} OUT TEST_TIMEOUT=${TEST_TIMEOUT:-900}
mkdir -p "$OUT/logs"
rm -f "$OUT"/logs/*.log
touch "$OUT/times.txt"

one() {
	local file=$1 name start code
	name=$(basename "$file" .gd)
	start=$(date +%s)
	timeout "$TEST_TIMEOUT" "$GODOT" --headless --path . -s tests/runner.gd -- "--only=res://$file" > "$OUT/logs/$name.log" 2>&1
	code=$?
	echo "$name $(( $(date +%s) - start )) $code" >> "$OUT/run.txt"
}
export -f one

: > "$OUT/run.txt"
for f in tests/test_*.gd; do
	name=$(basename "$f" .gd)
	[ "$name" = test_case ] && continue
	if [ -n "$ONLY" ]; then
		match=0
		for part in ${ONLY//,/ }; do [[ $name == *$part* ]] && match=1; done
		[ $match = 1 ] || continue
	fi
	secs=$(awk -v n="$name" '$1 == n { print $2 }' "$OUT/times.txt" | tail -1)
	echo "${secs:-30} $f"
done | sort -rn | cut -d' ' -f2 | xargs -P "$JOBS" -I{} bash -c 'one {}'

awk 'NR == FNR { t[$1] = $2; next } { t[$1] = $2 } END { for (n in t) print n, t[n] }' "$OUT/times.txt" "$OUT/run.txt" > "$OUT/times.new"
mv "$OUT/times.new" "$OUT/times.txt"
grep -h -A6 '^FAIL' "$OUT"/logs/*.log
awk '{ if ($3 != 0 && $3 != 1) { print "CRASHED OR TIMED OUT:", $1, "exit", $3; bad = 1 } }' "$OUT/run.txt"
totals=$(grep -hE '^[0-9]+ passed, [0-9]+ failed' "$OUT"/logs/*.log | awk '{ p += $1; f += $3 } END { print p + 0, f + 0 }')
files=$(wc -l < "$OUT/run.txt")
finished=$(grep -lE '^[0-9]+ passed, [0-9]+ failed' "$OUT"/logs/*.log | wc -l)
echo "script errors in the logs: $(grep -h 'SCRIPT ERROR' "$OUT"/logs/*.log | wc -l)"
echo "${totals% *} passed, ${totals#* } failed; $finished of $files files finished"
[ "${totals#* }" = 0 ] && [ "$finished" = "$files" ]
