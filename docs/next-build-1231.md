# The next build: what to pull and what to try

Everything asked for on 30 December that could be finished without a pick is on the branch `claude/determined-einstein-6f5sop`.

## Pull and play

```bash
git fetch origin claude/determined-einstein-6f5sop
```

```bash
git switch claude/determined-einstein-6f5sop && git pull
```

Open the folder in Godot 4.5 and press Play. The first open imports the new art and takes a few minutes. LOWLIGHT has a branch of the same
name.

## Try these first

1. **Landmarks are on.** A province with a round picture on its plate holds one of eight kinds, guarded by a host of its own. Click the
   province: its card says what the place gives whoever holds it. Highnoon and Long March have Counting Stones, which stand on the land.
2. **Play the Clans.** Raiding pays at once, but land they hold is eaten down and stops paying. Land eaten bare becomes a **den**: it fills with Hearthkin
   for free, up to four, and once full its extras walk to your border dens by themselves. A den can raid the province next door and come home.
   Thorn Wild makes dens hold; Blood Pact makes them hit.
3. **Then the Crown.** The same land grows richer the longer they hold it in peace, and a raid knocks it back.
4. **Then the Candlewake** (tick their preview box). All thirteen of their figures are now 3D models, and the army's flame burns on their wicks. They play
   the **Procession**: they can't buy Wickwardens or Gleaners, and raise them from the dead of any battle, anybody's, by standing there a quiet turn.
5. **Nobody marches without a leader.** Click your ruler: "Marches with" chooses the army they lead. Lose a commander far from home: is getting those
   fighters moving again fair, or a chore?
6. **Army setup** is **T** in your capital. Drag a leader onto another army to swap.
7. **Listen.** Each people has its own music, and a battle adds drums, low brass and then everything over it, by how much the armies are worth.

Also in: the two long research tracks, the spellbook, the tighter army card with "Rough strength", the Candlewake's dripping menu.

**Balance, computer against itself:** 90 games on three maps, Crown 39%, Clans 39%, Candlewake 12%. The numbers were moved once for it (the Crown was
at 59%). It is level overall and not on each map: the Clans take 60% on Highnoon, the Crown 53% on Long March. `docs/cloud-run-1230-economy.md`.

**CONCURRENT** has a branch of the same name, and its "finished" list is now all ticked: the last two fresh players would both release it. Since
you last played: when a rival storms the same land as you, your odds are of ending up holding it; "Decided" waits while anyone can still
call on Fortune; and two columns marching at each other are drawn as two arrows.

## In the game as stand-ins, still waiting for your pick

They are in so you can see and hear them while you play. None is recorded as your choice; each is a batch in the Review Table
(`tools/review/README.md`).

| batch | in the game now | what to choose |
|---|---|---|
| `cw_models_1230` | thirteen standing Candlewake models, made from take 1 of `cw_figures_1230` | keep, or redo from take 2. March, strike and fallen poses are made only for the ones you keep |
| `commander_models_1230` | seven hired commanders, standing | the same, and take 1 or 2 of the marching, striking and fallen pictures |
| `faction_music_1230` | the ElevenLabs themes, with battle layers | ElevenLabs or Ludo, for each people |
| `landmark_models_1231` | a 3D model for each landmark, and picture 2 of the Crown's new one | the Reliquary's picture (1, 2 or 3) first: its model follows it. Then each model, and which take of the Noonmark, the Old Moot Ground and the Elk-run |
| `commanders_1230` | nothing: the Wick-Trimmer borrows the Lamplighter's model, the Fang-Sworn the Warchief's | the Wick-Trimmer with his shears; the Fang-Sworn cleaned up, 1 or 2 |

A stand-in stands still where the finished units march, strike and fall.

## Not in it

- **The Candlewake's wax economy** (bodies into wax, wax into ritual pillars). It is designed in `docs/design-notes/candlewake-economy-1230.md`, with
  five questions for you, and nothing of it is built.

## Landmarks: the Crown's, and models (31 December)

- **The Reliquary** is the Crown's own landmark, as the Old Moot Ground is the Clans' and the Barrowfield the Candlewake's. It pays 2 gold a turn to
  anyone who owns it. Crown land there also gains a point of prosperity every 3 turns, not 5. That is its whole gift, for a people who win by holding and
  building land. In a game without prosperity it is just the 2 gold, and its card says only that.
- **Where:** in the rich Free Hold beside each capital, so every seat has the same number of them. Its garrison is what it was, and a hold's ledger is still
  hidden there. Broadmead and the first game's map have no such hold, so they have none.
- **No deed.** With two research tracks the other two pay a deed in place of gold. This one keeps its gold: beside every capital, it would hurry everyone's Oath
  from the second turn.
- **Saves** made before it have none and play on as they were: what a province holds is saved on the province.
- **Every landmark stands on the land in 3D**, at the edge of the ground where armies stand; a hidden one only once it is found and only as your own view
  knows it. All are stand-ins from `landmark_models_1231`, none a pick. Without its file a landmark is its round picture on the plate, as before.
- **The Elk-run is on no map.** The notes put it in the Den's woods, but the deal never places it there, so its model is made and never seen. Unchanged here.
