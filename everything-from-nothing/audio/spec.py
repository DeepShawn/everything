#!/usr/bin/env python3
"""spec.py out.png [t0 t1] -- log-frequency spectrogram of the master with loudness curve and the picture's cue marks."""
import sys,os,numpy as np
from PIL import Image,ImageDraw
HERE=os.path.dirname(os.path.abspath(__file__)); z=np.load(os.path.join(HERE,'..','build','mix.npz')); x=z['out'].mean(0); mom=z['mom']; SR=48000; a,b=(float(sys.argv[2]),float(sys.argv[3])) if len(sys.argv)>3 else (0,188)
W,H=1900,620; n=8192 if b-a>20 else 4096; win=np.hanning(n); y=np.concatenate([np.zeros(n//2),x,np.zeros(n)]); fr=np.geomspace(25,18000,H)[::-1]; k=fr*n/SR; img=np.zeros((H,W))
for i in range(W):
    c=int((a+(b-a)*i/W)*SR); s=np.abs(np.fft.rfft(y[c:c+n]*win))/n*4; img[:,i]=np.interp(k,np.arange(len(s)),s)
d=20*np.log10(img+1e-7)+np.log2(fr/1000)[:,None]*3; v=np.clip((d+88)/72,0,1); rgb=np.stack([np.clip(v*2.2-.5,0,1),np.clip(v*1.9-.9,0,1)+.12*v,np.clip(np.sin(v*3.0)*.75+v**6,0,1)],-1); im=Image.fromarray((rgb*255).astype(np.uint8)); full=Image.new('RGB',(W,H+150),(8,8,12)); full.paste(im,(0,0)); g=ImageDraw.Draw(full)
CUE=[.5,6,12,16.5,20,25,30,30.5,32,35,41,50,52,56,62,70,76.4,78,86,94,96,104,112,114,116,118,120,121.75,123.5,125,126.25,128.75,142,148,151.4,156.4,158,158.42,160.5,162,164,166,169.5,171.5,174,184.45,187.3]
X=lambda t:(t-a)/(b-a)*W
for c in CUE:
    if a<=c<=b: g.line([(X(c),0),(X(c),H+150)],fill=(255,255,255) if b-a<60 else (90,90,110)); g.text((X(c)+2,H+2),f'{c:g}',fill=(200,200,220))
pts=[(X(i*.1+.2),H+150-(max(-45,m)+45)*3.4) for i,m in enumerate(mom) if a<=i*.1+.2<=b]; g.line(pts,fill=(255,200,80),width=2)
for l in (-30,-20,-14,-10,-6): yy=H+150-(l+45)*3.4; g.line([(0,yy),(W,yy)],fill=(40,40,55)); g.text((2,yy-10),str(l),fill=(120,120,140))
full.save(sys.argv[1])
