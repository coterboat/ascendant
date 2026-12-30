# The Candlewake's economy: a design note for later

30 December 2026. **Nothing here is built.** Alex talked it through on a call and asked for it to be kept. The Clans' and the Crown's
economies (raid; hold land and grow slowly) are a separate trial, `rules/livelihood_rules.gd`.

[Alex] = said by Alex (heard by a speech recognizer, so check the wording with Alex before building on it). [repo] = in the game today.
[idea] = Claude's, open to change.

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

## Open questions for Alex
- What does wax buy that gold bought: soldiers, forts, commanders, hires? All of it, or some?
- What does a ritual cost: wax, a caster tied up for some turns, or soldiers?
- Do the defenders that rise stay afterwards, or sink back when the invader leaves? (If they stay, being invaded makes them stronger.)
- Two peoples left, one the Candlewake: can the other still win late, or is the point that it must not get that far?
