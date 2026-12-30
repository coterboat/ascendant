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

1. **Army setup.** Put two armies in your capital and press **T**. Click fighters, then "Move here" on another army or the garrison. Drag a
   leader onto another army to swap. While your ruler stands alone, the first fighters you take off a leader go to the ruler; after that a
   Garrison row appears. "March…" on a row takes you to the map to pick where it goes.
2. **Nobody marches without a leader.** Click your ruler: "Marches with" chooses the army they lead. Then lose a commander far from home.
   Is getting those fighters moving again fair, or a chore?
3. **The army card.** The gap at the top is gone. Strength is now one measured number, "Rough strength", and the danger marks use it.
4. **Research** starts on the two long tracks, the Magic tab is a spellbook, and the first games teach that tree.
5. **The Candlewake's menu** still drips, and its candles now light the wax.

**Fixed since the build you played:** hovering a province while the army card was short of room could crash the game. A clean copy of this branch was pulled, opened and played into its first orders on 30 December.

**Balance, computer against itself (90 games, three maps):** Crown 38 wins, Clans 17, Candlewake 24. The Crown is probably too strong and
the Clans too weak. It was already so before the leader rule, and nothing has been retuned. More games now run to the turn cap (10, from 1).

**CONCURRENT** has a branch of the same name, and its "finished" list is now all ticked: the last two fresh players would both release it. Since
you last played: when a rival storms the same land as you, your odds are of ending up holding it; "Decided" waits while anyone can still
call on Fortune; and two columns marching at each other are drawn as two arrows.

## Waiting for your pick

Each is a batch in the Review Table (`tools/review/README.md`).

| batch | what to choose |
|---|---|
| `commander_models_1230` | The hired commanders in 3D: yes or no to each standing model, and take 1 or 2 of the marching, striking and fallen pictures. The other models are made from those. |
| `commanders_1230` | The Wick-Trimmer with his shears over the shoulder; the Fang-Sworn cleaned up, 1 or 2. |
| `cw_figures_1230` | The Candlewake's own fighters, 1 or 2 of each. |
| `faction_music_1230` | A main theme for each people, from Ludo or ElevenLabs. |
| `faction_music_layers_1230` | Not a pick, a listen: does the battle layered over the theme do what you meant? |

Nothing in these is in the game until you say so.
