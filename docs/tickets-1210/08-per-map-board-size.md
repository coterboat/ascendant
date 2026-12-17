# Noonfork is drawn as a stretched wheel

**What a player sees:** Noonfork's three thirds are equal in distance and income, but on screen they don't quite look alike: the
board is 1000x600, wider than a three-way wheel likes.

**Evidence:** run log 12-09 (lane map); round 6 also saw plates drawn near the wrong province on Noonfork (lane board is fixing the
anchors).

**Suggested fix:** a board size per map in the map registry (Noonfork square-ish), with the camera framing following it; the old
map keeps its size and bytes.

playtest: start a Noonfork game; the three capitals look equally far from the centre.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** built (6451b1b, b16deb9): MapRegistry.board_size per map; Noonfork is a near-round wheel on its own 790 x 625 board; the Twin Isle is untouched.
