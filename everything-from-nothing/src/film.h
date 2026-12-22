// film.h -- the one timeline shared by picture and sound. 120 BPM, 60 fps: 1 beat = 30 frames, 1 bar = 2 s.
#pragma once
#include "engine.h"
static const D FPS=60, BEAT=0.5, BAR=2.0;
static inline D B(D bar,D beat=0){return bar*BAR+beat*BEAT;}
// section starts (seconds)
static const D T_ONE=B(3), T_TWO=B(6), T_THREE=B(10), T_MERGE=B(15), T_BANG=B(16), T_WARP=B(25), T_PLANET=B(26), T_CLOUD=B(31), T_CITY=B(39), T_FRACTAL=B(48), T_ZOOM=B(57), T_HOLE=B(64), T_FALL=B(74), T_PIXEL=B(78), T_MOSAIC=B(79), T_END=B(87), T_STOP=B(94); // 188 s
extern Splatter SP; extern Text TX; extern int g_frame; extern D g_q; // g_q: particle quality multiplier
struct Orbit8 { vector<float> xz; static const int N=8192; D T=6.32591398; void init(); }; extern Orbit8 OR;
D body_phase(D t); D body_scale(D t); // shared with the score
extern const D DOUBLE_T[27];
void planet(D t,Frame&f,ispc::Grade&g); void city(D t,Frame&f,ispc::Grade&g); void glass(D t,Frame&f,const float*A,D tb); extern bool g_pane; void act1(D t,Frame&f,ispc::Grade&g); void act2(D t,Frame&f,ispc::Grade&g); void act3(D t,Frame&f,ispc::Grade&g); void act4(D t,Frame&f,ispc::Grade&g); void act5(D t,Frame&f,ispc::Grade&g); void act6(D t,Frame&f,ispc::Grade&g); int bake_galaxy(const char*fn,int lg); int bake_sky(const string&dir); int path_check(); int bake_deep(const string&dir,int TW); D zoom_log10(D t); D lens_depth(D t); void zoom(D t,Frame&f,ispc::Grade&g); const void* mapfile(const string&fn,size_t*sz);
extern string g_dir; extern D g_streakThr;
static inline ispc::Grade grade0(){ ispc::Grade g; memset(&g,0,sizeof g); g.exposure=1; g.bloom=0.10f; g.streak=0; g.ca=0.0015f; g.vignette=0.35f; g.contrast=1.28f; g.sat=1.18f; g.grain=0.010f; g.gain[0]=g.gain[1]=g.gain[2]=1; g.fade=1; g.barsSoft=1; g.frame=g_frame; return g; }
static inline ispc::View view(const ispc::Cam&c,const Frame&f,D soft=0.7){ ispc::View v; memset(&v,0,sizeof v); v.cam=c; v.W=f.W;v.H=f.H; v.frame=g_frame; v.soft=soft; return v; }
// soft darkening behind text (1080p coordinates)
static inline void shade(Frame&f,D cx,D cy,D rx,D ry,D a){ if(a<=0)return; D S=f.H/1080.0; int y0=max(0,(int)((cy-ry*2)*S)),y1=min(f.H,(int)((cy+ry*2)*S)),x0=max(0,(int)((cx-rx*1.6)*S)),x1=min(f.W,(int)((cx+rx*1.6)*S)); par(y1-y0,[&](int j){ int y=y0+j; D v=(y/S-cy)/ry; D ev=exp(-v*v); for(int x=x0;x<x1;x++){ D u=(x/S-cx)/rx; float k=1-a*ev*exp(-u*u*u*u*1.0); for(int c=0;c<3;c++)f.c[(size_t)c*f.W*f.H+(size_t)y*f.W+x]*=k; } }); }
// corner note: two quiet lines, bottom left
static inline void note(Frame&f,const char*k,D t,D in,D out,D x=96,D y=962,D dark=0.70){ const float e_=dark>0.75?0.84f:0.62f; const float a[3]={0.90f,0.91f,0.93f},b[3]={e_,e_+0.02f,e_+0.06f}; string e=string(k)+"e"; if(t<in||t>out+1)return; D w=TX.m[k].w,we=TX.m[e].w; shade(f,x+max(w,we)*0.5,y+14,max(w,we)*0.5+70,54,dark*ss(in,in+0.5,t)*(1-ss(out,out+0.6,t))); TX.draw(f,k,x+w*0.5,y,1,a,t,in,out,0.035,0.55,0.6,0.0); TX.draw(f,e,x+we*0.5,y+36,1,b,t,in+0.25,out,0.008,0.6,0.6,0.0); }
