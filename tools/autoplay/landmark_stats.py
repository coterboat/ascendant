import json,glob,sys
from collections import Counter, defaultdict
from statistics import median
B=''  # usage: landmark_stats.py BENCH_OUTDIR [...]: who held which landmark income at turns 10 and 20, who broke which host first
N={'kingdom':'Crown','beasts':'Clans','candlewake':'Candlewake'}
for name in sys.argv[1:]:
    rows=[]
    for f in sorted(glob.glob(B+name+'/3w_*.jsonl')):
        rows+=[json.loads(l) for l in open(f) if l.strip().endswith('}')]
    n=len(rows); w=Counter(r.get('winner') or 'none' for r in rows)
    print('==',name,n,'games; wins',{N.get(k,k):v for k,v in w.items()},'median turns',median(r['turns'] for r in rows),'problems',sum(len(r.get('violations') or []) if isinstance(r.get('violations'),list) else int(r.get('violations') or 0) for r in rows)+sum(int(r.get('errors') or 0) for r in rows))
    for t in ['10','20']:
        g=defaultdict(list); rs=defaultdict(list); cnt=Counter(); have=0
        for r in rows:
            s=r.get('sites',{}).get(t)
            if s is None: continue
            have+=1
            for f in N:
                v=s.get(f,[0,0,[]]); g[f].append(v[0]); rs[f].append(v[1])
                for x in v[2]: cnt[(f,x)]+=1
        print(' turn',t,'(games that reached it:',have,')')
        for f in N:
            if g[f]: print('   %-10s mean gold %.1f research %.1f a turn; holds any in %d; sites %s'%(N[f],sum(g[f])/len(g[f]),sum(rs[f])/len(rs[f]),sum(1 for a,b in zip(g[f],rs[f]) if a+b>0),{k[1]:v for k,v in cnt.items() if k[0]==f}))
    # first guard broken per game, by site
    first=Counter(); fturn=defaultdict(list); bysite=defaultdict(Counter); siteturn=defaultdict(list)
    for r in rows:
        seen=set(); got=False
        for p in r.get('prizes',[]):
            if p.get('guard'):
                if not got: first[p['faction']]+=1; fturn[p['faction']].append(p['turn']); got=True
                key=p.get('site') or p['province']
                if (key,p['province']) not in seen:
                    seen.add((key,p['province'])); bysite[key][p['faction']]+=1; siteturn[(key,p['faction'])].append(p['turn'])
    print(' first guarded site broken by',{N[k]:(v,'median turn %s'%median(fturn[k])) for k,v in first.items()})
    for k in bysite: print('   site',k,{N[f]:(v,'median turn %s'%median(siteturn[(k,f)])) for f,v in bysite[k].items()})
    hb=defaultdict(Counter); ht=defaultdict(list)
    for r in rows:
        seen=set()
        for h in r.get('hosts',[]):
            if h['province'] in seen: continue
            seen.add(h['province']); hb[h['host']][h['faction']]+=1; ht[(h['host'],h['faction'])].append(h['turn'])
    for k in hb: print('   host',k,'first broken by',{N[f]:(v,'median turn %s'%median(ht[(k,f)])) for f,v in hb[k].items()})
    # winner vs first breaker
    same=sum(1 for r in rows if r.get('winner') and any(p.get('guard') for p in r.get('prizes',[])) and [p for p in r['prizes'] if p.get('guard')][0]['faction']==r['winner'])
    print(' first breaker went on to win in',same)
