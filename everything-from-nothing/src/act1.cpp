// act1.cpp -- 0:00-0:48. One pixel -> a line -> its double -> a fabric -> three bodies tracing infinity -> one.
#include "film.h"
#include <unistd.h>
void Orbit8::init(){ // Chenciner-Montgomery figure-eight, integrated for one period with RK4 (G=m=1)
  D s[12]={0.97000436,-0.24308753,-0.97000436,0.24308753,0,0, 0.46620368,0.43236573,0.46620368,0.43236573,-0.93240737,-0.86473146};
  auto acc=[](const D*q,D*o){ for(int i=0;i<6;i++)o[i]=q[6+i]; for(int i=0;i<3;i++){ D ax=0,ay=0; for(int j=0;j<3;j++)if(j!=i){ D dx=q[2*j]-q[2*i],dy=q[2*j+1]-q[2*i+1],r2=dx*dx+dy*dy,k=1/(r2*sqrt(r2)); ax+=dx*k;ay+=dy*k; } o[6+2*i]=ax;o[7+2*i]=ay; } };
  int sub=8; D h=T/N/sub; xz.resize(2*(N+2)); for(int n=0;n<N+2;n++){ xz[2*n]=s[4]; xz[2*n+1]=s[5]; for(int k=0;k<sub;k++){ D a[12],b[12],c[12],d[12],y[12]; acc(s,a); for(int i=0;i<12;i++)y[i]=s[i]+h/2*a[i]; acc(y,b); for(int i=0;i<12;i++)y[i]=s[i]+h/2*b[i]; acc(y,c); for(int i=0;i<12;i++)y[i]=s[i]+h*c[i]; acc(y,d); for(int i=0;i<12;i++)s[i]+=h/6*(a[i]+2*b[i]+2*c[i]+d[i]); } } }
Orbit8 OR;
static const D W0=TAU_/4.0, T_INSP=B(12.5); // one figure-eight every 2 bars, six centre-crossings per period
D body_phase(D t){ D p=W0*(min(t,T_INSP)-T_THREE); if(t>T_INSP){ D L=T_MERGE-T_INSP,u=min((t-T_INSP)/L,0.99999); p+=W0*L*4*(1-pow(1-u,0.25)); } return p; }
D body_scale(D t){ D a=2.75; if(t>T_INSP){ D u=min((t-T_INSP)/(T_MERGE-T_INSP),1.0); a*=pow(1-u,0.5); } return a; }
static D body_rate(D t){ if(t<=T_INSP) return W0; D u=min((t-T_INSP)/(T_MERGE-T_INSP),0.9995); return W0*pow(1-u,-0.75); }
// beat positions (relative to T_TWO) at which the number of lines doubles
const D DOUBLE_T[27]={0,1,2,2.5,3,3.5,4,4.25,4.5,4.75,5,5.25,5.5,5.75,6,6.25,6.5,6.75,7,7.25,7.5,7.75,8,8.25,8.5,8.75,9};
static ispc::Cam cam1(D t){
  if(t<T_TWO){ // approach the pixel, whip back, drift round the string
    D dist=t<T_ONE? 40*pow(0.16/40,ei(2.2,T_ONE,t,1.25)) : mix(1.7,kf(t,{{6,4.9},{7.4,4.4},{9.4,2.9},{10.7,3.3},{12,5.0}}),eo(T_ONE,T_ONE+0.8,t,4));
    D yaw=kf(t,{{6.4,0},{8.2,0.62},{9.9,-0.85},{11.2,-0.12},{12,0}}), el=kf(t,{{6,0},{7.6,0.10},{9.7,0.36},{12,0.38}});
    V p(sin(yaw)*cos(el)*dist,sin(el)*dist,cos(yaw)*cos(el)*dist); return look(p,V(0,0,0),40,kf(t,{{6,0},{9,0.14},{10.6,-0.12},{12,0}}),dist,ss(7,8.6,t)*26); }
  if(t<T_THREE){ D u=t-T_TWO; // front view of "two", sink to the surface, fly, then soar
    D el=kf(u,{{0,0.38},{1.4,0.34},{3.0,0.15},{4.6,0.085},{6.3,0.30},{8,0.60}}), dist=kf(u,{{0,5.0},{2,5.4},{4.6,5.6},{6.3,8.6},{8,8.2}}), yaw=kf(u,{{0,0},{2.4,0.0},{4.6,0.16},{8,0.55}});
    V tg(0,kf(u,{{0,0},{3.2,0.45},{4.8,0.5},{8,0}}),kf(u,{{0,0},{3.4,-1.5},{8,0}})); V p=V(sin(yaw)*cos(el)*dist,sin(el)*dist,cos(yaw)*cos(el)*dist); return look(p,tg,mix(40,52,ss(2.5,4.5,u)*(1-ss(6,8,u))),kf(u,{{2.4,0},{4.4,0.09},{5.8,-0.08},{8,-0.05}}),len(p-tg),mix(20,34,ss(2,5,u))); }
  D u=t-T_THREE; D el=kf(u,{{0,0.60},{2,0.26},{4,0.38},{6.3,1.48},{8,1.30},{10,0.98}}), dist=kf(u,{{0,8.2},{2,6.1},{4,6.3},{6.3,9.0},{8.3,7.4},{9.95,3.2}}), yaw=u<6.3?kf(u,{{0,0.55},{2.7,1.9},{6.3,6.12}}):kf(u,{{6.3,6.12},{8,6.26},{10,6.66}});
  V p(sin(yaw)*cos(el)*dist,sin(el)*dist,cos(yaw)*cos(el)*dist); D q=ei(8.0,10,u,3)*0.03; p=p+V(sin(u*71)*q,sin(u*83+1)*q,sin(u*97+2)*q); return look(p,V(0,0.1*ss(0,1.6,u),0),40,kf(u,{{0,-0.05},{3,0.10},{6.3,0},{10,-0.25}}),dist,mix(34,24,ss(0,1.6,u))); } /* starts exactly where the sea's camera stopped */

// "inside it, everything": the pixel turns out to be a screen running this film; we fall into it, into the core of its galaxy, until its own pixels appear, and into one of those
static D psize(D t){ return pow(10,kf(t,{{2.2,0.176},{3.0,0.60},{3.7,1.32},{4.2,1.86},{4.7,2.30},{5.1,2.62},{5.42,3.02},{5.66,3.62},{5.85,4.55},{6.0,5.65}})); } // its edge, px at 1080p
static D preel(D t){ return t<5.15? 8+149*(floor((t-3.7)*20+1e-6)/20)/1.45 : 42.6+(t-5.15)*5.0; } // which second of the film is on that screen (mix.py uses the same function)
static void pixel(D t,Frame&f,ispc::Grade&g){ g.bloom=0.10f; if(t<0.5)return; const int TS=216; static const uint8_t*TH=0; static int TN=-1; if(TN<0){ TN=0; if(!access((g_dir+"thumbs.bin").c_str(),R_OK)){ size_t sz; TH=(const uint8_t*)mapfile(g_dir+"thumbs.bin",&sz); TN=sz/(TS*TS*3); } }
  const D S=f.H/1080.0,sh=0.9/FPS,s0=psize(t); const D on=TN>100?ss(16,44,s0):0, br=1.6+0.6*exp(-(t-0.5)*3)+3.0*ss(5.7,5.95,t);
  static vector<float> L[4]; static int have=-1; const int id=TN>0?max(0,min(TN-1,(int)(preel(t)*15))):0; if(on>0&&have!=id){ have=id; const uint8_t*I=TH+(size_t)id*TS*TS*3; L[0].resize(TS*TS*3); for(int i=0;i<TS*TS*3;i++){ D z=I[i]/255.0; L[0][i]=(0.30*z*z+0.95*z*z*z)*2.1+0.02; }
    for(int l=1;l<4;l++){ int n=TS>>l; L[l].resize(n*n*3); for(int y=0;y<n;y++)for(int x=0;x<n;x++)for(int c=0;c<3;c++){ const float*q=&L[l-1][(2*y*2*n+2*x)*3+c]; L[l][(y*n+x)*3+c]=.25f*(q[0]+q[3]+q[6*n]+q[6*n+3]); } } }
  const int ns=t>5.0?28:6; const D W=f.W,H=f.H; vector<D> sz(ns); for(int j=0;j<ns;j++) sz[j]=max(psize(t+((j+.5)/ns-.5)*sh),1.5)*S; const D mx=*std::max_element(sz.begin(),sz.end()); const int y0=max(0,(int)(H*.5-mx*.51-1)),y1=min(f.H,(int)(H*.5+mx*.51+2)),x0=max(0,(int)(W*.5-mx*.51-1)),x1=min(f.W,(int)(W*.5+mx*.51+2)); const D wc=ss(5.52,5.80,t), lift=1+0.9*ss(5.1,5.4,t)+1.6*ss(5.5,5.85,t), dimn=1-0.82*ss(5.66,5.90,t);
  par(y1-y0,[&](int j0){ int y=y0+j0; for(int x=x0;x<x1;x++){ D C[3]={0,0,0}; for(int j=0;j<ns;j++){ const D s=sz[j],cp=s/TS; const D ex=(x+.5-W*.5),ey=(y+.5-H*.5); D off=0.5*cp; // the centre of cell 108,108 stays in the middle of the frame
        D ax=min(ex+.5,s*.5-off)-max(ex-.5,-s*.5-off),ay=min(ey+.5,s*.5-off)-max(ey-.5,-s*.5-off); if(ax<=0||ay<=0)continue; D cov=min(ax,1.0)*min(ay,1.0); if(on<=0){ for(int c=0;c<3;c++)C[c]+=cov*br; continue; }
        int l=cp<0.30?3:(cp<0.60?2:(cp<1.2?1:0)); const int n=TS>>l; const D cl_=s/n; D c3[3]={0,0,0}; const int tp=cl_<2.2?2:1; for(int q=0;q<tp*tp;q++){ D U=(ex+((q%tp)+.5)/tp-.5+off)/s*n+n*.5,V_=(ey+((q/tp)+.5)/tp-.5+off)/s*n+n*.5; int iu=max(0,min(n-1,(int)floor(U))),iv=max(0,min(n-1,(int)floor(V_))); const float*T=&L[l][(iv*n+iu)*3]; D w=1; if(l==0&&cp>2.0){ D g_=0.17*ss(2.0,7.0,cp),d=max(fabs(U-iu-.5),fabs(V_-iv-.5)); w=cl(((.5-.5*g_)-d)*cp+.5)/((1-g_)*(1-g_)); w=mix(w,min(w,1.0),wc); }
          D k=(l==0&&iu==108&&iv==108)?wc:0; for(int c=0;c<3;c++) c3[c]+=w*mix((D)T[c]*dimn,(br*1.9+1.5)/lift,k); }
        for(int c=0;c<3;c++) C[c]+=cov*mix(br,c3[c]*lift/(tp*tp),on); }
      for(int c=0;c<3;c++) f.p(c)[(size_t)y*f.W+x]+=C[c]/ns; } }); g.vignette=0.5f*(1-ss(5.3,5.6,t)); g.bloom=0.10f+0.09f*ss(5,5.6,t); g.sat=1+0.30*ss(5,5.3,t); g.contrast=1+0.14*ss(5,5.3,t); }

void act1(D t,Frame&f,ispc::Grade&g){
  D S=f.H/1080.0; D px2=S*S; ispc::Cam cam=cam1(t); ispc::View v=view(cam,f); g.bars=0.128f; g.bloom=0.12f; g.streak=0.0f; g.vignette=0.5f;
  const float white[3]={0.93f,0.94f,0.96f}, dim[3]={0.50f,0.53f,0.58f};
  SP.begin(f.W,f.H);
  if(t<T_ONE) pixel(t,f,g);
  if(t>=T_ONE&&t<T_ONE+0.52){ // the white pixel that filled the screen falls shut into a line: the character for "one"
    const D u=t-T_ONE,sh=0.9/FPS; auto hh=[&](D u){ return 1.0*S+560*S*pow(1-cl(u/0.46),2.8); }; const D a=hh(u-sh*.5),b=hh(u+sh*.5),I=mix(9.5,5.0,ss(0.0,0.3,u))*(1-ss(0.34,0.50,u)),cy=f.H*.5; const D x0=f.W*.5*(1-ss(0.10,0.24,u)*0.0); (void)x0;
    par(f.H,[&](int y){ D d=fabs(y+.5-cy),c=cl((max(a,b)-d+.5)/(fabs(a-b)+1)); if(c<=0)return; D v=d/max(1.0,max(a,b)); D k=I*c*(0.72+0.28*v*v); for(int q=0;q<3;q++){ float*o=f.p(q)+(size_t)y*f.W; for(int x=0;x<f.W;x++)o[x]+=k; } }); }
  if(t>=T_ONE&&t<T_TWO){ ispc::StringP p; memset(&p,0,sizeof p); D u=t-T_ONE; p.t=u; p.L=3.2; p.thick=mix(0.010,0.0016,eo(0,0.35,u,4)); p.spinrate=1.1; p.strobe=0.45*ss(0.5,1.2,u); p.col[0]=p.col[1]=p.col[2]=1; p.endglow=2.0; 
    struct{D t;int m;D a;D d;} md[]={{0.5,1,0.66,0.8},{1.0,2,0.58,0.75},{1.5,3,0.50,0.75},{2.0,4,0.44,0.8},{2.5,5,0.40,0.8},{3.0,6,0.37,0.8},{3.5,7,0.34,0.8},{4.0,8,0.32,0.8},{4.5,9,0.30,0.8}}; D tot=0;
    for(auto&q:md){ D e=u<q.t?0:(1-exp(-(u-q.t)*14))*exp(-max(0.0,u-q.t-0.35)/q.d); e*=1-ss(5.2,5.9,u); p.amp[q.m]=q.a*e; tot+=p.amp[q.m]; }
    p.hue=ss(0.55,1.6,u)*(1-ss(5.15,5.7,u)); { D k=(u-0.5)/0.5,a=(k-floor(k))*0.5; if(u>0.5&&u<5.2){ p.pulse=6.4*a; p.pulsea=9*exp(-a*3.4); } }
    uint64_t N=(uint64_t)(30e6*g_q*px2)+400000; D bright=1.7*(1+24.0*sat(tot*1.2)*(1-0.35*ss(5.1,5.8,u))+7*ss(0.12,0.40,u)*(1-ss(0.50,0.62,u)))*(1+4*exp(-u*5)); p.weight=bright*1900*S*1.3/N; if(S<1)p.weight*=1; SP.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_string(a,n,p,v,o); }); g.streak=(0.10f+0.45f*exp(-u*2.6))*ss(0.24,0.48,u); g.vignette=0.5f*ss(0.12,0.5,u); }
  if(t>=T_TWO&&t<T_MERGE+0.02){ D u=(t-T_TWO)/BEAT; int k=0; while(k<27&&u>=DOUBLE_T[k])k++; D since=(u-DOUBLE_T[max(k-1,0)])*BEAT; D dur=k<=3?0.42:(k<=6?0.24:0.12); D split=eo(0,dur,since,3.2);
    ispc::SheetP p; memset(&p,0,sizeof p); int kk=min(k,14); p.k=kk; p.split=k>14?1:split; D s0=0.95; p.spacing0=kk<=6?s0:s0*64/pow(2,kk); D prev=kk-1<=6?s0:s0*64/pow(2,kk-1); p.spread=kk==1?0:prev; p.t=t-T_TWO; 
    p.X=mix(3.2,70,ei(1.0,2.8,t-T_TWO,2)); p.logsample=k>=5; p.dcam=cam.pos[2]; p.rowspan=130; D asp=(D)f.W/f.H; p.tanh_=asp/cam.focal*1.35; p.camx=cam.pos[0]*0.6;
    p.amp=0.34*ss(1.8,4.0,t-T_TWO)*(1-ss(6.5,8.5,t-T_TWO)); p.wavek=2.6; p.wavespd=3.6; p.front=max(0.0,(t-T_TWO-1.6))*13; p.swell=0.34*ss(2.6,4.4,t-T_TWO)*(1-0.9*ss(6.6,9,t-T_TWO)); { D uu=t-T_TWO; auto I=[](D x,D a,D b){ D q=cl((x-a)/(b-a)); return x<a?0.0:(q*q*q-q*q*q*q*0.5)*(b-a)+(x>b?x-b:0.0); }; p.scroll=12.0*(I(uu,2.6,4.2)-I(uu,5.6,8.2)); } p.crest=2.2; { D uu=t-T_TWO; p.irid=0.92*ss(2.4,3.9,uu)*(1-ss(6.7,8.3,uu)); p.sky=mix(kf(uu,{{4.0,24.0},{4.5,14.0},{5.1,6.6},{5.8,4.4},{6.0,4.3}}),kf(uu,{{4.45,0.0},{4.62,0.9},{5.1,3.1},{6.0,4.3},{7.2,6.2},{8.5,7.5}}),ss(5.2,5.98,uu)); p.skyw=1.0*ss(4.02,4.75,uu)*(1-ss(6.6,7.6,uu)); } // a second sea comes down out of the dark
    p.colA[0]=0.10;p.colA[1]=0.17;p.colA[2]=0.34; p.colB[0]=1.0;p.colB[1]=1.0;p.colB[2]=1.05; 
    D flat=1-ss(1.4,3.4,t-T_TWO); for(int i=0;i<3;i++)p.colA[i]=mix(p.colA[i],1.0,flat);
    D kn=k; uint64_t N=(uint64_t)(min(8e6*pow(1.35,kn),64e6)*g_q*px2)+300000; 
    if(t>=T_THREE-1.5){ D w=ss(T_THREE-1.5,T_THREE+2,t); p.grid=0.85*w; p.well=0.42*ss(T_THREE,T_THREE+2.5,t); p.rip=0.05*ss(T_THREE+1,T_THREE+4,t)+0.34*ei(B(13),T_MERGE,t,3); D ph=body_phase(max(t,T_THREE)),sc=body_scale(t); p.orb=OR.xz.data();p.orbN=OR.N; p.phase=ph;p.rate=body_rate(max(t,T_THREE));p.scale=sc;p.ret=0.35; p.lightk=1.15*ss(T_THREE+0.2,T_THREE+2,t)*(1+3*ei(B(13.5),T_MERGE,t,3));
      for(int b=0;b<3;b++){ D q=ph/TAU_+b/3.0;q-=floor(q);q*=OR.N;int i=(int)q;D ff=q-i; p.bx[b]=mix(OR.xz[2*i],OR.xz[2*i+2],ff)*sc; p.bz[b]=mix(OR.xz[2*i+1],OR.xz[2*i+3],ff)*sc; p.by[b]=0.34; p.bi[b]=1; }
      D dk=mix(1,0.42,w); for(int i=0;i<3;i++){p.colA[i]*=dk*0.6;p.colB[i]*=dk;} p.crest=mix(2.2,1.0,w); }
    D R=k<=4?1.9*1900*S*1.3*pow(2,k-1): 0; if(k<=4) p.weight=R/N*(1+1.5*exp(-since*7)); else { D dens=kf(k,{{5,16},{8,26},{11,38},{14,44},{27,50}}); p.weight=mix(0.34,0.20,lin(8,20,k))*mix(0.55,1,lin(5,12,k))*1.625*(D)f.W*f.H/N*(1+0.7*exp(-since*8)); p.glow=7.5*ss(9,20,k)*mix(1,0.25,ss(T_THREE-1.5,T_THREE+2,t)); (void)dens; }
    if(k>=5&&t<T_TWO+2.1){ /* few lines are lit evenly, many are lit by the area they cover: one law hands over to the other */ const D b=ss(T_TWO+1.5,T_TWO+2.1,t); ispc::SheetP q=p; q.logsample=0; const D X0=mix(3.2,70,ei(1.0,2.8,1.5,2)); const uint64_t NA=(uint64_t)(24e6*g_q*px2)+300000; q.weight=1.9*1900*S*1.3*pow(2,k-1)/NA*(1+1.5*exp(-since*7))*(1-b)*p.X/X0; SP.run(NA,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_sheet(a,n,q,v,o); }); p.weight*=b; }
    if(p.weight>0) SP.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_sheet(a,n,p,v,o); });
    g.streak=0.05; 
    if(t>T_THREE-0.4){ ispc::TrailP q; memset(&q,0,sizeof q); D born=t-T_THREE; q.t=t; q.age=0.62; q.width=0.034; q.phase=body_phase(t); q.rate=body_rate(t); q.scale=body_scale(t); q.orb=OR.xz.data(); q.orbN=OR.N; q.y=0.34*eo(T_THREE-0.4,T_THREE+0.8,t,3); q.smoke=0.12; q.core=0.30; q.born=max(born,0.0)+0.02; q.headw=0.030*(1+1.2*ei(B(13.5),T_MERGE,t,3)); q.merge=ei(B(14.2),T_MERGE,t,3); for(int i=0;i<3;i++)q.inten[i]=ss(T_THREE-0.4+i*0.33,T_THREE+0.1+i*0.33,t);
      D sp=max(body_rate(t)/W0,1.0); q.age=0.62/pow(sp,0.75); uint64_t M=(uint64_t)(26e6*g_q*px2)+300000; q.weight=330000*px2/M*(1+3*ei(B(13.5),T_MERGE,t,3)); if(q.phase<0)q.phase=0; SP.run(M,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_trail(a,n,q,v,o); }); g.streak=0.035+0.10*ei(B(13.5),T_MERGE,t,3); } }
  SP.end(f,1.0f);
  if(t>T_MERGE-0.60&&t<T_MERGE+0.02){ /* the three become one light: it swells out of the place where they meet until there is nothing else */ const D e=min(1.0,(t-(T_MERGE-0.60))/0.60),RX=(0.62+3.4*pow(e,2.6)),RY=(0.20+3.2*pow(e,2.2)),A=70*pow(e,3.6); const size_t N=(size_t)f.W*f.H; par(f.H,[&](int y){ for(int x=0;x<f.W;x++){ D X=(x+.5-f.W*.5)*2/f.H/RX,Y=(y+.5-f.H*.5)*2/f.H/RY; D w=exp(-(X*X+Y*Y)*1.6); size_t i=(size_t)y*f.W+x; f.c[i]+=A*w*(0.62+0.38*w); f.c[N+i]+=A*w*(0.74+0.26*w); f.c[2*N+i]+=A*w; } }); g.bloom=0.12+0.2*ei(T_MERGE-0.5,T_MERGE,t,2); }
  // captions ------------------------------------------------------------
  D cy=760; TX.draw(f,"px1",960,cy,1,white,t,0.9,2.7,0.06,0.5,0.3,0.05); TX.draw(f,"px1e",960,cy+48,1,dim,t,1.1,2.7,0.015,0.6,0.3,0.05); TX.draw(f,"px2",960,cy,1,white,t,2.95,4.50,0.06,0.5,0.30,0.05); TX.draw(f,"px2e",960,cy+48,1,dim,t,3.10,4.50,0.015,0.5,0.30,0.05);
  auto cap=[&](const char*k,D in,D out){ TX.draw(f,k,960,994,0.9,white,t,in,out,0.12,0.8,0.7,0.05); TX.draw(f,string(k)+"e",960,1043,0.9,dim,t,in+0.35,out,0.02,0.8,0.7,0.05); };
  cap("d1",T_ONE+0.4,T_ONE+4.2); cap("d2",T_TWO+0.1,T_TWO+2.0); cap("d3",T_THREE+0.3,T_THREE+4.0);
  if(t>=T_TWO&&t<T_THREE+0.8){ D u=(t-T_TWO)/BEAT; int k=0; while(k<27&&u>=DOUBLE_T[k])k++; uint64_t n=1ull<<k; char b[64],c[64]; snprintf(b,64,"%llu",(unsigned long long)n); int l=strlen(b),o=0; for(int i=0;i<l;i++){ if(i&&(l-i)%3==0)c[o++]=','; c[o++]=b[i]; } c[o]=0; D a=ss(T_TWO+2.6,T_TWO+2.9,t)*(1-ss(T_THREE,T_THREE+0.7,t)); D big=k==27?1:0.8; float cc[3]={(float)(big*.95),(float)(big*.96),(float)(big*.98)}; TX.num(f,"monoL",c,960,957,0.86,cc,a,0.5); char e[32]; snprintf(e,32,"2^%d",k); TX.num(f,"mono",e,960,1032,0.72,dim,a,0.5); }
}
