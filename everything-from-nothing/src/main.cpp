// main.cpp -- frame scheduler. usage: film f0 f1 [step] [-w W -h H] [-ppm dir | -yuv] [-q quality]
#include "film.h"
Splatter SP; Text TX; int g_frame=0; D g_q=1; string g_dir; D g_streakThr=1.5;
int bake_cosmo(const char*fn,int M);
int main(int ac,char**av){ string self=av[0]; self=self.substr(0,self.find_last_of('/')+1); if(ac>2&&string(av[1])=="--bake"){ if(string(av[2])=="cosmo") return bake_cosmo((self+"cosmo.bin").c_str(),ac>3?atoi(av[3]):512); if(string(av[2])=="galaxy") return bake_galaxy((self+"galaxy.bin").c_str(),ac>3?atoi(av[3]):27); if(string(av[2])=="sky") return bake_sky(self); if(string(av[2])=="path") return path_check(); if(string(av[2])=="curve"){ for(int i=0;i<=188*60;i++){ D t=i/60.0; printf("%.5f,%.6f\n",t,zoom_log10(t)); } return 0; } if(string(av[2])=="deep") return bake_deep(self,ac>3?atoi(av[3]):6144); return 1; }
  int f0=atoi(av[1]),f1=atoi(av[2]),step=1,W=1920,H=1080; string ppm; bool yuv=false; for(int i=3;i<ac;i++){ string a=av[i]; if(a=="-w")W=atoi(av[++i]); else if(a=="-h")H=atoi(av[++i]); else if(a=="-ppm")ppm=av[++i]; else if(a=="-yuv")yuv=true; else if(a=="-q")g_q=atof(av[++i]); else step=atoi(av[i]); }
  string dir=av[0]; dir=dir.substr(0,dir.find_last_of('/')+1); g_dir=dir; TX.load((dir+"text.bin").c_str()); OR.init(); Frame f(W,H); Post P; vector<uint8_t> o8; vector<uint16_t> o16; D tot=0; int n=0;
  for(int fr=f0;fr<f1;fr+=step){ auto t0=std::chrono::steady_clock::now(); g_frame=fr; D t=(fr+0.5)/FPS; f.clear(); ispc::Grade g=grade0(); g_streakThr=1.5;
    if(t<T_BANG-1.6) act1(t,f,g); else if(t<T_PLANET) act2(t,f,g); else if(t<T_FRACTAL) act3(t,f,g); else if(t<128.75) act4(t,f,g); else if(t<T_PIXEL) act5(t,f,g); else act6(t,f,g);
    if(f.mb) Post::blur(f); auto t1=std::chrono::steady_clock::now(); P.run(f,g,g_streakThr); { float*pl[3]={P.R.data(),P.G.data(),P.B.data()}; TX.flush(W,H,pl); } if(ppm.size()){ P.rgb8(o8); char b[512]; snprintf(b,512,"%s/%05d.ppm",ppm.c_str(),fr); FILE*q=fopen(b,"wb"); fprintf(q,"P6 %d %d 255\n",W,H); fwrite(o8.data(),1,o8.size(),q); fclose(q); } if(yuv){ P.yuv10(o16); fwrite(o16.data(),2,o16.size(),stdout); }
    D a=std::chrono::duration<D>(t1-t0).count(),b=std::chrono::duration<D>(std::chrono::steady_clock::now()-t1).count(); tot+=a+b; n++; fprintf(stderr,"frame %d t=%.3f scene %.3fs post %.3fs\n",fr,t,a,b); }
  fprintf(stderr,"avg %.3fs\n",tot/max(n,1)); }
