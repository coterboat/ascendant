# Newcomer round 15 (12-12): the Crown in a game of three on Noonfork, after ticket 17

A fresh AI player who never saw the code played 7d8f838 (ticket 17 merged; suite green) in a frozen worktree, through tools/qa/play/play.sh only (saves now kept across a restart), briefed only to play. Shots cited are in round15-shots/ (JPEGs; the report names them .png; the other ~200 shots were not kept).


Setup: New game, 3 players, Noonfork map. I played the Aurel Crown (Sun and Law, the Ever-Regent) against Thornmane Clans and Candlewake, both "Computer (Normal)". All other settings were left at their defaults.

## 1. How far I got
- I played turns 1 to 27. **I was knocked out at the end of turn 27**: the Thornmane Clans besieged Crownkeep, my capital, breached the walls and won the battle there (t28_out.png). Then I watched one AI-only turn (turn 28) and stopped. Nobody had won yet. The Clans looked far ahead (11 provinces against Candlewake's 1 to 3 on turn 19).
- A turn took about 2 to 4 minutes of my clicking (5 to 15 clicks), plus 20 to 40 s for resolution and the replay.
- No crashes and no freezes. `errors` printed nothing every time I ran it (around turns 10, 15, 19, 23, 27 and at the end).

## 2. Broke
No crashes, freezes or error lines. Smaller problems:
- **Clicking a popup's OK also closed the Chronicle, so my next click went through to the map.** Turn 27: I clicked OK on "Province lost" and then clicked where the Chronicle card's "Crownkeep" button had been. The Chronicle was already gone, so the click selected Oakenshaw on the map (t27_a.png).
- **My script's "close Chronicle" click opened the Menu instead.** On turns where the Chronicle had not opened by itself, a click at the Chronicle's X spot (about 1570,27) hit the Menu button, because the two sit in nearly the same place depending on the panel. The game menu covered the map, and my next recruit clicks did nothing (t25_plan.png shows "recruits cost 0"). The top-right strip moves left when the Chronicle is open (the Standings and Menu buttons move), so what is under the pointer there changes from turn to turn (compare t21_a.png and t22_plan.png).
- **The camera jumped by itself.** Turn 20: I clicked a stacked army plate at Gloamwood and the map panned and zoomed, so the plate I wanted moved from under the pointer (t20_a.png then BROKE_camera_moved.png). The Province card opened instead of the army.
- **Stacked armies were hard to pick.** Several armies in one province show as one plate plus "+2" or "+4". I had to click "+N" to fan them out, and the fanned plates pop up above the province, sometimes off the top edge (t23_a.png: the plates at y about 120 to 170 overlap the Crownkeep banner). Clicking the "6" plate at Hollowcross once selected a different army than the one I meant (t08_hc3/hc4/hc5).
- **Text runs off the bottom of the left card everywhere.** The army and province card always ends in a cut-off line plus a "More" button that overlaps the last line of text (e.g. t14_sel.png "This army sees 2 provinces around it (it h|More", t13_gw.png). The siege odds I needed were below the fold of a long card (t27_b.png).
- **Tooltips cover the thing they describe.** The province tooltip is huge (about 500x400 px). In march mode it often covered the target province and the forecast I was trying to read (t14_gm.png, t21_b.png).
- When I was out, the Chronicle button was greyed (t28_out.png), so I could not reread my own last-turn events in the Chronicle. The Turn report still worked.

## 3. Confused me
- **Why I lost Hollowcross and Oakenshaw on turn 13 with no battle shown.** I had marched the armies out. The provinces just flipped to the AIs, which I only learned from the "2 provinces lost" popup (t14_start.png). I hadn't understood that an empty province falls to anyone who walks in. The help text did not warn me when I ordered the march away.
- **Merge semantics.** "Merge all into the Crown's 13th · no march" (t23_c.png): after I clicked it, the selected army was still in march mode, and I couldn't tell which army a march would move. Merge also showed up as a numbered order in the tray (it isn't instant), but the army plates on the map didn't change until next turn.
- **"Swear" / Oath.** On turn 8 the research screen offered "Oath of the Dawn" with a Swear button. I swore it without knowing what it locked out. Later the Magic tab said "Bastion ... Closed for the rest of the game" (t17_magic.png). There was no warning that swearing closes things for good.
- **Research ran out on turn 25** ("Research: nothing left"). I didn't know the path was finite, or that I should have spent it differently.
- **The Long Vigil siege on turn 17 to 18.** The siege forecast said "no battle this turn", but the Candlewake garrison (23) came out and destroyed my whole 16-fighter army (t19_start.png). The forecast had warned "Storm: likely loss 0 of 24" but said nothing about the garrison sallying against my besiegers, so the loss surprised me.
- **The fog numbers.** "≈10 · 6 turns ago" plates are everywhere. I couldn't tell how far to trust an estimate from 6 turns back. The Clans' stack went from ≈45 to ≈70 between turns 20 and 24 without me seeing it grow.
- **Gold dropped from +87 to +13 a turn** (turns 18 to 27) as provinces fell and Crownkeep was "cut off" (income 0 while besieged). The Plan panel explained the numbers well. What I didn't know was that a siege cuts the capital's income and blocks recruits until it happens (t27_b.png: "no recruits here").
- **Hold vs sally.** On turn 26 the odds read "holding: likely win 24/24". On turn 27 they read "close · won 14 of 24" and I lost. Once the walls were down, nothing told me the attacker would get a free storm every turn or what I could do about it. The card's "Or bring a relief in" was not possible because I had no other army.
- **Turn 1 to 2:** I didn't know the opening "Free Holds" battle at Larkhill was automatic. The battle viewer popped up and I had to find Skip/Close (t02_battle.png).

The game's own help answered a lot: march forecasts ("likely win 24/24"), the Plan panel's gold maths, and the "?" buttons. The Standings tooltip (t19_stand.png) finally told me how to win: last faction standing, and your capital held at end of turn means out. I found it on turn 19. I'd have liked to know it on turn 1.

## 4. Dull or annoying
- **Recruiting is click-heavy.** It takes: click capital, Recruit tab, Max, then End turn, then Seal the orders. I did that every turn. The Plan panel then lists every single recruit as its own line ("Recruit Knights at Crownkeep (1 of 8)... (2 of 8)...", t18_plan.png). That made the order list long and hard to scan.
- **Two clicks to end every turn.** End turn opens the Plan, then Seal. "Review before sealing: Your first game" seems to keep it on. It was fine for a few turns and then got old.
- **Popups at turn start.** The "Province lost" popup, the auto-opened Chronicle and the province card all pile up. I closed 2 or 3 things every turn before I could see the map.
- **Resolution plus replay took 20 to 40 s a turn.** Skip (Space) exists, which is good.

## 5. Liked
- **The march forecast** on hover ("If you march to Midfold: fight the Candlewake, likely win 24/24 · no fighter falls", t13_mf.png). This is the best thing in the game for a newcomer. It saved me several times, for example by telling me Paleford was "likely loss 0 of 24".
- The **danger warnings** on army cards ("Danger, if they attack you here: likely loss...", t14_gm.png) and the siege odds on the fort card.
- The **Plan panel's** gold maths ("Gold 84, recruits cost 80, leaving 4. Income +87...").
- The **Turn report** with "What the computer was thinking". It was genuinely interesting and explained AI moves.
- **King's Roads** two-province moves, with the dashed path and an explanation.
- The map looks lovely, and the province colours made territory easy to read.

## 6. With three players
- **Who was winning:** only through Standings (a hover tooltip, t19_stand.png). By turn 19 it was clear: Clans 11 provinces, me 6, Candlewake 1. There is no always-visible score or province count in the top bar.
- **Did the other two fight:** Standings said "You have not seen a battle between the Clans and the Candlewake, but land has changed hands between them". The Clans took 5 provinces from Candlewake. So yes, but I only knew from that one tooltip. On the map it felt like the Clans just snowballed and then came for me.
- **How to win:** not told up front. I learned "last faction standing; lose your capital and you're out" from the Standings tooltip on turn 19 and from the siege warning ("If Crownkeep falls, you are out of the game").

## 7. Top 5
1. **Say the win/loss rule on turn 1** (capital = life, last one standing) and keep a small always-visible scoreboard (provinces, and armies seen) for all three factions in the top bar. I didn't know the capital mattered until it was besieged.
2. **Warn when a march leaves a province or the capital undefended or exposed** ("Hollowcross will be empty; the Clans' ≈15 next door can take it"). I lost 4 provinces this way without a single battle.
3. **Fix pointer-stability problems:** the top-right buttons that move when the Chronicle opens, the OK popup that also closes the Chronicle, the camera jumping when I click a stacked plate, and the fanned-out army plates that go off screen.
4. **Make common turns cheaper:** a "repeat last turn's recruits" button or recruit queue, one-click End turn after the first few turns, and one grouped line per recruit batch in the Plan ("5 Knights, 80 gold") instead of one line per unit.
5. **Explain irreversible and big choices before they happen:** swearing an Oath (what it closes), research running out, sieges (a garrison can sally and wipe your besiegers; being besieged cuts income and recruits), and what Merge does to orders.

Shots are in this folder (OUT). Key ones: t02_battle.png, t13_mf.png, t14_start.png, t14_gm.png, t17_magic.png, t19_start.png, t19_stand.png, t20_a.png, BROKE_camera_moved.png, t23_a.png, t23_c.png, t25_plan.png, t26_besieged.png, t27_a.png, t27_siege_odds.png, t28_out.png, t28_report.png.
