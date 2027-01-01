# The next build, 1 January, second part: light and battle music

On the branch `claude/lucid-turing-g6km93`. It holds everything in `docs/next-build-0101.md`, and these two.

```bash
git fetch origin claude/lucid-turing-g6km93
```

```bash
git switch claude/lucid-turing-g6km93 && git pull
```

- **The ground's light.** Richer greens, deeper forests and roads, and figures and shadows that stand out more in a battle. The whole map is a little
  darker, as Alex wanted. `docs/ground-light-0101.md`.
- **Battle music.** The map theme and its harp step back as the battle grows: a little in a skirmish, a lot in a great battle, where the brass leads. They
  come back after. All three peoples. `docs/design-notes/faction-music-1230.md`.

- **The pillar of wax** is the braid, take 2 of the three on the Review Table.

To try: a small fight and then a big one with the sound on (both sides' armies worth 200, or a capital or two rulers, bring in everything); then the
whole map with fog off. On your own graphics card, this prints PASS or FAIL for the light:

```bash
$GODOT --path . --resolution 800x450 -s res://tools/shots/ground_light_check.gd
```
