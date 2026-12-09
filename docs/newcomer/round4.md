# Newcomer round 4: a reader's first evening as the Clans (12-09)

A new fresh player (an agent that never read the source; likes Age of Wonders and Heroes, reads everything), the Thornmane Clans
against the Crown (Computer, Normal), default systems, 1600x900, on the build with rounds 1-3's nine lanes and CW-7 merged. Played
through `tools/qa/play/` (session n4); shots in the run's scratchpad (`newcomer4/`). The agent's report, condensed by the director.

## 1. How far I got
- **Won on turn 12** by storming Crownkeep: 13 provinces to 1, 10 battles, about 33 minutes of real time (2-3 minutes a turn).
- No crash, no freeze, `errors` empty every time.
- Did: looked up "storm" in the Codex; gave up ruler power for Iron Discipline, then Sworn Vassals; researched to the Oath fork and
  swore the Oath of the Grove (the Thorn Wild on turn 7); picked spells; recruited every turn; watched battles live and from the
  Chronicle; merged armies; used Esc; read the turn report and the Chronicle.
- **Would I play a second game? Yes, probably**, another faction or Oath. But the win came very fast: one big stack walked up and
  stormed the capital on turn 12. A second evening needs a mid-game and less recruiting busywork.

## 2. Broke
- **The battle log contradicts the bars**: the Crownkeep storm's rounds 3-4 said "dealt 0 (0 of 0 hits)" and "attacks: 0 of 55 have
  landed" while the bars fell 439→214 and 710→438 and the ruler 33→19 (t12_storm_round4_zero_hits.png).
- **"Press Space to play" did nothing** in the battle viewer opened from the final report's "Watch the battles"; Play worked (t12_storm_battle.png).
- **A storm at "likely win · won 24 of 24" cost about 40% of the army's hit points**, with no hint of the cost.
- **A click on open ground after hovering a target gave no order for 2 s** (t12_click_terrain_no_order.png); the name label worked; a
  ruler's march showed on its card only after another click. Maybe lag; it felt lost.
- **The recruit list still moves**: after a few recruits a red line ("X has taken 4 of its 4 recruits", "You took Stonegate on turn
  7…") appears and the rows slide down; a "Max" click missed (t03_recruit_layout_shift.png, turn 12).
- **The Wallbreakers row had no +5/Max** (t08_wallbreakers_row_no_buttons.png).
- **Lines end in "…"** ("Move ordered… Cancel order on the army's card, or…"), and I can't tell if there's more.
- **The tray loses its words** at 9+ orders: "1 → × 2 → × 3-5 ⚇ ×".

## 3. Confused me
- A dense opening and a slow map; the bottom-left hint got me going, but it's small.
- End turn, then a seal: fine once known.
- Siege vs storm: "besiege, no fight at walls"; Storm is a tick on the card afterwards; I found it from "To fight now, tick Storm now above".
- **Map plates**: "≈20", "≈1-2", "35 →" stacked above provinces, some floating far off: five red plates in a column above Stonegate,
  in the sea (turns 11-12). The white selected-province glow hides the terrain.
- "heir in 2 turns" under Crownkeep with no explanation I saw; I learned King Corvane had died from the results.
- I never saw a mandate's effect show up anywhere in a battle or the report. "Kept power 3 of 10": good or bad?
- The Magic tab's spellbook and the need for a Shamans caster only in a long text block (t09_magic_tab.png).
- **The help is good, but there's too much of it**: 6-10 line hovers; the volume, not missing information.

## 4. Dull or annoying
- Recruiting: capital, Recruit, the fort's row, +5/Max per unit, again for each keep. Merging three armies one at a time ("gather
  everyone here" would help). The playout's fixed waits even at 4x. Forecast text so long I stopped reading it mid-game.

## 5. Looks
- The map is pretty (forest spreading, castles, washes).
- **Battles: the armies stand in two blobs and don't visibly clash**; the storm showed defenders on the walls and attackers apart in a
  field, nothing touching (t12_storm_battle.png, t01_battle_rings.png). Selection rings tangle in a big army. Turn 1's battle framing
  was off-centre until F (t01_battle_framing.png). Tooltips are plain dark boxes of text.

## 6. Liked
- The forecasts ("Storm now: likely win · won 24 of 24", garrison vs yours, the danger warning). The turn report and Chronicle (pins,
  filters, Watch the battles, "What the computer was thinking"). The Oath preview and watching the Thorn Wild spread. Esc backs out
  one level at a time. Numbered tokens on the board and in the tray. The battle viewer's "Why did that happen" panel.

## 7. Top 5
1. Make the Normal computer defend its capital: one doom-stack won in 12 turns. A first game should have a mid-game.
2. Stop the recruit list moving; fewer recruiting clicks (recruit everywhere, or a remembered template per fort).
3. Fix the battle viewer: no "0 of 0 hits" while hp drops, Space starts playback, armies visibly close and fight.
4. Tidy the plates: attached to their province, none floating in the sea; the selected army obvious; tray labels with many orders.
5. Storm as a clear choice at the march (Besiege / Storm), with what it will cost, not only the odds; one-line summaries first.
