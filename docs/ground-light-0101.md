# The ground's light, both fixes together (1 January)

The build had one fix for the glaring plains (darker paint). `docs/ground-light-1231.md` has the other (the light added properly). This is the
second with the first's meadows, tufts and roads kept, and its paint brought back up to about the brightness the build had.

| Paint, as a share of its colour | build before | now |
|---|---|---|
| open grass | 0.80, and held under 0.625 | 0.94, limit 0.73 (grass stays under it) |
| dry hills | 0.84 | 0.97 |
| roads and sand | 0.68 | 0.82 |
| the gold seat's band | 0.74 | 0.82 |
| wax (red, green, blue) | 0.84, 0.84, 0.93 | 1.04, 1.03, 1.28 |

**What you see.** Greens are richer; forests, rock and roads are deeper and stand apart more; shadows and figures in a battle read more clearly.
The whole map is a little darker. Fogged land is nearly the same. Wax stays pale.

**Not changed.** Buildings, trees and figures are still lit the old way.

**Checked.** `tools/shots/ground_light_check.gd` passes: the same plains colour with no fog, in clear sight, and with the sun's shadows off.
That was on a software renderer; no real graphics card has been tried.

Pictures, the build before on the left: `docs/ground-light-0101-shots/` (`fog.jpg` was taken before the last change to the wax's tone).
