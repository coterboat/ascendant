#!/usr/bin/env bash
# What a fresh player is given instead of play.sh: one session, several steps a call, and no sight of the repository.
#   PLAYER=alice tools/qa/play/player.sh "click 800 409; wait 2; shot title"
# Steps are play.sh's commands, separated by ";". Copy or link it outside the repo with ROOT= set to the build being played.
set -u
ROOT="${ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
IFS=';' read -ra steps <<< "$*"
for step in "${steps[@]}"; do
	read -ra words <<< "$step"
	[ ${#words[@]} = 0 ] && continue
	"$ROOT/tools/qa/play/play.sh" "${words[@]}" "--session=${PLAYER:?set PLAYER}" || exit $?
done
