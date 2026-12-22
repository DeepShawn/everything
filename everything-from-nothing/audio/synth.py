"""synth.py -- every sound source of the film, written from scratch (numpy + numba; no samples, no presets)."""
import numpy as np
from numba import njit
SR=48000; TAU=2*np.pi
def mtof(m): return 440.0*2.0**((m-69)/12.0)
def db(x): return 10.0**(x/20.0)

@njit(nogil=True,cache=True,fastmath=True)
def _blep(t,dt):
    if t<dt: x=t/dt; return x+x-x*x-1.0
    if t>1.0-dt: x=(t-1.0)/dt; return x*x+x+x+1.0
    return 0.0

@njit(nogil=True,cache=True,fastmath=True)
def _env(i,na,nd,s,non,nr):
    if i<na: e=i/na; e=e*(2-e)
    elif i<na+nd: x=(i-na)/nd; e=1+(s-1)*(1-(1-x)*(1-x))
    else: e=s
    if i>non:
        if non<na: e0=non/na; e0=e0*(2-e0)
        elif non<na+nd: x=(non-na)/nd; e0=1+(s-1)*(1-(1-x)*(1-x))
        else: e0=s
        x=min(1.0,(i-non)/nr); e=e0*(1-x)*(1-x)
    return e

@njit(nogil=True,cache=True,fastmath=True)
def saws(f0,f1,glide,dur,rel,nv,det,width,atk,dec,sus,c0,c1,c2,ct,res,shape,vibr,vibd,vibt,drive,seed):
    """detuned saw/pulse stack -> resonant low-pass (TPT state variable) with a three-point cutoff envelope. returns stereo."""
    np.random.seed(seed); non=int(dur*SR); nr=max(1,int(rel*SR)); n=non+nr; out=np.zeros((2,n),np.float32); na=max(1,int(atk*SR)); nd=max(1,int(dec*SR))
    ph=np.random.rand(nv); dt=np.empty(nv); pl=np.empty(nv); pr=np.empty(nv); vp=np.random.rand(nv)*6.283
    for v in range(nv):
        x=0.0 if nv==1 else 2.0*v/(nv-1)-1.0; dt[v]=2.0**(det*(x*abs(x)*0.6+x*0.4+0.12*(np.random.rand()-0.5))/1200.0); p=(x if v%2==0 else -x)*width; a=(p+1)*0.25*np.pi; pl[v]=np.cos(a); pr[v]=np.sin(a)
    k=1.0/np.sqrt(nv); s1l=s2l=s1r=s2r=0.0; q=1.0/max(0.5,res); t1l=t1r=0.0
    for i in range(n):
        t=i/SR; e=_env(i,na,nd,sus,non,nr); g=1.0 if glide<=0 else min(1.0,t/glide); g=g*g*(3-2*g); f=f0*(f1/f0)**g; l=0.0; r=0.0; vd=vibd*min(1.0,max(0.0,(t-vibt)*2.5))
        for v in range(nv):
            fv=f*dt[v]; 
            if vd>0: fv*=1+vd*np.sin(6.283*vibr*t+vp[v]*0.35)
            d=fv/SR; ph[v]+=d
            if ph[v]>=1: ph[v]-=1.0
            s=2*ph[v]-1-_blep(ph[v],d)
            if shape>0:
                p2=ph[v]+0.5-0.12*np.sin(t*1.7+v); p2-=np.floor(p2); s2=2*p2-1-_blep(p2,d); s=s*(1-shape)+(s-s2)*shape*0.8
            l+=s*pl[v]; r+=s*pr[v]
        if t<ct: x=t/ct; c=c0*(c1/c0)**x
        else: x=min(1.0,(t-ct)/max(0.05,dur-ct)); c=c1*(c2/c1)**x
        c=min(c,20000.0); gg=np.tan(np.pi*c/SR); a1=1/(1+gg*(gg+q)); a2=gg*a1; a3=gg*a2
        v3=l*k-s2l; v1=a1*s1l+a2*v3; v2=s2l+a2*s1l+a3*v3; s1l=2*v1-s1l; s2l=2*v2-s2l; L=v2
        v3=r*k-s2r; v1=a1*s1r+a2*v3; v2=s2r+a2*s1r+a3*v3; s1r=2*v1-s1r; s2r=2*v2-s2r; R=v2
        if drive>0: L=np.tanh(L*drive)/np.tanh(drive); R=np.tanh(R*drive)/np.tanh(drive)
        out[0,i]=L*e; out[1,i]=R*e
    return out

@njit(nogil=True,cache=True,fastmath=True)
def additive(f,dur,amps,ratios,decs,atk,rel,det,seed):
    """partials with individual decay times (seconds, 0 = sustained). two slightly detuned copies, left and right."""
    np.random.seed(seed); non=int(dur*SR); nr=max(1,int(rel*SR)); n=non+nr; out=np.zeros((2,n),np.float32); na=max(1,int(atk*SR))
    for p in range(len(amps)):
        fr=f*ratios[p]
        if fr>19000 or amps[p]==0: continue
        x0=np.random.rand()*6.283 if na>200 else 0.0
        for c in range(2):
            d=2.0**((det if c else -det)*(0.5+np.random.rand())/1200.0); w=6.283185307179586*fr*d/SR; x=x0+(0.5 if (c and det>0) else 0.0); k=1.0 if decs[p]<=0 else np.exp(-1.0/(decs[p]*SR)); e=amps[p]; cw=np.cos(w);sw=np.sin(w); s=np.sin(x);co=np.cos(x)
            for i in range(n):
                g=1.0
                if i<na: g=i/na
                if i>non: y=(i-non)/nr; g*=(1-y)*(1-y)
                out[c,i]+=s*e*g; e*=k; s2=s*cw+co*sw; co=co*cw-s*sw; s=s2
    return out

@njit(nogil=True,cache=True,fastmath=True)
def pluck(f,dur,bright,damp,pos,seed):
    """Karplus-Strong string with pick position comb and fractional delay; stereo by two strings."""
    np.random.seed(seed); n=int(dur*SR); out=np.zeros((2,n),np.float32); com=np.random.rand(4096)*2-1
    for c in range(2):
        P=SR/(f*(1.0006 if c else 0.9994)); N=int(P-0.5); fr=P-0.5-N; buf=np.zeros(N+2); lp=0.0; 
        for i in range(N): lp+=bright*((0.8*com[i%4096]+0.45*(np.random.rand()*2-1))-lp); buf[i]=lp
        m=buf[:N].mean(); pk=max(1,int(pos*N)); b2=buf.copy()
        for i in range(N): buf[i]=(b2[i]-m)-0.9*(b2[(i-pk)%N]-m)
        j=0; prev=0.0; ax=0.0; ay=0.0; g=0.5**(1.0/(damp*f)); fr=max(0.02,fr); ap=(1-fr)/(1+fr)
        for i in range(n):
            v=buf[j]; y=(0.5*(v+prev))*g; prev=v; z=ap*(y-ay)+ax; ax=y; ay=z; buf[j]=z; out[c,i]=v; j+=1
            if j>=N: j=0
    na=min(n,int(0.02*SR))
    for i in range(na): out[:,n-1-i]*=i/na
    return out

@njit(nogil=True,cache=True,fastmath=True)
def fm(f,dur,ratio,idx,idec,adec,atk,rel,fb,seed):
    np.random.seed(seed); non=int(dur*SR); nr=max(1,int(rel*SR)); n=non+nr; out=np.zeros((2,n),np.float32); na=max(1,int(atk*SR))
    for c in range(2):
        d=1.0008 if c else 0.9992; p=0.0;m=0.0;last=0.0
        for i in range(n):
            t=i/SR; e=np.exp(-t/adec); g=min(1.0,i/na)
            if i>non: y=(i-non)/nr; g*=(1-y)*(1-y)
            m+=6.283185307*f*ratio*d/SR; p+=6.283185307*f*d/SR; mo=np.sin(m+fb*last); last=mo; out[c,i]=np.sin(p+idx*np.exp(-t/idec)*mo)*e*g
    return out

@njit(nogil=True,cache=True,fastmath=True)
def svf(x,fc,q,mode):
    """time-varying state-variable filter. mode 0 low, 1 band, 2 high. fc: per-sample array."""
    n=x.shape[1]; out=np.empty_like(x)
    for c in range(x.shape[0]):
        s1=0.0;s2=0.0
        for i in range(n):
            g=np.tan(np.pi*min(fc[i],21000.0)/SR); k=1.0/q; a1=1/(1+g*(g+k)); a2=g*a1; a3=g*a2; v3=x[c,i]-s2; v1=a1*s1+a2*v3; v2=s2+a2*s1+a3*v3; s1=2*v1-s1; s2=2*v2-s2
            out[c,i]=v2 if mode==0 else (v1*k if mode==1 else x[c,i]-k*v1-v2)
    return out

@njit(nogil=True,cache=True,fastmath=True)
def choir(f,dur,atk,rel,nv,vowel0,vowel1,vibd,breath,seed):
    """a section of singers: jittered glottal pulses through five vowel formants that glide from vowel0 to vowel1."""
    F=np.array([[600.,1040.,2250.,2450.,2750.],[400.,750.,2400.,2600.,2900.],[350.,1700.,2700.,3700.,4950.],[325.,700.,2700.,3800.,4950.],[650.,1080.,2650.,2900.,3250.]]); A=np.array([[1.,.45,.32,.30,.12],[1.,.28,.11,.12,.06],[1.,.10,.18,.11,.05],[1.,.16,.05,.02,.01],[1.,.50,.45,.40,.12]]); B=np.array([60.,80.,110.,120.,140.])
    np.random.seed(seed); non=int(dur*SR); nr=max(1,int(rel*SR)); n=non+nr; out=np.zeros((2,n),np.float32); na=max(1,int(atk*SR)); st=np.zeros((2,5,2)); ph=np.random.rand(nv); dt=np.empty(nv); vr=np.empty(nv); vp=np.empty(nv); pl=np.empty(nv); pr=np.empty(nv); jit=np.zeros(nv); ton=np.random.rand(nv)*0.06*SR; lpl=0.0;lpr=0.0
    for v in range(nv): dt[v]=2.0**((np.random.rand()-0.5)*22/1200.0); vr[v]=4.6+1.3*np.random.rand(); vp[v]=np.random.rand()*6.283; a=np.random.rand()*np.pi*0.5; pl[v]=np.cos(a); pr[v]=np.sin(a)
    k=1/np.sqrt(nv); g5=np.zeros(5); a1=np.zeros(5);a2=np.zeros(5);a3=np.zeros(5);am=np.zeros(5)
    for i in range(n):
        t=i/SR; e=min(1.0,i/na); e=e*e*(3-2*e)
        if i>non: y=(i-non)/nr; e*=(1-y)*(1-y)
        l=0.0;r=0.0
        for v in range(nv):
            if i<ton[v]: continue
            jit[v]+=(np.random.rand()-0.5)*0.00006-jit[v]*0.0004; fv=f*dt[v]*(1+vibd*min(1.0,t/0.9)*np.sin(6.283*vr[v]*t+vp[v])+jit[v]); d=fv/SR; ph[v]+=d
            if ph[v]>=1: ph[v]-=1
            s=2*ph[v]-1-_blep(ph[v],d); l+=s*pl[v]; r+=s*pr[v]
        nz=(np.random.rand()*2-1)*breath; lpl+=0.35*(l*k+nz-lpl); lpr+=0.35*(r*k-nz-lpr)
        if i%32==0:
            x=min(1.0,t/max(0.1,dur)); x=x*x*(3-2*x)
            for j in range(5):
                fc=F[vowel0,j]*(1-x)+F[vowel1,j]*x; am[j]=A[vowel0,j]*(1-x)+A[vowel1,j]*x; q=fc/B[j]; gg=np.tan(np.pi*fc/SR); a1[j]=1/(1+gg*(gg+1/q)); a2[j]=gg*a1[j]; a3[j]=gg*a2[j]; g5[j]=1/q
        for c in range(2):
            xin=lpl if c==0 else lpr; y=0.0
            for j in range(5): v3=xin-st[c,j,1]; v1=a1[j]*st[c,j,0]+a2[j]*v3; v2=st[c,j,1]+a2[j]*st[c,j,0]+a3[j]*v3; st[c,j,0]=2*v1-st[c,j,0]; st[c,j,1]=2*v2-st[c,j,1]; y+=v1*g5[j]*am[j]*3.0
            out[c,i]=(y+0.10*xin)*e
    return out

# ------------------------------------------------------------------ drums and noises
def noise(n,seed,st=True): r=np.random.default_rng(seed); return r.standard_normal((2,n)).astype(np.float32)*0.33 if st else np.repeat(r.standard_normal((1,n)).astype(np.float32)*0.33,2,0)
def T(n): return np.arange(n)/SR
def st(x): return np.stack([x,x]).astype(np.float32)
def fc(*pts,n): # exponential breakpoints: (time,freq)...
    t=T(n); return np.exp(np.interp(t,[p[0] for p in pts],[np.log(p[1]) for p in pts]))
def kick(p0=210,p1=47,sweep=0.028,dec=0.34,click=0.5,drive=2.2,dur=0.6,seed=1,atk=0.0006):
    n=int(dur*SR); t=T(n); f=p1+(p0-p1)*np.exp(-t/sweep)+(260 if click>0 else 0)*np.exp(-t/0.004); x=np.sin(TAU*np.cumsum(f)/SR)*np.exp(-t/dec)*np.sin(np.minimum(1,t/atk)*np.pi/2)**2; x=np.tanh(x*drive)/np.tanh(drive); c=svf(noise(n,seed,False),fc((0,6000),(0.02,2500),n=n),0.8,1)[0]*np.exp(-t/0.0035)*click*2.2; x=(x+c)*np.minimum(1,(n-np.arange(n))/(0.03*SR)); return st(x)
def snare(f=188,dec=0.13,ndec=0.17,bright=5200,seed=2,dur=0.5):
    n=int(dur*SR); t=T(n); b=(np.sin(TAU*np.cumsum(f*(1+0.7*np.exp(-t/0.012)))/SR)+0.55*np.sin(TAU*np.cumsum(f*1.72*(1+0.5*np.exp(-t/0.010)))/SR))*np.exp(-t/dec)*0.7; z=noise(n,seed); z=svf(z,np.full(n,900.0),0.7,2); z=svf(z,np.full(n,float(bright)*1.9),0.7,0); e=np.exp(-t/ndec)*0.9+1.4*np.exp(-t/0.006); return (np.tanh((st(b)+z*e*1.5)*1.6)*0.8*np.minimum(1,(n-np.arange(n))/(0.05*SR))).astype(np.float32)
def clap(seed=3,dur=0.45):
    n=int(dur*SR); t=T(n); z=noise(n,seed); e=np.zeros(n)
    for k,d in enumerate((0,0.0105,0.0215,0.031)): e+=np.where(t>=d,np.exp(-(t-d)/(0.004 if k<3 else 0.085)),0)*(0.8 if k<3 else 1.0)
    return (svf(svf(z,np.full(n,1250.0),1.4,1),np.full(n,650.0),0.7,2)*e*3.0).astype(np.float32)
def hat(dec=0.035,seed=4,dur=None,tone=1.0):
    dur=dur or min(0.8,dec*7+0.02); n=int(dur*SR); t=T(n); x=np.zeros(n)
    for f in (3170,4337,5113,6331,7459,8789): x+=np.sign(np.sin(TAU*f*tone*t+f))
    z=noise(n,seed); y=st(x*0.10)+z*0.9; y=svf(y,np.full(n,7600.0),0.9,2); y=svf(y,np.full(n,6800.0),0.7,2); return (y*np.exp(-t/dec)*np.minimum(1,t/0.0007)*np.minimum(1,(n-np.arange(n))/(0.01*SR))*0.9).astype(np.float32)
def crash(dec=1.5,seed=5,dur=4.0,lo=2600):
    n=int(dur*SR); t=T(n); z=noise(n,seed); r=np.random.default_rng(seed); x=np.zeros((2,n))
    for c in range(2):
        for f in 2400*np.exp(r.random(26)*1.75): x[c]+=np.sin(TAU*f*t+r.random()*6)*np.exp(-t/(dec*(0.3+0.9*r.random())))*0.07
    y=svf(z+x.astype(np.float32),fc((0,lo*0.7),(0.4,lo),(dur,lo*1.6),n=n),0.7,2); return (y*(0.65*np.exp(-t/dec)+0.8*np.exp(-t/0.09))*np.minimum(1,t/0.001)*np.minimum(1,(n-np.arange(n))/(0.3*SR))).astype(np.float32)
def taiko(f=62,dec=0.55,seed=6,dur=1.6,slap=0.6):
    n=int(dur*SR); t=T(n); x=np.zeros(n)
    for r,a,d in ((1,1,1),(1.59,.45,.6),(2.14,.30,.45),(2.65,.18,.35),(3.16,.10,.25)): x+=a*np.sin(TAU*np.cumsum(f*r*(1+0.55*np.exp(-t/0.022)))/SR)*np.exp(-t/(dec*d))
    z=svf(noise(n,seed),fc((0,2600),(0.08,500),(dur,200),n=n),0.8,0)*np.exp(-t/0.045)*slap*3; return (np.tanh((st(x*0.8)+z)*1.5)*0.75*np.minimum(1,(n-np.arange(n))/(0.1*SR))).astype(np.float32)
def boom(dur=5.0,f0=85,f1=27,dec=1.6,seed=7,rough=1.0):
    """the big one: falling sub, rumbling low noise, a shock front, debris."""
    n=int(dur*SR); t=T(n); f=f1+(f0-f1)*np.exp(-t/0.16); s=np.sin(TAU*np.cumsum(f)/SR)*np.exp(-t/dec); s=np.tanh(s*2.4)*0.8; z=noise(n,seed); body=svf(z,fc((0,9000),(0.05,3800),(0.35,900),(1.5,260),(dur,90),n=n),0.8,0)*(1.1*np.exp(-t/0.10)+0.75*np.exp(-t/0.65)+0.30*np.exp(-t/(dec*1.2)))*2.2
    r=np.random.default_rng(seed); cr=np.zeros((2,n))
    for k in range(int(260*rough)):
        a=int((r.random()**2.2)*min(3.2,dur-0.2)*SR); m=int((0.004+0.03*r.random())*SR); g=(r.random()**3)*np.exp(-a/SR/1.1)*1.2; p=r.random(); w=r.standard_normal(m)*np.exp(-np.arange(m)/(m*0.25))*g; cr[0,a:a+m]+=w*np.cos(p*1.57); cr[1,a:a+m]+=w*np.sin(p*1.57)
    cr=svf(cr.astype(np.float32),np.full(n,1700.0),0.6,1)*0.8; y=st(s*1.1)+np.tanh(body*1.3)+cr; return (y*np.minimum(1,(n-np.arange(n))/(0.4*SR))).astype(np.float32)
def riser(dur,f0=250,f1=9000,q=1.6,p=2.2,seed=8,tone=True,m0=38,m1=62):
    n=int(dur*SR); t=T(n)/dur; z=noise(n,seed); y=svf(z,f0*(f1/f0)**(t**1.4),q,1)*(t**p)*2.4
    if tone: 
        f=mtof(m0+(m1-m0)*t**1.7); ph=np.cumsum(f)/SR; x=sum(((ph*k*(1+0.003*j))%1.0*2-1)*0.22/k**0.3 for k in (1,2) for j in (-1,0,1)); y=y+svf(st(x),300*(24.0**t),0.9,0)*(t**p)*0.9
    return (y*np.minimum(1,(n-np.arange(n))/(0.004*SR))).astype(np.float32)
def whoosh(dur,peak,f0=300,f1=3500,f2=200,q=1.1,seed=9,pan0=-0.7,pan1=0.7):
    n=int(dur*SR); t=T(n); z=noise(n,seed,False); y=svf(z,fc((0,f0),(peak,f1),(dur,f2),n=n),q,1); e=np.where(t<peak,(t/peak)**2.4,np.exp(-(t-peak)/((dur-peak)*0.28)))*np.minimum(1,(dur-t)/0.05); p=(pan0+(pan1-pan0)*t/dur+1)*np.pi/4; return (np.stack([y[0]*np.cos(p),y[1]*np.sin(p)])*e*3).astype(np.float32)
def thunder(dur=4.5,seed=10,near=1.0):
    n=int(dur*SR); t=T(n); r=np.random.default_rng(seed); z=noise(n,seed+1); e=np.zeros(n)
    for k in range(9): a=(r.random()**1.5)*1.7*(k>0); e+=np.where(t>=a,np.exp(-(t-a)/(0.10+0.5*r.random())),0)*(1.0 if k==0 else 0.55*r.random())
    low=svf(z,fc((0,2800*near+300),(0.12,800),(1.0,220),(dur,70),n=n),0.8,0)*e*2.6; ck=np.zeros((2,n))
    for k in range(90): a=int(r.random()**3*0.35*SR); m=int((0.002+0.008*r.random())*SR); w=r.standard_normal(m)*np.exp(-np.arange(m)/(m*0.3))*(r.random()**2)*1.6*near; p=r.random(); ck[0,a:a+m]+=w*np.cos(p*1.57); ck[1,a:a+m]+=w*np.sin(p*1.57)
    ck=svf(ck.astype(np.float32),np.full(n,900.0),0.6,2); return ((np.tanh(low*1.2)+ck*0.8)*np.minimum(1,(n-np.arange(n))/(0.6*SR))).astype(np.float32)
def shepard(dur,rate,f_c=420.0,width=1.35,noct=9,det=6,seed=11,saw=0.0,accel=0.0):
    """Shepard-Risset glissando: octave-spaced partials slide for ever while a bell-shaped spectrum stays put. rate in octaves/second (negative = falling)."""
    n=int(dur*SR); t=T(n); o=np.zeros((2,n)); pos=np.cumsum(rate*(1+accel*t/dur))/SR
    for c in range(2):
        for d in (-1,1):
            for k in range(noct):
                x=((k+pos+(0.013*d+0.007*c))%noct)-noct/2; f=f_c*2.0**x*2**(d*det/1200.0); w=np.exp(-0.5*(x/width)**2); ph=np.cumsum(f)/SR; s=np.sin(TAU*ph); 
                if saw>0: s=s+saw*(0.5*np.sin(2*TAU*ph)+0.33*np.sin(3*TAU*ph)+0.22*np.sin(4*TAU*ph))
                o[c]+=s*w*np.where(f<18000,1,0)
    return (o*0.20).astype(np.float32)
def reverse(x): return x[:,::-1].copy()

@njit(nogil=True,cache=True,fastmath=True)
def modal(n,t0,f,dec,amp,pan):
    """thousands of small struck resonances, each a decaying sine: what breaking glass is made of"""
    out=np.zeros((2,n),np.float32)
    for k in range(len(t0)):
        i0=int(t0[k]*SR); w=2*np.pi*f[k]/SR; r=np.exp(-1.0/(dec[k]*SR)); m=min(n-i0,int(dec[k]*SR*7)); c=2*r*np.cos(w); r2=r*r; gl=np.cos((pan[k]+1)*np.pi/4)*1.414; gr=np.sin((pan[k]+1)*np.pi/4)*1.414
        x=amp[k]*np.sin(w); y1=0.0; y2=0.0
        for i in range(m): y=x+c*y1-r2*y2; x=0.0; y2=y1; y1=y; out[0,i0+i]+=y*gl; out[1,i0+i]+=y*gr
    return out

# ------------------------------------------------------------------ rooms and mastering
def room(t60,pre=0.02,bright=0.5,seed=20,early=True,dur=None):
    """synthetic impulse response: diffuse noise whose decay time depends on frequency, plus sparse early reflections."""
    dur=dur or t60*1.25; n=int(dur*SR); r=np.random.default_rng(seed); out=np.zeros((2,n)); t=T(n); edges=[0,120,300,700,1500,3000,6000,12000,24000]; k60=[0.95,1.10,1.08,1.0,0.86,0.62*bright*1.6,0.42*bright*1.6,0.24*bright*1.6]
    for c in range(2):
        N=np.fft.rfft(r.standard_normal(n)); fr=np.fft.rfftfreq(n,1/SR)
        for b in range(8):
            w=np.clip(1-np.abs(np.log2(np.maximum(fr,20)/np.sqrt(max(edges[b],30)*edges[b+1])))/1.0,0,1); y=np.fft.irfft(N*w,n); out[c]+=y*np.exp(-6.9*t/(t60*k60[b]))*(0.7 if b==0 else 1.0)
    out*=np.minimum(1,t/0.012)**0.7
    if early:
        for k in range(22):
            a=int((0.006+0.085*r.random()**1.3)*SR); g=0.9*np.exp(-a/SR/0.05)*(r.random()-0.3)*3.0; out[k%2,a]+=g*np.std(out[:, :SR//10])*9; out[1-k%2,a+37]+=0.5*g*np.std(out[:, :SR//10])*9
    p=int(pre*SR); out=np.concatenate([np.zeros((2,p)),out],1); return (out/np.sqrt((out**2).sum()/2)).astype(np.float32)
def convolve(x,ir):
    from scipy.signal import oaconvolve
    return np.stack([oaconvolve(x[c],ir[c])[:x.shape[1]] for c in range(2)]).astype(np.float32)
@njit(cache=True,fastmath=True)
def follow(x,atk,rel):
    y=np.empty_like(x); e=0.0; a=np.exp(-1/(atk*SR)); r=np.exp(-1/(rel*SR))
    for i in range(len(x)): v=abs(x[i]); e=v+(e-v)*(a if v>e else r); y[i]=e
    return y
@njit(cache=True,fastmath=True)
def limiter(x,pk,ceil,look,rel):
    n=x.shape[1]; L=int(look*SR); out=np.empty_like(x); g=np.ones(n+L+1); r=np.exp(-1/(rel*SR)); need=np.minimum(1.0,ceil/np.maximum(pk,1e-9))
    # sliding minimum of the needed gain over the look-ahead window
    dq=np.empty(n+1,np.int64); h=0;tl=0; mn=np.empty(n)
    for i in range(n+L):
        if i<n:
            while tl>h and need[dq[tl-1]]>=need[i]: tl-=1
            dq[tl]=i; tl+=1
        j=i-L
        if j>=0:
            while dq[h]<j: h+=1
            mn[j]=need[dq[h]]
    e=1.0; s=np.empty(n)
    for i in range(n): e=min(mn[i],1+(e-1)*r); s[i]=e
    c=0.0; w=np.zeros(n)
    for i in range(n):
        c+=s[i]
        if i>=L: c-=s[i-L]
        w[i]=c/min(i+1,L)
    for i in range(n): k=w[i]; out[0,i]=x[0,i]*min(k,need[i] if need[i]<k else k); out[1,i]=x[1,i]*min(k,need[i] if need[i]<k else k)
    return out
def truepeak(x):
    """per-sample true peak: four-times oversampled, spread one sample each way"""
    from scipy.signal import resample_poly
    n=x.shape[1]; p=np.zeros(n)
    for i in range(0,n,SR*20):
        a=max(0,i-256); b=min(n,i+SR*20+256); u=np.abs(resample_poly(x[:,a:b],4,1,axis=1)).max(0).reshape(-1,4).max(1); m=min(SR*20,n-i); p[i:i+m]=u[i-a:i-a+m]
    return np.maximum(p,np.maximum(np.roll(p,1),np.roll(p,-1)))
def lufs(x):
    from scipy.signal import lfilter
    b1=[1.53512485958697,-2.69169618940638,1.19839281085285];a1=[1,-1.69065929318241,0.73248077421585];b2=[1,-2,1];a2=[1,-1.99004745483398,0.99007225036621]
    y=lfilter(b2,a2,lfilter(b1,a1,x,axis=1),axis=1); h=int(0.1*SR); w=4; e=np.array([np.mean(y[:,i:i+h*w]**2,axis=1).sum() for i in range(0,y.shape[1]-h*w,h)]); L=-0.691+10*np.log10(e+1e-12); m=e[L>-70]; g=-0.691+10*np.log10(m.mean()); m=e[L>g-10]; return -0.691+10*np.log10(m.mean()),L
