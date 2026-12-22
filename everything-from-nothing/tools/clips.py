#!/usr/bin/env python3
"""clips.py [t1,t2,...] -- which moments of the film look good on a big screen? Scores 2.4 s clips of build/thumbs.bin (15 fps, 216x216):
worst share of burnt-out pixels, darkest frame, contrast, colour and movement. With times: scores those clips. Without: lists the best start times."""
import sys, numpy as np
R=np.memmap('build/thumbs.bin',np.uint8,'r').reshape(-1,216,216,3); n=len(R); L=36
g=(R[:,::4,::4].astype(np.float32)/255)**2; y=g@np.array([.2126,.7152,.0722],np.float32)
white=(y>0.80).mean((1,2)); mean=y.mean((1,2)); s=np.sqrt(y); con=s.std((1,2)); col=np.sqrt(g).max(3)-np.sqrt(g).min(3); col=col.mean((1,2)); mov=np.r_[0,np.abs(s[1:]-s[:-1]).mean((1,2))]
def score(a):
    b=min(a+L,n); w=white[a:b].max(); d=mean[a:b].min(); c=con[a:b].mean(); k=col[a:b].mean(); m=mov[a+1:b]
    return w,mean[a:b].max(),d,c,k,m.mean(),m.max(),(c+0.8*k+0.5*min(m.mean(),0.06)/0.06*0.2)*(1-min(1,w*6))*min(1,d/0.004)
H='%7s %6s %6s %6s %5s %5s %5s %5s %6s'%('start','white','bright','dark','contr','color','move','jump','score')
if len(sys.argv)>1:
    print(H)
    for t in sys.argv[1].split(','): t=float(t); print('%7.1f %6.3f %6.3f %6.3f %5.2f %5.2f %5.3f %5.3f %6.3f'%((t,)+score(int(t*15))))
else:
    A=[(score(a)[-1],a) for a in range(0,n-L,3)]; A.sort(reverse=True); got=[]; print(H)
    for q,a in A:
        if all(abs(a-b)>=27 for b in got): got.append(a)
        if len(got)==44: break
    for a in sorted(got): print('%7.1f %6.3f %6.3f %6.3f %5.2f %5.2f %5.3f %5.3f %6.3f'%((a/15,)+score(a)))
