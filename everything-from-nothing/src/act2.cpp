// act2.cpp -- 0:30-0:48. "Three begets all things": the characters explode, cool into a cosmic web, a halo becomes a galaxy.
#include "film.h"
#include "cosmos_ispc.h"
#include "nova_ispc.h"
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
static const void* mapf(const string&fn,size_t*sz=0){ int fd=open(fn.c_str(),O_RDONLY); if(fd<0){fprintf(stderr,"missing %s (run --bake)\n",fn.c_str());exit(1);} struct stat st; fstat(fd,&st); void*p=mmap(0,st.st_size,PROT_READ,MAP_SHARED,fd,0); close(fd); if(sz)*sz=st.st_size; return p; }
int bake_galaxy(const char*fn,int lg){ uint64_t N=1ull<<lg; auto t0=std::chrono::steady_clock::now(); int fd=open(fn,O_RDWR|O_CREAT|O_TRUNC,0644); if(ftruncate(fd,N*16))return 1; auto*p=(ispc::Star*)mmap(0,N*16,PROT_READ|PROT_WRITE,MAP_SHARED,fd,0); ispc::GalB b; b.arms=2;b.pitch=3.1f;b.bar=0; const int C=4096; 
  #pragma omp parallel for schedule(dynamic,16)
  for(int64_t j=0;j<(int64_t)(N/C);j++) ispc::bake_gal(j*(uint64_t)C,C,p+j*C,b);
  munmap(p,N*16); close(fd); fprintf(stderr,"[galaxy] 2^%d stars baked in %.1fs\n",lg,std::chrono::duration<D>(std::chrono::steady_clock::now()-t0).count()); return 0; }
struct Cosmo { int n=0,ns=0; const int16_t*X[16],*Y[16],*Z[16]; const uint8_t*L[16]; float halo[3]; float a[16]; void load(){ if(n)return; const char*p=(const char*)mapf(g_dir+"cosmo.bin"); const int*h=(const int*)p; n=h[0]; ns=h[2]; size_t P=(size_t)n*n*n; const char*q=p+16; for(int i=0;i<ns;i++){ X[i]=(const int16_t*)q;q+=2*P;Y[i]=(const int16_t*)q;q+=2*P;Z[i]=(const int16_t*)q;q+=2*P;L[i]=(const uint8_t*)q;q+=P; } memcpy(halo,q,12); memcpy(a,q+16,4*ns); } } CO;
static const ispc::Star*GAL=0; static uint64_t GN=0;
static vector<float> TXT; static void txt_init(){ if(TXT.size())return; const int M=1<<20; TXT.resize(2*M); Str&s=TX.m["d4"]; D sc=4.7/s.w; int k=0; uint32_t r=1; vector<std::pair<int,int>> hit; for(auto&g:s.g)for(int y=0;y<g.h;y++)for(int x=0;x<g.w;x++)if(g.d[y*g.w+x]>100)hit.push_back({g.x+x,g.y+y}); while(k<M){ auto&h=hit[(size_t)(hsh(r++)*hit.size())]; TXT[2*k]=(h.first+hsh(r++)-s.w*.5)*sc; TXT[2*k+1]=-(h.second+hsh(r++)-s.h*.5)*sc; k++; } }
// one continuous path, in galaxy units, that starts 75 galaxy radii out in the web and ends inside a spiral arm
static const D WEBK=(getenv("WEBK")?atof(getenv("WEBK")):6.0);
static V gpos(D t){ D d=exp(kf(t,{{32,log(82)},{35,log(68)},{39,log(40)},{41,log(19)},{42.8,log(6.0)},{44.4,log(2.45)},{46.2,log(1.50)},{48,log(0.95)},{49.6,log(0.62)},{52,log(0.33)}})); D el=kf(t,{{32,0.20},{36,-0.35},{39.5,0.55},{42.8,1.02},{44.8,0.74},{47.2,0.36},{49.2,0.15},{51,0.035},{52,0.012}}), az=kf(t,{{32,-2.4},{39,-0.5},{43.2,0.9},{46.2,1.9},{49,2.7},{52,3.05}}); return V(cos(az)*cos(el)*d,sin(el)*d,sin(az)*cos(el)*d); }
static V gtgt(D t){ D k=sss(45.8,49.8,t); V a(0,0,0); V b=V(cos(4.35)*0.62,0.004,sin(4.35)*0.62); return mix(a,b,k); }
void act2(D t,Frame&f,ispc::Grade&g){
  D S=f.H/1080.0,px2=S*S; D u=t-T_BANG; g.bars=0.128f*(u<0?1:1-eo(0,0.45,u,4)); g.vignette=0.30f; g.bloom=0.13f; g.ca=0.0018f; const D sh=0.9/FPS;
  SP.begin(f.W,f.H);
  // ---- characters / ejecta
  if(u<3.6){ txt_init(); ispc::BurstP p; memset(&p,0,sizeof p); p.t=t; p.txt=TXT.data(); p.mask=(1<<20)-1; ispc::Cam cam=look(u<0?V(0.10*sin(u*0.7),0.05*sin(u*0.9),4.8-0.45*ss(-1.5,0,u)):V(1.6*sin(u*0.5),0.7*sin(u*0.6),mix(4.35,7.6,eo(0,0.7,u,3))-2.3*ss(0.6,2.6,u)),V(0,0,0),u<0?40:mix(40,58,eo(0,0.5,u,3)),u>0?0.30*u:0,4.6,0); D shake=u>0?0.09*exp(-u*2.8):0; cam.pos[0]+=shake*sin(u*113);cam.pos[1]+=shake*sin(u*131+1); ispc::View v=view(cam,f); 
    uint64_t N=(uint64_t)((u<0?24e6:110e6)*g_q*px2)+400000; if(u<0){ p.R=0; p.suck=0.985*ei(-0.22,0,u,3); D gl=0; const D on[4]={-1.5,-1.25,-1.0,-0.75}; gl=lin(on[0],on[0]+0.1,u); p.glow=1.0+2.5*ei(-0.4,0,u,3); p.weight=2.0*330000*px2/N*gl; p.fade=ss(-1.55,-0.60,u); D rev=mix(-2.6,2.7,lin(-1.5,-0.72,u)); (void)rev; g.exposure=ss(-1.5,-0.9,u); g.streak=0.03; }
    else { D R=0.05+5.0*(1-exp(-1.7*u))+1.9*u, Rv=8.5*exp(-1.7*u)+1.9; p.R=R; p.V=Rv; p.shutter=sh; p.turb=0.4*ss(0,0.8,u); p.heat=30000*exp(-u*1.45)+1500; p.weight=0.085*f.W*f.H/N*(1+4*exp(-u*5))*(1+0.42*R*R); p.fade=(1-ss(0.9,2.3,u)); g.streak=0.03+0.25*exp(-u*4); g.ca=0.0018+0.030*exp(-u*4.0); 
      ispc::NovaP q; memset(&q,0,sizeof q); q.cam=cam; q.W=f.W;q.H=f.H;q.frame=g_frame; q.steps=(int)(110*min(1.0,0.35+g_q)); q.R=R; q.t=u; q.spin=0; q.fine=1; q.heat=34000*exp(-u*1.55)+900; D fd=1-ss(1.6,3.3,u); q.gain=(6.6+30*exp(-u*5.0))*fd; q.dust=1.25*ss(0.05,0.5,u)*(1-ss(2.2,3.3,u)); q.core=(1.2+18*exp(-u*6))*fd*(1-ss(0.8,1.8,u)); q.shaft=(0.55+1.6*exp(-u*3.5))*fd*(1-ss(1.0,2.0,u)); q.ring=6.5*exp(-u*2.2)*ss(0.0,0.05,u); q.ringR=R*1.35+0.9*u; q.ringW=0.035+0.05*R; V rn=norm(V(0.22,0.93,0.36)); q.ringn[0]=rn.x;q.ringn[1]=rn.y;q.ringn[2]=rn.z;
      tiles(f.W,f.H,32,16,[&](int a,int b,int c,int e){ ispc::nova_tile(q,a,b,c,e,f.c.data()); }); }
    SP.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_burst(a,n,p,v,o); }); }
  // ---- cosmic web (N-body)
  V gp=gpos(t),gt=gtgt(t); V gv=(gpos(t+0.004)-gpos(t-0.004))*(1/0.008); D roll=kf(t,{{32,0.8},{37,-0.25},{42,-0.42},{46.5,0.14},{49.6,-0.16},{52,0}}); D tilt=0.42; auto toW=[&](V p){return V(p.x*cos(tilt)-p.y*sin(tilt),p.x*sin(tilt)+p.y*cos(tilt),p.z);}; V wp=toW(gp),wt=toW(gt),wv=toW(gv); V up=toW(V(0,1,0));
  D fov=kf(t,{{32,84},{37,66},{42,46},{47,50},{49.6,62},{52,84}}); ispc::Cam cam=look(V(0,0,0),wt-wp,fov,roll,len(wt-wp),0,up); ispc::View v=view(cam,f);
  Frame&W=f; if(u>0.7&&t<46.2){ static Splatter SW; static Frame*wf=0; if(!wf||wf->W!=f.W||wf->H!=f.H){delete wf;wf=new Frame(f.W,f.H);} wf->clear(); SW.begin(f.W,f.H); CO.load(); ispc::WebP p; memset(&p,0,sizeof p); D a=kf(t,{{32.8,0.06},{33.8,0.19},{35.6,0.52},{38.6,1.0}}); int i=0; while(i<CO.ns-2&&a>CO.a[i+1])i++; p.f=cl((a-CO.a[i])/(CO.a[i+1]-CO.a[i])); p.X0=CO.X[i];p.Y0=CO.Y[i];p.Z0=CO.Z[i];p.L0=CO.L[i];p.X1=CO.X[i+1];p.Y1=CO.Y[i+1];p.Z1=CO.Z[i+1];p.L1=CO.L[i+1]; p.n=CO.n; const D GS=1/250.0; 
    p.cam[0]=CO.halo[0]+wp.x*GS;p.cam[1]=CO.halo[1]+wp.y*GS;p.cam[2]=CO.halo[2]+wp.z*GS; p.vel[0]=wv.x*GS;p.vel[1]=wv.y*GS;p.vel[2]=wv.z*GS; p.shutter=sh; p.scale=250; p.sub=max(1,(int)lrint(20*g_q*(S>0.7?1:0.35)));  p.gam=2.4; p.gain=6.5; p.fogd=2.0; p.near=kf(t,{{36,0.004},{40,0.020}}); 
    D fpx=cam.focal*0.5*f.H; p.weight=fpx*fpx/(16777216.0*p.sub); int rows=p.n*p.n; SW.run(rows,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_web(a,p,v,o); (void)n; },1); SW.end(*wf,1.0f); int Np=f.W*f.H,ch=65536; D vis=ss(0.7,1.8,u)*(1-ss(43.2,46.0,t)); D hot=1-ss(1.8,3.7,u); par((Np+ch-1)/ch,[&](int i){ ispc::web_tone(wf->c.data(),Np,i*ch,min(Np,(i+1)*ch),(float)WEBK,(float)(kf(t,{{32,1.6},{35.6,5.6},{41,5.2},{46,3.5}})*vis),(float)kf(t,{{33,1.35},{36,1.45}}),(float)hot,W.c.data()); }); }
  // ---- galaxy
  if(t>40.4&&t<T_WARP+0.32){ if(!GAL){ size_t sz; GAL=(const ispc::Star*)mapf(g_dir+"galaxy.bin",&sz); GN=sz/16; } ispc::GalP p; memset(&p,0,sizeof p); p.s=GAL; p.size=1; p.cen[0]=-wp.x;p.cen[1]=-wp.y;p.cen[2]=-wp.z; V ex=toW(V(1,0,0)),ey=toW(V(0,1,0)),ez=toW(V(0,0,1)); float R[9]={(float)ex.x,(float)ex.y,(float)ex.z,(float)ey.x,(float)ey.y,(float)ey.z,(float)ez.x,(float)ez.y,(float)ez.z}; memcpy(p.R,R,36); p.ang=0.10*(t-43); p.dustk=1.45; p.giant=420; p.vel[0]=wv.x;p.vel[1]=wv.y;p.vel[2]=wv.z; D warp=ei(T_WARP-0.8,T_PLANET,t,2.2); p.shutter=sh*(1+26*warp); p.nearfade=0.03; p.cap=60; 
    uint64_t N=min(GN,(uint64_t)(GN*min(1.0,g_q*mix(px2,1,0.15)))); D fpx=cam.focal*0.5*f.H; p.weight=0.62*fpx*fpx/N*ss(40.4,43.0,t)*(1+2.0*warp)*(1-ss(T_WARP-0.05,T_WARP+0.30,t)); SP.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_gal(a,n,p,v,o); }); g.streak=0.02+0.06*warp; g.ca=0.0018+0.016*warp; }
  if(t>T_WARP-0.8&&t<T_WARP+0.2){ D w=t-T_WARP+0.8,e=ei(0,2.8,w,1.6); ispc::WarpP p; memset(&p,0,sizeof p); p.t=w*w*0.35+w*0.2; p.len=0.05+9.0*e*e; p.speed=0.55; p.twist=0.35+1.6*e; p.open=1.0; p.spin=0.5*w*w; uint64_t N=(uint64_t)(40e6*g_q*px2)+300000; p.weight=5.0*f.W*f.H/N*ss(0,0.7,w)*(0.5+1.5*e)*(1-ss(0.70,0.98,w)); SP.run(N,[&](uint32_t a,int n,ispc::Splats&o){ ispc::k_warp(a,n,p,v,o); }); g.bloom=0.13+0.06*e; }
  if(t>T_WARP-0.06){ D w=t-T_WARP; ispc::WarpT q; memset(&q,0,sizeof q); q.W=f.W;q.H=f.H;q.frame=g_frame; q.spp=max(2,(int)lrint(4*g_q)); q.t=w; q.gain=0.40*ss(-0.06,0.10,w)*(1+2.6*exp(-max(w,0.0)*6))*(1+1.2*ei(1.2,2,w,2)); { D wk=ss(-0.02,0.25,w); g.sat=mix(g.sat,1.42,wk); g.contrast=mix(g.contrast,1.42,wk); D xp=ei(1.62,2.0,w,2.2); g.exposure*=1+34*xp; g.bloom+=0.25*xp; } q.twist=0.55+0.95*ss(0,2,w)+0.25*sin(w*3.1); q.spin=0.7*w+0.75*w*w; q.vx=0.34*sin(w*3.3+0.4)*ss(0,0.7,w)*(1-ss(1.45,2,w)); q.vy=0.17*sin(w*4.4)*ss(0,0.7,w)*(1-ss(1.45,2,w)); q.flow=7.5*w+2.2*w*w; q.shut=(7.5+4.4*w)*0.55/FPS; q.core=0.8+3.2*ei(1.2,2,w,3); g.ca=0.006+0.010*ss(0,2,w); g.streak=0.025; 
    tiles(f.W,f.H,32,16,[&](int a,int b,int c,int e){ ispc::warp_tile(q,a,b,c,e,f.c.data()); }); }
  SP.end(f,1.0f);
  note(f,"n_web",t,35.2,39.2); note(f,"n_gal",t,43.6,47.2);
  if(u<0){ g.flash=60*exp(-(t-T_MERGE)*16); } else g.flash=60*exp(-u*50)+ (t>T_PLANET-0.10?40*ei(T_PLANET-0.10,T_PLANET,t,3):0)+(t>T_WARP?0.7*exp(-(t-T_WARP)*26):0);
}
