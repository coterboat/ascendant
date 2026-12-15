# Newcomer round 10 (12-10): the Crown in a game of three on Noonfork, told nothing about the Candlewake (follow-up A)

A fresh AI player who never saw the code played the build at **7eaf0df** (`claude/ascendant-48h-1209`, sent by the build session for
this follow-up: the Candlewake computer and the capital-cover fix for games of three; facing-the-Candlewake (first-contact card, their
flame, Wake and rituals visible); the round 8/9 fixes; the battle of the turn, lines that meet, the war horn, the ruler's face). Frozen
worktree. The player got only `tools/qa/play/NEWCOMER.md` plus: tick "Candlewake (preview)", Noonfork with 3 seats, play the Aurel
Crown; the Candlewake and the Thornmane Clans Computer (Normal); stop after turn 20 (agreed with the build session for time); three
closing questions that do not name any Candlewake mechanic. 1600x900, software rendering, the repo's `play.sh` (window checked
1600x900 at 0,0: not letterboxed). Played 10:56-11:32Z.

**Stopped at the start of turn 21, ahead.** The Crown put the **Thornmane Clans out on turn 19** by storming Fangridge (held by about 6)
with 31 Iron Knights. Turn 21 standings: the Crown 11 provinces / 77 fighters, the Candlewake 6 provinces / about 73 seen
(`113247_t21_stand.jpg`). **0 crashes, 0 error lines.** About 2-4 minutes a turn plus 20-30 s to resolve.

**The build session's question, "can a newcomer still walk into the Candlewake capital while its host is away?": not answered by this
game.** The player never went near the Long Vigil (their words: "I never saw their capital up close"); they turned on the Clans instead,
and it was the **Clans'** capital that was thinly held and walked into on turn 19. In 20 turns the Candlewake host (about 10-25 with
its ruler near Paleford) never attacked the Crown.

Shots: `docs/newcomer/round10-shots/`; the player's report and notes unedited there (`player_report.md`, `player_notes.md`).

## Turn by turn, in brief
- **T1-T5**: took Larkhill, Highgate, Gloamwood. Recruits became a separate army with no commander. **First contact with the
  Candlewake on T5**: a card naming their flame, how to beat them, harbours, the Wake, rituals and the dead rising
  (`110411_t05_start.jpg`). The player "skimmed it and remembered nothing".
- **T6-T10**: took Goldmead; the Candlewake and ruler took Hollowcross next door. T9: the war horn ("Clans ~11 can storm the capital");
  T10 the Clans stormed Crownkeep with 11 and lost all of them, 2 of 13 lost (`111250_t10_rep.jpg`).
- **T11-T13**: took Goldmead, Hollowcross, Oakenshaw, Midfold, Ravenhold; swore the Oath of the Forge (`111448_t11_swear.jpg`).
- **T14-T16**: the Candlewake (about 25) besieged and took Midfold; the Clans (ruler + about 15) took Ravenhold; the Crown massed 31
  Iron Knights.
- **T17-T20**: retook Ravenhold (0 of 31 lost), took Grimtor, stormed Fangridge: the Clans out on T19. The Clans had taken Midfold,
  Threeways and land around them from the Candlewake on T18.

## Where the player was lost
1. **Two forecasts for the same fort** (T14, `112024_t14_1st.jpg` against `112038_t14_fort.jpg`): the army card at Midfold said
   holding is "close · won 3 of 6 ... about 10 of your 11 fall"; the fort panel, same moment, "likely win · won 24 of 24 ... about 8 of
   your 11 fall". (From the shots: the card counts the Candlewake at Ashgate **and** Midfold, about 5 + 4; the fort panel's "if they
   storm this turn" may count only those already there. The player couldn't tell which to believe.)
2. **The first-contact card was a wall of text** (T5, `110411_t05_start.jpg`): it now names flame, harbours, the Wake, rituals and the
   risen dead, with "To beat them"; the player skimmed it and in the closing answer recalled only odd units and "Deep Wake harbours where
   the dead rise".
3. **A rival-on-rival war never reported** (T18, `112850_t18_stand.jpg`): the Clans took three Candlewake provinces in one turn; the
   Standings still read "You have not seen or heard of a battle between the Clans and the Candlewake yet."
4. **Recruits make a new army with no commander**, without saying so (T2); learned merging from it.
5. **Coming home "alone, outside walls"** (T9, `111157_t09_mv.jpg`): a forecast for marching an army back into their own capital
   said it would arrive alone outside the walls and be wiped; "why outside the walls of my own capital?"
6. **Research auto-pick**: it moved on by itself to Remount Stables (T3), then said "You hadn't picked anything" when they had (T4),
   then sat on "pick one" on T11 and T18.
7. **The numbered gold circles**: their order numbers and the Chronicle's news pins look alike (`110341_t04_pin.jpg`).
8. A T18 forecast: 31 Iron Knights "if the Clans' ~28 come too: likely loss", the reason cut off.
9. Sworn Vassals: the Clans took a neutral hold the player had been told was a likely loss for them; the tooltip named the mandate,
   not why.

## Broke (as the player saw it)
- **The Plan panel opened half-drawn** on T2: no gold summary and no Seal button, map labels showing through; "Seal in the Plan" did
  nothing until the panel was closed and reopened (`110004_t02_seal2.jpg`).
- **The map squashed to a strip** with piled labels when the Chronicle/Plan first opened on T1 (`105730_t01_end.jpg`).
- **Recruits to the wrong fort** (T14, `112147_t14_plan2.jpg`): "Highgate (keep)" row, then Knights, landed in Crownkeep's queue.
- **Still in march mode after ordering a merge** (T16, `112557_t16_plan.jpg`): a click meant to select Crownkeep became a King's Roads
  march for the whole Highgate army; caught only in the Plan list.
- **Buttons move between cards**: March's place held "Cast a ritual..." (T11, `111530_t11_mid.jpg`); a recruit row vanished and an
  Iron Knights click bought Sunstone Adepts (T16).
- The Adepts recruit tooltip: "Can't recruit at Highgate" over an order already placed, and "Sunlance: not researched" though the
  ruler knows it (T7, `110828_t07_rec2.jpg`). Sunlance offers "Research this" while listed "always known" for the Ever-Regent.

## Dull or annoying (theirs)
Two steps to end a turn; recruiting knights a few at a time and checking the fort; the left card covers a third of the map and the
armies under it; 5-8 line tooltips on every map hover while aiming; the map shifting when the panel opens or closes, so the same
screen spot is a different province.

## Liked (theirs)
The Oath preview ("the best screen in the game"); hover forecasts ("~4 of 31 fall") and danger warnings that "saved me twice"; battle
reports and "why did that happen"; King's Roads routes; the siege/storm tickbox; an honest Standings hover; "You put a rival out"; the
plan's gold summary.

## Top 5 (theirs)
1. Buttons in fixed places; end march mode after any other order.
2. Recruits join the army in the city, or ask; at least say a new army forms.
3. Fix the Plan panel's first open and the squashed map; one-click End turn with a review option.
4. One forecast per situation, with the reason.
5. Report rival-against-rival wars in the Chronicle and Standings; make research auto-picking clear.

## Closing answers (verbatim)
**(a) Who were my opponents, and what did I learn about each?**
- **Thornmane Clans** (blue, square emblem, ruler "the Ninth Fang"). Very aggressive early: they grabbed about 6 provinces fast. They
  threw 11 fighters at my capital on turn 10 and lost them all. Their mandates were Blood Frenzy, Iron Discipline and Sworn Vassals.
  Sworn Vassals seems to let them take neutral holds cheaply. They cast Bloodrot on Midfold. Late on they had a ~15-20 ruler stack that
  took Ravenhold and then Candlewake land. Their capital was thinly held (~6) when I arrived, and they went out on turn 19.
- **Candlewake** (gold, triangle emblem). Slower, with odd units (Wickwardens, Hundred-Wick, Wax Hounds, Guttering Bear, Lamplighter).
  They have "Deep Wake" harbours where "the dead rise". They besieged and took Midfold from me with about 25 fighters. Their ruler sat
  with ~10-25 near Paleford next to my Gloamwood for many turns but never attacked me. I never saw their capital, the Long Vigil, up
  close.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
Who was winning, yes, roughly. The Standings hover gives provinces, land and fighters, and province colours are public. Who was next
door, yes, from the colour washes and the "≈N" plates. Ganging up, no. I couldn't tell whether the AIs were fighting each other. The
Standings said I hadn't seen a battle between them, yet the Clans took three Candlewake provinces in one turn. Both AIs fought me at
different times, but I can't say whether they were coordinating or just opportunistic.

**(c) What did I never understand?**
- When research auto-picks.
- What magic/rituals are for in practice. I never cast one on purpose.
- How Sworn Vassals took a hold I couldn't.
- Why my army returning home would be "outside walls".
- What "kept power" on rulers means.
- What the numbers on the yellow pins mean at a glance.
- Which of the two Midfold forecasts was right.

## Crashes and error lines
0 crashes, 0 freezes. Godot log of play session r10: the two start-up banner lines only; 0 `ERROR` / `SCRIPT ERROR`, 0 warnings.
925 play actions logged.

## What I could not verify
- The capital question (see the top): the player never approached the Long Vigil, so whether the capital-cover fix holds against a
  newcomer is untested here. The Clans' capital, held by about 6 while their ruler's stack was away, was walked into on T19; whether
  the cover fix is meant to cover the Clans computer too I did not check.
- Whether the Clans really fought the Candlewake on T18 or the land changed hands without a battle (Standings said no battle seen;
  fog may hide it).
- Which Midfold forecast is the right one; my reading of the two (converging armies versus those already there) is from the text only.
- Whether "outside walls" on T9 came from the Clans' army reaching Crownkeep the same turn (a relief arriving as a storm lands);
  the shot shows the forecast, not the board's reasons.
