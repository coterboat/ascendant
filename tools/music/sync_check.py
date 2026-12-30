"""Whether the engine kept theme and layers on the same sample: compares sync_check.gd's recording with the files it played."""
import os
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import battle_layers as b, numpy as np
D=os.path.join(sys.argv[1],'')
o=b.read(D+'out.wav').mean(1); L={k:b.read(D+k+'.ogg').mean(1) for k in('theme','drums','low','high')}
def lag(x,y):
    n=1<<int(np.ceil(np.log2(len(x)+len(y)))); c=np.fft.irfft(np.fft.rfft(y,n)*np.conj(np.fft.rfft(x,n)),n); return int(np.argmax(c[:len(y)]))
for a in (3,8,14.5,19):
    seg=o[int(a*b.SR):int((a+2)*b.SR)]
    i0=lag(seg,L['theme'][:26*b.SR]); X=np.stack([L[k][i0:i0+len(seg)] for k in L],1); g=np.linalg.lstsq(X,seg,rcond=None)[0]; r=seg-X@g
    own={}
    for j,k in enumerate(L):
        if k!='theme' and g[j]>.2: rest=seg-X@np.where(np.arange(4)==j,0,g); own[k]=lag(rest,L[k][:26*b.SR])-i0
    print("%4.1f s: theme heard from %.4f s in; volumes %s; left over %.1f dB; layers off by (samples) %s"%(a,i0/b.SR,dict(zip(L,g.round(2).tolist())),b.rms(r)-b.rms(seg),own))
