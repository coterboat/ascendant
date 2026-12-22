# Newcomer round 19 (12-22): handed the Crown on turn 13, wins by land on turn 20

A fresh agent that never saw the code, playing the merged tree with `tools/qa/play` from a mid-game save. Set up so that a rival would close on a
land win; the player closed on it first, so the rival's warning was not reached (round 20 tries again). Its report as written; its shots were not kept.

No-reading rule: kept. The only repo file I opened was tools/qa/play/NEWCOMER.md. Everything else came from the screen.

## Turn by turn
- **T13.** Told: "Game loaded · The Candlewake can reach Crownkeep in 3 turns" ("about 5 fighters (all of them at Hollowcross). Against the 1 you have there now: likely loss · won 0 of 6. Bring an army home, recruit there, or stand in their way."). Did: 8 Sunspears at Crownkeep because of it; read Standings. Result: capital 1 -> 9, warning gone. (t13_start, t13_codex, t13_standings)
- **T14.** Told: no pop-up. Chronicle (badge 5, I opened it): "A keep finished at Oakenshaw", "The Candlewake took Highgate". Did: 9 to Larkhill to face Highgate, 3 to empty Oakenshaw, 7 recruits. Result: their 5 moved off, Highgate left empty. (t14_start, t14_chronicle)
- **T15.** Told: "Research went on by itself". Army card at Oakenshaw, only when I clicked it: "Danger, if they attack you here: likely loss · won 0 of 6. The Candlewake's about 5 (3-7) at Hollowcross could storm Oakenshaw." Did: moved the main army (18) to Oakenshaw because of it; marched on Highgate. Result: Highgate taken, Oakenshaw safe, but Ravenhold and my ruler were left thin. (t15_danger)
- **T16.** Told: "Skip playbacks? · War horn: the Candlewake's armies ≈36 can reach your ruler at Ravenhold; yours there 12" ("won 0 of 6 test battles... Move armies in or out before you end the turn."). Did: hover said reinforcing was still "Likely loss 3/24", so pulled ruler and all armies out to Oakenshaw; took Gloamwood and Hollowcross; researched Shield of Law. Result: Ravenhold lost empty, no fighters lost, ruler safe, +2 provinces. (t16_start)
- **T17.** Told: "Province lost · The Candlewake can reach Crownkeep in 3 turns" ("about 35 fighters (all of them at Ravenhold). Against the 7 you have there now: likely loss · won 0 of 6."). Did: held 30 at Oakenshaw ("stand in their way"), +4 Knights there, raided Paleford and Threeways. Result: they besieged Oakenshaw; both raids worked. (t17_start)
- **T18.** Told: no pop-up; the Chronicle opened with "Oakenshaw is besieged" ("its walls reach 0 at the end of this turn (18), if the besiegers stay as they are. Sally, send relief, or hold."). Did: opened Sally, saw "likely win · won 23 of 24... about 10 of your 34 fighters fall", sallied with everyone but the ruler, cast Dawn Blessing, took Midfold and Bramblewood. Result: won, all 35 enemies dead, siege lifted; but I lost 30 of 33, not about 10. (t18_start, t18_sally_odds, t18_sally_now)
- **T19.** Told: "You are close to a win by land · Your first battle" ("You hold 11 of the 18 provinces. Hold 12 at the end of 2 turns in a row and you win the game. A rival who gets there first wins the same way, and your rivals are told how close you are."); top bar "You: 11 of the 12 provinces that win by land". Did: went for three provinces at once (stormed Ashgate; walked into Ravenhold and Redfallow), ignoring "Likely loss 0/24 if the Clans' ~62 in 2 armies come". Result: 14. (t19_start)
- **T20.** Told: "You win when this turn ends if you keep your land" ("You hold 14 of the 18 provinces... You can lose 2 and still win. Rival armies you can see could march on 3 provinces of yours this turn: Ashgate (the Candlewake), Paleford (the Candlewake) and Redfallow (the Clans)."). Did: hovered reinforcing Paleford ("Likely loss 0/24"), left it; kept the garrison in Ashgate; 5 Knights at home. Result: lost exactly two, finished on 12, won. (t20_start, end)

## 1. How far
8 turns (13-20). "Aurel Crown wins by land", game over on turn 20. Roughly 2-5 minutes a turn; turn 18 about 7.

## 2. Broke
- No crash. `errors` had only renderer start-up lines.
- T20: a click meant to select one army ordered another one to march to that province. Army labels move when you select something, so the label was no longer under the mouse. No warning; I caught it on the card. The same thing happened on T18 (order to Goldmead). (t20_stray_order)
- T18: a tick in the sally list went missed because the list shifts after each tick.
- T19: the Standings box grew a line and covered the "?" button (and on T20, part of Codex).

## 3. Confused me
- The sally forecast said about 10 of 34 would fall; 30 of 33 did. The biggest surprise of the game, and nothing I saw explained it. I did not open the battle report.
- T16's title glued "Skip playbacks?" in front of the most urgent warning of the game; the box starts with playback settings.
- "The Wake", "Deep Wake", "cold wake", "Sitting Up", "4 kept": on screen constantly, never understood; I did not look them up.
- An abandoned fort is taken at once; I had expected walls to buy time.
- "Danger" on the T15 army card never came up as a notice.

## 4. Dull
- Sallying means ticking each army one by one, in a scrolling list that jumps.
- Tooltips are huge and cover the map I'm choosing from.
- Sealing takes two clicks every turn (there is a setting; I left it).

## 5. Liked
- Hover a province, get odds before committing.
- "You can lose 2 and still win", with the threatened provinces named.
- The ritual panel; the orders list with gold left; the two-step "besiege / Storm now".

## 6. Top 5
1. Make loss forecasts honest or give a range (10 forecast, 30 real).
2. Stop labels and lists moving under the mouse; never turn a missed select into a march.
3. Give urgent warnings their own box, first, never sharing a title with a settings tip.
4. Say the land win early: I only played for it from T19.
5. When a warning says "move in or out", show the odds for both there.

## A-D
**A.** Won by land at the end of turn 20, with 12 provinces, the exact minimum. Seen coming from T19 ("You are close to a win by land") and certain from T20 ("You win when this turn ends if you keep your land"). Before T19 I had read the rule once, in Standings on T13, and was not playing for it.
**B.** Yes: T13 (recruited at the capital), T15 (moved the main army), T16 (pulled the ruler out), T17 (stood in their way), T18 (sallied), T19 (went for land). All worked; T18 cost far more than forecast. T20's notice changed little: it told me I could sit still.
**C.** T16: the warning came with one turn left; Ravenhold could not be saved, only emptied. T18: knew what to do, was misled on the price. T20: two of the three threatened provinces could not be held, but the notice said I could afford two.
**D.** Win: last faction standing; or 12 of 18 provinces at the end of 2 turns in a row (Standings T13, notice T19). Lose: capital held by another at the end of a turn (Standings; capital's card "losing it puts you out"); a rival winning by land first (T19 notice). Losing the ruler: the T16 card says it "is lost too", but I never learned whether that ends the game.
