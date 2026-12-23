import json,glob,gzip,statistics as st,collections as C
import os
H=os.path.dirname(os.path.abspath(__file__));F=['kingdom','beasts','candlewake']
G=[json.loads(l) for m in('noonfork','highnoon') for l in gzip.open(os.path.join(H,m+'.jsonl.gz'),'rt')]
print(len(G),'games')
def side(b,f): return next((s for s in b['sides'] if s['f']==f),None)
def pts(b,s):
    l=s['log'] or [{}]; return l[0].get('parts',{})
for f in F:
    B=[(g,b,side(b,f)) for g in G for b in g['battles'] if side(b,f)]
    W=[x for x in B if x[1]['winner']==f]; L=[x for x in B if x[1]['winner']!=f]
    opp=lambda b:sum(s['worth'] for s in b['sides'] if s['f']!=f)
    big=[x for x in B if x[2]['worth']+opp(x[1])>=200]
    def rate(q): return f"{sum(x[1]['winner']==f for x in q)}/{len(q)}"
    print('\n',f,'battles',len(B),'won',len(W),'| both armies 200+ gold:',rate(big))
    print('  worth ratio when fighting: median %.2f'%st.median(x[2]['worth']/max(1,opp(x[1])) for x in B),'| bringing more worth',rate([x for x in B if x[2]['worth']>opp(x[1])]),' less',rate([x for x in B if x[2]['worth']<=opp(x[1])]),' ratio .8-1.25',rate([x for x in B if .8<=x[2]['worth']/max(1,opp(x[1]))<=1.25]))
    print('  units med',st.median(x[2]['units'] for x in B),'no leader',rate([x for x in B if not x[2]['cmds'] and not x[2]['ruler']]),'led',rate([x for x in B if x[2]['cmds'] or x[2]['ruler']]))
    o=[-pts(x[1],x[2]).get('Overstretched',0) for x in B]
    print('  overstretched %d of %d, by 4: %d, mean %.1f'%(sum(v>0 for v in o),len(o),sum(v>=4 for v in o),st.mean(o)), 'opening morale median',st.median((x[2]['log'] or [{'morale':0}])[0].get('morale',0) for x in B),'base',st.mean(x[2]['base'] for x in B))
    print('   won at overstretch 0/1-3/4:',*[rate([x for x,v in zip(B,o) if v in r]) for r in((0,),(1,2,3),(4,5))])
    rt=[x for x in L if x[2]['routed']]
    print('  losses',len(L),'routed',len(rt),'with hp left median %.0f%%'%(100*st.median(x[2]['hp1']/max(1,x[2]['hp0']) for x in rt)),'| worth lost in lost battles/game %.0f'%(sum(x[2]['worth'] for x in L)/len(G)),'| dealt per own hp0 %.2f'%(sum(x[2]['dealt'] for x in B)/sum(x[2]['hp0'] for x in B)), '| hp per gold %.1f'%(sum(x[2]['hp0'] for x in B)/max(1,sum(x[2]['worth'] for x in B))))
    print('  capital falls',C.Counter((x['by'][:4],x.get('cheap')) for g in G for x in g['falls'] if x['faction']==f))
    ownland=[x for x in B if x[1]['owner']==f]; print('  on own land',rate(ownland),'on others',rate([x for x in B if x[1]['owner']!=f]))
for t in(12,16,20,25):
    print('T',t)
    for f in F:
        A=[g['stacks'][t-1].get(f,[]) for g in G if len(g['stacks'])>=t]
        A=[[a for a in q if a[0]>0] for q in A]
        frac=[];n=[];bigu=[];overu=[];loc=[]
        for q in A:
            tot=sum(a[2] for a in q)
            if not tot: continue
            by=C.defaultdict(int)
            for a in q: by[a[3]]+=a[2]
            frac.append(max(by.values())/tot); n.append(len(q)); loc.append(len(by)); bigu.append(max(a[0] for a in q)); overu.append(sum(a[0] for a in q if a[0]-a[1]>=2)/sum(a[0] for a in q))
        print('  ',f[:5],'armies %.1f in %.1f places, biggest gathering %.0f%% of worth, biggest stack %.0f units (median), units in overstretched stacks %.0f%%'%(st.mean(n),st.mean(loc),100*st.mean(frac),st.median(bigu),100*st.mean(overu)))
print('\n--- more')
for f in F:
    B=[(b,side(b,f),sum(s['worth'] for s in b['sides'] if s['f']!=f)) for g in G for b in g['battles'] if side(b,f)]
    L=[x for x in B if x[0]['winner']!=f]; T=sum(x[1]['worth'] for x in L)
    sm=[x for x in L if x[1]['worth']<.5*x[2]]; home=[x for x in sm if x[0]['owner']==f]
    print(f,'lost worth/game %.0f; in battles at under half the enemy worth: %d battles %.0f%% of it; of those on own land %d, no leader %d, median units %s'%(T/60,len(sm),100*sum(x[1]['worth'] for x in sm)/T,len(home),sum(not x[1]['cmds'] and not x[1]['ruler'] for x in sm),st.median(x[1]['units'] for x in sm)))
    e=[x for x in B if .8<=x[1]['worth']/max(1,x[2])<=1.25 and x[1]['worth']>=60]
    ov=lambda s:-pts(None,s).get('Overstretched',0)
    print('   even fights (60+ gold):',sum(x[0]['winner']==f for x in e),'/',len(e),'own overstretch %.1f enemy %.1f'%(st.mean(ov(x[1]) for x in e),st.mean(max(ov(s) for s in x[0]['sides'] if s['f']!=f) for x in e)),'opening morale %.1f vs %.1f'%(st.mean(x[1]['log'][0]['morale'] for x in e if x[1]['log']),st.mean(x[0]['sides'][1 if x[0]['sides'][0]['f']==f else 0]['log'][0]['morale'] for x in e if x[1]['log'])),'attacking',sum(x[0]['owner']!=f for x in e),'units %.0f vs %.0f'%(st.mean(x[1]['units'] for x in e),st.mean(sum(s['units'] for s in x[0]['sides'] if s['f']!=f) for x in e)),'routed in loss',sum(x[1]['routed'] for x in e if x[0]['winner']!=f),'by land owner w/n own',(sum(x[0]['winner']==f for x in e if x[0]['owner']==f),sum(x[0]['owner']==f for x in e)))
# when the Candlewake have the biggest army at T20 and lose
for f in F:
    a=[g for g in G if len(g['stacks'])>=20 and max(F,key=lambda q:sum(x[2] for x in g['stacks'][19].get(q,[])))==f]
    def big(g,q):
        by=C.defaultdict(int)
        for x in g['stacks'][19].get(q,[]): by[x[3]]+=x[2]
        return max(by.values(),default=0)
    print(f,'biggest total army at T20 in',len(a),'wins',sum(g['winner']==f for g in a),'| also the biggest single gathering in',sum(big(g,f)==max(big(g,q) for q in F) for g in a),'wins there',sum(g['winner']==f for g in a if big(g,f)==max(big(g,q) for q in F)))
print('\n--- parts')
for f in F:
    e=[(b,side(b,f)) for g in G for b in g['battles'] if side(b,f) and len(b['sides'])==2]
    e=[(b,s,next(o for o in b['sides'] if o is not s)) for b,s in e]
    e=[x for x in e if x[1]['worth']>=60 and .8<=x[1]['worth']/max(1,x[2]['worth'])<=1.25 and x[1]['log'] and x[2]['log']]
    for lab,k in(('own',1),('foe',2)):
        c=C.Counter()
        for x in e:
            for p,v in pts(None,x[k]).items(): c[p]+=v
        print(f,lab,len(e),'base %.1f'%st.mean(x[k]['base'] for x in e),{p:round(v/len(e),1) for p,v in c.most_common()},'breaks at %.0f%%'%st.mean(x[k]['log'][0]['break_pct'] for x in e),'dealt/hp0 %.2f'%(sum(x[k]['dealt'] for x in e)/sum(x[k]['hp0'] for x in e)),'hp/gold %.2f'%(sum(x[k]['hp0'] for x in e)/sum(x[k]['worth'] for x in e)),'led %.0f%%'%(100*st.mean(bool(x[k]['cmds'] or x[k]['ruler']) for x in e)))
