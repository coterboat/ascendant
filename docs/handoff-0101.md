# Handoff, 1 January 2027: Ascendant

For the next session. Everything is pushed on `claude/determined-einstein-6f5sop`: start from that branch, not `main`. Nothing was left running.
`docs/next-build-0101.md` says what the build has and how to try it; `docs/next-build-1231.md` is the day before.

## Where it stands

- In the build: the meadow map with thin borders, eight landmarks in 3D, the Crown's Reliquary, the wax pillar. Off by default, chosen in New game:
  the **wax economy** (Harvest: the Procession, for wax) and **named leaders** (on the Rulers row).
- Tests: 3,262 passed, 0 failed, and a clean compile check, on `81fe2a18`. After it came one rule change (`69545a63`, the Dead Walk gives no morale
  in a wax game). Only the files around it were rerun (23 files, all passed), **not the full suite**: run that before the next big merge.
- Two faults that stopped games are fixed, each with a test: a rival's fogged view of a rule the Clans have by research, and a pillar that outlived
  the Candlewake. A save broken by the first should load now; no real one was tried.

| Computer against itself | games | Crown | Clans | Candlewake | nobody by turn 60 |
|---|---|---|---|---|---|
| wax, before the early raids | 18 | 4 | 3 | 8 | 3 |
| wax, rivals raid until turn 24 | 18 | 2 | 5 | 8 | 3 |
| wax and named leaders | 12 | 0 | 3 | 9 | 0 |
| the same, the Dead Walk without its morale | 12 | 1 | 3 | 8 | 0 |

## Alex is judging now

Alex opened the Review Table on the Mac on 1 January to go through these. None is recorded as a pick yet.

| Batch | What | Card |
|---|---|---|
| `landmark_models_1231` | the Reliquary's picture first (3 takes), then the landmark models | ASC-LANDMARK-3D |
| `wax_pillar_0101` | the pillar, 3 takes; take 3 stands in | ASC-WAX-PILLAR |
| `cw_models_1230`, `commander_models_1230`, `faction_music_1230`, `commanders_1230` (3 left) | models, music, portraits | ASC-PICKS-1230 |
| `faction_music_layers_1230` | do the three battle-music demos do what was meant? | ASC-LAYERS-1230 |

- **The clicks stay on the Mac.** They are saved in `review/<batch>/review.json`, which git ignores, so a plain commit misses them. They reach a cloud
  session with `git add -f review/*/review.json`, a commit and a push, or said in chat and recorded with `review.decide`.
- Then: make the Reliquary's model from the picture picked (`tools/ludo/asc_3d_landmarks*.py`; today's came from one of the three), install the picks,
  redo the rejects as a new batch.

## Next, in the order I would take it

1. The review picks, as above.
2. **The ground's light.** The session "Fix glaring yellow plains in no-fog games" has a second fix, committed only in its own container until Alex
   tells it there to push `claude/ground-light-1231` (card GROUND-LIGHT). Ours darkens the paint; theirs fixes how the renderer adds the sun. **Never
   stack them as they are**: too dark. Once it is pushed, try its light under our meadows and roads with the paint brought back up, and show Alex
   before and after.
3. **Wax with named leaders runs hot** (8 of 12). Most of it is Half-Death's builds. My guess, untested: his armies marching with nobody to lead them.
   Test that one thing first. Alex wants the faction to feel overpowered, and not to get deep into balance yet, so this is not urgent.
4. The Crown wins little in wax games: 6 of 36. Too few games to act on; watch it.
5. Small: research panel lines at 125% text (`_link` in `ui/research_panel.gd`), wax in the primers, Elk-run's model is on no map, issue 302.

Later, and not to be started unasked: army-specific counters, scripting a battle beforehand, a great unit at a candle stage, a leader builder,
raising your own leader, granaries, roads, the fourth people.

## What Alex has said (typed), worth keeping in front of you

- Wax: the Candlewake should win "a third of the games at minimum on average" and "should be overpowered or should feel overpowered"; killing the elites
  makes the army fall apart, but no automatic sniping; the counter is "definitely just harassing them early in some capacity, and before we get to army
  specific counters".
- "We don't want to get too into the weeds of balancing right now"; "be reasonable about how often balance tests are run".
- The computer player never goes passive. The other three peoples stay held until the first three are playtested.
- Any comparison of takes goes to the Review Table, and the verdicts are Alex's. Show before and after pictures when something visible changes.
- Never push to `main`, no pull request unless asked, no force-push. Keys are added by the network proxy: never print one or ask for one in chat.
- Still open: ASC-WAX-1 (what carrying the dead costs an army) and ASC-WAX-6 (what the biggest hoard gives). My picks are built in both.

## Working here

- Cloud Godot: `/opt/godot/godot-4.5.1`, if the environment still has it (`export GODOT=...`). After a pull with new classes or models, run
  `$GODOT --headless --path . --import` once.
- All tests: `JOBS=3 tools/test_parallel.sh OUTDIR`, about 35 minutes; some: add `name1,name2`. One: `-s tests/runner.gd -- --only=NAME`. A script error
  hangs a headless Godot, so always use `timeout`.
- Balance: `tools/balance/check.py` (`docs/balance-testing.md`), which now stops on a script error; `tools/balance/ends.py` lists who won each game and
  how. Do not edit a checkout while games play from it: use a worktree. Commit the new ledger rows and the cache folder (`git add -f`).
- Pictures: `tools/shots/wax_shots.gd`, `landmark_shots.gd`, `leader_shots.gd`, `pillar_shots.gd`, run with `xvfb-run` and `--rendering-driver opengl3`.
- Ludo from the cloud: set `LUDO_API_KEY=injected-by-proxy`. It had 1,684 credits before the pillar, which spent 13.5.
- Design notes: `docs/design-notes/candlewake-economy-1230.md`, `leaders-1230.md`, `clan-dens-1230.md`, `faction-music-1230.md`.
- Opening things on Alex's Mac failed: Claude Code there is signed in to a different account than the desktop app. Give the command instead. Asking also
  limits the session to trusted devices for good, which is why Alex is moving to a new one. Do not ask for the computer unless it is really needed.
