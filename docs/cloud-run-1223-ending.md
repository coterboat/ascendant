# Cloud run 2026-12-23: a climax for the last third (lane ENDING)

Branch `claude/ascendant-ending-1223`, from `claude/ascendant-play-1222` 558776e.

## For Alex

(filled in as the work lands)

## The study

**How a game ends now.** Three ways, all quiet: the last faction standing, a rival capital taken (games of two), or two thirds of the
land at the end of two turns in a row ("Win by land"). The land win ends about nine games in ten. Its warning comes two turns before
the end, by when nobody can do much. In the rows already in `balance-cache/`:

| rows on file | median end | decided | leader at turn 12 wins | lead changes after turn 20 | late turns with no battle between rivals |
|---|---|---|---|---|---|
| Noonfork, 30 (`70b5032a`) | 24.5 | 16 | 40% | 27% | 62% |
| Highnoon, Varied neutrals, hired commanders, 60 (`e038e75d`) | 31 | 21 | 43% | 45% | 52% |

In the Highnoon row somebody holds half the land at turn 22 (median), and that faction wins 44 of 56. The nine turns after that are the mop-up.

**What "ascension" already means here.**

- *Paths of ascension* (M4) are a development tree. Its last tier, the transformation (the lore room's "Becoming"), changes what a people
  are. It ends nothing.
- *The brief* says "You win by holding enough ascension sites". That was never built.
- *The lore* (`design/lore/writers-room/R3-synthesis.md`, proposed, not signed off) says what the moment is: the sun has hung at
  golden hour for as long as anyone remembers, because every people pulls the day toward a different ending; at a **Noonmark** "the day
  can be settled"; "hold enough Noonmarks and your ruler settles the day... and the sun moves at last". The Crown wants noon forever,
  the Clans want night, the Candlewake want death finished, and the Free Holds are "the local peoples who want no ending at all".
- *The Noonmarks exist* in the neutrals lane's Varied, Shuffled and Landmarks sets as rich provinces under a guard.

**What the three references do** (from memory of the games, not looked up tonight).

| | the end | what to take | what to avoid |
|---|---|---|---|
| Age of Wonders | hold the seals, or build and light a beacon; everyone is told and has a set number of turns to break it | one named place, a public clock, everyone against one | seals spread over the map reward whoever already has the most land |
| Total War: Warhammer | a ritual or an endgame crisis: armies appear and march while you hold | the world turning on the leader; a loud announcement | armies that appear behind you, at a strength and place nobody told you |
| Civilization | visible races: everyone sees how far each rival is | a progress line everyone can read, and more than one way to qualify | a race nobody can touch: you watch a bar fill |

## Design A: the Ascension (the one built)

*A ruler who has earned it stands at a Noonmark and begins to settle the day. It takes a fixed number of turns, everyone knows, and the
world comes to stop it.*

1. **Earn it, one of two ways:** hold half the provinces, or finish your path (every node of your tree you can still reach). The first
   is the leader's road, the second is open to somebody who is behind on land.
2. **Begin it:** your ruler stands at a Noonmark you own. Give the order; it begins when the turn ends. Every map has Noonmarks in this
   mode: the prize provinces where the neutrals set places them, else the most contested open provinces, marked on the map from turn 1.
3. **The clock:** 6 turns on a map of up to 20 provinces, 8 on a larger one. Everyone gets a panel, a line on the HUD that counts
   down, and the place lit on the map, through fog.
4. **What the leader commits:** the ruler has to stay at the place, and **your land pays half its gold** while it runs (your people's
   power goes into the ground). Leave, and it ends.
5. **The world marches:** every second turn a host of the Free Holds marches on the place. Its size is a share of the ascender's own
   fighters and grows each time, so it is a real cost to a giant and not a wall to a small ruler. When, where and how many is stated
   before it comes.
6. **How a rival breaks it, stated in the panel:** take the place, or kill the ruler who stands there. Or begin a rite of your own: two
   rites pull the day two ways, and each then counts only every other turn.
7. **Broken:** the ascender loses the ruler and army that stood there (an heir comes, as always), the gold it gave up, and may not begin
   again for 6 turns. It is not out of the game.
8. **One rule, three faces:** the Crown's sworn ground gives its armies there +2 defense; every battle the Clans win against a rival
   brings the end one turn closer (once a turn); the Candlewake's flames at the place burn full and never burn down.

The land win is off in this mode: land earns the rite, it does not end the game. Taking the last rival capital still does.

*For:* it is the lore's own climax; one place and one date make both a siege and a deadline; the leader takes a risk to close the
game; breaking it hands the trailing players the leader's ruler and best army. *Against:* a strong leader may simply win the fight at
the place (then at least it was a fight), and the computer has to learn four new things.

## Design B: the Held Sun falls (not built)

*On a set turn the sun starts to move, for everyone.*

1. From turn 25 the Noonmarks wake, a different one every five turns. Every player is told which and when, five turns ahead.
2. Whoever holds the waking Noonmark at each turn's end earns a point of the day. The first to 12 points wins. The sky tints toward the leader.
3. Each waking brings a host of the Free Holds to that place, the same for everyone.
4. Behind on points, your armies next to a waking Noonmark march two provinces a turn.

*For:* it starts in every game at the same time, it moves the fighting around, and nobody has to choose to begin. *Against:* it is a
points race, so the faction with the most armies wins it slowly: that is the land win again with fewer provinces. There is no single
moment, no commitment by the leader, and the date is the designer's, not the player's. The factions have nothing of their own in it.

**Choice: A.** It has a moment, a place, a bet by the leader and a fight for everyone else. It takes one thing from B: the Noonmarks
are on the map from the first turn, so the place is known long before it matters.
