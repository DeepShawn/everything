// fracline: widest straight corridors through the periodic Apollonian lattice, plus test renders along them
#include "../src/engine.h"
#include "fractal_ispc.h"
int g_frame=1;
int main(int c,char**a){ ispc::FracP p; memset(&p,0,sizeof p); p.kind=1;p.iters=9; for(D s:{1.05,1.12,1.18,1.25,1.32}){ p.par[0]=s; D best=0,bx=0,by=0; int bd=0; for(int dir=0;dir<2;dir++)for(int i=0;i<20;i++)for(int j=0;j<40;j++){ D x=i*0.05,y=j*0.05; D m=9; for(D z=0;z<2;z+=0.04){ float d=dir?ispc::frac_de(p,z,y,x):ispc::frac_de(p,x,y,z); m=min(m,(D)d); } if(m>best){best=m;bx=x;by=y;bd=dir;} } printf("s=%.2f best clearance %.4f at x=%.2f y=%.2f dir=%d\n",s,best,bx,by,bd); } }
