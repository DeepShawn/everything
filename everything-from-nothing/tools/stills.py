#!/usr/bin/env python3
"""stills.py OUT.jpg COLS CELLW f1,f2,... -- a contact sheet cut from the finished chunks (build/seg)."""
import sys,subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
out,cols,w,fr=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),[int(x) for x in sys.argv[4].split(',')]; h=w*9//16; g=6
def cut(f):
    c=f//120*120; r=subprocess.run(['ffmpeg','-v','error','-ss','%.6f'%((f-c)/60),'-i','build/seg/%05d.mkv'%c,'-frames:v','1','-vf',f'scale={w}:{h}:flags=lanczos:in_color_matrix=bt709','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True); return Image.frombytes('RGB',(w,h),r.stdout[:w*h*3])
with ThreadPoolExecutor(4) as ex: im=list(ex.map(cut,fr))
rows=(len(im)+cols-1)//cols; s=Image.new('RGB',(cols*w+(cols-1)*g,rows*h+(rows-1)*g),(0,0,0))
for i,x in enumerate(im): s.paste(x,((i%cols)*(w+g),(i//cols)*(h+g)))
s.save(out,quality=90,subsampling=0,optimize=True); print(out,s.size)
