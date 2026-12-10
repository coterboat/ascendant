# Newcomer round 8 (12-10): the Candlewake in a game of three on Noonfork

Window check (12-10 10:58Z, after the director's note on a letterboxing fault in the kit's playbox.py): this round used the repo's `tools/qa/play/play.sh` (own Xvfb at exactly 1600x900, Godot at --resolution 1600x900 --position 0,0), not playbox.py. The shots are 1600x900 and their four corners are game pixels, no black border: not letterboxed.

A fresh AI player who never saw the code played the build at **2ec4cd1** (head of `claude/ascendant-48h-1209` at 07:40Z: round 7's
write-up, before lane battle's watch markers) in a frozen worktree. Given only `tools/qa/play/NEWCOMER.md` plus: tick "Candlewake
(preview)", pick Noonfork with 3 seats, play the Candlewake, play to the end (cap 45), and the closing questions. The Aurel Crown and
the Thornmane Clans were Computer (Normal); 1600x900, software rendering. Played 07:45-08:10Z.

**Lost on turn 16**: the Crown stormed the Long Vigil (the Candlewake capital) and the player was out; "You are out" and the watching
mode worked (they pressed Next turn once). At the end: the Clans about 9-10 provinces, the Crown 7, the Candlewake 4 before the fall.
**0 crashes, 0 error lines** (the Godot log holds only its two start-up lines; the player checked `errors` along the way). About 3-5
minutes a turn, 20-25 s of it resolving.

Shots: `docs/newcomer/round8-shots/` (JPEG copies of every shot the player kept; file names are clock time + turn). The player's own
report and notes, unedited: `round8-shots/player_report.md`, `round8-shots/player_notes.md`.

(The box had no `xdotool`, which `play.sh` needs; it was installed from apt before the start. Not a game finding.)

## Turn by turn, in brief
- **Setup**: Noonfork set 3 seats by itself; nothing said how to make the Candlewake the human seat. Found "Rotate seats" by trying
  buttons (about a minute). Kept the Harvest Moot preset.
- **T1-T4**: took Chimehill (watched the battle) and Paleford; recruited Wickwardens, mis-bought 3 Gleaners when the recruit rows moved.
- **T5**: took Gloamwood on "likely win · lose ~45% hp"; 4 of 5 regulars died, the army left as a lone Lamplighter with "Fighters: 0".
  The Crown's army and ruler appeared at Hollowcross next door.
- **T7-T9**: the Crown took Gloamwood (left empty) and Midfold; the player took Ashgate (T8), swore the Oath of the Snuffed (Red Wake)
  on T8, retook Midfold on T9 (all 9 survived). Gold +36 a turn.
- **T10-T11**: Midfold lost again; marched the 9-army into Ashgate with no danger line; the Crown's ≈10 with knights destroyed it.
- **T12-T14**: stormed Ashgate with two converging armies (23; 1 fell); held it against the Clans' ≈20 + ruler on T14 (14 of 22 fell,
  23 of theirs). A lone Wickwarden marching into Ashgate the same turn was destroyed on its own by the Clans.
- **T15**: the Crown retook Gloamwood with ≈20 + ruler. Clicked "Standings": it opened the Codex.
- **T16**: the Crown took Paleford, next to the capital; "Danger at the Long Vigil" (likely loss, 20 vs 14). The player pulled the
  Chimehill army home. The Crown stormed: the relief army (8 fighters, 52 hp) fought outside the walls first and was wiped, then the
  garrison of 14 broke. Out.

## Where the player was lost
1. **The relief army that decided the game** (T16, `080719_t16_start.jpg`, `080745_t16_a8.jpg`, `080906_t17_rep3.jpg`). The
   capital warning was clear and they followed it, pulling an army home. The report shows the relief fought "in the Long Vigil, outside
   the walls, as a relief arrived" as its own battle (8 fighters, 52 hp against 18 and 314 hp) before the storm on the garrison. The army
   card had looked healthy (mostly green bars). Nothing before End turn said a relief fights alone outside, nor how worn the army was.
2. **"Likely win · lose ~45% hp"** (T5, `074957_t05_a0.jpg`, `075005_t05_report.jpg`): read as "everyone comes home bruised"; 4 of 5
   units died. Later forecasts gave "about 1 of your 8 fighters" (`080112_t12_ash.jpg`), which they wanted every time.
3. **No danger line marching into their own keep** (T10-T11, `075946_t11_rep2.jpg`): Ashgate's card said only "your own keep, there at
   the start of turn 10"; Midfold, hovered the same turn, warned of the ≈10 Crown army next door. The army was lost at Ashgate.
4. **A lone unit "destroyed" marching into their own army** (T13-14, `080359_t14_start.jpg`): the Chronicle reads "The Clans destroyed
   the Candlewake's 8th: 1 of your 1 fell, none of theirs." The player expected it to join the 22 in Ashgate and never learned why it
   fought alone.
5. **Standings** (T15, `080547_t15_stand.jpg`, `080554_t15_stand2.jpg`): clicking the word opens the Codex page "Standings in a game
   of three" (which says to hover); the standings are only a hover. The hover's "no battle between the Clans and the Crown seen yet" was
   what told them both rivals were on them.
6. **Flame never became a feel**: Kindling says new armies start at flame 2 but the card said Flame 1 (T1); "burns lower" after ending
   in what they took for a harbour (T7); "Flame 3/4", "drops to 1", "(4 on Pyre Roads)". They could read each line, not plan with it.
   "Cold wake" and "Paleford wakes: Deep Wake" in the Chronicle never meant anything to them.
7. **Fighter counts off by one**: forecast "lose 3 of your 8 fighters" against a card "Fighters: 7" (T3).
8. **Merge all greyed with the ruler in the stack**; the reason ("the ruler travels alone") only after scrolling the card
   (`074519_t02_both.jpg`).

## Broke (as the player saw it)
- "Storm now" ticked, the tray says "Storm Ashgate", the card still says "Siege ordered ... tick Storm now above" (T12, `080147_t12_o.jpg`).
- Army plates re-stack after an order; the next click lands on the province (T2, T10, `075811_t10_g.jpg`).
- Recruit rows move between visits (an "Ashgate (keep)" row sometimes on top); 3 Gleaners bought by mistake (T2, `074611_t02_rec.jpg`).
- The camera comes back zoomed out and off to one side after every turn (`074642_t03_start.jpg`).
- Battle viewer: opens with tiny units in a corner; F zooms onto one figure; no middle view (`074329_t02_battle.jpg`,
  `074343_t02_battle2.jpg`).
- "Got it" on the intro panel did nothing while "Raising the land..." loaded (~15 s, T1).

## Dull or annoying (theirs)
Re-zooming every turn; recruiting (capital, Recruit, hunt the moved row; no repeat); the Chronicle and a top-left popup to close at
every turn start; long army cards with units and Merge below the fold; a corner capital making every attack a two-turn walk while
the empty provinces behind change hands.

## Liked (theirs)
Hover forecasts that add converging armies (`080140_t12_mid2.jpg`); danger lines with odds and the main reason ("the best thing in
the game", `080249_t13_a2.jpg`); the Siege / Storm now tickbox; the Oath swear preview with its before-after table
(`075447_t08_swear.jpg`); the turn report with "what you didn't see" and, once out, "what the computer was thinking"; the capital
danger popup; the clean "You are out" and spectator mode; the numbered order tray; "≈" plates with "2 turns ago".

## Top 5 (theirs)
1. Unit deaths and the army's real health in forecasts and on army cards.
2. Explain or change relief armies and lone arrivals fighting alone.
3. Keep the camera between turns; a centre-on-capital / next-army key.
4. The danger warning on every march target, own forts included.
5. Stable UI: plates, recruit rows, a Standings click that shows standings, Storm-now text that updates.

## Closing answers (verbatim)
**(a) What makes the Candlewake different to play?** Your armies carry a flame that rises with wins and gutters when they sit idle away
from a harbour, so they want to keep winning. The dead rise as Wickwardens at the capital every few turns. Mid-game you swear an Oath
that forks you into the Golden Wake (economy, tougher units) or the Red Wake (glass-cannon Red Gleaners, Pyre-Walkers, hotter flame).
It pushes you to keep marching. In practice I mostly felt the flame as small +1/+2 attack numbers I couldn't plan around.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?** Next door: yes, the colour washes and
the ≈ army plates are clear. Who was winning: only by hovering the Standings word. Nothing on the main screen shows it, and clicking it
opens the Codex. Ganging up: the standings hover did say "You have not seen or heard of a battle between the Clans and the Crown yet",
which is a good signal. Looking back, both were hitting me and not each other, but the game never put that in front of me during play.

**(c) What did I never understand?** Why my lone Wickwarden died at Ashgate. Why the relief army fought alone outside my capital with
so little hp. How flame actually moved for each army turn to turn. What the "cold wake" / "Deep Wake" map events meant for me. Why the
card's "Fighters" count and the forecast's fighter count differed by one.

## Crashes and error lines
0 crashes, 0 freezes. Godot log (`godot.log` of play session r8): 2 lines, both start-up banners; 0 `ERROR` / `SCRIPT ERROR` lines,
0 warnings. 764 play actions logged.

## What I could not verify
- Whether the Crown and the Clans ever fought each other: the player saw no battle between them and the standings said none was seen;
  fog may hide one.
- Why the lone Wickwarden fought alone: the Chronicle says the Clans destroyed it at Ashgate on the turn the 22 held it; I did not read
  its battle report or the rules, so whether arrivals fight before joining (as the relief did) is unconfirmed.
- Whether the 52 hp of the relief was wear from earlier battles or the card misled: the card shot shows bars, not totals.
- The "Flame 1 vs Kindling 2" and "8 vs 7 fighters" mismatches are from the player's notes; no shot shows both numbers together.
- The Godot banner reads "Vulkan ... Forward+" on this box, while CLAUDE.md names GL Compatibility; I did not check the project setting.
- The player wrote their report by shell because the Write tool refused it in a subagent; content unaffected.
