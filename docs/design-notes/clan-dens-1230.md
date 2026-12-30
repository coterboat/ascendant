# Dens: what stripped land gives the Clans (30 December, built)

Marks: **[Alex, typed]** is his own message. **[call]** was heard on a voice call and nobody has checked it. **[proposal]** is Claude's.

## The problem

- The Clans can starve by winning: they eat 70% of the map, it is all stripped, and the snowball stops. They shouldn't be punished for playing as
  intended. Nor should the Crown be paid to sit still and be boring. [call]
- The 90 games of 30 December show it. The Clans' steady income is 29 gold a turn on turn 10 and 31 on turn 20, while the Crown's goes from 61 to 95.
  The Clans hold more land than the Crown on turn 10 (6.6 to 5.2) and less on turn 20 (6.2 to 7.9).

## The idea

- Stripped land gives the Clans fighters instead of gold: "free spawn or we just give them more garrisons, once the prosperity reaches a certain
  number". "It could be a very interesting way to play the faction." [Alex, typed]
- They are defenders, a speed bump, and can strike next door and nothing else. [call]
- They come straight back. While they are out their home is empty. If somebody took it meanwhile they fight for it on the way in, as worn as the raid
  left them. [call]

## The answer to "free spawn or garrisons" [proposal]

**Garrisons.** Free marching units pile up into a free army, which is the snowball with no brake and one more thing to move every turn. A garrison is tied
to its ground, so its strength is how wide the horde's border is, not how big its stack is. The game already has garrisons that belong to a
province (`rules/defense_rules.gd`, off today; the Clans' are the Hearthkin), so the rule is small.

1. **Den.** Clans land eaten down to 1 fills with Hearthkin by itself: one a turn, four at most, free. They never join an army.
2. **Raid.** A den can be ordered to strike a province next to it. If they win they don't take it: they eat 1 prosperity there (20 gold) and go home the
   same turn. The den is empty until they are back.
3. **Counter.** March into the den while they are out. They come home to a fight with whoever is left of them.

Why it should cure both halves of the problem: a wide, stripped horde still earns, but only from its edge and only by fighting; and a Crown that sits
behind its walls next to dens watches its best land go down a point at a time until it comes out and clears them.

## To be careful of

- Four weak fighters must lose to any real army, or the Crown can never leave land open.
- Raids that never end are a chore. Land at 1 has nothing to raid, and a beaten den takes four turns to fill again.
- An earlier trial gave every faction garrisons and the Clans came off worst (17 to 26% of three-seat games, 22 December). Here only the Clans have them.
- Every raid is another order. One click on the den and one on the target, or a den that raids by itself until told not to.
- Order inside a turn: raids go out with the marches, so an army arriving at the den that turn finds it empty.

## Built (30 December)

Alex: "Yes, that actually sounds really fun." [typed] Rules in `rules/den_rules.gd`, order in `rules/raid_order.gd`, tests in `tests/test_dens.gd`. The numbers are
the last part of the prosperity rule's string (`:4:1:6:4:4:2`), so a game begun before dens plays on without them.

- **The den** is the Clans' own stripped land, never the capital. The number on the map is who is home, and everybody can see it. An enemy army standing there stops it filling.
- **Raids** leave with the marches and fight at the target like any army, beside an army of the Clans if one arrives there too (then the capture does the eating). A
  province is eaten once a turn however many dens strike it. **Walls keep raiders out** [Claude's], so a fort is the Crown's peaceful answer.
- **The way home** is settled before anybody captures anything: the raiders fight whoever stands in the den, and that army holds the ground.
- **The two transformations.** Alex: "the green one would be more towards defense, and then the red ones would be offense." [typed] The Thorn Wild's dens hold six,
  with 4 more defense at home. The Blood Pact's raiders have 4 more attack and eat two points a raid (40 gold).
- **The computer's** Clans raid the richest land next door that is open or that they win 7 in 10 of; its rivals weigh a den by who is home, so an empty one draws them.

### First look: 12 games by the computer

- Raids: 98 (8 a game). 79 ate, 19 were beaten. 7% of the Clans' gold, about 4 a turn. An army sitting in the den when they came home happened once.
- In two games looked at closely (386 turns of a den with people in it), the den was far from any border 45% of the time, had only stripped land next door 15%,
  only walls 13%, only defended land 20%, and an open target 6%. So the computer isn't holding back: raids belong to the border, and most dens are behind it.
- The Clans' gold per turn is about what it was before dens (47, 47 and 84 in turns 1-10, 11-20 and later, against 43, 54 and 82), so raids alone don't cure the
  stall in the middle of the game. Whether free defenders do is for the 90 games.

### Sight and refills (built the same evening)

Alex, asked whether to build den sight: "Refilling the border dens is interesting, though. Um, yeah, that that sounds good. But perhaps we don't make it such a
manual slog to move everything yourself. If that was automated somehow, that would be cool." [typed]

- **Sight.** How full a den is comes from the same line of sight that shows what's in an adjacent province. [call, then typed yes] A rival sees the exact number in clear
  sight, a rough one at a glimpse ("3-4"), and "?" out of sight, where forecasts and the computer assume it is full. The Clans always see their own.
- **Refills.** Nobody orders them. A full den has no room for its next Hearthkin, so that one walks to the nearest border den with room, over the Clans' own land and
  round any enemy army, and is there at the end of the turn. The full den stays full, so nothing behind the border is weakened, and the more land the horde has
  stripped the faster its edge heals. [Claude's shape; the owner asked for automatic]
- A border den beaten on a raid, or fresh stripped land on the border, can be full again in a turn or two when three or more full dens stand behind it. Whether that is
  too much is for the games.
- Games begun before refills play on without them (the rule string's last number, `:1`).
