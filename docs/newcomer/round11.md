# Newcomer round 11 (12-10): the Candlewake in a game of three on Noonfork (follow-up B)

A fresh AI player who never saw the code played the build at **7eaf0df** (the build session's follow-up commit, as round 10: the
Candlewake computer and capital cover, facing-the-Candlewake, the round 8/9 fixes, the battle of the turn, the war horn) in a frozen
worktree. Only `tools/qa/play/NEWCOMER.md` plus: tick "Candlewake (preview)", Noonfork with 3 seats, play the Candlewake; the Crown and
the Clans Computer (Normal); cap 40, hard stop 14:00Z. 1600x900, software rendering, the repo's `play.sh` (not letterboxed). Played
11:34-12:29Z.

**Lost on turn 32**: the Clans (about 93) took the Long Vigil (`122919_t33.jpg`). Final standings: Clans 8 provinces / 125 fighters,
Crown 8 / 68 (`122928_final_stand.jpg`). **0 crashes, 0 error lines** (the player checked on T11, T20, T33). About 1.5-2 minutes a turn,
20-25 s to resolve.

Shots: `docs/newcomer/round11-shots/`; the player's report and notes unedited there.

## Turn by turn, in brief
- **Setup**: "Rotate seats" to put the Candlewake on the human seat (found quickly). Codex search finds nothing for "flame" or "wick"
  (`113519_codex_flame.jpg`, `113525_codex_wick.jpg`).
- **T1-T10, every fight won**: Chimehill, Paleford (the ruler turned "close 11/24" into "likely win 24/24"), Gloamwood, Ashgate (T6),
  Midfold (T8), Highgate and Hollowcross (T10); Oath of the Snuffed T6, Red Wake T11; tied first on 6 provinces at T8
  (`114826_standings.jpg`); +54 a turn. Research path finished by T11.
- **T12-T18**: the Clans' stack (15, then about 40 + ruler) from the east, the Crown's about 30 + Knight Captain from the north:
  Ashgate, Chimehill, Midfold, Highgate, Hollowcross lost; the capital besieged by 13 Clans on T14, lifted T15 before the relief
  arrived. T18: Clans 10, Crown 5, Candlewake 3 (`120826_stand18.jpg`).
- **T19-T28**: one stack of 37 at the capital; retook Chimehill (T21), stormed Ashgate (T26), took Midfold (T27) and an empty
  Bramblewood; back to 6 provinces. The Chronicle on T21 shows the Clans taking Gloamwood and Oakenshaw and the Crown taking Threeways
  (`121326_t21.jpg`).
- **T29-T32**: Gloamwood lost to the Crown; the Clans grew to about 90; T31 a 17-army moving into the capital was caught outside the
  walls (15 of 17 lost, `122818_t32.jpg`); T32 the capital besieged by 91, every option "likely loss 0 of 24" (`122840_fort32b.jpg`);
  fell.

## Where the player was lost
1. **Why their big stacks were weak** (T22, T27, T29; `122345_a29.jpg`): 37 against about 60 Clans "won 0 of 6"; 43 against about 35
   "likely loss 0 of 6" ("Bloodsworn heals half"); 43 in a palisade against about 20 only "close". Their card has "Rough strength" (598
   for 37); enemy plates show only "≈60", so they could not compare without hovering every target.
2. **Moving into their own fort or capital meant fighting outside the walls** (T30 `122513_a30b.jpg`, T31 `122818_t32.jpg`): the
   T30 forecast for 43 into their own Ashgate (17 inside) read "arrives alone, outside walls; if the Crown's ~32 come: likely loss, all 43
   fall"; on T31 a 17-army walking home into the Long Vigil lost 15 of 17 outside the walls. The move card says it ("If an enemy army
   arrives there this turn too, you meet outside the walls"), deep in a long paragraph. Third round in a row (r8, r9, r10 too).
3. **Guttering** (T22): "The Candlewake's 10th is guttering: its regulars lost 60 hp" came as a surprise; flame 2/4, harbours, Wake-Line
   and Deep Wake were each explained on hover (`121326_t21.jpg` shows the Deep Wake lines on the capital card), but not the loop "keep
   winning or stay home, or burn down".
4. **The plate number**: a plate "4" against a card "5 fighters" (T2); plates 11/37/7/10 on T20; never sure what it counts.
5. **Standings against the Chronicle** (`122928_final_stand.jpg` against `121326_t21.jpg`): at the end, "You have not seen or heard of a
   battle between the Clans and the Crown yet"; on T21 the Chronicle had "The Clans took Gloamwood" (held by the Crown) and "The Crown
   took Threeways" (held by the Clans). (Confirmed from the shots that both lines are there; whether a battle was fought I did not check.)
6. The T14 siege lifted by itself ("sally found nothing") with no reason they could see.
7. Research finished by T11; the Magic tab found by themselves; "nothing left" by T27.
8. The ruler's weight (adding Half-Death took 11/24 to 24/24) never explained; the ruler alone was a likely loss.

## Broke (as the player saw it)
- Two Danger warnings stacked in the top-left popup run past the bottom of the box (T17, `120555_t17.jpg`; confirmed).
- Plates at the capital overlap; a click fans them out, then guess which is which (T20, `121219_st20.jpg`).
- Buttons move between card types (March at x≈147, or ≈250 with Recruit, "Cast a ritual..." second on the ruler's card): a march that
  silently did nothing (T24, `121726_m24.jpg`), the ritual window opened by mistake (T5).
- A click near Midfold opened an old battle's "Why did that happen" view (T8, `115014_t8f.jpg`).
- The ritual tooltip repeats its paragraph (T5, `114216_hov_gloam2.jpg`).
- The first battle replay ended zoomed on a giant candle figure (`113751_battle1b.jpg`).
- The Plan panel left the map shrunk after closing (T2), until a map click.
- Codex search: "flame", "wick" find nothing; "fort" works.

## Dull or annoying (theirs)
Moving several armies to one place one at a time (several minutes on T17 and T19); no mixed recruit fill; the same red unit list in
the popup, the card and the Chronicle; the last five turns "waiting to die" against a 60-90 stack.

## Liked (theirs)
Forecasts with who else could arrive ("if no one else comes: likely win / if the Clans' ~4 come too: likely loss",
`114350_hov_ash2.jpg`), siege versus storm (`121902_a25b.jpg`), the fort panel's hold/sally/relief (`120142_fort.jpg`); turn-start
danger warnings (`115926_t13.jpg`, `122620_t31.jpg`); the Oath screen (`114535_swear.jpg`); the Plan's gold summary
(`115646_plan11.jpg`); the "Why did that happen" view; the turn playback's stages; fog tooltips; the capital and army figures.

## Top 5 (theirs)
1. Strength on enemy plates, not only head counts, with a one-line why.
2. Moving into your own fort safe by default, or the risk in the short forecast line.
3. Stacks: plates that don't overlap, "move all from here", buttons in fixed places.
4. Teach flame and guttering the first time an army gutters; a flame bar on the plate.
5. Warn earlier about a doom-stack ("the Clans have twice your fighters"); fix the Standings-Chronicle contradiction.

## Closing answers (verbatim)
**(a) What makes the Candlewake different?**
- Armies carry a "flame" (0 to 4) that rises when they win and falls when they don't. Out of a harbour (Wake-Line or Deep Wake land)
  they gutter and lose hit points.
- The dead rise as free Wickwardens at Deep Wake provinces.
- The living population costs gold.
- Rituals like Kindle (+1 flame) and Bonfire Night (fight as if 1 flame hotter) feed the flame.
- So it pushes you to keep attacking and to stay near your own land. Early on that felt great, a snowball of wins. Once I started
  losing, it meant my armies wore down while sitting still.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
- Who was winning: yes, the Standings tooltip told me clearly (tied at turn 8, then 3 vs 10 vs 5 at turn 18).
- Who was next door: yes, the province colours and "in sight now" made it clear.
- Ganging up: I couldn't really tell. It felt like both AIs were eating me and not each other, and the Standings even said no
  Clans-Crown battle had been seen. Yet the Chronicle showed them taking provinces off each other on turn 21. I couldn't tell whether
  that was real fighting or just walking into empty land.

**(c) What did I never understand?**
- Why my armies were so weak per head against the Clans.
- What the number on an army plate counts.
- Why the turn-14 siege lifted by itself.
- Why the AIs seemed never to fight each other.
- What exactly "Half-Death" (my ruler) does beyond adding a lot of strength in battle.

## Crashes and error lines
0 crashes, 0 freezes. Godot log of play session r11: the two start-up banner lines only; 0 `ERROR` / `SCRIPT ERROR`, 0 warnings.
1529 play actions logged.

## What I could not verify
- Whether the T21 province changes between the Clans and the Crown were battles or walks into empty land (the player's own question).
- What the plate number counts against the card's fighters (the plate "4" / card "5" is from the notes, not a shot I checked).
- Why the Clans grew to about 90-125; not checked.
- The capital question of round 10 is not tested here either: the player was the Candlewake.
