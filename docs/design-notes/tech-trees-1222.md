# The research trees, thought through (12-22)

Lane TECHTREE, branch `claude/ascendant-techtree-1222`. A proposal: nothing here is approved. The node tables at the end are printed by
`tools/design/techtree_1222.py`, which is the one place a node is written down; the pictures in
`docs/cloud-run-1222-techtree-shots/` (`tree_crown.png`, `tree_clans.png`, `tree_candlewake.png`) are drawn from the same table.
The build behind the switch "Research: Deep" is logged in `docs/cloud-run-1222-techtree.md`.

## For Alex

Each is a choice, my pick, and how to undo it. Read "The design in one page" first if you read nothing else.

0. **Two tracks, two currencies (added 12-23, after your "Yes, I'm in").** "Two tracks?" below is now the main proposal: research
   buys what you know; a second number earned by deeds (the Crown's Fealty, the Clans' Glory, the Candlewake's Remembrance) buys
   the Oath, the Becoming and the Height. Three things in it are mine to flag: it is a new number and **not** ruler power (though
   a ruler can sacrifice 1 power for 5 of it); each faction's number behaves differently (the Crown's is banked, the Clans'
   burns away on a quiet turn, the Candlewake's is a tide that is never spent); and its timings are estimates until a deed
   trace is run. What "Research: Deep" plays tonight is the single-currency version further down.

1. **Four roads a faction, and you swear one.** Today a faction has one fork with two sides. I propose four roads, each with its own
   Oath; swearing one closes the far half of the other three for good. Two roads end in today's transformations; two are new and
   keep your people as they are ("the Crown that stays a kingdom"). *My pick:* four. *The smaller choice:* three (drop the Road of
   Marches, the Moot Road and the Lamp Road), which is 22 nodes a faction and less to learn. *Undo:* delete a road's row in the table.
2. **You can never research everything.** After your Oath 19 of the 28 nodes are still open to you; a 40-turn winner buys about 14.
   You said some very long games might research "a bunch or all": this gives "a bunch" (19, around turn 80), never all, because the
   transformations must stay exclusive. *The other choice:* let a second Oath be sworn after your road's Height, at double price.
   I did not take it: two transformations in one people is a mess on screen and in the art.
3. **Spells are found on the road, not bought from a list.** The Magic tab's eight separate purchases go away. A road's step says
   "Teaches Sunlance", and you get the spell, its announcement panel and the mages with that step. The two roads that keep your
   people as they are teach no school of magic. So a Chartered Crown that wants Sunlance has to open the Dawn Road for it, and pays
   Breadth for it. *My pick:* yes, this is the Age of Wonders shape cut to this game's size. *Undo:* `"teaches"` comes off the
   steps and the Magic tab's arcana come back.
4. **Research income stays about what it is, but nearly half of it moves to things you decide or fight over.** Land pays half what
   it did; lore sites on the map, each faction's own source, and a ruler who holds court make up the rest. *My pick:* yes.
   *The cheaper choice:* keep 5 + 1 a province and only change the prices; the budget still works, but research stays something
   that just arrives.
5. **The Clans get research by winning fights** (Trophies), the Crown by holding keeps, the Candlewake from land deep in the Wake.
   The Clans' one is the tempo reward the benches say they need; it is also a snowball. It is capped at 5 a battle. *If it runs away:*
   the cap is one number.
6. **Blood Levy moves from the Clans' Oath to the first step of the Blood Road,** and the Crown's Market Charters stays a first
   step but only on the Road of Writs. Reason: tonight's benches showed the Crown is paid by its first nodes and the others by
   their Oath, so every slower tree handed the Crown the game. In this tree every road's first step pays in its faction's own way.
7. **The Great Charter gives the ruler 3 kept power.** The Chartered Crown's big step hands strength back to the ruler: keep it
   (a stronger ruler in person) or spend it on a mandate by sacrifice. It ties research to the ruler system. I first wrote it as
   "one mandate free"; kept power says the same thing in the game's own coin and leaves the choice to you. *If you dislike research
   touching ruler power:* it becomes a plain economy rule.
8. **Two Crown steps give a mandate's rule by research:** King's Highways (King's Roads) and the Marches' Height, the King's Own
   (Drilled Ranks). A Crown whose ruler already paid for the mandate gets the step free. *Other choice:* different steps there.
9. **No random hand of options.** Age of Wonders and Old World draw you a few options at a time. I kept the whole tree visible:
   ten picks a game is too few for a shuffled hand to feel fair, and the research queue you asked for needs to see ahead. The draw
   comes back in one place only, as a find: the first time you take a lore site you pick one of three boons (proposed, not built).
10. **Standard's prices are set for a 40-turn game.** On today's map (median 27 turns) a winner will hold about a third of the
    tree and many games will end before the Height. That is on purpose; if the bigger maps do not arrive, Quick's row (about 0.7
    of Standard) is the one to play.
11. **Names.** "Road", "Opening", "Work", "Becoming", "Height", "Common Lore", "Breadth", and every node's name are mine and
    provisional, like the director's were.

## The design in one page

- **A tree is 28 nodes: 4 of Common Lore and four roads of 6.** A road is an Opening, two Works, an Oath, a Becoming and a Height.
- **You swear one Oath.** It closes the Oath, Becoming and Height of the other three roads. Their Openings and Works stay open.
  The road you swore is your identity, and the screen says it: "You are the Iron Crown."
- **Every step changes what you can do:** a spell, a unit, an order, a rule. A few old +3 nodes remain inside roads, never alone
  at the front.
- **Prices rise with depth** (Standard: 20, 35, 30, 60, 90; Common Lore 20), and **Breadth** adds 10 to everything for every road
  you open beyond your first. One road whole costs 270; the whole tree 1,160.
- **Research is scarcer by price, not by income:** a step lands every three or four turns, not every other turn, and it gets a panel.
- **The budget:** a 40-turn winner makes about 520 research and buys 14 of 28 steps. A typical seat buys 11. Today's 27-turn
  winner would buy 9. Only a game of about 80 turns buys all 19 a sworn faction can reach.
- **Each faction earns part of its research in its own way,** and each has things the others can never get (the table in
  "Shared spine and what is nobody else's").
- **The computer** draws a road from its build, its land and its rival, announces it by its play, and commits; a second computer
  of the same faction draws from what is left.

## Two tracks? (the main proposal since 12-23)

The owner asked whether Oaths and research can be two tracks with two currencies, and said he is in. This section is that
design. Where it differs from the single-currency sections further down, this section wins; those sections are now the fallback
and are what "Research: Deep" plays tonight. Picture: `docs/cloud-run-1222-techtree-shots/two_tracks_crown.png`.

### The split

- **The research tree is what you know.** Paid in research. Common Lore, and for each of the four roads an Opening, two Works
  and a Master Work. Spells are in it as before: a step teaches its spell. 22 nodes a faction.
- **The Oath track is who you become.** Paid in a second currency you earn by deeds. For each road an Oath, a Becoming and a
  Height. You walk one road of four: three steps in a game, and most games reach two.
- **Where they touch.** An Oath needs its road's Opening and one Work (research) and its price in the deed currency. A Height
  needs its road's Master Work. The Master Work of a school's road carries the greater working and the mastery.
- **One Oath still closes three.** Swearing closes the other three roads of the Oath track, the other roads' Master Works and
  the other school's greater working: 3 + 1 of the 22 research nodes, and 9 of the 12 Oath steps.

### The second currency

**It is not ruler power.** Ruler power is a pool of 10 that only falls, split before the game between the ruler and the nation.
An Oath track paid in it would make "keep your power" the transforming build and "spend it" the one that never becomes anything,
which turns the brief's first pillar upside down. So it is a new number, but it sits beside ruler power and touches it in one
place: **a ruler may sacrifice 1 power for 5 of it** (the same order, the same preview). That is the floor for a player who is
losing and cannot earn deeds: the old lever for desperate moments, pointed at the Oath track.

**One rule shape, three names, and the deeds are each faction's own way of playing.** Never a deed met by standing still.

| | Aurel Crown: **Fealty** | Thornmane Clans: **Glory** | Candlewake: **Remembrance** |
|---|---|---|---|
| earned by | a province you captured, once you have held it 3 turns: 2. A fort you raised: 3 (a keep 4). A battle won on your own land, or a siege withstood: 2 | a battle won against a rival: 3. A Free Hold beaten: 1. A province taken: 1, and 2 if you took another within the two turns before. A rival's fort taken: 5 | land of yours reaching the Wake-Line: 2; reaching Deep Wake: 3. A battle won by an army at its flame's cap: 2. The dead raised: 1 each, at most 2 a turn |
| a landmark held | 1 a turn | 1 a turn | 1 a turn |
| the floor | 1 every second turn while you hold your capital | the same | the same |
| **how it differs** (one structural difference a faction) | **It is banked.** Fealty keeps; the Crown saves toward a step, as a builder does | **It burns.** Glory falls by 1 at the end of any turn in which the Clans fought no battle. They must spend it or keep fighting; the Oath is sworn in the turn the Glory is there | **It is a tide, not a purse.** Remembrance is not spent: a step opens while your Remembrance stands at its mark, and what you have taken you keep. Lose the Wake and the next step recedes |
| never from | land that fell to you without an army; levies | Free Holds after turn 10; levies | Free Holds after turn 10; levies |

Why three behaviours and one skeleton: the screen, the Codex page and the computer's planner are shared (a number, three marks on
a bar, the next deed), so a player learns the track once; what the number *does* between turns is the faction. I considered
giving each faction a different tree shape (the director offered it) and kept one research skeleton: a second and third tree
shape would each need their own screen, queue and computer, and the owner's loudest note is that there is already too much to
read. The difference went where it is cheap to show and strong to feel: in the currency.

### Timing at Standard (steps cost 10, 25 and 40; 75 in all)

Estimated from the 120 baseline games' land and battle curves, not yet measured as deeds; the first build step is a deed trace.

| | Oath | Becoming | Height | where the estimate comes from |
|---|---|---|---|---|
| **Crown** (banked) | turn 8-9 | turn 16-18 | turn 30-34 | 4 provinces taken by turn 5 and held (8 by turn 8), a fifth and a palisade by 12, two keeps by 20; floor 1 in 2 |
| **Clans** (burns) | turn 7-8 | turn 15-18 | turn 28-32, only if still fighting | 2-3 Free Hold wins and 4 captures by turn 6 (about 9), first rival fights from turn 10-13 at 3 each; a quiet turn costs 1 |
| **Candlewake** (tide) | turn 8 | turn 16-19 | turn 30+ with about 8 provinces in the Wake | marks: Wake-Line after 2 turns held, Deep Wake after 6; the tide is recounted every turn, so lost land moves a step away |
| today, for comparison | 7-8 | 10-12 | none | measured |
| single currency (the fallback below) | 10 | 15-16 | 24-26 | arithmetic |

Each faction's three prices are a row of their own in the pace table. That is the lever this split buys: **the transformation's
timing is tuned per faction without touching research at all.**

### The research tree under the split

22 nodes: 4 Common Lore (20 each), and a road of Opening 20, Work 35, Work 35, Master Work 60 (80 on a school's road, where it
carries the greater working and the mastery). List price 760; Breadth as before. Research income: capital 5, 1 for every two
other provinces, landmarks, a ruler holding court, a caster studying; the faction's own sources move to the Oath track.
A 40-turn winner makes about 430 research and buys 11 or 12 of 22; a typical seat 9.

**Deed-opened steps.** Each road's Master Work is not open until the road's deed is done, and its card says how far along you
are in one line: "The Ring of Keeps: 2 of 3 forts held". Crown: Dawn, 3 battles won by an army with a caster; Forge, 2 hills
provinces held 3 turns; Writs, 6 provinces with no enemy next door; Marches, 3 forts you raised or took, each held 3 turns.
The Clans' and the Candlewake's are the same kind (Raid: 3 provinces taken inside 5 turns; Moot: 3 armies led by commanders;
Blood: 20 enemy fighters slain; Grove: 4 forests held; Red Wake: a battle in each of 3 turns running; Lamp: 3 harbours beyond
your capital; Kept: 4 provinces on the Wake-Line; Procession: 6 dead raised).

**A step only a landmark teaches.** Each faction has a 23rd node, Found Lore, that no research opens: the first landmark of the
right kind you hold gives a choice of one of three workings drawn from that site's own short list (the Dominions magic site).
The maps lane owns the sites, their guardians and how they are found; this lane owns what they pay (3 research a turn, or
1 of the deed currency a turn, by the site's kind) and what they teach. Two guarded landmarks are worth about 60 research a game
at Standard, a seventh of a winner's income: felt, not decisive. A player with none still has capital, land and court.

**The Road of Marches gets verbs** (the director's note: its Works were +3 hit points and +2 attack). Now: March Wardens
(palisades for 10 gold), Sappers (your sieges deal 1 more a turn), March Law (a captured fort works at once and captured land
starts with a Watch), and the Ring of Keeps as the Master Work. Drillyard and Arbalests become one Common Lore node.

**Mending** (the harvest lane's caution: do not reward resting in a fort). The Crown's Field Surgeons now mends on your own open
land, not faster in a fort; the Clans' mends after a win; the Candlewake's in a harbour. All three hook the harvest lane's
`MendRules.rest`. Supply reads its `UpkeepRules.allowance` ("more fighters free").

**Casters** (the commanders lane's page): research unlocks spells and raises mastery to its cap of 3; it never raises how many
casters you have. The mastery comes with a school road's Master Work.

### For and against, honestly

For:
- **It answers tonight's measured problem.** Every slower tree handed the Crown the game (47-58%) because research price delayed
  the Clans' and the Candlewake's one big payoff while the Crown was paid by early nodes. With the Becoming off the research
  bill, research can be as scarce as the owner wants and nobody's signature moment waits on it.
- **Deeds are the faction.** The Crown transforms by taking, holding and fortifying; the Clans by fighting without pause; the
  Candlewake by deepening the Wake. A player is paid for playing the faction's way, which was asked for in so many words.
- **"Half the tree" gets simpler:** one tree, one budget, no exception for the Oath.
- It is the split the genre settled on: Civilization's techs and civics, Stellaris' tech and traditions, Warhammer's tech and
  its faction mechanics.

Against:
- **A third number on the top bar** (gold, research, and this), beside ruler power. It must be one line: "Fealty 14 · Living
  Iron at 25".
- **Winning feeds deeds.** The side that is ahead takes more land and wins more fights, so it transforms sooner. Guards: the
  floor, the sacrifice, the per-turn caps, and the Clans' burn. This is the risk to measure first.
- **The computer must chase deeds actively.** It already plays for land; the Crown's "hold what you took" and the Candlewake's
  "keep a hot army fighting" need a planner line each, and none may be met by waiting.
- **Three behaviours to explain.** One Codex page, but three paragraphs.
- The Candlewake's tide can leave a player one province short for many turns. The sacrifice does not help a tide; their floor
  is that the capital counts as two.

**Recommendation: split**, as above, with the single-currency tree kept as the fallback and as tonight's playable switch.

### If the answer is yes: what changes in what is built

- `DeepPathData`: Oath, Becoming and Height rows get a price in the deed currency; a Master Work row is added to each road (the
  greater working and mastery move to it from the Height); the factions' own sources of research move to the deed table.
- `Faction` gains one saved number; `DeepResearch` gains the deed counters and the three behaviours (bank, burn, tide).
- The Oath is sworn by an order of its own (as a sacrifice is), not by the research target, so research and Oath steps can both
  land in a turn.
- The panel grows a second column for the Oath track, as in the picture; the top bar grows one line.
- The research-side Works and Common Lore built tonight stay as they are.

## What the game does today (measured)

Baseline: games of three on Noonfork at Standard, every system on, the land win, Normal in every seat, seeds 1-120, on d6ad72c.
Rows `docs/bench-1222/techtree/base/`; tool `tools/autoplay/research_trace.gd`, report `research_report.py`. The full report, with every node's share and turn, is `report.md` there.

Median length 27 turns (a quarter under 19, a quarter over 35; 20 of 120 over 40 turns).

| | wins | tree (list price) | winner: spent / share of tree / nodes | every seat: spent / share / nodes | research gained (winner / seat) | paths taken | battles a game (rivals / Free Holds) |
|---|---|---|---|---|---|---|---|
| Crown | 46 (38.3%) | 285 | 268 / 94% / 12 | 230 / 81% / 11 | 283 / 245 | celestial_host 66, living_iron 54 | 6.6 / 4.9 |
| Clans | 24 (20.0%) | 285 | 230 / 81% / 11 | 212 / 75% / 10 | 250 / 218 | thorn_wild 60, blood_pact 60 | 5.8 / 2.7 |
| Candlewake | 47 (39.2%) | 285 | 285 / 100% / 13 | 230 / 81% / 11 | 290 / 238 | red_wake 65, golden_wake 55 | 6.6 / 5.9 |

What it says:

- **A winner ends with nearly everything:** 81-100% of the tree by price, and an ordinary seat 75-81%. There is no path to speak of: the only choice a seat
  makes is which of two Oaths, and it is a coin toss (the two sides are taken about evenly in every faction).
- **The same first picks every game.** Each faction has a node that every single seat takes, nearly always first (Drillyard,
  Boar Hide, Thicker Tallow, on turn 2), and only two to six distinct first-four orders in 120 games. The order after that is the computer's script, and a person's
  order is the same for the same reason: every node is cheap and nothing excludes anything.
- **The +2 and +3 nodes at tier II are bought last** (Remount Stables, Bone Fangs, Forest Stride, Hungry Gleaners, Brighter Flare:
  place 9-10, turn 21-23), when the game is long decided. They are the checklist.
- **Research income** is 6 a turn at the start, 10 by turn 10, 12-14 from turn 20. A winner has made 37 by turn 5, 87 by turn 10,
  141 by turn 15, 194 by turn 20, 314 by turn 30 and 438 by turn 40.
- The Oath lands on turn 7-8 and the transformation on turn 10-12; the game is decided around turn 16 (the pace lane's figure).

## What other games do, and what I take

The two the owner named, in depth, then the rest briefly. Checked against the web where I was unsure; the sources are at the end.

### Total War: Warhammer (the faction trees and the lords' skill lines)

What it does:

- **Every race has its own tree, with its own shape.** The Empire's is three plain rows; Khorne's is pillars paid for in skulls,
  each needing three techs of the one before; Kislev's two great branches open only when you hold Kislev, Erengrad and Praag;
  the Dwarfs' unlock by buildings. The shape itself tells you who the faction is.
- **Tech is gated by what you hold and do,** not only by earlier tech: a building, a city, a faction currency you win in battle.
- **Long branch ends.** A row of small military techs ends in one node that is worth the row.
- **Lords' skill lines** are the second tree: a red line (your army), a blue line (the campaign), a yellow line (the lord in
  person), and you cannot finish all three. That one works: people say "a blue-line lord".

What fails: most nodes are "+5% to this unit", fifty to eighty of them, and you research every one by the end. It is the
checklist this lane was asked to end. The faction trees are admired for their gates and endings, not their middles.

What I take:

1. **The shape belongs to the faction.** All three trees here share a frame (so one screen serves them), but each faction's own
   source of research and its two "stay as you are" roads are its own.
2. **Research from the faction's own mechanic** (skulls, in Khorne's case): the Clans' Trophies.
3. **Gates by holding things:** lore sites, keeps, Deep Wake.
4. **The Height:** each road ends in one far, dear step that few games see. It fits a game this size because there are only four.
5. **The skill-line lesson for caster commanders:** three short lines and too few points to finish them (see "Hooks").

What I leave: the percent nodes, and the size. Twenty-eight nodes is this game's eighty.

### Age of Wonders 4 (and 3, and Planetfall)

What it does:

- **A tome is a package you pick,** not a node: five or six things that belong together (two or three spells, a unit, an
  enchantment for your armies, a province improvement). You pick a new tome when you have learned enough of the last.
- **Tomes build affinity,** and affinity opens the higher tomes and the empire's own skill tree. Your picks add up to what you are.
- **You are dealt a small hand** of the skills in your tomes and choose one; the rest come round again. You can pay to redraw.
- **Spells are research.** There is no separate spell shop: learning the tome is how its spells come within reach, and knowledge
  is its own resource with its own buildings and map sites.
- **Later tomes cost more the more tomes you hold** (the Watcher update: a new tome's skills cost more by how many tomes you
  already picked). Breadth is taxed.
- **A tier V tome is one per game** and changes your people (the major transformations are tier III and up).
- Age of Wonders 3 had a flat list by class and specialisation and suffered for it: by the end everybody had everything of
  their class. Planetfall split research into a military and a society tree with a secret-technology line that was yours alone,
  which is the part people remember.

What fails: a long game still collects a dozen tomes, and the affinity mix turns into "whatever was strong". The hand of three
sometimes withholds the one skill your plan needs for ten turns.

What I take, and why it fits a game this size:

1. **The road is the tome.** A road here is six steps that belong together and are learned in order: a spell or a unit first,
   the faction rule in the middle, the change of your people after it.
2. **Spells come with the road.** Committing to a road is what puts its spells within reach; the announcement says "your adepts
   have found Sunlance", and the mages become recruitable in the same step. With two schools a faction and four spells a school,
   a separate spell tree was a second checklist beside the first.
3. **Breadth costs:** every road opened beyond the first makes everything dearer.
4. **One Becoming a game,** as one tier V tome.
5. **Knowledge from places:** lore sites on the map, and a find when you first take one.

What I leave: the dealt hand (For Alex 9) and affinity as a number. With four roads the road you swore is the affinity.

### Dominions (the third deep study, for sites and paths)

What it does:

- **Magic sites.** Provinces hide sites; a mage of the right path searches and finds them. A site gives gems of its path every
  turn, and some let you recruit a mage or unit you can get nowhere else. The map is where your magic comes from.
- **Paths gate everything.** A mage casts and searches only in the paths it has, at the level it has. A nation's paths decide
  which of the seven schools are worth researching at all, so two nations never research the same way.
- **Research is done by people.** Mages sit and research instead of marching: every point is a mage not in the field.
- **Thrones and guarded places** are held by set independent armies worth a real army to break.

What fails: none of it is shown. You need a wiki to know a site exists, what a path level gives, or why a search failed.

What I take: landmarks as the sites (held for a yield, some teaching a working nothing else teaches, guarded by set armies);
"a caster studies" as the research a person does instead of marching; and the school-belongs-to-its-road rule as this game's
paths. What I refuse: hidden rules and blind searching. A landmark says what it pays and teaches before you march on it.

### Civilization (the broad reference)

What it does across its versions: one long tree everybody climbs (I to IV); V's social policies, a second tree in a second
currency with a finisher for completing a branch; VI's civics tree beside the tech tree, and **eurekas**: do the thing a tech is
about (build a quarry, kill a unit with a slinger) and it costs half; VII's ages, with a tree an age and masteries that deepen a
node you already hold in place of buying the next.

What fails: the tech tree itself is still a checklist, and by VI the eurekas became a to-do list that players chased for their
own sake.

What I take: the second tree in a second currency (the Oath track); the eureka turned into identity (a road's Master Work opens
by the road's deed, one deed a road, not one a node); the finisher. What I refuse: the single universal tree, and a boost on
every node.

### The craft, in six principles

1. **You cannot have it all**, and the game says so at the start.
2. **Pieces come in packages that say who you are.** A road, a tome, a tradition tree.
3. **A piece changes a verb.** If the player cannot do something new next turn, it is not a node.
4. **The next piece's price depends on what you hold** (Breadth, rising tradition costs).
5. **Two questions, two currencies.** What you know and who you are advance on different clocks, so slowing one never starves
   the other.
6. **The faction's own way of playing pays for the faction's own moments.** Deeds, not only points.

**Where this design leaves the genre on purpose:** the whole tree is always visible (no dealt hand); there are four roads, not
forty tomes; the second currency behaves differently for each faction; and a transformation is exclusive and permanent.

### The rest, briefly

| game | what it does well | what fails | what I take |
|---|---|---|---|
| **Civilization V and VI** (civics, policies) | culture buys policy trees apart from science; V's trees have a finisher for completing one | science is still a checklist; VI's policy cards are re-slotted so often no choice lasts | the finisher: a road's Height needs the whole road |
| **Stellaris** (traditions, ascension perks) | each tradition costs more than the last and more for a wide empire; ascension paths exclude each other and change your species | by the late game every tradition tree is full anyway | the rising price (Breadth); exclusive Becomings |
| **Endless Legend / Humankind** | eras: research enough of one ring and the next opens, so nobody finishes a ring; faction quests give tech nobody else has | Humankind's cultures change every era and identity dissolves | nothing new; confirms "you cannot finish a tier" |
| **Dominions** | you choose which of seven schools to research at all; a nation's magic paths decide which matter to it | opaque: you need a wiki to know what level 5 gives | a faction's roads are its paths; everything is shown |
| **Old World** | tech is a deck: you draw four and the three you pass go to the discard, so every game's order differs; bonus cards give a free unit or building | the draw can stall a plan | the bonus card, as the lore-site find |
| **Heroes of Might and Magic** | the town is the tree: buildings unlock creatures; the mage guild deals each town different spells; the hero's skills are offered two at a time | the spell deal can decide a game | spells differ by where you went, not by a deal |
| **Slay the Spire** (pick one of three) | every pick is small, quick and shapes the deck; you refuse most cards | needs forty picks to average out | only the lore-site find: a rare pick of three |

**The common answer:** research is a choice when (a) you cannot have it all, (b) the pieces come in packages that say who you
are, (c) a piece changes a verb, and (d) the price of the next piece depends on what you already took. This design uses all four.

## The frame shared by all three

### Steps and prices

| step | what it is | needs | Quick | Standard | Long |
|---|---|---|---|---|---|
| **Common Lore** (4) | the shared spine: mending, supply, command, watch | nothing | 15 | 20 | 25 |
| **Opening** (1 a road) | the road's first step; always a spell, a unit or an order | nothing | 15 | 20 | 25 |
| **Work** (2 a road) | the road's craft | its road's Opening | 25 | 35 | 45 |
| **Oath** (1 a road) | swears the road, brings its economy rule, **closes the Oath, Becoming and Height of the other three** | its Opening and one of its Works | 20 | 30 | 40 |
| **Becoming** (1 a road) | a transformation (two roads) or a great work that keeps your people as they are (two roads) | its Oath | 40 | 60 | 80 |
| **Height** (1 a road) | the far end: a greater working or a rule nobody else has | its Becoming and both its Works | 60 | 90 | 120 |
| one road whole | | | 185 | 270 | 355 |
| **the whole tree** (4 + 24 nodes) | | | 800 | 1,160 | 1,520 |

**Breadth.** Every road you have opened beyond your first adds 10 research (Quick 5, Long 15) to the price of everything you
research from then on. The card of an Opening that would open a second road says so before you choose: "Opens a second road:
everything after this costs 10 more."

**The Oath** is as today: a lock-in with a full preview, announced to everyone. New: there are four, and the preview lists the
nine steps it closes.

### The research economy

Research stays one number with one pool. What changes is where it comes from. Today it is 5 for the capital and 1 for every other
province: all of it simply arrives. Proposed:

| source | yield | whose decision it is |
|---|---|---|
| your capital, while you hold it | 5 a turn | none (as today) |
| land | 1 a turn for every **two** other provinces | where you expand (as today, at half weight) |
| **lore sites** (the maps lane's prize provinces: a library, standing stones, a drowned archive) | 3 a turn each, to whoever holds it | a thing to fight over; two or three a map, between the capitals |
| **a find** | 10 at once, to whoever first takes a Free Hold that keeps records (about one Hold in three), and one boon of three at a lore site | where your first armies go |
| **your faction's own source** | see below; about 2-4 a turn when played well | how you play your faction |
| **the ruler holds court** | 2 a turn while your ruler ends the turn in your capital and fought no battle | the ruler stays home or marches |
| **a caster studies** (with the caster lane) | 1 a turn for a caster commander who ends the turn in a fort of yours and fought no battle; at most two | a caster in the field or at the desk |

Each faction's own source:

- **Aurel Crown, Scriptoria:** every keep and citadel you hold yields 1. Gold becomes research through stone (a keep is 50 gold),
  and a keep can be taken from you.
- **Thornmane Clans, Trophies:** 1 for every enemy fighter slain in a battle you win, at most 5 a battle, and 10 for a fort you
  take. Nothing for the Free Holds' garrisons after turn 10 or for province levies: it has to be a rival.
- **Candlewake, the Dead Remember:** every province of yours in Deep Wake yields 1. It takes six turns of holding, and retaking
  the land cuts it off.

**The arithmetic.** A winner today makes 438 research in 40 turns (measured above: 6 a turn rising to 14).

1. Proposed income for the same winner: capital 5 + land 3 to 4 + one or two lore sites 3 to 6 + own source 2 to 4 + court now and
   then = 6 a turn at the start, 16 late, about 12 on average: **480 in 40 turns, plus two finds = about 500-520.** A typical seat
   (not the winner) makes about 400. Today's 27-turn winner would have about 300.
2. **520 buys:** the Common Lore (80) and one road whole (270) = 350 for 10 steps; then a second road's Opening and two Works at
   Breadth (20 + 45 + 45 = 110) and a third road's Opening (30) = 490: **14 steps of 28, half.** 400 buys 11 or 12. 300 buys 9.
3. **Everything a sworn faction can reach** (19 steps) costs about 800 with Breadth: turn 65 at the winner's rate, turn 80 at a
   typical seat's. The other 9 are closed.

Which levers do the work, in order of weight: **the Oath's lock** (9 of 28 closed), **price by depth** (the Height alone is a
sixth of a 40-turn budget), **more steps** (28 against 14), **Breadth** (worth one step a game). No lever is a hidden percentage.

**When things land** (a winner who goes straight down a road, Standard): first step turn 3-4 (today 2); Oath turn 10 (today 7-8);
Becoming turn 15-16 (today 10-12); the road's Height turn 24-26 with the Common Lore taken on the way; second road from turn 28.
In a 40-turn game the Becoming comes at the same place in the game's arc as it does today in a 27-turn one.

**What makes a step land hard:** it is one of a dozen in the game; it does one thing you can do next turn; and it gets the
announce lane's panel, with the art of what it gave. The research queue shows the turn each step lands at the game's prices.

## Shared spine and what is nobody else's

Every faction needs an answer to the same seven needs. The answers are deliberately not the same, nor in the same place:
a need answered in the Common Lore is cheap for that faction; one answered deep in a road is dear; "never" is a real never.

| need | Aurel Crown | Thornmane Clans | Candlewake |
|---|---|---|---|
| **mending** (healing is slow: about a tenth a turn in an own fort) | Common Lore: **Field Surgeons**, a quarter a turn in a fort, a tenth on own land. Road: Hospitallers heal on the march; the Forges heal to full. *Heals by resting.* | Common Lore: **Lick Wounds**, a fifth after a battle won. *Heals by winning; never gets better rest.* | Common Lore: **Re-pouring**, a fifth a turn in a harbour. *Never heals anywhere else:* its answer to losses is the risen dead. |
| **supply** (upkeep relief) | Common Lore: **Quartermasters**, troops in forts cost no upkeep | Common Lore: **Living off the Land**, armies on land that is not yours cost none | Common Lore: **Corpse-Candles**, the risen cost none |
| **command** (how many commanders, how big an army) | Common Lore: three before the price rises. Road of Writs' Height: never dearer, +2 units | Common Lore: the same. Moot Road: commanders bring troops, recruit where they stand, cost half | Common Lore: the same. Lamp Road: every commander keeps the flame at 1 |
| **watch** (scouting, fog) | Common Lore: **Beacon Towers**, forts see two out and warn a turn ahead | Common Lore: **Crows and Runners**, armies see two out | Common Lore: **Window-Lights**, sees out of the Wake |
| **movement** | Road of Writs: King's Highways (two provinces inside own land) | Grove Road: Forest Stride. Raid Road: the Great Raid (two provinces *into* enemy land) | Lamp Road: the Lit Way (harbour to harbour) |
| **forts and levies** | Road of Marches: palisades for 10 gold, captured forts work at once, forts recruit a level up. Road of Writs: forts pay tolls, Watch to 3. Forge Road: cheap rams | Moot Road: War Lodges (recruit with no fort). *Never builds better walls.* Raid Road: paid for the forts it takes | Lamp Road: forts light the land around them. *No wall or siege step at all.* |
| **economy** | plains (Market Charters), hills (Deep Mines), the capital (Tithe of Light), a quiet interior (the King's Peace) | forests (Bounty), every province (Hearth-Right), and gold from fighting: capture gold, Red Tithe, Plunder Rights | the Wake pays instead of costing (Meadow Wake); otherwise none: its economy is bodies |

**What one faction has that another can never get:**

- **Only the Crown:** research from buildings; forts that recruit a level up; kept power for its ruler; healing by standing in a fort.
- **Only the Clans:** research and gold from winning battles; healing by winning; a strike two provinces deep into enemy land;
  recruits with no fort and from every commander.
- **Only the Candlewake:** anything to do with flame, harbours, the Wake and the risen; research from the land's dead; an army
  that comes back after it is destroyed.
- **Never the Clans:** better walls, better rest, research from standing still. **Never the Crown:** anything paid by a battle
  won. **Never the Candlewake:** healing outside a harbour, siege craft, a gold economy.

## Identity paths

For each road: what you do differently on turns 10, 20 and 30, what it is strong and weak against, and what it pairs with
(a pair is your sworn road plus the Opening and Works of another, which stay open).

### Aurel Crown

| road | you are | turn 10 | turn 20 | turn 30 | strong against | weak against | pairs with |
|---|---|---|---|---|---|---|---|
| **the Dawn Road** | the Dawn Crown | You have Sunlance and Adepts in every army, and your armies do not go home to heal: they rest a turn where they stand | Celestial Host: Sunspears hold, Seraphs reach the enemy's back rank, and you fight on your own land where the wounded mend | Sunburst opens every big battle; three armies rotate through the front | attrition: the Blood Clans, the Red Wake's chained fights | an Iron Crown or a fort line: you have no siege craft and no heavy troops | Writs (gold for a caster host), Marches (Drillyard for the Sunspears) |
| **the Forge Road** | the Iron Crown | Cheap Knights; you take the hills first | Living Iron: few armies of Iron Knights and a Colossus, healed to full in any fort, with cheap rams | Bastion raises a fort where you stand; you grind forward fort by fort | anything that must break your line: the Moot Clans, the Long Procession | being outrun: the Raiding Clans, the Lamplit; few armies cannot be everywhere | Marches (forts to heal in), Writs (roads for few armies) |
| **the Road of Writs** | the Chartered Crown | Rich plains, armies moving two provinces by road, forts that pay tolls | The King's Peace pays for a quiet interior; the Great Charter gives the ruler 3 kept power | More commanders and bigger armies than anyone, bought with gold; no magic of your own | slow builders; anyone who lets you sit rich: the Golden Wake, the Thorn Clans | raiders: one enemy army at the border switches the King's Peace off; a caster host | Dawn (Sunlance for the big armies), Marches (walls round the gold) |
| **the Road of Marches** | the Marcher Crown | A palisade for 10 gold in every province you take | March Law: captured forts work at once and captured land has a Watch; the Ring of Keeps makes every palisade recruit as a keep | The King's Own: every blow lands more often; a border of forts that each raise an army | fort-holders and turtles: the Iron Crown, the Golden Wake | open war in the field: you have paid for stone, not for troops | Forge (rams), Writs (gold for the stone) |

### Thornmane Clans

All four pay on the move: the two that keep the Clans as they are pay for taking and for being many, and no step in the tree
gets better while an army stands still (the benches: every slowing rule dropped the Clans under 25%).

| road | you are | turn 10 | turn 20 | turn 30 | strong against | weak against | pairs with |
|---|---|---|---|---|---|---|---|
| **the Grove Road** | the Thorn Clans | Armies cross two forests a turn; Briar Snare pins the enemy's best unit | Thorn Wild: every province you take turns to forest within a few turns, so your road grows as you advance | The Greenwrath walks with the main army; you arrive anywhere in your forest in one turn | slow heavy armies: the Iron Crown, the Marcher Crown | fire and numbers in the open: plains armies before the forest grows | Raid (fast and paid), Blood (cheap bodies to hold the forest) |
| **the Blood Road** | the Blood Clans | Recruits a fifth cheaper from turn 4; you attack wounded on purpose (it pairs with Blood Frenzy) | Red Tithe: every kill is gold. Blood Pact: Bloodsworn drink back what they lose | Blood Moon over the whole map while you attack on three fronts | anyone you can reach early; casters and thin lines | a fort line and a patient healer: the Marcher and Dawn Crowns | Moot (more bodies), Raid (gold twice over) |
| **the Raid Road** | the Raiding Clans | Every province taken pays twice its income; you take, move on, and do not garrison | Plunder Rights: retaking pays again; Trophy Poles doubles research from kills, so your tree is fed by fights | The Great Raid: you strike two provinces deep, past the border army, at the fort behind it | rich wide realms with a soft interior: the Chartered Crown, the Golden Wake | a rival who refuses battle and holds walls; you have no economy at rest | Grove (stride), Blood (Red Tithe) |
| **the Moot Road** | the Moot Clans | Recruits appear in every held province, no fort needed | A commander brings two Tuskers; Hearth-Right pays for the hordes | Every commander recruits where it stands: your armies grow at the front | attrition wars and long fronts: the Dawn Crown, the Long Procession | elite armies that win each fight: Iron Knights, hot Red Wake armies | Blood (cheaper bodies still), Raid (pay for them) |

### Candlewake

Balance caution designed around: the Candlewake gain from any cheap sure win (flame, Harvest). So no step pays for a win over a
Free Hold or a levy; the dead-raising steps need a rival's army of four or more; and the flame steps change where a flame is
safe, never how fast it climbs.

| road | you are | turn 10 | turn 20 | turn 30 | strong against | weak against | pairs with |
|---|---|---|---|---|---|---|---|
| **the Kept Road** | the Golden Wake | The Wake-Line comes a turn sooner, so new land is a harbour quickly; Wax Skin covers the front | Meadow Wake: marked land pays. Amber Saints anchor the line; the dead rise from the Wake-Line | Candlemass heals an army every turn: the one Candlewake that outlasts you | raiders (the land itself fights back with risers) | the Marcher Crown's sieges; the Great Raid | Procession (more risers), Lamp (harbours forward) |
| **the Snuffed Road** | the Red Wake | Draw the Warmth in every fight; Kindle lifts the army about to attack | Flame 4 and the Swelling: you must fight every turn, and each win is bigger | Bonfire Night: every army a flame hotter for three turns, timed for the last push | anyone who gives battle: the Blood Clans, the Moot Clans | anyone who refuses it and waits behind walls while you cool | Lamp (harbours so the flame survives the gaps), Procession |
| **the Procession Road** | the Long Procession | Deep Wake raises a Wickwarden every 3 turns | Lamplighter armies raise the dead after real battles; land reaching the Wake-Line raises one | Candlebeasts poured on the Wake-Line; a destroyed army half-returns at the capital | wars of attrition; the Moot Clans, the Dawn Crown | armies that kill fast and bury (with the harvest lane's burial); cavalry strikes on the capital | Kept (Wake sooner), Snuffed (the Swelling) |
| **the Lamp Road** | the Lamplit | Captured land is a harbour for two turns: you advance without cooling | The Lit Way: armies move harbour to harbour, two provinces a turn | Every province by a fort is a harbour; on your own land a flame never falls | defenders in depth: you arrive hot | a rival who takes your forts: the chain breaks link by link | Snuffed (keeps flame 4 alive), Kept |

A player can name the road by turn 10 because the Oath lands on turn 10 and the Opening before it is already a different verb
on each road.

## Hooks for tonight's other systems

Research is where each of these grows. "Hook" steps in the tables are the ones marked *(grows another lane's system)*.

- **Healing** (harvest lane: the base falls to about a tenth a turn in an own fort). The mending step in each Common Lore is the
  first raise, and it differs by faction (rest, win, harbour). Further healing is on roads: Hospitallers, Hallowed Land, the
  Forges, Candlemass. The deep tree's healing steps read one function, `DeepResearch.heal_share(state, faction, where)`, which the
  harvest lane's base rate can sit under.
- **Hired commanders and command size** (`claude/ascendant-commanders-1222`): the price rises after two living commanders. The
  command step raises that to three and lets the cheap kind be hired at any recruiting place. The Road of Writs and the Moot Road
  end in "never dearer" and +2 army size; the Lamp Road gives every Candlewake commander the Wick-Trimmer's trait.
- **Caster commanders and rulers** (caster lane; its page was asked for and had not arrived when this was written). The fit
  proposed: a caster casts only the spells of roads its realm has walked; the school's mastery comes with the road's Height;
  a caster's own skill line is the Warhammer lesson (three short lines, too few points to finish). "A caster studies" above is
  the caster-side source of research. If the caster lane's page says otherwise, this section changes first.
- **Province levies** (`claude/ascendant-provdef-1222`): Watch Rolls (grows to 3, cap 5, raise for 3 gold) and March Law (captured
  land starts with a Watch of 2). The Clans and the Candlewake get no levy step: their land is held by moving armies and by the Wake.
- **Neutrals and prize provinces** (maps lane, asked): lore sites yield 3 research a turn; record-keeping Free Holds give a find
  of 10; a lore site's first taker picks one boon of three. Needs one field on a province (`"lore": 3`) and one on a Hold.
- **Upkeep** (harvest lane, asked): the supply step of each Common Lore, each with a different free case (in forts, abroad,
  the risen). Until upkeep is merged the Crown's step also gives +1 recruit a fort so it is never empty.
- **The research queue and the announcements** (merged): a queue may hold steps of any road; an Oath in the queue is sworn when
  its turn comes; a step that would open a second road shows Breadth in the queue's forecast. Every step is a "minor" panel,
  an Oath, a Becoming and a Height "major".

## The screen

Twice the nodes must not be twice the text. The announce lane is putting art on the cards and cutting words; this layout assumes
that. See the three pictures for the shape.

- **Paths shown as paths.** Four horizontal bands, one a road, in the road's colour, steps left to right; the Common Lore is a
  short strip above. No scrolling at 1280 wide: a card is its art, its name and its price.
- **One line of words a card, at most six words** ("Teaches Sunlance", "Knights cost 4 less", "Palisades in one turn").
  Everything else is on hover and in the Codex, as the rules already require.
- **"You are here."** One line above the bands, always: before the Oath, "Unsworn. Furthest along: the Forge Road (2 of 3 steps
  to its Oath)"; after it, "You are the Iron Crown. Next: Living Iron, turn 16."
- **After the Oath the closed nine fold away** to one grey line under their bands ("Closed by your Oath: 3 steps"), so the
  screen gets emptier as the game goes on.
- **Breadth is shown where it is paid:** an Opening that would open a second road carries a small "+10 to all" mark.
- **A rival's road is public once sworn** and shows on its plate: "the Raiding Clans".
- **The Magic tab** stops being a shop. It becomes the spellbook: what you know, who can cast it, and for a spell you do not
  know, which road teaches it.

## The computer

- **Picking.** At the start each computer seat scores its faction's four roads and draws one with those scores as weights, from
  its own seeded stream (as `AIPaths.choose_branch` does today, so saves and replays agree). The score is 1, plus: its build
  preset's lean (each preset names a road it likes and one it dislikes); its land (hills for the Forge, plains for Writs, forests
  for the Grove, rival forts near for Marches); and its nearest rival (a raider next door raises Marches and lowers Writs).
- **Not all the same.** In a game with two computers of one faction the second draws with the first's road removed. Across games
  the weights keep any road between 10% and 45% for each faction; the bench reports how many distinct roads were taken.
- **Committing.** The plan is: Opening, one Work, Oath, Becoming, with one Common Lore step before the Oath and the rest after
  the Becoming; then the second Work and the Height; then a paired road's Opening and Works. It never opens a third road before
  its Height. It re-plans only if its capital falls.
- **Needs before plan.** Two interrupts: armies more than a third wounded for three turns puts the mending step next; a rival
  army inside its land with no Watch puts the watch step next.
- **Never passive.** No road's plan tells the computer to wait: the Marcher and Chartered Crowns still march by the same
  land-play rules as today, and the Candlewake's Lamp Road changes where it may rest, not whether it attacks.

## What is cut or changed from today's tree, and why

| today | in the deep tree | why |
|---|---|---|
| one fork, two Oaths | four roads, four Oaths, one sworn | a fork of two was a coin toss; four roads are identities |
| 14 nodes at 10-30 (path) and 10-55 (spells); a winner holds 81-100% | 28 at 20-90; a 40-turn winner holds half | the ask |
| the arcana: eight separate spell purchases in their own tab | spells are taught by road steps; mastery comes with the Height | spells as a find; one tree, not two checklists |
| both schools open to everyone; only the greater working needed its Oath | a school belongs to its road; the other school's first spell and ritual stay reachable through that road's Opening and Works, at Breadth | "I am the Dawn Crown" should mean something about magic |
| Sanctum Ward a tier II ritual | part of the Forge Road's Height with Bastion | the Forge Road is steel first and law last |
| the Oath needs any two ordinary nodes | the Oath needs its own road's Opening and one Work | you swear to something you have started |
| Blood Levy is the Oath of Blood's rule | the Blood Road's Opening; the Oath brings Red Tithe | pay the Clans early (the Crown-wins-when-slower finding) |
| Market Charters a free first pick for every Crown | the Opening of the Road of Writs | the Crown's early gold now costs a road |
| Drillyard, Boar Hide, Thicker Tallow: everyone's first pick | Works, behind an Opening that is a verb | a +3 should not be the first thing every game |
| research 5 + 1 a province | 5 + 1 for two provinces + sites, finds, the faction's own source, court | research as something you go and get |
| research sold for gold when the tree is done | cannot happen in a normal game | nobody finishes |
| the computer: a script per build, a coin for the fork | a weighted draw of four, from build, land and rival | variety, and a reason it can say |

Unchanged: one pool, one project at a time, at most one step done a turn, the queue, the lock-in preview, the two
transformations of each faction and everything they give, the spells themselves, every number of every existing node.

## Risks I know about

- **The Clans.** Later Becomings hurt them in every bench so far. The answers here are structural (early pay on every Clans
  Opening, Trophies) and unmeasured until the Clans' tree is built. If they are still under 25%, the first lever is their
  prices (a Clans row in the pace table), not their rules.
- **The two "stay as you are" roads may simply be worse** than a transformation with its new unit. Their Becomings are meant to
  be as large; the bench's road-by-road win shares will say.
- **Trophies snowball,** and the Candlewake's Deep Wake source rewards holding. Both are capped or slow, and both can be cut by
  the enemy; watch them.
- **Sixty new rule texts.** Every step needs its Codex entry and preview. The build does this a faction at a time.

## Sources

- Age of Wonders 4: [Paradox dev diary 21, the Watcher update: research and tome costs](https://www.paradoxinteractive.com/games/age-of-wonders-4/news/age-of-wonders-4-dev-diary-21); [GameSkinny, how tomes and research work](https://www.gameskinny.com/tips/age-of-wonders-4-how-magic-tomes-and-research-work/).
- Total War: Warhammer: [Total War blog, developing technology](https://totalwar.com/?p=1080); [Gamepressure, Khorne technologies](https://www.gamepressure.com/total-war-warhammer-3/total-war-warhammer-3-khorne-technologies-and-buildings-which-on/zbf7e9) and [Kislev technologies](https://www.gamepressure.com/total-war-warhammer-3/total-war-warhammer-3-kislev-technologies-and-buildings-what-to-/z2f6bd).
- Stellaris: [dev diary 55, unity and traditions](https://forum.paradoxplaza.com/forum/threads/stellaris-dev-diary-55-unity-and-traditions.988693/post-22208612).
- The rest is from my own knowledge of the games and was not checked online.

## The full node lists

Printed by `python3 tools/design/techtree_1222.py tables`. Prices are Standard's. *(new rule)*: a small rule the game does not
have yet. *(grows another lane's system)*: needs healing, upkeep, commanders or levies from tonight's other lanes.

### Aurel Crown: the Sunstone Path (28 nodes, 1160 research at list price)

Their own source of research: **Scriptoria: every keep and citadel you hold yields 1 research.**

| node | step | cost | what it does | road | closed by |
|---|---|---|---|---|---|
| **Field Surgeons** | Common Lore (mending) | 20 | Your wounded heal a quarter of their hit points each turn in a fort of yours (a tenth without this), and a tenth anywhere else on your own land. *(new rule)* | none: open to every road | nothing |
| **Quartermasters** | Common Lore (supply) | 20 | Troops standing in your forts cost no upkeep, and every fort takes 1 more recruit a turn. *(grows another lane's system)* | none: open to every road | nothing |
| **Captains' Commissions** | Common Lore (command) | 20 | Three commanders before the price rises (two without this), and a Banneret can be hired at a palisade. *(grows another lane's system)* | none: open to every road | nothing |
| **Beacon Towers** | Common Lore (watch) | 20 | Under fog of war, every province you own sees two provinces out (one without this). *(new rule)* | none: open to every road | nothing |
| **Dawn Chapels** | Opening (I) | 20 | Teaches Sunlance. Sunstone Adepts can be recruited. | the Dawn Road (the Dawn Crown) | nothing |
| **The Dawn Office** | Work (II) | 35 | Teaches the ritual Dawn Blessing: one army heals every turn while it lasts. | the Dawn Road (the Dawn Crown) | nothing |
| **Hospitallers** | Work (II) | 35 | An army of yours that fought no battle this turn heals a tenth of its hit points wherever it stands, on enemy land too. *(new rule)* | the Dawn Road (the Dawn Crown) | nothing |
| **Oath of the Dawn** | Oath | 30 | Swears the Dawn Road. Tithe of Light: your capital earns 1 gold for every province you own. | the Dawn Road (the Dawn Crown) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Forge Road, the Road of Writs, the Road of Marches |
| **Celestial Host** | Becoming | 60 | Your people change: Spearmen become Sunspears, Seraphs join the roster, and your wounded heal 3 hit points a turn on your land (Hallowed Land). | the Dawn Road (the Dawn Crown) | swearing any other Oath |
| **The Noon Choir** | Height (III) | 90 | Teaches the greater working Sunburst, and every caster of yours gains Sun Mastery. | the Dawn Road (the Dawn Crown) | swearing any other Oath |
| **Remount Stables** | Opening (I) | 20 | Knights cost 4 gold less. | the Forge Road (the Iron Crown) | nothing |
| **Wardens of Law** | Work (II) | 35 | Teaches Shield of Law. Sunstone Adepts can be recruited. | the Forge Road (the Iron Crown) | nothing |
| **Siege Foundry** | Work (II) | 35 | Siege Rams cost 8 gold (18 without this). *(new rule)* | the Forge Road (the Iron Crown) | nothing |
| **Oath of the Forge** | Oath | 30 | Swears the Forge Road. Deep Mines: every hills province you own earns 4 more gold. | the Forge Road (the Iron Crown) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Dawn Road, the Road of Writs, the Road of Marches |
| **Living Iron** | Becoming | 60 | Your people change: Knights become Iron Knights, the Iron Colossus joins the roster, and your wounded in your forts heal to full each turn (the Forges). | the Forge Road (the Iron Crown) | swearing any other Oath |
| **The Iron Law** | Height (III) | 90 | Teaches the ritual Sanctum Ward and the greater working Bastion, and every caster of yours gains Law Mastery. | the Forge Road (the Iron Crown) | swearing any other Oath |
| **Market Charters** | Opening (I) | 20 | Every plains province you own earns 2 more gold. | the Road of Writs (the Chartered Crown) | nothing |
| **King's Highways** | Work (II) | 35 | Your armies can move two provinces in a turn inside your own land, as with the mandate King's Roads. Free if your ruler already holds it. | the Road of Writs (the Chartered Crown) | nothing |
| **Watch Rolls** | Work (II) | 35 | Every fort of yours earns 3 more gold (tolls), and the Watch in your provinces grows to 3 by itself (2 without this). *(grows another lane's system)* | the Road of Writs (the Chartered Crown) | nothing |
| **Oath of the Writ** | Oath | 30 | Swears the Road of Writs. The King's Peace: every province you own with no enemy army next to it earns 2 more gold. *(new rule)* | the Road of Writs (the Chartered Crown) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Dawn Road, the Forge Road, the Road of Marches |
| **The Great Charter** | Becoming | 60 | Your people stay as they are, and your ruler gains 3 kept power (never above 10): strength for the ruler in person, or a mandate by sacrifice. *(new rule)* | the Road of Writs (the Chartered Crown) | swearing any other Oath |
| **Lords Lieutenant** | Height (III) | 90 | Commanders never get dearer however many you keep, and each one's army may hold 2 more units. *(grows another lane's system)* | the Road of Writs (the Chartered Crown) | swearing any other Oath |
| **March Wardens** | Opening (I) | 20 | A palisade costs 10 gold (30 without this). *(new rule)* | the Road of Marches (the Marcher Crown) | nothing |
| **Drillyard** | Work (II) | 35 | Spearmen +3 maximum hit points. | the Road of Marches (the Marcher Crown) | nothing |
| **Arbalests** | Work (II) | 35 | Crossbowmen +2 attack. | the Road of Marches (the Marcher Crown) | nothing |
| **Oath of the March** | Oath | 30 | Swears the Road of Marches. March Law: a fort you capture takes recruits the turn after (3 turns without this), and land you capture starts with a Watch of 2. *(new rule)* | the Road of Marches (the Marcher Crown) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Dawn Road, the Forge Road, the Road of Writs |
| **The Ring of Keeps** | Becoming | 60 | Your people stay as they are. A palisade of yours takes recruits as a keep does, and a keep as a citadel does. *(new rule)* | the Road of Marches (the Marcher Crown) | swearing any other Oath |
| **The King's Own** | Height (III) | 90 | Your fighters hit 70% of the time at base instead of 60%, as with the mandate Drilled Ranks. Free if your ruler already holds it. | the Road of Marches (the Marcher Crown) | swearing any other Oath |

### Thornmane Clans: the Old Ways (28 nodes, 1160 research at list price)

Their own source of research: **Trophies: 1 research for every enemy fighter slain in a battle you win (at most 5 a battle), and 10 for a fort you take.**

| node | step | cost | what it does | road | closed by |
|---|---|---|---|---|---|
| **Lick Wounds** | Common Lore (mending) | 20 | After a battle you win, every fighter of yours still standing heals a fifth of its hit points. *(new rule)* | none: open to every road | nothing |
| **Living off the Land** | Common Lore (supply) | 20 | Your armies standing on land that is not yours cost no upkeep. *(grows another lane's system)* | none: open to every road | nothing |
| **Many Chiefs** | Common Lore (command) | 20 | Three commanders before the price rises (two without this), and a Fang-Sworn can be hired wherever you can recruit. *(grows another lane's system)* | none: open to every road | nothing |
| **Crows and Runners** | Common Lore (watch) | 20 | Your armies see two provinces out, and you see the size of every army next to your land. *(new rule)* | none: open to every road | nothing |
| **Forest Stride** | Opening (I) | 20 | Your armies can move two provinces in a turn through a forest you own into another forest. | the Grove Road (the Thorn Clans) | nothing |
| **Snare-Singers** | Work (II) | 35 | Teaches Briar Snare. Thornmane Shamans can be recruited. | the Grove Road (the Thorn Clans) | nothing |
| **The Pack Calls** | Work (II) | 35 | Teaches the ritual Call the Pack: Thornwolves join an army of yours. | the Grove Road (the Thorn Clans) | nothing |
| **Oath of the Grove** | Oath | 30 | Swears the Grove Road. Bounty of the Wild: every forest province you own earns 2 more gold. | the Grove Road (the Thorn Clans) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Blood Road, the Raid Road, the Moot Road |
| **Thorn Wild** | Becoming | 60 | Your people change: Fangthrowers become Thornthrowers, Briarwardens join the roster, and one province you own turns to forest each turn (the Wild Spreads). | the Grove Road (the Thorn Clans) | swearing any other Oath |
| **The Greenwrath Wakes** | Height (III) | 90 | Teaches the greater working Wake the Greenwrath, and every caster of yours gains Wild Mastery. | the Grove Road (the Thorn Clans) | swearing any other Oath |
| **Blood Levy** | Opening (I) | 20 | Your regular recruits cost a fifth less and arrive missing a fifth of their hit points. | the Blood Road (the Blood Clans) | nothing |
| **Blood-Letters** | Work (II) | 35 | Teaches Bloodbolt. Thornmane Shamans can be recruited. | the Blood Road (the Blood Clans) | nothing |
| **The Rot-Gift** | Work (II) | 35 | Teaches the ritual Bloodrot: a curse that bites an enemy army every turn. | the Blood Road (the Blood Clans) | nothing |
| **Oath of Blood** | Oath | 30 | Swears the Blood Road. Red Tithe: when you win a battle you take 2 gold for every enemy fighter slain. *(new rule)* | the Blood Road (the Blood Clans) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Grove Road, the Raid Road, the Moot Road |
| **Blood Pact** | Becoming | 60 | Your people change: Tuskers become Bloodtuskers, Bloodsworn join the roster, and invaders of your land have 1 less morale (Dread Lands). | the Blood Road (the Blood Clans) | swearing any other Oath |
| **The Moon Turns Red** | Height (III) | 90 | Teaches the greater working Blood Moon, and every caster of yours gains Blood Mastery. | the Blood Road (the Blood Clans) | swearing any other Oath |
| **Raiding Parties** | Opening (I) | 20 | When your armies capture a province, you take gold equal to twice its income, once. | the Raid Road (the Raiding Clans) | nothing |
| **Bone Fangs** | Work (II) | 35 | Fangthrowers +2 attack. | the Raid Road (the Raiding Clans) | nothing |
| **Trophy Poles** | Work (II) | 35 | Trophies count double: 2 research for every enemy fighter slain in a battle you win (at most 10 a battle), 20 for a fort. *(new rule)* | the Raid Road (the Raiding Clans) | nothing |
| **Oath of the Raid** | Oath | 30 | Swears the Raid Road. Plunder Rights: Raiding Parties pays every time you take a province, not once, and a rival's fort pays 20 gold more. *(new rule)* | the Raid Road (the Raiding Clans) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Grove Road, the Blood Road, the Moot Road |
| **The Great Raid** | Becoming | 60 | Your people stay as they are. Your armies can move two provinces in a turn through land you own into land you do not: a strike two deep. *(new rule)* | the Raid Road (the Raiding Clans) | swearing any other Oath |
| **Horn of the Hundred Clans** | Height (III) | 90 | Each time you take a rival's fort, a warband of two Tuskers and a Fangthrower joins you there. *(new rule)* | the Raid Road (the Raiding Clans) | swearing any other Oath |
| **War Lodges** | Opening (I) | 20 | Every province you have held for 3 turns takes 1 recruit a turn with no fort. *(new rule)* | the Moot Road (the Moot Clans) | nothing |
| **Boar Hide** | Work (II) | 35 | Tuskers +3 maximum hit points. | the Moot Road (the Moot Clans) | nothing |
| **The Gathering** | Work (II) | 35 | A commander you hire brings two Tuskers with it. *(new rule)* | the Moot Road (the Moot Clans) | nothing |
| **Oath of the Moot** | Oath | 30 | Swears the Moot Road. Hearth-Right: every province you own earns 1 more gold. | the Moot Road (the Moot Clans) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Grove Road, the Blood Road, the Raid Road |
| **The High Moot** | Becoming | 60 | Your people stay as they are. Every commander of yours can recruit 1 regular unit a turn where it stands, as the Ninth Fang does. *(new rule)* | the Moot Road (the Moot Clans) | swearing any other Oath |
| **The Hundred Banners** | Height (III) | 90 | Commanders cost half and never get dearer, and each one's army may hold 2 more units. *(grows another lane's system)* | the Moot Road (the Moot Clans) | swearing any other Oath |

### Candlewake: the Pouring (28 nodes, 1160 research at list price)

Their own source of research: **The Dead Remember: every province of yours in Deep Wake yields 1 more research.**

| node | step | cost | what it does | road | closed by |
|---|---|---|---|---|---|
| **Re-pouring** | Common Lore (mending) | 20 | In a harbour, each wounded regular unit of yours heals a fifth of its hit points a turn. Nowhere else: wax does not knit. *(new rule)* | none: open to every road | nothing |
| **Corpse-Candles** | Common Lore (supply) | 20 | The risen (the dead raised by Harvest, the Wake and Raise the Snuffed) cost no upkeep. *(grows another lane's system)* | none: open to every road | nothing |
| **Pallbearers** | Common Lore (command) | 20 | Three commanders before the price rises (two without this), and a Pallbearer can be hired wherever you can recruit. *(grows another lane's system)* | none: open to every road | nothing |
| **Window-Lights** | Common Lore (watch) | 20 | You see into every province next to land of yours on the Wake-Line or in Deep Wake. *(new rule)* | none: open to every road | nothing |
| **Sitting Up Early** | Opening (I) | 20 | The Wake-Line comes 1 turn sooner. | the Kept Road (the Golden Wake) | nothing |
| **The Sealing** | Work (II) | 35 | Teaches Wax Skin. Chandler's Apprentices can be recruited. | the Kept Road (the Golden Wake) | nothing |
| **The Calling-Up** | Work (II) | 35 | Teaches the ritual Raise the Snuffed: wax dead fight for you a few turns. | the Kept Road (the Golden Wake) | nothing |
| **Oath of the Kept** | Oath | 30 | Swears the Kept Road. Meadow Wake: your Wake pays 1 gold where it cost 1, and the Wake-Line comes 1 turn sooner. | the Kept Road (the Golden Wake) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Snuffed Road, the Procession Road, the Lamp Road |
| **Golden Wake** | Becoming | 60 | Your people change: Wickwardens become Combwardens, Amber Saints join the roster, and the dead rise from the Wake-Line too (the Long Sleep). | the Kept Road (the Golden Wake) | swearing any other Oath |
| **Candlemass** | Height (III) | 90 | Teaches the greater working Candlemass, and every caster of yours gains Wax Mastery. | the Kept Road (the Golden Wake) | swearing any other Oath |
| **The Drawing** | Opening (I) | 20 | Teaches Draw the Warmth. Chandler's Apprentices can be recruited. | the Snuffed Road (the Red Wake) | nothing |
| **Hungry Gleaners** | Work (II) | 35 | Gleaners +2 attack. | the Snuffed Road (the Red Wake) | nothing |
| **The Kindling Rite** | Work (II) | 35 | Teaches the ritual Kindle: one army gains 1 flame at once. | the Snuffed Road (the Red Wake) | nothing |
| **Oath of the Snuffed** | Oath | 30 | Swears the Snuffed Road. Pyre Roads: a win in your own Wake gives +2 flame instead of +1. | the Snuffed Road (the Red Wake) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Kept Road, the Procession Road, the Lamp Road |
| **Red Wake** | Becoming | 60 | Your people change: Gleaners become Red Gleaners, Pyre-Walkers join the roster, your flame burns to 4, and every Harvest raises one more (the Swelling). | the Snuffed Road (the Red Wake) | swearing any other Oath |
| **Bonfire Night** | Height (III) | 90 | Teaches the greater working Bonfire Night, and every caster of yours gains Wick Mastery. | the Snuffed Road (the Red Wake) | swearing any other Oath |
| **Lych-Ways** | Opening (I) | 20 | In Deep Wake the dead rise every 3 turns (every 5 without this). *(new rule)* | the Procession Road (the Long Procession) | nothing |
| **Thicker Tallow** | Work (II) | 35 | Wickwardens +3 maximum hit points. | the Procession Road (the Long Procession) | nothing |
| **Grave-Gleaning** | Work (II) | 35 | An army led by a Lamplighter raises 1 Wickwarden when it wins a battle against a rival's army of four or more, once a turn. Never from a Free Hold. *(new rule)* | the Procession Road (the Long Procession) | nothing |
| **Oath of the Procession** | Oath | 30 | Swears the Procession Road. Death-Duty: when a province of yours reaches the Wake-Line, a Wickwarden rises there, once. *(new rule)* | the Procession Road (the Long Procession) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Kept Road, the Snuffed Road, the Lamp Road |
| **The Long Procession** | Becoming | 60 | Your people stay as they are. Candlebeasts can be poured on the Wake-Line too, not only in Deep Wake. *(new rule)* | the Procession Road (the Long Procession) | swearing any other Oath |
| **Nothing Wasted** | Height (III) | 90 | When an army of yours is destroyed, half its Wickwardens rise at your capital two turns later. *(new rule)* | the Procession Road (the Long Procession) | swearing any other Oath |
| **Lamp-Posts** | Opening (I) | 20 | A province you capture is a harbour for your armies for the 2 turns after you take it. *(new rule)* | the Lamp Road (the Lamplit) | nothing |
| **Brighter Flare** | Work (II) | 35 | A Hundred-Wick's Flare deals 1 more damage to each enemy it burns. | the Lamp Road (the Lamplit) | nothing |
| **Wick-Trimmers** | Work (II) | 35 | An army led by any commander of yours never falls below flame 1, so it never gutters. *(grows another lane's system)* | the Lamp Road (the Lamplit) | nothing |
| **Oath of the Lamp** | Oath | 30 | Swears the Lamp Road. The Lit Way: your armies can move two provinces in a turn from one harbour of yours to another. *(new rule)* | the Lamp Road (the Lamplit) | swearing any other Oath; swearing it closes the Oath, Becoming and Height of the Kept Road, the Snuffed Road, the Procession Road |
| **The Beacon Chain** | Becoming | 60 | Your people stay as they are. Every province next to a fort of yours is a harbour. *(new rule)* | the Lamp Road (the Lamplit) | swearing any other Oath |
| **The Noon That Never Ended** | Height (III) | 90 | On your own land your flames never fall. *(new rule)* | the Lamp Road (the Lamplit) | swearing any other Oath |

