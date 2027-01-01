# The next build: what to pull and what to try

On the branch `claude/determined-einstein-6f5sop`, after `docs/next-build-1231.md` (that list still stands).

```bash
git fetch origin claude/determined-einstein-6f5sop
```

```bash
git switch claude/determined-einstein-6f5sop && git pull
```

## Changed for everybody

- **The map.** Open land was one glaring yellow sheet with the fog off. Plains are meadows with tufts and darker grass, hills are dry grass, roads
  are packed earth, thatch and moss look like themselves, and the Candlewake's wax is pale instead of yellow. Land you only glimpse lies under soft
  mist, not white streaks.
- **Landmarks stand on the map in 3D**, all eight of them, and the Crown has its own: the **Reliquary**, in the rich hold beside each capital. It pays
  2 gold a turn to whoever holds it, and Crown land there grows faster. All are stand-ins until you judge them (`landmark_models_1231` on the Review
  Table; start with the Reliquary's picture, since its model follows it).

- **Borders.** A realm has one thin clean line around it. Your capital and a picked province were blotched white and brown before.
- **Two faults fixed that stopped games.** Playing against the Clans in the fog, your own view could stop loading: it happened when they held Tithe of
  Blood, researched the Great Raid, and you saw it work in a battle. And a wax game could stop when the Candlewake were knocked out with a pillar
  standing. Both came from the computer's own test games. A save stuck on the first one should load now.

## Named leaders, off until you choose them

New game, on the Rulers row: **Leaders: named**. Each of the six leaders gets one rule of their own, which sleeps while they are dead, and two mandates
nobody else can take.

| Leader | What only they do |
|---|---|
| King Corvane | every commander you hire leads 2 more units |
| the Ever-Regent | heals troops in the forts next door too; Sunlance from turn 1 |
| the Great Thornmane | his whole side always fights as if in forest |
| the Ninth Fang | hires commanders in the field |
| Half-Death | land he takes is in Deep Wake at once |
| Mother Tallow | armies with her never burn down on a quiet turn |

What to notice: playing the same people twice with the other leader, does the second game feel different by turn 10?

## The wax economy, off until you choose it

New game, tick the Candlewake's preview box, then **Harvest: the Procession, for wax**. Play the Candlewake first, then fight them as the Crown.

1. **Wax pays for everything.** The horde is free or nearly, and it is trash. The elites cost wax, and one of each kind lifts the whole horde.
   Lose them and it breaks.
2. **Carry the dead home.** An army told to carry loads what it finds. At your capital or a pillar the load melts into wax; raised where it
   fell, it is a fighter now. Beaten on the way, it drops the load.
3. **Hoard or spend.** Unspent wax burns in the Great Candle: 75, 150 and 300 each give something, and spending takes it back.
4. **Raise a pillar.** 40 wax and a caster who stays two turns. It stands on the map for everyone to see, low while it rises. It deepens the wax around it, and anyone can take it and sell it.
5. **Against them:** snuff the wax beside your land for gold (the button is on their province's card), take the pillars, catch the carriers. Start early: on
   Normal and up the computer now sends a raiding party at their land until turn 24, while their candle is small.

The pillar's model is a stand-in; the three takes are `wax_pillar_0101` on the Review Table.

What to notice: is a big horde fun to move, or a chore? Is there ever a reason not to spend? As the Crown, did you see what was coming?

Computer against itself with wax on, 18 games, rivals raiding early: the Candlewake 8, the Clans 5, the Crown 2, and 3 with no winner by turn 60.
It was 8 of 18 before the raids too, so both looks are over your floor of a third. The Crown is the one to watch: 6 wins in those 36 games.

With named leaders on as well, the Candlewake runs hotter: 9 of 12, then 8 of 12 after the Dead Walk lost its morale bonus in wax games. Half-Death with
the Dead Walk wins most of them, and most likely it is his armies marching with nobody to lead them. Try wax and named leaders one at a time first.
