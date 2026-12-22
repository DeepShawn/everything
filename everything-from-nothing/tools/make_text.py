#!/usr/bin/env python3
"""Rasterise every caption into glyph masks (the film has no other image input)."""
import struct, sys
from PIL import Image, ImageDraw, ImageFont
N='/usr/share/fonts/opentype/noto/'; J='/usr/share/fonts/truetype/jetbrains-mono/'; I='/usr/share/fonts/opentype/inter/'
def F(name,size): 
    kw={'index':2} if name.startswith('Noto') else {}           # index 2 = SC
    base=N if name.startswith('Noto') else (J if name.startswith('Jet') else I)
    return ImageFont.truetype(base+name,size,**kw)
S={}
def add(key,text,font,track=0):
    glyphs=[];x=0
    asc,desc=font.getmetrics()
    for ch in text:
        bb=font.getbbox(ch,anchor='ls'); w=bb[2]-bb[0];h=bb[3]-bb[1]
        if w>0 and h>0 and ch.strip():
            im=Image.new('L',(w+4,h+4)); ImageDraw.Draw(im).text((2-bb[0],2-bb[1]),ch,font=font,fill=255,anchor='ls')
            glyphs.append((int(x+bb[0]-2),int(asc+bb[1]-2),im))
        x+=font.getlength(ch)+track
    S[key]=(int(x-track),asc+desc,glyphs)
SL='NotoSerifCJK-Light.ttc'; SX='NotoSerifCJK-ExtraLight.ttc'; SR='NotoSerifCJK-Regular.ttc'; SB='NotoSerifCJK-Bold.ttc'
exec(open(sys.argv[2],encoding='utf-8').read())
A={}
def atlas(key,font,chars):
    asc,desc=font.getmetrics(); d=[]
    for ch in chars:
        bb=font.getbbox(ch,anchor='ls'); w=max(bb[2]-bb[0],0);h=max(bb[3]-bb[1],0)
        im=Image.new('L',(w+4,h+4)); ImageDraw.Draw(im).text((2-bb[0],2-bb[1]),ch,font=font,fill=255,anchor='ls')
        d.append((ord(ch),round(font.getlength(ch)),bb[0]-2,asc+bb[1]-2,im))
    A[key]=d
ASC=''.join(chr(c) for c in range(32,127))+'\u00d7'
atlas('mono',F('JetBrainsMono-Light.ttf',26),ASC); atlas('monoL',F('JetBrainsMono-Thin.ttf',64),ASC); atlas('monoS',F('JetBrainsMono-Regular.ttf',17),ASC)
with open(sys.argv[1],'wb') as f:
    f.write(struct.pack('<i',len(S)))
    for k,(w,h,g) in S.items():
        b=k.encode(); f.write(struct.pack('<i',len(b))+b+struct.pack('<iii',w,h,len(g)))
        for x,y,im in g: f.write(struct.pack('<iiii',x,y,*im.size)+im.tobytes())
    f.write(struct.pack('<i',len(A)))
    for k,d in A.items():
        b=k.encode(); f.write(struct.pack('<i',len(b))+b+struct.pack('<i',len(d)))
        for cp,adv,x,y,im in d: f.write(struct.pack('<iiiiii',cp,adv,x,y,*im.size)+im.tobytes())
print(len(S),'strings',len(A),'atlases')
