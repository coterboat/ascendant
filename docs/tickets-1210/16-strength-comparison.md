# You can't compare your army's strength with an enemy's at a glance

**What a player sees:** your army card shows "Fighters: 37 · Rough strength: 598"; an enemy plate shows "≈60" (a head count). Whether
your 37 beat their 60 needs a hover on every target; a stack of cheap units and a stack of War Bears read the same.

**Evidence:** newcomer round 11 (T22, T27, T29; `docs/newcomer/round11-shots/122345_a29.jpg`): 37 against about 60 Clans "won 0 of 6";
43 against about 35 "likely loss" ("Bloodsworn heals half"); 43 in a palisade against about 20 only "close". Round 5 earlier: own army
"Rough strength: 312" against an enemy "≈50 fighters", no common measure. Round 11 also: a plate "4" against a card "5 fighters".

**Suggested fix (my pick first):** (a) show the same measure on both sides: a rival army seen in clear sight shows "≈ strength" on its
card next to its head count, and your own plates can show strength on hover; (b) on a selected army, tint each visible enemy plate by
the quick odds (green likely win, amber close, red likely loss), the same test battles the forecast already runs (cache per turn); (c)
make plates count the same thing as the card (fighters, ruler and commander included, as the card now does). Fog stays: under a
glimpse the measure is a range, as the head count is.

playtest: select a big army of yours next to three enemy stacks of different kinds; tell, without hovering, which you can beat.

**Status 12-17 (tickets lane, branch claude/ascendant-tickets-1217):** built (c6699bd): (c) plates count fighters like the card, (a) the plate hover has fighters and rough strength, (b) rival plates in clear sight wear a quick-odds mark with one of your armies selected.
