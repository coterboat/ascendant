# Newcomer round 6 (12-10, night): the Candlewake in a game of three on Noonfork

A fresh AI player who never saw the code played the build at ecad0dd (the Candlewake computer and three seats merged, before the
balance lane and before seat3's four suite fixes) in a frozen worktree. They ticked the "Candlewake (preview)" box, picked Noonfork, and
played the Candlewake against the Crown and the Clans (both Computer, Normal), 1600x900. **40 turns, no winner, nobody put out**; they
stopped as told. 0 crashes, 0 error lines (the container restarted once after turn 1; Continue resumed with nothing lost). About 1-3
minutes of play a turn plus 30-40 s to resolve. Peak +85 gold around turn 22; then lost a 27 army (t22) and a 56 army (t29) to the
Clans, was squeezed by both rivals, and held a breached capital on t37-39 (garrison 160, sally odds read and followed). Turn 40: about 5
provinces to the rivals' third each.

Shots: the director's scratchpad `newcomer6/` (26 files; raw set in the play session folder r6).

## Broke
- One unit, two names: recruit and army cards say "Combwardens", the battle report's portrait row says "Wickwardens x52" (t30).
- Candlewake army cards show blank grey silhouettes for every unit (no initial, no type); battle reports show an initial card ("W",
  "A"). Their art is not built (owner's review), but the army card's stand-in doesn't read as a deliberate one and the types can't be
  told apart.
- Army plates drawn away from their province on Noonfork (Paleford's next to Gloamwood, t12 and t20); a march Chimehill -> Paleford was
  refused "not next to" though the board made them look adjacent (t26).
- First click on an army plate sometimes only showed its tooltip (t26); with two plates side by side, a click often picked the province.
- The fort panel's besieger line repeats "an army of Thornmane Clans" seven times in one sentence (t39).
- "Redfallow: undefended, capture it, +9 gold a turn if no enemy arrives too" (t29) with the Clans' ruler and six armies next door; the
  56 died the same turn. Likewise Oakenshaw's siege "likely win 24/24" (t18), wiped by a Clans army arriving the same turn. Neither
  forecast named the stacks one step away.

## Confused me
- The Candlewake were taught in fragments: flame first in a march forecast (t4), Wake and Deep Wake in province text, "harbour" once
  (t27), the codex pages found on t8 via "?". After 40 turns: what flame does in a fight, how to raise it on purpose, what a harbour is.
- Rituals greyed "no caster ... Chandler's Apprentices" (t17); never seen in a recruit list, nothing said how to get one. Only Far
  Sight ever cast.
- Research "nothing left" from turn 21: unclear whether that's meant.
- A game of three: no standings (land, income, strength), no sense of who is winning, nothing shows the two computers at war with each
  other (both pressed the player; "it felt like 2 against 1").
- The siege on the capital was noticed only on its second turn; no loud start-of-turn alert. Once found: card, Chronicle and sally odds
  clear. Breached, the fort panel no longer showed holding odds.
- Merge costs the move; which army goes into which isn't obvious. Recruiting at other forts hides in small rows in the capital's panel.

## Dull or annoying
- The same recruit clicks every turn (capital, Recruit, Max, next fort row, Max...); no "repeat last recruits".
- Playback after every End turn, skipped every time; not remembered.
- "Province lost", the Chronicle and the capital panel reopen each turn: 2-3 closes before acting.
- Merge and Split far down the army card; huge march tooltips cover half the map.

## Liked
- Forecasts ("won 24 of 24 test battles", main reason, hover breakdowns): "the best thing in the game; it saved my capital".
- Danger warnings on army cards; the Chronicle and battle reports with their "why"; the siege flow ("clear and tense; holding the
  capital on t39 felt great"); spell and curse tags under provinces; the order tray's undo crosses.

## Felt unfair
- The Clans from mid-game: War Bear roar (-3) and Dread (-1) broke a 56 army in one round with 390 hp unspent; Combwardens' morale 5-9.
- "Undefended" previews walk a newcomer into trap fights. Two against one from turn 23. Slow recovery (+85 to +24 a turn).

## Top 5 (theirs)
1. Teach the Candlewake up front: flame, Wake / Deep Wake, harbours, rituals and how to get a caster; codex links wherever the words
   appear.
2. March forecasts count enemies that can reach the same province this turn ("the Clans' 30 can also reach Redfallow: likely loss").
3. One name per unit; real Candlewake portraits.
4. Less busywork: repeat recruits, remember skip-playback, stop reopening panels, say on Merge that it costs the move.
5. The three-player picture: each faction's land, income and strength, whether the rivals fight each other, how you win; a loud alert
   when your capital is besieged or breached.
