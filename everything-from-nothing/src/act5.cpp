// act5.cpp -- the black hole, the fall, and the universe shrinking back into one pixel.
#include "film.h"
#include "hole_ispc.h"
#include "cosmos_ispc.h"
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
static V hpos(D t,D&az){ D r=exp(kf(t,{{128,log(24)},{133,log(19)},{137.5,log(14)},{141.5,log(10.2)},{144,log(9.4)},{147,log(8.0)},{149.0,log(4.2)},{150.4,log(1.75)},{151.4,log(1.30)}})), el=kf(t,{{128,0.075},{132,0.12},{136.5,0.44},{140,0.19},{142.2,0.082},{144.2,0.26},{146.6,1.25},{148.4,1.5707963}}); az=kf(t,{{128,0.0},{133,0.5},{138,1.5},{142,2.9},{145,3.9},{149,4.6},{156,5.4}}); return V(cos(az)*cos(el)*r,sin(el)*r,sin(az)*cos(el)*r); }
void act5(D t,Frame&f,ispc::Grade&g){
  static const float*sky=0; if(!sky) sky=(const float*)mapfile(g_dir+"sky.bin",0);
  ispc::HoleP p; memset(&p,0,sizeof p); p.W=f.W;p.H=f.H;p.frame=g_frame; p.t=t-100; p.sky=sky;p.sw=SW;p.sh=SH; p.rout=12.5; p.disc=1; p.doppler=0.72; p.turb=1.0; p.dens=1.0; p.heat=6100; p.gain=8.5; p.skygain=9.0; p.stars=0.8; p.shutter=0.9/FPS; p.spp=max(1,(int)lrint(4*g_q));
  D az; V pos=hpos(t,az); D a2; V v=(hpos(t+0.004,a2)-hpos(t-0.004,a2))*125.0; p.vel[0]=v.x;p.vel[1]=v.y;p.vel[2]=v.z;
  V r(sin(az),0,-cos(az)); V fw=norm(pos*-1.0); D skim=ss(139.5,141.8,t)*(1-ss(143.2,145.6,t)); fw=rotv(fw,V(0,1,0),0.62*skim); r=rotv(r,V(0,1,0),0.62*skim); fw=rotv(fw,r,-0.10*skim); r=norm(r-fw*dot(r,fw));
  D flip=sss(150.2,152.0,t); fw=rotv(fw,r,flip*3.14159265358979); D roll=kf(t,{{128,-0.10},{134,0.10},{139,0.30},{142,-0.34},{146,0.25},{150,0.9},{153,1.25},{156,1.5}}); D fov=kf(t,{{128,30},{133,36},{138,44},{142,62},{147,52},{150,64},{152,78},{156,70}});
  p.cam=basis(pos,fw,r,fov,roll); g.bloom=0.17; g.streak=0.035; g.vignette=0.35; g.ca=0.0016; g.contrast=1.30; g.sat=1.12; g_streakThr=2.5; g.bars=0;
  if(t>151.4){ p.hover=1; D e=kf(t,{{151.4,log(0.30)},{153,log(0.022)},{154.6,log(3.5e-5)},{155.7,log(2.5e-8)},{156,log(2e-9)}}); p.eps=exp(e); }
  int x0=0,x1=f.W,y0=0,y1=f.H; if(p.hover&&p.eps<0.01){ D sa=2.7*sqrt(p.eps); D rad=sa*p.cam.focal*f.H*0.5+3; x0=max(0.0,f.W/2-rad);x1=min((D)f.W,f.W/2+rad+1);y0=max(0.0,f.H/2-rad);y1=min((D)f.H,f.H/2+rad+1); D area=(x1-x0)*(y1-y0)/(D)(f.W*f.H); p.spp=min(48.0,p.spp/max(area,1e-6)); if(p.spp<4)p.spp=4; }
  tiles(x1-x0,y1-y0,32,16,[&](int a,int b,int c,int d){ ispc::hole_tile(p,x0+a,y0+b,x0+c,y0+d,f.c.data()); });
  note(f,"n_hol",t,130.0,134.5); note(f,"n_fal",t,151.6,155.0);
}
