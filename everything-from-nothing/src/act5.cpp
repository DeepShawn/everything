// act5.cpp -- the black hole, the fall, and the universe shrinking back into one pixel.
#include "film.h"
#include "hole_ispc.h"
#include "cosmos_ispc.h"
#include "tide_ispc.h"
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
const void* mapfile(const string&fn,size_t*sz){ int fd=open(fn.c_str(),O_RDONLY); if(fd<0){fprintf(stderr,"missing %s (run film --bake)\n",fn.c_str());exit(1);} struct stat st; fstat(fd,&st); void*p=mmap(0,st.st_size,PROT_READ,MAP_SHARED,fd,0); close(fd); if(sz)*sz=st.st_size; return p; }
static const int SW=6144,SH=3072;
int bake_sky(const string&dir){ size_t sz; auto*G=(const ispc::Star*)mapfile(dir+"galaxy.bin",&sz); uint64_t N=sz/16; Splatter S; S.begin(SW,SH); float cam[3]={0.60f,0.055f,0.22f}; S.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_galsky(a,n,G,cam,SW,SH,1.0f,0.62f,o); }); Frame f(SW,SH); S.end(f,1.0f);
  // light blur (variance reduction), then normalise
  int Np=SW*SH; vector<float> o(3*(size_t)Np); D fx=SW/TAU_; D k=0.050*fx*fx/N; par(SH,[&](int y){ for(int x=0;x<SW;x++)for(int c=0;c<3;c++){ D s=0,w=0; for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){ int yy=min(max(y+j,0),SH-1),xx=(x+i+SW)%SW; D q=(i?1:2)*(j?1:2); s+=q*f.c[c*(size_t)Np+yy*SW+xx];w+=q; } o[3*((size_t)y*SW+x)+c]=min(s/w*k,40.0); } });
  FILE*q=fopen((dir+"sky.bin").c_str(),"wb"); fwrite(o.data(),4,o.size(),q); fclose(q); D m=0; for(size_t i=0;i<o.size();i+=1001)m+=o[i]; fprintf(stderr,"[sky] %dx%d panorama from %llu stars, mean %.4f\n",SW,SH,(unsigned long long)N,m/(o.size()/1001)); return 0; }
static ispc::Cam basis(V p,V f,V r,D fov,D roll){ V u=cross(r,f); D c=cos(roll),s=sin(roll); V r2=r*c+u*s,u2=u*c-r*s; ispc::Cam k; k.pos[0]=p.x;k.pos[1]=p.y;k.pos[2]=p.z;k.r[0]=r2.x;k.r[1]=r2.y;k.r[2]=r2.z;k.u[0]=u2.x;k.u[1]=u2.y;k.u[2]=u2.z;k.f[0]=f.x;k.f[1]=f.y;k.f[2]=f.z;k.focal=1/tan(fov*TAU_/720);k.focus=1;k.aperture=0;k.pad=0; return k; }
static V rotv(V v,V k,D a){ D c=cos(a),s=sin(a); return v*c+cross(k,v)*s+k*(dot(k,v)*(1-c)); }
static V hpos(D t,D&az){ D r=exp(kf(t,{{128,log(24)},{133,log(19)},{137.5,log(14)},{139.5,log(12.6)},{141.2,log(19.5)},{142.6,log(21)},{144.6,log(12.5)},{147,log(8.0)},{149.0,log(4.2)},{150.4,log(1.75)},{151.4,log(1.30)}})), el=kf(t,{{128,0.075},{132,0.12},{136.5,0.44},{139.5,0.23},{141.2,0.115},{142.8,0.105},{144.6,0.34},{146.6,1.25},{148.4,1.5707963}}); az=kf(t,{{128,0.0},{133,0.5},{138,1.5},{142,2.9},{145,3.9},{149,4.6},{156,5.4}}); return V(cos(az)*cos(el)*r,sin(el)*r,sin(az)*cos(el)*r); }
// ---- the star: comes in from the right, passes behind the hole (the lens smears it over the top), is torn apart at the pericentre on the downbeat of 136 s
struct Geo{V x,v;}; static Geo geod(V x,V v,D T){ V h=cross(x,v); D L2=dot(h,h); int n=max(1,(int)ceil(fabs(T)/0.004)); D dt=T/n; auto A=[&](V q){ D r2=dot(q,q),r=sqrt(r2); return q*(-(0.5/(r2*r)+1.5*L2/(r2*r2*r))); }; V a=A(x); for(int i=0;i<n;i++){ v=v+a*(dt/2); x=x+v*dt; a=A(x); v=v+a*(dt/2); } return {x,v}; }
static const D T_PERI=136.0,T_FREE=134.55,KT=15.0,STAR_R=0.55; static const uint64_t STAR_N=1u<<23;
static Geo star(D t){ static bool init=false; static V P,Q; static D rp; static const D L=2.07; if(!init){ init=true; D u=(1-sqrt(1-4/(L*L)))/2; rp=1/u; Geo b=geod(V(rp,0,0),V(0,0,L/rp),KT*(134.95-T_PERI)); D ph=0; { V x(rp,0,0),v(0,0,L/rp); D pa=0; int n=200; for(int i=0;i<n;i++){ Geo q=geod(x,v,KT*(134.95-T_PERI)/n); D a=atan2(q.x.z,q.x.x); D d=a-pa; while(d>TAU_/2)d-=TAU_; while(d<-TAU_/2)d+=TAU_; ph+=d; pa=a; x=q.x; v=q.v; } } D beta=0.34,kappa=0.62; D b0=-ph;
    D az; V c=norm(hpos(134.95,az)); V r(sin(az),0,-cos(az)); V up=cross(r,c*-1.0); V d1=norm(c*(-cos(beta))+up*sin(beta)); V tt=r*(-cos(kappa))+up*(-sin(kappa)); tt=norm(tt-d1*dot(tt,d1)); P=d1*cos(b0)+tt*sin(b0); Q=d1*(-sin(b0))+tt*cos(b0); }
  return geod(P*rp,Q*(L/rp),KT*(t-T_PERI)); }
static void tide(D t,Frame&f,const ispc::Cam&cam,D rc,const vector<float>&occ){ if(t<130.4||t>147.5) return; static vector<float> T; ispc::TideP p; memset(&p,0,sizeof p); p.cam=cam; p.W=f.W;p.H=f.H;p.frame=g_frame; p.K=2048;p.J=420;p.dPhi=1.47*TAU_/p.J; p.rcam=rc; D sc=2.5980762/rc*sqrt(1-1/rc); p.psic=asin(min(1.0,sc)); T.resize((size_t)p.K*p.J); ispc::lens_table(p.rcam,p.psic,p.K,p.J,p.dPhi,T.data()); p.lens=T.data(); p.occ=occ.data();
  bool whole=t<T_FREE; Geo s=star(whole?t:T_FREE); p.X0[0]=s.x.x;p.X0[1]=s.x.y;p.X0[2]=s.x.z;p.V0[0]=s.v.x;p.V0[1]=s.v.y;p.V0[2]=s.v.z; p.tau=whole?0:KT*(t-T_FREE); p.taufree=0; p.shutter=KT*0.9/FPS; p.R=STAR_R; p.spin=0; uint64_t N=max<uint64_t>(1<<16,(uint64_t)(STAR_N*min(1.0,g_q))); p.weight=19.0*3.14159*STAR_R*STAR_R/N*ss(130.4,131.4,t); p.ember=0; p.corona=0.9; p.heat=kf(t,{{134,11500},{136,15000},{137.6,9500},{139.2,5200},{142,3600},{147,2400}}); p.hot=ss(134.6,136,t); p.cool=kf(t,{{134.5,1},{135.6,1.05},{136.6,0.95},{138,0.95},{139.5,1.05},{142,0.60},{145,0.22},{147,0.0}}); p.dop=0.8; p.soft=0.8; p.rout=12.5; p.knots=0.35+0.65*ss(134.2,135.6,t); p.cam.aperture=16; p.focus=rc; p.maxw=9e5;
  SP.begin(f.W,f.H); SP.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_tide(a,n,p,o); },2048); SP.end_smooth(f,22.0f); }
void act5(D t,Frame&f,ispc::Grade&g){
  static const float*sky=0; if(!sky) sky=(const float*)mapfile(g_dir+"sky.bin",0);
  ispc::HoleP p; memset(&p,0,sizeof p); p.W=f.W;p.H=f.H;p.frame=g_frame; p.t=t-100; p.sky=sky;p.sw=SW;p.sh=SH; p.rout=12.5; p.disc=1; p.doppler=0.72; p.turb=1.0; p.dens=1.0; p.heat=6100; p.gain=8.5; p.skygain=9.0; p.stars=0.8; p.shutter=0.9/FPS; p.spp=max(1,(int)lrint(4*g_q*(1+3*ss(147.6,148.6,t)))); /* the disc is behind us, only stars rush past: they need more rays, and they are cheap */ p.fine=0.5;
  D az; V pos=hpos(t,az); D a2; V v=(hpos(t+0.004,a2)-hpos(t-0.004,a2))*125.0; p.vel[0]=v.x;p.vel[1]=v.y;p.vel[2]=v.z;
  V r(sin(az),0,-cos(az)); V fw=norm(pos*-1.0); D skim=sss(139.4,141.6,t)*(1-sss(142.8,145.4,t)); fw=rotv(fw,V(0,1,0),0.13*skim); r=rotv(r,V(0,1,0),0.13*skim); r=norm(r-fw*dot(r,fw)); fw=rotv(fw,r,0.215*skim); /* leave the sky above the hole to the jet */
  D flip=sss(150.2,152.0,t); fw=rotv(fw,r,flip*3.14159265358979); D roll=kf(t,{{128,-0.10},{134,0.10},{138,0.26},{140.6,0.07},{142.8,-0.10},{146,0.25},{150,0.9},{153,1.25},{156,1.5}}); D fov=kf(t,{{128,30},{133,36},{138,44},{141.4,54},{143.4,58},{147,52},{150,64},{152,78},{156,70}});
  D hit=pulse(t,136,0.05,1.5),ign=pulse(t,140,0.04,1.3); { D pre=ss(139.2,140.0,t); ign=ss(139.75,140.02,t)*exp(-max(0.0,t-140.02)/1.3); p.gain*=(1-0.42*ss(132.6,135.2,t)*(1-ss(143,146,t)))*(1+0.30*hit+0.22*ign+0.08*pre*(t<140)); } p.heat+=1200*hit+1000*ign; D sh=0.010*pulse(t,136,0.02,0.35)+0.013*pulse(t,140,0.02,0.40); fw=norm(fw+r*(sh*sin(t*83))+V(0,1,0)*(sh*cos(t*97)));
  for(int k=0;k<3;k++){ D t0=k==0?136.0:k==1?140.0:142.0,a=k==0?9.0:k==1?7.0:4.5; if(t>t0){ p.wave[k]=2.7+3.4*(t-t0); p.wavea[k]=a*exp(-(t-t0)/1.35)*ss(0,0.05,t-t0); } }
  { D e=max(0.0,t-139.86),q=max(0.0,t-143.9); p.jet=5.2*ss(139.86,140.10,t)*(1+0.55*ign)*(q<3); p.jetfront=1.1+9*e+30*e*e; p.jethead=exp(-e*1.5); p.jettail=q>0?0.2+4*q+15*q*q:0; p.jett=t-140; p.jetw=0.085; } /* lit from below, it climbs; when the fuel is gone its foot lets go and climbs after it */ static vector<float> occ; bool td=t>130.3&&t<147.6; if(td){ occ.assign(2*(size_t)f.W*f.H,1.0f); p.occ=occ.data(); }
  p.cam=basis(pos,fw,r,fov,roll); g.bloom=0.17+0.07*hit+0.06*ign; g.streak=0.035*(1-ss(129.6,131.2,t)); /* a disc of white fire would smear into a bar: no anamorphic streak from here on */ g.vignette=0.35; g.ca=0.0016; g.contrast=1.30; g.sat=1.12; g_streakThr=2.5; g_streakCap=14; g.bars=0;
  if(t>151.4){ p.hover=1; D e=kf(t,{{151.4,log(0.30)},{153,log(0.022)},{154.6,log(3.5e-5)},{155.7,log(2.5e-8)},{156,log(2e-9)}}); p.eps=exp(e); }
  int x0=0,x1=f.W,y0=0,y1=f.H; if(p.hover&&p.eps<0.01){ D sa=2.7*sqrt(p.eps); D rad=sa*p.cam.focal*f.H*0.5+3; x0=max(0.0,f.W/2-rad);x1=min((D)f.W,f.W/2+rad+1);y0=max(0.0,f.H/2-rad);y1=min((D)f.H,f.H/2+rad+1); D area=(x1-x0)*(y1-y0)/(D)(f.W*f.H); p.spp=min(48.0,p.spp/max(area,1e-6)); if(p.spp<4)p.spp=4; }
  tiles(x1-x0,y1-y0,32,16,[&](int a,int b,int c,int d){ ispc::hole_tile(p,x0+a,y0+b,x0+c,y0+d,f.c.data()); });
  if(td) tide(t,f,p.cam,len(pos),occ);
  note(f,"n_hol",t,130.0,133.9); note(f,"n_tid",t,136.8,140.6); note(f,"n_fal",t,151.6,155.0);
}
