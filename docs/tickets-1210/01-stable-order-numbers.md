# Order numbers re-number when an order is cancelled

**What a player sees:** orders on the map carry numbers 1..N. Cancel order 2 and every later number shifts down; the army plates
re-stack. A round-2 newcomer then clicked the wrong army, reading an old number.

**Evidence:** newcomer round 2 (docs/newcomer/round2.md if present, and the run log 12-09 "night"); the approved spec
UX_WAR_TABLE §3.4 says numbers are list places that re-flow, so this run did not change it.

**Suggested fix:** give each order a number that stays for the turn (gaps when one is cancelled; the tray shows the gap), and keep the
plates' stack order fixed while orders change. Needs the owner to amend §3.4.

playtest: queue four marches, cancel the second; every other order keeps its number on the map and in the tray, and no plate moves.
