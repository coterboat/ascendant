class_name LandWinData
## The numbers of the land win (the owner's yes of 12-22; docs/cloud-run-1222-landwin.md): in a game of three, a faction that holds a
## big enough share of the map at the end of enough turns running wins, whoever is still standing. Rules: LandWin (rules/land_win.gd).
## A new game copies the numbers it will be played with into its own state (GameState.land_win), so a change here never touches a
## game or a save that has already begun.

## The switch: whether new games of three are played with it. false: the last faction standing is the only winner again.
const ON := true
## How many factions a game must start with. A game of two is never played with it: there a capital's fall ends the game.
const MIN_FACTIONS := 3
## The share of the map's provinces to hold, as [part, whole], rounded up: two thirds is 12 of Noonfork's 18. It must be more than half,
## so two factions can never both hold it.
const SHARE := [2, 3]
## At the end of how many turns running it must be held. 2: everyone sees it held once and has one turn of orders to break it.
const HOLD := 2
## The early warning: a faction this many provinces short of the share, or fewer, is said to be close (10 of 18 on Noonfork).
const NEAR := 2
