# Faction music: one theme, two layers (12-30, the owner)

What the owner wants: each people has a main theme and a battle theme that sit on top of each other. When a battle starts, the music
moves into the battle version at exactly the same moment of the tune; when it ends, it goes back into the main theme the same way.
"That's where I would like it to go eventually", once each people has a main theme everybody likes.

## How it can work

- **In the game.** Godot 4.5 has `AudioStreamSynchronized`: several streams started together, sample-locked, each with its own volume. The
  map and battle versions both play all the time and only the volumes move, so the change can come anywhere, or wait for the next bar.
  `ui/audio.gd` already picks a people's own theme (`own_theme`); it would hand both files to one player instead of cross-fading two.
- **What the files must share.** The same tempo to the sample, the same length, the same bars and the same chords.
- **How to get there (tried the same night, and it works).** The generated themes keep a machine-steady tempo: over two minutes the beats of
  all nine planning takes are within 4 to 19 ms of an even grid. So `tools/music/battle_layers.py` finds a theme's beat, bars, key and
  chords, writes three parts on them (drums; low strings and brass; horns, brass and choir), and cuts theme and layers to the same whole
  number of bars. On the Kingdom's ElevenLabs theme the attacks fall within 12 ms of the theme's own, and the notes agree 0.81 with its
  harmony (0.52 is the best of the eleven wrong keys). Three demos are in `review/faction_music_layers_1230/`. No person has heard them.
- **In the game.** `ui/audio.gd`: a theme with `"battle_layers"` in audio.json is one `AudioStreamSynchronized`; a battle moves only the
  layers' volumes (in over 0.35 s, out over 1.6 s). A people without layers keeps a battle theme of its own, or the shared one.
  Checked on a recording of the engine's own output (`tools/music/sync_check.gd`): through two battles the theme never skipped, and the
  layers were within one sample of it.
- The instruments are a free sound bank, so they sound plainer than the recordings under them. If the parts are right and the sound isn't,
  the same notes can go through better instruments, or a music editor.

## Order

1. The owner picks a main theme for each of the three peoples (the Ludo and ElevenLabs takes are in the review batch).
2. `python3 tools/music/battle_layers.py install <the pick> --who <people>` makes and installs its layers.
3. He hears them in the game; what he doesn't like is changed in `parts()` and made again.

## How big the battle is (12-30, the owner)

"It would be a sliding scale. We would just calculate army value": the battle version is made of layers (drums, then low brass, then full
brass and choir), and more of them come in the more the armies on both sides are worth. "Big moments like capitals, faction leaders fighting
other faction leaders" always bring the full set.

That needed one army value: `rules/army_value.gd` (docs/design-notes/army-value-1230.md). `ArmyValue.battle_size` is the lesser side's
value, half again when two rulers meet or a capital is at stake. Drums always, low strings and brass from 80, everything from 200: a first
setting, to be moved by ear.

## In the game since 30 December, as stand-ins

The three ElevenLabs planning themes and their layers are installed (`map_<people>.ogg` with `_drums`, `_low`, `_high`), so the next build plays them. The
pick between ElevenLabs and Ludo (`review/faction_music_1230`) is still Alex's, and nothing is recorded in the batch.

## The theme steps back as the battle grows (1 January)

Alex on the demos: really close, but the lute or harp is "a little bit too pronounced in the later, more intense battles"; "by the end, the loudest, most
robust instruments take the foreground". The theme had stayed at full volume, 3 to 4 dB over every layer.

Each layer in audio.json now has its own level (`volume_db`) and what the theme gives up when it comes in (`theme_db`): the theme is 2 dB down in a
skirmish, 5 in a battle, 10 in a great one, and comes back after. The high brass is then about 11 dB over the theme; before, about 3 under.
It is the whole theme that steps back: the harp is not a recording of its own. New demos: `review/faction_music_layers_0101/`.
