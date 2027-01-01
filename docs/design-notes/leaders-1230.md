# Leaders and mandates: what we have, what others do, three designs

**How to read the tags**
- [repo] = read in the code or docs of this repository; file and line given.
- [sourced] = from an outside page. **Limit: I could not open any outside page.** All ten page fetches were refused by this session's network settings. Every outside fact below comes from the search tool's excerpts and summaries of the linked page. Check the page before quoting it in public.
- [idea] = mine. Numbers in ideas are first guesses. Nothing was run or benched.

## The short version

1. Today every leader draws from almost the same shop. Of the 8 mandates on a faction's list, 6 are shared by all three factions, and both leaders of a faction see the same list. [repo]
2. Two leaders of one faction differ in stats, front or second rank, one ability, their magic, and how they come back from death. No mandate belongs to a leader. [repo]
3. The strongest evidence that the leader matters too little: in games of three, Half-Death put in Mother Tallow's build won as often as she did. The money mandates won the games, not her. [repo]
4. My pick is the hybrid. Named leaders, each with one signature rule and two mandates only they can buy. "Raise your own" comes later, made from the same parts. The 10-power choice stays.

---

## Part 1. What the game has now [repo]

### The pool of 10
- Every ruler has 10 power (`data/rulers.gd:29`). Mandates are bought from it before turn 1. What is left is "kept".
- Kept power raises the ruler's hit points, attack and defense, and the rank of his ability. Rank 1 is at 0-2 kept, 2 at 3-5, 3 at 6-8, 4 at 9-10 (`rules/ruler_rules.gd`, `ability_rank`; `data/rulers.gd:32-34`).
- Mandates last for good, even when the ruler dies (`design/M2_RULER.md` §2.1).
- In play, a living ruler can sacrifice kept power for a mandate at its price +1, once a turn (`data/mandates.gd:23`; `sacrifice_check`, `rules/ruler_rules.gd:1423`).

### Rulers: two per faction, six in all (`data/rulers.gd:36-146`, abilities `:150-191`)

| faction | ruler | kind | rank | ability | casts (`data/magic.gd:191`, `:305`) |
|---|---|---|---|---|---|
| Aurel Crown | King Corvane | mortal | front | Royal Court: his province earns +2/3/4/5 gold | nothing |
| | the Ever-Regent | undying | second | Mending Light: heals 3/6/9/12 where he stands | Sun and Law; Sunlance in battle from turn 1 |
| Thornmane Clans | the Great Thornmane | god | front | Dread: -1 enemy morale (every rank the same) | Wild rituals |
| | the Ninth Fang | mortal | front | Warband Muster: recruit 1/2/3/4 units in the field | Blood rituals |
| Candlewake | Half-Death | god | front | Harvest: 1/1/2/2 Wickwardens rise after a win | Wick; Draw the Warmth from turn 1 |
| | Mother Tallow | mortal | second | Vigil: armies with her burn at flame 1/1/2/2 or more | Wax rituals |

### Mandates (`data/mandates.gd`)

| mandate | cost | who | effect |
|---|---|---|---|
| Iron Discipline | 3 | all | your side never routs while a commander stands |
| Drilled Ranks | 2 | all | base hit chance 70%, not 60% |
| Veteran Levies | 3 | all | units +2 hit points |
| Heavy Tithes | 4 | all | each province +2 gold a turn |
| Muster Grounds | 4 | all | recruits a fifth cheaper |
| Sworn Vassals | 4 | all | one neutral province next to you joins each turn |
| Royal Armories | 3 | Crown | units +1 attack |
| King's Roads | 2 | Crown | move two provinces inside your land |
| Blood Frenzy | 3 | Clans | wounded fighters +2 attack |
| Feast of Victory | 3 | Clans | winners heal to full |
| Kindling | 3 | Candlewake | new armies start at flame 2, not 1 |
| Tallow Levy | 3 | Candlewake | Wickwardens cost 5, not 8 |

- **6 shared, 2 per faction.** Also:
  - Tithe of Blood (3, Clans, games with magic, not with Feast of Victory; `:131`).
  - Four that a transformation opens, bought only by sacrifice, 3 each: Hymn of Dawn and Forge Tithe (Crown), Deep Roots and Red Harvest (Clans) (`:99`). The Candlewake has none.
- **Size of the choice** (my count from the costs): 86 legal sets for the Crown; 80 for the Clans (106 with magic); 80 for the Candlewake. Times two rulers. Three mandates is the usual most.

### Presets (`data/build_presets.gd:33-61`)

| faction | keep all | spend all | balanced |
|---|---|---|---|
| Crown | Warrior King: Corvane, none, keeps 10 | Iron Crown: Corvane, Royal Armories + Heavy Tithes + Veteran Levies, 0 | Regent's Court: Regent, Heavy Tithes + King's Roads, 4 |
| Clans | Beast-God Unbound: Thornmane, none, 10 | Clan Moot: Fang, Iron Discipline + Blood Frenzy + Sworn Vassals, 0 | Blood of the Fang: Fang, Iron Discipline + Drilled Ranks, 5 |
| Candlewake | the Long Procession: Half-Death, none, 10 | Ninth Chandler's Vigil: Tallow, Kindling + Tallow Levy + Heavy Tithes, 0 | Harvest Moot: Half-Death, Kindling + Iron Discipline, 4 |

- The computer rolls one of the three at random (`ai/ai_player.gd:557`). Its path and magic plans are looked up by preset id (`ai/ai_paths.gd:86-206`), so a new preset needs a plan too.

### Death
- Mortal: an heir in 2 turns with half the kept power. Undying: back in 4 turns, same power. God: back in 1 turn with 3 less, for good (`data/rulers.gd:51, 68, 85`).
- Until then: no ability, no morale from him, no sacrifice (`rules/ruler_rules.gd:372`). Mandates stay. The heir waits if you do not hold the capital.
- **A hole:** the presets file says a 0-kept ruler "costs nothing to lose, since mandates outlive it" (`data/build_presets.gd:11-13`). A spend-all player has little reason to care about his leader.

### Links to research and hired commanders
- **Research: Short** (the default; `ui/new_game_screen.gd:1565-1569`): a transformation opens one mandate and closes one to later purchase (`data/paths.gd:87-226`).
- **Research: Deep** (a setup choice):
  - Nine steps give a mandate's rule by research. Crown: King's Roads, Drilled Ranks. Clans: Feast of Victory, Muster Grounds, Iron Discipline, Red Harvest. Candlewake: Tallow Levy, Kindling, and King's Roads, which is a Crown-only mandate (`data/deep_paths.gd`, the `"mandate"` effects).
  - So in Deep games **both Candlewake-only mandates, and one each for the others, can be had from the tree.** That thins what a leader brings.
  - The Great Charter gives the ruler 3 kept power (`:161`). Holding court in the capital gives 2 research a turn (`:71`).
- **Two tracks** (a setup choice): the design note lets a ruler sacrifice 1 power for 5 of the deed currency (`docs/design-notes/tech-trees-1222.md:93-97`). I did not check that this part is built.
- **Hired commanders:** the ruler leads the first army without a commander where he stands, and commands 10 units; hired ones command 3 to 8 (`data/officers.gd:29-38`; `rules/officer_rules.gd:371`). No ruler changes hiring. All rulers are the same here.

### What test players and the benches said
These players were test agents, and the win rates are computer against computer.
- **Sworn Vassals is too strong for players.** "Every player who took it says it is too strong." Sides with it had 9.3 provinces at turn 7, against 4.9 without; they won 6 of 8 decided games, against 5 of 16. Twelve games only (`docs/cloud-run-1223-players.md:42-54`).
- **The computer benches disagree.** Added to the Clans' two weak builds, Sworn Vassals did nothing (9 to 10 of 39; 7 to 6 of 44). Heavy Tithes did a lot (9 to 12; 7 to 14) (`docs/cloud-run-1222-landwin.md`, "What works: money, not land"). So test leader rules with people as well as benches.
- **Builds matter more than play for the Clans:** Clan Moot 41%, Blood of the Fang 23%, Beast-God 16% in games of three (same file, `:142`).
- **Mother Tallow's preset "wins because it is rich, not because of her"** (`docs/cloud-run-1222-harvest.md:139`).
- **"Mandate" is not understood:** "I had no idea what a mandate is, nor where to look; ignored it" (`docs/cloud-run-1223-players.md:73`).

### Plainly: how much really differs?
- **Between factions: a lot, but not because of rulers.** Units, traits, magic, paths and the Candlewake's flame carry it. In the leader system only 2 of 8 mandates and the ruler cards differ.
- **Between two rulers of one faction: some, mostly in battle.** The nation he runs is bought from the same shop at the same prices.
- **Best leader rules today:** Warband Muster, Harvest and the Regent's Sunlance. They change what you do. **Weakest:** Royal Court (+2 to +5 gold in one province) and Dread (-1 morale; keeping power never improves it).

---

## Part 2. How others handle it

### Dominions 5 and 6: build a god
- [sourced] You get 450 design points and buy a chassis, magic paths and dominion. A dormant god gives +150 points; an imprisoned one gives +350. ([Illwiki, pretenders](https://illwiki.com/dom5/dom6/pretenders))
- [sourced] The same page warns new players off Titans: making one worth its price is complicated.
- [sourced] An advanced Dominions 5 guide is named for the "Imprisoned Rainbow Meta": give up your god for dozens of turns, take great scales and a broad bless. It also says this is not the best or only option. ([Illwiki guide](https://illwiki.com/dom5/owl-guide-imprisoned-rainbow-meta))
- [sourced] Players keep an outside pretender calculator; the [Steam guide index](https://steamcommunity.com/app/2511500/discussions/0/4343229540500787706) points to it.
- **Works:** the god feels like yours, and giving up presence for a stronger nation is a real trade. **Fails:** much of the answer is worked out before turn 1, outside the game. Our brief promises "you never need a wiki" (`design/GAME_BRIEF.md:7`).
- [idea] We already have the best part of it: kept or spent *is* awake or imprisoned, on one bar.

### Total War: Warhammer: named lords
- [sourced] Creative Assembly splits a lord's identity into faction mechanics and lord mechanics, and says Warhammer III's launch lords sit between II's launch lords and later DLC lords in complexity. ([Playing as Kairos](https://totalwar.com/?p=15976); the search did not say clearly which CA page holds the second half)
- [sourced] It has had to go back. Update 2.0.0 improved the personal mechanics of "older Legendary Lords (such as Volkmar the Grim)". ([Update 2.0.0](https://www.totalwar.com/?p=18494))
- [sourced] The Empire rework made the Elector Counts Karl Franz's own mechanic. ([SI on Thrones of Decay](https://videogames.si.com/news/total-war-warhammer-3-thrones-of-decay-empire-rework))
- [sourced] Lords who shared a faction got their own. ([Dedicated Factions](https://totalwar.com/?p=17783))
- [sourced] The samey complaint I could find is about skill trees: a [Steam thread](https://steamcommunity.com/app/1142710/discussions/0/4762081607648375721) says every lord and hero follows the same formula, boring but simple. One thread, not a survey.
- **Works:** you remember the lord because one rule is his. **Fails:** a shared template wears that away, and early lords age badly once later ones get better toys. It is never finished: the roster passed [100 lords](https://news.xbox.com/en-us/2024/12/10/from-tabletop-to-desktop-how-total-war-warhammer-created-100-legendary-lords/).

### Age of Wonders 4: build everything
- [sourced] Form, culture, traits and a starting tome define your people. ([Dev diaries 1 and 5](https://www.paradoxinteractive.com/games/age-of-wonders-4/news/age-of-wonders-4-dev-diary-5))
- [sourced] **The most useful find.** Triumph first gave each form its own hand-picked list of traits. Each form needed about the same number, which forced arbitrary choices, and traits of unequal strength were priced the same. They moved to points: 5 to spend, traits cost 1 to 3. ([Dev Diary 25](https://admin-forum.paradoxplaza.com/forum/developer-diary/dev-diary-25-form-traits-item-forge.1607641))
- [sourced] The complaint: factions are "a blank slate"; a reply puts it down to everything having to fit with everything; others compare it badly with hand-made factions. Some players disagree. ([Steam thread](https://steamcommunity.com/app/1669000/discussions/0/3828666283447163809/))
- [sourced] The developers expected some core fans to hate it for the lore, and spoke of people feeling trapped in a fixed faction. ([SI interview](https://videogames.si.com/features/age-of-wonders-4-developer-interview))
- **Lesson:** price parts by strength, as mandates already are. Freedom costs identity.

### Old World: the leader is a power you borrow
- [sourced] Ten archetypes, each with its own power. It belongs to the character, not the player, and goes when the leader dies. Each is active less than 10% of the time, so it can be strong. Powers that pile up would have to be weak. ([Soren Johnson, Designer Notes 7](https://www.designer-notes.com/old-world-designer-notes-7-characters/))
- **Lesson:** a rule that sleeps while the leader is dead can be bolder, and it makes his life matter. That is our hole above.

### Civilization VI and VII: leader apart from nation
- [sourced] VI's personas give one leader a second look and ability. ([Civ wiki](https://civilization.fandom.com/wiki/Persona_(Civ6)))
- [sourced] VII lets any leader lead any civ, with two memento slots and nearly 100 mementos to earn. ([Civ VII site](https://civilization.2k.com/civ-vii/news/7-things-to-know-about-civilization-vii/))
- [sourced] Some players could attach to neither civ nor leader. ([CivFanatics](https://forums.civfanatics.com/threads/discussion-on-why-civ-7-doesnt-feel-like-a-civ-game.697752/page-23)) Firaxis later added a single-civ mode. ([PC Gamer](https://www.pcgamer.com/games/strategy/civilization-7s-game-changing-update-was-personally-challenging-for-its-creative-director-as-being-able-to-play-as-a-single-civ-wasnt-part-of-the-original-vision/)) That complaint is mostly about civ switching, so it is weak evidence about leaders.
- **Lesson:** keep leaders inside their faction. A persona is a cheap way to add one.

### Stellaris and Endless Legend, briefly
- [sourced] Stellaris split "Origins" from civics: one per empire, never changed. ([Origins diary](https://admin-forum.paradoxplaza.com/forum/developer-diary/stellaris-dev-diary-155-origins.1250456)) One is a plain default that suits almost anyone. ([Q&A](https://admin-forum.paradoxplaza.com/forum/developer-diary/stellaris-dev-diary-169-origins-q-a.1328482)) **Lesson:** one big fixed choice plus a few small ones; keep one plain starter.
- [sourced] Endless Legend's factions are praised as playing drastically differently. ([PCWorld](https://www.pcworld.com/article/2858656/endless-legend-review-this-civilization-competitor-makes-a-stale-genre-feel-new.html)) On its custom builder, one 2014 poster found few factions worth customising and named one as the likely overpowered pick. ([Amplitude forum](https://community.amplitude-studios.com/amplitude-studios/endless-legend/forums/9-tips-tricks/threads/3810-review-of-traits-for-custom-faction?page=1)) **Lesson:** a custom builder beside authored factions invites a best-part hunt.

I looked at Crusader Kings 3 and Slay the Spire too, but found nothing solid enough to use.

### What it adds up to [idea]
1. One rule that changes what you *do* beats five that change numbers.
2. Tie it to the leader being alive, and it can be strong.
3. Price by strength, not by slot.
4. Hand-made first, builder second. Going the other way loses the identity.

---

## Part 3. Three designs for this game [idea]

All three keep the 10-power bar, one screen, three presets and "Lock in". The names, new rules and prices are drafts. "Exists" means the rule is in the game today; "small" means a small addition.

### Design 1. Named leaders, each with a signature

**The screen asks:** (1) Who leads? (2) What do you buy with 10 power?

Each leader has **one signature rule**, free, working only while he lives. The list stays 8 rows: **2 his alone, 2 the faction's, 4 common**. Sworn Vassals and Muster Grounds stop being common; they go to leaders they suit. Today's ability stays, and where it is already a good rule, it *is* the signature.

| leader | signature (while alive) | his two mandates |
|---|---|---|
| **King Corvane** (Crown) | **Knights' Oath:** commanders you hire each command 2 more units. *Small; needs hired commanders on.* | Royal Armories (exists); **King's Levy:** Knights cost 16, not 20 (small: the same rule as Tallow Levy) |
| **the Ever-Regent** (Crown) | **Sunstone:** casts Sunlance from turn 1 (exists), and Mending Light also reaches your forts next door (small) | **Open Court:** he holds court for research from any fort of yours, not only the capital (small; Deep research only); **Fealty by Law:** Sworn Vassals every other turn, never a guarded keep or a landmark (small) |
| **the Great Thornmane** (Clans) | **The Wild Walks:** his province counts as forest for your side; Dread stays (small) | Blood Frenzy (exists); **Old Fear:** Dread is -2 (small) |
| **the Ninth Fang** (Clans) | **Warband Muster** (exists) | Muster Grounds (exists); **Red Raid:** 1 gold for each enemy lost where he wins (Red Harvest exists; this ties it to him) |
| **Half-Death** (Candlewake) | **Harvest** (exists) | **Nothing Wasted:** each Harvest raises 1 more (the effect exists in the paths); **Cold Hands:** raised troops arrive at flame 2 (small) |
| **Mother Tallow** (Candlewake) | **Vigil** (exists), and armies with her do not burn down on a quiet turn (exists for the Vigil-Keeper commander) | Tallow Levy (exists); **Lamps Behind:** land you take shelters your armies for 2 turns (the effect exists in Deep research; needs forts) |

Faction pairs: Crown keeps King's Roads and needs one new. Clans keep Feast of Victory and need one new. Candlewake keeps Kindling and needs one new. Common four: Iron Discipline, Drilled Ranks, Veteran Levies, Heavy Tithes.

- **Computer:** as now, a roll over presets. Each leader needs at least one tuned preset with path and magic plans.
- **Balance risk: medium.** Six signatures to tune. Watch money and land first; those are what won games.
- **Cost: medium.** Data rows, about 6 to 8 small rules, their Codex and preview text, tests, benches. Portraits exist. New rules need a switch so old saves replay the same.
- **New player: easier than today.** "Who are you?" is a plainer question than "which mandates?". The signature is one sentence on the card.

### Design 2. Build your leader on a chassis

**The screen asks:** (1) Body? (2) Gift? (3) What do you buy with the rest?

- **Body** sets stats, rank and death: *mortal* (cost 0), *undying* (2), *god* (3).
- **Gift** is one ability, priced 0 to 3. The same 10 power pays for body, gift and mandates.

| faction | worked example | power |
|---|---|---|
| Crown | *An undying judge.* Undying 2 + Royal Court 1 + King's Roads 2 + Iron Discipline 3 | keeps 2 |
| Clans | *A mortal raider.* Mortal 0 + Warband Muster 3 + Feast of Victory 3 + Drilled Ranks 2 | keeps 2 |
| Candlewake | *A dead god who waits.* God 3 + Vigil 1 + Kindling 3 | keeps 3 |

- **Computer:** cannot judge free combinations. It would play 3 to 5 fixed builds, so a player's best find would face no equal.
- **Balance risk: high.** 3 bodies x 4 gifts x about 80 mandate sets a faction, before pricing trims it. One underpriced gift becomes the only answer.
- **Cost: large.** Bodies and abilities are tied to a ruler id in the rules, save, computer, art and names. The save needs new fields. Art needs mix-and-match models or stand-ins.
- **New player: hardest.** Two more decisions before turn 1, about rules not yet seen. Presets help, but then most people never build.
- **Identity:** the Crown's undying judge and the Clans' undying judge start to look alike.

### Design 3. Hybrid: named leaders, then your own from the same parts

**The screen asks what Design 1 asks.** A last card reads **"Raise your own"**.

Raise your own asks three short things:
1. **Body:** which of your faction's leaders is it built like? (stats, rank, kind of death, ritual schools)
2. **Signature:** which of your faction's signatures does it have? Casting in battle goes with the signature.
3. **Name and banner.**

Then the same 10-power list, where the "his alone" rows are the two mandates that come with the signature. Parts never cross factions.

| faction | a custom leader | plays like |
|---|---|---|
| Crown | **Dame Ysmay**, Regent's body, Corvane's Knights' Oath. Royal Armories 3 + Drilled Ranks 2, keeps 5 | a general behind the line, with big hired armies, who comes back slowly |
| Clans | **Old Bramble**, the Thornmane's body, Warband Muster. Muster Grounds 4, keeps 6 | a god who gathers a warband where it stands |
| Candlewake | **the Quiet Warden**, Tallow's body, Harvest. Nothing Wasted 3 + Iron Discipline 3, keeps 4 | a frail leader who must reach the battle to raise the dead |

- **Small by design:** two leaders a faction give 2 bodies x 2 signatures = 4, and only 2 are new. A third leader gives 9, of which 6 are new. Every one can be benched.
- **Computer:** plays the named leaders. It should not play customs until they have plans.
- **Balance risk: low to medium.** The strongest pair (the Thornmane's body with Warband Muster looks likely) can be found by bench and forbidden or priced.
- **Cost:** Design 1, then a small second step: one card, one new saved field for the signature, a name box. Art borrows the body's model with a different banner.
- **New player:** same as Design 1. The builder is one card they can ignore.

---

## Recommendation

**Build Design 3 in two steps. Ship its Design 1 half first, for the six leaders you already have.** Then play it before building "Raise your own".

Why:
- It gives both faction and leader uniqueness, and the list stays at 8 rows.
- It answers the chassis wish cheaply, because authored leaders *are* the chassis.
- A signature that sleeps when the leader dies fixes "costs nothing to lose".
- It gives Sworn Vassals a home and a smaller size, instead of a row on everyone's list.

**First slice, to feel it early:** one faction, two leaders, signatures only, behind a switch. I would take the Crown: Royal Court is one of the two weakest abilities, so the change shows most there.

**One thing to settle with it:** if Deep research keeps giving out leader mandates, "his alone" is not true. Research should give faction and common mandates only.

**What would change my mind**
- *Toward the builder (2):* players make a custom leader in most of their games, or say named leaders feel like someone else's story.
- *Toward named only (1):* after ten or so games nobody opens "Raise your own", or one pairing wins well over the 40-60% band and pricing cannot fix it.
- *Toward leaving mandates alone:* a bench where two leaders swap places in the same build already moves wins by more than chance. The one such swap I found on record, Tallow's build, did not.
- *Against signatures:* players cannot say, after one game, what their leader's rule was.

## What was built (12-31)

Step one of Design 3, behind a switch: New game > Rulers > "Leaders: named" (off by default, quick start included; `-- --leaders` at launch, `ASCENDANT_LEADERS=1` on the bench). The table is `data/leaders.gd`, the rules are `rules/leader_rules.gd`, the tests `tests/test_leaders.gd`. "Raise your own" is not built.

A signature works only while its leader lives. When he is dead, the ruler panel and the death notice say it sleeps until the successor arrives. Mandates already bought stay, but those that need the leader in person (Open Court, Old Fear, Red Raid, Stopped Clocks) wait for him too.

| Leader | Signature | Own mandates (power) |
|---|---|---|
| King Corvane | **Knights' Oath**: each hired commander leads 2 more units. Without hired commanders, each gives +1 morale | Royal Armories (as before), King's Levy (3): Knights cost 16, not 20 |
| The Ever-Regent | **The Sunstone**: Mending Light also heals in your own forts next door. Casts Sunlance from turn 1, as it already did | Open Court (2): court research from any own fort, or 2 gold without research. Fealty by Law (3): Sworn Vassals every other turn, never a fort, landmark or prize |
| The Great Thornmane | **The Wild Walks**: his whole side has a forest's +2 defense, attacking too. It does not add to a real forest | Blood Frenzy (as before), Old Fear (2): Dread takes 1 morale more |
| The Ninth Fang | **The Warband Answers**: can hire a commander where it stands | Muster Grounds (as before), Red Raid (3): 2 gold per enemy fighter lost in a battle it won and lived through |
| Half-Death | **The Waking Step**: a province captured with him there is in Deep Wake at once | The Dead Walk (3): armies march without a leader, +2 morale when nobody leads the side. Stopped Clocks (3): rival provinces he is in or next to earn 2 less |
| Mother Tallow | **The Sheltering Hands**: armies with her don't burn down on a quiet turn | Tallow Levy (as before), Lamps Behind (2): land you take is a harbour for 2 turns |

**Changed from the table in Design 1**
- *Half-Death's Nothing Wasted and Cold Hands are out.* The first leaned on the harvest rules, which are being rewritten, and its name is taken by a research node. The second was only a number. The Dead Walk and Stopped Clocks change where he goes and who marches.
- *Sworn Vassals is sold to nobody* in such a game. Fealty by Law is its slower form.
- *Deep research never hands out another leader's own mandate.* Horn of the Hundred Clans gives Great Thornmane Veteran Levies instead of Muster Grounds; where a node would give Half-Death Tallow Levy he gets Iron Discipline. The node's words say so. A mandate said to be one leader's alone has to be.
- *The one new mandate per faction* the table asked for is not built.

**The computer** has its own build and sacrifice list per preset in such a game (`LeaderData.PRESETS`), so it never asks for something it can't buy, and the Fang hires commanders in the field.

**In the fog** you learn a rival's Stopped Clocks when it first takes gold from you: your income says so by name.

**One short balance look** (30 games of three on Noonfork, the same seeds and presets, `check.py`, code 924fe86493d4)

| | Crown | Clans | Candlewake | No winner | Median turns | Rival battles a game |
|---|---|---|---|---|---|---|
| Switch off | 15 (50%) | 10 (33%) | 3 (10%) | 2 | 32.5 | 15 |
| Switch on | 11 (37%) | 14 (47%) | 5 (17%) | 0 | 36 | 17.5 |

No rule violations and no errors in either. Thirty games can't tell these apart from luck (one faction's share moves by about 9 points either way by chance), so read it as "nothing broke". One thing to watch: Great Thornmane's build won 4 of 10 with the switch on and 1 of 10 with it off; the Fang's Clan Moot won 7 of 9, against 5 of 9.

**Known overlaps:** Lamps Behind and the research node Lamp-Posts both shelter new land, so taking both wastes part of one. The Dead Walk only matters in full when "units march only when led" is on; without it, only the morale counts.

## Questions only you can answer
1. **Is the leader someone you meet, or someone you make?** If "make" matters most to you, build step two at once.
2. **Should losing your leader hurt your nation?** My pick: yes, the signature sleeps until the heir comes, and mandates stay.
3. **How many leaders per faction for 1.0?** The brief says "several". My pick: three. Each needs a model, a portrait and a tuned computer plan.
4. **Sworn Vassals: one leader's rule, or gone?** My pick: the Ever-Regent's, at half speed. It could suit the Fang instead, whose Clan Moot uses it now.
