#!/usr/bin/env python3
"""contact sheet: sheet.py out.png cols width dir_or_files..."""
import sys,glob,os
from PIL import Image,ImageDraw
out,cols,w=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); fs=[]
for a in sys.argv[4:]: fs+=sorted(glob.glob(a+'/*.ppm')) if os.path.isdir(a) else [a]
ims=[]
for f in fs:
    im=Image.open(f).convert('RGB'); im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS) if im.width!=w else im
    ImageDraw.Draw(im).text((6,4),f"{os.path.basename(f)[:-4]}  {int(os.path.basename(f)[:-4])/60:.2f}s" if os.path.basename(f)[:-4].isdigit() else os.path.basename(f),fill=(120,120,120)); ims.append(im)
r=(len(ims)+cols-1)//cols; h=ims[0].height; S=Image.new('RGB',(cols*w,r*h))
for i,im in enumerate(ims): S.paste(im,((i%cols)*w,(i//cols)*h))
S.save(out); print(out,S.size)
