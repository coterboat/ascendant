# Ludo accessories on Ascendant's figures: an experiment (art lane, 12-10)

The owner asked (via the director): "this ludo accessories could also work for concurrent/ascension. experiment with some possibilities there".
This note covers what I tried on Ascendant's Crown and Clans figures, what it cost, where it breaks, and what I recommend. The
review batch is `review/accessories_experiment/` on `claude/ascendant-review-1209` (12 items, all labelled experiments/alternates; nothing
replaces shipped art). The contact sheet is `review/accessories_experiment/contact_sheet.jpg` (and
[here, beside this page](ludo-accessories-experiment-contact.jpg)).

The Candlewake caster's staff and candle-crown **wait on ASC-CW-BASE**: the base gate refuses any Candlewake model until the owner
judges the Candlewake base, so I made no Candlewake kit.

## What the pipeline is

Three free calls do the fitting:
- `fitDirectionalAccessory` fits one item GLB to one bone and returns a placement plus checks: `sink`, `inside`, `grip_gap`, and `through` for helmets.
- `attachDirectionalAccessories` puts up to 8 items on the rigged model and returns one GLB of the model holding them.
- `previewDirectionalSprites` shows a few frames from two to four facings.

The charged calls make the pieces and the renders:
- a rigged body (`create3DModel` with `rig`, or `rigModel` on a model we already have);
- each item (a picture, then `create3DModel`);
- optionally a generated clip (`createAnimation`);
- the renders (`createDirectionalStills` at 0.5 per facing, `createDirectionalSprites` at 1 per facing).

For a 3D game the attached GLB is itself the product: Godot loads it, and the items are separate parts under their bones.

## What I made

| unit | route | kit | picture |
|---|---|---|---|
| Crown Spearman | new rigged body (from the accepted concept, hands emptied) | spear + round shield | `still_spearmen_spear_shield_SW.png`, march sheets SW/SE |
| Clans Tusker | new rigged body | stone club, then a war axe (kit swap on one rig) | `still_tuskers_club_SW.png`, `still_tuskers_axe_SW.png`, axe march |
| Crown Spearman, **the shipped model** | `rigModel` on `assets/models/units/kingdom/spearmen_ready.glb` | gilded great helm (a Royal Armories look) | `still_spearmen_shipped_great_helm_SW.png` |
| King Corvane, **the shipped ruler model** | `rigModel` on `assets/models/rulers/aurel_king_ready.glb` | royal standard on the back | `still_aurel_king_standard_SW.png` |

## What works

- **Kit swaps on one rig.** One Tusker body with a club, then with an axe, differs only by the item: an upgrade or a transformation
  can show on the figure without a new model.
- **The shipped models rig.** `rigModel` (1 credit) on the game's own posed `_ready.glb` gave a skeleton good enough to walk and hold
  items (the King and the Spearman).
- **Back-mounted items are the most robust.** The spine doesn't swing, so the King's standard (back bone, 220%, raised 8%) holds one pose
  in every frame. It reads from SW and SE and is edge-on from E and W.
- **Stills for 2D places.** `createDirectionalStills` at 0.5 a facing gives a full-figure picture of the exact dressed soldier, for a
  stand-in card or a plate. It is not a 3:4 head-and-shoulders portrait: the portraits stay their own art.

## The problems, and what fixed them

1. **The spear flipped between upright and levelled** (the director's note on the first sheet). An item is rigid on the wrist, so it
   follows every turn of the hand.
   - Tried, and failed:
     - the `march_forward` preset (charge-like, the spear swings);
     - `walk_formal_loop_quaternius` (the shield hides the spear and it still swings);
     - fixed turns on the spear (forward ±40, out ±40, combinations). These only move the problem between facings: the wrist is the
       wrong place to correct it.
   - **Fixed** with a generated clip: `createAnimation`, 0.5 credits a variant, with `right_hand: "grip"`, `left_hand: "grip"`, `loop`,
     `keep_facing`, and a prompt asking for "the right forearm held vertical and still beside the body as if gripping a tall upright
     pole". Of the two variants, one kept the spear in one pose in every frame: upright from SW, at a fixed forward slope from SE. The
     other hid the spear behind the shield.
   - Lesson: for a held weapon, the clip matters more than the fit. Pick or generate a clip whose hand doesn't turn.
2. **Long weapons came out toy-sized.** The auto-fit sizes an item to the hand. The spear needed 150%, the club 170% and the standard
   220%.
3. **The club pointed forward like a lance, or hid behind the body.** As a `blade` it points forward from the fist. Turned 90° about
   the `out` axis at 170% it rests upright over the shoulder and reads in all four facings I checked (SW, SE, E, W). Its checks:
   sink 2.3%, inside 11.6% (the haft runs into the forearm).
4. **The shield lay flat as the arm swung.** Turned 90° about `up`, it faces outward from SW and goes edge-on from SE.
5. **A helmet over a baked helmet.** The great helm on the shipped Spearman reports `through` 36%: the original helmet and plume poke
   through. Clean headgear needs a bare-headed base.
6. **Baked weapons still swing.** On the shipped Spearman the spear is part of the mesh, skinned to the arm, so it swings in a walk.
   The shipped models suit back and head items, not new hand items.
7. **Turn axes are not intuitive.** Expect a few free preview rounds per item.
8. **Previews fail now and then.** Only one preview runs at a time per account, and other lanes share the account, so about one in
   four of my previews came back empty and had to be retried.

## Cost per unit, as measured

| route | credits |
|---|---|
| New rigged body: picture 0.5 + rigged model 5 | 5.5 |
| Each new item: picture 0.5 + model 4 | 4.5 |
| Rig a shipped model (`rigModel`) | 1 |
| A generated clip (per variant) | 0.5 |
| Fitting, attaching, previews | free |
| A 2D still, per facing | 0.5 |
| An 8-facing sprite set (one clip) | 8 |

- Spearman, new body with spear and shield, one still: **15** (5.5 + 9 + 0.5).
- Tusker, new body with club: **10.5**. Adding the axe as a swap: **+4.5**.
- Shipped Spearman plus helm: **6** (1 + 4.5 + 0.5). Shipped King plus standard: **6**.
- The whole experiment cost **35** on top of the wave-1 bodies and sheets (40.5).

## Which units it suits

- **Suits:** one-item, one-hand units, and back or head items.
  - Tusker with club or axe: a single heavy weapon, upright over the shoulder, reads in every facing.
  - A standard on the back: the King, or a banner bearer.
  - A crown, hat or helmet, on a bare-headed body.
- **Suits with work:** a spear and a shield together (the Spearman). It needs a generated clip with still forearms, and from some
  facings the spear sits at a slope rather than upright.
- **Doesn't suit:**
  - **the shipped posed models for hand items** (their weapons are baked in and swing);
  - **cloaks** (an item is rigid, so a cloak can't hang or move);
  - **anything held two-handed** (an item is held by one bone);
  - **the Candlewake**, until ASC-CW-BASE is judged.

## Recommendation

1. Worth a ticket for the rig line (#228), if the battle playback gets a skeleton player. Rigged bodies plus fitted kit would let
   upgrades and transformations show on the figure (Royal Armories, the Celestial Host's sun-spear) for about 4.5 credits an item
   instead of a new model family.
2. Make new bodies bare-handed and bare-headed (as the Spearman and Tusker here), not the shipped posed models. Keep weapons as items.
3. For each weapon class, generate one clip with the right hand pose and reuse it. Join several clips into one animation before
   rendering sheets.
4. Use the dressed models' stills for 2D stand-in cards and plates, but keep the 3:4 portraits as they are.
5. Owner's call: none of this replaces the shipped models. Everything in `review/accessories_experiment/` is for comparison.


![Contact sheet](ludo-accessories-experiment-contact.jpg)
