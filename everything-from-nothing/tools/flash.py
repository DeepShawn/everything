#!/usr/bin/env python3
"""flash.py F0 F1 -- photosensitivity check of the finished chunks, after ITU-R BT.1702: a flash is a pair of opposing luminance swings of
at least 0.1 (of full white) whose darker side is below 0.8; more than three in one second over more than a quarter of the picture is a warning.
Saturated red swings are counted separately."""
import sys,subprocess,os,numpy as np
from concurrent.futures import ThreadPoolExecutor
a,b=int(sys.argv[1]),int(sys.argv[2]); W,H=16,9 # cells of 120 px: thin things that merely move past do not count
def chunk(c):
    p=f'build/seg/{c:05d}.mkv'
    if not os.path.exists(p): return np.zeros((120,H,W,3),np.uint8)
    r=subprocess.run(['ffmpeg','-v','error','-threads','1','-i',p,'-vf',f'scale={W}:{H}:flags=area:in_color_matrix=bt709','-pix_fmt','rgb24','-f','rawvideo','-'],capture_output=True)
    return np.frombuffer(r.stdout,np.uint8).reshape(-1,H,W,3)
with ThreadPoolExecutor(2) as ex: X=np.concatenate(list(ex.map(chunk,range(a,b,120))))
L=(X/255.0)**2.2; Y=L@np.array([.2126,.7152,.0722]); R=np.maximum(L[...,0]-L[...,1]-L[...,2],0)*(L[...,0]/(L.sum(-1)+1e-6)>=0.8)
def count(V,th,top):
    n=len(V); ext=V[0].copy(); d=np.zeros((H,W),int); T=np.zeros((n,H,W),bool)
    for i in range(1,n):
        v=V[i]; up=(v-ext>=th)&(ext<top); dn=(ext-v>=th)&(v<top)
        T[i]=(up&(d<0))|(dn&(d>0)); f=up|dn; d=np.where(up,1,np.where(dn,-1,d)); ext=np.where(f,v,np.where(d>0,np.maximum(ext,v),np.where(d<0,np.minimum(ext,v),ext)))
    C=np.cumsum(T,0,dtype=np.int32); C[60:]-=C[:-60].copy(); return C   # opposing swings in the last second
for name,V,th,top in (('luminance',Y,0.1,0.8),('red',R,0.08,9)):
    C=count(V,th,top); ar=(C>6).mean((1,2)); hot=ar>0.25; i=0; print(name,'frames over the limit:',int(hot.sum()))
    while i<len(hot):
        if hot[i]:
            j=i
            while j+1<len(hot) and hot[j+1:j+31].any(): j+=1
            print(f'  {(a+i)/60-1:7.2f} - {(a+j)/60:7.2f} s   area up to {ar[i:j+1].max()*100:3.0f}%   up to {np.percentile(C[i:j+1],98)/2:.0f} flashes/s'); i=j+1
        else: i+=1
