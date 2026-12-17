# Ticket 11: reads land_trace.gd rows and reports, for each "hold SHARE of 18 provinces at T turn ends running" win, where the games
# as played would have ended (the computer does not play for it). python3 tools/autoplay/land_share.py ROWS.jsonl
import json,statistics as st,sys
rows=[json.loads(l) for l in open(sys.argv[1]) if l.strip()]
F=['kingdom','beasts','candlewake']
print('games',len(rows),'actual median',st.median([r['turns'] for r in rows]))
print('share hold | ended by land | median len | q75 | <=16 | same winner | Crown/Clans/CW wins% | seat1/2/3%')
for share in [9,10,11,12]:
  for hold in [2,3,4,5]:
    L=[];same=0;byland=0;w={f:0 for f in F};seat=[0,0,0]
    for r in rows:
      run={f:0 for f in F};end=None;win=r['winner']
      for t,c in enumerate(r['land'],1):
        for f in F: run[f]=run[f]+1 if c[f]>=share else 0
        hit=[f for f in F if run[f]>=hold]
        if hit and t<r['turns']:
          end=t; win=max(hit,key=lambda f:(c[f],f)); break
      if end: byland+=1; L.append(end)
      else: L.append(r['turns'])
      same+= (win==r['winner'])
      if win: w[win]+=1; seat[r['seats'].index(win)]+=1
    n=len(rows); q=sorted(L)
    print(f"{share}/18 {hold}t | {byland} | {st.median(L)} | {q[int(.75*n)]} | {sum(1 for x in L if x<=16)} | {same} | "+'/'.join('%.0f'%(100*w[f]/n) for f in F)+' | '+'/'.join('%.0f'%(100*s/n) for s in seat))
