#!/usr/bin/env python3
"""mix.py -- balance by target loudness per section, side-chain, rooms, master. reads build/bus.npz, writes build/score.wav"""
import sys,os,time,wave; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ThreadPoolExecutor
from scipy.signal import lfilter
from synth import *
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'..','build'); t0=time.time(); Z=np.load(os.path.join(OUT,'bus.npz')); KT=Z['KT']; BUS={k:Z[k] for k in Z.files if k!='KT'}; N=BUS['pad'].shape[1]; tm=np.arange(N)/SR; EX=ThreadPoolExecutor(4)
def auto(*p): return np.interp(tm,[a for a,_ in p],[b for _,b in p]).astype(np.float32)
def hp(x,f,q=.7): return svf(x,np.full(x.shape[1],float(f)),q,2)
def lp(x,f,q=.7): return svf(x,np.full(x.shape[1],float(f)),q,0)
def kw(x): return lfilter([1,-2,1],[1,-1.99004745483398,0.99007225036621],lfilter([1.53512485958697,-2.69169618940638,1.19839281085285],[1,-1.69065929318241,0.73248077421585],x,axis=1),axis=1)
# ---- the balance: what each family should measure (K-weighted dB) in each scene
SEC=[('pixel',0,6,dict(fx=-30,amb=-37,kick=-33,ping=-28)),
('one',6,12,dict(keys=-17,pad=-24,choir=-26,fx=-23,arp=-32)),
('two',12,16.5,dict(pad=-18,perc=-22,kick=-23,sub=-23,fx=-20,drum=-31)),
('sea',16.5,20,dict(pad=-12,choir=-15,lead=-18,perc=-19,sub=-16,fx=-20,kick=-28)),
('three',20,26,dict(pad=-19,keys=-20,arp=-20,bass=-19,sub=-19,kick=-20,drum=-26)),
('chirp',26,30,dict(pad=-17,keys=-20,arp=-18,bass=-16,sub=-17,kick=-16,drum=-18,fx=-16)),
('chars',30,32,dict(fx=-12,choir=-18,brass=-20,sub=-18,perc=-16,kick=-20)),
('bang',32,35,dict(pad=-12,choir=-11,brass=-12,fx=-8,perc=-14,sub=-13,arp=-19,kick=-18)),
('web',35,42,dict(pad=-17,choir=-19,lead=-16,sub=-18,perc=-20,arp=-24,brass=-26,fx=-22)),
('galaxy',42,50,dict(pad=-14,choir=-15,lead=-12.5,brass=-17,sub=-16,kick=-17,drum=-18,perc=-15,arp=-21,fx=-17)),
('warp',50,52,dict(bass=-13,arp=-16,kick=-14,drum=-17,perc=-18,fx=-11)),
('planet',52,56,dict(pad=-23,choir=-23,keys=-25,sub=-27,fx=-24,perc=-30,amb=-27,ping=-25)),
('sunrise',56,62,dict(pad=-13,choir=-14,lead=-13.5,brass=-17,arp=-21,sub=-17,perc=-18,fx=-17,amb=-23)),
('clouds',62,70,dict(keys=-18.5,pad=-21,choir=-26,sub=-24,amb=-36,perc=-28,fx=-28)),
('peaks',70,76,dict(keys=-19,pad=-14,choir=-17,lead=-13.5,brass=-18,sub=-17,perc=-16,drum=-21)),
('storm',76,78,dict(pad=-14,choir=-19,lead=-16,brass=-19,fx=-11,drum=-17,perc=-16,keys=-20)),
('city',78,86,dict(pad=-19,lead=-14.5,bass=-14.5,sub=-20,kick=-14,drum=-17,arp=-21,fx=-18)),
('tunnel',86,94,dict(pad=-17,choir=-20,lead=-12.5,bass=-14.5,sub=-20,kick=-14,drum=-16,arp=-19,fx=-22)),
('exit',94,96,dict(pad=-15,choir=-17,lead=-13.5,bass=-17,kick=-14.5,drum=-15,fx=-11.5,arp=-20,sub=-20)),
('cathedral',96,104,dict(choir=-12,organ=-13,pad=-20,lead=-21,arp=-19,sub=-17,kick=-18,drum=-20,perc=-20,fx=-14.5)),
('cath2',104,112,dict(choir=-10.5,organ=-12,pad=-19,lead=-19,arp=-19,bass=-20,sub=-16,kick=-17,drum=-19,perc=-20,fx=-18)),
('open',112,114,dict(ping=-19,fx=-20,pad=-24,sub=-20,kick=-23,choir=-26)),
('zoom',114,128.72,dict(bass=-14,sub=-19,kick=-14.5,drum=-17,fx=-12.5,brass=-17,lead=-19,choir=-19,arp=-20,perc=-20)),
('hole',128.72,133,dict(organ=-12,sub=-14,brass=-17,pad=-19,choir=-17,perc=-19,fx=-14,kick=-22)),
('star',133,135.96,dict(organ=-13.5,sub=-15,brass=-17,pad=-19,choir=-18,perc=-21,fx=-13.5,kick=-22)),
('tear',135.96,139.96,dict(organ=-12.5,sub=-13.5,brass=-15,pad=-16.5,choir=-15,perc=-17,fx=-10.5,arp=-20)),
('hole2',139.96,148,dict(organ=-10,sub=-14,brass=-16,pad=-13,choir=-12,lead=-17,perc=-18,fx=-13,kick=-22)),
('fall',148,151,dict(lead=-16,organ=-15,pad=-18,choir=-16,brass=-19,sub=-18,fx=-18,kick=-24)),
('hover',151,156,dict(pad=-24,choir=-27,ping=-20,kick=-27)),
('pixel2',156,158,dict(ping=-26,kick=-31,fx=-32)),
('eye',158,162,dict(pad=-14.5,choir=-13.5,keys=-17,sub=-19,kick=-22,fx=-18,arp=-22,ping=-26)),
('dive',162,164,dict(pad=-12,choir=-13,bass=-16,sub=-17,kick=-15,drum=-14,fx=-14)),
('worlds',164,170,dict(pad=-12,choir=-12,lead=-10,brass=-15,organ=-19,bass=-13.5,sub=-18,kick=-13,drum=-14.5,perc=-16,arp=-16.5,fx=-17)),
('swirl',170,174,dict(pad=-12,choir=-12,lead=-12.5,brass=-15,sub=-16,kick=-15,drum=-15,arp=-17,fx=-14,perc=-18)),
('title',174,178,dict(pad=-9,choir=-9.5,brass=-12,organ=-13,lead=-14,keys=-20,sub=-15,fx=-10,kick=-18,perc=-14)),
('credits',178,184,dict(keys=-21,pad=-24,choir=-30,sub=-28,fx=-26,brass=-34,organ=-32)),
('end',184,188,dict(ping=-27,fx=-40,perc=-46,pad=-60,keys=-55))]
FALL=auto((0,20000),(147.2,20000),(149.7,260),(150.9,260),(151.6,20000),(188,20000)).astype(np.float64)               # crossing into the shadow: the world goes dull
duck=np.ones(N,np.float32); m=int(0.32*SR); sh=1-0.74*np.exp(-np.arange(m)/SR/0.080)*np.minimum(1,(m-np.arange(m))/(0.08*SR)); sh[:int(.004*SR)]=np.linspace(1,sh[int(.004*SR)],int(.004*SR))
for t,v in KT: i=int(t*SR); n=min(m,N-i); duck[i:i+n]=np.minimum(duck[i:i+n],1-(1-sh[:n])*min(1.0,v))
HP=dict(pad=95,choir=170,keys=45,arp=240,lead=170,brass=55,organ=40,drum=110,fx=24,amb=60,perc=34,bass=42)
DK=dict(bass=1.0,sub=1.0,pad=.75,organ=.45,choir=.55,lead=.35,arp=.6,brass=.4,amb=.5)
SND=dict(pad=(.24,.10),choir=(.30,.26),keys=(.30,.16),arp=(.24,.10),lead=(.22,.08),brass=(.22,.12),organ=(.16,.34),bass=(.02,0),sub=(0,0),kick=(.015,.0),drum=(.10,.015),perc=(.20,.12),fx=(.16,.12),amb=(.18,.10),ping=(.25,.55))
def strip(k):
    x=BUS[k]; x=lp(x,150) if k=='sub' else (hp(x,HP[k]) if k in HP else x)
    if k in DK: x=x*(1-(1-duck)*DK[k])
    e=np.concatenate([[0],np.cumsum((kw(x)**2).sum(0))]); pts=[]; last=None; info=[]
    for n,a,b,tg in SEC:
        L=-0.691+10*np.log10((e[int(b*SR)]-e[int(a*SR)])/((b-a)*SR)+1e-9)
        if L>-62: g=(tg[k]-L) if k in tg else (min(0,-34-L)); g=float(np.clip(g,-24,14)); info.append((n,L,g))
        else: g=last
        pts.append((a,b,g)); last=g if g is not None else last
    fst=next((g for _,_,g in pts if g is not None),0.0); xs=[];ys=[]
    for a,b,g in pts: g=fst if g is None else g; r=min(.05,(b-a)/4); xs+=[a+ (0.0 if a==0 else .003),b-r]; ys+=[g,g]
    x=(x*db(np.interp(tm,xs,ys))).astype(np.float32)
    if k not in('ping','kick','sub','bass','drum'): x=svf(x,FALL,.7,0)
    return k,x,info
res=list(EX.map(strip,BUS)); BUS={k:x for k,x,_ in res}; print('strips %.1fs'%(time.time()-t0),flush=True)
mix=sum(BUS.values()); h_=sum(BUS[k]*SND[k][0] for k in BUS); c_=sum(BUS[k]*SND[k][1] for k in BUS)
src=BUS['arp']*.32+BUS['keys']*.10+BUS['lead']*.11+BUS['ping']*.22; D_=int(.375*SR); dl=np.zeros((2,N),np.float32)                                   # ping-pong dotted eighth
for k in range(1,7): y=np.zeros_like(src); y[:,D_*k:]=src[:,:-D_*k]*.50**k; dl+=y if k%2 else y[::-1]
dl=lp(hp(dl,320),5200); mix=mix+dl; h_=h_+dl*.3
f1=EX.submit(lambda:convolve(hp(h_,150),room(2.6,0.018,0.55,21))*1.35); f2=EX.submit(lambda:convolve(hp(c_,130),room(6.8,0.035,0.42,22))*1.7); wet=f1.result()+f2.result(); wet=svf(wet,FALL+200,.7,0)
cut=auto((0,1),(31.93,1),(31.96,0.0),(31.999,0.0),(32.0,1),(51.955,1),(51.985,.05),(52.0,1),(61.96,1),(61.985,.15),(62,1),(95.96,1),(95.985,.02),(96,1),(128.68,1),(128.715,0),(128.749,0),(128.75,1),(135.955,1),(135.985,.06),(136.0,1),(139.955,1),(139.985,.04),(140.0,1),(173.97,1),(173.985,.05),(174,1),(184.43,1),(184.445,0.0),(184.449,0),(184.45,1),(188,1))   # tiny breaths before the big hits
wd=auto((0,1),(30,1),(31.9,1),(32,.55),(33.5,1),(52,.45),(53.5,1),(62,.5),(63.5,1),(112,.6),(113,1),(128.75,.6),(131,1),(150.5,1),(158,.6),(159,1),(184.4,1),(184.45,.9),(188,1)); mix=(mix+wet*wd)*cut; print('rooms %.1fs'%(time.time()-t0),flush=True)
# ---- the fader: planned loudness at the start and end of every scene (LUFS). only slow moves; hits keep their own shape
PLAN=dict(pixel=(-27,-26),one=(-16,-17),two=(-21,-12),sea=(-11,-10.5),three=(-18,-14),chirp=(-13,-8.5),chars=(-11,-11),bang=(-7.8,-7.8),web=(-17,-13.5),galaxy=(-10.5,-9.5),warp=(-9.5,-7.5),planet=(-21,-19),sunrise=(-11,-10),clouds=(-20,-17),peaks=(-12,-10.5),storm=(-10,-8.5),city=(-10,-9.5),tunnel=(-9.2,-8.5),exit=(-8.8,-7),cathedral=(-11.5,-11.5),cath2=(-10.5,-9),open=(-17,-14),zoom=(-9.8,-8),hole=(-13.5,-13.2),star=(-13.2,-10.5),tear=(-8.6,-10.2),hole2=(-8.4,-8),fall=(-9.5,-11),hover=(-20,-20),pixel2=(-27,-27),eye=(-14,-13),dive=(-11,-8),worlds=(-7.6,-7),swirl=(-9.5,-7),title=(-7.3,-7.3),credits=(-21,-21),end=(-28,-28))
_e=np.concatenate([[0],np.cumsum((kw(mix)**2).sum(0))]); xs=[];ys=[]
for i,(n,a,b,_) in enumerate(SEC):
    L=-0.691+10*np.log10((_e[int(b*SR)]-_e[int(a*SR)])/((b-a)*SR)+1e-9); p0,p1=PLAN[n]; mn=10*np.log10(np.mean(10**(np.linspace(p0,p1,50)/10))); r=.35 if n in('sea','three','web','clouds','peaks','tunnel','cath2','hole2','fall','hover','credits') else .02; xs+=[a+(0 if i==0 else r),b-(.35 if n in('eye',) else .02)]; ys+=[p0-mn+(mn-L),p1-mn+(mn-L)]
fad=np.interp(tm,xs,ys); print('fader dB:',' '.join(f'{n}{ys[2*i]:+.0f}' for i,(n,*_) in enumerate(SEC))); mix=(mix*db(fad)).astype(np.float32)
# ---- master: subsonic filter, mono lows, air, glue, saturation, look-ahead limiting
mix=hp(mix,24,.6); mid=(mix[0]+mix[1])*.5; sid=(mix[0]-mix[1])*.5; sid=hp(np.stack([sid,sid]),130,.6)[0]*.92; mix=np.stack([mid+sid,mid-sid]); mix=mix+hp(mix,6500,.6)*.40+hp(mix,2200,.5)*.16+svf(mix,np.full(N,92.0),.9,1)*.26-svf(mix,np.full(N,330.0),.8,1)*.14
pre=float(os.environ.get('DRIVE','1.0')); mix=mix*pre; e=follow(np.maximum(np.abs(mix[0]),np.abs(mix[1])),.010,.14); th=.52; gr=np.where(e>th,(th+(e-th)/1.8)/np.maximum(e,1e-9),1.0); mix=mix*gr.astype(np.float32)
mix=lp(np.tanh(mix*.80)/.80,19000,.7); out=limiter(mix.astype(np.float32),truepeak(mix),db(-1.5),.004,.08); f=np.ones(N,np.float32); f[-int(.4*SR):]=np.linspace(1,0,int(.4*SR))**2; out*=f;
# "inside it, everything": while the opening pixel runs the whole film (3.7-5.95 s), each picture is heard through a 1/30 s splinter of the finished score, cut from that same moment
# (the same clock as preel() in act1.cpp: a montage at 20 pictures a second, then five seconds of film per second, falling into the galaxy)
g_=int(SR/30); wn=np.hanning(g_); L_=2.27; bl=np.zeros((2,int(L_*SR)+g_),np.float32)
for k in range(int(L_*60)):
    t_=3.7+k/60; h_=int((t_-3.7)*20+1e-6)/20; m_=(8+149*h_/1.45+(t_-3.7-h_)) if t_<5.15 else 42.6+(t_-5.15)*5.0; u_=k/(L_*60); i=int(m_*SR); a_=int(k*SR/60); sg=out[:,i:i+g_]; bl[:,a_:a_+g_]+=sg/(np.sqrt((sg**2).mean())+.03)*wn*(.024+.070*u_**1.6+.22*u_**5)
bl=hp(bl,120); q_=int(L_*SR); bl[:,q_-int(.02*SR):q_]*=np.linspace(1,0,int(.02*SR)); i=int(3.7*SR); out[:,i:i+q_]+=bl[:,:q_]; out[:,i:i+q_]=np.tanh(out[:,i:i+q_]/.8)*.8
print('master %.1fs'%(time.time()-t0),flush=True)
L,mom=lufs(out); print('integrated %.1f LUFS, peak %.2f dBFS, max momentary %.1f, crest %.1f dB, limiting >3dB %.1f%%'%(L,20*np.log10(np.abs(out).max()),mom.max(),20*np.log10(np.abs(out).max()/np.sqrt((out**2).mean())),100*np.mean(20*np.log10(np.maximum(1e-9,np.abs(mix).max(0)))>1.7)))
def rowf(s):
    n,a,b,_=s; i,j=int(a*SR),int(b*SR); seg=out[:,i:j]; lm=mom[int(a*10):max(int(a*10)+1,int(b*10)-4)]; sp=np.abs(np.fft.rfft(seg.mean(0)*np.hanning(j-i)))**2; fr=np.fft.rfftfreq(j-i,1/SR); tot=sp.sum()+1e-20; bd=[10*np.log10(sp[(fr>=x)&(fr<y)].sum()/tot+1e-9) for x,y in ((20,60),(60,150),(150,500),(500,2000),(2000,6000),(6000,20000))]; w=np.corrcoef(seg[0],seg[1])[0,1]
    top=sorted(((-0.691+10*np.log10((kw(x[:,i:j])**2).sum(0).mean()+1e-9),k) for k,x in BUS.items()),reverse=True)[:7]
    return f"{n:9s} {a:5.1f}-{b:5.1f} mean {10*np.log10(np.mean(10**(lm/10))):6.1f} max {lm.max():6.1f} | "+' '.join(f'{v:4.0f}' for v in bd)+f" | corr {w:5.2f} | "+' '.join(f'{k}:{v:.0f}' for v,k in top)
print('section                mean/max LUFS          |  sub  low   lm  mid   hi  air (dB rel)'); print('\n'.join(EX.map(rowf,SEC)))
pcm=np.round(np.clip(out,-1,1)*8388607+(np.random.default_rng(1).random(out.shape)-np.random.default_rng(2).random(out.shape))).clip(-8388608,8388607).astype(np.int32); raw=np.empty((N,2,3),np.uint8)
for c in range(2):
    for k in range(3): raw[:,c,k]=(pcm[c]>>(8*k))&255
with wave.open(os.path.join(OUT,'score.wav'),'wb') as w: w.setnchannels(2); w.setsampwidth(3); w.setframerate(SR); w.writeframes(raw.tobytes())
np.savez(os.path.join(OUT,'mix.npz'),out=out,mom=mom); print('total %.1fs'%(time.time()-t0))
