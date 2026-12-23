#!/usr/bin/env bash
# 12-22 faction looks: the before-and-after pictures (docs/cloud-run-1222-factionui-shots/). One Godot run per faction and state, so
# both pictures of a pair come from the same game at the same moment; skin_pairs.py joins them.
#   tools/shots/skin_shots.sh OUTDIR [faction ...]      GODOT= picks the binary; extra shot args in SHOT_ARGS (--scale=125 --size=1280x720)
set -u
cd "$(dirname "$0")/../.."
OUT=${1:?out dir}; shift
FACTIONS=${*:-kingdom beasts candlewake}
for f in $FACTIONS; do
	for state in ${STATES:-off on}; do
		xvfb-run -a -s "-screen 0 1600x900x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 -s res://tools/shots/skin_shots.gd -- \
			--out="$OUT" --faction="$f" --only="$state" ${SHOT_ARGS:-} 2>&1 | grep -E "^shot |SCRIPT ERROR|look shown" -A1 | grep -v "^--"
	done
done
