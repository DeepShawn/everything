#!/usr/bin/env python3
"""ISPC resolves every declarator of a statement before any is visible. Split `float a=1,b=a*2;` into separate statements."""
import re,sys
T=re.compile(r'(?:const\s+)?(?:uniform\s+|varying\s+)?(?:float|int64|int|uint|vec2|vec3|bool|double)\s+(?=[A-Za-z_]\w*\s*=)')
def run(s):
    out=[];i=0
    while True:
        m=T.search(s,i)
        if not m: out.append(s[i:]); break
        out.append(s[i:m.start()]); j=m.start()-1
        while j>=0 and s[j] in ' \t\n': j-=1
        prev=s[j] if j>=0 else ';'
        ls=s.rfind('\n',0,m.start())+1; cm='//' in s[ls:m.start()] or s[ls:m.start()].lstrip().startswith('#')
        if prev not in ';{})' or cm: out.append(m.group(0)); i=m.end(); continue
        d=0;k=m.end();parts=[];st=k;ok=False
        while k<len(s):
            c=s[k]
            if c in '([{': d+=1
            elif c in ')]}':
                d-=1
                if d<0: break
            elif c==',' and d==0: parts.append(s[st:k]); st=k+1
            elif c==';' and d==0: parts.append(s[st:k]); ok=True; break
            k+=1
        if not ok or len(parts)<2 or '{' in s[m.end():k]: out.append(m.group(0)); i=m.end(); continue
        out.append(' '.join(m.group(0)+p.strip()+';' for p in parts)); i=k+1
    return ''.join(out)
open(sys.argv[2],'w').write('#line 1 "%s"\n'%sys.argv[1]+run(open(sys.argv[1]).read()))
