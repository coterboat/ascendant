# Newcomer round 9 (12-10): the Crown against a Candlewake computer, a game of three on Noonfork

Window check (12-10 10:58Z, after the director's note on a letterboxing fault in the kit's playbox.py): this round used the repo's `tools/qa/play/play.sh` (own Xvfb at exactly 1600x900, Godot at --resolution 1600x900 --position 0,0), not playbox.py. The shots are 1600x900 and their four corners are game pixels, no black border: not letterboxed.

A fresh AI player who never saw the code played the build at **a2d1484** (head of `claude/ascendant-48h-1209` at 08:12Z: round 7's
write-up plus lane battle's watch markers; **before** the build session's computer-player / facing-the-Candlewake work, which had not
landed). Round 8 ended early, so round 9 started early, as the director's brief allows. Frozen worktree. The player got only
`tools/qa/play/NEWCOMER.md` plus: tick "Candlewake (preview)", Noonfork with 3 seats, play the Aurel Crown; the Candlewake and the
Thornmane Clans were Computer (Normal); cap 45; four closing questions. 1600x900, software rendering. Played 08:15-09:28Z.

**No winner at the cap (45 turns played, stopped at the start of turn 46).** The player put the Candlewake out on **turn 15** by storming
the Long Vigil (walls 9/9, garrison about 5). The Clans then snowballed to one stack of about 175-180 plus their ruler; at the stop it
besieged Crownkeep (walls 4/9, holding "likely loss, won 0 of 24"), the Crown down to about 2-4 provinces and about 140 fighters, and
the Clans about 13 provinces. The player had held one siege of Crownkeep on turn 30 (74 attackers wiped, 38 of 95 lost).
**0 crashes, 0 error lines.** About 75 minutes for 45 turns; 25-45 s to resolve a turn, longer late on.

Shots: `docs/newcomer/round9-shots/` (JPEG copies of every shot the player kept). The player's own report and notes, unedited:
`round9-shots/player_report.md`, `round9-shots/player_notes.md`.

## Turn by turn, in brief
- **Setup**: after picking Noonfork the rest of the new-game options went below the fold (`081247_t00_noon.jpg`). Kept the Regent's
  Court preset.
- **T1-T5**: took Larkhill, Highgate; the Candlewake ruler and about 5 seen at Midfold on T4.
- **T6**: lost a 6-army at Goldmead on "likely win, won 21 of 24": killed 5 of 6, lost 1, broke on morale and all were "cut down
  fleeing" (`082223_t06_gmbattle.jpg`). Took Hollowcross.
- **T7-T9**: took Goldmead; swore the Oath of the Dawn. The Candlewake took Highgate with about 10 (Wickwardens, Hundred-Wick, Wax
  Hounds, Guttering Bear, Lamplighter); the Clans about 15 + ruler at Bramblewood.
- **T10-T14**: retook Highgate, took Ravenhold, stormed Gloamwood ("Deep Wake: dead rise here, next Combwarden in 3 turns",
  `083356_t12_wake.jpg`; nobody inside), took Paleford. The Clans took Ashgate from the Candlewake.
- **T15**: beat a 14-strong Candlewake attack at Paleford; the Candlewake host (about 30 + Half-Death) was besieging the Clans' Ashgate.
  Stormed the Long Vigil with 10: **the Candlewake out** (`t16_out.jpg`); their armies left the board.
- **T16-T19**: the Clans (about 25-30 with War Bears, Warchiefs, shamans) hit Gloamwood on T18: the Crown's relief of 9 fought alone
  outside the walls and was wiped, then the 14 inside broke (23 lost for about 3 kills; `084749_t18_bat1.jpg`, `084734_t18_gwbat.jpg`).
  Highgate lost on T19.
- **T20-T26**: Bloodrot curse on Crownkeep; Hollowcross, Oakenshaw, Ravenhold (77 Clans against 15), Goldmead lost. Research tree
  finished by T22 ("nothing left").
- **T27-T30**: Crownkeep besieged by about 70; Dawn Blessing cast (T28); breach battle **held** on T30 (`t30_capital_win.jpg`).
- **T31-T36**: retook Gloamwood and stormed Highgate (0 lost); the Clans grew to about 121.
- **T37-T45**: Highgate (48 lost to 121), Gloamwood, Paleford, the Long Vigil (T41) lost; turtling: recruit, End turn. T46: Crownkeep
  besieged by about 175 + 2 Wallbreakers. Stopped at the cap.

## Where the player was lost
1. **One lost battle destroys the whole army** (T6, T18, T24, T37; `082223_t06_gmbattle.jpg`). A 1-casualty loss on a "likely win"
   forecast cost all 6. The battle viewer's "Why did that happen" explained the morale break; the rule itself ("no retreats, those who
   flee are cut down") they found only on T36 in a march-preview (i) tooltip (`t36_preview_detail.jpg`). "Felt like a bug until I read that."
2. **Relief fights alone** (T18, `084749_t18_bat1.jpg`, `084734_t18_gwbat.jpg`): the march text said "if an enemy army arrives there
   this turn too, you meet outside the walls"; they didn't read that as "your relief fights without the garrison". Same finding as
   round 8 from the other side.
3. **The one-line march forecast leads with the small number** (T30, `090737_t30_gm.jpg`; T35 `091515_t35_f2.jpg`; T36
   `t36_preview_detail.jpg`): "Goldmead: empty now, but not safe: the Clans' ruler (~1) + 1 more next door; if they come: likely loss ·
   won 0 of 24" for a 56-stack. "+1 more" was one more army of about 121, said only in the (i). On T35 one line carried two verdicts
   ("likely win 18/24 ... if the Clans' ~51 come: likely loss 0/24") and they couldn't tell which would happen.
4. **"Your capital was taken"** for the captured enemy capital (T41, `t41_capital_msg.jpg`): "the Long Vigil, your capital, was taken
   by the Clans: you cannot recruit until you retake it." The same screen's province card shows Crownkeep "Capital: yours" and recruiting
   there kept working. (Confirmed from the shot.)
5. **The Clans' growth and strength** (T24 onward): about 35 to 77 in two turns, then 121, then 180, with no visible source; 79 Crown
   against about 70 Clans forecast "won 0 of 24", the only reason given "War Bear: -2 enemy morale". No lever they could find.
6. **Siege odds flipped** between T28 (hold: likely loss 2/6) and T29 (breach battle: likely win 20/24) with nothing saying what changed.
7. **Merge all greyed "no other army here"** with the ruler in the province (`081610_t02_mergehover.jpg`).
8. **Standings**: the click opens the Codex; the standings are a hover (`083308_t12_stand.jpg`, `083317_t12_stand2.jpg`). Same as round 8.
9. Sunlance research card: "Ever-Regent: always known" and still "Research this" (T12). Research finished by T22.

## Broke (as the player saw it)
- The false capital message above (T41).
- End turn's second step: "Seal the orders" appeared a few seconds late; the first click hit nothing (T2, `081659_t02_seal.jpg`,
  `081721_t02_end2.jpg`).
- The ritual "Cast" button needed two clicks; the first only showed a big tooltip (T28, T32, T45; `090432_t28_cast.jpg`).
- Things moving under the mouse: army plates re-arrange after each order (T19: about 8 clicks to order 3 armies in one province,
  `085106_t19_p4.jpg`, `085122_t19_p6.jpg`); recruit rows shift with the fort rows ("Max" twice on the wrong unit); the camera jumps to a
  fort when its card opens (T13, T33 `091213_t33_hg.jpg`); the ruler's card has "Cast a ritual..." where others have March (T8).
- The Candlewake ruler Half-Death is a grey silhouette with an "H" on the Rulers screen (`t28_rulers.jpg`; art waits on the owner).
- The Crown's banner is blue on the title and setup screens but the Crown plays Vermilion (red) in game; the Clans are Cobalt.
- Numbered Chronicle circles on the map during the Plan step look like order numbers and pile up (T3 `081853_t03_plan.jpg`, T24
  `085846_t24_a.jpg`).

## Dull or annoying (theirs)
Turns 37-45 pure turtling (open capital, Recruit, Max, End turn, wait, Seal, wait 40 s, a "province lost" popup); the Chronicle and
modal popups to dismiss every turn; many clicks for stacked armies; each recruit block counted as several orders ("17 orders").

## Liked (theirs)
The forecasts and their (i) reasoning; turn-start danger popups with odds and options (`t27_siege.jpg`); the battle viewer's "Why did
that happen" with real arithmetic; holding the capital on T30 ("felt great"); the ritual-cast and Oath previews (`090426_t28_rit.jpg`);
Chronicle filters, Show on the map and Watch; honest fog ("≈10 · 2 turns ago"); the Standings hover stating the win condition.

## Top 5 (theirs)
1. Teach the rout rule on the first forecast ("if you lose, the whole army is destroyed"); consider letting some who flee survive.
2. Stop clickable things moving: plates, recruit rows, the camera on opening a card; "Seal the orders" at once, or a one-step End turn.
3. The one-line forecast leads with the biggest threat; label which verdict assumes what.
4. Fix the "your capital was taken / cannot recruit" message for a captured enemy capital.
5. A late-game catch-up or something to show it: enemy strength over time, things to spend on after research ends.

## Closing answers (verbatim)
**(a) What makes the Candlewake different, as I saw them from outside?**
- Candle- and wax-themed units: Wickwardens, Hundred-Wick, Wax Hounds, Guttering Bear, Lamplighter. Later I saw Combwardens, which
  looked like risen dead.
- Their ruler, Half-Death, is a god who "returns at the capital if slain", with the ability "Harvest".
- Their mandates were Iron Discipline and Kindling, and their path was Oath of the Kept, Golden Wake and Thicker Tallow.
- In play they were the weakest seat: small armies early, one big host of about 30 plus Half-Death that went off to besiege the Clans'
  Ashgate. They were knocked out on turn 15 as soon as I took their lightly held capital. Their whole host simply vanished, and the
  "god returns at the capital" never mattered.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
- **Who was winning:** yes, from the Standings hover (provinces, land income and fighters seen).
- **Who was next door:** yes, from colour washes and the "in sight now" plaques.
- **Ganging up:** I could see that the Candlewake and the Clans fought each other. The Clans took Ashgate from the Candlewake, and the
  Candlewake besieged them back. The Standings tooltip says there's no diplomacy, so nobody can formally gang up. Even so, after the
  Candlewake went out, it was simply me against a runaway Clans.

**(c) What did I see of the Candlewake's flame, harbours, Wake, rituals and risen dead from outside?**
- **Wake:** I saw a "Deep Wake" note on Gloamwood ("dead rise here, next Combwarden in 3 turns") and the "Golden Wake" path name.
- **Risen dead:** about 10 Combwardens sat at the Long Vigil.
- **Flame and rituals:** I never saw a Candlewake ritual cast on me. I never noticed a "flame" mechanic.
- **Harbours:** I never saw a harbour or anything naval.

**(d) What did I never understand?**
- Why the Clans' armies were so much stronger per fighter, and where their sudden extra fighters came from.
- Why a reinforcing army fights separately from the garrison it reinforces.
- What "kept power" really does.
- What the Candlewake's flame and harbours were meant to be.
- Whether there was any way for me to break a 180-stack siege.

## Crashes and error lines
0 crashes, 0 freezes. Godot log of play session r9: the two start-up banner lines and a blank line; 0 `ERROR` / `SCRIPT ERROR` lines,
0 warnings. 1590 play actions logged. The player ran `errors` every 3-5 turns and at the end: empty each time.

## What I could not verify
- How the Candlewake computer played: seen only through the player's fog. The capital was held by about 5 while its host of about 30
  besieged the Clans' Ashgate on turn 15; whether that is the computer's choice or fog hiding more, I did not check.
- Where the Clans' growth (35 → 77 → 121 → 180) came from: absorbed Candlewake land after turn 15 is a guess; not checked.
- Whether the Crown and the Clans were the only ones left fighting the whole second half: the Candlewake was out on T15, so after that
  the "ganging up" question has no third party.
- The capital-message wording is confirmed from the shot; whether recruiting at Crownkeep really kept working that turn is the player's
  account (the province card shows "Recruits: 8 a turn (citadel), 0 ordered").
- This round ran on a2d1484, so it says nothing about the build session's facing-the-Candlewake work (expected ~11:00Z).
