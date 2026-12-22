#!/usr/bin/env python3
"""scan.py F0 F1 -- look at every single frame of the finished chunks for dead blocks (no film grain = no picture) and for frozen or missing frames."""
import sys,subprocess,os,numpy as np
from concurrent.futures import ThreadPoolExecutor
a,b=int(sys.argv[1]),int(sys.argv[2]); W,H,B=480,272,8
def chunk(c):
    p=f'build/seg/{c:05d}.mkv'
    if not os.path.exists(p): return [(c,'missing')]
    r=subprocess.run(['ffmpeg','-v','error','-threads','1','-i',p,'-vf',f'scale={W}:{H}:flags=neighbor,format=gray10le','-f','rawvideo','-'],capture_output=True)
    v=np.frombuffer(r.stdout,'<u2').reshape(-1,H,W); o=[]
    if len(v)!=120: o.append((c,f'{len(v)} frames'))
    bl=v.reshape(len(v),H//B,B,W//B,B); d=(bl.max((2,4))==bl.min((2,4))); d=d[:, (5 if c<1920 else 0):(29 if c<1920 else H//B)]; fr=d.mean((1,2))
    for i in range(len(v)):
        if fr[i]>0.004: o.append((c+i,f'dead {fr[i]*100:.1f}%'))
        if i and (v[i]==v[i-1]).mean()>0.995: o.append((c+i,'frozen'))
    return o
with ThreadPoolExecutor(3) as ex: R=[x for l in ex.map(chunk,range(a,b,120)) for x in l]
# condense runs
i=0
while i<len(R):
    j=i
    while j+1<len(R) and R[j+1][0]-R[j][0]<=2: j+=1
    print(f'{R[i][0]}-{R[j][0]} ({R[i][0]/60:.2f}-{R[j][0]/60:.2f}s): {R[i][1]}'+(f' .. {R[j][1]}' if j>i else '')); i=j+1
print('scanned',a,b,'events',len(R))
