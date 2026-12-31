# The ground's light: why plains went yellow with fog off (31 December)

**What it was.** Not the glow: switching it off moves Goldacre by 3 of 255 at most. The Compatibility renderer draws a light with shadows in a second
pass and adds it to the first after both are in sRGB ([Godot's own docs](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html)
say so). The ambient light and the distance haze were in the first pass, so bright ground ran past 255 in red and green, and green showed as yellow.

**The fix.** `ground_cel.gdshader` adds the ambient and the haze itself, in the sun's own pass. The first pass is black, so nothing is added wrongly.
`WorldView.sync_ground_light` keeps both equal to the environment's.

| Goldacre, on screen | before | after |
|---|---|---|
| no fog | (254,255,112) | (191,234,74) |
| fog on, set to clear sight | (254,255,112) | (191,234,74) |
| the sun's shadows off (one pass: the reference) | (193,235,81) | (191,234,74) |
| fog on at turn 1 (glimpsed) | (195,229,125) | (139,166,82) |

**Fog on and off.** Land in the same sight is the same colour with fog on and off, before and after. Goldacre at turn 1 is *glimpsed*, not in clear
sight (only land you own or stand on is), so it still wears the glimpse's darker, misty look, as `design/UX_WAR_TABLE.md` asks.

**What else changes.** All the ground is less bright, in fog games and in battles too. Roads and shadows that had washed out show again.

**Not changed.** Models, trees and buildings (`model_cel.gdshader`) are lit the same wrong way, and so is the "painted" look. Their colours were
picked by eye under it, so putting them right is an art decision.

**Check it on a real graphics card.** This was measured on a software renderer (llvmpipe) only. In a window, this prints the card's name and PASS or FAIL:

```bash
$GODOT --path . --resolution 800x450 -s res://tools/shots/ground_light_check.gd
```

Pictures, before on the left: `docs/ground-light-1231-shots/`.
