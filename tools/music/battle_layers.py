#!/usr/bin/env python3
"""Battle layers for a people's map theme (12-30, Alex: main theme and battle theme "sit on top of each other").

A generated theme keeps a machine-steady tempo, so parts can be laid over it without a sound editor: this finds its beat, bars, key and
chords, writes three parts on them (drums; low strings and brass; horns, brass and choir), plays them with the FluidR3 instruments (MIT)
and cuts everything to the same whole number of bars, so theme and layers loop together. ui/audio.gd ("battle_layers") plays them locked.

  python3 tools/music/battle_layers.py demo THEME.mp3 --meter 4 --who kingdom --out DIR     one mp3: the map, a skirmish, the map, a battle, the map,
                                                                                         a great battle, the map
  python3 tools/music/battle_layers.py install THEME.mp3 --meter 4 --who kingdom            the picked theme and its layers into assets/audio/music
  python3 tools/music/battle_layers.py remix game --who kingdom --out DIR                   the demo again from the files in the game, at audio.json's levels
  python3 tools/music/battle_layers.py judge THEME.mp3 --meter 4 --who kingdom              how well beat and notes agree

Needs numpy, ffmpeg, and: apt-get install fluidsynth fluid-soundfont-gm. --bpm N when the beat it finds is wrong (a waltz's is often 4/3 of it)."""
import argparse, json, os, struct, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np

LOW=22050; HOP=256; WIN=2048
def load_low(p):
    raw=subprocess.run(["ffmpeg","-v","error","-i",p,"-ac","1","-ar",str(LOW),"-f","f32le","-"],capture_output=True,check=True).stdout
    return np.frombuffer(raw,np.float32)
def spec(x,win=WIN,hop=HOP):
    n=1+(len(x)-win)//hop
    i=np.arange(win)[None,:]+hop*np.arange(n)[:,None]
    return np.abs(np.fft.rfft(x[i]*np.hanning(win),axis=1))
def onset(S):
    L=np.log1p(20*S); d=np.maximum(L[1:]-L[:-1],0).sum(1); d=np.concatenate([[0],d])
    k=np.ones(43)/43; d=np.maximum(d-np.convolve(d,k,"same"),0); return d/d.std()
def tempo(o,lo=60,hi=150):
    fr=LOW/HOP; o=o-o.mean(); n=1<<int(np.ceil(np.log2(2*len(o)))); a=np.fft.irfft(np.abs(np.fft.rfft(o,n))**2)[:len(o)]
    best=[]
    for bpm in np.arange(lo,hi,0.1):
        p=60*fr/bpm; s=sum(np.interp(p*k,np.arange(len(a)),a) for k in (1,2,4,8))/4
        best.append((s/a[0]*np.exp(-0.5*(np.log2(bpm/95)/0.7)**2),bpm))
    return sorted(best,reverse=True)
def track(o,bpm,tight=400):
    fr=LOW/HOP; p=60*fr/bpm; n=len(o); C=o.copy(); B=-np.ones(n,int)
    lag=np.arange(int(p*0.6),int(p*1.6)); pen=-tight*np.log(lag/p)**2
    for t in range(lag[-1],n):
        s=C[t-lag]+pen; j=s.argmax(); C[t]=o[t]+s[j]; B[t]=t-lag[j]
    t=n-int(p)+C[n-int(p):].argmax(); out=[]
    while t>0: out.append(t); t=B[t]
    return np.array(out[::-1])/fr
def chroma(x,times):
    S=spec(x,8192,1024); f=np.fft.rfftfreq(8192,1/LOW); m=(f>55)&(f<2000); pc=np.round(12*np.log2(f[m]/440)+69).astype(int)%12
    A=np.sqrt(S[:,m]); C=np.stack([A[:,pc==k].mean(1) for k in range(12)],1); t=(np.arange(len(S))*1024+4096)/LOW
    lowm=(f>40)&(f<260); lp=np.round(12*np.log2(f[lowm]/440)+69).astype(int)%12; Lo=np.stack([S[:,lowm][:,lp==k].mean(1) for k in range(12)],1)
    out=[(C[(t>=a)&(t<b)].mean(0),Lo[(t>=a)&(t<b)].mean(0)) for a,b in zip(times[:-1],times[1:])]
    return np.array([o[0] for o in out]),np.array([o[1] for o in out])
N="C Db D Eb E F Gb G Ab A Bb B".split()
MAJ=np.zeros(12);MAJ[[0,4,7]]=[1,.8,.9]; MIN=np.zeros(12);MIN[[0,3,7]]=[1,.8,.9]
KM=np.array([6.35,2.23,3.48,2.33,4.38,4.09,2.52,5.19,2.39,3.66,2.29,2.88]); Km=np.array([6.33,2.68,3.52,5.38,2.60,3.53,2.54,4.75,3.98,2.69,3.34,3.17])
def tuning(x):
    S=spec(x[LOW*20:LOW*60],16384,8192); f=np.fft.rfftfreq(16384,1/LOW); m=(f>200)&(f<1500); P=S[:,m]; q=12*np.log2(f[m]/440); 
    pk=(P[:,1:-1]>P[:,:-2])&(P[:,1:-1]>P[:,2:])&(P[:,1:-1]>P.mean(1)[:,None]*8); w=P[:,1:-1]*pk; ang=2*np.pi*(q[1:-1]%1); z=(w*np.exp(1j*ang)).sum(); return np.angle(z)/2/np.pi*100
def analyse(p,meter,bpm=None):
    x=load_low(p); o=onset(spec(x)); b=bpm or tempo(o)[0][1]; t=track(o,b); k=np.arange(len(t)); per,off=np.polyfit(k,t,1); 
    while off>per: off-=per
    off+=WIN/2/LOW   # an attack shows in the window it is in the middle of
    t=off+per*np.arange(int((len(x)/LOW-off)/per)+1); C,L=chroma(x,t); C=C/np.maximum(np.linalg.norm(C,axis=1,keepdims=True),1e-9)
    tot=C.mean(0); key=max(((np.corrcoef(np.roll(KM,r),tot)[0,1],r,"major") for r in range(12)),default=None); key=max([key]+[(np.corrcoef(np.roll(Km,r),tot)[0,1],r,"minor") for r in range(12)])
    ch=np.linalg.norm(np.diff(C,axis=0),axis=1); on=np.interp(t,np.arange(len(o))*HOP/LOW,o); lo=L.sum(1)
    sc=[(np.mean(ch[(i-1)%meter::meter])/ch.std()+0.5*np.mean(lo[i::meter])/lo.std()+0.3*np.mean(on[i::meter]),i) for i in range(meter)]
    down=max(sc)[1]; bars=[]
    scale=[(key[1]+i)%12 for i in ([0,2,4,5,7,9,11] if key[2]=="major" else [0,2,3,5,7,8,10,11])]
    T=[(r,q) for q in "Mm" for r in range(12)]
    E=[]
    step=2 if meter==4 else meter      # a chord lasts half a bar of four, or a bar of three
    for i in range(down,len(C)-step+1,step):
        c=C[i:i+step].mean(0); l=L[i:i+step].mean(0); c=c-c.min(); c/=np.linalg.norm(c)+1e-9; l=l/(np.linalg.norm(l)+1e-9)
        E.append([ (np.roll(MAJ if q=="M" else MIN,r)@c)/np.linalg.norm(MAJ)+0.3*l[r]+0.1*l[(r+(4 if q=="M" else 3))%12]+(0.06 if all((r+j)%12 in scale for j in ((0,4,7) if q=="M" else (0,3,7))) else -0.05) for r,q in T])
    E=np.array(E); V=E[0].copy(); back=[]
    for e in E[1:]:
        s=V[:,None]-0.03*(1-np.eye(24)); back.append(s.argmax(0)); V=s.max(0)+e
    j=V.argmax(); path=[j]
    for bk in back[::-1]: j=bk[j]; path.append(j)
    path=path[::-1]; fit=[E[i,j]-np.median(E[i]) for i,j in enumerate(path)]
    return {"file":p.split("/")[-1],"seconds":len(x)/LOW,"bpm":60/per,"offset":float(off),"beat":per,"meter":meter,"step":step,"down":int(down),"downs":[round(float(s[0]),2) for s in sorted(sc,key=lambda s:s[1])],
      "key":N[key[1]]+" "+key[2],"tuning_cents":round(float(tuning(x)),1),"chords":[N[T[j][0]]+("m" if T[j][1]=="m" else "") for j in path]}
SF="/usr/share/sounds/sf2/FluidR3_GM.sf2"; SR=44100
NAMES="C Db D Eb E F Gb G Ab A Bb B".split()
def midi(notes,progs,path):
    """notes: (start s, end s, channel, key, velocity); one tick a millisecond"""
    ev=[(0,0,bytes([0xC0|c,p])) for c,p in progs.items() if c!=9]
    for c,(pan,vol) in {c:PAN.get(c,(64,100)) for c in progs}.items(): ev+=[(0,0,bytes([0xB0|c,10,pan])),(0,0,bytes([0xB0|c,7,vol])),(0,0,bytes([0xB0|c,91,70]))]
    for a,b,c,k,v in ((max(a,0),max(b,a+.02,.02),c,k,v) for a,b,c,k,v in notes): ev+=[(round(a*1000),2,bytes([0x90|c,int(k),int(np.clip(v,1,127))])),(round(b*1000),1,bytes([0x80|c,int(k),0]))]
    ev.sort(key=lambda e:(e[0],e[1])); out=b"\0\xff\x51\x03"+(1000000).to_bytes(3,"big"); last=0
    for t,_,d in ev:
        n=t-last; last=t; v=[n&127]; n>>=7
        while n: v.append((n&127)|128); n>>=7
        out+=bytes(v[::-1])+d
    out+=b"\0\xff\x2f\0"; open(path,"wb").write(b"MThd"+struct.pack(">IHHH",6,0,1,1000)+b"MTrk"+struct.pack(">I",len(out))+out)
PAN={0:(64,110),1:(44,100),2:(84,100),3:(40,100),4:(88,100),5:(64,100),9:(64,115)}
def parts(m):
    beat=m["beat"]; meter=m["meter"]; bar=beat*meter; t0=m["offset"]+m["down"]*beat; n0=int(np.floor(t0/bar+0.1)); t0-=n0*bar   # back to the first bar line in the file
    per=meter//m["step"]; tot=int(round((m["length"]-t0)/bar+0.02)); ch=[None]*(n0*per)+m["chords"]
    if n0: ch[:n0*per]=ch[4*per:4*per+n0*per] if len(ch)>5*per else [ch[n0*per]]*n0*per      # a first bar nobody measured: as four bars on
    ch=(ch+[ch[-1]]*tot*per)[:tot*per]
    R=np.random.default_rng(7); hum=lambda a=6:R.normal(0,a)
    tri=lambda c:(NAMES.index(c.rstrip("m")),7 if m["who"]=="beasts" else 3 if c.endswith("m") else 4)      # the Clans play open fifths over their drone
    near=lambda pc,lo:lo+(pc-lo)%12
    drums,low,high=[],[],[]; D,L,H=(lambda *a:drums.append(a)),(lambda *a:low.append(a)),(lambda *a:high.append(a))
    vo=None
    for i in range(tot):
        cs=ch[i*per:i*per+per]; c=cs[0]; at=lambda x:tri(cs[min(int(x//m["step"]),per-1)]); r,th=tri(c); t=t0+i*bar; ph=i%8; end=ph==7; half=i%4==3
        b=lambda x:max(t+x*beat,0.0)
        # 1: drums: timpani on the chord, a deep drum, a march on the snare
        ti=near(r,38); fi=near((r+7)%12 if len(set(cs))==1 else at(2)[0],38)
        for x,k,v in ((0,ti,100),(meter/2 if meter==4 else 2,fi if meter==4 else ti,78)): D(b(x),b(x)+beat*0.9,0,k,v+hum())
        if half: [D(b(meter-1+j/4),b(meter-1+j/4)+beat/4,0,near(at(meter-1)[0],38),62+12*j+hum()) for j in range(4)]
        D(b(0),b(1),1,38,112+hum()); 
        if meter==4: D(b(2.5),b(3),1,38,84+hum()); D(b(3),b(3.5),1,41,92+hum())
        else: D(b(1.5),b(2),1,41,74+hum()); D(b(2),b(2.5),1,38,86+hum())
        pat={4:[(0,84),(.75,50),(1,72),(1.5,54),(1.75,60),(2,80),(2.75,50),(3,74),(3.25,48),(3.5,62),(3.75,68)],3:[(0,70),(1,56),(1.5,46),(2,62),(2.5,50),(2.75,56)]}[meter]
        if end: pat=[(j/4,44+60*j/(4*meter)) for j in range(4*meter)]
        for x,v in pat: D(b(x)+R.normal(0,.004),b(x)+beat*.2,9,38,v*.8+hum(4))
        if ph==0: D(b(0),b(3),9,49 if i else 57,78)
        # 2: low strings driving in eighths, low brass on the roots
        for j in range(meter*2):
            q,tq=at(j/2); st=[0,0,7,0] if meter==4 else [0,0,7,0,12,7]; s_=st[j%len(st)]+(12 if meter==4 and j==4 else 0); bl=near(q,36)
            a=b(j/2); v=88 if j%(4 if meter==4 else 2)==0 else 66
            L(a,a+beat*.36,0,bl+s_,v+hum()); L(a,a+beat*.36,1,bl+12+s_,v-8+hum())
        for k,q_ in enumerate(cs):
            q=tri(q_)[0]; x0=k*m["step"]; x1=x0+m["step"]*.86
            L(b(x0),b(x1),2,near(q,34),92+hum()); L(b(x0),b(x1),3,near((q+7)%12,41),80+hum())
        # 3: horns and trumpets, a choir over it: the chord in the nearest place to the last one, a dotted call at each half phrase
        for k,q_ in enumerate(cs):
            if k and q_==cs[k-1]: continue
            q,tq=tri(q_); x0=k*m["step"]; x1=meter if k==per-1 or cs[k+1]==q_ else x0+m["step"]
            pcs=[q,(q+tq)%12,(q+7)%12]; cand=[]
            for p in range(3):
                for lo in (52,55,58):
                    n1=near(pcs[p],lo); n2=near(pcs[(p+1)%3],n1+1); cand.append((n1,n2,near(pcs[(p+2)%3],n2+1)))
            if tq==7: cand=[(near(q,50),near(q,50)+7,near(q,50)+12)]
            v3=min(cand,key=lambda g:sum(abs(a-b_) for a,b_ in zip(g,vo or (58,62,65)))+0.2*abs(g[2]-67)); vo=v3
            for n_ in v3: H(b(x0),b(x1)-.04,0,n_,86+hum()); H(b(x0),b(x1)+.05,5,n_+12,74+hum())
            top=v3[2]+(12 if v3[2]<62 else 0); w=x1-x0
            call=[(0,.7),(.75,.22),(1,w-1.1)] if (i+k)%2==0 else [(0,.9),(1,.45),(1.5,w-1.6)]
            for x,d in call: H(b(x0+x),b(x0+x+d),1,top,92+hum()); H(b(x0+x),b(x0+x+d),2,top,84+hum())
            H(b(x0),b(min(x0+2,x1)),4,near(q,29),100)
    who=m["who"]; P={"kingdom":({0:47,1:116,9:0},{0:48,1:48,2:58,3:57},{0:60,1:56,2:61,4:58,5:52}),
        "beasts":({0:117,1:116,9:0},{0:43,1:42,2:58,3:57},{0:60,1:60,2:57,4:58,5:52}),             # toms and great drums, no snare; low strings; horns alone
        "candlewake":({0:47,1:116,2:14,9:0},{0:48,1:42,2:19,3:57},{0:19,1:60,2:48,4:58,5:52})}[who]     # bells over the drums; an organ under and over
    if who!="kingdom":
        swap={38:45,49:49,57:49} if who=="beasts" else {38:35,49:49,57:49}
        drums=[(a,b_,c,swap.get(k,k) if c==9 else k,v*(.8 if c==9 and who=="candlewake" else 1)) for a,b_,c,k,v in drums if not (who=="candlewake" and c==9 and v<48)]
        if who=="candlewake": drums+=[(max(t0+i*bar,0),t0+(i+2)*bar,2,near(tri(ch[i*per])[0],60),86) for i in range(0,tot,2)]
        if who=="beasts": drums+=[(max(t0+i*bar+x*beat,0),t0+i*bar+x*beat+.2,9,k,v) for i in range(tot) for x,k,v in ((1,39,60),(3,39,72),(.5,82,44),(1.5,82,44),(2.5,82,44),(3.5,82,50))]
    return [("drums",drums,P[0]),("low",low,P[1]),("high",high,P[2])]
def render(notes,progs,name,length,gain):
    midi(notes,progs,name+".mid"); subprocess.run(["fluidsynth","-ni","-g",str(gain),"-r",str(SR),"-F",name+".wav","-o","synth.reverb.room-size=0.75","-o","synth.reverb.level=0.75","-o","synth.reverb.width=0.8","-O","s16",SF,name+".mid"],check=True,capture_output=True)
    raw=subprocess.run(["ffmpeg","-v","error","-i",name+".wav","-ac","2","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True).stdout
    x=np.frombuffer(raw,np.float32).reshape(-1,2).copy(); n=round(length*SR); y=np.zeros((n,2),np.float32); y[:min(n,len(x))]=x[:n]; tail=x[n:n+4*SR]; y[:len(tail)]+=tail   # what still rings at the end rings on over the start
    return y
def read(p):
    return np.frombuffer(subprocess.run(["ffmpeg","-v","error","-i",p,"-ac","2","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True).stdout,np.float32).reshape(-1,2).copy()
def rms(x): return 20*np.log10(np.sqrt((x**2).mean())+1e-9)
def build(theme,meter,who,bpm=None):
    """{"theme", "drums", "low", "high": stereo float arrays of one length, "g": what everything is turned down by}, and what was found"""
    m=analyse(theme,meter,bpm); m["who"]=who; x=read(theme); bar=m["beat"]*meter; m["length"]=int(len(x)/SR/bar+.03)*bar; n=round(m["length"]*SR)
    base=np.zeros((n,2),np.float32); base[:min(n,len(x))]=x[:n]; out={"theme":base}; ps=parts(m)
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(3) as ex: ys=list(ex.map(lambda p:render(p[1],p[2],os.path.join(tmp,p[0]),m["length"],0.6),ps))
    for (nm,_,_),y,off in zip(ps,ys,(-3,-4,-3)): out[nm]=y*10**((rms(base)+off-rms(y))/20)      # how far under the theme each layer sits, dB
    out["g"]=min(1,.89/np.abs(sum(out[k] for k in ("theme","drums","low","high"))).max())
    return out,m
def judge(z,m):
    mono=lambda k:z[k].mean(1)[::2].copy()
    T=mono("theme"); ot=onset(spec(T)); fr=LOW/HOP
    for k in ("drums","low","high"):
        o=onset(spec(mono(k))); n=min(len(o),len(ot)); lag=np.arange(-40,41); c=[np.corrcoef(ot[40:n-40],o[40+j:n-40+j])[0,1] for j in lag]; j=int(np.argmax(c)); print("%-6s attacks line up best at %+.0f ms (r %.2f; at half a beat off %.2f)"%(k,1000*lag[j]/fr,c[j],np.corrcoef(ot[40:n-40-60],o[40+int(m["beat"]*fr/2):n-40-60+int(m["beat"]*fr/2)])[0,1]))
    bar=m["beat"]*m["meter"]; t0=(m["offset"]+m["down"]*m["beat"])%bar; t=np.arange(t0,len(T)/LOW-bar,bar)
    C,_=chroma(T,t); C=C-C.mean(1,keepdims=True); C/=np.linalg.norm(C,axis=1,keepdims=True)
    for k in ("low","high"):
        L,_=chroma(mono(k),t); L=L-L.mean(1,keepdims=True); L/=np.linalg.norm(L,axis=1,keepdims=True)
        s=(C*L).sum(1); print("%-5s notes agree %.2f; every other key: %s; two bars late %.2f; worst bars %s"%(k,s.mean()," ".join("%.2f"%(C*np.roll(L,r,1)).sum(1).mean() for r in range(1,12)),(C[2:]*L[:-2]).sum(1).mean(),[(int(i),round(float(s[i]),2)) for i in s.argsort()[:5]]))

def write(x,p,*how):
    subprocess.run(["ffmpeg","-y","-v","error","-f","f32le","-ar",str(SR),"-ac","2","-i","-",*how,p],input=np.clip(x,-1,1).astype(np.float32).tobytes(),check=True)
def gate(n,spans,inn=.35,out=1.6):      # ui/audio.gd's LAYER_IN_S and LAYER_OUT_S
    t=np.arange(n)/SR; g=np.zeros(n)
    for a,b in spans: g=np.maximum(g,np.clip((t-a)/inn,0,1)*np.clip(1-(t-b)/out,0,1))
    return g[:,None].astype(np.float32)
def demo(z,path):
    """a skirmish at 0:15 to 0:33, a battle at 0:45 to 1:08, a great battle at 1:20 to 1:46"""
    n=len(z["theme"]); s,b,g=(15.3,33),(45.2,68),(80.4,106)
    write(z["g"]*(z["theme"]+gate(n,[s,b,g])*z["drums"]+gate(n,[b,g])*z["low"]+gate(n,[g])*z["high"]),path,"-b:a","192k")
# 1-1 (Alex): the bigger the battle, the further the theme and its harp step back and the more the heavy parts lead. In audio.json a layer's
# "volume_db" is its own level, its "theme_db" what the theme loses when it is in (ui/audio.gd, theme_db): -2 in a skirmish, -5, then -10.
MIX=[("drums",0,0,-2),("low",80,3,-3),("high",200,4,-5)]
def rows(who): return [{"file":"music/map_%s_%s.ogg"%(who,k),"from":f,"volume_db":v,"theme_db":t} for k,f,v,t in MIX]
def remix(who,root,path):
    """the demo from the files in the game, at audio.json's levels: what the game plays. Prints how far each part is over the theme."""
    e=json.load(open(os.path.join(root,"audio.json")))["events"]["music_map_"+who]; L=e["battle_layers"]; x=read(os.path.join(root,e["file"])); n=len(x)
    s,b,g=(15.3,33),(45.2,68),(80.4,106); G=[gate(n,q) for q in ([s,b,g],[b,g],[g])]
    duck=sum(l.get("theme_db",0)*a for l,a in zip(L,G)); y=x*10**(duck/20); ys=[read(os.path.join(root,l["file"]))*10**(l.get("volume_db",0)/20) for l in L]
    for l,a,z in zip(L,G,ys): y=y+a*z
    for nm,(a,b_) in (("skirmish",s),("battle",b),("great battle",g)):
        q=slice(int((a+2)*SR),int(b_*SR)); print("%-10s %-12s theme %.1f dB, "%(who,nm,rms((x*10**(duck/20))[q])),", ".join("%s %+.1f over it"%(l["file"].split("_")[-1][:-4],rms((c*z)[q])-rms((x*10**(duck/20))[q])) for l,c,z in zip(L,G,ys) if c[q].max()>0),"| all %.1f, peak %.2f"%(rms(y[q]),np.abs(y[q]).max()))
    write(y,path,"-b:a","192k")
def main():
    a=argparse.ArgumentParser(); a.add_argument("do",choices=["demo","install","judge","remix"]); a.add_argument("theme",help="for remix: any word, the game's own files are used"); a.add_argument("--meter",type=int,default=4)
    a.add_argument("--who",default="kingdom"); a.add_argument("--bpm",type=float); a.add_argument("--out",default="."); a=a.parse_args()
    if a.do=="remix": return remix(a.who,os.path.join(os.path.dirname(os.path.abspath(__file__)),"../../assets/audio"),os.path.join(a.out,"map_%s_battle_demo_2.mp3"%a.who))
    z,m=build(a.theme,a.meter,a.who,a.bpm); print(m["key"],"%.2f bpm, %d bars, %.3f s; "%(m["bpm"],round(m["length"]/m["beat"]/a.meter),m["length"])," ".join(m["chords"]))
    if a.do=="judge": judge(z,m)
    if a.do=="demo": demo(z,os.path.join(a.out,os.path.basename(a.theme).rsplit(".",1)[0]+"_battle_demo.mp3"))
    if a.do=="install":
        root=os.path.join(os.path.dirname(os.path.abspath(__file__)),"../../assets/audio")
        for k in ("theme","drums","low","high"): write(z["g"]*z[k],os.path.join(root,"music","map_%s%s.ogg"%(a.who,"" if k=="theme" else "_"+k)),"-c:a","libvorbis","-q:a","5")
        p=os.path.join(root,"audio.json"); d=json.load(open(p)); e=d["events"]["music_map_"+a.who]; e["file"]="music/map_%s.ogg"%a.who
        e["battle_layers"]=rows(a.who)
        json.dump(d,open(p,"w"),indent=1,ensure_ascii=False); print("now import, and set loop=true on the four files' .import")
if __name__=="__main__": main()
