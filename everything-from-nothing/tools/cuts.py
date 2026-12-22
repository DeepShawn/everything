#!/usr/bin/env python3
"""cuts.py [F0 F1 [N]] -- where does the film change most suddenly? For every pair of neighbouring frames: how much more changes there than in the frames around it.
A real cut stands far above its surroundings; fast but continuous motion does not. Small copies of finished chunks are cached in build/small."""
import sys, os, subprocess, numpy as np
from concurrent.futures import ThreadPoolExecutor
F0,F1=(int(a) for a in sys.argv[1:3]) if len(sys.argv)>2 else (0,11280); N=int(sys.argv[3]) if len(sys.argv)>3 else 30; W,H=128,72; os.makedirs('build/small',exist_ok=True)
def load(f):
    s='build/seg/%05d.mkv'%f; c='build/small/%05d.npy'%f
    if not os.path.exists(s): return None
    if os.path.exists(c) and os.path.getmtime(c)>os.path.getmtime(s): return np.load(c)
    r=subprocess.run(['ffmpeg','-v','error','-threads','1','-i',s,'-vf','scale=%d:%d:flags=area:in_color_matrix=bt709:in_range=tv:out_range=pc'%(W,H),'-pix_fmt','rgb24','-f','rawvideo','-'],capture_output=True).stdout
    a=np.frombuffer(r,np.uint8).reshape(-1,H,W,3); np.save(c,a); return a
fs=list(range(F0,F1,120))
with ThreadPoolExecutor(3) as ex: L=list(ex.map(load,fs))
V=np.zeros((F1-F0,H,W,3),np.float32); ok=np.zeros(F1-F0,bool)
for f,a in zip(fs,L):
    if a is not None: V[f-F0:f-F0+len(a)]=a; ok[f-F0:f-F0+len(a)]=True
D=np.abs(V[1:]-V[:-1]).mean((1,2,3)); D[~(ok[1:]&ok[:-1])]=np.nan; R=[]
for i in range(len(D)):
    if np.isnan(D[i]): continue
    a=np.r_[D[max(0,i-9):max(0,i-1)],D[i+2:i+10]]; a=a[~np.isnan(a)]
    if len(a)<6: continue
    R.append((D[i]-1.6*np.percentile(a,75),i,D[i],np.median(a)))
R.sort(reverse=True); got=[]
print('%d of %d frames present'%(ok.sum(),len(ok))); print('  time   frame   change  around  excess')
for x,i,d,m in R:
    if all(abs(i-j)>5 for j in got): got.append(i); print('%7.2f  %5d   %6.1f  %6.1f  %6.1f'%((F0+i+1)/60,F0+i+1,d,m,x))
    if len(got)>=N: break
