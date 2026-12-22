#!/usr/bin/env python3
"""deepfind.py -- walk down into the Mandelbrot set. Each stage picks a point off-centre in the current pattern, finds the
lowest-period nucleus near it (ball arithmetic + Newton at 90 digits) and makes it the next centre. Prints centres, periods, sizes."""
import sys,gmpy2,math,cmath,time
from gmpy2 import mpc,mpfr
gmpy2.get_context().precision=400
def period(c,r,maxp=2000000):   # first n for which the image of the disc |c'-c|<r contains 0
    z=mpc(0);dz=0j;rz=0.0;lr=r
    # track |z_n| and derivative magnitude in log form
    d=mpc(0); 
    for n in range(1,maxp):
        d=2*z*d+1; z=z*z+c
        a=abs(z)
        if a>4: return 0
        if a<abs(d)*r: return n
    return 0
def newton(c,p,it=40):
    for k in range(it):
        z=mpc(0);d=mpc(0)
        for i in range(p): d=2*z*d+1; z=z*z+c
        s=z/d; c=c-s
        if abs(s)<mpfr('1e-100'): break
    return c
def size(c,p):
    l=mpc(1);b=mpc(1);z=mpc(0)
    for i in range(1,p): z=z*z+c; l=2*z*l; b=b+1/l
    return 1/(b*l*l)
def domain(c,p):              # radius of the atom domain: where this nucleus rules
    z=mpc(0);d=mpc(0);mn=mpfr(1e9);
    for i in range(1,p): d=2*z*d+1; z=z*z+c; a=abs(z); mn=min(mn,a)
    d=2*z*d+1
    return float(mn/abs(d))
def orbit(c,p,fn):
    import struct,array
    z=mpc(0); a=array.array('d')
    for i in range(p+1): a.append(float(z.real)); a.append(float(z.imag)); z=z*z+c
    with open(fn,'wb') as f: f.write(struct.pack('i',p)); a.tofile(f)
def walk(seed,c0,r0,goal=42.0,verbose=True,amin=0.12,amax=0.55):
    import random; R=random.Random(seed); c=mpc(c0); p=period(c,r0); 
    if not p: return None
    c=newton(c,p,20); s=size(c,p); path=[(c,p,s,domain(c,p))]
    while -math.log10(float(abs(s)))<goal:
        dom=path[-1][3]; best=None; sz=float(abs(s)); L=-math.log10(sz)
        for k in range(24):
            # a point of the embedded Julia set: somewhere between the island and the edge of its domain
            al=R.uniform(amin,amax); rho=math.exp(math.log(sz)*al+math.log(dom)*(1-al)); th=R.uniform(0,2*math.pi); q=c+mpc(rho*math.cos(th),rho*math.sin(th)); rr=rho*R.uniform(0.02,0.10)
            pp=period(q,rr,60000)
            if not pp or pp==p: continue
            try: c2=newton(q,pp,14)
            except Exception: continue
            if float(abs(c2-q))>rho*0.5: continue
            s2=size(c2,pp); a=float(abs(s2))
            if not a>0 or a>=sz: continue
            L2=-math.log10(a)
            if L2<L*1.12 or L2>L*2.1+3 or L2>goal+4: continue
            sc=pp/p-0.35*(L2/L)+R.uniform(0,0.5)
            if best is None or sc<best[0]: best=(sc,c2,pp,s2,L2,rho)
            if k>8 and best: break
        if best is None: return None
        c,p,s=best[1],best[2],best[3]; path.append((c,p,s,domain(c,p)))
        if p>400000: return None
        if verbose: print(f"  seed {seed} period {p} size 1e-{best[4]:.1f} off {best[5]:.2e}",flush=True)
    return path
if __name__=='__main__':
    seed=int(sys.argv[1]); c0=sys.argv[2]; r0=float(sys.argv[3]); out=sys.argv[4]; t0=time.time(); goal=float(sys.argv[5]) if len(sys.argv)>5 else 41.0
    gmpy2.get_context().precision=260
    P=walk(seed,c0,r0,goal)
    if not P: print('fail',seed); sys.exit(1)
    c,p,s,d=P[-1]; print(seed,'period',p,'size',float(abs(s)),'t',round(time.time()-t0,1)); orbit(c,p,out+'.orb')
    # the period-doubled disc next to the final island is an almost perfect circle: remember where it is too
    cb=newton(c-s,2*p,20)
    with open(out+'.txt','w') as f: f.write(f"{c.real} {c.imag}\n{p}\n{complex(s).real!r} {complex(s).imag!r}\n"); [f.write(f"{q[1]} {float(abs(q[2]))} {q[3]}\n") for q in P]
