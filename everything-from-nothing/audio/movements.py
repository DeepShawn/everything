# movements.py -- the score itself (executed inside score.py). Times are film times: bar = 2 s, beat = 0.5 s.
rg=np.random.default_rng(42)
DBL=[0,1,2,2.5,3,3.5,4,4.25,4.5,4.75,5,5.25,5.5,5.75,6,6.25,6.5,6.75,7,7.25,7.5,7.75,8,8.25,8.5,8.75,9]   # beats after 12 s at which the lines double
def phase(t): t=np.asarray(t,float); u=np.clip((t-25)/5,0,.99999); return TAU/4*(np.minimum(t,25)-20)+np.where(t>25,TAU/4*20*(1-(1-u)**.25),0)   # three-body orbital phase, same formula as the picture
_t=np.arange(20*SR,30*SR)/SR; _c=np.floor(phase(_t)*3/np.pi+1e-9); CROSS=np.concatenate([[20.0],_t[np.where(np.diff(_c)>0)[0]+1]])      # a body passes through the centre
BOLT=[76.4,76.62,77.1,77.45,77.55,78.55,78.72,80.1,80.22,81.9]; HOLD=[116,118,120,121.75,123.5,125,126.25]
PEN=[50,53,55,57,60,62,65,67,69,72,74,77,79,81,84,86,89,91,93]
def gliss(t0,t1,m0,m1,scale=(0,2,3,5,7,9,10),v=0.5,root=62):
    ns=[m for m in range(min(m0,m1),max(m0,m1)+1) if (m-root)%12 in scale]; ns=ns if m1>m0 else ns[::-1]
    for i,m in enumerate(ns): x=i/(len(ns)-1); harp(t0+(t1-t0)*x**0.85,m,v*(0.5+0.5*x),pan=-0.7+1.4*x,d=1.8)
def roll(t0,t1,v0,v1,y=None,div0=8,div1=16,f=None):
    t=t0
    while t<t1-0.01: x=(t-t0)/(t1-t0); (f or S)(t,(v0+(v1-v0)*x**1.5)*(0.9+0.2*rg.random())); t+=2.0/(div0*(div1/div0)**x if div0!=div1 else div0)
def rcrash(t,d,g=0.5): y=reverse(crash(dec=d*0.45,seed=sd(),dur=d,lo=1800)); fx(t-d,y*np.linspace(0.2,1,y.shape[1]).astype(np.float32),g)
# ===== I. a pixel (0-6)
ping(0.5,1.0); put('amb',0.55,additive,mtof(38),5.35,A([1,.45,.25,.10]),A([1,1.5,2.0,3.0]),A([0.,0,0,0]),4.0,0.5,4.0,sd(),g=0.10); ping(3.05,0.5,81)
for t in (4.0,5.0): 
    for d,v in ((0,.34),(.26,.22)): mixin('kick',t+d,KS,v,0)
fx(3.0,riser(3.0,180,7500,1.3,2.8,sd(),True,26,50),0.42)
# ===== II. one: the string and its harmonics (6-12)
fx(6.0,boom(3.4,74,36.7,1.0,sd(),0.25),0.42); X(6.0,0.45); put('keys',6.0,pluck,mtof(38),5.5,0.92,3.2,0.11,sd(),g=0.75); put('keys',6.0,pluck,mtof(26),5.5,0.9,4.0,0.21,sd(),g=0.70)
for i,(u,h) in enumerate(((.5,1),(1.,2),(1.5,3),(2.,4),(2.5,5),(3.,6),(3.5,7),(4.,8),(4.5,9))):
    f=73.416*h; put('keys',6+u,pluck,f,3.2,0.85,1.7,0.17,sd(),g=0.40+0.018*i,pan=(-1)**i*0.35); put('pad',6+u,additive,f,1.3,A([1,.35,.16,.08]),A([1,2.,3.,4.]),A([1.4,.9,.6,.4]),0.05,0.8,5.0,sd(),g=0.085,pan=(-1)**i*0.25); glass(6+u,int(round(69+12*np.log2(f/440)))+12,0.20,(-1)**i*0.6)
strings(8.0,(38,45,50),3.6,0.55,1.6,0.6,(250,900,700)); vox(9.0,(57,62,66),2.6,0.45,(3,1),1.4,0.7); fx(10.2,whoosh(1.9,1.55,200,2600,150,0.9,sd(),0.6,0.0),0.30)
# ===== III. two: every line becomes two (12-20)
for k,b in enumerate(DBL):
    t=12+b*BT; m=PEN[min(len(PEN)-1,int(k*0.66))]; v=0.30+0.016*k; put('perc',t,fm,mtof(m+12),0.03,2.01,2.4,0.02,0.10,0.0008,0.09,0.0,sd(),g=v*0.55,pan=(-1)**k*0.55); H(t,0.35+0.02*k,pan=-(-1)**k*0.5)
    if k%2==0 or k>14: mixin('kick',t,KS,0.16+0.012*k,0)
LAY=[50,62,57,69,65,38,45,76,74,81,77,84,88]
for k,m in enumerate(LAY): t=12+DBL[k]*BT; f=mtof(m); put('pad',t,saws,f,f,0.0,16.5-t,0.5,int(min(2**(k+1),9)),6+1.5*k,min(0.95,0.15+0.08*k),0.03,0.2,0.85,500+60*k,1100+150*k,3800,1.2,0.7,0.0,5,0.002,0.4,0.0,sd(),g=0.105*(1.1 if m<60 else 0.75))
for t,g,p in ((13.6,.35,-.6),(14.75,.75,.7),(16.0,.35,-.5),(17.3,.55,.5)): fx(t-1.2+0.0,whoosh(2.8,1.25,110,1500,90,0.7,sd(),-p,p),g,0.0,'amb')
fx(14.8,whoosh(2.4,1.2,90,2600,80,0.6,sd(),0.9,-0.9),0.85); fx(16.0,boom(3.0,80,34,0.9,sd(),0.2),0.42)
TKO(16.5,0.9,TK3); X(16.5,0.75); subn(14.1,26,2.35,0.55,0.4); subn(16.5,26,1.45,0.9); subn(18,22,1.9,0.9)
strings(16.5,(38,50,57,62,65,69,76),1.55,1.0,0.06,0.5,(900,4200,2600)); strings(18,(34,46,53,60,62,65,69,74),2.0,1.0,0.12,0.7,(900,3800,2400)); vox(16.5,(62,65,69),1.5,0.75,(1,0),0.25,0.5); vox(18,(62,65,70,72),2.0,0.85,(0,1),0.25,0.8)
line(16.5,[(1,81),(2,76),(1,77),(1,74),(2,72)],0.42,'lead',6,(900,3600,2400),(0,),0.12,0.6); gliss(19.3,20.0,62,89,v=0.35)
# ===== IV. three bodies (20-30): a crossing of the centre is a note; as they spiral in, the notes become a pitch
PR=['Dm','F','Bb','Gm','A']; EX={'Dm':(62,65,69,74,77,81),'F':(60,65,69,72,77,81),'Bb':(58,62,65,70,74,77),'Gm':(58,62,67,70,74,79),'A':(57,61,64,69,73,76)}
for b,c in enumerate(PR):
    t=20+2*b; strings(t,CH[c],2.0,0.36+0.09*b,0.08,0.4,(500,1300+500*b,900+400*b)); subn(t,CH[c][0]-12 if CH[c][0]>36 else CH[c][0],1.9,0.55+0.07*b)
    for e in range(16):
        if (b==4 and e>12): break
        acc=[1,.45,.7,.45][e%4]; r=CH[c][0] if CH[c][0]>31 else 43
        if b>0 or e%2==0: bassn(t+e*.125,r+(12 if e%4==3 else 0),0.085,(0.30+0.13*b)*acc,500+380*b)
for j,t in enumerate(CROSS):
    dt=(CROSS[j+1]-t) if j+1<len(CROSS) else 0.01
    if dt<0.045 or t>29.4: break
    c=EX[PR[min(4,int((t-20)/2))]]; m=c[[0,2,4,1,3,5,2,4,3,5,1,4][j%12]]; v=0.55+0.035*(t-20)
    if j%3==0: harp(t,m,v,-0.55,1.1); bell(t,m+12,v*0.35,-0.5,d=2)
    elif j%3==1: bell(t,m+12,v*0.85,0.05,d=2.4)
    else: arpn(t,m,v*0.95,0.55,0.14); glass(t,m+12,v*0.5,0.6)
for b in range(8,20): 
    t=20+b*.5-0.0; K(t-2.0 if False else t,0.45+0.03*(b-8)) if t<28 else None
for e in range(int((29.9-23)/0.125)): 
    t=23+e*.125; H(t,(0.25+0.05*(t-23))*(1 if e%4==2 else .6),pan=0.3*(-1)**e)
for t in (24.5,25.5,26.5,27.5): C(t,0.55)
roll(28.0,29.95,0.25,0.95,div0=16,div1=64); 
for e in range(8): K(28+e*.25,0.7,True)
_t=np.arange(int(26.0*SR),int(29.985*SR))/SR; _p=phase(_t)*3/np.pi; _f=np.gradient(_p)*SR; _y=np.zeros((2,len(_t)))
for h in range(1,15):
    for c_ in range(2): _y[c_]+=np.sin(TAU*h*_p*(1+0.0*c_)+0.5*c_*h)*h**-0.85*np.clip((15000-_f*h)/3000,0,1)*np.clip(_f*h/28,0,1)
fx(26.0,(np.tanh(_y*0.9)*(ss(26.6,29.9,_t)**1.6)).astype(np.float32),0.52); fx(28.0,riser(1.985,400,12000,1.5,2.4,sd(),True,45,81),0.45)
fx(30.0,boom(2.2,140,45,0.5,sd(),0.5),0.85); X(30.0,0.9); K(30.0,1.0); put('fx',30.0,additive,415.0,0.02,A([1,.5]),A([1,1.5]),A([.16,.1]),0.001,0.6,2.,sd(),g=0.35)
# white light comes apart (30.0-30.5): red, green and blue are the three notes of a triad, sliding from far away into place; then "three" begets the other characters, one blow each
_s=SEED[0]; SEED[0]=3000
for i_,(m0,m1,p_) in enumerate(((38,62,-.75),(93,65,0.),(50,69,.75))):
    _n=int(.5*SR); _u=np.arange(_n)/_n; _f=mtof(m0+(m1-m0)*(0.35*_u**.5+0.65*_u**4)); _c=np.cumsum(_f)/SR; _y=sum(np.sin(TAU*h*_c*(1+.0015*d)+h*i_)*h**-.9*np.clip((14000-_f*h)/3000,0,1) for h in range(1,14) for d in (-1,1)); _y=np.tanh(_y*(.35+1.1*_u**2))*(.30+.70*_u**2.2)*np.minimum(1,_u*60)*np.minimum(1,(1-_u)*90)
    fx(30.0,np.stack([_y,_y]).astype(np.float32),0.20,p_)
fx(30.02,riser(.478,500,12500,1.2,2.6,sd(),False),0.42)
for i_,(t,v,y_,p_,m_) in enumerate(((30.5,.0,TK3,0,62),(30.75,.70,TK2,-.25,65),(31.0,.82,TK,.10,69),(31.25,1.0,TK3,.30,74))):
    if v>0: TKO(t,v,y_,p_); fx(t-.25,whoosh(.42,.25,500,7500,900,.8,sd(),-.8,p_*2.2),.30); fx(t,boom(.9,120,44,.28,sd(),.35),.22*v,p_)
    for k_,q_ in ((m_,1.),(m_+12,.6),(m_+19,.35)): bell(t,k_,.85*q_,p_,'fx',1.6)
SEED[0]=_s
# ===== V. three begets all things (30.5-50)
TKO(30.5,1.1,TK3); subn(30.5,26,1.15,0.85,0.01,0.1); vox(30.5,(38,50,57,62),1.15,0.75,(3,3),0.15,0.12); brass(30.5,(26,38),0.9,0.5,0.02,0.3,900,400); rcrash(31.97,1.4,0.75); fx(30.97,reverse(boom(1.0,120,60,0.4,sd(),0)),0.35)
fx(32.0,boom(7.0,100,25.5,2.3,sd(),1.3),1.05); fx(32.0,crash(2.6,sd(),6.5,1700),0.60,-0.5); fx(32.004,crash(2.2,sd(),6,2400),0.55,0.5); TKO(32,1.3,TK3); TKO(32,1.0); K(32,1.2); subn(32,26,3.6,1.0,0.005,0.8)
brass(32,(26,38,45,50,57,62),2.7,1.0,0.01,1.2,3200,700); vox(32,(62,65,69,74),2.9,1.25,(0,1),0.03,1.4,9); strings(32,(38,50,57,62,65,69,74,81),2.6,1.1,0.01,1.4,(3000,5200,900))
for i in range(80): x=rg.random()**1.5; glass(32.25+3.6*x,int(rg.choice(PEN[8:]))+12,0.34*(1-x)**1.1+0.05,rg.random()*1.8-0.9)
P1=['Dm','Bb','F','C','Gm','DmF','Bb','A']; I=[.42,.48,.55,.66,.85,.92,1.0,1.0]
for b,c in enumerate(P1):
    t=34+2*b; k=I[b]; ch=CH[c] if c!='A' else CH['As']; d=2.0 if c!='A' else 1.0
    strings(t,ch,d,0.75*k,0.25 if b<4 else 0.10,0.8,(600,1500+2600*k,1200+1500*k)); vox(t,ch[-3:],d,0.80*k,(1,0),0.35,0.8); subn(t,ch[0]-(12 if ch[0]>36 else 0),1.92,0.55+0.4*k)
    if c=='A': strings(t+1,CH['A'],1.0,0.8,0.05,0.5,(900,5200,4200)); vox(t+1,CH['A'][-3:],1.0,0.95,(0,0),0.08,0.3)
    if b>=4: brass(t,[ch[1],ch[2],ch[3]],1.75,0.42*k,0.12,0.4,1500+500*k,900)
    line(t,TH[b],0.50 if b<4 else 0.80,'lead',7,(900,2600+2600*k,2000+1500*k),(0,) if b<4 else (0,12,-12),0.09 if b<4 else 0.05,0.5)
    e4=CH[c][2:]
    for e in range(16):
        if b>0: m=e4[[0,2,1,3,2,3,1,2][e%8]%len(e4)]+(12 if e%3 else 24); glass(t+e*.125,m,(0.10+0.20*k)*(1 if e%4==0 else .7),0.8*np.sin(e*1.9+b))
    if b<4: TKO(t,0.5+0.12*b,TK3); 
    if b in(2,3): [TKO(t+q*.5,v,TK2,p) for q,v,p in ((2.5,.35,-.4),(3,.45,.3),(3.5,.5,-.2))]
    if b>=4:
        for q,v,y,p in ((0,1.0,TK3,0),(.75,.45,TK2,-.4),(1.5,.6,TK,.3),(2,.55,TK2,.4),(2.5,.8,TK3,0),(3,.55,TK,-.3),(3.25,.4,TK2,.5),(3.5,.65,TK2,-.5),(3.75,.5,TK2,.2)): TKO(t+q*.5,v*(.8+.1*(b-4)),y,p)
        S(t+1.0,0.75,SB); K(t,0.8); K(t+1.25 if b%2 else t+0.75,0.55)
        for e in range(8): H(t+e*.25,0.35*(1 if e%2 else .6),e%4==3)
X(34,0.35); rcrash(42.0,1.8,0.45); X(42,1.0,CR2,-.3); X(42,.8,CR,.3); X(46,0.9,CR2,.2); gliss(41.3,42.0,57,89,v=0.5); gliss(45.4,46.0,58,86,v=0.4)
roll(49.0,49.98,0.35,1.1,div0=32,div1=64,f=lambda t,v:(TKO(t,v*0.6,TK2,rg.random()-.5),S(t,v*0.5))); fx(48.3,riser(1.68,300,11000,1.4,2.3,sd(),True,45,74),0.60)
# ===== VI. hyperspace (50-52)
fx(50.0,boom(2.6,150,42,0.7,sd(),0.6),0.85); X(50,1.0,CR2); K(50,1.1); fx(50.0,shepard(1.98,1.7,620,1.5,9,8,sd(),0.9,0.6)*np.linspace(.6,1.15,int(1.98*SR)).astype(np.float32),0.55)
for f0,f1,p in ((36.7,73.4,-.3),(36.9,73.9,.3),(55,110,0)): put('bass',50.0,saws,f0,f1,1.95,1.93,0.03,8,34,0.9,0.02,0.1,1.0,260,1100,6500,0.4,1.4,0.3,0,0,0,1.6,sd(),g=0.26,pan=p)
SC=[50,53,57,60,62,65,69,72,74,77,81,84,86,89,93,96]
for e in range(31): arpn(50+e*.0625,SC[(e*3)%16 if e%2 else e//2],0.40+0.012*e,0.85*(-1)**e,0.045,3000+200*e)
for e in range(8): K(50+e*.25,0.75+0.03*e); H(50.125+e*.25,0.6,True)
roll(51.0,51.95,0.3,0.9,div0=32,div1=64); fx(50.6,riser(1.36,500,14000,1.2,2.0,sd(),False),0.55); [fx(50.1+.38*i,whoosh(.42,.2,700,5200,300,1.2,sd(),(-1)**i*.9,-(-1)**i*.9),.40) for i in range(5)]
# ===== VII. a world (52-62)
fx(52.0,boom(4.5,58,28,1.6,sd(),0.1),0.50); ping(52.0,0.9,81); ping(52.75,0.35,88); subn(52.3,26,3.4,0.40,1.2,0.5)
for m,t,g in ((81,52.4,.045),(88,53.0,.035),(93,53.6,.025),(69,52.4,.05)): put('amb',t,additive,mtof(m),55.8-t,A([1,.2]),A([1,2.]),A([0.,0.]),1.3,0.5,6.0,sd(),g=g)
for i in range(24): t=52.7+3.0*rg.random(); m=int(rg.choice([86,88,93,98,100,105])); n_=1+int(rg.random()*3); [put('amb',t+.07*q,additive,mtof(m),0.03,A([1.]),A([1.]),A([0.]),0.002,0.03,0.0,sd(),g=0.020,pan=rg.random()*1.8-.9) for q in range(n_)]
strings(54.0,(31,43,50,55,58,62,69),1.95,0.55,1.3,0.15,(300,900,3000)); vox(54.4,(62,67,70),1.55,0.55,(3,1),1.0,0.15); rcrash(56.0,2.0,0.55); gliss(55.35,56.0,58,94,(0,2,4,6,7,9,11),0.55,70)
X(56,1.0,CR2); fx(56.0,boom(4,70,29,1.2,sd(),0.1),0.55); TKO(56,1.0,TK3)
for t,ch,d,v in ((56,(34,46,53,58,62,65,69,72),2.0,1.0),(58,(36,48,55,60,64,67,74),2.0,1.0),(60,(33,45,53,60,65,69),1.0,.95),(61,(36,48,55,58,60,65),1.0,1.0)): strings(t,ch,d,0.95*v,0.12,0.8,(900,4600,2800)); vox(t,ch[-4:],d,0.95*v,(0,0),0.2,0.8); brass(t,ch[1:4],d*.95,0.42,0.18,0.5,1500,1100); subn(t,ch[0]-(12 if ch[0]>36 else 0),d*.96,0.85); TKO(t,0.8,TK3)
line(56,[(1,74),(1,77),(2,81),(1,76),(1,79),(2,84),(1,84),(1,82),(2,79)],0.85,'lead',7,(1200,5200,3600),(0,-12),0.06,0.6)
for b,ch in ((56,(70,74,77,81,84)),(58,(72,76,79,84,88)),(60,(69,72,77,81,84))): [bell(b+e*.25,ch[[0,2,4,1,3,2,4,3][e]]+12*(e%3==0),0.34,0.7*np.sin(e*2.1)) for e in range(8)]
_n=int(2.3*SR); _z=svf(noise(_n,sd()),fc((0,160),(1.2,900),(2.3,5200),n=_n),0.8,0); _fl=np.interp(np.arange(_n),np.arange(0,_n+3200,3200),0.55+0.45*rg.random(_n//3200+2)); fx(59.7,(np.tanh(_z*5)*_fl*np.linspace(0,1,_n)**2.0).astype(np.float32),0.62,0,'amb'); fx(59.95,riser(2.04,200,10000,1.3,2.3,sd(),True,41,65),0.45); roll(61.0,61.95,0.2,0.9,div0=24,div1=48,f=lambda t,v:TKO(t,v*.7,TK,rg.random()-.5))
# ===== VIII. above the clouds (62-78): the theme in major, alone on a piano, then with everyone
X(62,0.9,CR2); fx(62.0,boom(4,60,29,1.3,sd(),0.0),0.40); PF=['F','CE','Dm','Bb','Gm','FA','Bb','A']; J=[.40,.45,.50,.58,.78,.92,1.0,.85]
_n=int(16*SR); _w=svf(noise(_n,sd()),(520+260*np.sin(T(_n)*0.9)+180*np.sin(T(_n)*2.3+1)),1.2,1); fx(62.0,(_w*(0.6+0.4*np.sin(T(_n)*0.7)**2)*np.minimum(1,T(_n)/2)).astype(np.float32),0.16,0,'amb')
for b,c in enumerate(PF):
    t=62+2*b; k=J[b]; ch=CH[c]; strings(t,ch,2.0,0.72*k,0.35 if b<4 else 0.14,1.0,(600,1500+2300*k,1300+1200*k)); subn(t,ch[0]-(12 if ch[0]>36 else 0),1.92,0.42+0.40*k); 
    if b>=2: vox(t,ch[-3:],2.0,0.62*k,(1,0),0.5,0.9)
    q=t
    for d,m in TF[b]: piano(q,m,0.78 if b<6 else 0.6); piano(q,m-12,0.42); q+=d*BT
    e4=ch[1:]; [harp(t+e*.25,e4[[0,2,4,1,3,2,4,3][e]%len(e4)]+(12 if e in(2,6) else 0),0.26+0.16*k,0.6*np.sin(e*1.7),1.2) for e in range(8)]
    if b>=4: line(t,TF[b],0.70,'lead',7,(900,4600,3200),(0,-12),0.07,0.6); brass(t,ch[1:4],1.8,0.40*k,0.15,0.4,1500,1000)
    if 2<=b<7: TKO(t,0.35+0.10*b,TK3); 
    if 4<=b<7: [TKO(t+q_*.5,v*.9,y,p) for q_,v,y,p in ((1.5,.4,TK,.3),(2,.5,TK2,-.3),(2.5,.65,TK3,0),(3,.45,TK2,.4),(3.5,.5,TK,-.3))]; S(t+1,0.5,SB)
X(70,0.9,CR2,-.2); gliss(69.4,70.0,60,89,(0,2,4,5,7,9,10),0.45,65); rcrash(76.4,1.0,0.35)
for e in range(16): [strings(76+e*.125,(45,57,61,64,69),0.09,(0.45+0.035*e)*(1 if e%4==0 else .75),0.01,0.06,(700,2200+220*e,1800),5)]
for i,t in enumerate(BOLT): fx(t,thunder(4.2,sd(),1.0 if i%2==0 else .6),(0.95 if i<5 else 0.60)*(1 if i%2==0 else .6),(-1)**i*0.45)
fx(76.2,riser(1.78,150,9000,1.3,2.3,sd(),True,33,57),0.55); roll(77.0,77.92,0.3,1.0,div0=32,div1=64,f=lambda t,v:(TKO(t,v*.5,TK2,rg.random()-.5),S(t,v*.55)))
# ----- falling through the eye (76.75-78): the wall of cloud turns around us, so the wind goes round too; its howl climbs an octave on the dominant
_s=SEED[0]; SEED[0]=7600; _r=np.random.default_rng(77); _n=int(1.27*SR); _t=76.75+T(_n); _u=(_t-76.75)/1.25; _e=ss(76.75,77.05,_t)*(.35+.65*_u**1.4)*(1-ss(77.985,78.02,_t)); _nz=noise(_n,7601); _y=np.zeros((2,_n))
for m0,m1,q_,g in ((45,57,7,1.0),(52,64,9,.8),(57,69,10,.8),(64,76,12,.5)): _y+=svf(_nz,mtof(m0+(m1-m0)*_u**1.6)*(1+.012*np.sin(_t*23+m0)),q_,1)*g*1.3
_y+=svf(noise(_n,7602),fc((0,500),(1.27,3800),n=_n),.8,1)*1.5+svf(noise(_n,7603),fc((0,5200),(1.27,8800),n=_n),.7,2)*.55*(.7+.3*_u); _w=(np.sin((_t-76.75)*(2.6+5.2*_u)*2.2)*.85+1)*np.pi/4
fx(76.75,(np.tanh(_y*1.3)*_e*np.stack([np.cos(_w),np.sin(_w)])*1.41).astype(np.float32),0.62)
for k in range(260): _tt=76.95+1.03*_r.random()**.8; mixin('fx',_tt,hat(0.006+.01*_r.random(),seed=7700+k%40),.05+.09*_r.random(),_r.random()*1.9-.95)     # rain on the lens
for t,g,q_ in ((76.80,.55,-.6),(77.27,.5,.5),(77.71,.6,-.4),(77.86,.7,.6)): fx(t,thunder(2.2,sd(),1.0)[:,:int(1.9*SR)],g,q_)
SEED[0]=_s
# ===== IX. the city folds (78-96)
fx(78,boom(3.5,130,34,1.0,sd(),0.5),0.80); X(78,1.0,CR2); PC=['Dm','Dm','Dm','Bb','F','C','Gm','DmF','BbA']; BP=[1,0,.7,.85,0,.8,.65,0,1,0,.7,.85,0,.9,.75,.9]; TOP={'Dm':(62,65,69),'Bb':(62,65,70),'F':(60,65,69),'C':(60,64,67),'Gm':(62,67,70),'DmF':(62,65,69),'A':(61,64,69)}
for b,c in enumerate(PC):
    for h in ((0,1) if c=='BbA' else (0,)):
        cc=('Bb','A')[h] if c=='BbA' else c; t=78+2*b+h; L=1.0 if c=='BbA' else 2.0; r=CH[cc][0]; r=r if r>=36 else r+0; up=(b/8.0)
        for e in range(int(L*8)):
            if BP[e]: bassn(t+e*.125,r+(12 if e in(3,11,15) else 0),0.095,BP[e]*0.95,900+1500*up+500*(e%8==0),1.9,2.0)
        subn(t,r if r<36 else r-12,L*.97,0.50); strings(t,CH[cc][1:],L,0.30+0.28*up,0.05,0.25,(700,2000+2500*up,2000+2000*up))
        [stab(t+e*.125,[n+12*(b>=6) for n in TOP[cc]],0.13,0.42+0.26*up,2500+4500*up) for e in ((0,3,6,10,12) if L>1.5 else (0,3,6))]
        if b>=2:
            e4=[*TOP[cc],TOP[cc][0]+12,TOP[cc][1]+12]; [arpn(t+e*.125,e4[[0,2,4,1,3,2,4,3][e%8]]+12,0.30+0.2*up,0.75*(-1)**e,0.06,2600+3000*up) for e in range(int(L*8))]
        if b>=5: vox(t,TOP[cc],L,0.55+0.1*(b-5),(0,0),0.1,0.3)
for i in range(3,6):
    q=82+2*i
    for d,m in TH[i]: vox(q,(m-12,m),d*BT,0.55+.12*(i-3),(0,0),0.03,0.2,7); q+=d*BT
for i,b in enumerate(range(2,8)): line(78+2*b,TH[i],0.80+0.03*i,'lead',7,(2200,6500,4600),(0,12) if i<3 else (0,12,-12),0.012,0.22,0.0,0.15); 
line(94,[(1,82),(1,81),(1,81),(1,85)],1.0,'lead',7,(2500,8000,8000),(0,-12),0.01,0.15)
for q in range(36):
    t=78+q*.5
    if t<94: K(t,0.98); 
    if q%2 and t<94: C(t,0.80); S(t,0.42)
    if t<95: H(t+.25,0.75,True,0.15); [H(t+e*.125,(0.55,.3,.42,.3)[e],pan=0.35*(-1)**e) for e in range(4)]
    if t>=86 and t<94: [H(t+e*.0625,0.24,pan=-.5) for e in range(1,8,2)]
for t in (81.75,85.75,89.75): [S(t+e*.0625,0.4+0.12*e) for e in range(4)]
for b in (82,86,90): X(b,0.8,CR if b!=86 else CR2,.25)
for e in range(14): fx(88.6+e*.5,whoosh(0.62,0.26,500,4300,240,1.1,sd(),(-1)**e*.95,-(-1)**e*.95),0.24+0.02*e)
roll(94.0,95.97,0.35,1.15,div0=16,div1=64); [K(94+e*.25,0.8) for e in range(4)]; [K(95+e*.125,0.7) for e in range(7)]; fx(92.0,riser(3.98,150,13000,1.3,2.6,sd(),True,38,74),0.62); fx(93.0,shepard(2.97,0.9,700,1.4,9,8,sd(),0.6,1.0)*np.linspace(0,1,int(2.97*SR)).astype(np.float32)**1.5,0.42)
# ----- the city is a picture on a pane of glass: it cracks on three beats and bursts on the bar (its own seeds, so that nothing else in the score moves)
def gcrack(t,size,seed,g):
    r=np.random.default_rng(seed); n=int(12+34*size); dt=np.sort(r.random(n)**1.5)*(.05+.20*size); dt[0]=0; ev=[]
    for k in range(n):
        a=1.0 if k==0 else .60*np.exp(-dt[k]/(.05+.09*size))*(.3+.7*r.random())
        for _ in range(9 if k==0 else 4): ev.append((dt[k],np.exp(r.uniform(np.log(1200),np.log(11500))),r.uniform(.004,.028)*(2.4 if k==0 else 1),a*r.uniform(.35,1),np.clip(r.normal(0,.2+3.0*dt[k]),-1,1)))
    y=modal(int(1.0*SR),*[A(c) for c in zip(*ev)])*.30; m=int(.25*SR); q=T(m); y[:,:m]+=svf(noise(m,seed+1),np.full(m,4200.),.6,2)*np.exp(-q/.007)*.9; y[:,:m]+=np.sin(TAU*np.cumsum(70+190*np.exp(-q/.018))/SR)*np.exp(-q/.050)*.55*size; fx(t,np.tanh(y*1.2).astype(np.float32),g)
gcrack(95.0,.35,9101,.85); gcrack(95.5,.62,9103,1.0); gcrack(95.75,1.0,9105,1.15)
_r=np.random.default_rng(9107)
for k in range(46): _tt=95.02+.92*_r.random()**.55; mixin('fx',_tt,modal(int(.12*SR),A([0.,0.]),A([_r.uniform(2200,9500),_r.uniform(4200,13000)]),A([.006,.004]),A([1.,.7]),A([0.,0.])),.05+.16*_r.random()*(_tt-95),_r.random()*1.6-.8)      # it keeps creaking
_ev=[]
for k in range(1100):                                            # the burst, and then a rain of splinters in the nave
    b=k<420; dt=.055*_r.random()**1.6 if b else .03+_r.exponential(.62); 
    if dt>4.2: continue
    f0=np.exp(_r.uniform(np.log(1100 if b else 1900),np.log(6500 if b else 8200))); d=_r.uniform(.018,.075) if b else _r.uniform(.03,.24)*(3000/f0)**.35; a=(.55 if b else 1.0*np.exp(-dt/1.15))*_r.random()**(1 if b else 2.2); p_=_r.uniform(-1,1)
    for q_,g_ in ((1,1),(_r.uniform(2.1,2.55),.6),(_r.uniform(3.9,4.6),.35)):
        if f0*q_<17500: _ev.append((dt,f0*q_,d/q_**.6,a*g_,p_))
_y=modal(int(5.6*SR),*[A(c) for c in zip(*_ev)])*.16; _m=int(1.1*SR); _q=T(_m); _y[:,:_m]+=svf(noise(_m,9108),fc((0,7200),(.12,3800),(1.1,1500),n=_m),.55,1)*np.exp(-_q/.12)*1.5+svf(noise(_m,9109),np.full(_m,620.),.8,1)*np.exp(-_q/.055)*1.6
fx(96.0,np.tanh(_y*1.1).astype(np.float32),1.05); fx(96.02,whoosh(1.15,.24,420,5600,260,.9,9110,-.85,.85),.50); fx(96.10,whoosh(1.30,.36,360,4300,220,.9,9111,.85,-.85),.42)
_sd=SEED[0]; SEED[0]=9200                                         # some of the splinters ring in the key of the organ
for k in range(70): _tt=96.04+min(3.6,_r.exponential(.85)); glass(_tt,int(_r.choice([86,89,91,93,96,98,101,103,105])),(.08+.30*_r.random()**2)*np.exp(-(_tt-96)*.35),_r.random()*1.9-.95,'arp',.35+1.0*_r.random())
SEED[0]=_sd
# ===== X. the cathedral (96-114): organ, choir, and the pixel flying ahead as a bell
fx(96.0,boom(6,92,26,2.0,sd(),0.5),0.95); X(96,1.0,CR2,-.3); X(96,.8,CR,.3); K(96,1.1); TKO(96,1.1,TK3)
PX=[(38,50,57,62,65,69),(34,46,57,62,65,70),(41,53,57,60,65,72),(39,51,58,62,67,70),(36,48,55,62,63,67),(32,44,56,60,63,67),(31,43,55,58,62,67),(33,45,52,57,62,64),(38,50,57,62,69)]; RES={7:(33,45,52,57,61,64)}
MX=[[(4,81)],[(2,77),(2,74)],[(3,72),(1,76)],[(2,74),(2,79)],[(3,75),(1,74)],[(2,72),(2,75)],[(2,74),(2,70)],[(2,74),(2,73)],[(4,74)]]
for b,ch in enumerate(PX):
    t=96+2*b; d=2.0; k=(1,.8,.85,.9,.85,.9,.95,1.0,.45)[b]
    if b<8:
        q=t
        for tt,cc,dd in (((t,ch,d),) if b not in RES else ((t,ch,1.0),(t+1,RES[b],1.0))): organ(tt,cc,dd*.97,0.62*k,0.65); vox(tt,cc[-4:],dd,0.95*k,(1,0),0.12 if b==0 else 0.3,1.2 if dd>1 else .5,8); strings(tt,cc[:4],dd,0.45*k,0.15,0.9 if dd>1 else .4,(500,1900,1300))
        for dq,m in MX[b]: vox(q,(m,),dq*BT,1.0*k,(0,0),0.08,0.5,8); line(q,[(dq,m)],0.34*k,'lead',6,(900,3400,2600),(0,),0.12,0.6); q+=dq*BT
        subn(t,ch[0]-(12 if ch[0]>36 else 0),1.92,0.85)
        for e in range(16): m=ch[2+[0,2,1,3,2,3,0,3,1,2,3,1,2,0,3,2][e]%(len(ch)-2)]+(24 if e%5==0 else 12); bell(t+e*.125,m,(0.42 if e%4==0 else 0.26)*k,0.85*np.sin(b*2+e*.8),d=1.8)
        K(t,0.95); SBv=0.85; S(t+1.0,SBv,SB); TKO(t+1.0,0.5,TK); 
        if b>=2: K(t+.75,0.55); [H(t+e*.25,0.30,pan=.4*(-1)**e) for e in range(8)]
        if b>=4: K(t+1.5,0.6); [H(t+e*.125,0.20,pan=-.3) for e in range(1,16,2)]; [bassn(t+e*.125,ch[0] if ch[0]>=33 else ch[0]+12,0.08,0.38+0.04*(b-4),700+120*b) for e in range(16) if e%4!=0]
X(102,0.8,CR2,.3); X(108,0.8,CR,-.3); fx(109.6,riser(2.3,200,9000,1.2,2.6,sd(),True,45,69),0.45); fx(111.3,whoosh(1.2,0.62,300,5200,150,0.8,sd(),-.8,.8),0.55); fx(112.0,boom(3.5,62,29,1.2,sd(),0.05),0.55)
strings(112.0,(38,50,57),1.9,0.42,0.5,0.3,(300,700,1500)); subn(112.0,26,1.95,0.6,0.02)
for e in range(4): ping(112+e*.5,0.75+0.1*e,(74,81,86,93)[e]); glass(112+e*.5,(74,81,86,93)[e],0.5,0,'ping'); mixin('kick',112+e*.5,KS,0.42+.05*e,0)
fx(112.4,riser(1.58,300,12000,1.3,2.5,sd(),True,50,74),0.55); rcrash(114,1.2,0.4)
# ===== XI. forty-two orders of magnitude (114-128.7): everything falls, for ever
zc=np.loadtxt(os.path.join(HERE,'zoom.csv'),delimiter=','); zt=zc[:,0]; zv=np.abs(np.gradient(zc[:,1],zt)); zv=np.convolve(zv,np.ones(5)/5,'same')     # speed of the dive, decades per second
_n=int(14.0*SR); _x=np.interp(114+T(_n),zt,zv); _x=np.clip(_x/7.5,0,1.2); _w=svf(noise(_n,sd()),(180+5200*_x**1.4),1.0,1); fx(114,(_w*(0.12+1.5*_x**1.5)).astype(np.float32),0.42,0,'amb')
_s=shepard(13.6,-0.42,520,1.45,9,7,sd(),0.8,1.4); _n=_s.shape[1]; fx(114,(_s*(0.55+0.45*np.interp(114+T(_n),zt,np.clip(zv/6,0,1)))*np.minimum(1,T(_n)/0.4)*np.minimum(1,(_n-np.arange(_n))/(0.4*SR))).astype(np.float32),0.62)
fx(114,boom(3,140,34,0.9,sd(),0.4),0.80); X(114,1.0,CR2); R=[38,38,39,39,40,40,41,42,43,44,45]; HB=[114]+HOLD+[127.3]; RT_=[38,39,40,41,42,43,44,45]
for i in range(len(HB)-1):
    a,b_=HB[i],HB[i+1]; r=RT_[i]; q=a; e=0
    while q<b_-0.01:
        frz=(q-a)<0.42 and i>0  # the picture hangs still: so does the rhythm
        if not frz: bassn(q,r+(12 if e%4==3 else 0),0.09,0.80*(1,.6,.75,.6)[e%4],800+260*i,1.9,2.2); H(q,0.55*(1,.5,.8,.5)[e%4],pan=.35*(-1)**e)
        q+=.125; e+=1
    if i>0:
        fx(a,boom(1.8,135,42,0.5,sd(),0.35),0.62); X(a,0.8,CR if i%2 else CR2,.3*(-1)**i); K(a,1.1); ch=(r+12,r+19,r+24,r+27,r+31,r+36); brass(a,(r-12+12,r+12,r+19),0.40,0.80,0.006,0.35,4200,900); stab(a,(r+24,r+27,r+31,r+36),0.30,0.80,8000); vox(a,(r+24,r+31),0.5,0.7,(0,0),0.02,0.5)
        fx(a-0.32,whoosh(0.34,0.30,400,7000,3000,1.0,sd(),0,0),0.45)
    subn(a,r-12,min(b_-a,3)*.96,0.62)
q=114.0
while q<127.2:
    st_=int(round((q-114)/.25)); near=any(0.02<q-h<0.45 for h in HOLD)
    if not near and not any(abs(q-h)<0.03 for h in HOLD):
        if st_%8 in(0,3,6): K(q,0.92)
        if st_%8 in(2,): S(q,0.75); C(q,0.45)
        if st_%8 in(6,): S(q,0.75); C(q,0.45)
        if st_%8 in(5,7) and q>118: S(q,0.22)
        if q>121: K(q+.125,0.35,False)
        if q>124: S(q+.125,0.25)
    q+=.25
for i,h in enumerate(HOLD): [arpn(h+.42+e*.0625,(RT_[i+1]+24+[0,3,7,12,15,19,24,27][e%8]),0.40,0.8*(-1)**e,0.04,3500+400*i) for e in range(min(14,int(((HB[i+2])-h-.45)/.0625)))]
for m in (74,69,65,50): f=mtof(m); put('lead',127.25,saws,f,f/9.0,1.45,1.40,0.04,8,30,1.0,0.05,0.1,1.0,3500,2600,300,0.5,1.2,0.0,0,0,0,0.6,sd(),g=0.20)
fx(127.3,reverse(crash(0.7,sd(),1.40,1200)),0.75); fx(127.2,whoosh(1.5,1.42,150,5200,2000,0.8,sd(),0,0),0.55); roll(127.3,128.55,0.7,0.25,div0=32,div1=48,f=lambda t,v:TKO(t,v*.5,TK2,rg.random()-.5))
# ===== XII. the hole (128.75-156)
fx(128.75,boom(8,72,23.5,3.0,sd(),0.6),1.10); X(128.75,.9,CR2); TKO(128.75,1.3,TK3); K(128.75,1.1)
HX=[(128.75,3.2,(26,38,50,57,62,65,69)),(132,4,(34,46,53,57,62,65,70)),(136,4,(31,43,50,58,62,67,69)),(140,2,(33,45,52,57,62,64,69)),(142,2,(33,45,52,57,61,64,69)),(144,4,(38,50,57,62,65,69,74)),(148,1.7,(38,50,57,62,65,69))]
for i,(t,d,ch) in enumerate(HX):
    k=(.72,.70,.80,.90,1.0,1.12,.8)[i]; organ(t,ch,d*.985,0.85*k,0.45+0.09*i,0.05,0.5); brass(t,(ch[0]+(12 if ch[0]<33 else 0),ch[1],ch[2]),min(d,2.6)*.9,0.70*k,0.03,1.2,1900+260*i,420); subn(t,ch[0] if ch[0]<36 else ch[0]-12,d*.97,1.0)
    if i>=2: vox(t,ch[-4:],d,0.72*k,(3,0),0.5,1.2,8); strings(t,ch[1:],d,0.55*k,0.4,1.0,(500,1500+500*i,1300))
    if 0<i<6: TKO(t,1.0,TK3)
for t,d,m,v in ((132,2,65,.8),(134,1,62,.8),(135,1,58,.8),(136,2,67,.9),(138,1,70,.95),(139,1,74,1.),(140,2,69,1.),(142,2,73,1.05),(144,3,74,1.15),(147,.5,76,1.1),(147.5,.5,77,1.1)): brass(t,(m-12,m-24) if m>66 else (m,m-12),d*.97,0.95*v,0.06,0.5,2600+60*(t-132),1500); line(t,[(d*2,m if m>66 else m+12)],0.30*v,'lead',6,(900,2600+90*(t-132),1800),(0,),0.10,0.5)     # the theme, four times slower, in the horns
q=130.0; j=0; gap=0.25                                              # three notes over four beats; clocks slow down near the horizon
while q<149.0:
    c=[h for h in HX if h[0]<=q][-1][2]; top=[69,74,76] if q<132 else [c[-1],c[-1]+5 if q<140 else c[-2]+12,c[-1]+7]; m=top[j%3]+(12 if (q>136 and j%9==8) else 0); v=0.55+0.03*(q-130); organ(q,(m,),gap*.8,0.52*min(v,1.05),0.9,0.006,0.16,0.35*(-1)**j); 
    if q>134: organ(q,(m-12,),gap*.8,0.34*min(v,1.05),0.6,0.006,0.16,-0.35*(-1)**j)
    if j%2==0: put('perc',q,fm,2600,0.01,1.41,1.5,0.01,0.018,0.0005,0.03,0,sd(),g=0.16,pan=.5*(-1)**(j//2))
    gap=0.25*(1+max(0,(q-142))**1.7*0.028); q+=gap; j+=1
fx(140.2,whoosh(4.2,2.0,60,520,50,0.6,sd(),-.9,.9),1.0); fx(139.0,whoosh(3.2,1.3,200,2300,120,0.8,sd(),.9,-.9),0.35)
# ----- the star that is torn apart (130.4-147): its own orbit plays the sound. pitch = orbital frequency, pan = where it is around the hole
_s=SEED[0]; SEED[0]=9000; _r=np.random.default_rng(136)
def star_orbit(L=2.07,dt=0.02,tmax=110.0):                      # the same timelike geodesic as src/act5.cpp
    u=(1-(1-4/L**2)**.5)/2; x=np.array([1/u,0.0]); v=np.array([0.0,L*u]); acc=lambda x:(lambda r2:-x*(.5/r2**1.5+1.5*L*L/r2**2.5))(x@x); a=acc(x); R=[1/u]; P=[0.0]
    for _ in range(int(tmax/dt)): v=v+a*dt/2; x=x+v*dt; a=acc(x); v=v+a*dt/2; r=(x@x)**.5; R.append(r); P.append(P[-1]+L/r**2*dt)
    return np.arange(len(R))*dt,np.array(R),np.array(P)
_q,_R,_P=star_orbit(); _n=int(9.6*SR); _t=130.9+T(_n); _tau=(_t-136.0)*15.0; _rr=np.interp(np.abs(_tau),_q,_R); _ph=np.sign(_tau)*np.interp(np.abs(_tau),_q,_P); _f=66*(14/_rr)**1.38
_a=np.minimum(1,(3.0/_rr)**.95)*ss(130.9,132.6,_t)*(1-ss(138.0,140.4,_t)); _c=np.cumsum(_f)/SR*TAU; _pn=-np.sin(_ph-np.interp((136-134.95)*15,_q,_P)*-1)*.82; _y=[]
for _d in (-1,1): _y.append(sum(np.sin(_c*k*(1+_d*.0016*k)+k*_d*.4)/k**1.15*(1+.25*np.sin(_ph*2+k)) for k in range(1,8)))
_z=svf(noise(_n,9001),np.clip(_f*5.5,200,9000),1.8,1)*2.2; _y=np.tanh(np.stack(_y)*.75)*.55+_z*(3.0/_rr)**.5; _w=(_pn+1)*np.pi/4; _y=_y*_a*np.stack([np.cos(_w),np.sin(_w)])*1.35
fx(130.9,_y.astype(np.float32),0.62); fx(135.05,riser(.945,400,10500,1.5,2.6,9002,False),0.40)
fx(136.0,boom(6.0,92,25,2.0,9003,1.2),1.10); X(136.0,1.0,CR2); TKO(136.0,1.2,TK3); fx(136.0,whoosh(1.9,.03,9500,5200,260,1.5,9004,-.9,.9),.75); put('fx',136.0,fm,98.0,2.8,1.414,7.0,0.5,1.4,0.001,0.5,0.25,9005,g=0.26); put('fx',136.0,fm,147.0,2.0,2.76,4.0,0.3,0.9,0.001,0.4,0.1,9006,g=0.12)
for k in range(5): fx(136.25+.42*k*(1+.12*k),whoosh(.62,.24,500,4200-500*k,320,1.2,9010+k,.95*(-1)**k,-.95*(-1)**k),0.42-.05*k)      # the stream lashing round
for k in range(120): _tt=136.7+3.5*_r.random()**.85; glass(_tt,int(_r.choice([79,81,82,86,89,91,94,98,101])),.10+.26*_r.random()**2,_r.random()*1.9-.95,'arp',.35+.9*_r.random())     # embers
fx(138.55,riser(1.43,200,12500,1.4,2.5,9020,True,45,69),0.62); fx(139.2,reverse(crash(0.6,9021,.78,1500)),0.6)
fx(140.0,boom(7.0,110,29,2.3,9022,0.7),1.10); X(140.0,1.0,CR2); TKO(140.0,1.2,TK3); K(140.0,1.0)
_n=int(6.5*SR); _t=T(_n); _z=svf(noise(_n,9023),fc((0,5200),(.35,1900),(3.0,900),(6.5,380),n=_n),.75,1)*1.5+svf(noise(_n,9024),fc((0,900),(6.5,160),n=_n),.8,0)*1.6; _e=np.minimum(1,_t/.006)*(.34+.66*np.exp(-_t/.7))*(1-ss(4.3,6.45,_t)); _fl=np.stack([.55+.75*(.5+.5*np.cos(TAU*1.91*_t+q))**3 for q in (0,1.4)]); fx(140.0,(_z*_e*_fl).astype(np.float32),0.62)     # the jets: one knot every 0.52 s, left and right pole apart
for m,g in ((57,.16),(64,.13),(69,.14),(74,.12),(76,.10),(81,.09)): f=mtof(m); put('lead',140.0,saws,f,f,0.0,3.4,1.4,8,20,1.0,0.003,1.1,0.30,7200,2600,800,0.8,0.9,0.0,0,0,0,0.35,sd(),g=g)
SEED[0]=_s
for m,g in ((50,.30),(57,.22),(38,.30),(62,.16)): f=mtof(m); put('lead',147.0,saws,f,f/5.5,2.9,2.8,0.3,7,22,0.9,0.8,0.1,1.0,1500,1200,120,1.0,0.9,0.0,0,0,0,0.3,sd(),g=g)
fx(148.2,reverse(boom(1.6,90,40,0.6,sd(),0.1)),0.45)
for t in (150.0,151.1): 
    for d,v in ((0,.70),(.27,.42)): mixin('kick',t+d,KS,v,0)
_n=int(4.9*SR); _u=T(_n)/4.9
for c0,c1,g in ((50,86,.20),(57,93,.15),(62,98,.13),(65,86,.12),(69,93,.10),(74,98,.08),(76,86,.07)):      # blueshift: the whole sky climbs and closes to one tone
    _f=mtof(c0+(c1-c0)*_u**1.5+(86-c1)*ss(.70,.98,_u)); y=np.stack([np.sin(TAU*np.cumsum(_f*(1+s_*0.004*(1-_u)))/SR+c0) for s_ in(-1,1)])*(np.minimum(1,_u*4)*(1-_u)**0.5*(0.8+0.2*np.sin(TAU*(3+9*_u)*T(_n)+c0))); fx(150.95,y.astype(np.float32),g,0,'ping')
strings(151.2,(62,69,74,77),2.6,0.40,1.0,1.8,(500,2600,5200)); vox(151.4,(74,81),2.0,0.45,(1,2),0.8,1.6)
# ===== XIII. one pixel, one eye, every world (156-174): the theme comes home in D major
ping(156.4,1.0); mixin('kick',157.0,KS,.25,0); mixin('kick',157.26,KS,.16,0); fx(157.2,riser(0.79,200,4000,1.2,2.2,sd(),True,38,50),0.25)
put('keys',158.0,pluck,mtof(38),5.0,0.92,3.2,0.11,sd(),g=0.8); put('keys',158.0,pluck,mtof(50),4.0,0.9,2.2,0.13,sd(),g=0.5); fx(158.0,boom(2.4,74,36.7,0.8,sd(),0.1),0.40); fx(158.05,whoosh(.55,.35,400,5000,900,1.0,sd(),0,0),0.40)
fx(158.42,boom(4,66,30,1.4,sd(),0.0),0.55); X(158.42,.55,CR2)
strings(158.42,(35,47,54,62,66,69,73),1.55,0.75,0.25,0.6,(600,2900,2000)); vox(158.42,(62,66,69,73),1.55,0.95,(3,0),0.35,0.6,8); subn(158.42,35-12+0,1.5,0.7,0.05); strings(160,(31,43,55,59,62,66,69),2.0,0.80,0.12,0.5,(700,3000,2400)); vox(160,(62,66,69,71),2.0,0.95,(0,1),0.2,0.6,8); subn(160,31,1.95,0.75)
for q in range(1,8): [mixin('kick',158+q*.5+d,KS,v,0) for d,v in ((0,.55),(.2,.30))]
for t,p in ((160.0,-.7),(160.75,.7),(161.25,0)): fx(t-.03,whoosh(.20,.07,900,6500,900,1.4,sd(),p*.5,p),0.34); glass(t,(86,90,93)[int(p>0)+2*(p==0)],0.5,p,'ping')
fx(160.44,whoosh(.36,.13,300,1800,200,0.8,sd(),0,0),0.42); mixin('perc',160.5,TK2,.5,0)
for i,(t,m) in enumerate(((158.9,74),(159.4,78),(159.9,81),(160.4,83),(160.9,81),(161.4,78))): bell(t,m,.45,.4*(-1)**i); 
strings(162,(33,45,52,57,62,64,69),1.0,0.95,0.10,0.2,(700,2600,3600)); vox(162,(62,64,69,74),1.0,0.9,(1,0),0.2,0.15,8); strings(163,(33,45,52,57,61,64,69),1.0,0.98,0.04,0.12,(1500,4200,7500)); vox(163,(61,64,69,73),0.97,0.95,(0,0),0.05,0.10,8); subn(162,33,1.9,0.8); fx(162.0,riser(1.98,200,13000,1.3,2.3,sd(),True,45,74),0.60); fx(162.3,whoosh(1.3,.95,200,5200,300,.8,sd(),-.6,.6),0.55)
roll(162.5,163.95,0.25,1.05,div0=16,div1=64); [K(162+e*.5,.6+.1*e) for e in range(4)]; [bassn(162+e*.125,33+(12 if e%4==3 else 0),.09,.55+.02*e,700+130*e) for e in range(16)]
PD=['D','AC','Bm','G','Em']; DT={'D':(62,66,69),'AC':(61,64,69),'Bm':(62,66,71),'G':(62,67,71),'Em':(64,67,71),'A':(64,69,73)}; TD=[[(3,74),(.5,76),(.5,78)],[(2,76),(1,73),(1,69)],[(3,74),(1,71)],[(1,67),(1,71),(2,74)],[(1,76),(1,79),(1,81),(1,85)]]
for b in (0,1,2):
    c=PD[b]; t=164+2*b; ch=CH[c]; r=ch[0]; strings(t,ch,2.0,0.95,0.04,0.4,(1200,6000,4200)); vox(t,[n+12*(n<66) for n in DT[c]],2.0,1.05,(0,0),0.05,0.5,8); brass(t,(r,r+12,ch[2],ch[3]),1.85,0.62,0.03,0.3,3000,1500); organ(t,ch,1.9,0.36,0.8); subn(t,r-12,1.94,0.70)
    line(t,TD[b],1.05,'lead',8,(2500,7500,5200),(0,12,-12),0.012,0.3)
    for e in range(16):
        if BP[e]: bassn(t+e*.125,r+(12 if e in(3,11,15) else 0),0.095,BP[e]*0.95,2200+300*b,1.8,2.0)
        e4=[*DT[c],DT[c][0]+12,DT[c][1]+12]; arpn(t+e*.125,e4[[0,2,4,1,3,2,4,3][e%8]]+12,0.44,0.8*(-1)**e,0.06,5200); glass(t+e*.125,e4[[4,1,3,0,2,4,1,3][e%8]]+24,0.20,-0.8*(-1)**e)
    [stab(t+e*.125,[n+12 for n in DT[c]],0.13,0.52,7000) for e in (0,3,6,10,12)]
    for q in range(4): K(t+q*.5,1.0); H(t+q*.5+.25,.8,True); [H(t+q*.5+e*.125,(.6,.32,.45,.32)[e],pan=.35*(-1)**e) for e in range(4)]; (C(t+q*.5,.85),S(t+q*.5,.6)) if q%2 else None
    for q_,v,y,p in ((0,1.0,TK3,0),(.75,.45,TK2,-.4),(1.5,.6,TK,.3),(2.5,.8,TK3,0),(3.25,.45,TK2,.5),(3.5,.6,TK2,-.5)): TKO(t+q_*.5,v*.85,y,p)
for b in (0,1,2):
    q=164+2*b
    for d,m in TD[b]: vox(q,(m-12,m),d*BT,1.25,(0,0),0.03,0.25,9); q+=d*BT                                   # everyone sings
fx(164,boom(3,120,34,1.0,sd(),0.4),0.75); X(164,1.1,CR2,-.3); X(164,1.0,CR,.3); X(166,.8,CR,.2); X(168,.9,CR2,-.2)
for k in range(7): t=163.5+k; fx(t,whoosh(.75,.30,1400,8200,1800,1.3,sd(),-.9,.9),0.42); [mixin('perc',t+.03*i+0.012*rg.random(),hat(0.012,seed=sd()),.10,rg.random()*1.6-.8) for i in range(14)]; (S(t,0.55) if t<170 else None)
[S(169.5+e*.0625,.35+.09*e) for e in range(8)]
fx(170,boom(4,90,30,1.4,sd(),0.6),0.80); X(170,1.0,CR2); strings(170,(31,43,55,59,62,67,71),2.0,0.72,0.04,0.7,(3500,2600,1800)); vox(170,(67,71,74,79),2.0,0.95,(0,1),0.06,0.8,8); subn(170,31,1.9,0.85); line(170,TD[3],0.62,'lead',7,(1500,4200,3000),(0,12),0.05,0.6); fx(170.1,whoosh(1.8,.7,300,3600,200,.8,sd(),.9,-.9),0.50)
for i in range(56): x=rg.random(); glass(170.05+1.9*x,int(rg.choice([74,78,79,81,83,86,90,91,93]))+12*(rg.random()<.3),0.32,rg.random()*1.8-.9)
strings(172,(40,52,55,59,64,67),1.0,0.90,0.05,0.2,(900,3600,5200)); strings(173,(33,45,52,57,61,64,69),1.0,1.0,0.03,0.12,(1200,5200,9000)); vox(172,(64,67,71,76),1.0,1.0,(1,0),.08,.2,8); vox(173,(64,69,73,76),.98,1.15,(0,0),.05,.1,8); brass(172,(28+12,52,59),.95,.7,.04,.1,2200,1800); brass(173,(33,45,52,57),.95,.9,.04,.08,2600,3600); subn(172,28,.95,.9); subn(173,33,.95,1.0)
q=172
for d,m in TD[4]: vox(q,(m-12,m),d*BT,1.2,(0,0),0.03,0.12,9); q+=d*BT
line(172,TD[4],1.05,'lead',8,(2200,7500,7500),(0,12,-12),0.012,0.12); roll(172.0,173.97,0.25,1.2,div0=16,div1=64); [K(172+e*.25,.7+.03*e) for e in range(4)]; [K(173+e*.125,.7+.03*e) for e in range(8)]; fx(171.6,riser(2.38,180,14000,1.3,2.5,sd(),True,45,81),0.70); rcrash(174.0,1.6,0.55); roll(173.0,173.97,.4,1.0,div0=32,div1=64,f=lambda t,v:TKO(t,v*.55,TK2,rg.random()-.5))
# ===== XIV. the name, and the way back (174-188)
fx(174,boom(8,100,25.5,2.6,sd(),0.9),1.10); X(174,1.3,CR2,-.4); X(174.004,1.2,CR,.4); TKO(174,1.4,TK3); TKO(174,1.1); K(174,1.2)
strings(174,(38,50,57,62,66,69,74,78,81),3.4,1.15,0.01,2.6,(4500,5200,900)); vox(174,(62,66,69,74,78),3.2,1.3,(0,1),0.02,2.4,9); brass(174,(26,38,45,50,57,62,66),3.0,1.0,0.01,2.0,4200,700); organ(174,(26,38,50,57,62,66,69,74,78),3.2,0.75,0.8,0.01,2.2); subn(174,26,4.0,1.0,.005,1.5); line(174,[(6,86)],0.85,'lead',8,(3000,6500,1500),(0,-12),0.01,2.0); gliss(174.05,174.9,62,98,(0,2,4,7,9),0.45,62)
for t,ch,d,v in ((177.6,(37,49,57,61,64),2.2,.30),(180.0,(35,47,54,62,66),2.0,.32),(182.0,(31,43,55,59,62),1.5,.32)): strings(t,ch,d,v,0.8,1.0,(400,1300,900)); subn(t,ch[0]-(12 if ch[0]>36 else 0),d*.95,.35,.3,.4)
for t,m,v in ((176.0,74,.62),(177.5,76,.42),(177.75,78,.46),(178.0,76,.60),(179.0,73,.48),(179.5,69,.46),(180.0,74,.62),(181.5,71,.48),(182.0,67,.46),(182.5,71,.48),(183.0,74,.52)): piano(t,m,v); piano(t,m-12,v*.55)
for t,m in ((176.25,57),(176.5,62),(176.75,66),(177.0,69),(178.25,57),(178.5,61),(178.75,64),(180.25,54),(180.5,59),(180.75,62),(181.0,66),(182.25,55),(182.75,62)): harp(t,m,.30,.3*(-1)**int(t*4),1.4)
fx(183.35,reverse(crash(0.6,sd(),1.09,900)),0.50); fx(183.35,whoosh(1.10,1.04,120,4200,3000,.8,sd(),0,0),0.42); fx(183.4,riser(1.04,200,6000,1.3,2.2,sd(),True,38,86),0.30)
ping(184.45,1.0); ping(185.0,.22,81); put('perc',187.30,fm,1900,0.004,1.3,1.0,0.004,0.006,0.0003,0.012,0,sd(),g=0.10)
