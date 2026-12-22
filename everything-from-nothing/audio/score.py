#!/usr/bin/env python3
"""score.py -- 94 bars at 120 BPM, D minor -> D major. One theme, one pixel's ping, and every hit locked to the picture."""
import sys,os,time; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ThreadPoolExecutor
from synth import *
HERE=os.path.dirname(os.path.abspath(__file__)); DUR=188.0; N=int(DUR*SR); BT=0.5
def B(b,q=0.0): return b*2.0+q*0.5
BUS={k:np.zeros((2,N),np.float32) for k in ('pad','choir','keys','arp','lead','brass','organ','bass','sub','kick','drum','perc','fx','amb','ping')}
JOBS=[]; SEED=[1000]
def sd(): SEED[0]+=1; return SEED[0]
def put(bus,t,fn,*a,g=1.0,pan=0.0,rev=False,**k): JOBS.append((bus,t,fn,a,k,g,pan,rev))
def mixin(bus,t,y,g,pan):
    i=int(round(t*SR)); x=BUS[bus]; 
    if i<0: y=y[:,-i:]; i=0
    n=min(y.shape[1],N-i)
    if n<=0: return
    l=g*np.sqrt(2)*np.cos((pan+1)*np.pi/4); r=g*np.sqrt(2)*np.sin((pan+1)*np.pi/4); x[0,i:i+n]+=y[0,:n]*l; x[1,i:i+n]+=y[1,:n]*r
def run():
    def work(j): y=j[2](*j[3],**j[4]); return y[:,::-1].copy() if j[7] else y
    with ThreadPoolExecutor(4) as ex:
        for j,y in zip(JOBS,ex.map(work,JOBS)): mixin(j[0],j[1],y,j[5],j[6])
# ------------------------------------------------------------------ instruments
A=np.array
def strings(t,ms,d,v=1.0,atk=0.35,rel=0.9,cut=(700,3400,2400),nv=7,bus='pad',vib=0.0035,spread=0.95,det=17):
    for m in ms: f=mtof(m); k=0.62 if m<45 else 1.0; put(bus,t,saws,f,f,0.0,d,rel,nv,det,spread if m>45 else 0.35,atk,0.3,0.9,cut[0],cut[1],cut[2],max(atk,0.08),0.7,0.0,5.1,vib,0.25,0.0,sd(),g=v*k*0.30)
def line(t,seq,v=1.0,bus='lead',nv=6,cut=(1200,5200,3600),oct_=(0,),atk=0.05,rel=0.35,drive=0.0,shape=0.0,leg=0.06,vib=0.005,det=13):
    """a melody: seq of (beats, midi or None); each note glides out of the previous one"""
    last=None
    for q,m in seq:
        d=q*BT
        if m is not None:
            for o in oct_: f=mtof(m+o); f0=mtof(last+o) if last is not None else f; put(bus,t,saws,f0,f,leg if last is not None else 0.0,d-0.02,rel,nv,det,0.6,atk,0.25,0.85,cut[0],cut[1],cut[2],0.10,0.8,shape,5.4,vib,0.22,drive,sd(),g=v*0.34*(1.0 if o==0 else 0.62))
        last=m; t+=d
def vox(t,ms,d,v=1.0,vow=(1,0),atk=0.5,rel=1.2,nv=7,breath=0.02):
    for m in ms: put('choir',t,choir,mtof(m),d,atk,rel,nv,vow[0],vow[1],0.007,breath,sd(),g=v*0.25*(0.7 if m<50 else 1.0),pan=(m%5-2)*0.12)
def brass(t,ms,d,v=1.0,atk=0.05,rel=0.5,peak=2600,end=1300,drive=0.9):
    for m in ms: f=mtof(m); put('brass',t,saws,f*0.985,f,0.07,d,rel,4,10,0.5 if m>45 else 0.15,atk,0.35,0.78,260,peak,end,0.13,0.9,0.0,5.0,0.003,0.5,drive,sd(),g=v*0.27)
OR=A([0.5,1,1.5,2,3,4,5,6,8,10,12.]); 
def organ(t,ms,d,v=1.0,br=0.6,atk=0.03,rel=0.22,pan=0.0):
    am=A([.55,1,.32,.75,.42,.50*br,.16*br,.30*br,.26*br,.10*br,.10*br])
    for m in ms: put('organ',t,additive,mtof(m),d,am,OR,A([0.]*11),atk,rel,3.5,sd(),g=v*0.10,pan=pan)
PN=np.arange(1,15.)
def piano(t,m,d,v=0.8,pan=0.0):
    f=mtof(m); r=PN*np.sqrt(1+0.00035*PN*PN*(f/260)); am=(PN**-(1.75-0.9*v))*np.abs(np.sin(np.pi*PN*0.13))*1.9; dc=np.clip(5.5*(220/f)**0.55,0.5,9)/(1+0.32*(PN-1)); put('keys',t,additive,f,d,am,r,dc,0.0025,0.35,1.6,sd(),g=v*0.30,pan=pan+(m-64)*0.012)
def glass(t,m,v=0.5,pan=0.0,bus='arp',d=1.6): put(bus,t,additive,mtof(m),0.05,A([1,.33,.20,.09]),A([1,2.0,3.01,5.43]),A([d*.5,d*.3,d*.16,d*.08]),0.0015,d,4.0,sd(),g=v*0.26,pan=pan)
def bell(t,m,v=0.5,pan=0.0,bus='arp',d=3.5): put(bus,t,additive,mtof(m),0.1,A([.35,1,.38,.55,.30,.22,.12]),A([.5,1,1.19,2.0,2.74,3.0,4.07]),A([d,d*.8,d*.6,d*.45,d*.3,d*.25,d*.15]),0.002,d,3.0,sd(),g=v*0.20,pan=pan)
def harp(t,m,v=0.6,pan=0.0,damp=0.9,br=0.55,d=2.4,bus='keys'): put(bus,t,pluck,mtof(m),d,br,damp,0.17,sd(),g=v*0.42,pan=pan)
def ping(t,v=1.0,m=86): put('ping',t,additive,mtof(m),0.02,A([1,.18,.07,.03]),A([1,2.0,3.0,4.02]),A([1.1,.5,.25,.12]),0.0012,3.0,0.7,sd(),g=v*0.30)
def bassn(t,m,d,v=1.0,peak=1500,res=1.6,drive=1.6):
    f=mtof(m); put('bass',t,saws,f,f,0.0,d,0.05,2,7,0.15,0.003,0.12,0.72,240,peak,280,0.02,res,0.35,0,0,0,drive,sd(),g=v*0.36)
def subn(t,m,d,v=1.0,atk=0.01,rel=0.12): put('sub',t,additive,mtof(m),d,A([1,.22,.07]),A([1,2.,3.]),A([0.,0.,0.]),atk,rel,0.0,sd(),g=v*0.42)
def stab(t,ms,d=0.16,v=1.0,peak=6500,bus='lead'):
    for m in ms: f=mtof(m); put(bus,t,saws,f,f,0.0,d,0.16,7,24,1.0,0.003,0.12,0.6,900,peak,900,0.02,1.1,0.0,0,0,0,0.0,sd(),g=v*0.25)
def arpn(t,m,v=0.6,pan=0.0,d=0.09,peak=5200,shape=0.5): f=mtof(m); put('arp',t,saws,f,f,0.0,d,0.14,2,9,0.4,0.002,0.10,0.35,700,peak,600,0.012,1.5,shape,0,0,0,0.0,sd(),g=v*0.33,pan=pan)
KT=[]
KK=kick(p0=230,p1=49,sweep=0.022,dec=0.155,click=0.75,drive=2.0,dur=0.42); KS=kick(p0=118,p1=42,sweep=0.055,dec=0.24,click=0.0,drive=1.2,dur=0.7,atk=0.012); SN=snare(); SB=snare(f=165,dec=0.22,ndec=0.34,bright=4200,seed=12,dur=0.9); CL=clap(); HH=hat(); HC=hat(0.02,seed=14); HO=hat(0.17,seed=15); CR=crash(); CR2=crash(dec=2.4,seed=25,dur=6,lo=2100); TK=taiko(); TK2=taiko(f=88,dec=0.32,seed=16,slap=0.9,dur=1.0); TK3=taiko(f=47,dec=0.9,seed=17,dur=2.4)
def K(t,v=1.0,duck=True): 
    mixin('kick',t,KK,v*0.80,0)
    if duck: KT.append((t,v))
def S(t,v=1.0,y=None): mixin('drum',t,SN if y is None else y,v*0.62,0.05)
def C(t,v=1.0): mixin('drum',t,CL,v*0.75,-0.08)
def H(t,v=1.0,o=False,pan=0.2): mixin('drum',t,HO if o else HH,v*0.34,pan)
def X(t,v=1.0,y=None,pan=0.0): mixin('perc',t,CR if y is None else y,v*0.30,pan)
def TKO(t,v=1.0,y=None,pan=0.0): mixin('perc',t,TK if y is None else y,v*0.85,pan)
def fx(t,y,g=1.0,pan=0.0,bus='fx'): mixin(bus,t,y,g,pan)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# harmony ------------------------------------------------------------
CH=dict(Dm=(38,50,57,62,65,69),Bb=(34,46,53,62,65,70),F=(41,53,57,60,65,69),C=(36,48,55,60,64,67),Gm=(31,43,55,58,62,67),DmF=(41,53,57,62,65,69),A=(33,45,52,57,61,64),As=(33,45,52,57,62,64),Eb=(39,51,55,58,62,67),Cm=(36,48,55,60,63,67),Ab=(32,44,56,60,63,67),
 D=(38,50,57,62,66,69),AC=(37,49,57,61,64,69),Bm=(35,47,54,59,62,66),G=(31,43,55,59,62,67),Em=(40,52,55,59,64,67),CE=(40,52,55,60,64,67),FA=(33,45,53,60,65,69))
TH=[[(3,74),(.5,76),(.5,77)],[(2,77),(1,74),(1,70)],[(3,72),(1,69)],[(1,67),(1,72),(2,76)],[(1,67),(1,70),(1,74),(1,79)],[(2,77),(1,76),(1,74)],[(1.5,77),(.5,79),(1,77),(1,74)],[(2,76),(2,73)]]            # the theme, minor
TF=[[(3,77),(.5,79),(.5,81)],[(2,79),(1,76),(1,72)],[(3,77),(1,74)],[(1,70),(1,74),(2,77)],[(1,70),(1,74),(1,79),(1,82)],[(2,81),(1,79),(1,77)],[(2,77),(1,74),(1,70)],[(2,69),(2,73)]]                              # the theme, major (F)
def tr(seq,n): return [(q,None if m is None else m+n) for q,m in seq]
exec(open(os.path.join(HERE,'movements.py'),encoding='utf-8').read())
t0=time.time(); print(len(JOBS),'notes'); run(); print('synth %.1fs'%(time.time()-t0),flush=True)
np.savez(os.path.join(HERE,'..','build','bus.npz'),KT=np.array(KT),**BUS); print('buses saved %.1fs'%(time.time()-t0))
