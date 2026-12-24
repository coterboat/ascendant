#!/usr/bin/env python3
"""Who takes whose land in games of three, against what each rival's share of the land would give (turns 11 to 26), and who starts
battles with no leader. python3 tools/autoplay/pile_report.py 'DIR/*.jsonl' ...   (job_trace.gd's rows)"""
import json,glob,sys
from collections import Counter
F=["kingdom","beasts","candlewake"]
G=[json.loads(l) for a in sys.argv[1:] for f in glob.glob(a) for l in open(f)]
print(len(G),"games"); pair=Counter();exp=Counter();rank=Counter();rexp=Counter();mar=[]
for g in G:
  for t,by,was,*_ in g["caps"]:
    if not 11<=t<=26 or by not in F or was not in F: continue
    r=g["turns"][t-1]; L={f:r.get(f,{}).get("land",0) for f in F}
    third=[f for f in F if f not in(by,was)][0]
    if L[third]==0: continue
    pair[by,was]+=1; tot=L[was]+L[third]
    exp[by,was]+=L[was]/tot; exp[by,third]+=L[third]/tot
    k="ahead" if L[was]>L[third] else "behind" if L[was]<L[third] else "level"
    rank[by,k]+=1
    if L[was]!=L[third]:
      hi=max(L[was],L[third])/tot; rexp[by,"ahead"]+=hi; rexp[by,"behind"]+=1-hi
for a in F: print(a,"takes",{b:"%d (by land %.0f)"%(pair[a,b],exp[a,b]) for b in F if b!=a},"| from the rival",{k:"%d (by land %.0f)"%(rank[a,k],rexp[a,k]) for k in("ahead","behind")},"level",rank[a,"level"])
for f in F:
  S=[(b["w"]==f,s) for g in G for b in g["battles"] if all(x["f"] in F for x in b["s"]) for s in b["s"] if s["f"]==f]
  un=[x for x in S if not x[1]["led"]]; st=[x for x in un if "rival" in x[1]["j"]]
  print(f,"leaderless battles",len(un),"started by marching at a rival",len(st),"won",sum(x[0] for x in st),"| other jobs",Counter(max(x[1]["j"],key=x[1]["j"].get) if x[1]["j"] else "none" for x in un if "rival" not in x[1]["j"]).most_common(4))
