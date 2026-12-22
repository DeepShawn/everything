#!/usr/bin/env python3
"""Neon signs of the folded city: sixteen four-character lines from the Dao De Jing, as signed distance fields (64x64 float per glyph)."""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt as edt
L='無中生有 道法自然 三生萬物 玄之又玄 眾妙之門 大象無形 大音希聲 上善若水 天長地久 有無相生 萬物並作 知白守黑 和光同塵 大巧若拙 負陰抱陽 復歸於樸'.split()
N=64; K=8; f=ImageFont.truetype('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc',int(N*K*0.80),index=3); out=[]
for w in L:
    for c in w:
        im=Image.new('L',(N*K,N*K)); bb=f.getbbox(c); ImageDraw.Draw(im).text(((N*K-bb[0]-bb[2])/2,(N*K-bb[1]-bb[3])/2),c,font=f,fill=255); a=np.asarray(im)>127
        d=(edt(a)-edt(~a))/(N*K); out.append(d.reshape(N,K,N,K).mean((1,3)).astype('f4'))   # >0 inside, in glyph units
np.stack(out).tofile(sys.argv[1]); print(len(out),'glyphs')
