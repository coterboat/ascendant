# candlewake_wax_kit: Ludo credits and prompts

Six painted pieces of wax for the Candlewake's melting interface (docs/cloud-run-1222-factionui.md). Five are in use now, built into
`assets/ui/skin/candlewake/wax_*.png` by `tools/art/faction_ui.py`; the corner slump is not used yet. **A verdict here installs nothing by
itself:** to drop a rejected piece, delete its entry (`wax_lip`, `wax_spill`, `wax_foot`, `wax_drip`, `wax_pool`) from the Candlewake's row in
`ui/skin/skin_data.gd`; without the foot or the drip the wax falls back to the plain drawn shape.

Every prompt was this block plus the piece's own line: "Game interface piece made of melting candle wax: pale warm tallow, soft and glossy, with a paler highlight where the light catches it and a warm darker shade underneath, slightly translucent at its thin edges, painted with soft shading and no dark outline, seen flat from the front, single piece centred with empty margin on every side, plain flat dark slate-blue background, no text, no candle, no flame. Piece: "

| item | credits (image + cut-out) | the piece's line |
|---|---|---|
| candlewake_wax_top_lip | 1.0 | a long thin horizontal lip of wax, like the rounded top edge of a slab of wax, almost straight, slightly uneven, nothing hanging from it. |
| candlewake_wax_side_run | 1.0 | one tall vertical run of wax that starts thin at the top and thickens as it travels down, ending in a rounded bead. |
| candlewake_wax_foot_curtain | 1.0 | a wide sagging curtain of wax hanging from a straight top edge: fat and uneven, lower on the left than on the right, with four drips of very different lengths joined together. |
| candlewake_wax_long_drip | 1.0 | one single long drip of wax hanging straight down from a small blob at the top, narrow in the middle, with a heavy teardrop bead at the bottom. |
| candlewake_wax_pool | 1.0 | a flat spreading pool of melted wax seen slightly from above, an uneven puddle with rounded lobes. |
| candlewake_wax_corner_slump | 1.0 | a lump of wax slumped over the top-right corner of a square block, folding down the right side. |
