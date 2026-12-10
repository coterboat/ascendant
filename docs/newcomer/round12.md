# Newcomer round 12 (12-10): the Crown on Noonfork again, a second try at the capital question

A fresh AI player who never saw the code played the build at **7eaf0df** (as rounds 10-11) in a frozen worktree, with the same brief as
round 10: only `tools/qa/play/NEWCOMER.md` plus tick "Candlewake (preview)", Noonfork with 3 seats, play the Aurel Crown; nothing said
about the Candlewake; the Candlewake and the Clans Computer (Normal); cap 25 turns, hard stop 13:50Z. Run on spare time after round 11
to give the build session's question a second chance. 1600x900, the repo's `play.sh` (not letterboxed). Played 12:31-13:16Z.

**Won on turn 23** ("Aurel Crown wins", `131600_t24.jpg`, `131608_end2.jpg`). The Clans went out on turn 17 (Fangridge stormed); the
Candlewake on turn 23. **0 crashes, 0 error lines.** About 45 minutes for 23 turns, 1.5-3 minutes a turn.

## The build session's question: can a newcomer still walk into the Candlewake capital while its host is away?
**Yes, on 7eaf0df.** On turn 23 the Candlewake's main army (about 41-43 with its ruler) stood at Highgate next to the Crown's capital;
the Long Vigil held **garrison ≈16** (with ≈15 glimpsed in the next province), walls 9/9. The Crown's 40 from Chimehill got "besiege, no
fight at walls · garrison ≈16 vs your 40 · walls 9/9 · Storm: likely win 24/24 · none fall" (`131441_lv23b.jpg`, board in
`131420_t23.jpg`), stormed it, and won the game. The player's own words: "Their capital stayed weakly held (~16), so I won by going round
their army to their capital." (Round 9 did the same on a2d1484 on turn 15 with a garrison of about 5; round 10 never went there.)

## Turn by turn, in brief
- **T1-T8**: took Larkhill, Goldmead, Oakenshaw, Hollowcross, Threeways (from the Candlewake), Highgate; first contact with the
  Candlewake on T5 ("a wall of text but useful: flame"); Oath of the Dawn on T8.
- **T9-T13**: the Candlewake took Redfallow from the Clans (T9); the Crown lost Threeways (T10), took Ravenhold unopposed (T12);
  Celestial Host on T13. T12: the Clans about 28 in 3 armies, the Candlewake about 30 + ruler at Bramblewood.
- **T14-T18**: massed knights; stormed Fangridge with Storm now (24/24): the Clans out on T17 (`130530_k17c.jpg`, `130648_t18.jpg`).
- **T19**: a 22-army moved to Hollowcross; the Candlewake's 42 hit it there and wiped it ("Why": flame +2 attack, the bigger force;
  `130829_t19.jpg`, `131007_br20.jpg`).
- **T20-T23**: took Redfallow, Bramblewood, Ashgate (40 against 4), Chimehill while the Candlewake host took Highgate, Ravenhold,
  Oakenshaw; stormed the Long Vigil on T23: won.

## Where the player was lost
1. **The march into a doom-stack's reach** (T18-19): they read "No enemy army there now; enemies may still move in" as safe and lost 22
   to the Candlewake's 42. (The shot they cite for that line, `130022_o14.jpg`, is a T14 order to Oakenshaw; I did not find a shot of the
   T18 Hollowcross preview, so whether it named the 42 next door is unverified. The Grimtor preview on T12 did: "rivals' ~64 in 4 armies
   next door, if they come: likely loss", `125617_g12.jpg`.)
2. **No retreats** learned only from the loss report ("The side that loses a battle loses every army it had there", `131007_br20.jpg`).
   Same as rounds 9 and 11.
3. **Mandates and "kept power"**: picked blindly on the build screen (`123225_builds.jpg`); "the Ever-Regent · 4 kept" in the top bar all
   game; the names only made sense on the end screen.
4. **Seat colours**: the new-game swatch said "Vermilion" for the Crown, whose banner is blue; the Clans' red banner plays Cobalt
   (`123210_noonfork.jpg`). Same as round 9.
5. **Research went idle** on T8, T13, T16 ("pick one"), "nothing left" from T22.
6. **Candlewake Wake states** (Sitting Up, Wake-Line, Deep Wake): long tooltips; never clear what they do to the Crown.
7. Merge all greyed with the ruler in the province (`123549_merge.jpg`); what battle spells did in a fight.

## Broke (as the player saw it)
- **The Plan panel opened without its Seal footer** after the first watched battle on T2; "Seal in the Plan" did nothing; End turn
  again fixed it (`123654_t3.jpg`, `123702_seal2.jpg`). The same fault as round 10, on the same commit.
- Numbered markers over enemy fog on the plan view ("1 6", "2 7", "4 5", `123925_plan3.jpg`).
- Recruit rows pushed down by each new fort line; Crossbowmen bought instead of Knights (T8, `124944_rc8.jpg`). A Max click that looked
  dead until the next shot (T23, `131516_rc23.jpg`, `131523_rc23b.jpg`).
- The camera back fully zoomed out after T2 and T22.
- Clicking the capital with an army in it opens the army card, against the hint "click your capital, then Recruit"
  (`125218_rc9.jpg`, `125231_rc9b.jpg`).
- The army chip column re-ordered on click (T3); "Storm now" moves between cards and appears only after an order
  (`130530_k17c.jpg`, `131219_ag21b.jpg`).

## Dull or annoying (theirs)
Closing the Chronicle, a "Province lost" box and the province card every turn, then re-zooming; Esc closes the whole army card, not just
march mode; recruiting every turn (no repeat); two-step end of turn.

## Liked (theirs)
Forecasts before every march and storm ("the best thing in the game"); the battle report's "Why" panel; siege arithmetic and Storm now
with fresh troops ("felt clever"); the Oath screen and research "What it brings"; the Standings tooltip; "You put a rival out" and the
end screen's "The fog lifts"; the map and the Chronicle's chips.

## Top 5 (theirs)
1. March previews warn about big enemy armies next to the target, and say before marching that a loss kills the whole army.
2. Recruit rows that don't move; a sign the click registered.
3. Mandates and "kept power" explained in play.
4. Less per-turn upkeep: keep the zoom, Esc backs out one step, research doesn't go idle.
5. Shorter tooltips (owner, income, garrison first); seat colours that match the banners.

## Closing answers (verbatim)
**(a) Who were my opponents, and what did I learn about them?**
- **The Thornmane Clans** (blue square emblem, red banner) were east of me.
  - They had ~10 to 30 men spread over several armies, plus a citadel capital at Fangridge.
  - They also fought the Candlewake, who took Redfallow from them on turn 9.
  - They were weak and passive towards me. My knights took their land and their capital fell on turn 17.
  - The end screen says they became "the Thorn Wild", which I never saw in play.
- **The Candlewake** (gold triangle) were in the south and west.
  - They kept one big doom-stack of ~40 fighters with their ruler.
  - It used "flame" for +2 attack, and its Combwardens had extra HP.
  - It moved fast and took my lightly held provinces: Threeways, Hollowcross, Highgate, Ravenhold, Oakenshaw.
  - Their capital stayed weakly held (~16), so I won by going round their army to their capital.
  - I learned about their flame and harbour mechanic from the first-contact popup on turn 5, but never really understood it.

**(b) Could I tell who was winning, who was next door, and whether two were ganging up on one?**
- **Who was winning:** yes, roughly. The Standings tooltip gave provinces, land income and fighters seen.
- **Who was next door:** yes, from the map colours and the march previews.
- **Ganging up:** I could see the two AIs fighting each other early (Redfallow), so I knew they weren't allied. The game also says there
  is no diplomacy. But I couldn't tell whether both were targeting me at any given moment.

**(c) What did I never understand?**
- Mandates, and "kept power" / "4 kept" in the top bar.
- What my battle spells did in a fight.
- What the Candlewake's Wake states (Sitting Up / Wake-Line / Deep Wake) do to me in practice.
- What the floating numbered markers over the fog in the plan view were.

## Crashes and error lines
0 crashes, 0 freezes. Godot log of play session r12: the two start-up banner lines only; 0 `ERROR` / `SCRIPT ERROR`, 0 warnings.
1162 play actions logged.

## What I could not verify
- The Candlewake garrison's true size: "≈16" is the fogged estimate on the march card; the forecast "none fall" suggests the storm was
  one-sided, but I did not read the battle report.
- Whether the T18 Hollowcross preview named the Candlewake's 42 (see "lost" 1).
- Whether the Candlewake computer chose to leave the capital that thin (its host was one step from the Crown's capital) or misjudged the
  Crown's 40 at Chimehill; I did not look at the computer's notes ("what the computer was thinking" appears only once you are out).
