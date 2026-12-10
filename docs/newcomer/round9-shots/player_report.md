# Ascendant: first-evening playtest (session r9)

Setup: New game, ticked "Candlewake (preview)", map Noonfork, 3 seats. Me: Aurel Crown. Computer: Thornmane Clans (Normal) and Candlewake. I kept the default build preset (Regent's Court: the Ever-Regent, Heavy Tithes, King's Roads).
All shots cited are in this folder. My running notes are in `notes.md`.

## 1. How far I got

- I played **45 full turns** and stopped at the start of turn 46 because of the cap. **No one won.**
- **The Candlewake were knocked out on turn 15.** I stormed their capital, the Long Vigil (`t16_out.png`).
- **The Thornmane Clans were winning clearly when I stopped.** They held about 13 provinces and had one stack of about 175-180 fighters plus their god-ruler. That stack was besieging my capital, Crownkeep (walls 4/9). The game's forecast for holding was "likely loss, won 0 of 24" (`t45_final_danger.png`, `t46_end_state.png`). I was down to two provinces and about 140 fighters, and I would almost certainly have been knocked out within one or two turns.
- **Crashes and errors: none.** `play.sh errors` printed nothing whenever I checked (about every 3-5 turns) and at the end.
- **Time:**
  - About 75 minutes of wall-clock for 45 turns.
  - Turn resolution (AI plus replay) took 25-45 s, and got longer late in the game.
  - My own order-giving took 1-3 minutes early on, and about 30 s in the late turtle phase (recruit, end turn).

## 2. Broke

- **False "your capital was taken" message (turn 41, `t41_capital_msg.png`).**
  - When the Clans retook the Long Vigil, the popup said: "the Long Vigil, your capital, was taken by the Clans: you cannot recruit until you retake it."
  - The Long Vigil was the Candlewake capital I had captured. My capital, Crownkeep, was still mine, the province card still said "Capital: yours", and recruiting at Crownkeep still worked the same turn.
  - This scared me into thinking I was crippled.
- **End turn is a two-step action, and the second button appears late (turn 2, `081659_t02_seal.png`, `081721_t02_end2.png`).**
  - Clicking End turn opens the Plan/Chronicle panel with a "Seal the orders" button.
  - That button showed up only after a few seconds, so my first click landed on nothing.
  - Once I learned to wait, it worked every time.
- **The "Cast" button in the ritual panel needed two clicks (turn 28, `090432_t28_cast.png`).** The first click only brought up a big tooltip that covered the panel. The second click cast the ritual. It happened again on turns 32 and 45.
- **Clickable things move under the mouse.** This was my most frequent source of misclicks.
  - **Army plates on the map re-arrange every time I give an order.** Arrows, numbered tokens and "+2" stacks push the plates around, so my next click hit a different army or a province card. On turn 19 it took me about 8 clicks and shots to order 3 armies sitting in one province (`085106_t19_p4.png`, `085122_t19_p6.png`).
  - **The recruit list shifts depending on how many fort rows appear at the top.** Twice "Max" landed on the wrong unit, and I got crossbowmen instead of knights or spearmen.
  - **The camera jumps to a fort when I open its card or recruit there.** My next map click then landed somewhere else (turn 13; turn 33, `091213_t33_hg.png`).
  - **The ruler's army card has a different button layout ("Cast a ritual..." where other cards have March).** I opened the ritual panel by accident on turn 8.
- **Placeholder art: the Candlewake ruler "Half-Death" is shown as a grey silhouette with an "H" on the Rulers screen (`t28_rulers.png`).**
- **New-game screen:**
  - The Aurel Crown banner on the setup screen is blue, but in game the Crown is Vermilion (red).
  - After picking Noonfork, the remaining options were pushed below the fold and I had to scroll to find Start (`081247_t00_noon.png`).
- **Numbered circles drawn all over the map during the Plan step (`081853_t03_plan.png`, `085846_t24_a.png`).** These are Chronicle card numbers, but they look exactly like my order tokens and pile up over provinces. On turn 24 they covered half the north of the map.

## 3. Confused me

- **One lost battle wipes out the whole army (turns 6, 18, 24, 37).**
  - On turn 6 my 6-man army at Goldmead killed 5 of 6 defenders and lost only 1 man. It then broke on morale, and all 6 were "cut down fleeing" (`082223_t06_gmbattle.png`). The forecast had said "likely win, won 21 of 24".
  - The battle viewer's "Why did that happen" panel explained the morale break well.
  - The rule itself ("no retreats, those who flee are cut down") I only found spelled out later, in a march-preview tooltip on turn 36 (`t36_preview_detail.png`).
  - It is the harshest rule in the game, and the first-turn tutorial never told me. A loss with 1 casualty costing every unit felt like a bug until I read that.
- **Gloamwood, turn 18 (`084749_t18_bat1.png`, `084734_t18_gwbat.png`): why my two armies fought separately.**
  - I sent 9 knights and seraphs to reinforce 14 Sunspears inside the keep, in the same turn 30 Clans attacked.
  - The 9 fought outside the walls alone and were wiped out. Then the 14 inside fought alone and were wiped out.
  - The march text had said "if an enemy army arrives there this turn too, you meet outside the walls". I didn't understand that this meant my relief would fight on its own, not alongside the garrison.
  - I lost 23 fighters for about 3 kills. The battle report explained what happened, but only after the fact.
- **The one-line march forecast can mislead (turns 30, 35, 36; `090737_t30_gm.png`, `091515_t35_f2.png`).**
  - "Goldmead: empty now, but not safe: the Clans' ruler (~1) + 1 more next door; if they come: likely loss, won 0 of 24", shown for my 56-fighter stack.
  - I read "~1" and "+1 more" as about 2 enemy fighters and couldn't see how I'd lose.
  - Only the (i) tooltip explained that "+1 more" was a whole army of about 121.
  - On turn 35 the same line said "likely win 18/24 ... if the Clans' ~51 come: likely loss 0/24". It gave two verdicts, and I couldn't tell which one would really happen.
- **The Clans' army size jumped with no explanation.** They went from about 35 to 77 in two turns (turn 24), and later to 121, then 180. I never saw where those fighters came from. Their units also beat mine badly head to head: my 79 against their ~70 forecast "won 0 of 24". I never learned why from what was on screen, apart from "War Bear: -2 enemy morale" being the main reason in every forecast.
- **The siege odds flipped between turns (turns 28-29).** On turn 28, holding was "likely loss 2/6". On turn 29 (walls down, breach battle) it was "likely win 20/24". I didn't know whether that was my Dawn Blessing, the breach-versus-storm rules, or a change in the enemy, and the danger popup didn't say what had changed.
- **Merge rules.** On turn 2 "Merge all" was disabled with "no other army here" while my Ruler stood in the same province. It seems the ruler doesn't count as an army. The tooltip didn't say so (`081610_t02_mergehover.png`).
- **Research ran out.** By turn 22 everything was researched or closed ("nothing left"), and research was then sold for 2 points a gold. That's fine, but it felt like a big part of the game had finished halfway through.
- **The Sunlance research card said "Ever-Regent: always known" but still offered "Research this" (turn 12).**
- **The "Standings" button opens a Codex page.** The actual standings are only in its hover tooltip (`083308_t12_stand.png` against `083317_t12_stand2.png`). I expected the click to show the standings.

**The game's own help usually did answer me.** The march previews, the (i) tooltips, the battle "Why" panel, the danger popups and the Chronicle cards answered most questions within a minute. The gaps were the rout rule, how relief and garrison fights work, and the summary wording of forecasts.

## 4. Dull or annoying

- **The late game (turns 37-45) was pure turtling.** Every turn went: open capital, Recruit, Max, maybe a second citadel, End turn, wait, Seal, wait 40 s, read a "province lost" popup. Nothing to decide.
- **Every turn opened the Chronicle panel and one or more modal popups that I had to dismiss before I could touch the map.**
- **Ordering several armies stacked in one province needed many clicks because the plates kept moving** (see Broke).
- **Each recruit block counts as several orders in the tray ("17 orders"),** which makes the End-turn counter meaningless.

## 5. Liked

- **The forecasts are outstanding.** Every march and storm shows "likely win, won N of 24 test battles, lose ~X% hp" before I commit. The (i) tooltip gives the full reasoning (`t36_preview_detail.png`).
- **Danger popups at turn start** name the threat, give the odds, and list what I can do (hold, sally or relieve) (`t27_siege.png`).
- **The battle viewer's "Why did that happen" panel** shows real hit-chance arithmetic and morale thresholds. The summary named exactly what won me the capital defence on turn 30, Dawn Blessing and the ruler's morale, and that moment felt great (`t30_capital_win.png`).
- **The ritual-cast preview (`090426_t28_rit.png`) and the Oath swearing preview** spell out exactly what will happen.
- **The Chronicle filters, and the "Show on the map" and "Watch" links.**
- **Fog of war is honest:** "≈10 · 2 turns ago" plates and "glimpsed" counts with ranges.
- **The Standings hover tooltip** clearly states the win condition and that there is no diplomacy.

## 6. Top 5

1. **Teach the rout rule up front, and soften what it looks like.** Say it on the first battle forecast ("if you lose, the whole army is destroyed"). Consider letting some fleeing fighters survive. Losing everything after taking 1 casualty felt unfair until I dug out the rule.
2. **Stop clickable things moving under the cursor.** Army plates should stay put when orders are added. The recruit unit rows should keep fixed positions. Don't auto-pan the camera when a card opens. Make "Seal the orders" appear instantly, or make End turn a single step.
3. **Make the one-line march forecast lead with the biggest threat.** For example, "~121 Clans next door could join: likely loss" rather than "ruler (~1) + 1 more". When there are two verdicts, label which one assumes what.
4. **Fix the "your capital was taken / cannot recruit" message** that fires for a captured enemy capital.
5. **Explain or show a late-game catch-up.** The Clans snowballed to 180 fighters, with no visible reason and no lever for me. My research was finished by turn 22, so nothing was left to build toward. A view of enemy strength over time, or new things to spend on, would help.

## 7. Closing questions

**(a) What makes the Candlewake different, as I saw them from outside?**
- Candle- and wax-themed units: Wickwardens, Hundred-Wick, Wax Hounds, Guttering Bear, Lamplighter. Later I saw Combwardens, which looked like risen dead.
- Their ruler, Half-Death, is a god who "returns at the capital if slain", with the ability "Harvest".
- Their mandates were Iron Discipline and Kindling, and their path was Oath of the Kept, Golden Wake and Thicker Tallow.
- In play they were the weakest seat: small armies early, one big host of about 30 plus Half-Death that went off to besiege the Clans' Ashgate. They were knocked out on turn 15 as soon as I took their lightly held capital. Their whole host simply vanished, and the "god returns at the capital" never mattered.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
- **Who was winning:** yes, from the Standings hover (provinces, land income and fighters seen).
- **Who was next door:** yes, from colour washes and the "in sight now" plaques.
- **Ganging up:** I could see that the Candlewake and the Clans fought each other. The Clans took Ashgate from the Candlewake, and the Candlewake besieged them back. The Standings tooltip says there's no diplomacy, so nobody can formally gang up. Even so, after the Candlewake went out, it was simply me against a runaway Clans.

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
