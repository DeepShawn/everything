// act3.cpp -- planet, sea of clouds, and the city that folds into itself.
#include "film.h"
#include "city_ispc.h"
static const D CP=8.0; static const D RT=CP*11/3.14159265358979; // final tube radius: 22 blocks around
static D czz(D t){ // distance flown along the avenue: cruise, then exponential acceleration
  D u=t-T_CITY; D a=30*u; if(u>9.0) a+=5.5*(exp((u-9.0)*0.52)-1)/0.52*4-5.5*4*(u-9.0); return a; }
static ispc::Cam ccam(D t,V*pp=0){ auto pos=[&](D t){ D u=t-T_CITY; D y=kf(u,{{0,150},{1.6,96},{3.4,30},{5.2,11},{6.8,15},{8.6,30},{10.6,RT},{18,RT}}); D x=kf(u,{{0,18},{3.4,3},{5.2,-0.8},{6.8,0.7},{8.6,0},{18,0}}); return V(x,y,czz(t)); }; D u=t-T_CITY; V P=pos(t); if(pp)*pp=P;
  D pitch=kf(u,{{0,-0.75},{1.6,-0.62},{3.4,-0.40},{5.0,-0.05},{6.8,0.02},{8.8,-0.30},{11.0,0.0},{18,0}}), yaw=kf(u,{{0,-0.35},{3.4,-0.10},{5.2,0.10},{6.8,-0.08},{9,0},{18,0}}), roll=kf(u,{{0,-0.22},{3.0,0.16},{4.6,-0.20},{6.2,0.22},{8.0,0},{11,0.15},{14,1.6},{16.6,4.4},{18,6.6}}), fov=kf(u,{{0,56},{4.5,66},{8.6,72},{11,78},{16,96},{18,112}});
  V d(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch)); return look(P,P+d,fov,roll); }
void city(D t,Frame&f,ispc::Grade&g){ D u=t-T_CITY; ispc::CityP p; memset(&p,0,sizeof p); p.W=f.W;p.H=f.H;p.frame=g_frame; p.spp=max(1,(int)lrint(2*g_q)); p.t=u; p.shutter=0.85/FPS;
  D bend=sss(7.2,12.6,u); p.kappa=bend/RT; if(p.kappa<1e-6)p.kappa=0; p.seam=u>12.6?11:0; p.hmax=mix(60,RT*0.62,ss(5.5,11.0,u)); p.hscale=mix(1,0.8,ss(6,11,u));
  V P; p.cam=ccam(t,&P); const D hs=0.30/FPS; p.camA=ccam(t-hs); p.camB=ccam(t+hs);
  p.fog=kf(u,{{0,0.020},{2,0.0085},{5,0.0065},{10,0.0045},{18,0.0055}}); p.glow=0.62; p.neon=1.0; p.expo=1.25; p.speed=1; p.skyh=175; p.fogcol[0]=0.12;p.fogcol[1]=0.11;p.fogcol[2]=0.30; D bt=u/BEAT; D fr=bt-floor(bt); p.pulse=(u>4?0.42:0.0)*(1-ss(13,15,u)); p.pulsew=P.z+fr*170-10; 
  for(D q:{0.55,0.72,2.1,2.22,3.9}) if(u>q) p.flash+=1.5*exp(-(u-q)*11); p.morph=ss(14.4,17.2,u); p.endl=0.9*ei(10.5,18,u,2.4); p.twist=0.012*ss(12.8,17,u)*0; p.wave=0; p.wavek=0.05;
  g.bloom=0.17; g.streak=0.05+0.06*ss(13,18,u); g_streakThr=2.0; g.contrast=1.32; g.sat=1.18; g.ca=0.0018+0.006*ss(12,18,u); g.vignette=0.45; tiles(f.W,f.H,32,16,[&](int a,int b,int c,int e){ ispc::city_tile(p,a,b,c,e,f.c.data(),f.mv.data()); }); f.mb=true;
}
void act3(D t,Frame&f,ispc::Grade&g){ if(t>=T_CITY) city(t,f,g); }
