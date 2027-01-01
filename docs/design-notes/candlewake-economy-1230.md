# The Candlewake's economy: a design note for later

**Built on 31 December, off unless picked:** New game, Harvest: "the Procession, for wax" (`data/wax.gd`, `rules/wax_rules.gd`, `ai/ai_wax.gd`). "What is
built" below says how it plays; the rest is how it was talked through.

30 December 2026. Alex talked it through on a call and asked for it to be kept. The Clans' and the Crown's
economies (raid; hold land and grow slowly) are a separate trial, `rules/livelihood_rules.gd`.

[Alex] = said by Alex (heard by a speech recognizer, so check the wording with Alex before building on it). [repo] = in the game today.
[idea] = Claude's, open to change.

## What is built (31 December), and whose word it is

| the rule | from |
|---|---|
| Wax is their only money, for everything | Alex, typed: "Wax should pay for literally everything... why would the dead care about gold?" |
| The horde (Wickwardens, Gleaners) rises free and is weak; elites cost wax and lift the whole horde while one of a kind stands | Alex, typed: "really trash, but they should be free"; elites "should buff the hordes" into "a pretty terrifying force" |
| When the last elite falls, the horde loses 5 morale and its lifts | Alex, typed: "their morale should go down pretty hard, their fighting capabilities" |
| Nothing aims at the elites by itself | Alex, typed: "if you raise powerful elites that just get sniped every time automatically, that sucks" |
| A body carried home is wax; one raised on the spot is a soldier | Alex, typed: "More wax for the candle, obviously" |
| Wax is hoarded too: the Great Candle at 75, 150 and 300 | Alex, typed: "tension between hoarding versus spending"; the stages are Claude's |
| A pillar costs wax and a caster who stays put 2 turns | Alex, typed: "a caster to stay put for 2 turns to really sell it... a risk reward type thing" |
| The dead who rise in Deep Wake sink back after the fight | Alex, typed: "the dead will sink back into the wax" |
| Strong late, never an automatic win | Alex, typed: "a wrecking ball once they get in. But they also shouldn't be invincible" |
| An army carries 2 for each fighter and drops them if it is beaten (ASC-WAX-1) | **Claude's pick, waiting for Alex** |
| The top of the Candle is another way to earn the Ascension (ASC-WAX-6) | **Claude's pick, waiting for Alex** |
| Rivals pay to snuff the Wake, and sell the wax of a pillar they take | Claude's, from Alex's "get rich enough to where it doesn't matter" |

Every number is one line in `data/wax.gd`. For now it is meant to run hot (Alex: "should feel overpowered without some ability to easily get at the elites").

**Later, not started:** letting players shape a battle beforehand, as Dominions lets you script an army. Going for the elites would be its first use. [Alex]

## What Alex wants
- They may not use gold at all. **Wax** instead, which their units or heroes make by doing certain things. [Alex]
- Each people has its own job on the map: the Clans raid, the Crown holds land, the Candlewake **spreads the Wake with active rituals**.
  Only holding land would be too close to the Crown. [Alex]
- The feel is Ermor in Dominions: a threat that looms, grows and snowballs. [Alex]
- Rushing them must not be *the* answer to them. Invading land where the Wake runs deep raises more defenders, so breaking up their plan
  costs an enemy a lot. [Alex]
- The answer to their snowball: the others **expand more and faster, and get rich enough that it doesn't matter**. [Alex]

"Dominion" in the call is **the Wake** in the game: Sitting Up, the Wake-Line, Deep Wake.

## What the game has already [repo]
- The Wake deepens by itself: Wake-Line after 2 turns held, Deep Wake after 6 (`data/marks.gd`). No action is needed, so today it *is* passive.
- It costs them: -1 gold a province a turn from the Wake-Line on.
- Deep Wake raises 1 Wickwarden every 5 turns in each province. That goes to their own army; nothing rises *because* someone invades.
- Land they lose keeps a cold wake for 2 turns a stage, and relights if they take it back.

So the pieces are there. What is missing is the ritual that spreads it, wax as money, and the dead rising against an invader.

## Does "out-expand them" work? One thing to solve first
It fits: a slow Candlewake against two faster peoples is a race, and the race is the drama. But in the 90 computer games of 30 December the free
land was nearly gone by turn 10 to 12 (17 of 18 provinces held on Noonfork). After that nobody expands except by taking land from
somebody. So the others get about ten turns to pull ahead, and then have to *spend* that lead, or the snowball passes them.

Three ways to give the lead somewhere to go [idea]:
1. **Money breaks the Wake.** An enemy can pay to snuff it: slow and dear, but a rich rival can always do it. This makes "rich enough" a real answer.
2. **The Wake is fed.** Deep Wake burns wax every turn, so a Candlewake with too little land or too few rituals goes dim. Holding them to a small
   corner is then enough; nobody has to storm it.
3. **The rituals are seen and take turns.** Rivals learn where one is being held and can break that one without invading everything.

Claude's pick is 1 with 3: it keeps the home ground frightening, and gives the rich something to buy and the bold something to hit.

## The loop: slain enemies become wax, wax becomes pillars, pillars spread the Wake
What a Candlewake player *does* to win the race. Added the same evening.

- They go out and raid an opponent's land, and bring back materials from the enemies they slay. [Alex]
- That material is fed into wax, and wax builds ritual pillars (name open), which spread the Wake further. [Alex]
- **Any battlefield, not only their own kills**: "that lets them be little opportunistic schemers". They feed on a war between the other two. [Alex, typed]
- The tone: something like Dead Space's necromorphs, not at that level of body gore. [Alex] The game's own look already fits: wax, candles, calm
  faces, "nobody is hurt". A pillar of wax with shapes in it is unsettling without gore. [idea]

**Half of it exists.** The Harvest designs on trial since 22 December, the Unburied and the Procession (`data/dead.gd`), leave the fallen lying where they
fell for 3 turns; the Candlewake raise them by ending a quiet turn there, and a rival can bury them first. [repo] What is new is a second use for
a body: carry it home as wax instead of raising it on the spot. [idea]

**How it differs from the Clans,** who are also paid for winning fights [idea]:

| | Clans | Candlewake |
|---|---|---|
| paid | at once, in gold | only when the bodies get home |
| paid for | land taken and battles won | the dead, whoever killed them |
| spent on | the next army | pillars, which are ground that stays |
| how a rival hurts it | take land back quickly | catch the army on its way home, or bury the dead first |

**The choice every battle gives them** [idea]: raise the dead now (soldiers today) or carry them home (a pillar, and more Wake, later). That is the
decision nobody else in the game has.

**The trap to design around** [idea]: win a battle, get stronger, win the next more easily. Carrying the dead slows the army, and pillars can be seen and
broken, so the snowball has two places where a rival can cut it.

## Hoard it or spend it (31 December)

- Wax is both money and a hoard, "so that there's tension between hoarding versus spending on very powerful units or spells or abilities". The hoard has
  "an ultimate goal or just a high number giving certain benefits as the goal, however we set it out to be". [Alex, typed]

**The Great Candle** (name open) [idea]. Unspent wax is not a number in a corner: it is a candle standing in their capital, and it grows as they save.

| wax held | while it stands that high |
|---|---|
| 75 | the Wake deepens a turn sooner everywhere |
| 150 | one more of the dead rises against each invader of Deep Wake |
| 300 | the crown of it: their ruler may begin the Ascension without holding half the land; in a game that ends by land, the Wake reaches one province past their border |

- **Spending lowers it, and the benefit goes out with it.** That is the tension: a great unit, a great ritual or an emergency army is paid for out of the
  same candle.
- **Rivals see it.** Its height is known to all, as a stage and not a number. So saving is a threat the others can answer.
- **It can be hurt.** Whoever takes the capital takes the wax. A rival who pays to snuff the Wake melts some of it.
- **A dear thing to want on the other side,** or nobody ever spends: one great unit, one great spell and the pillars, priced so that each costs a stage.
- **Numbers are first guesses.** In the 90 games of 30 December the Candlewake earned about 36 gold a turn on turn 10 and 52 on turn 20, so 300 is six or
  seven turns of saving everything.
- **The trap:** if the benefits pay for themselves, hoarding is always right. None of the three gives wax.

## Which harvest it stands on [Claude's proposal, 30 December; Alex: "use your own judgment from the data"]

No harvest design was ever chosen. Five are in the New game screen, all off; the shipped rule is Half-Death's 1 or 2 a won battle, about 2% of the army.

- **The Procession** is the base: the line can't be bought and only rises, from the dead of anybody's battle, by standing there a quiet turn. It was the
  only final design that made the dead matter (19% of the army on 22 December).
- **It should not go on alone.** On the 22 December game it took the Candlewake from 37 to 28% of three-seat games, and they are at 15 of 90 tonight.
- **Wax is what it was missing.** All three fresh players said its choice fades after about turn 6, because 4 gold a body becomes small change. "Raise it
  now or carry it home as wax" is a choice that doesn't fade.
- **Checked on 30 December**, with prosperity on and before dens. The Procession, 90 games: Candlewake 14% (15 without it), Crown 51, Clans 24, so on
  today's rules it no longer costs them anything. The Unburied, 30 games on Noonfork only (stopped there): 13%, and slower, 8 of 30 at the turn cap.
- **The Procession is what the Candlewake play in a new game since 30 December.** Wax is a pick beside it since the 31st.

## How it plays, computer against itself [31 December]

Alex's target, 31 December: "winning a third of the games at minimum on average".

| 18 games, 6 a map | Noonfork | Highnoon | Long March | all |
|---|---|---|---|---|
| first look: Crown / Clans / Candlewake | 4 / 1 / 0 | 1 / 3 / 2 | 2 / 1 / 3 | 7 / 5 / 5 |
| the horde spreads out | 1 / 1 / 4 | 1 / 1 / 1 | 2 / 1 / 3 | 4 / 3 / 8 |
| rivals raid early (to turn 24), the Reliquary in | 1 / 1 / 2 | 0 / 4 / 2 | 1 / 0 / 4 | 2 / 5 / 8 |

- The rest had no winner at turn 60: one in the first look, three (all on Highnoon) in the second, three (two Noonfork, one Long March) in the third.
- Between the two only the computer changed: its whole horde marched as one stack, so a rival took the map around the biggest army on it. Now a stack
  sends its spare leaders for land. No number was moved.
- 44% is over the target, from 18 games only: six a map says little about any one map. Highnoon runs long.
- The early raids did not bring it down (8 of 18 both times), and it won at least a third on each map. Left as it is. The Crown won 2 and 4 of the last
  two looks' 18: watch it, but that is few games.

## Open questions for Alex
- ASC-WAX-1: a load of 2 for each fighter, dropped if beaten (built), or a slower march?
- ASC-WAX-6: does the Candle's top earn the Ascension (built), or only strengthen the Wake?
