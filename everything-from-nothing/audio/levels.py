#!/usr/bin/env python3
"""levels.py -- K-weighted loudness of every bus in every section, to balance by numbers."""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from synth import *
from scipy.signal import lfilter
from concurrent.futures import ThreadPoolExecutor
HERE=os.path.dirname(os.path.abspath(__file__)); z=np.load(os.path.join(HERE,'..','build','bus.npz')); 
SEC=[('pixel',0,6),('one',6,12),('two',12,16.5),('sea',16.5,20),('three',20,26),('chirp',26,30),('chars',30,32),('bang',32,35),('web',35,42),('galaxy',42,50),('warp',50,52),('planet',52,56),('sunrise',56,62),('clouds',62,70),('peaks',70,76),('storm',76,78),('city',78,86),('tunnel',86,94),('exit',94,96),('cathedr',96,104),('cath2',104,112),('open',112,114),('zoom',114,128.7),('hole',128.7,140),('hole2',140,148),('fall',148,151),('hover',151,156),('pixel2',156,158),('eye',158,162),('dive',162,164),('worlds',164,170),('swirl',170,174),('title',174,178),('credits',178,184),('end',184,188)]
def kw(x): return lfilter([1,-2,1],[1,-1.99004745483398,0.99007225036621],lfilter([1.53512485958697,-2.69169618940638,1.19839281085285],[1,-1.69065929318241,0.73248077421585],x,axis=1),axis=1)
names=[k for k in z.files if k!='KT']
def one(k):
    e=(kw(z[k])**2).sum(0); c=np.concatenate([[0],np.cumsum(e)]); return [-0.691+10*np.log10((c[int(b*SR)]-c[int(a*SR)])/((b-a)*SR)+1e-9) for _,a,b in SEC]
with ThreadPoolExecutor(4) as ex: tab=dict(zip(names,ex.map(one,names)))
print(' '*8+''.join(f'{k:>7s}' for k in names))
for i,(n,a,b) in enumerate(SEC): print(f'{n:8s}'+''.join(f'{tab[k][i]:7.0f}' if tab[k][i]>-70 else '      .' for k in names))
