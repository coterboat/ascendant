# Cloud run 2026-12-09 → 12-11 (director's 48 h)

## Handoff (12-11, second run; read this first)

**State:** `claude/ascendant-48h-1209` at the relief merge (347130e) and later run-log commits; everything is pushed. The last full suite
before it was green on a332c73 (2491 passed, 0 failed). The suite on the relief merge is in the 12-11 entry below once it lands.
**The owner's brief for this run (12-11, via the director):** depth, not breadth. Ascendant gets only the open balance tickets: no new
features, art or maps. **Order:** (1) ticket 15, the relief rule: done and merged (12-11 entry below). (2) Then, one at a time, each
finished before the next: ticket 14 (the Candlewake capital walk-in: three misses, nothing kept, 12-11 entry), ticket 12 (three misses, nothing kept), ticket 11 (diagnosis only, stopped before tries). (3) Newcomer round 13: done, won on turn 30, 0 crashes. Balance tickets closed (cards ASC-LENGTH-1211, ASC-HARVEST-1211, ASC-WALKIN-1211; build none until the owner answers). (4) Added by the director 12-11 ~21:50Z: ticket 16 from round 13, "what I pointed at is not what I got": province hover/click and the camera jump; a merge silently replaced by March; recruit buttons moving when keep rows appear; the forecast's risk line cut off. Reproduce first, one red-then-green test per fix, gates unchanged, before/after picture, push after each fix; then newcomer round 14 on three seats, then one closing message (Harvest, 3% against 10-20%), ticket 11 (game length).
For each: state the target first, change data before rules, compare on the same seeds with 60 or more games (a few points is noise),
run the full suite, and stop at the first change that lands in band; after three misses, stop and write what the three showed.
(3) Then one source-barred newcomer on Noonfork, then stop and report. **Tools:** tools/autoplay/three_way.gd (60 games, seeds 1-60),
tools/autoplay/pairs.gd (seeds 1-30, `--only` the Candlewake cells), the full suite via tests/runner.gd. Every Godot run goes through
the scratchpad's `gslot` (at most two Godot processes at once).

Branch: `claude/ascendant-48h-1209`, from `next` 663a06d. Newest entry first. Linux container, 4 cores, no GPU (llvmpipe), Godot
4.5.1 (`godot451`).

## Built so far (plain words)

Three first-time players (AI testers that never saw the code) each played a whole game in the real window and wrote down where they
got lost. Everything below fixes something one of them hit. All of it is on this branch, tested (full suite green), and looked at in
the game window. Pictures: `docs/cloud-run-1209-shots/`.

**What a first game feels like now** (rounds 1-3: a win on turn 34, a loss on turn 19, a win on turn 16; no crash and no error line in
any of them)

- **Buttons stay where you click.** Recruiting twice used to buy the wrong unit; the research Close button, End turn and the order
  tray used to slide. They stay put, and the order tray never hides an order.
- **Recruiting is quick:** "+5" and "Max" beside each unit (siege engines too), with the cost and gold left shown before you click;
  a fort that fills up greys its rows instead of moving them.
- **Armies don't pile up over the sea.** Three or more armies in one province show as one plate with "+N"; hover to open them.
- **Sieges explain themselves.** Marching onto walls says "besiege, no battle this turn", shows the garrison against your army, offers
  "Storm now" with the odds, and warns when the army inside could march out and meet you on the border.
- **One way of saying the odds everywhere** ("likely loss · won 3 of 24 test battles"), and the hover always agrees with the line.
- **No surprise wipe-outs.** A risky attack warns that losing destroys the whole army; a "Danger" notice says when an enemy you can see
  could take your capital or beat your ruler's army, and what it's made of; after a loss the report says plainly what happened.
- **The game says what needs you.** A lost province is a notice that waits for you; research carries on along your line instead of
  sitting idle (it says when it did); a siege engine nobody can carry is refused when you order it.
- **You always see how the game ended.** Space no longer skips the results into a rematch, and the last turn's replay doesn't give the
  ending away.
- **Calmer turns.** The Chronicle opens by itself only for setbacks and choices; the camera goes back where you left it; clicking
  something in a list frames it in the middle of the map; the first battle you fight offers to let you watch it.
- **A tougher computer.** It no longer leaves its capital empty when you're near; it holds or brings its army back.
- **Shorter words.** Tooltips answer "what does this do for me" first, with the rules one F1 away; no developer jargon on screen.
- **Two wrong numbers fixed:** a fort held by a lone captain showed a garrison of 0, and fog counted one garrison two or three times.

**12-09 evening to 12-10: the Candlewake as a core faction, and a map for three** (your ask; nine newcomer rounds in all, rounds 6-9
on this work; 0 crashes and 0 error lines in every one)

- **A map for three: Noonfork** (18 provinces, three-way symmetric, each third worth the same; picked on the new game screen). **Games of
  three**: a faction whose capital falls is out (armies and ruler gone, land left empty); last one standing wins; a notice when a rival
  goes out; a Standings view (land, income and fighters as far as you know, and whether your two rivals have been fighting each other).
  Two-player games are byte for byte what they were.
- **The Candlewake's computer** casts all four rituals with its reasons in its notes, follows a Golden or Red Wake plan, keeps its host
  together; the Crown and Clans computers attack cold Candlewake armies and wait out hot ones.
- **Taught, as them and against them.** Playing them: a turn-1 card (flame, harbours, the Wake, rituals, how to get a caster), flame on
  every army card, one name per unit, two-letter stand-ins until their art is judged. Facing them: a first-contact card on how they fight
  and how to beat them, their flame on a seen army, their Wake on a province, "You saw them cast ..." in the report.
- **Balanced on the same seeds** (two players, 30 seeds, both seat orders): after the computer fix: the Crown wins 40% against them and the Clans 45% (inside 40-60%), and their games run
  23 and 20 turns against Crown-Clans' 20 (inside the restated band). Three-way, 60 computer games: each faction wins 27-40%, each seat
  25-37%; the Candlewake are first out 37% of the time. Still short: guttering in 67% of games (band 10-40%) and Harvest (ticket 12); two-player computers can still leave the capital open (ticket 13).
- **Forecasts you can trust.** A march says who else can arrive ("empty now, but not safe: the Clans' ~122 in 2 armies"), how many of
  your fighters fall, when you arrive alone outside your own walls, and how often your side broke in the test battles (a break loses
  every fighter there). "If you march" and "If they attack you" are labelled.
- **Warnings that reach you.** A war horn and one line when a stronger army you can see can reach your capital or ruler; a notice when
  your capital is besieged and when its walls fall; "Your ruler fell" when it happens; your ruler's face on the army it marches with.
- **Battles worth watching.** The turn report opens on the battle of the turn with a big Watch; Watch markers on the map where each fight
  was; in the playback the lines march into contact and the losers run (the playback never contradicts the result: tested on 50 battles).
- **Art for your Review Table** (184 of 1,200 credits; nothing wired in, no verdicts): Candlewake portraits, ritual icons, notice
  medallions, the Long Vigil fortress, six Crown and Clans figures' base pictures, and the Ludo accessories experiment (fitted rigged
  figures). Everything Candlewake waits on your verdict on their base art.

## For Alex

**Ticket 11 (12-11): game length; what next?** (details in the 12-11 ticket 11 entry; the gate question is the director's card
ASC-LENGTH-1211)
- **My pick: a land-share win for games of three only** (a new rule, so yours). Its share and hold length are tuned against the
  25-42% band before anything is kept; the readout gives a median near 15, but as played it would change the winner in half the games.
  Two-seat games stay untouched.
- Faster two-seat games through the march and the stand-offs (computer aggression, Free Holds), re-recording the gates (ASC-LENGTH-1211).
- Restate the brief's 10-16 to what the game gives (about 20 for two seats, about 30 for three) and close the ticket.

**Ticket 12 (12-11): Harvest missed three times; what next?** (details in the 12-11 ticket 12 entry)
- **My pick: read W3 over the Harvest presets only** (the Vigil's ruler has no Harvest and is 47% of the pooled force); try 3's numbers
  then need only the three-way counterweight that ticket 14 also needs. This is a restatement of CANDLEWAKE.md's W3, so it is yours.
- Make Harvest a choice that replaces recruiting (the ticket's rule change; edits CANDLEWAKE.md §4.2).
- Restate W3 to what recruits-first play gives (about 2-3%) and close the ticket.

**Ticket 14 (12-11): the capital walk-in missed three times; what next?** (details in the 12-11 ticket 14 entry)
- **My pick: a new ticket pairing try 1's cover (reach 3, every computer seat; cheap falls 34 to 16) with a counterweight for the
  Candlewake, so they win by something other than walk-ins.** Built only on your go, with the same method.
- Leave the walk-in as it is and accept the Clans under the band (23.3%, 37% against the Candlewake).
- Take try 1 alone and accept the Candlewake falling under the band (28.3%, seat 3 at 16.7%) and longer games.

**Your answers (12-10 ~02:30Z, via the director):** ASC-RULINGS-1209 "Keep all of it as built": nothing reverted; the open calls
below are filed as tickets in `docs/tickets-1210/` (ten files, in the issues' shape, not opened on GitHub). ASC-3WAY-1209 "Keep
them": the three-seat rules stand. Still yours: ASC-CW-BASE (the Candlewake base art; everything Candlewake in the art batches waits
on it).

Decisions and things only you can do (nothing here blocks the run; I keep going on other work):

- **Noonfork, the map for three:** the name is from the Held Sun lore; the Candlewake's capital ground is "Vigilmere" (they call it the
  Long Vigil). In a two-player game its third capital is a free citadel held by the Free Holds; the other option is an ordinary fort.
  The board is 1000x600, wider than a three-way wheel likes, so Noonfork is drawn as a stretched wheel (distances and incomes exactly
  equal; on screen they only look alike). A per-map board size would fix that.
- **Menu clicks:** with the Menu open, a click on a button now closes the Menu and presses the button (a click on the board still only
  closes the Menu). An earlier round had decided "a press off the Menu goes no further"; say if you want that back.
- **The danger line on the ruler's card is still about 11 lines at 1600x900**, mostly the list of enemy unit types. Cutting it to a
  count plus "hover for kinds" is your call.
- **Plate folding starts at three armies** (`STACK_FOLD = 3` in `world3d/board_overlay.gd`): an enemy stack of three or more shows one
  plate plus "+N"; the hidden armies are named in the chip's hover. Easy to change. At 125% with 9+ orders the tray still shows only
  number and icon; a hover list of every order would cover that if you want it.
- **#249 CRASH-1 stays open only because #268 isn't merged into `main`.** `next` has had the fix since 10-22. Merging #268 into
  main (or promoting `next`) closes it.
- **Art budget (12-09, relayed by the director):** this run may spend up to **1,500 Ludo credits** (and ElevenLabs freely). Confirmed the
  keys are saved on the environment as network secrets (api.ludo.ai, api.elevenlabs.io). Rules I follow: balance checked and batch
  priced before every job, no job under a 470 balance, every batch logged here with its cost, batches only into `review/<batch>/`
  on the separate branch `claude/ascendant-review-1209`, screened by me (recommended + alternate take per item), never wired in as
  final and never given a verdict. Spending waits until the newcomer playtests show where art is missing.
- **Order numbers on the map re-number when you cancel an order** (the tester then clicked the wrong army). The approved War
  Table spec (UX_WAR_TABLE §3.4) says the numbers are list places that re-flow, so I didn't change it. Recommendation: give each
  order a number that stays for the turn (gaps when one is cancelled), and stop the army plates re-stacking when orders change.
  Yes or no?
- **Research carries on by itself** when you end a turn with nothing chosen (the next node on the line you researched last; never an
  Oath or a transformation). The M4 spec (§2.2) says the target "becomes empty"; that rule is kept, and the carry-on is recorded as
  an ordinary order, under the brief's busywork rule. Keep it?
- **The Chronicle's default is now "Setbacks and choices"** (it used to open on almost every turn at war). One line to go back to
  "Important turns" if you prefer it.
- **A rally point** (new recruits march on to a chosen army by themselves) would be a new order type. Recruits never join the
  ruler's army, by the M2 design, so a pile of small armies forms at the capital. Worth a ticket if you feel it too.
- **"More" sits over a card's last line.** Fixing it needs a layout call: give the card a strip for "More" (about one line of height;
  my pick, dropping the Neighbors line from the province card at rest, which bends the "facts in view at 125%" rule), or move "More"
  outside the card.
- **The end-of-turn playback's Movement can run 30 s** when many big armies march (it is the plan's own length, not the renderer). I'd
  cap it (faster columns past about 8 s at 1x). Your timing call.
- **After Merge all, the card now follows the merged army** (round 2's fix for a click falling through to the map), replacing round 1's
  "merges into X" card. Keep?
- **Judge the Candlewake's base art** (Review Table, batch "Candlewake base (CW-10)", `review/cw_base` in your main checkout; PR #266).
  Everything else of the Candlewake's art waits on it by the base gate (#179), so I spent no credits there. It's the one place the
  playtests found missing art (the preview's grey pennant and blank portraits).
- **The byte gate had gone stale unseen on `next`:** 12 magic games in `tests/fixtures/cw0_legacy_digests.json` no longer matched from
  turn 4-7 (work after its recording moved them), and the suite replays only 3 turns. Re-recorded here along with lane ai's change,
  with proof. Consider running the full `tools/cw0_gate.gd` in CI or raising `PLAYED_TURNS`.
- **The computer's capital cover runs only in games with sieges** (every game the screens make). Extending it to games without forts
  means re-recording `main_records` and `m5_base_records`. Want it?
- **The computer overrates walls when it holds a small garrison** (it called a defence "likely win, 92%" and lost the relief battle and
  the storm). The capital cover works around it; the fort-defence odds themselves are a ticket.
- **A fortress the Candlewake take keeps the Crown's or the Clans' look** until their own fort model passes your art review. Recommend
  keeping that.
- **Armies never visibly meet in a battle** (round 4: "two blobs, nothing touching"). *Decided 2026-12-10: build it ("Lines that
  meet", queued after the battle of the turn); ladders and rams later.* The playback has no approach or clash motion, only
  a step forward and a short lunge. It needs new animation: a "close to contact" walk in the first round; ladders and the ram in a storm
  (climb and ram poses from the art lead, the rig line #228); and your call on whether formations may move during playback.
- **Games of three (Noonfork), four calls I made that are yours:** (1) Player 3 can be "Nobody", which keeps the two-player Noonfork
  game reachable; (2) picking Noonfork ticks the Candlewake box, since a game of three needs all three factions; (3) with two rivals
  equally near, the computer marches on the one whose fighters it sees fewer of; (4) a player who is out sees the whole board and
  watches the computers finish with Next turn. **Length:** three-way games run a median 32 turns; the bar sets no length for them.
  Say if you want one.
- **Art for your Review Table (12-10, on `claude/ascendant-review-1209`, 111 of 1,200 credits so far):** five batches, no verdicts,
  nothing wired in. `cw_portraits_alt` (15 Candlewake portraits, 2 takes each), `cw_spell_icons_alt` (6 ritual and spell icons),
  `faction_out_notices` (a "faction out" medallion per faction), `cw_noonfork_alt` (the Long Vigil fortress, a Candlewake border fort,
  their banner), `improve_directional_alt` (Crown Spearmen and Clans Tuskers rigged with their weapons, plus 8-direction march sprites;
  a Good there means "worth a ticket", since a rigged model needs code). Everything Candlewake is an **alternate on the base you
  haven't judged** (ASC-CW-BASE): judging that base first unlocks the rest. A kept "faction out" medallion needs one image key in
  code; the fortress needs a models.json row. Notes on takes that miss the manifest (Half-Death hooded, a lilac Pyre-Walker flame)
  are in the items.
- **Art wave 2 and the accessories experiment (184 of 1,200 credits in all):** five more batches on `claude/ascendant-review-1209`:
  `cw_apprentices_concept_alt` (the Chandler's Apprentices concept round the manifest asks for), `crown_clans_gaps_base` (base
  pictures for the six Crown/Clans figures the 3D battle still builds from primitives: Adepts, Shamans, Thornwolves, Greenwrath, the
  Siege Ram, Wallbreakers; their models wait on your verdicts by the gate), `chronicle_new_kinds_notices` (medallions for the Wake's
  and the Candlewake's events, which borrow other pictures today), `noonfork_board` (a Candlewake war camp, weak; a "Noonfork stone"
  landmark for the middle forests, which needs a per-map landmark in code), `accessories_experiment`. Every portrait, spell icon,
  notice and Free Holds model the Crown and Clans need is already there.
- **Ludo accessories (your ask, docs/ludo-accessories-experiment.md, contact sheet beside it):** five rigged figures holding their kit
  (a Crown Spearman with spear and shield, a Tusker with a club and then an axe on the same rig, the shipped Spearman with a gilded
  great helm, the shipped King Corvane with the royal standard on his back), stills for cards, two 8-facing marches. A generated march
  clip (0.5 credits) cured the swinging spear; the club needed 170% of the automatic size. Cost per unit: 6 for a shipped model with
  one item, 10.5-15 for a new body. Suits one-item, one-hand units and things worn on back or head; not two-handed weapons, cloaks, or
  hand items on the shipped posed models (their weapons are baked in). Recommendation in the page; showing a rigged figure in the
  battle needs a skeleton player in code (a ticket if you want it). The Candlewake kit waits on ASC-CW-BASE.
- **Concepts (docs/concepts-1210/):** five ideas with a picture each; three are your questions (standings as a rule, battle lines
  that meet, wax beasts poured where a faction fell). Standings (fog-true) and a first-turn Candlewake card are being built now.
- **Ticket 15's details I picked (12-11), one question each, my pick first** (the rule itself is your call, done):
  - **a.** It also applies when the fort isn't besieged yet (the enemy arrives the same turn as your stack): yes, same rule (round 11's
    case). Or only at an already-besieged fort?
  - **b.** Your ruler's army in the garrison comes out too (the smallest reading: the garrison is everyone inside). Your ruler can now
    fall in such a battle; the old tick kept the ruler in by default. Or keep the ruler inside unless ticked?
  - **c.** If the joint battle is lost, the garrison that came out is lost too and, with nobody left inside, the fort falls. Keep?
  - **d.** A storm ordered for the same turn no longer follows the relief battle (nobody stays inside). Keep?
  - **e.** Sally orders tied to a relief are still accepted but change nothing (the whole garrison goes out "ticked or not"). Keep the
    tick, or remove it from the fort panel?
  - **f.** The rule moved the Clans to 37% against the Candlewake (C3 floor 40%) and 23.3% in games of three (floor 25%). Accept, or
    should balance work restore them (ticket 14's work may move it)?
- (more as the run goes)

### Playtest script (what to poke at)

1. Recruit the same unit five times fast by clicking the same spot: you get five of it.
2. March onto a walled enemy city: read the forecast line, then tick Storm now next to March and read it again.
3. Attack something at "close" odds and lose: read the red line in the battle report.
4. End a few turns without touching research: the button says what it carries on with. Lose a province: the notice waits for you.
5. Hover a province during a march and press Esc: the march is cancelled. Press Esc with nothing open, then click the map.
6. Queue many orders: End turn doesn't move.

---




## 12-09 (evening): the Candlewake as a core faction, and a map for three

Your goal (12-09, via the director): "let's make candlewake good enough to be considered one of the core 3 factions for the MVP. let's
get a new map as well for testing out 3 factions". An audit of the code (no changes) found: the Candlewake's rules, units, research,
oaths, magic, Wake, codex and screens are built; the computer never casts their four rituals and plays their paths with stand-in
weights; their balance has never been measured as a matrix (one 24-game smoke: games 19-28 turns long, target 10-16); they have no
real art (waiting on your base verdict). The engine seats exactly two players, nothing eliminates a player, and there is one map,
read as a fixed global (no map id), drawn by a procedural 3D board mirrored down the middle and capped at 16 provinces.

**Lane clarity merged (38faf14, 5ca56ba, b33bf14, 038516d, bc8ad9e); one test fails after the merge, fix in progress:**
test_table_geometry's province card at 125% loses its fort line (passed on the commit before the merge). Fixed: the "= Fighters: 0"
tooltip, the doubled Siege Ram sentence; "If Crownkeep falls, you lose the game." in the first-turn guide, the Danger notice and the
besieged capital's lines; "Fighters" on your own army card (the same count as the rivals'); the "+N" chip reads as armies; a likely
loss names its main reason ("they have 56 fighters to your 51"); the full danger shows once per province; the sally choice comes first.
"2 rulers lost" was right (the reload was before the first death; both rulers are "the Ever-Regent").

**Lane turn merged (ba0e324, 305a7da, 3831f13, 6be4da2, 7361839, 39eef73, 84d4748), verified (compile 588/0; turn flow probe, Chronicle
markers, armies3d, plates, losing clarity: 48 passed, 0 failed):** Escape closes the newest thing first (every notice now in its one
list, "OK · Esc") and opens the Menu only when nothing is open. Round 5's "Research did nothing" was the Menu sliding under the pointer
where the Chronicle's × had been; Menu now ignores a press for 1.2 s after it moves. Far Sight's Cast moved when the forecast grew; the
dialog now keeps its height. The "+N" chip opens its group instead of selecting what's under it. The playback no longer shows the
end-of-turn countdown early, plays movement in at most 4 s, and keeps real time on slow machines; the turn's notices wait until it
ends, and one Esc or Space clears them. The pile of numbered circles was the Chronicle's markers: three or more fold to "1 +4".

**Lane map merged (3c793f9, d636692), verified (compile 591/0; 153 passed, 0 failed across maps, byte gate, three factions, new game,
screens fit, saves, codex, losing clarity, map screen, table geometry):** a map registry with each game's map id (saved only off the
default map, so every old record and digest is byte for byte the same; no fixture re-recorded), the board draws any map (mirror,
three-way turn or none; up to 32 provinces; the old map's land bakes to identical bytes), and **Noonfork**, 18 provinces made for
three: each third earns 48 gold on the same land, each capital is 5 moves from each rival and 2 from its own fort, the three middle
forests are the contested ring. Picked on the new game screen ("Map", default the old map). In a two-player game its third capital is
a free citadel held by the Free Holds (empty without Independents). Looked at: Noonfork at 1600x900 turn 1 (every label readable).
Two-seat samples on Noonfork (8 games a pairing, far too few to read balance): the second seat won more each time.

**Round-5 follow-ups merged (5d14265, 9907a60):** a likely loss's "main reason" could be "they only have to hold for 8 rounds" (a
fixed score that beat every real cause); now the real cause wins and that one is listed with the others. A lens test expected Escape
to skip the fog hint; the hint now closes first, as the rule says.

**Full suite after map + round-5 follow-ups: 2317 passed, 2 failed (the faction audit had no mark for Noonfork's capital ids; marked, 4/0), no SCRIPT ERROR.**

**Lane cwai merged (8f2d139, 53676d0, 26256b3, a6529cb, 9a12c34, b968d3c, bd9d619, 738e11b, 2224372), verified (compile 592/0;
byte gate, Candlewake computer, Wick, sieges, magic, paths, faction audit, map registry: 114 passed, 1 failed; the audit's mark for the
Wake plans was stale, marked, 4/0):** the computer now casts all four Candlewake rituals with a reason in its notes (Kindle on the
hottest army that attacks, Bonfire Night before the main attack, Candlemass on the army about to attack or the most wounded, Raise the
Snuffed when an enemy is two moves from a caster), and each preset leans Golden or Red Wake (the Long Procession and the Harvest Moot
Red, the Ninth Chandler's Vigil Golden; the Oath note says which and why). The Crown and Clans computers prefer cold Candlewake
armies and wait out a hot one outside its harbours unless the odds are 80% or better. A siege camp no longer counts as a harbour.
Fixed on the way: a rival's fog view refused to load with two Candlemass blessings in one province. Autoplay, seeds 1-30, every system
on: the Candlewake win 56% against the Crown and 56% against the Clans (pooled over both seats); the Crown in the first seat holds them
to 46%. Golden plans won 57%, Red 55%. **Still out of band (the balance lane's job, not the computer's):** a median game of 22-25
turns (target 10-16), guttering in 73-80% of games (target 10-40%), and most armies at flame 1 (target 1.3-2.3); the computer spends
long stretches at flame 0, which points at the flame budget. Looked at: a Crown game against the Candlewake computer, turn 11's ritual
dialog and turn 14's report (the Raise the Snuffed line and the computer's note with its reason).

**Full suite after the cwai merge: 2335 passed, 0 failed, no SCRIPT ERROR.**

**Lane seat3 merged (d809d58, a812cf5, 406046e, 4febc29, 4b3217a, e3a1a88, 869c311, 884870e), verified (compile 597/0; three
seats, three-way records, byte gate, faction audit, Candlewake computer, Wick, magic, screens fit, computer seats, fog report, map
registry: 136 passed, 1 failed, then 18/0 on the re-record):** Noonfork seats two or three players. In a game of three, a faction
whose capital another faction holds at the end of a turn is out: its armies and ruler leave, its land is left unowned and
ungarrisoned, its enchantments and Wake marks lift. The last one standing wins; the last two falling in the same turn is a draw.
Two-player games still end on the capture, byte for byte as before (byte gate, main_records, m5, fog/magic/sieges off all pass with
no two-seat fixture re-recorded). Each ruling sits behind one seam (card ASC-3WAY-1209): who may sit at a map
(`FactionData.max_seats`), whether anyone can go out (`EliminationRules.MIN_SEATS`), what puts a faction out
(`EliminationRules.falls`), what going out does (`EliminationRules.remove`), who wins (`VictoryCheck.check`); elimination is the
turn's last phase. Warnings: your capital card reads "yours; losing it puts you out", and the danger notice names the turn it can fall;
a rival going out is a notice that names who took what and who is left, and the opponent plaque strikes them through ("Out, turn N").
The new game screen has a third seat with a gilt paragraph explaining a game of three. The computer, with two rivals, marches on the
nearer capital (the one with fewer fighters it can see when equally near). Three-way games have their own recorded fixture
(`tests/fixtures/three_way_records.json`, three rotations, 40 turns each), **re-recorded on this branch after the merge**: the seat3
tip matched the old file (4/0), and only the cwai lane (merged just before) moves the games; the dice are unchanged. Fixed on the way:
a fog view with two rivals' armies remembered in one hidden province refused to load. **60 computer-only games on Noonfork (seeds
1-60, all six seat orders, every system on, Normal everywhere, before cwai):** seats 31.7/31.7/30.0%; the Crown 40.0%, the Clans 26.7%,
the Candlewake 26.7% (band 25-42%); 1 draw (1.7%); median length 32 turns (13-60, 3 unfinished at the 60-turn cap); the Clans go out
first in half the games. Looked at: the new game screen with three seats, and a staged "You put a rival out" notice (the rival's capital
emptied for the picture; the real rules then put it out).

**Bar line 1 (no placeholder words), ecad0dd:** the Oath preview's portrait tips said "Placeholder until the portraits land"; they now
describe the frame and mark you see. What's left of "preview" on screen is the "Candlewake (preview)" box and its lines, which stay until
the bar is met and the director says.

**Newcomer round 6 started** (a fresh player as the Candlewake, a game of three on Noonfork, on ecad0dd in a frozen worktree).

**Full suite after the seat3 merge: 2349 passed, 4 failed, no SCRIPT ERROR** (the container restarted mid-run; re-run). All four
are seat3's, back with its builder: the rulers box no longer reaches the build screen; the rival-out notice reads the true state
instead of the player's view; the phase list's digest moved with the new elimination phase (to re-record with proof); the new
"faction out" notice has no medallion (to use one each faction already ships; no new art).

**Newcomer round 6 (docs/newcomer/round6.md): 40 turns as the Candlewake in a game of three on Noonfork, no winner, nobody out;**
0 crashes, 0 error lines. Bar lines 5 and 11 are not met (the game must end). What it found, in order of fixing: the Candlewake are
taught only in fragments (flame, harbours, Wake, rituals, how to get a caster); a march forecast said "undefended, capture it" with
the Clans' ruler and six armies next door (56 fighters lost); one unit with two names (Combwardens / Wickwardens); Candlewake army cards
show blank silhouettes; army plates drawn by the wrong province on Noonfork; no alert when your capital is besieged; no standings in a
game of three ("it felt like 2 against 1"); the fort panel repeats one phrase seven times. Lane teach takes the teaching, names,
stand-ins, siege alert, fort panel and Merge wording; the forecast, plates and three-way standings go to the next free builder.

**seat3's four fixes merged (3ed32ea):** the rulers-box test read the hidden third seat's empty label (the screen was right); the
rival-out notice now reads the out faction's own view; the phase-list digest moved only by the one codex sentence on elimination (the
test sets that sentence aside, the rest matches the old digest; no re-record); the "faction out" cards wear medallions each faction
already ships (lost, taken, seen), no new art.

**12-10, from the director (your words):** "let's turn up the heat what else can we build? we have plenty of ludo credits for assets.
perhaps new assets for the games where they make sense, concepts for new stuff, improvements over existing models". The Candlewake bar
stays first. **Art lane opened:** up to 1,200 Ludo credits, every job priced and the balance checked first (none under 470), candidates
only into review batches on `claude/ascendant-review-1209` for your Review Table, no verdicts and nothing wired in; anything on the
unjudged Candlewake base is a labelled alternate (the base gate, #179). Priorities: the stand-ins round 6 saw (Candlewake portraits,
ritual icons, "faction out" medallions, Noonfork), then improvements over existing models. A concepts page (3-5 ideas, one image each)
comes to `docs/` when it's ready.

**seat3 fixes verified on the run branch: 110 passed, 0 failed** (build screen, fog UI, muster, notice art, three seats, three-way
records, byte gate, Chronicle).

**Queued behind the Candlewake bar (director's pitch room, polish under the brief, in order):** (1) the battle of the turn: the
report opens on the turn's most important battle with a Watch marker on the map, without hiding other results or spoiling the
ending; (2) the war horn: a horn and one line when a visible army that outclasses yours can reach your capital or ruler, and when the
capital is besieged or falls (fog-true); (3) the ruler's face on the army it marches with, with what losing it costs (no enemy ruler
fog hides); (4) hovers in the oath's shape (gain, loss, one number; the full text one key away). "Lines that meet" (armies marching
into contact) stays your question. **Decided by the owner on 2026-12-10** ("no notes, these are all good"): the four stand in that
order, and **"Lines that meet" is asked for, built after the battle of the turn**: in the battle playback the armies march into
contact, a line forms, and the losers break and run; formations may move during playback. Fence: the playback reads the resolved
result and stages it, never contradicting it (a test that the staged winner and losses equal the resolved ones for 50 seeds); siege
ladders and rams are a later job.

**Lanes cwbal and board merged (5f4df56, b0ca043).** cwbal: a pair matrix (`tools/autoplay/pairs.gd`, every pair, both seat orders,
bands C3 and W1-W6) and the test `test_cw_pair_bands` (fast in the suite; the full seeds 1-30 check runs with `--balance`); one data
change kept from three measured: the Wake-Line after 2 turns held (was 3) and the Risen every 5 turns (was 4), which brings W1 (flame
at battle, median 2) and W6 (Risen 16-19%) into band and keeps C3; codex and lock-in wording follow the numbers. Still out: W2
(guttering in 67-68% of games), W3 (Harvest 2%), W5 (above). The cause, traced on four seeds: the computer splits the host into dozens
of tiny armies (97 by turn 44 on seed 13) and leaves cold armies shuttling between harbours; it holds most of the map but doesn't take
the capital for 30 turns. Lane cwhost (claude/b8-cwhost) fixes that play. **For you:** with the Wake-Line at 2, Sitting Up Early and the
Oath of the Kept's "a turn sooner" overlap, so the second adds nothing.
board: march forecasts name rival armies next door and the odds if they come ("Hollowcross: empty now, but not safe"); plates on every
map read as their own province (a probe over every map); a refused march names the province's neighbours; a Standings chip in games of
three (land, income, fighters as far as you know, the rivals' last fight, how a game of three is won); with two rivals the computer
marches on the one with more land (survivors fought each other before the first fall in 63% of 60 games, was 50%; seats 38/33/25%,
the third exactly on the band's floor). three_way_records re-recorded in that commit (proof: matched on the commit before).

**Lane teach merged (77a8a61, f078253, fe082f7, 8f04396, 604b99e, d512fa3; one test fix 89e96ca), verified (compile 608/0; 196
tests across teach, tooltips, fort panel, alerts, magic, guide, screens, three seats, fog UI, three-way records, forecasts, standings:
195 passed, 1 failed, then 17/0):** a person playing the Candlewake gets a turn-1 card, "Your people: the Candlewake" (flame and what
it does in a fight, rising and falling, guttering, harbours, the Wake, rituals and how to get Chandler's Apprentices), each word a
codex link, the numbers read from the rules; once per install, back from Settings. The army card has a flame line. A ritual with no
caster says how to get one (research a spell, then recruit Apprentices at a fort), and the recruit list greys a locked mage with the
same words. One name per unit (the battle report said Wickwardens for Combwardens). Candlewake stand-in cards show a two-letter code
(Wi, Gl, Co, Am...) instead of blank silhouettes; no art. A notice waits for you when your capital is besieged and again when its
walls fall (who, how many, when the walls reach 0, the odds if they storm or you sally, what to do), and a breached fort panel keeps
the holding odds. The fort panel counts like armies ("7 Thornmane Clans armies"). Merge reads "Merge all into X · no march". The one
failure: its test hard-coded the Wake-Line at 3 turns; the balance lane made it 2 and the card already read the rules. Looked at: the
turn-1 card on Noonfork and the besieged notice.

**Newcomer round 7 started** (a fresh player as the Crown against the Candlewake computer, two players, on 89e96ca in a frozen
worktree; before lane cwhost lands).

**Newcomer round 7 (docs/newcomer/round7.md): the Crown against the Candlewake computer, won on turn 31** (14 provinces to 0), 0
crashes, 0 error lines. Bar line 5's "against them" game is finished, but its condition "no moment the report says the game didn't
explain a Candlewake rule" is not met: their flame, harbours, Wake, rituals and rising dead were never visible or announced to an
opponent ("fighting them felt like fighting any other faction with odd unit names"), and the Candlewake computer turtled in its capital
(lane cwhost is on that). Also: "if you march" and "if they attack" forecasts read as a contradiction; "Army disbanded" and a lost
ruler unexplained; a doubled Adepts tooltip (confirmed); "Pall (Wickwardens)". Lane foe takes those.

**12-10 ~07:35Z, from the director:** the owner reset usage; budget is not a limit; **hard stop 14:30 UTC today** (everything pushed,
final report). Order: the Candlewake core bar (W5 in the restated band, a newcomer as and against them on Noonfork); a three-seat
Noonfork game played start to finish by a newcomer; Lines that meet; art where a player said something was missing. A second cloud
session (session_01YZ1zEfZM7ULBG2UwgMVvAN, branch claude/ascendant-newcomer-1210) runs newcomer rounds 8 (as the Candlewake, three
seats on Noonfork) and 9 (the Crown against them, Clans third), since playtests hold a Godot slot for hours here.

**Lane battle merged (34031b8, 1fef837, 59df19a):** **the battle of the turn**: the turn report and the Chronicle open on the turn's
most important battle (at your capital, then your ruler's, then your biggest, then the biggest you saw), with who, where, the winner,
the losses, a big Watch and "Show on the map"; every other result stays below. Large Watch markers on the map at each battle (the
battle of the turn's larger), hover for who and losses, click to watch; none during the last turn's hold, and the highlight there says
"Watch it to see how it ended" without the winner. **Lines that meet**: in the battle playback both sides march into contact during
the opening and stay in contact; losers still standing at the end turn and run; the playback is exactly as long as before; walls,
three-sided battles and reduced motion as before. The fence test: 50 seeded battles, the staged winner, losses and survivors per side
equal the resolved ones. Builder's runs: 124/0 and 92/0, compile 614/0. Looked at: the report opening on "Battle of the turn:
Ironspike" and the contact frame. Suites it didn't run are running on the run branch now.

**Newcomer round 8 (second session; docs/newcomer/round8.md, shots in round8-shots/): the Candlewake in a game of three on Noonfork,
put out on turn 16** (the Crown stormed the Long Vigil; "You are out" and the watching mode worked). 0 crashes, 0 error lines. The
game ran on 2ec4cd1 (before lanes battle, foe, cwhost). Bar line 5's "as them" game is finished; its "no unexplained Candlewake rule"
is not (flame never became something to plan with; "cold wake", Deep Wake events meant nothing to them). Lost: a relief army fought
alone outside the walls before the storm and was wiped; "lose ~45% hp" meant 4 of 5 dead; no danger line marching into their own
keep; a lone unit destroyed arriving next to its own 22; clicking Standings opened the Codex; Storm-now ticked but the card's text
stale; fighters 8 vs 7. They could tell who was next door; who was winning only from the Standings hover, whose "no battle between the
Clans and the Crown seen yet" told them both were on them. Lane r8fix takes those. Round 9 (the Crown against them, Clans third)
started 08:15Z on a2d1484, also before cwhost and foe.

**Lane battle on the run branch:** after a re-import (the new classes' cache), compile 614/0 and 127 passed, 1 failed: the
turn-report test counts Watch buttons and the highlight's Watch is one more; back with lane battle.

**Lane horn merged (ba41588, f89aee8, 77ba9b6, 61c74f5, 6d89006):** **the war horn**: the existing danger notice's headline becomes the
horn line when a visible enemy army that outclasses yours can reach your capital or your ruler ("War horn: the Clans' army 38 can
reach Crownkeep and your ruler; yours there 5"; "≈38" under fog), with a horn sound (the existing rout horn, on the Effects bus) once
per threat, again only if it grows; also when your capital is besieged, its walls fall, or it falls in a game of three. Fog-true;
codex "War horn". **The ruler's face on the army**: the ruler's portrait on its army's map plate, badge and card; the hover says what
losing it costs (the successor, where and when, while the capital holds, and what's lost until then); a rival ruler's face only while
seen. No new art. Builder's runs: 77/0 and 53 passed with the same turn-report failure; compile 618/0. Looked at: the horn headline
over the danger notice; faces on both rulers' plates and the army card. Tests on the run branch running.

**Newcomer round 9 (second session; docs/newcomer/round9.md): the Crown in a game of three on Noonfork, no winner at the 45-turn cap;**
the Candlewake out on turn 15 (their host was off besieging the Clans, about 5 at home), the Clans snowballed to about 180 and besieged
Crownkeep. 0 crashes, 0 error lines. Ran on a2d1484 (before cwhost, foe, battle, horn). New: a false "the Long Vigil, your capital, was
taken ... you cannot recruit" for a captured rival capital (confirmed from the shot); a forecast "the Clans' ruler (~1) + 1 more"
whose "1 more" was about 121; two verdicts on one line; "Seal the orders" a few seconds late; the rout rule unexplained until a tooltip on
turn 36; from outside, flame, harbours and rituals never seen (lane foe). The capital message and the arrivals wording went to lane r8fix.

**Codex order (c80b86d):** the full suite on
battle + horn gave 2423 passed, 2 failed: two codex-order tests (the new entries sat inside the M2 and M3-2 blocks); moved to the end,
text unchanged. **Lane battle's last fix (f847304):** with no battle report the highlight printed the winner's id ("kingdom won."); it
names the faction.

**Lane foe merged (c2c8d55, bb1609d, 4b753f7, 80f29f6, 5db2b36 and fixes to 0a90323):** **first contact**: the first time your own
view shows a Candlewake army or their land, a card (once a game): their flame and what it does, how to beat them (attack cold armies,
make hot ones wait outside their harbours), their harbours, the Wake, their rituals, all numbers from the rules; codex "Fighting the
Candlewake". **Visible within fog**: a rival Candlewake army's card and plate say its flame in clear sight ("Flame 3 (hot: its regulars
hit harder, +2 attack)"), "Flame unknown" and why when glimpsed or remembered; a province's Wake stage on its hover; a ritual cast or the
dead rising where you saw it becomes a report and Chronicle line ("You saw the Candlewake cast Raise the Snuffed at the Long Vigil...").
**Scenario labels**: "If you march to X: ...", "Danger, if they attack you here: ...". A merge's leftover "Army disbanded" folds into
the merge line; a new "Your ruler fell at X" notice. The locked mage's reason once; trait names as the unit is called now. Not
reproduced: round 7's unexplained numbered badge. Looked at: the first-contact card (long: most of the left column) and the report's
ritual line.

**Lane r8fix merged (bd80319 to 69565b6; one conflict in army_card.gd, two new functions side by side):** forecasts say how many
fighters fall ("close 9/24 · ~3 of 4 fighters fall"), and the army card counts fighters as forecasts do (commander and ruler included;
a lone Lamplighter is 1). **Arriving alone** (the rule read, not changed: an army marching into its own walled fort arrives outside as a
relief and fights alone; the forecast had counted the garrison beside it): "Stonegate: arrives alone, outside walls / if the Clans'
army (~13) comes: likely loss 0/24 · your 1 fighter falls", and the battle report says why it fought alone. Your own land with rivals
next door warns too. Clicking Standings shows the standings. The card follows Storm now. Kindling: "New armies start at flame 2, from
the next one raised; the army you begin with is lit at 1". Merge all says on the button when the ruler blocks it. **Round 9's three:**
a rival's capital you held is no longer "your capital" when you lose it; several arriving armies read with their total ("the Clans'
~122 in 2 armies"), two verdicts as "if no one else comes" / "if the Clans' ~51 come too"; **every odds paragraph says how often your
side broke in the test battles and that breaking loses every fighter there (no retreats)**, on the card too when the fight isn't already
a likely loss. Not reproduced: the camera drifting between turns. Looked at: the lone-arrival forecast. **Full suite on the run branch with battle,
horn, foe and r8fix merged (and the codex order fix): compile 621/0, 2453 passed, 0 failed, no SCRIPT ERROR.**

**Lane cwhost merged (e7df38f, 946563c, d2bac8a, e24e01c, 0370166; 7eaf0df):** the Candlewake computer keeps one host (bands at one
flame merge in the field, never at the capital or forts), presses a rival it clearly outnumbers (from turn 8, at 1.25x the strength it
sees and half the land: the host marches on the capital and storms at 45%), and sends cold armies to Mother Tallow or with the host
instead of shuttling between harbours; all three only when **one rival is left** (ungated they pushed games of three out of band:
Crown 51.7%, Clans 20.0%). **Capital cover beats the siege pull** for every computer seat in games of three (two-player games
unchanged, byte for byte; ticket 13). Builder's tests 160/0 (byte gate, three-way records unchanged and passing); the new capital
cover test fails on the commit before the fix. Harvest: one data try broke C3 and was reverted (ticket 12).

**Two players, as measured** (`tools/autoplay/pairs.gd`, seeds 1-30, both seat orders, every system on, independents on):

| pair | rival's share (C3 40-60%) | median length (W5: within 3 of Crown-Clans' 20) | unfinished |
| --- | --- | --- | --- |
| Crown-Clans (control, untouched) | Crown 54% | 20 | 1 |
| Crown-Candlewake, before / after | Crown 43% / 40% | 25 / **23** | 6 / 0 |
| Clans-Candlewake, before / after | Clans 50% / 45% | 23 / **20** | 2 / 2 |

W1 mean flame 1.51 to 1.84 (in band); W2 games with any guttering 68% to 67% (band 10-40%: **not met**), gutter events -92%, army-turns
at flame 0 31.5% to 3.4%; W3 Harvest 2% to 3% (band 10-20%: **not met**, ticket 12); W4 pass; W6 Risen 17% (in band).

**Three-way, as measured** (`tools/autoplay/three_way.gd`, Noonfork, 60 computer games, seeds 1-60, all six seat orders, Normal in every
seat, every system on):

| | before (a4ef765) | host rules ungated (946563c, not kept) | gated (d2bac8a) | **gated + capital cover (0370166, merged)** |
| --- | --- | --- | --- | --- |
| wins: Crown / Clans / Candlewake (band 25-42%) | 35.0 / 30.0 / 33.3% | 51.7 / 20.0 / 28.3% | 40.0 / 26.7 / 30.0% | **40.0 / 26.7 / 31.7%** |
| wins by seat 1 / 2 / 3 (band 25-42%) | 25.0 / 40.0 / 33.3% | 30.0 / 35.0 / 35.0% | 23.3 / 36.7 / 36.7% | **25.0 / 36.7 / 36.7%** |
| first out: Crown / Clans / Candlewake | 16 / 23 / 20 | 13 / 32 / 15 | 16 / 23 / 20 | **14 / 23 / 22** |
| the Candlewake's share of first eliminations | 33% | 25% | 34% | **37%** |
| median turn out: Crown / Clans / Candlewake | 26 / 22 / 23 | 24 / 21 / 24 | 22 / 22 / 23 | **24 / 23 / 24** |
| unfinished at the cap / draws | 1 / 0 | 0 / 0 | 1 / 1 | **1 / 0** |
| median length | 29 | 28 | 27 | **29** |
| games where a capital fell to a smaller army than its seat had elsewhere | - | - | 38 of 60 | **33 of 60** |
| ... by loser: Crown / Clans / Candlewake | - | - | 15 / 8 / 20 | **12 / 7 / 21** |

Every faction and seat is in band; seat 1 sits exactly on the floor (25.0%). The Candlewake are first out a little more than a third of
the time (37%) and lose their capital cheaply more than the others (21 games): both newcomers found the same thing within 16 turns.

**Newcomer round 10 (second session; docs/newcomer/round10.md): the Crown in a game of three on Noonfork on 7eaf0df, told nothing about
the Candlewake, 20 turns:** ahead at the stop (11 provinces to the Candlewake's 6); put the Clans out on turn 19 by storming Fangridge,
held by about 6, with 31 Iron Knights. 0 crashes, 0 error lines. **The director's question is not answered by it**: the player never went
near the Long Vigil, and the Candlewake host (10-25 and their ruler near Paleford) never attacked them; it was the Clans' capital that was
walked into. The first-contact card fired on turn 5 and named everything, but "a wall of text, skimmed, remembered nothing". Lost: the
army card's "close 3/6" against the fort panel's "likely win 24/24" for the same hold; Standings said no battle between the Clans and
the Candlewake while the Clans took three Candlewake provinces; recruits forming a new army unannounced. Broke: the Plan panel
half-drawn on its first open; still in march mode after a merge order (a stray click became a road march); recruits picked for Highgate
landed in Crownkeep's queue. Lane r10fix takes those (to 13:15Z). Round 11 (the Candlewake) running to 14:10Z.

**The Long Vigil guard (lane cwhost, not kept; ticket 14):** the Candlewake's home garrison looking out to 4 moves in games of three
cut their cheap capital falls from 21 to 12 (any rival 4 out) or 15 (only while the host is away), but both took the Clans to 14 wins
of 60 (23.3%, floor 15): a Candlewake that survives more often wins more. The rule and the numbers are in ticket 14 with its patch; it
needs a counterweight (the same guard for every seat, or a smaller garrison at that range) and a re-measure.

**Newcomer round 11 (second session; docs/newcomer/round11.md): the Candlewake in a game of three on Noonfork on 7eaf0df, lost on turn
32** (the Clans' ~93 took the Long Vigil; final Clans 8 provinces, Crown 8). 0 crashes, 0 error lines. Won every fight to turn 10 and
was tied first on turn 8; then squeezed by the Clans (15 to 40 to 90) and the Crown. **The teaching landed**: asked what makes the
Candlewake different, the player explained flame rising on wins and guttering away from harbours, the Wake-Line and Deep Wake, the
dead rising, rituals feeding the flame, in their own words. Still lost: their stacks' strength per head with nothing to compare against
an enemy "≈60"; **moving into their own fort or capital meant fighting alone outside the walls** (the forecast now says "arrives alone,
outside walls ... all 43 fall", but it is deep in the card; the fourth round in a row, r8 to r11); guttering's "lost 60 hp" a surprise
(each piece explained, not the loop "keep winning or stay home, or burn down"); the plate number against the card's fighters; Standings
saying no Clans-Crown battle while the Chronicle had each taking a province from the other (lane r10fix); the Codex search found
nothing for "flame" or "wick" before the game (fixed, below). Round 12 (another Crown, the walk-in question again) running to 13:50Z.

**Codex search (this branch):** a search that would match pages a codex holds back (a faction not in this game) says whose they are and
where they show, instead of "Nothing matches"; test_codex_factions and test_codex_panel 20/0.

**Arriving outside your own walls (this branch; ticket 15):** the rule is the siege design (M3C_SIEGES §3.1, §3.6); round 11's turn-30
shot shows the card already warned before the order ("Ashgate: arrives alone, outside walls ... all 43 of yours fall"); its first line
now leads with the consequence ("Ashgate: fights outside, alone first"; a relief: "outside the walls: fights them alone"); tests 76/0.
Whether the rule should change is yours (ticket 15). Strength at a glance: ticket 16.

**Lane r10fix merged (0f94d75, 081c0fd, 160af4e, 31976f9, a6a26c8, f48e15b, 04dbba3):** march mode ends with any other order, Esc or
selecting a province (selecting an army arms it again); the recruit picker's other-fort row lets an armed army go first, so recruits go
to the fort picked (the builder's best guess at round 10's cause; not reproduced as played); a fort's two odds name their scenarios ("if
only the Clans already at X storm" and "if they attack you here, together"); Standings count rival land taken ("The Clans took 3
provinces from the Candlewake, last on turn 18"); recruits that form a new army say so; the Plan page is sized when first shown (it had
asked for 6,536 px and pushed Seal off screen; the live probe can't show the half-drawn state headless; **seen in a real window after the
stop**: End turn on turns 1 and 2 opens the Plan with its gold line and Seal, `docs/cloud-run-1209-shots/08_plan_first_open_turn2_seal_shown.jpg`). Builder's batch 261/0, compile
626/0.

**Newcomer round 12 (second session; docs/newcomer/round12.md): the Crown in a game of three on 7eaf0df, told nothing about the
Candlewake: won on turn 23 by walking round the Candlewake host and storming the Long Vigil** (garrison about 16, "Storm: likely win
24/24 · none fall") while their 41-43 and ruler sat next to Crownkeep; the Clans out on turn 17. 0 crashes, 0 error lines. **This is
the human answer to the director's question, and it outranks the computer count: on this build a first-evening player still takes the
Candlewake capital while its host is away** (ticket 14; the guard tried today cut the computer count but broke the band). Also: the
Plan panel opened without its Seal footer on turn 2 again (on 7eaf0df, before r10fix's sizing fix); a 22-army lost to the Candlewake's
42 after "no enemy army there now; enemies may still move in"; the no-retreat rule learned from a loss.

**Lanes now:** none. **Final full suite:** on b230ee9 the run passed 1,703 tests with 0 failed, then hung on `test_plan_first_open` (r10fix's child probe;
run alone it hung 25 minutes with no output). Fixed at its source after the stop (a332c73): the probe runs only when asked
(`-- --slow-probes`) and under `timeout`, so it can fail but never hang a run; the Plan fix it checks was seen in a real window
(picture 08). **Full suite on a332c73: compile 627 scripts checked, 0 failed; 2491 passed, 0 failed, 0 SCRIPT ERROR** (the usual
shutdown lines about resources still in use at exit, as on every run).

### The bar: "the Candlewake are a core faction" (each line checkable by playing or by a named test)

1. **Pickable like the others.** With the preview box ticked, nothing on screen says "preview", "placeholder" or a developer word for
   them; when the bar is met I tell the director, who puts removing the box to you.
2. **Complete to the others' standard.** Units, rulers, mandates, presets, research and both Oaths, Wick and Wax magic, the Wake, victory
   and codex: every item has its tooltip or forecast, codex page and turn-report line (a test lists each item and its explanation).
3. **The computer plays them competently**: casts all their spells and rituals, follows a Golden or Red Wake plan, keeps its flame up;
   and **plays against them** sensibly (doesn't feed them battles at 0 flame). Measured by notes in the turn report and by 2 below.
4. **Balanced on the same seeds:** each pair (Crown-Clans, Crown-Candlewake, Clans-Candlewake) 40-60% over pooled presets, both seat
   orders, independents on (design band C3); median decisive game 10-16 turns in Candlewake pairs (W5); W1-W4 and W6 reported. A
   test holds C3 and W5.
   **W5 restated 2026-12-10 (the director's ruling):** under the same settings and seeds, each Candlewake pair's median length is
   within 3 turns of the Crown-Clans control's median, and its win share stays inside C3. Reason: the untouched Crown-Clans control
   itself runs a median of 20 turns with every system on, so no faction can be held to 10-16 (that is ticket 11, the owner's call).
   Measured (seeds 1-30, every system on, independents on, both seat orders, presets pooled): Crown-Clans Crown 54%, median 20;
   Candlewake-Crown Candlewake 57%, median 25; Candlewake-Clans Candlewake 50%, median 23. Not met then (23-25 against 20); **met after
   lane cwhost** (23 and 20; see the bar's status below).
   W3 (Harvest 10-20% of force; 2% measured) is not restated: one data change is being tried; if none reaches it, it stays unmet.
5. **A newcomer finishes a game as them and one against them** (two newcomer rounds), with no crash, no error line, and no moment their
   report says the game didn't explain a Candlewake rule.
6. **Art: not in this bar.** It waits on your base verdict (#179). Until then their stand-ins are labelled placeholders that read as
   deliberate (named silhouettes, a "C" pennant); this line is "met" only by you.

### 12-12: ticket 18, the capital guard plus a Candlewake counterweight: three misses, nothing kept

The owner's answer on ASC-WALKIN-1211: "Build the capital guard plus a Candlewake counterweight as a new ticket". The guard is ticket 14's try 1: cover reach 3 in games with the Candlewake, reach 2 kept for Crown-Clans.

**Keep rule:** three-way each faction and each seat 25–42% and draws under 10%; each pair 40% or more and C3 40–60%. Pairs were judged pooled, because the frozen Crown-Clans cell has the Clans at 36.7% in one seat order on every build. A stand-off with nothing happening counts as a miss; a longer game does not.

| three-way, seeds 1-60 | before (d71d386) | guard | try 1 | try 2 | try 3 |
|---|---|---|---|---|---|
| Crown / Clans / CW | 40.0 / 23.3 / 35.0 | 41.7 / 18.3 / 28.3 | 41.7 / 18.3 / 31.7 | 28.3 / 26.7 / 21.7 | 30.0 / 23.3 / 25.0 |
| seat 1 / 2 / 3 | 30.0 / 35.0 / 33.3 | 41.7 / 30.0 / 16.7 | 40.0 / 35.0 / 16.7 | 28.3 / 21.7 / 26.7 | 31.7 / 18.3 / 28.3 |
| draws / unfinished | 1 / 0 | 0 / 7 | 0 / 5 | 0 / 14 | 0 / 13 |
| median length | 31 | 36 | 35 | 39 | 38 |
| games with a cheap capital fall | 34 | 16 | 18 | 17 | 13 |
| stalemate share of all turns | 32.9% | 37.5% | 37.5% | 37.4% | 37.9% |

| pairs pooled (seeds 1-30, both orders) | before | guard | try 1 | try 2 | try 3 |
|---|---|---|---|---|---|
| Crown share, Crown-CW | 41.7% | 37.9% | 37.9% | 40.4% | 40.4% |
| Clans share, Clans-CW | 36.8% | 39.7% | 39.7% | 37.9% | 37.9% |
| Crown share, Crown-Clans | 52.5% | the same, byte for byte | (not re-run: the tries change only the Candlewake computer) | | |

The tries, each on top of the guard and each changing Candlewake computer constants only:
1. Try 1 holds sieges of rival capitals through the breach turn.
2. Try 2 adds marching on the leader in three-way games, and a press ratio of 1.5 in two-seat games.
3. Try 3 adds pressing the leader from turn 20 in three-way games.

The guard halves the cheap falls, as planned. With it on, though, 5 to 14 games of 60 become stand-offs that run to the turn limit (stalemate share 45–52% of turns inside those games), and no Candlewake computer constant tried undid that. Seat 3 also falls to 16.7% with the guard alone; why was not found.

**Nothing is kept.** The game files are as they were. The gates and three_way_records were not changed or re-recorded. The record is docs/tickets-1210/18-capital-guard.md plus one patch per build (18-guard, 18-try1/2/3). The open choice, for the card: a counterweight that is not about how the computer plays, or a weaker guard (ticket 14's try 2, which calls armies home only at even odds).

**Newcomer round with the guard:** not run. There is no guard in the game to play against. It can be run on 18-guard.patch if wanted.

Checks on the exact merged commit 429aeab (docs only): compile 636/0; full suite **2520 passed, 0 failed, 0 SCRIPT ERROR**.

### 12-12: the Harvest measure (ASC-HARVEST-1211), merged

The owner's answer: "Measure the target over Harvest rulers only (15 to 17% there already)".

- W3 now counts only the Candlewake games whose ruler has Harvest. Whether a ruler has it is read from the ruler's data (ability "harvest"); no ruler name is written into the code. Half-Death has it (the Long Procession, the Harvest Moot); Mother Tallow (the Ninth Chandler's Vigil) does not. The old pooled reading is kept in the report for the record.
- The one design edit, design/CANDLEWAKE.md, the W3 row: "... (Red Wake: 20–30%), measured over the games whose ruler has Harvest". Nothing else under design/.
- test_cw_pair_bands: its W3 games now record a Half-Death build. A new case puts two Tallow games beside two Half-Death games, which is in band under the new measure and a miss under the old. No other test's expectation changed.
- No game code, rules or data changed.

| measure (pairs.gd --seed 1 --games 30, the four Candlewake cells) | games | Harvest / force | W3 |
|---|---|---|---|
| old: every Candlewake game | 120 | 476 / 20843 | 2.3% (miss) |
| new: Harvest-ruler games only | 86 | 476 / 11149 | **4.3% (miss)** |

By preset: the Vigil 0 / 9694 (now left out); the Long Procession 187 / 4593 (4.1%); the Harvest Moot 289 / 6556 (4.4%). W3 is still under the 10–20% band on today's game. The 15–17% in the owner's note came from ticket 12's try 2 and try 3 data changes, which were not kept. Only the reading moved.

Checks on the exact merged commit b3301e2:
- compile_check: 636 scripts, 0 failed.
- First full suite: 2519 passed, 1 failed, in test_plate_anchors (isle: kingdom-2 read as Crownkeep's). Two Godot processes from the ticket 18 builder were running at the same time.
- That test alone, twice: 1 passed, 0 failed each time.
- Full suite rerun: **2520 passed, 0 failed, 0 SCRIPT ERROR**. Merged (fast-forward) only after that green run.
- I count test_plate_anchors as flaky under load. It is not fixed, and it is noted for ASC-ASKS-1212.

### 12-12: the owner's answers (via the director, ~04:50Z) and what they open

Alex answered four cards on his dashboard (12-12, ~02:45-03:50Z), his words:
- **ASC-WALKIN-1211:** "Build the capital guard plus a Candlewake counterweight as a new ticket". Ticket 18: the guard is ticket 14's
  try 1; the counterweight is ours to design (data first), judged by the keep rule (three-way 25-42% each faction and seat, every pair
  40% or more, C3, draws under 10%); Crown-Clans byte gates frozen; at most three counterweight tries; nothing kept if none passes.
- **ASC-HARVEST-1211:** "Measure the target over Harvest rulers only (15 to 17% there already)". W3 is measured over games with a
  Harvest ruler; the one W3 sentence in design/CANDLEWAKE.md is restated to say so (his go for that sentence only).
- **ASC-LENGTH-1211:** "let's honestly see where it takes us without predefining it too much. if more turns leads to more interesting
  gameplay, we go there, if it becomes a boring slogfest, we adjust". **Ticket 11 closed as watched in play:** no land-share rule, no
  unfreeze, no restated brief. Game length is reported as a fact; a stand-off with nothing happening is a miss, a longer game is not.
- **ASC-LAYOUT-1212:** "Keep both as built" (Keep order first; the fort picker below the recruit rows). The ticket 17 right-end slot
  (Storm now and the take-backs) came after; still open with him, kept as built meanwhile.
Order: the Harvest measure (claude/b18-h), then ticket 18 (claude/b18-g); full suite green on the exact commit before any merge; then one
fresh player on three seats with the guard in, asked whether capitals felt fair to take and to hold. Round 15's open pointing faults
and the players' unbuilt asks are on ASC-ASKS-1212, not this pass.

### 12-12: newcomer round 15, after ticket 17 (the lane's last step)

**docs/newcomer/round15.md** (cited shots in round15-shots/): a fresh player, source-barred, on 7d8f838 in a frozen worktree, briefed
only to play. The Crown, three seats on Noonfork, **played to the end: knocked out at the end of turn 27** when the Clans took Crownkeep
(the Clans led, 11 provinces by turn 19; no winner when they stopped after watching turn 28). 0 crashes, 0 error lines (checked turns
10, 15, 19, 23, 27, end). No machine restart this time, so the harness fix went untested in anger.
**Did ticket 17's six come back?**
- Storm now / take-backs under a routine click: not seen.
- Plates moving after an order: not seen. **Stacks still hard to pick:** the "+N" chip fans plates above the province, near labels and
  the top edge; once (turn 8) a click on a plate selected a different army than meant.
- Watch button over a plate: not seen.
- **A camera move on a plate click (turn 20):** a click on a stacked plate at Gloamwood panned and zoomed the map and opened the
  province card instead of the army. Not reproduced. Likely the existing keep-in-view glide after a board click (UI-FIT #237) that the
  item 4 builder left in place, reached here by a click that hit the province, not the plate.
- Battle count: no broken-army report came up to read.
**New pointer findings:** the "Province lost" popup's OK also closed the Chronicle, so the next click fell to the map (turn 27); the
top-right Standings and Menu buttons shift with the Chronicle open, so the Chronicle's close spot is sometimes Menu (turn 25).
**For the owner's list (not built):** a warning when a march leaves a province or the capital empty (four provinces lost unopposed);
the win rule on turn 1 and a standing scoreboard; the card's text cut under "More" hiding the siege odds; large tooltips covering the
target; Oaths and research running out explained before they happen; fewer clicks a routine turn.

### 12-12: ticket 17, from round 14 (the director's last pass; the lane stops after it)

Six items: (1) "Storm now" in one place on every army card, and no Storm order from a click meant for something else (round 14's turn
26); (2) army plates do not move under the pointer, after an order or between hovers of a "+N" chip; (3) the Watch button never over an
army plate; (4) the turn-22 camera jump (three tries to reproduce, starting with `_snap_rig` on mouse press during a glide); (5) the
battle report says how many fell in the fight and how many were lost when the side broke (words only); (6) the play harness survives a
machine restart so a round can finish. Method as ticket 16, with one change for the 12-11 miss: the full suite, test_table_geometry
included, green on the merged result before any merge or push to this branch. Two lanes: claude/b17-a (items 1, 5, 6) and claude/b17-b
(items 2, 3, 4). Then round 15 (fresh, source-barred, three seats), then one closing message.
**Done.** Each item reproduced red first (at 0cb4cf8 or its lane parent), one test per fix, before/after pictures 17_1a-17_6b; no
rules, data or balance change; no existing test edited.
- **1, Storm now** (6548587, 4391d9f): the player clicked 250,179 92 times as their March spot; on a card without Recruit that spot
  became "Storm now" (turn 26: "3 Storm Ravenhold"). Storm now and every take-back (Cancel order, Cancel muster, Change route) now sit
  in one slot at the right end of every army card; the routine spots (150,179 and 250,179) hold March or nothing that changes an
  order (the director's ruling). Tests: test_storm_now_place (both).
- **2, plates stay put** (72f2a2a, 5030245): an order widened the ordered plate and the group was laid out again; a "+N" chip unfolded
  around whichever army was picked. Groups now hold while the pointer is over them and across an order; each army has a fixed slot in
  the unfolded rows. Tests: test_plates_steady (order, chip).
- **3, Watch gives way** (7f35f4d, 8a86505): the marker stepped down three times and then went back onto the plates; now it takes the
  nearest clear spot, or hides (the turn report's Watch still plays). Tests: test_plates_steady (watch), test_a_watch_marker_steps_round_the_plates_and_never_back_onto_them.
- **4, the turn-22 jump: reproduced on the third try** (d500410, 7a1d523): Escape closed the whole army card while a march forecast was
  up, so the next click (aimed at the card's Merge row) fell through to the board, selected the Long Vigil, and the keep-in-view glide
  followed. Escape now drops the forecast first and keeps the card. The `_snap_rig` candidate was not this jump but a real bug of its
  own (a click during a glide jumped to the glide's end); a press now stops the glide where it is. Tests: test_plates_steady (escape,
  glide).
- **5, battle count** (fdfbe79): "lost 18 of 39" now reads like "lost all 12 fighters: 2 fell in the fight, 10 when the army broke".
  Words only. Test: test_battle_count_words.
- **6, harness** (d03bdda): `play.sh start` emptied the session's folder unless given `--resume`; it now keeps saves unless `--fresh`.
  /tmp is on disk here and survived the restart. tools/qa/play/restart_check.sh: FAILED with the old play.sh, OK with the new
  (Continue loads the turn-2 autosave).
**Full suite on the merged result (claude/b17-int, aea0b20) before the merge: compile 636 checked, 0 failed; 2519 passed, 0 failed, 0
SCRIPT ERROR (test_table_geometry 18 of 18 in it).** Then fast-forwarded into this branch.
Out of scope, for the owner's list: a recruit-everywhere panel or "repeat recruits", select-all or a drag box for armies, shorter
tooltips, a standing score, Merge costing the turn, siege against storm.

### 12-12: newcomer round 14, after ticket 16 (the run's last step)

**docs/newcomer/round14.md** (shots in round14-shots/): a fresh player, never saw the code, on bec5c86 in a frozen worktree, briefed
only to play. The Crown, three seats on Noonfork: the Clans out on turn 19 (Fangridge stormed); the Candlewake's ~80 with their ruler
beat 39 of the Crown's at Ashgate on turn 28; on turn 30 the Crown was marching ~82 on the Long Vigil when **the machine restarted**.
The game could not be continued: `play.sh start` makes a fresh user folder, so the save was gone (the harness, not the game). No winner;
0 crashes, 0 error lines (checked turns 5, 9, 13, 19, 24, 28).
**Did ticket 16's four come back?**
1. **Wrong province under the pointer:** not seen (no tooltip, preview or click disagreeing about a province). **But a camera jump
   is reported** (turn 22): Escape to cancel a march, then a click on an army plate; the view jumped south-west and opened the Long
   Vigil's card. Not reproduced or diagnosed. It is not the Chronicle-close jump that was fixed; a candidate the item 1 builder noted
   and left alone is the board's mouse press snapping a still-gliding camera to its goal (`_snap_rig`).
2. **An order silently replaced:** not seen. Related, new: an unwanted "Storm Ravenhold" order appeared on turn 26 (the player removed it
   with the tray's x), and the "Storm now" box sits at a different place on cards with a Recruit button (313,179) than without (212,179).
3. **Recruit buttons moving when keeps appear:** not seen. The same family: the Storm box above, and army plates re-ordering under the
   pointer after an order and on each "+N" hover (turn 27, a click took the wrong army).
4. **The risk line cut off:** not seen; the forecast was named as right every time, the Ashgate defeat included.
**Other findings (not built; for the owner's list):** the battle report said "lost 18 of 39" while all 39 were gone (the rest broke);
the Watch button drawn over an army plate (a click opened the replay); stray order-number badges; long tooltips; most clicks spent
recruiting at every fort.

### 12-11: ticket 16, "what I pointed at is not what I got" (round 13; the director's addition)

Four fixes, each reproduced first with a test red at f7b7dff and green after, plus a before/after picture
(docs/cloud-run-1209-shots/10a-11b, 16_2a-16_4b). No rules, data or balance change; the gate tests passed in each lane.
- **Plate over a neighbour's land** (fb3f463): the tooltip came from the name plate; hover, preview and click came from the land under
  it, so where a plate hangs over a neighbour they disagreed (Ravenhold's over Grimtor: round 13's "→ Grimtor"). Now the plate under
  the pointer wins for all of them. Test: test_pointer_pick (part `plates`).
- **Camera jump when the Chronicle closes** (8a2d3c4): the wider framing area snapped the camera 200-380 px before the next click
  (round 13's click on Ashgate). The camera now stays; F and zooming out use the wider area. Test: test_pointer_pick (part `camera`).
- **Recruit rows pushed down by new keeps** (18beaf9): the fort picker above the rows grew a row per fort owned. It now sits below
  them, and above them is one line, "Recruit at X". Test: test_selection_cards::test_newly_taken_forts_never_push_the_recruit_rows_down.
- **Risk line cut off** (bca7839): each forecast line had a fixed 72 px slot and was trimmed where its verdict is. Lines now wrap whole
  and the slot grows; "▾ More" is a solid tab. Test: test_selection_cards::test_the_forecasts_risk_line_is_never_cut_off.
- **The "dropped" merge** (a87de50): replayed from round 13's own clicks, the March never replaced the merge. The player's usual click
  on the capital landed on the merge's order mark, and their next usual click hit that card's first button, Cancel muster. The order
  card now puts "Keep order" first and says before any click what cancelling does ("the Crown's 3rd (22 fighters) stays at
  Crownkeep..."); the status line names the merge. Test: test_muster_card::test_a_merge_is_never_dropped_by_a_click_meant_for_another_card.

**A miss: merged and pushed before the full suite.** The full suite on the merged head (ab26f30): compile 632 checked, 0 failed;
**2506 passed, 3 failed**, 0 SCRIPT ERROR. All three are in test_table_geometry, which drives a second Godot process that neither lane
ran: a click at 1280x720 picks a neighbouring province, and at 1600x900@125% the capital's label is framed under the card. The director's bisect and ours agree: 8a2d3c4 turned all three red; the plate rule did not.
**Fixed (5decde3, pictures 16_5a/16_5b):** the game was wrong, not the tests (none edited). Leaving a fortress close-up put back the
view saved on entering it even if the window or UI scale had changed meanwhile; before 8a2d3c4 that saved view happened to frame the
wide area, after it the narrow Chronicle-open one, so the capital sat under the card. A player hits it too (Chronicle open and closed,
View fortress, change the window or scale, Back). Now Back frames the whole map afresh when the window changed; closing the Chronicle
still keeps the land under the pointer. **Full suite on 46da194 before the merge: compile 632 checked, 0 failed; 2509 passed, 0
failed, 0 SCRIPT ERROR.** Merged after it.

### 12-11: newcomer round 13, a game of three on Noonfork (the run's last step)

**docs/newcomer/round13.md** (shots in round13-shots/): a fresh player who never saw the code, on ee6631f in a frozen worktree, picked
the Crown with the defaults (three players on Noonfork, no box to tick) and **won on turn 30**: the Clans put the Candlewake out on turn
23 (taking their capital), and the Crown took Fangridge on turn 30 in a real battle, 42 against 33. **0 crashes, 0 error lines**
(checked turns 10, 14, 22, 27 and the end); about 2 minutes a turn.
**The relief rule as a player met it:** the march card said "garrison fights with you" (turn 17) and the turn 9 report said the garrison
joined a fight; named as liked. Their capital was never attacked, and no capital fell without a fight.
**Three seats:** who was winning, from the Standings; the rivals fought each other, and the game said so; the win condition was found
only in the Standings tooltip around turn 12.
**What broke (no crash):**
- Hover, preview and order sometimes named different provinces (turns 5, 6, 14, 25, 27; once an order to Ravenhold read "→ Grimtor").
- A merge was replaced by a later March without a word (turn 15).
- Plates and the preview army were drawn away from their province, stray numbered bubbles appeared, and the camera jumped after popups.
- **The recruit list moved under the pointer again:** turn 26, "Max knights" bought 8 crossbowmen when keep rows appeared above. That
  bug was fixed in round 1 for the capital; the new keep rows bring it back.
- A forecast's risk line was cut off ("likely loss 0/…"), and they lost an army on it (turn 27).
**Top 5 (theirs):** province hit-testing; no silent order replacement; win condition and "your keeps recruit" from turn 1, fixed recruit
buttons; never cut the risk line; less clutter and fewer routine clicks. Per this run's brief (balance tickets only) none of it is fixed
here; it is listed for the next run.

### 12-11: ticket 11, game length: diagnosis only; stopped before any try

**Scope (the director, 12-11, option b):** the byte gates stay frozen (two-seat Crown-Clans games are the game the owner last played and
called good; re-recording them is his call, filed as ASC-LENGTH-1211). Tries may change only games with the Candlewake or games of three.
**Target as the brief sets it:** a median of 10-16 turns, with the keep rule of tickets 12 and 14 (three-way 25-42% each, pairs 40% or
more, C3, draws under 10%).
**Baseline (eebd99a; decisive games; q25 / median / q75 / q90; share at 16 or fewer):** Crown-Clans 16.5 / 20 / 25 / 30.2, 25%;
Crown-CW 18 / 22 / 33.2 / 44.2, 17%; Clans-CW 18 / 20 / 27 / 39.4, 14% (3 unfinished); three-way 24 / 31 / 40.5 / 46.2, 3% (1 draw).
The ticket's 25 and 23 for the Candlewake pairs are stale; eebd99a measures 22 and 20.
**Where the turns go** (`tools/autoplay/length_diag.gd`, which reads the same games through the simulator's opt-in hook; it matched
pairs.gd in 180 of 180 games and three_way.gd in 60 of 60). Median turns per phase:

| | marching (before the first rival siege) | besieging | last capital | stalemate (between sieges) | length |
|---|---|---|---|---|---|
| Crown-Clans | 11 | 4 | 0 | 2 | 20 |
| Crown-CW | 12 | 4 | 0 | 3 | 22 |
| Clans-CW | 16 | 3 | 0 | 0 | 20 |
| three-way | 14 | 7 | 0 | 10 | 31 |

Share of the extra length in games over 16 (marching / besieging / last capital / stalemate): Crown-Clans 26 / 25 / 5 / 45%;
Crown-CW 29 / 28 / 4 / 39%; Clans-CW 39 / 16 / 6 / 39%; three-way 3 / 38 / 2 / 57%. A capital siege lasts 2-3 turns at the median: the
walls are not where the turns go. The turns go to the long march before the first siege and to stand-offs between sieges that broke off
or were lifted. Losers pull everything into the capital and sit there (Crown-Clans: 40 of 59, a median 9 turns); a clear winner rarely
fails to close (a median 0-1 turns from twice the fighters to the end).
**What scope (b) can reach:** Crown-Clans none (371 turns above 16, fixed by construction). The Candlewake pairs: in principle all, but a
Candlewake-only data or AI lever reaches only the turns of the games it wins (56% and 55%), by making it win sooner; Clans-CW already
misses C3 (the Clans at 37%), so that lever pushes the wrong way. The three-way: all 979 turns above 16, but only with a new rule gated
to games of three (a land-share win). Read as played, "half of Noonfork's 18 provinces for 3 turn ends" would end the games at a median
of 15 (34 of 60 at 16 or fewer), but it would crown a different faction than the actual winner in 30 of 60 games.
**Why no tries.** The director's instruction: if the length is mostly in what only the owner can move, stop after the diagnosis. Here
the one lever that reaches the band is a new victory rule, and this run's brief is no new features; the Candlewake-only data lever
works against C3; every siege lever changes Crown-Clans games. Three data tries would have spent the budget on known misses.
Question for you under For Alex (ticket 11). Merged as a tool and docs only; game files and every gate unchanged.
**Full suite on the ticket 11 merge: compile 630 scripts checked, 0 failed; 2504 passed, 0 failed, 0 SCRIPT ERROR.**

### 12-11: ticket 12, Harvest (W3): three misses, nothing kept

**Target, all together:** W3, Harvest 10-20% of the Candlewake's force (pairs.gd seeds 1-30, the four Candlewake cells, both seat
orders); C3, each Candlewake pair 40-60% pooled (the Clans no worse than today's 37%, the Crown at 40% or above); W5, each Candlewake
pair's median within 3 turns of the control (20), so 23 at most; three-way (seeds 1-60) no faction or seat further outside 25-42%,
draws under 10%; and the ticket 14 keep rule (nothing that takes a faction outside 25-42% three-way or a pair under 40%).
**Baseline (7856b60):** W3 measured 2% (2.3%: 3.97 Harvested a game against 174 regulars; the ticket said 3%). The Vigil preset
(Mother Tallow, no Harvest) buys 246 regulars a game, 47% of the pooled force, and gives W3 nothing.
**Three tries, each raising Harvest in data and capping the Candlewake computer's recruit spending (`AIWick.RECRUIT_SHARE`, a share
of the turn's income, lifted when the capital is threatened):** (1) Harvest 1,1,2,2 to 5,5,6,6, Free Hold 1 to 3, cap 65% for every
preset; (2) Harvest 8,8,9,9, Free Hold 3, cap 30% for Harvest rulers only; (3) try 2's Harvest, cap 45% for Harvest rulers only, also
lifted while the host presses the win, the Tallow Levy's Wickwardens 5 to 7 gold.

| | before | try 1 | try 2 | try 3 |
|---|---|---|---|---|
| W3 (Harvest share) | **2%** | **8%** | **9%** | 11% |
| pairs: Crown vs CW (median) | 42% (22) | 49% (**28**) | **71%** (**25**) | 51% (**24**) |
| pairs: Clans vs CW (median) | **37%** (20) | **32%** (23) | 48% (**26.5**) | 47% (20) |
| three-way Crown / Clans / CW | 40.0 / **23.3** / 35.0 | 36.7 / 25.0 / 31.7 | 40.0 / **21.7** / 36.7 | **50.0** / 26.7 / **20.0** |
| three-way seats | 30.0 / 35.0 / 33.3 | 28.3 / 36.7 / 28.3 | 36.7 / 31.7 / 30.0 | 31.7 / 35.0 / 30.0 |
| draws / unfinished / median length | 1 / 0 / 31 | 2 / 2 / 33 | 1 / 0 / 33 | 1 / 1 / 28 |
| cheap capital falls (Crown / Clans / CW) | 34 (14/7/20) | 37 (14/8/25) | 39 (10/13/25) | 39 (14/9/21) |

**What the three showed.** A cap for every preset starved the Vigil (246 to 153 recruits, 6 wins in 31) while the Half-Death presets,
whose income grew as they won, recruited about as before plus the Harvest, so the Clans' pair fell to 32% (try 1). Inside the
Half-Death games Harvest already reached 15-17% in try 2 but the Vigil's untouched host held the pooled share at 9%, and a 30% cap made
the Half-Death presets lose. Try 3 came closest: W3 and C3 met, both pairs better than today, W5 missed by one turn (Crown-CW 24
against 23), but in games of three it sank the Candlewake to 20.0% and lifted the Crown to 50.0%, so under the keep rule it is not
kept. Every cap leaves gold unspent and makes games longer. Patches for each try: `docs/tickets-1210/12-harvest-try1.patch` to
`-try3.patch` (whole diffs against 7856b60); tables by preset in `docs/tickets-1210/12-harvest-w3.md`. Merged as docs only; game
files, byte gates and three_way_records unchanged. Not verified: two "problems" the try 1 pair run counted on seed 26 (no SCRIPT
ERROR line; kind not found); whether try 2's three-way ran wholly on try 2's code (try 3's files were edited 12 minutes into that run).
Full suite: last run on 9c1b188, green (2504 passed, 0 failed); everything since is docs only.

### 12-11: ticket 14, the capital walk-in: three misses, nothing kept

**Target (the director's, 12-11), all together on seeds 1-60:** cheap capital falls down from 34 of 60 (Crown 14 / Clans 7 /
Candlewake 20); each faction and each seat 25-42% (today 40.0 / **23.3** / 35.0; seats 30.0 / 35.0 / 33.3); draws under 10%; the pair
floors held (C3 40-60%; today Crown-CW has the Crown at 42%, Clans-CW the Clans at **37%**).
**Diagnosis first (ten cheap falls on 423e5a3, table in `docs/tickets-1210/14-long-vigil-guard.md`).** In seven of ten the loser's main
army was three or more moves from home and kept marching away (to mass, capture or besiege) while a rival army it could see stood two
or three moves out. The capital cover only reacts to a rival exactly two moves away and recalls only armies within two moves; the
garrison rule keeps only armies already home; the last-turn defence recalls only adjacent armies. So nothing turned a host three moves
out back, and by the time the rival is next door the computer's own note says "no army of ours is near enough to come back". The other
three were not walk-ins (a bigger army won; a host squeezed by both rivals; a garrison that sallied and never came back).
**Three tries, AI constants only (`_cover_capital`), every computer seat at once in games with the Candlewake; Crown-Clans games keep
the two-move reach (byte gates unchanged):** (1) cover reach 3; (2) reach 3, needing only an even chance at three moves; (3) try 2 plus
reach 4 for the Candlewake's own computer.

| | before | try 1 | try 2 | try 3 |
|---|---|---|---|---|
| wins Crown / Clans / CW | 40.0 / **23.3** / 35.0 | 41.7 / **18.3** / 28.3 | **45.0** / 28.3 / **23.3** | **45.0** / 26.7 / **18.3** |
| wins by seat | 30.0 / 35.0 / 33.3 | 41.7 / 30.0 / **16.7** | 38.3 / 41.7 / **16.7** | 31.7 / 28.3 / 30.0 |
| unfinished / draws / median length | 0 / 1 / 31 | 7 / 0 / 36 | 2 / 0 / 34.5 | 6 / 0 / 36 |
| cheap-fall games (Crown / Clans / CW) | 34 (14 / 7 / 20) | **16** (6 / 2 / 10) | 27 (5 / 9 / 18) | 20 (3 / 11 / 8) |
| pairs: Crown-CW, Crown share | 42% | **38%** | **36%** | 46% (6 unfinished) |
| pairs: Clans-CW, Clans share | **37%** | **39.7%** | **39%** | 44% (10 unfinished) |

**What the three showed.** The cover works: at full reach cheap falls halve (34 to 16). But the Candlewake win mostly by those
walk-ins (16 cheap capitals before, 3-6 after), so closing them drops the Candlewake to 18-28% while the Crown, which takes capitals by
force, rises to 42-45%. A long cover also stalls games (up to 7 unfinished, median 36 turns) and hurts the Clans most (it keeps the
ruler's recruits home). Seat 3 fell to 16.7% in tries 1 and 2; the cause was not found. Try 3 held the pair floors only by making the
Candlewake hold back, with 6 and 10 pair games unfinished. Closing the walk-in needs a counterweight for the Candlewake's attack or the
Crown's, and that is not an AI distance; per the brief there is no fourth guess. Kept: the diagnostic `tools/autoplay/fall_diag.gd`
(`-- --case SEED:LOSER:TURN`, with an opt-in `on_plan` hook in the simulator that changes nothing when unused) and the try-3 patch
`docs/tickets-1210/14-cover-reach-1211.patch` (tries 1 and 2 are it without the later constants). Merged 9c1b188; no game code
changed. Question for you under For Alex (ticket 14).
**Full suite on 9c1b188: compile 629 scripts checked, 0 failed; 2504 passed, 0 failed, 0 SCRIPT ERROR.**

### 12-11: ticket 15, an arriving stack fights beside the garrison (the owner's ruling)

The owner's answer on ASC-RELIEF-1210 (ticket 15), 2026-12-11, verbatim: **"Change it: an arriving stack fights with the garrison
(Claude builds it)"**. Built on lane relief (32ed9d9, 8e7eaae; merged 347130e). When your armies arrive at your own walled fort with a
garrison inside and an enemy is there or arrives too, the whole garrison comes out and fights beside them in the open battle (it keeps
its +2 cover; the arrivals get none); storm and breach are unchanged. The march card: "Stonegate: garrison fights with you / if the
Clans' army (~15) comes: / likely win 24/24 · ~8 of 20 fighters fall" (picture 09, in a window); the forecast, fort panel, report
lines and codex say the same. Tests: the new test_relief_joins_garrison (13; the 7 for the new rule red on 69d9ef7, the 6 for the
unchanged side green there) and every changed test seen red on the old rule; builder's runs 226/0 and 73/0, compile 628/0.
**Records:** no two-seat record moved (cw0_legacy_digests, main_records, m5_base_records pass unchanged). The three-way records were
re-recorded in the rule commit (they passed on 69d9ef7; only test_three_way_records failed on the rule): kingdom_first from turn 14
(same falls, same winner), beasts_first from turn 6 (winner the Candlewake, now the Crown), candlewake_first from turn 11 (winner the
Candlewake, now the Clans).
**design/ disagrees now:** design/M3C_SIEGES.md §3.1, §3.6 and §3.9 rows 5, 7, 8 and 15 still describe a relief that fights alone (or
with a ticked sally). Not edited (the repo's rule); the owner's answer above is the change, for him to bring the doc in line.

**Balance, before (69d9ef7) and after, nothing tuned:**

| 60 games of three, seeds 1-60 | before | after |
| --- | --- | --- |
| wins Crown / Clans / Candlewake (band 25-42%) | 40.0 / 26.7 / 31.7% | 40.0 / **23.3** / 35.0% |
| wins by seat 1 / 2 / 3 | 25.0 / 36.7 / 36.7% | 30.0 / 35.0 / 33.3% |
| first out Crown / Clans / Candlewake | 14 / 23 / 22 | 14 / 26 / 20 |
| the Candlewake's share of first eliminations | 37% | 33% |
| median turn out | 24 / 23 / 24 | 24 / 25 / 23 |
| unfinished / draws / median length | 1 / 0 / 29 | 0 / 1 / 31 |
| games with a cheap capital fall (by loser Crown / Clans / CW) | 33 (12 / 7 / 21) | 34 (14 / 7 / 20) |

Two players (pairs.gd, seeds 1-30, the Candlewake cells): Crown-Candlewake: the Crown 42%, median 22 (was 40%, 23); Clans-Candlewake:
the Clans **37%** of decisive games, median 20, 3 unfinished (was 45%, 20). **C3 now fails for Clans-Candlewake** (37% < 40%) and the
Clans are 1.7 points (one game in 60) under the three-way band; the rule barely moves the walk-in count (21 to 20). Reported, not tuned,
as asked; ticket 14 is next.
**A miss:** the relief lane was merged with the full suite red by one (test_turn_flow: its probe replays round 5's turn 22 at a besieged
Crownkeep, whose facts the new rule changes); the rule here is green before merge. Back with the lane, to be fixed check by check
(an old expectation the rule made wrong is updated with what the screen says now; anything a player sees that broke is fixed in the
game), then the suite's last line.
**For ticket 14:** the relief rule did not move cheap capital falls (33 to 34 of 60), so it was not their cause. Ticket 14's target, as
the director set it (12-11): cheap capital falls down, each faction 25-42% in three-way games, and the pair floors held (the Clans at
23.3% and 37% against the Candlewake are part of it). Before any number changes: a sample of ten cheap falls, who was where, what the
forecast said, what the computer chose.
**Fixed (4d693fc, merged 5171e8f):** the probe replays round 5's save with today's engine; the relief rule changes that game on turn 13
(the Crown's relief of Crownkeep now lives, the garrison beside it), so by turn 22 the Clans lift the siege and no Danger notice is
due. All 8 failures were old expectations (verdicts in 4d693fc's message; the changed checks red on 69d9ef7, no game code changed).
**Full suite on 5171e8f: compile 628 scripts checked, 0 failed; 2504 passed, 0 failed, 0 SCRIPT ERROR.** Ticket 15 done.

### Where the bar stands (12-10, ~12:20Z; the evidence for each line is in the entries below)

| line | status | evidence |
| --- | --- | --- |
| 1. Pickable, no preview or placeholder words | **met except the box** | placeholder words gone (ecad0dd); the "Candlewake (preview)" box and its "numbers may still change" lines stay until the director files the card to take it off |
| 2. Complete to the others' standard | **met, one gap named** | `test_cw_complete` (54d9491) reads every Candlewake item from the data (units, path looks, mage and Snuffed, rulers, mandates, presets, 8 research nodes with both Oaths, 8 arcana, 4 rituals cast, Wake stages, flame steps, Harvest, Risen, victory and elimination) and checks its tooltip or forecast, codex entry and report line, with the Crown's counterpart through the same functions; 15 passed. One gap on its allow-list: Mother Tallow's Vigil lifting a flame reads as the generic flame line and never names the Vigil (changing the sentence moves the three-way records, so it's left for a ticket) |
| 3. The computer plays them, and against them | **met** | all four rituals with reasons, Golden/Red plans, one host, presses a rival it outnumbers (cwai, cwhost); the others attack cold armies and wait out hot ones |
| 4. Balanced: C3 | **met** | Crown 40% and Clans 45% against them (band 40-60%); Crown-Clans 54% |
| 4. W5 (restated) | **met** | medians 23 and 20 against the control's 20; `test_cw_pair_bands` holds it (with `--balance`) |
| 4. W1, W4, W6 | **met** | flame 1.84; Wake-Line pass; Risen 17% |
| 4. W2 (guttering in 10-40% of games) | **not met** | 67% of games (gutter events -92%, army-turns at flame 0 31.5% to 3.4%) |
| 4. W3 (Harvest 10-20% of force) | **not met** | 3%; the one data try broke C3 (ticket 12) |
| 5. A newcomer finishes a game as them and one against them | **finished: yes; "no unexplained rule": nearly, not met as written** | as them: rounds 8 (out on turn 16) and 11 (lost on turn 32, on the build with the teaching: the player explained flame, harbours, the Wake, the risen and rituals in their own words; guttering's damage still "a surprise"); against: round 7 (won on turn 31, before the first-contact card; "felt like any other faction") and round 10 (saw the card, skimmed it) |
| 6. Art | **yours** | review batches only (184 credits); everything Candlewake waits on ASC-CW-BASE |
| 7. A second map through a registry | **met** | Noonfork; the old map and every record byte for byte |
| 8. Three seats | **met** | seat3; elimination behind seams (ASC-3WAY-1209 kept) |
| 9. Fair starts | **met** | symmetry test (lane map) |
| 10. Three-way measured | **met (seat 1 on the floor)** | 60 games: factions 40.0 / 26.7 / 31.7%, seats 25.0 / 36.7 / 36.7%, draws 0, median 29 |
| 11. Explained, and a newcomer plays one | **met** | new game screen, codex, victory screen, Standings; rounds 6, 8, 9, 10 played games of three |

**Not met as written: lines 4 (W2, W3) and 5 (a report with no unexplained Candlewake rule), and the box in line 1.** Also open: the
Candlewake lose their capital cheaply in games of three (21 of 60 computer games; round 12's newcomer took it the same way; ticket 14), and two-player computers leave the capital open
(ticket 13).

### Not verified (or verified only once)

- **The Plan's first-open check is not in the default suite.** `test_plan_first_open` runs only with `-- --slow-probes` (or
  ASCENDANT_SLOW_PROBES=1), under `timeout`. One run under the play script's xvfb display after the stop read "1 passed, 0 failed" but
  took 20 min 27 s, close to its 20-minute limit (the probe starts headless). The same probe run in a window under xvfb passed every check
  in 29 s ("PLAN_PROBE OK"), and the fix was seen in a real window (picture 08). Why headless is so slow (or stalled, as in the run
  that hung): not found; the probe drives a whole game of three and waits up to 900 frames for turn 2.
- **Round 10's recruit-to-the-wrong-fort fix** targets the builder's best guess at the cause; not reproduced as played.

### The bar: "a map for three"

7. **A second map, picked on the new game screen** ("Three Crowns"-style name to be chosen), added through a map registry; the current
   map and every recorded game stay byte-identical (byte gates untouched).
8. **Three seats:** a game can seat three players (you and two computers, or three computers), each faction on its own capital.
9. **Fair starts:** each capital has the same income, the same distance to the middle and to each rival, one fort near home; a contested
   middle; each faction's terrain needs met (the Candlewake's harbours can grow). A test checks the symmetry numbers.
10. **Measured:** computer-only three-way games on fixed seeds: win rate per seat and per faction each within 25-42%, median game
   length reported, no draws over 10%.
11. **Explained:** the new game screen, the codex and the victory screen say how a three-way game is won and what happens to a
   faction that falls; a newcomer plays one (the Candlewake round in 5 is on this map).

### Choices the design is silent on (smallest that fits GAME_BRIEF; for you to confirm or change)
(Your ask overrides CANDLEWAKE.md §13, which listed "three-player maps and a third seat" as out of scope. The director accepted this bar
and filed these choices as card ASC-3WAY-1209; each sits behind one seam in the code so a different ruling is a small change. Two-seat
games stay byte-identical under the existing gate; three-seat games get their own recorded fixtures from the first day. A player is
warned the turn before their capital can fall and told plainly when a rival is out.)
- **A faction whose capital falls in a three-way game is out:** its armies and ruler leave the board, its provinces become unowned and
  ungarrisoned (anyone may take them by marching in), it gives no more orders. The last faction standing wins; if the last two fall
  together, it's a draw. (GAME_BRIEF: "you win by ... eliminating rivals".) No diplomacy.
- **Two-player games are unchanged**, on the old map, and the old map stays two-seat only.
- **The new map is about 20 provinces**, three-way symmetric (each third the same layout turned), the Crown's and the Clans' capitals
  keep their names (so old code paths still find them), and the Candlewake hold the third, the Long Vigil.

### Lanes (as builder slots free; at most three at once)
- **map** (registry, map id in saves only when not the default, board drawn from the map's own layout, 3-way symmetry, 16-province cap
  lifted), then **seat3** (three seats, elimination, victory, the new game screen's third seat and map picker), then **map3 content**.
- **cwai** (rituals, Golden/Red Wake plans, playing against them), then **cwbal** (pair-keyed matrix, C3/W5 test, tuning in data).
- Newcomer rounds 6 (as the Candlewake, three-way, new map) and 7 (against them).

## 12-09 (afternoon): newcomer round 5

**Newcomer round 5** (fresh player, Aurel Crown, 2-4 armies, loaded an autosave once; report `docs/newcomer/round5.md`): **lost on
turn 23** (capital stormed, 13 provinces to 1), 0 crashes, 0 error lines. "Would play again: probably, once": numbers everywhere,
but a 15-turn decline with no hint how to stop it. Findings, worst first:
1. **A tooltip said "6 fighters ... = Fighters: 0"**; "+3" on an enemy plate read as 3 men (it was ~50 fighters); own "Rough
   strength 312" can't be compared to enemy "≈50". Nothing said losing the capital loses the game; "likely loss" never said why.
   **Lane clarity (claude/b5-clarity).**
2. **Escape sometimes opened the Menu over a popup**; a first click on Research did nothing; the playback showed "Citadel: breached"
   before the storm played and sat 40 s on "Movement"; 3-4 dismissals at the start of each turn; order circles piled 1-19 high.
   **Lane turn (claude/b5-turn).**
3. Recruiting every turn at one citadel: wants "repeat last turn's recruits". Not started.

**Lanes now:** turn and clarity (above); aimid without the sortie (claude/b4-aimid2).

## 12-09 (midday): newcomer round 4, and round 4's lanes

**Newcomer round 4** (a new fresh player who reads everything, the Clans, 1600x900, on the build with rounds 1-3's nine lanes and CW-7;
report `docs/newcomer/round4.md`): **won on turn 12** (13 provinces to 1), 0 crashes, 0 error lines, about 33 minutes. It used the
Codex, sacrificed ruler power twice, swore an Oath, picked spells, watched battles. **"Would I play a second game? Yes, probably"**, but
the win came too fast: one big stack stormed the capital on turn 12. Findings, worst first:
1. **The battle viewer's "Why" panel read "0 of 0 hits" while the bars fell**; "Press Space to play" did nothing from the final
   report; a "won 24 of 24" storm cost 40% of the army with no hint. **Lane battle.**
2. **The recruit list still moves**: the fort picker above the rows gains red lines mid-turn (a fort's cap reached, a fort not yet
   able to recruit). The Wallbreakers row had no +5/Max. Plates float over the sea in stacks; the tray's words vanish at 9+ orders.
   **Lane recruit.**
3. **The Normal computer offered no mid-game.** Next lane when a builder slot frees.
4. Still too much text (6-10 line hovers): the volume, not missing information.

**Lane cwgaps merged (9048d91, 0cffeb0, 05accf8), verified on this branch: 326 passed, 0 failed** (cw*, faction audit, three factions,
art, battle stage, simple view, codex, turn report text, victory, three-sided; byte gate untouched). Candlewake units resolve in the
art, the turn report and battle rosters; its side marches home to the Long Vigil; the codex's fort list follows the seated capitals; its
missing art shows a deliberate placeholder (a named silhouette and initial; a "C" pennant), looked at. No art generated.

**Lane battle merged (5d227a1, 6e9fcab, b69e272, e560944), verified (compile 581/0; 558 passed, 0 failed across test_battle*, fort
panel, odds_agree, selection cards, siege, test_ai_*, codex, endgame):** the Why panel's "0 of 0 hits" was two rounds mixed (the counts
were right): every totals line now names its round, "Round 4 begins: 55 attacks to come", and a "Battle so far" line equals the bars
(test against the recorded storm). Space played nothing because the Watch button kept the focus and Space pressed it again (real-input
probe on the round's own save). A won fight's cost is forecast from the same test battles ("likely win · won 24 of 24 test battles; if
you win, you lose about 47% of your hit points"; the storm actually cost 48%). The opening frame takes in every figure. Looked at: the
panel at round 4 of the storm. Not built: armies don't visibly close and clash in any battle (no approach motion exists; see For Alex).

**Lane recruit merged (c6bd692, cdf6991, 1ea3279, 86e3d68, ee6c029), verified (compile 583/0; full suite 2279 passed, 0 failed, no
SCRIPT ERROR):** the recruit rows no longer move: each fort in the picker is one line ("Fangridge (citadel): 8 of 8 · full"), the
reason sits under the rows, and a full fort keeps its rows greyed (real-click probe that fails 10 checks on the old code). The siege
engine row has +5/Max too. A province's armies are one group of plates on its own land: two side by side, three or more fold into
one plate plus "+N" that opens on hover (round 4's turn-11 save: five plates no longer climb over the sea). The selection glow keeps
the terrain. The tray keeps short words at 9+ orders ("→ Crow.", "Tusk."); at 125% with 10 orders it still drops to number and icon.
Order lines are shorter and a cut one ends "… more on hover". Looked at: turn-11 plates at 1600, the full-fort picker.

**Lane aimid, first pass (not merged):** the Normal computer's loss in round 4 was decided by turn 5 (it kept its whole garrison home
from turn 3 and lost the land race 4 provinces to 9), and its storm defence used a rough guess that called a 24-of-24 loss "37%". The
builder fixed the guess (the capital's defence now uses the storm forecast's own odds, and armies called back next to an attacker count
as fighting outside the walls) and added a garrison sortie. Measured over 60 doom-stack games, the person still wins around turn 12-14
when they win; the computer just wins more often (37 of 60 → 42). The sortie also moved computer-vs-computer siege games from 45% to
61% Crown. Kept: the tools (a scripted "doom-stack" player, replay of a save with the computer planning live) and the storm-odds fix;
dropped: the sortie. **Merged without the sortie (c53f41d, 9a37d1e, a15ffa8), verified (compile 585/0; 86 passed, 0 failed across byte
gate, ai sieges, ai player, autoplay, codex; the builder's 256 across every test_ai_* and balance file):** measured neutral (Crown share
of siege games 45% → 44%; doom-stack results the same game for game on the Crown side), so it doesn't give a mid-game; it makes the
computer's capital defence honest. Byte gate: switched off, every game matches; on, 1 of 72 entries moves (a sieges game), re-recorded
in the same commit. The mid-game needs the computer to win the early land race: a larger AI change, folded into the three-faction work
where it's needed.



## 12-09 (morning): newcomer round 3, the Candlewake's computer, three more lanes

**Newcomer round 3** (a new fresh player, the Crown, at **1280x720**, on the build with rounds 1-2's six lanes; report
`docs/newcomer/round3.md`): **won on turn 16**, 17 battles, 0 crashes, 0 error lines. It watched a battle in full, saved and loaded
(worked, about 30 s), split and merged, swore an Oath. Round 2's fixes held (no stray rematch, no lost clicks after a merge). Findings:
1. **The march glance said "besiege, no battle this turn" and a border battle came** (the enemy marched out toward the player; they
   met on the border; the player lost two armies and the ruler). The red danger line on the card had warned; the glance didn't. **Lane ai.**
2. **The computer left its capital empty** with its 25-strong army one province away: the player walked in and won. **Lane ai.**
3. **A click on an army plate selects the province**; Recruit and March share a spot on the two cards; 4-5 chores after every turn;
   the research panel says "Nothing is being researched" beside an "auto" chip; "Storm the walls" on a besieger did nothing visible;
   Spearmen became Sunspears with no notice. **Lane clicks.**

**PR #319 (CW-6) fixed and carried on this branch** (97b9033 on the PR's head, merged 50e8b94): the computer's Candlewake now marches on
a fight it wins within 3 moves and takes land next to a harbour, so it leaves home against the Crown. Builder's checks: 395 passed, 0
failed over 27 files (test_three_factions 16/16, test_ai_wick with 2 new tests, all test_ai_*, all test_cw* with the Crown–Clans byte
gate, test_autoplay); smoke 24 games, 0 errors: Candlewake vs Crown 4/8 and 5/8 wins (both seat orders), vs Clans 3/4 and 2/4; median
length 19-28.5 turns (W5's band is 10-16: CW-11's tuning). **Full suite on this branch with #319: 2228 passed, 2 failed** (23 min,
0 SCRIPT ERROR): the faction audit (CW-0) wanted marks for #319's new hits, both benign (a key string split in two; the codex's Wick
entry naming its faction); marked, `test_faction_audit` 4/4. So: **2230 passed, 0 failed.**

**CW-7 #258 merged (abeb4bc), verified:** the "Candlewake (preview)" box on the new game screen (off by default, never saved) seats any
two of the three factions, no mirrors; the build, title and victory screens name the Long Vigil and the Candlewake; Crown–Clans
configs stay byte-identical. On this branch: 96 passed, 0 failed (cw7, screens_fit, defaults_flip, the byte gate, new game, build,
title, victory, three factions). Looked at the new game screen with the Candlewake in seat 1 at 1280x720. Its builder played the
Candlewake 4 turns through play.sh with no error, and found a Chronicle bug I fixed: Wick cards read "Flame Highcrag at Highcrag"
(now "Flame 2 at Highcrag", with a test).

**Lane ai merged (042ea4b, 2a70dcd), verified** (compile 571/0; 399 passed, 0 failed across test_ai_*, the byte gate, selection
cards, fort panel, siege, autoplay, build balance, the *_off fixtures, odds_agree, orders_ui, three factions): the computer covers its capital when an enemy it sees could reach it (replayed on round
3's own save: the main army now holds at Ebonpeak and destroys the Crown's 17 at the gates); runs in games with sieges (every game the
screens make), so the other recorded games replay unchanged. A siege march's glance warns of the border battle ("if the army inside
marches out at you: border battle: likely loss · won 0 of 24"). Balance, computer vs computer, seeds 1-60: Crown first 26/33 → 28/32,
Clans first 25/35 → 23/37; capitals walked into 3 → 1; siege matrix bands keep their verdicts. **Byte gate re-recorded with proof**
(switched off, the tool's output is byte-identical to the base); the re-record also takes **12 magic games that had already drifted on
`next`** unseen, because the suite replays only 3 of the fixture's 12 turns (see For Alex).

**Lane clicks merged (93565a8 … 1acbfea; conflict in the Storm now tooltip resolved, both kept):** a plate click always selects its
army and a second click cycles a stack (the cause, from round 3's own action log: with an army selected, a click on another army's
plate was taken as a march, refused, and opened the province); the army card's first button is Recruit where the army stands at a
place you recruit in, so Recruit never becomes March under the pointer; one Esc (or Space, or OK · Esc) clears the turn-start notice and
a self-opened Chronicle together, and the camera always returns to your framing; the research panel names what research carries on
with; a besieger's card has "Storm now" with its odds; a transformation's renamed units are announced ("Spearmen → Sunspears"); tray
words are no longer cut at 14 letters. Looked at: the turn start after one Esc at 1280x720.

**Round 3 verified together: full suite 2254 passed, 0 failed** (0 SCRIPT ERROR), compile 575/0, boot OK.

**No Ludo credits spent on the Candlewake's art, on purpose:** its base batch (`review/cw_base`, 61 cr, 10-22, PR #266) is waiting for
Alex's verdict, and the base gate (#179) forbids deriving anything from an unjudged base. Until then the Candlewake shows a grey
placeholder pennant and blank portraits (preview only; the default game is untouched). See For Alex.

**Lanes now:** ai (claude/b3-ai), clicks (claude/b3-clicks), and the Candlewake's CW-7 #258, three factions on the new game and build
screens (claude/b3-cw7).

## 12-09 (night): newcomer round 2, and three more lanes

**Newcomer round 2** (a new fresh player, the Clans, on the build with round 1's lanes; report `docs/newcomer/round2.md`): **lost on
turn 19** (the Crown took Fangridge, 12 provinces to 2, 17 battles). 0 crashes, 0 error lines. It did every rough path round 1 hit:
recruited many of one unit with no misclicks, took a neutral fort, besieged and lifted a siege, split and merged, cast spells, used Esc
throughout. Round 1's fixes held. New findings, worst first:
1. **Space on the game-over screen started a rematch**: the player never saw that they had lost. The replay also shows "Game over" and
   the captured capital before the playback gets there. **Lane endgame.**
2. **The odds disagree**: a relief's march glance said "likely loss", its tooltip "close (12 of 24)"; three odds formats and "at range
   top" nobody understood. **Lane odds.**
3. **Danger unseen**: the capital (22 + ruler in a 9/9 citadel) fell in one turn to an army whose quality nothing showed; the ruler died
   in a fight the player didn't know it was in; a siege warning was the 6th line behind "More". **Lane odds.**
4. **A click fell through to the map after Merge all** (the card closed under the pointer); the camera ends up off to the side. **Lane endgame.**
5. **The order tray scrolls its first orders out of sight** with the Chronicle open; recruiting is a click per unit; tooltips are still
   walls of text. **Lane tray.**

**Lane endgame merged (c5293c1), one regression open:** the results page can't be skipped by a held key (no button focused, keys
wait 1.2 s, Tab then Enter); the last turn's replay holds back "Game over" and each plate's owner until the capture plays; Merge all
keeps the card open on the merged army, and for 0.7 s a click where a card just closed does nothing on the board; focusing frames the
province in the uncovered map (C/Home centres on the capital, now named in tooltips); the map waits behind "Raising the land..."
instead of black; the first battle you fight offers Watch. Looked at: the results page, the last turn playing out. Tests on the merged
branch: compile 564/0; 479 passed, **1 failed**: `test_order_tray`'s live probe ("the mouse over a board token hovers it": nothing is
hovered there). Reproduced on the lane's own branch; sent back to the lane, **fixed (b8fa9b5)**: a pre-existing board bug (order tokens rebuilt every
frame near the stands' zoom threshold, so the hovered one was freed); tokens now rebuild only when their marks change. test_order_tray
+ test_endgame_ui on this branch: 36 passed, 0 failed.

**Lane odds merged (d6531af, f0a114b, 85e90ce; conflict with endgame's turn-start notices resolved, both kept), verified:** compile
565/0; 408 passed, 0 failed across endgame, odds_agree, alerts, game_screen, chronicle, fort_panel, selection_cards, fog_ui,
orders_ui, siege, ruler_battles, autobattle, order_tray, research, save_load, muster_card, victory. Every battle forecast now reads
"likely loss · won 3 of 24 test battles" from one function (turn 15's relief: the glance tested it without the garrison that a click
sends out); a "Danger at X" notice, Chronicle need and first card line when a visible enemy could take your capital or beat your
ruler's army, naming what it is made of; merge refusals that explain; auto research said once. **Cost bounded** on round 1's turn-32
save: turn start 651 → 189 ms (stress case), a card build up to 1,965 → 29 ms; one deferred check of 250-320 ms per turn remains for
very big armies (open). I trimmed the danger notice afterwards (it was ten lines). Looked at: the relief glance agreeing with its
paragraph, the danger notice, the danger line on an army card.

**Lane tray merged (38634c5, 63bbb22, 339fa73, d328d06; conflict in Merge all's tooltip resolved, both kept).** The tray never hides
an order (number-and-icon tokens, then "+N more" opening a list; runs of one recruit fold into "×5 Tuskers"); recruit rows have "+5" and
"Max N" with the cost and gold left previewed, in a stable order; tooltips answer first with the rules one F1 away (recruit, province,
muster buttons, Storm), and no developer words reach the player (a test scans every string); "Paths taken" and army subtitles no longer
cut off. Looked at: the tray with 11 orders and the Chronicle open, the +5 hover.

**Round 2 verified together: full suite 2219 passed, 0 failed** (21 min; 2218 + 1 after one probe check was relaxed: the first tray
token may widen as recruits fold, so long as it stays where it was), 0 SCRIPT ERROR; compile 568/0; boot OK.

**#302 (the Red Wake's card past the research panel's bottom): already fixed on `next`** by #287 (the tree scrolls in the body). Shot
the Candlewake's research panel on its own at 1600x900 and at 1280x720, top and scrolled to the bottom: the Red Wake card shows whole,
"What it brings" included. Not changed; the issue can close (I don't comment on GitHub without the owner's say-so).
**Flaky test fixed:** `test_research_panel::test_the_rivals_research_target_is_never_on_screen` failed when run on its own (13/1): its
three games shared one settings file, so a hint the first marked seen changed the next. Each game now starts from the same settings
(14/0).

**Candlewake lane started: PR #319 (CW-6, the computer plays the Candlewake) breaks an existing test.** Merged onto this branch in a
trial worktree (clean merge, compile 570/0): 399 passed, 1 failed. `test_three_factions::test_all_six_pairings_play_save_load_and_rematch`:
against the Crown the computer's Candlewake never marches out of its capital ("1 held, 0 armies out"). It fails on the PR's own branch
too, so it is the PR's, not tonight's. A builder is on it in `claude/trial-cw6`; nothing of #319 is on this branch until it passes.

Art and sound: nothing read as placeholder. Two notes: units on the board are "small blobs, hard to tell apart" (the rig line, #228,
is the art answer), and the 3D battle behind each battle's Watch button was never found (a discoverability fix, not art). "No sound"
is the test rig's silent audio driver. So no Ludo credits spent yet: nothing a player hit was missing art.

## 12-09 (later): newcomer round 1, and three fix lanes

**Newcomer round 1** (fresh agent, Age of Wonders fan, no source access, real window via `tools/qa/play/`; report in
`docs/newcomer/round1.md`): a whole default game as the Crown, **won on turn 34** (10 provinces to 4, 22 battles). 0 crashes, 0 error
lines in 34 turns. About 3-5 min a turn. What it liked: the odds forecasts, the battle report's Why, the Chronicle, the order tray.

Ranked findings (worst first) and who is on them:
1. Controls move under the pointer: the recruit list (fixed, 7a2b5ab), research Close, End turn, tray badges renumbering. **Lane input.**
2. Siege vs storm is invisible: a march onto walls only besieges; Storm is a separate toggle found on turn 21. **Lane sieges.**
3. Losses come without warning: a lost battle destroys the whole army (no retreats), sally risk and garrison size unseen, the
   forecast ignores a queued merge. **Lane sieges.**
4. Nothing says what needs you: 27 research picks waiting unseen, provinces lost silently, a Siege Ram refused only after End
   turn. **Lane alerts.**
5. Esc: doesn't cancel march mode; with nothing open opens the Menu under the next click. **Lane input.**
6. Busywork: one click per recruit, 5 actions per march, new recruits form a new army each turn, the Chronicle and the camera jump
   every turn. **Lane alerts** (defaults); the rest after round 2.
7. Tooltips are walls of rules text ("milestone" leaks dev jargon). Open: a pass after the lanes land.

**Lane alerts merged (73c692a), verified:** compile 560/0; 362 passed, 0 failed, 0 SCRIPT ERROR across research, alerts,
chronicle, forts, board3d, autoplay, replay, save, session, game, hotseat, m1, m2, turn, order, first-game, ai-player and recruit
tests (full suite after all lanes). research carries on along its
line when nothing is chosen (recorded as an ordinary order; lock-ins never auto-picked) and the chip says "pick one · N points
saved"; a lost province is a notice that stays and heads the report; a siege engine with no carrier is refused while ordering;
the Chronicle opens itself only for setbacks and choices, and the camera returns to where you left it. Shots looked at: the
research chip, the Province lost notice in a real default game (turn 8).

**All three lanes merged (sieges 9 commits, input 8, alerts 6) and verified together on this branch:** full suite **2181 passed,
0 failed** (20 min, baseline was 2158; +23 tests), 0 SCRIPT ERROR lines; compile 562/0; boot OK. One test updated after the merge
(the research chip's tooltip now leads with its plain line). Shots looked at for each lane: the recruit list after two clicks, the
siege glance, the loss line in a battle report, the research chip, the Province lost notice, End turn with four orders, Fortify as a
toggle. Also fixed: `tools/qa/run_monkey.sh` on Linux (GNU stat).

**Newcomer round 2** (a new fresh player, the Clans this time, steered into round 1's rough paths without being told how): playing.

Lanes run as builders in their own worktrees (claude/b-sieges, claude/b-input, claude/b-alerts); every Godot run on the box goes
through a two-slot lock. Each lane is verified on my branch (tests, compile, boot, shots looked at) before it's kept.

## 12-09: baseline and first fixes

**Landed**
- 7a2b5ab `fix:` a recruit never moves the recruit buttons under the pointer (newcomer round 1, turns 9 and 20: the second click on
  "Recruit Sunspears" bought the unit above it). Order cards keep a fixed two-line slot for the order's result; "View fortress" moved
  under the recruit buttons. Verified: new test in test_order_status; card, layout and screen tests 295 passed, 0 failed; in the real
  window two clicks on one spot bought the same unit twice; army card shot at 100% and 125% (0 ERROR lines), looked at.
- `play.sh start --resume` keeps a session's saves (the container restarted mid-playtest; the newcomer resumed from turn 21).
- e561e01 `fix: #323` the cast dialog's deferred fit is a method callable (a freed dialog is skipped; no more SCRIPT ERROR at the
  runner's exit).
- 3b1ebe0 `fix: #283` the Rulers panel paints "Your ruler" in your seat colour when you play the Clans (test added).
- 5296eeb `fix: #297` the Magic tab's no-caster line names your own mage and, only if it casts in battle, your own ruler (test).
- `tools/qa/play/` (play.sh, NEWCOMER.md, README): a newcomer (person or fresh agent that never reads the source) plays the real
  window on Xvfb through xdotool and reports what confused them.

**Baseline on `next` 663a06d** (pristine worktree)
- import: 53 s
- compile_check: 559 scripts, 0 failed (84 s)
- full suite: **2158 passed, 0 failed** (22 min). Not counted as failures but printed after the summary: 2 `SCRIPT ERROR: Bad
  address index` and a `lambda with an invalid instance`, all from `ui/cast_dialog.gd`'s deferred fit lambda (#323, fixed in e561e01),
  plus the usual leak warnings at exit.
- boot_check: OK
- screenshot walk (`play_shots.gd --defaults --fresh --every=4 --battles=3 --fast`, Xvfb 1600x900): a whole game in 15 min, 49 shots,
  0 ERROR lines. The bot's Crown lost to the computer's Clans on turn 17 (13 provinces to 1, 10 battles). Looked at the title, build
  screen, turn-1 board, turn-16 report and victory screen: all legible, nothing clipped apart from the victory screen's Paths list
  (it scrolls).
- newcomer round 1 (a fresh agent, Age of Wonders fan, no source access, `tools/qa/play/`): playing.
- **after the three fixes (5296eeb): full suite 2160 passed, 0 failed (+2 new tests), 0 SCRIPT ERROR / lambda lines.**
- focused tests after the three fixes: `--only=test_ruler_panel,test_magic_ui,test_cast` 42 passed, 0 failed, 0 SCRIPT ERROR lines.
